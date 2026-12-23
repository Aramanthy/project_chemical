extends TestCase

## Full end-to-end simulation covering Tier 1 -> Tier 2 -> Synergy Extractor ->
## Surge -> Missions -> Tier 3 -> Hub Ignition -> Core Awakening -> Save/Offline
## -> Star-Forge Ascension.

const E2E_SAVE_PATH: String = "user://test_e2e_save.json"

func test_full_game_progression_arc() -> void:
	var state := GameState.new()
	var sim := SimulationLoop.new(state)
	var chamber := ReactionChamber.new()

	# 1. Manual Tier 1 harvest & water synthesis
	state.inventory.add_element("H", 6.0)
	state.inventory.add_element("O", 3.0)
	assert_true(chamber.start_reaction("combustion_water", state.inventory))
	chamber.tick(1.0, state.inventory, state.energy)
	assert_true(state.inventory.get_amount("H2O") >= 1.0)
	state.missions.evaluate(state)
	assert_true(state.missions.is_completed("first_harvest"))
	assert_true(state.missions.is_completed("first_combustion"))

	# 2. Deploy synergy-linked Hydrogen extractor near dep_h_landing (-6, 0, -5)
	var ext_h: AutoExtractor = state.build_machine_at("extractor_h", Vector3(-6.0, 0.0, -4.0)) as AutoExtractor
	assert_true(ext_h != null)
	assert_eq(ext_h.linked_deposit_id, "dep_h_landing")
	assert_almost_eq(ext_h.deposit_bonus_multiplier, 1.5, 0.001)

	# 3. Tier 2 Sulfur/Iron & Sulfuric Acid synthesis
	state.inventory.add_element("S", 3.0)
	state.inventory.add_element("O", 6.0)
	state.inventory.add_element("H2O", 3.0)
	assert_true(chamber.start_reaction("sulfuric_acid", state.inventory))
	chamber.tick(2.5, state.inventory, state.energy)
	assert_true(state.inventory.get_amount("H2SO4") >= 1.0)

	# 4. Catalytic Surge overdrive
	state.add_surge_charge(100.0)
	assert_true(state.trigger_surge())
	var h_before: float = state.inventory.get_amount("H")
	sim.advance(1.0)
	# Linked 1.5 * 1.0 H/s * 2.0 Surge = 3.0 H gained in 1s
	assert_almost_eq(state.inventory.get_amount("H") - h_before, 3.0, 0.05)

	# 5. Tier 3 Nuclear unlock & Alien Hub ignition
	state.energy.add_energy(20_000_000.0)
	assert_true(state.purchase_upgrade("unlock_tier_3_nuclear"))
	assert_true(state.is_machine_unlocked("reactor_fission"))
	state.inventory.add_element("H2O", 3.0)
	state.planet.set_player_position(Vector3(-12.0, 0.0, -12.0))
	assert_true(state.planet.activate_hub("hub_alpha", state, true))

	# 6. Core Awakening
	state.energy.add_energy(600_000_000.0)
	state.inventory.add_element("H2O", 10.0)
	state.inventory.add_element("CH4", 5.0)
	state.planet.set_player_position(Vector3(0.0, 0.0, -24.0))
	assert_true(state.planet.activate_hub("planetary_core", state, true))
	assert_true(state.planet.is_planet_awakened)

	# 7. Save v2 + Load with 30s offline replay
	assert_true(SaveSystem.save_to_file(state, E2E_SAVE_PATH, 5000))
	var loaded := GameState.new()
	var loaded_sim := SimulationLoop.new(loaded)
	var load_res: Dictionary = SaveSystem.load_from_file(loaded, loaded_sim, E2E_SAVE_PATH, 5030)
	assert_true(bool(load_res.get("ok", false)))
	assert_true(loaded.planet.is_planet_awakened)
	assert_true(float(load_res["offline"]["energy_gained"]) > 3_000_000_000.0, "Awakened core generates 100 MW offline")

	# 8. Star-Forge Ascension
	var gained: int = loaded.prestige.perform_ascension(loaded)
	assert_true(gained >= 3)
	assert_eq(loaded.prestige.ascension_count, 1)
	assert_false(loaded.planet.is_planet_awakened)
	assert_true(loaded.prestige.get_energy_multiplier() > 1.0)

	if FileAccess.file_exists(E2E_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(E2E_SAVE_PATH))
