extends TestCase

var state: GameState
var sim: SimulationLoop

func before_each() -> void:
	state = GameState.new()
	sim = SimulationLoop.new(state)

func test_compounds_and_new_recipes_exist() -> void:
	assert_eq(ElementData.get_substance_name("H2O"), "Water")
	assert_eq(ElementData.get_substance_name("H2SO4"), "Sulfuric Acid")
	assert_eq(ElementData.get_substance_name("QUANTUM_CORE"), "Quantum Core")
	assert_eq(ElementData.get_substance_name("UNKNOWN_XYZ"), "UNKNOWN_XYZ")
	for recipe_id in ["methane_combustion", "sulfuric_acid", "thermite_ignition", "helium_breeder", "zero_point_catalysis"]:
		assert_false(ElementData.get_recipe(recipe_id).is_empty(), "Missing recipe: " + recipe_id)

func test_energy_extended_formatting_and_net_power_tracking() -> void:
	assert_eq(EnergySystem.format_joules(2.5e18), "2.50 EJ")
	assert_eq(EnergySystem.format_joules(3.0e21), "3.00 ZJ")
	assert_eq(EnergySystem.format_watts(4.2e18), "4.20 EW")
	assert_eq(EnergySystem.format_watts(5.5e21), "5.50 ZW")
	assert_eq(EnergySystem.format_watts(-2500.0), "-2.50 kW")

	state.energy.add_energy(10000.0)
	state.energy.consume_energy(3000.0)
	state.energy.update_tick(1.0)
	assert_almost_eq(state.energy.current_power_watts, 10000.0, 0.1)
	assert_almost_eq(state.energy.current_draw_watts, 3000.0, 0.1)
	assert_almost_eq(state.energy.net_power_watts, 7000.0, 0.1)
	assert_almost_eq(state.energy.peak_power_watts, 10000.0, 0.1)

func test_extractor_deposit_synergy_links_and_multiplies_output() -> void:
	state.energy.add_energy(500000.0)
	# Place H extractor right next to Hydrogen Ice Vent (-6, 0, -5), richness 1.5
	var linked: AutoExtractor = state.build_machine_at("extractor_h", Vector3(-6.5, 0.0, -5.0)) as AutoExtractor
	assert_true(linked != null)
	assert_eq(linked.linked_deposit_id, "dep_h_landing")
	assert_almost_eq(linked.deposit_bonus_multiplier, 1.5, 0.001)

	# Place another H extractor far away (no deposit synergy)
	var plain: AutoExtractor = state.build_machine_at("extractor_h", Vector3(40.0, 0.0, 40.0)) as AutoExtractor
	assert_true(plain != null)
	assert_eq(plain.linked_deposit_id, "")
	assert_almost_eq(plain.deposit_bonus_multiplier, 1.0, 0.001)

	# After 1.0s: 1.5 (linked) + 1.0 (plain) = 2.5 H
	sim.advance(1.0)
	assert_almost_eq(state.inventory.get_amount("H"), 2.5, 0.01)

func test_catalytic_surge_boosts_extraction_and_reactors_then_expires() -> void:
	state.energy.add_energy(500000.0)
	state.add_machine(MachineCatalog.create("extractor_h"))  # 1 H/s base
	state.add_machine(MachineCatalog.create("extractor_o"))  # 0.5 O/s base
	assert_false(state.trigger_surge(), "Cannot trigger surge before fully charged")
	state.add_surge_charge(100.0)
	assert_true(state.can_trigger_surge())
	assert_true(state.trigger_surge())
	assert_true(state.is_surge_active())
	assert_almost_eq(state.get_active_surge_multiplier(), 2.0, 0.001)

	# 1s of surge yields 2x H (2.0) and 2x O (1.0)
	sim.advance(1.0)
	assert_almost_eq(state.inventory.get_amount("H"), 2.0, 0.01)
	assert_almost_eq(state.inventory.get_amount("O"), 1.0, 0.01)

	# Advance past 12s duration to expire
	state.step_surge(12.0)
	assert_false(state.is_surge_active())
	assert_almost_eq(state.get_active_surge_multiplier(), 1.0, 0.001)

func test_dismantle_refund_and_toggle_machine() -> void:
	state.energy.add_energy(100000.0)
	var m: Machine = state.build_machine("extractor_h")
	assert_true(m != null)
	assert_almost_eq(state.energy.current_energy_joules, 0.0)

	assert_true(state.toggle_machine(m.id))
	assert_false(m.enabled)
	assert_eq(m.status, Machine.Status.DISABLED)
	assert_true(state.toggle_machine(m.id))
	assert_true(m.enabled)

	var refund: float = state.dismantle_machine(m.id)
	assert_almost_eq(refund, 75000.0, 0.01)
	assert_almost_eq(state.energy.current_energy_joules, 75000.0, 0.01)
	assert_eq(state.machines.size(), 0)

func test_element_rates_and_biome_classification() -> void:
	state.energy.add_energy(500000.0)
	state.add_machine(MachineCatalog.create("extractor_h"))
	var rates: Dictionary = state.get_element_rates()
	assert_almost_eq(float(rates.get("H", 0.0)), 1.0, 0.001)

	assert_eq(PlanetGrid.get_biome_at(Vector3.ZERO), "landing_basin")
	assert_eq(PlanetGrid.get_biome_at(Vector3(-18.0, 0.0, 0.0)), "cryo_flats")
	assert_eq(PlanetGrid.get_biome_at(Vector3(16.0, 0.0, 4.0)), "volcanic_badlands")
	assert_eq(PlanetGrid.get_biome_at(Vector3(18.0, 0.0, -16.0)), "uranium_crater")
	assert_eq(PlanetGrid.get_biome_at(Vector3(0.0, 0.0, -34.0)), "astral_rift")

func test_new_tier2_hub_and_tech_upgrades() -> void:
	assert_true(PlanetGrid.HUB_DEFS.has("hub_gamma"))
	state.energy.add_energy(1000000.0)
	assert_true(state.purchase_upgrade("movement_thrusters"))
	assert_true(state.purchase_upgrade("surge_capacitor"))
	assert_almost_eq(state.tech_tree.get_move_speed_multiplier(), 1.15, 0.001)
	assert_almost_eq(state.tech_tree.get_surge_multiplier(), 2.25, 0.001)
	assert_almost_eq(state.tech_tree.get_surge_duration(), 15.0, 0.001)
