extends TestCase

## Integration test: instantiates the real main scene and drives it through
## its UI handlers, verifying node paths and wiring are correct.

var scene: Node

func before_each() -> void:
	scene = load("res://src/scenes/main.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(scene)  # Triggers _ready and @onready lookups

func _cleanup() -> void:
	scene.get_parent().remove_child(scene)
	scene.free()

func test_all_onready_nodes_resolve() -> void:
	for prop in ["energy_label", "power_label", "inventory_label", "progress_bar",
			"status_label", "log_box", "auto_repeat_check", "build_buttons",
			"machine_list", "upgrade_buttons", "hub_buttons", "planet_status_label",
			"world_3d", "minimap", "synth_audio", "command_deck", "surge_button",
			"surge_bar", "mission_label", "ascension_label", "ascend_button"]:
		assert_true(scene.get(prop) != null, "Node for '%s' not found" % prop)
	_cleanup()

func test_build_buttons_created_for_every_machine() -> void:
	assert_eq(scene.build_buttons.get_child_count(), MachineCatalog.DEFS.size())
	assert_eq(scene.upgrade_buttons.get_child_count(), TechTree.UPGRADES.size())
	assert_eq(scene.hub_buttons.get_child_count(), PlanetGrid.HUB_DEFS.size())
	assert_eq(scene.extra_recipe_buttons.get_child_count(), ElementData.RECIPES.size() - 3)
	_cleanup()

func test_manual_play_to_first_automation() -> void:
	# Mine and react manually until enough energy to build an extractor.
	for i in 3:
		scene._on_mine_hydrogen_pressed()
		scene._on_mine_oxygen_pressed()
		scene._on_start_water_reaction_pressed()
		scene._process(1.1)
	assert_true(scene.energy_system.current_energy_joules >= 286000.0 * 3.0 - 1.0)
	assert_true(scene.energy_label.text.contains("kJ") or scene.energy_label.text.contains("MJ"),
		"Energy label must update, got '%s'" % scene.energy_label.text)

	scene._on_build_pressed("extractor_h")
	assert_eq(scene.game_state.machines.size(), 1)
	var h_before: float = scene.inventory.get_amount("H")
	scene._process(1.0)
	assert_true(scene.inventory.get_amount("H") > h_before, "Deployed extractor must produce")
	_cleanup()

func test_hud_toggles_and_mission_completion() -> void:
	assert_false(scene.command_deck.visible)
	scene._on_toggle_deck_pressed()
	assert_true(scene.command_deck.visible)
	scene._on_toggle_deck_pressed()
	assert_false(scene.command_deck.visible)

	assert_true(scene.minimap_container.visible)
	scene._on_toggle_radar_pressed()
	assert_false(scene.minimap_container.visible)

	# Trigger first harvest mission via UI mining buttons
	scene._on_mine_hydrogen_pressed()
	scene._on_mine_hydrogen_pressed()
	scene._process(0.1)
	assert_true(scene.game_state.missions.is_completed("first_harvest"))
	_cleanup()
