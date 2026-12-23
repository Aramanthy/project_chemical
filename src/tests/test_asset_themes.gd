extends "res://src/tests/test_case.gd"

func test_mixed_and_kenney_themes_load_core_slots() -> void:
	var required_slots := ["player", "extractor_t1", "reactor_t1", "hub_minor", "hub_core", "deposit_base", "deposit_crystal", "rock_a"]
	for theme_id in ["mixed", "kenney"]:
		for slot in required_slots:
			assert_true(AssetCatalog.has_slot(theme_id, slot), "%s theme should have slot '%s'" % [theme_id, slot])
			var node: Node3D = AssetCatalog.instantiate_slot(theme_id, slot)
			assert_true(node != null, "%s slot '%s' should instantiate" % [theme_id, slot])
			if node != null:
				assert_true(node.has_meta("asset_height"), "%s slot '%s' should expose asset_height" % [theme_id, slot])
				node.free()

func test_world_3d_switches_themes_and_falls_back_cleanly() -> void:
	var state := GameState.new()
	state.energy.add_energy(2000000.0, false)
	state.build_machine_at("extractor_h", Vector3(-6.0, 0.0, -3.5))
	state.build_machine_at("reactor_water", Vector3(-2.5, 0.0, -3.0))

	var world_scene: PackedScene = load("res://src/scenes/world_3d.tscn")
	var world: PlanetWorld3D = world_scene.instantiate() as PlanetWorld3D
	# Drive _ready-equivalent setup without entering tree
	world.asset_theme = "procedural"
	world._build_environment()
	world._build_terrain()
	world._build_rocks()
	world._build_player_and_camera()
	world.conduits_root = Node3D.new()
	world.deposits_root = Node3D.new()
	world.hubs_root = Node3D.new()
	world.machines_root = Node3D.new()
	world.effects_root = Node3D.new()
	world.add_child(world.conduits_root)
	world.add_child(world.deposits_root)
	world.add_child(world.hubs_root)
	world.add_child(world.machines_root)
	world.add_child(world.effects_root)
	world.bind_state(state)
	world.set_asset_theme("mixed")
	assert_eq(world.asset_theme, "mixed", "Theme should switch to mixed")
	assert_eq(world.machines_root.get_child_count(), 2, "Machines should rebuild for mixed theme")
	assert_true(world.deposits_root.get_child_count() > 0, "Deposits should rebuild for mixed theme")
	assert_true(world.hubs_root.get_child_count() > 0, "Hubs should rebuild for mixed theme")
	assert_almost_eq(state.planet.player_position.y, 0.0, 0.001, "Grid player Y must remain 0.0")

	world.set_asset_theme("kenney")
	assert_eq(world.asset_theme, "kenney", "Theme should switch to kenney")
	assert_eq(world.machines_root.get_child_count(), 2, "Machines should rebuild for kenney theme")

	# Unknown theme must fall back cleanly to procedural primitives without errors
	world.set_asset_theme("nonexistent_theme")
	assert_eq(world.machines_root.get_child_count(), 2, "Unknown theme falls back to procedural machines")
	world.free()
