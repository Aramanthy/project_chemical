extends TestCase

func test_compass_resource_strip_blackout_and_streamlined_build_rows() -> void:
	var scene: Node = load("res://src/scenes/main.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(scene)

	# CompassBar resolves cleanly
	assert_true(scene.compass_bar != null)
	scene.compass_bar.queue_redraw()

	# ResourceStrip reflects mined elements immediately
	assert_true(scene.resource_strip != null)
	scene._on_mine_hydrogen_pressed()
	assert_true(scene.resource_strip.text.contains("H:2"))

	# Single-row BuildButtons matches MachineCatalog.DEFS.size() and shows escalating cost
	assert_eq(scene.build_buttons.get_child_count(), MachineCatalog.DEFS.size())
	var first_row: Node = scene.build_buttons.get_child(0)
	assert_true(first_row is HBoxContainer, "Each build row must combine Build + [3D] button")
	scene.energy_system.add_energy(500_000.0, false)
	scene._on_build_pressed("extractor_h")
	var btn_text: String = (scene._build_btn_map["extractor_h"] as Button).text
	assert_true(btn_text.contains("122.00 kJ"), "2nd extractor cost should escalate to 122 kJ, got: " + btn_text)

	# Blackout banner triggers when energy drops to 0 and machine stalls, clears on emergency solar
	scene.energy_system.current_energy_joules = 0.0
	scene.sim.advance(0.5)
	scene._update_blackout_banner()
	assert_true(scene.blackout_banner.visible, "Blackout banner must appear when stalled at 0 J")
	scene._on_emergency_solar_pressed()
	assert_false(scene.blackout_banner.visible, "Emergency solar jump-start must clear blackout")

	# NewExpeditionButton hidden when no save was loaded
	assert_false(scene.new_expedition_button.visible)

	# Vent excess raw elements trims inventory
	scene.inventory.add_element("H", 80.0)
	scene._on_vent_excess_pressed()
	assert_true(scene.inventory.get_amount("H") <= 55.0)

	scene.get_parent().remove_child(scene)
	scene.free()
