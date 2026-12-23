extends TestCase

var state: GameState

func before_each() -> void:
	state = GameState.new()

func test_walking_collision_pushes_player_out_of_deposit_hub_and_machine() -> void:
	# Deposit at (-6, 0, -5), collision radius 1.85
	state.planet.set_player_position(Vector3(-6.0, 0.0, -5.0))
	state.planet.move_player_collided(Vector3(0.2, 0.0, 0.0), state.machines)
	var d_dist: float = Vector2(state.planet.player_position.x + 6.0, state.planet.player_position.z + 5.0).length()
	assert_true(d_dist >= 1.84, "Player must be pushed outside deposit radius, got %.2f" % d_dist)

	# Central Planetary Core at (0, 0, -24), collision radius 3.1
	state.planet.set_player_position(Vector3(0.0, 0.0, -24.0))
	state.planet.move_player_collided(Vector3(0.0, 0.0, 0.1), state.machines)
	var h_dist: float = Vector2(state.planet.player_position.x, state.planet.player_position.z + 24.0).length()
	assert_true(h_dist >= 3.09, "Player must be pushed outside core radius, got %.2f" % h_dist)

	# Deployed machine at (10, 0, 10), collision radius 1.25
	state.energy.add_energy(500_000.0, false)
	var m: Machine = state.build_machine_at("extractor_h", Vector3(10.0, 0.0, 10.0))
	assert_true(m != null)
	state.planet.set_player_position(Vector3(10.0, 0.0, 10.0))
	state.planet.move_player_collided(Vector3(0.1, 0.0, 0.0), state.machines)
	var m_dist: float = Vector2(state.planet.player_position.x - 10.0, state.planet.player_position.z - 10.0).length()
	assert_true(m_dist >= 1.24, "Player must be pushed outside machine radius, got %.2f" % m_dist)

func test_find_clear_placement_avoids_overlap_and_preserves_synergy() -> void:
	# Try placing directly on top of Hydrogen Ice Vent (-6, 0, -5)
	var clear: Vector3 = state.planet.find_clear_placement(Vector3(-6.0, 0.0, -5.0), state.machines)
	var dist_dep: float = Vector2(clear.x + 6.0, clear.z + 5.0).length()
	assert_true(dist_dep >= 2.34, "Snapped spot must clear deposit crystal")
	assert_true(dist_dep <= PlanetGrid.DEPOSIT_SYNERGY_RANGE, "Snapped spot must remain in synergy range")
	var dep: Dictionary = state.planet.find_matching_deposit(clear, "H")
	assert_eq(str(dep.get("id", "")), "dep_h_landing")

func test_terrain_shader_and_fog_free_sky_spectacle() -> void:
	var shader: Shader = load("res://src/shaders/alien_terrain.gdshader") as Shader
	assert_true(shader != null, "alien_terrain.gdshader must load cleanly")
	assert_true(TerrainMath.get_rock_positions().size() > 10)

	var world: PlanetWorld3D = load("res://src/scenes/world_3d.tscn").instantiate() as PlanetWorld3D
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(world)
	world.bind_state(state)

	var giant: MeshInstance3D = world.sky_spectacle_root.get_node("RingedGasGiant") as MeshInstance3D
	var g_mat: StandardMaterial3D = giant.material_override as StandardMaterial3D
	assert_true(g_mat.disable_fog, "Gas giant must ignore exponential fog")
	assert_eq(g_mat.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert_true(world.terrain_mesh_inst.material_override is ShaderMaterial, "Terrain should use custom shader")

	world.get_parent().remove_child(world)
	world.free()
