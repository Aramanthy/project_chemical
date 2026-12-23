extends TestCase

var state: GameState
var sim: SimulationLoop

func before_each() -> void:
	state = GameState.new()
	sim = SimulationLoop.new(state)

func test_unbalanced_extractors_never_deadlock_shared_inventory() -> void:
	state.energy.add_energy(5_000_000.0, false)
	for i in 3:
		state.add_machine(MachineCatalog.create("extractor_h"))  # 3.0 H/s total
	state.add_machine(MachineCatalog.create("extractor_o"))      # 0.5 O/s total
	state.add_machine(MachineCatalog.create("reactor_water"))    # 2H + 1O -> H2O
	sim.advance(120.0)
	# Fair-share cap for 2 distinct element extractors is 100 / 2 = 50.0 each
	assert_true(state.inventory.get_amount("H") <= 50.01, "H must stay capped at fair-share 50")
	assert_true(state.inventory.get_amount("H2O") >= 40.0, "Water reactor must keep producing without deadlock")
	assert_eq(state.machines[3].status, Machine.Status.RUNNING, "O extractor must not be starved by H")

func test_lump_sum_transactions_do_not_pollute_power_telemetry() -> void:
	state.energy.add_energy(5_000_000.0, false)
	state.inventory.add_element("H", 4.0)
	state.missions.evaluate(state)  # Awards +50 kJ lump sum
	state.purchase_upgrade("mining_laser")  # Spends 50 kJ lump sum
	var m: Machine = state.build_machine("extractor_h")  # Spends 100 kJ lump sum
	assert_true(m != null)
	state.dismantle_machine(m.id)  # Refunds 75 kJ lump sum
	state.energy.update_tick(1.0)
	assert_almost_eq(state.energy.current_power_watts, 0.0, 0.01)
	assert_almost_eq(state.energy.current_draw_watts, 0.0, 0.01)
	assert_almost_eq(state.energy.peak_power_watts, 0.0, 0.01)

func test_escalating_machine_cost_and_paid_cost_refund() -> void:
	state.energy.add_energy(1_000_000.0, false)
	var base: float = MachineCatalog.get_build_cost("extractor_h")
	assert_almost_eq(state.get_machine_build_cost("extractor_h"), base, 0.01)
	var first: Machine = state.build_machine("extractor_h")
	assert_almost_eq(first.paid_cost_joules, base, 0.01)
	var second_cost: float = state.get_machine_build_cost("extractor_h")
	assert_almost_eq(second_cost, round(base * GameState.MACHINE_COST_SCALE), 0.01)
	var second: Machine = state.build_machine("extractor_h")
	assert_almost_eq(second.paid_cost_joules, second_cost, 0.01)
	assert_almost_eq(second.get_dismantle_refund(), second_cost * 0.75, 0.01)

func test_methane_combustion_turbine_exists_and_runs() -> void:
	assert_true(MachineCatalog.DEFS.has("reactor_methane_burner"))
	state.energy.add_energy(1_000_000.0, false)
	state.inventory.add_element("CH4", 1.0)
	state.inventory.add_element("O", 2.0)
	state.add_machine(MachineCatalog.create("reactor_methane_burner"))
	sim.advance(2.0)
	assert_true(state.inventory.get_amount("CO2") >= 1.0)
	assert_true(state.energy.total_lifetime_energy >= 2_400_000.0)

func test_hub_yield_multiplier_and_blackout_detection() -> void:
	assert_almost_eq(state.planet.get_hub_yield_multiplier(), 1.0, 0.001)
	state.energy.add_energy(2_000_000.0, false)
	state.inventory.add_element("H2O", 3.0)
	assert_true(state.planet.activate_hub("hub_alpha", state, false))
	assert_almost_eq(state.planet.get_hub_yield_multiplier(), 1.25, 0.001)

	var chamber := ReactionChamber.new()
	state.sync_chamber_modifiers(chamber)
	assert_almost_eq(chamber.yield_multiplier, 1.25, 0.001)

	# Blackout check
	var b_state := GameState.new()
	var b_sim := SimulationLoop.new(b_state)
	b_state.add_machine(MachineCatalog.create("extractor_h"))
	assert_false(b_state.is_power_blackout())
	b_sim.advance(0.5)
	assert_true(b_state.is_power_blackout())

func test_inventory_dump_element() -> void:
	state.inventory.max_capacity = 50.0
	state.inventory.add_element("H", 20.0)
	assert_almost_eq(state.inventory.dump_element("H", 5.0), 5.0)
	assert_almost_eq(state.inventory.get_amount("H"), 15.0)
	assert_almost_eq(state.inventory.dump_element("H"), 15.0)
	assert_almost_eq(state.inventory.get_amount("H"), 0.0)
