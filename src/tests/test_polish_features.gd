extends TestCase

func test_ambient_drone_is_seamlessly_loopable() -> void:
	var audio := SynthAudio.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(audio)
	var drone: AudioStreamWAV = audio.get_clip("ambient_drone")
	assert_true(drone != null, "ambient_drone clip must be synthesized")
	assert_eq(drone.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_true(drone.loop_end > 1000)
	audio.set_ambient_enabled(false)
	assert_false(audio.ambient_enabled)
	audio.set_ambient_enabled(true)
	assert_true(audio.ambient_enabled)
	audio.set_muted(true)
	audio.set_muted(false)
	audio.get_parent().remove_child(audio)
	audio.free()

func test_world_sky_spectacle_conduit_pulses_cinematic_orbit_and_surge_aura() -> void:
	var state := GameState.new()
	var world := load("res://src/scenes/world_3d.tscn").instantiate() as PlanetWorld3D
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(world)
	world.bind_state(state)

	assert_true(world.sky_spectacle_root != null)
	assert_true(world.sky_spectacle_root.get_node_or_null("RingedGasGiant") != null)
	assert_true(world.sky_spectacle_root.get_node_or_null("IceMoon") != null)
	assert_true(world._conduit_pulses.size() >= 6, "Expected 2 pulse orbs per conduit")

	# Pulse orbs stay hidden while hubs are dormant
	world._process(0.1)
	assert_false((world._conduit_pulses[0]["node"] as MeshInstance3D).visible)

	# Activate hub_alpha -> its pulse orbs light up and travel
	state.energy.add_energy(2_000_000.0)
	state.inventory.add_element("H2O", 3.0)
	assert_true(state.planet.activate_hub("hub_alpha", state, false))
	world._process(0.2)
	var any_visible: bool = false
	for p in world._conduit_pulses:
		if str(p["hub_id"]) == "hub_alpha" and (p["node"] as MeshInstance3D).visible:
			any_visible = true
	assert_true(any_visible, "Pulse orbs must appear when hub_alpha is online")

	# Surge aura visibility
	assert_false(world._surge_aura_ring.visible)
	state.add_surge_charge(100.0)
	assert_true(state.trigger_surge())
	world._process(0.1)
	assert_true(world._surge_aura_ring.visible, "Surge aura must glow during overdrive")

	# Cinematic orbit toggles camera distance and yaw progression
	world.set_cinematic_orbit(true)
	assert_almost_eq(world.camera_distance, 14.0, 0.01)
	var yaw_before: float = world.camera_yaw
	world._process(1.0)
	assert_true(world.camera_yaw > yaw_before, "Cinematic orbit rotates camera")
	world.set_cinematic_orbit(false)
	assert_almost_eq(world.camera_distance, 8.5, 0.01)

	world.get_parent().remove_child(world)
	world.free()

func test_minimap_shifts_with_deck_quick_craft_codex_and_title_flow() -> void:
	var scene: Node = load("res://src/scenes/main.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(scene)

	# Minimap shifts left when Command Deck opens so panels never overlap
	assert_almost_eq(scene.minimap_container.offset_right, -10.0, 0.1)
	scene._on_toggle_deck_pressed()
	assert_true(scene.command_deck.visible)
	assert_true(scene.minimap_container.offset_right < -400.0, "Minimap must shift left of deck")
	scene._on_toggle_deck_pressed()
	assert_false(scene.command_deck.visible)
	assert_almost_eq(scene.minimap_container.offset_right, -10.0, 0.1)

	# Quick-craft triggers water reaction
	scene.inventory.add_element("H", 2.0)
	scene.inventory.add_element("O", 1.0)
	scene._on_quick_craft_pressed("combustion_water")
	assert_eq(scene.chamber.state, ReactionChamber.State.PROCESSING)

	# Codex populates with elements, compounds, and recipes
	scene._update_codex_ui()
	assert_true(scene.codex_text.text.contains("Hydrogen"))
	assert_true(scene.codex_text.text.contains("Sulfuric Acid"))
	assert_true(scene.codex_text.text.contains("Zero-Point Catalysis"))

	# Title screen exit restores HUD & disables cinematic orbit
	scene.title_overlay.visible = true
	scene._set_hud_visible(false)
	scene.world_3d.set_cinematic_orbit(true)
	scene._on_start_expedition_pressed()
	assert_false(scene.title_overlay.visible)
	assert_true(scene.top_bar.visible)
	assert_false(scene.world_3d.cinematic_orbit)

	scene.get_parent().remove_child(scene)
	scene.free()

func test_display_1080p_configuration() -> void:
	assert_eq(int(ProjectSettings.get_setting("display/window/size/viewport_width")), 1920)
	assert_eq(int(ProjectSettings.get_setting("display/window/size/viewport_height")), 1080)
	assert_eq(str(ProjectSettings.get_setting("display/window/stretch/mode")), "canvas_items")

	var scene: Node = load("res://src/scenes/main.tscn").instantiate()
	var vp: SubViewport = scene.get_node("WorldViewportContainer/SubViewport") as SubViewport
	assert_true(vp != null)
	# Verify authored scene size before stretch=true resizes it to the headless root window
	assert_eq(vp.size, Vector2i(1920, 1080))
	assert_eq(vp.msaa_3d, Viewport.MSAA_4X)
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(scene)
	scene.get_parent().remove_child(scene)
	scene.free()
