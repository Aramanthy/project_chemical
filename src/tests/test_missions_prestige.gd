extends TestCase

var state: GameState
var sim: SimulationLoop

func before_each() -> void:
	state = GameState.new()
	sim = SimulationLoop.new(state)

func test_mission_progression_and_one_time_rewards() -> void:
	assert_eq(str(state.missions.get_active_mission().get("id", "")), "first_harvest")
	state.inventory.add_element("H", 4.0)
	var done1: Array[String] = state.missions.evaluate(state)
	assert_eq(done1, ["first_harvest"])
	var energy_after_first: float = state.energy.current_energy_joules
	assert_almost_eq(energy_after_first, 50000.0, 0.01)

	# Re-evaluating must never pay the reward twice
	var done_repeat: Array[String] = state.missions.evaluate(state)
	assert_eq(done_repeat.size(), 0)
	assert_almost_eq(state.energy.current_energy_joules, energy_after_first, 0.01)

	# Complete second mission
	assert_eq(str(state.missions.get_active_mission().get("id", "")), "first_combustion")
	state.inventory.add_element("H2O", 1.0)
	var done2: Array[String] = state.missions.evaluate(state)
	assert_eq(done2, ["first_combustion"])
	assert_almost_eq(state.energy.current_energy_joules, 200000.0, 0.01)

func test_prestige_initial_multipliers_and_eligibility() -> void:
	assert_almost_eq(state.prestige.get_energy_multiplier(), 1.0)
	assert_almost_eq(state.prestige.get_extraction_multiplier(), 1.0)
	assert_false(state.prestige.can_ascend(state))
	assert_eq(state.prestige.calculate_pending_catalysts(state), 0)
	assert_eq(state.prestige.perform_ascension(state), 0)

func test_prestige_ascension_resets_run_and_applies_permanent_multipliers() -> void:
	state.energy.add_energy(1_500_000_000.0)  # 1.5 GJ -> eligible
	state.inventory.add_element("H", 20.0)
	state.inventory.add_element("H2O", 10.0)
	state.inventory.add_element("CH4", 5.0)
	state.purchase_upgrade("mining_laser")
	state.build_machine("extractor_h")
	state.add_surge_charge(80.0)
	state.missions.evaluate(state)
	state.planet.set_player_position(Vector3(0.0, 0.0, -24.0))
	assert_true(state.planet.activate_hub("planetary_core", state, true))

	assert_true(state.prestige.can_ascend(state))
	var expected_pending: int = state.prestige.calculate_pending_catalysts(state)
	assert_true(expected_pending >= 3, "Should award base + 2 awakened core bonus")

	var gained: int = state.prestige.perform_ascension(state)
	assert_eq(gained, expected_pending)
	assert_eq(state.prestige.ascension_count, 1)
	assert_eq(state.prestige.dark_catalysts, expected_pending)
	assert_almost_eq(state.energy.current_energy_joules, 0.0)
	assert_almost_eq(state.energy.total_lifetime_energy, 0.0)
	assert_eq(state.inventory.get_total_items(), 0.0)
	assert_eq(state.machines.size(), 0)
	assert_eq(state.tech_tree.get_level("mining_laser"), 0)
	assert_false(state.planet.is_planet_awakened)
	assert_eq(state.missions.get_completed_count(), 0)
	assert_almost_eq(state.surge_charge, 0.0)

	# New machines inherit prestige multipliers
	var expected_ext_mult: float = 1.0 + 0.2 * float(expected_pending)
	var expected_yld_mult: float = 1.0 + 0.5 * float(expected_pending)
	var ext: AutoExtractor = state.add_machine(MachineCatalog.create("extractor_h")) as AutoExtractor
	var rm: ReactorMachine = state.add_machine(MachineCatalog.create("reactor_water")) as ReactorMachine
	assert_almost_eq(ext.rate_multiplier, expected_ext_mult, 0.001)
	assert_almost_eq(rm.chamber.yield_multiplier, expected_yld_mult, 0.001)

func test_save_v2_round_trip_and_v1_backward_compatibility() -> void:
	state.energy.add_energy(2_000_000.0)
	state.inventory.add_element("H", 5.0)
	state.missions.evaluate(state)
	state.prestige.ascension_count = 2
	state.prestige.dark_catalysts = 4
	state.prestige.total_all_time_energy = 5_000_000_000.0
	state.add_surge_charge(55.0)
	state.energy.peak_power_watts = 1_250_000.0
	var ext: AutoExtractor = state.build_machine_at("extractor_h", Vector3(-6.0, 0.0, -5.0)) as AutoExtractor
	assert_eq(ext.linked_deposit_id, "dep_h_landing")

	var v2_dict: Dictionary = SaveSystem.to_dict(state, 1700000000)
	assert_eq(int(v2_dict["version"]), 2)
	var restored := GameState.new()
	assert_true(SaveSystem.from_dict(v2_dict, restored))
	assert_eq(restored.prestige.ascension_count, 2)
	assert_eq(restored.prestige.dark_catalysts, 4)
	assert_almost_eq(restored.prestige.total_all_time_energy, 5_000_000_000.0, 0.1)
	assert_eq(restored.missions.get_completed_count(), 1)
	assert_almost_eq(restored.surge_charge, 55.0, 0.01)
	assert_almost_eq(restored.energy.peak_power_watts, 1_250_000.0, 0.1)
	var restored_ext: AutoExtractor = restored.machines[0] as AutoExtractor
	assert_eq(restored_ext.linked_deposit_id, "dep_h_landing")
	assert_almost_eq(restored_ext.deposit_bonus_multiplier, 1.5, 0.001)
	assert_almost_eq(restored_ext.rate_multiplier, 1.8, 0.001, "Prestige 4 catalysts -> 1.8x extractor")

	# v1 backward compatibility
	var v1_dict: Dictionary = {
		"version": 1,
		"saved_at_unix": 1700000000,
		"energy": { "current_joules": 12345.0, "lifetime_joules": 12345.0 },
		"inventory": { "elements": { "H": 7.0 } },
		"tech_tree": { "levels": { "mining_laser": 1 } },
		"machines": []
	}
	var from_v1 := GameState.new()
	assert_true(SaveSystem.from_dict(v1_dict, from_v1))
	assert_almost_eq(from_v1.energy.current_energy_joules, 12345.0)
	assert_eq(from_v1.tech_tree.get_level("mining_laser"), 1)
	assert_eq(from_v1.prestige.dark_catalysts, 0)
