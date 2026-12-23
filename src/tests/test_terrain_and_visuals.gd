extends TestCase

var state: GameState
var world: PlanetWorld3D

func before_each() -> void:
	state = GameState.new()
	world = load("res://src/scenes/world_3d.tscn").instantiate() as PlanetWorld3D
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(world)
	world.bind_state(state)

func _cleanup() -> void:
	if world and world.get_parent():
		world.get_parent().remove_child(world)
		world.free()

func test_terrain_math_pads_are_flat_and_normals_unit_length() -> void:
	assert_almost_eq(TerrainMath.get_height(0.0, 0.0), 0.0, 0.001, "Landing pad must be flat")
	for d in PlanetGrid.DEPOSIT_DEFS:
		var p: Vector3 = d["position"]
		assert_almost_eq(TerrainMath.get_height(p.x, p.z), 0.0, 0.001, "Deposit pad flat: " + str(d["id"]))
	for hub_id in PlanetGrid.HUB_DEFS.keys():
		var hp: Vector3 = PlanetGrid.HUB_DEFS[hub_id]["position"]
		assert_almost_eq(TerrainMath.get_height(hp.x, hp.z), 0.0, 0.001, "Hub pad flat: " + str(hub_id))

	var n: Vector3 = TerrainMath.get_normal(25.0, 25.0)
	assert_almost_eq(n.length(), 1.0, 0.001, "Terrain normal must be unit length")
	assert_true(n.y > 0.0, "Terrain normal must point upward")

	var c_dormant: Color = TerrainMath.get_biome_color(-18.0, 0.0, 0.0)
	var c_awakened: Color = TerrainMath.get_biome_color(-18.0, 0.0, 1.0)
	assert_true(c_dormant != c_awakened, "Biome color should evolve as planet awakens")
	_cleanup()

func test_camera_pitch_and_zoom_clamping() -> void:
	world.rotate_camera_pitch(-10.0)
	assert_almost_eq(world.camera_pitch, -1.05, 0.001)
	world.rotate_camera_pitch(10.0)
	assert_almost_eq(world.camera_pitch, -0.16, 0.001)

	world.zoom_camera(-50.0)
	assert_almost_eq(world.camera_distance, 4.5, 0.001)
	world.zoom_camera(50.0)
	assert_almost_eq(world.camera_distance, 18.0, 0.001)
	_cleanup()

func test_build_ghost_mode_places_machine_with_deposit_synergy() -> void:
	state.energy.add_energy(500000.0)
	# Stand near Hydrogen Ice Vent (-6, 0, -5)
	state.planet.set_player_position(Vector3(-6.0, 0.0, -2.0))
	world.enter_build_mode("extractor_h")
	assert_true(world.is_in_build_mode())
	var preview_pos: Vector3 = world.get_build_preview_position()
	assert_true(preview_pos.length() > 1.0)
	var syn: Dictionary = world.get_build_preview_synergy()
	assert_eq(str(syn.get("id", "")), "dep_h_landing")

	var deployed: Machine = world.confirm_build_placement()
	assert_true(deployed != null)
	assert_false(world.is_in_build_mode(), "Build mode exits after placement")
	assert_eq((deployed as AutoExtractor).linked_deposit_id, "dep_h_landing")
	assert_almost_eq((deployed as AutoExtractor).deposit_bonus_multiplier, 1.5, 0.001)
	_cleanup()

func test_floating_text_popup_spawns_and_expires() -> void:
	world.spawn_floating_text(Vector3(0.0, 2.0, 0.0), "+3.0 H", Color.CYAN)
	assert_eq(world._floating_texts.size(), 1)
	world._process(0.5)
	assert_eq(world._floating_texts.size(), 1)
	world._process(1.0)
	assert_eq(world._floating_texts.size(), 0, "Popup must expire and clean up")
	_cleanup()

func test_player_position_y_remains_zero_in_grid_while_3d_tracks_terrain() -> void:
	state.planet.set_player_position(Vector3(30.0, 0.0, 30.0))
	assert_almost_eq(state.planet.player_position.y, 0.0, 0.0001, "Grid Y stays 0.0")
	assert_almost_eq(world.player_root.position.y, TerrainMath.get_height(30.0, 30.0), 0.001)
	_cleanup()
