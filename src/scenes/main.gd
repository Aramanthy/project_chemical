extends Control

## Main controller for Project Chemical: Planet Harvester.
## Couples the full-screen 3D third-person world with the sleek sci-fi HUD,
## tabbed Command Deck, live Minimap Radar, Mission/Prestige trackers,
## SynthAudio feedback, and autosave/offline persistence.

const HUD_REFRESH_SEC: float = 0.2
const AUTOSAVE_INTERVAL_SEC: float = 30.0
const MOUSE_ORBIT_SENSITIVITY: float = 0.0065

var game_state: GameState
var sim: SimulationLoop
var energy_system: EnergySystem
var inventory: PlayerInventory
var chamber: ReactionChamber  # Player's handheld reaction chamber

var _hud_refresh_timer: float = 0.0
var _autosave_timer: float = 0.0
var _playtime_sec: float = 0.0
var _is_headless: bool = false
var _is_orbit_dragging: bool = false
var _is_lmb_held: bool = false
var _lmb_mine_timer: float = 0.0
var _pending_offline_report: Dictionary = {}
var _has_pending_offline: bool = false

# Preserved @onready references (verified by test_main_scene.gd)
@onready var energy_label: Label = $HUDLayer/TopBar/HBox/EnergyCol/EnergyLabel
@onready var power_label: Label = $HUDLayer/TopBar/HBox/EnergyCol/PowerLabel
@onready var inventory_label: Label = $HUDLayer/CommandDeck/Tabs/Lab/VBox/InventoryText
@onready var progress_bar: ProgressBar = $HUDLayer/BottomCenterBar/VBox/ProgressBar
@onready var status_label: Label = $HUDLayer/BottomCenterBar/VBox/ChamberStrip/StatusLabel
@onready var log_box: RichTextLabel = $HUDLayer/LogPanel/VBox/LogBox
@onready var auto_repeat_check: CheckBox = $HUDLayer/BottomCenterBar/VBox/ChamberStrip/AutoRepeatCheck
@onready var build_buttons: VBoxContainer = $HUDLayer/CommandDeck/Tabs/Automation/VBox/BuildButtons
@onready var machine_list: RichTextLabel = $HUDLayer/CommandDeck/Tabs/Automation/VBox/MachineList
@onready var upgrade_buttons: VBoxContainer = $HUDLayer/CommandDeck/Tabs/Tech/VBox/UpgradeButtons
@onready var hub_buttons: VBoxContainer = $HUDLayer/CommandDeck/Tabs/Planet/VBox/HubButtons
@onready var planet_status_label: Label = $HUDLayer/BottomCenterBar/VBox/PlanetStatusLabel
@onready var world_3d: PlanetWorld3D = $WorldViewportContainer/SubViewport/World3D

# New HUD references
@onready var synth_audio: SynthAudio = $SynthAudio
@onready var minimap_container: PanelContainer = $HUDLayer/MinimapContainer
@onready var minimap: MinimapControl = $HUDLayer/MinimapContainer/Minimap
@onready var command_deck: PanelContainer = $HUDLayer/CommandDeck
@onready var surge_button: Button = $HUDLayer/TopBar/HBox/SurgeCol/SurgeButton
@onready var surge_bar: ProgressBar = $HUDLayer/TopBar/HBox/SurgeCol/SurgeBar
@onready var mission_label: RichTextLabel = $HUDLayer/MissionPanel/MissionLabel
@onready var ascension_label: Label = $HUDLayer/TopBar/HBox/BrandCol/AscensionBadge
@onready var audio_toggle_button: Button = $HUDLayer/TopBar/HBox/ActionsRow/AudioToggleButton
@onready var deck_toggle_button: Button = $HUDLayer/TopBar/HBox/ActionsRow/DeckToggleButton
@onready var radar_toggle_button: Button = $HUDLayer/TopBar/HBox/ActionsRow/RadarToggleButton
@onready var extra_mine_buttons: VBoxContainer = $HUDLayer/CommandDeck/Tabs/Lab/VBox/ExtraMineButtons
@onready var extra_recipe_buttons: VBoxContainer = $HUDLayer/CommandDeck/Tabs/Lab/VBox/ExtraRecipeButtons
@onready var machine_controls: VBoxContainer = $HUDLayer/CommandDeck/Tabs/Automation/VBox/MachineControls
@onready var prestige_info_label: Label = $HUDLayer/CommandDeck/Tabs/Tech/VBox/PrestigeInfoLabel
@onready var ascend_button: Button = $HUDLayer/CommandDeck/Tabs/Tech/VBox/AscendButton
@onready var deposit_directory: RichTextLabel = $HUDLayer/CommandDeck/Tabs/Planet/VBox/DepositDirectory
@onready var codex_text: RichTextLabel = $HUDLayer/CommandDeck/Tabs/Codex/VBox/CodexText
@onready var compass_bar: CompassBar = $HUDLayer/CompassBar
@onready var blackout_banner: PanelContainer = $HUDLayer/BlackoutBanner
@onready var resource_strip: RichTextLabel = $HUDLayer/BottomCenterBar/VBox/ResourceStrip
@onready var quick_craft_row: HBoxContainer = $HUDLayer/BottomCenterBar/VBox/QuickCraftRow
@onready var top_bar: PanelContainer = $HUDLayer/TopBar
@onready var mission_panel: PanelContainer = $HUDLayer/MissionPanel
@onready var log_panel: PanelContainer = $HUDLayer/LogPanel
@onready var bottom_center_bar: PanelContainer = $HUDLayer/BottomCenterBar
@onready var title_overlay: PanelContainer = $HUDLayer/TitleOverlay
@onready var deploy_button: Button = $HUDLayer/TitleOverlay/VBox/DeployButton
@onready var new_expedition_button: Button = $HUDLayer/TitleOverlay/VBox/NewExpeditionButton
@onready var offline_modal: PanelContainer = $HUDLayer/OfflineModal
@onready var offline_modal_label: Label = $HUDLayer/OfflineModal/VBox/OfflineModalLabel
@onready var awakening_modal: PanelContainer = $HUDLayer/AwakeningModal
@onready var world_viewport_container: SubViewportContainer = $WorldViewportContainer

var _upgrade_btn_map: Dictionary = {}  # { upgrade_id: Button }
var _build_btn_map: Dictionary = {}    # { def_id: Button }
var _place_btn_map: Dictionary = {}    # { def_id: Button }
var _hub_btn_map: Dictionary = {}      # { hub_id: Button }
var _recipe_btn_map: Dictionary = {}   # { recipe_id: Button }
var _last_machine_count: int = -1

func _ready() -> void:
	_is_headless = DisplayServer.get_name().to_lower().contains("headless")

	# Initialize Headless Systems
	game_state = GameState.new()
	sim = SimulationLoop.new(game_state)
	energy_system = game_state.energy
	inventory = game_state.inventory
	chamber = ReactionChamber.new()
	game_state.sync_chamber_modifiers(chamber)

	# Connect Signals
	energy_system.energy_changed.connect(_on_energy_changed)
	energy_system.power_rate_updated.connect(_on_power_rate_updated)
	inventory.inventory_updated.connect(_on_inventory_updated)
	game_state.machine_added.connect(_on_machine_added)
	game_state.machine_removed.connect(_on_machine_removed)
	game_state.machine_toggled.connect(_on_machine_toggled)
	game_state.tech_tree.upgrade_purchased.connect(_on_upgrade_purchased)
	game_state.planet.hub_activated.connect(_on_hub_activated)
	game_state.planet.planet_awakened.connect(_on_planet_awakened)
	game_state.surge_changed.connect(_on_surge_changed)
	game_state.surge_activated.connect(_on_surge_activated)
	game_state.missions.mission_completed.connect(_on_mission_completed)
	game_state.prestige.ascended.connect(_on_ascended)

	chamber.reaction_started.connect(_on_reaction_started)
	chamber.reaction_progress_updated.connect(_on_reaction_progress)
	chamber.reaction_completed.connect(_on_reaction_completed)

	_create_extra_mine_buttons()
	_create_extra_recipe_buttons()
	_create_build_buttons()
	_create_upgrade_buttons()
	_create_hub_buttons()

	if world_3d:
		world_3d.bind_state(game_state)
		world_3d.interaction_performed.connect(_on_3d_interaction_performed)
		world_3d.mining_beam_fired.connect(_on_mining_beam_fired)

	if minimap:
		minimap.bind(game_state, world_3d)

	if compass_bar:
		compass_bar.bind(game_state, world_3d)

	if world_viewport_container:
		world_viewport_container.gui_input.connect(_on_viewport_gui_input)

	# Auto-load save only in interactive sessions (never during headless unit tests)
	var loaded_save: bool = false
	if not _is_headless and FileAccess.file_exists(SaveSystem.DEFAULT_SAVE_PATH):
		var res: Dictionary = SaveSystem.load_from_file(game_state, sim)
		if bool(res.get("ok", false)):
			loaded_save = true
			game_state.sync_chamber_modifiers(chamber)
			if world_3d:
				world_3d.rebuild_from_state()
			var offline: Dictionary = res.get("offline", {})
			var elapsed: float = float(offline.get("elapsed_seconds", 0.0))
			var gained: float = float(offline.get("energy_gained", 0.0))
			if elapsed >= 5.0 and gained > 0.0:
				_pending_offline_report = offline
				_has_pending_offline = true

	_refresh_all_ui()

	# Cinematic Title Overlay in interactive sessions only (headless tests start straight in gameplay)
	if new_expedition_button:
		new_expedition_button.visible = loaded_save
	if not _is_headless and title_overlay:
		if deploy_button:
			deploy_button.text = "Continue Expedition" if loaded_save else "Deploy to Planet"
		_set_hud_visible(false)
		title_overlay.visible = true
		if world_3d:
			world_3d.set_cinematic_orbit(true)
	_log("[color=yellow]Planet Harvester initialized.[/color] Press [b]Tab[/b] for Command Deck, [b]F[/b] to Mine/Ignite.")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _is_headless and game_state != null:
		SaveSystem.save_to_file(game_state)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and _is_orbit_dragging:
		_is_orbit_dragging = false
		if not _is_headless:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	_playtime_sec += delta
	chamber.tick(delta, inventory, energy_system)
	sim.advance(delta)
	game_state.missions.evaluate(game_state)

	# Continuous mining while holding Left Mouse Button in 3D viewport
	if _is_lmb_held and world_3d and not world_3d.is_in_build_mode() and not _is_on_title_screen():
		_lmb_mine_timer += delta
		if _lmb_mine_timer >= 0.35:
			_lmb_mine_timer = 0.0
			world_3d.interact_at_player()
	else:
		_lmb_mine_timer = 0.0

	_hud_refresh_timer += delta
	if _hud_refresh_timer >= HUD_REFRESH_SEC:
		_hud_refresh_timer = 0.0
		_update_machine_list()
		_update_planet_status_ui()
		_update_mission_ui()
		_update_prestige_ui()
		_update_deposit_directory()
		_update_inventory_ui()
		_update_affordability_tints()
		_update_blackout_banner()
		if command_deck and command_deck.visible:
			_update_codex_ui()

	if not _is_headless and not _is_on_title_screen():
		_autosave_timer += delta
		if _autosave_timer >= AUTOSAVE_INTERVAL_SEC:
			_autosave_timer = 0.0
			SaveSystem.save_to_file(game_state)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_F11:
			_on_toggle_fullscreen_pressed()
			var vp_f11 := get_viewport()
			if vp_f11:
				vp_f11.set_input_as_handled()
			return
		if _is_on_title_screen():
			return
		if ke.keycode == KEY_TAB:
			_on_toggle_deck_pressed()
			var vp := get_viewport()
			if vp:
				vp.set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if _is_on_title_screen():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var ke := event as InputEventKey
	match ke.keycode:
		KEY_M:
			_on_toggle_radar_pressed()
		KEY_R:
			_on_surge_pressed()
		KEY_1:
			_on_quick_craft_pressed("combustion_water")
		KEY_2:
			_on_quick_craft_pressed("hydrocarbon_methane")
		KEY_3:
			_on_quick_craft_pressed("sulfuric_acid")
		KEY_4:
			_on_quick_craft_pressed("thermite_ignition")
		KEY_5:
			_on_quick_craft_pressed("hydrogen_fusion")
		KEY_B:
			if world_3d and world_3d.is_in_build_mode():
				world_3d.cancel_build_mode()
				_play_sfx("ui_click")
		KEY_ESCAPE:
			if world_3d and world_3d.is_in_build_mode():
				world_3d.cancel_build_mode()
				_play_sfx("ui_click")
			elif command_deck and command_deck.visible:
				command_deck.visible = false
				_update_minimap_anchor()
				_play_sfx("ui_click")

func _on_viewport_gui_input(event: InputEvent) -> void:
	if world_3d == null or _is_on_title_screen():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_orbit_dragging = mb.pressed
			if not _is_headless:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mb.pressed else Input.MOUSE_MODE_VISIBLE
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			world_3d.zoom_camera(-0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			world_3d.zoom_camera(0.9)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_is_lmb_held = mb.pressed
			if mb.pressed:
				_lmb_mine_timer = 0.0
				if world_3d.is_in_build_mode():
					if world_3d.confirm_build_placement() != null:
						_play_sfx("build_deploy")
					else:
						_play_sfx("ui_error")
				else:
					world_3d.interact_at_player()
	elif event is InputEventMouseMotion and _is_orbit_dragging:
		var mm := event as InputEventMouseMotion
		world_3d.rotate_camera_yaw(-mm.relative.x * MOUSE_ORBIT_SENSITIVITY)
		world_3d.rotate_camera_pitch(-mm.relative.y * MOUSE_ORBIT_SENSITIVITY * 0.7)

# --- DYNAMIC BUTTON CREATION ---

func _create_extra_mine_buttons() -> void:
	if not extra_mine_buttons:
		return
	var extra_defs := [
		{ "id": "S", "label": "Mine Sulfur (S) [+1.0]", "amt": 1.0 },
		{ "id": "Fe", "label": "Mine Iron (Fe) [+1.0]", "amt": 1.0 },
		{ "id": "EX_119", "label": "Harvest Astralium (EX_119) [+1.0]", "amt": 1.0 }
	]
	for item in extra_defs:
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = item["label"]
		btn.pressed.connect(_on_mine_element_pressed.bind(item["id"], float(item["amt"])))
		extra_mine_buttons.add_child(btn)

func _create_extra_recipe_buttons() -> void:
	if not extra_recipe_buttons:
		return
	var skip_ids := ["combustion_water", "hydrocarbon_methane", "uranium_fission"]
	for recipe_id in ElementData.RECIPES.keys():
		if skip_ids.has(recipe_id):
			continue
		var r: Dictionary = ElementData.get_recipe(recipe_id)
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = "%s (%s)" % [r["name"], EnergySystem.format_joules(float(r["energy_joules"]))]
		btn.tooltip_text = str(r.get("description", ""))
		btn.pressed.connect(_trigger_recipe.bind(recipe_id))
		extra_recipe_buttons.add_child(btn)
		_recipe_btn_map[recipe_id] = btn

func _create_build_buttons() -> void:
	for def_id in MachineCatalog.DEFS.keys():
		var def: Dictionary = MachineCatalog.get_def(def_id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)

		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text = "Build %s (%s)" % [def["name"], EnergySystem.format_joules(def["build_cost_joules"])]
		button.tooltip_text = str(def.get("description", ""))
		button.pressed.connect(_on_build_pressed.bind(def_id))
		row.add_child(button)
		_build_btn_map[def_id] = button

		var p_btn := Button.new()
		p_btn.focus_mode = Control.FOCUS_NONE
		p_btn.custom_minimum_size = Vector2(46.0, 0.0)
		p_btn.text = "3D"
		p_btn.tooltip_text = "Enter 3D Ghost placement mode for " + str(def["name"])
		p_btn.pressed.connect(_on_place_3d_pressed.bind(def_id))
		row.add_child(p_btn)
		_place_btn_map[def_id] = p_btn

		build_buttons.add_child(row)

func _create_upgrade_buttons() -> void:
	if not upgrade_buttons:
		return
	for upgrade_id in TechTree.UPGRADES.keys():
		var def: Dictionary = TechTree.UPGRADES[upgrade_id]
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = str(def.get("description", ""))
		button.pressed.connect(_on_upgrade_pressed.bind(upgrade_id))
		upgrade_buttons.add_child(button)
		_upgrade_btn_map[upgrade_id] = button

func _create_hub_buttons() -> void:
	if not hub_buttons:
		return
	for hub_id in PlanetGrid.HUB_DEFS.keys():
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_hub_pressed.bind(hub_id))
		hub_buttons.add_child(button)
		_hub_btn_map[hub_id] = button

# --- AUTOMATION & BUILD MODE ---

func _on_build_pressed(def_id: String) -> void:
	if not game_state.is_machine_unlocked(def_id):
		_play_sfx("ui_error")
		_log("[color=red]%s requires a higher Tech Tier unlock![/color]" % MachineCatalog.get_def(def_id).get("name", def_id))
		return
	var cost: float = game_state.get_machine_build_cost(def_id)
	if game_state.build_machine(def_id) == null:
		_play_sfx("ui_error")
		_log("[color=red]Not enough energy to build %s (needs %s).[/color]" % [
			MachineCatalog.get_def(def_id).get("name", def_id), EnergySystem.format_joules(cost)])
	else:
		_play_sfx("build_deploy")

func _on_place_3d_pressed(def_id: String) -> void:
	if not game_state.is_machine_unlocked(def_id):
		_play_sfx("ui_error")
		_log("[color=red]%s requires a higher Tech Tier unlock![/color]" % MachineCatalog.get_def(def_id).get("name", def_id))
		return
	if world_3d:
		world_3d.enter_build_mode(def_id)
		if command_deck:
			command_deck.visible = false
			_update_minimap_anchor()
		_play_sfx("ui_click")
		_update_planet_status_ui()

func _on_machine_added(machine: Machine) -> void:
	_log("[color=violet]Deployed #%d %s.[/color]" % [machine.id, machine.display_name])
	_update_machine_list()
	_update_upgrade_buttons()

func _on_machine_removed(machine: Machine) -> void:
	_log("[color=gray]Dismantled #%d %s.[/color]" % [machine.id, machine.display_name])
	_update_machine_list()
	_update_upgrade_buttons()

func _on_machine_toggled(machine: Machine) -> void:
	_play_sfx("ui_click")
	_log("#%d %s -> [b]%s[/b]" % [machine.id, machine.display_name, "ENABLED" if machine.enabled else "DISABLED"])
	_update_machine_list()

func _on_toggle_machine_pressed(machine_id: int) -> void:
	game_state.toggle_machine(machine_id)

func _on_dismantle_machine_pressed(machine_id: int) -> void:
	var refund: float = game_state.dismantle_machine(machine_id)
	if refund > 0.0:
		_play_sfx("ui_click")
		_log("[color=yellow]Refunded +%s from dismantle.[/color]" % EnergySystem.format_joules(refund))

func _update_machine_list() -> void:
	if not machine_list:
		return
	if game_state.machines.is_empty():
		machine_list.text = "No machines deployed.\nBuild extractors or reactors above."
		_rebuild_machine_controls_if_needed()
		return
	var lines: Array[String] = []
	lines.append("Total nominal draw: %s" % EnergySystem.format_watts(game_state.get_total_power_draw()))
	for m in game_state.machines:
		var color: String = "lime" if m.status == Machine.Status.RUNNING else "orange"
		var extra: String = ""
		if m is ReactorMachine:
			extra = " %d%%" % int((m as ReactorMachine).get_progress() * 100.0)
		elif m is AutoExtractor and (m as AutoExtractor).linked_deposit_id != "":
			extra = " [color=gold]x%.1f[/color]" % (m as AutoExtractor).deposit_bonus_multiplier
		lines.append("#%d %s — [color=%s]%s[/color]%s" % [
			m.id, m.display_name, color, Machine.status_to_string(m.status), extra])
	machine_list.text = "\n".join(lines)
	_rebuild_machine_controls_if_needed()

func _rebuild_machine_controls_if_needed() -> void:
	if not machine_controls:
		return
	if _last_machine_count == game_state.machines.size():
		return
	_last_machine_count = game_state.machines.size()
	for c in machine_controls.get_children():
		machine_controls.remove_child(c)
		c.queue_free()
	for m in game_state.machines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = "#%d %s" % [m.id, m.display_name]
		row.add_child(name_lbl)

		var tog_btn := Button.new()
		tog_btn.focus_mode = Control.FOCUS_NONE
		tog_btn.text = "On/Off"
		tog_btn.pressed.connect(_on_toggle_machine_pressed.bind(m.id))
		row.add_child(tog_btn)

		var dis_btn := Button.new()
		dis_btn.focus_mode = Control.FOCUS_NONE
		dis_btn.text = "Dismantle (+%s)" % EnergySystem.format_joules(m.get_dismantle_refund())
		dis_btn.pressed.connect(_on_dismantle_machine_pressed.bind(m.id))
		row.add_child(dis_btn)

		machine_controls.add_child(row)

# --- TECH TREE, HUBS, SURGE & PRESTIGE ---

func _on_upgrade_pressed(upgrade_id: String) -> void:
	var def: Dictionary = TechTree.UPGRADES.get(upgrade_id, {})
	if not game_state.tech_tree.is_prerequisite_met(upgrade_id):
		_play_sfx("ui_error")
		_log("[color=red]Upgrade prerequisite not met for %s.[/color]" % def.get("name", upgrade_id))
		return
	if game_state.tech_tree.is_maxed(upgrade_id):
		_log("[color=orange]%s is already at max level.[/color]" % def.get("name", upgrade_id))
		return
	var cost: float = game_state.tech_tree.get_next_cost(upgrade_id)
	if not game_state.purchase_upgrade(upgrade_id):
		_play_sfx("ui_error")
		_log("[color=red]Not enough energy for %s (needs %s).[/color]" % [
			def.get("name", upgrade_id), EnergySystem.format_joules(cost)])
	else:
		_play_sfx("upgrade_buy")

func _on_upgrade_purchased(upgrade_id: String, new_level: int) -> void:
	var def: Dictionary = TechTree.UPGRADES.get(upgrade_id, {})
	game_state.sync_chamber_modifiers(chamber)
	_update_upgrade_buttons()
	_update_inventory_ui()
	_log("[color=gold]Upgrade purchased: %s (Lv.%d)![/color]" % [def.get("name", upgrade_id), new_level])

func _update_upgrade_buttons() -> void:
	for upgrade_id in _upgrade_btn_map.keys():
		var btn: Button = _upgrade_btn_map[upgrade_id]
		var def: Dictionary = TechTree.UPGRADES[upgrade_id]
		var lvl: int = game_state.tech_tree.get_level(upgrade_id)
		var max_lvl: int = game_state.tech_tree.get_max_level(upgrade_id)
		if game_state.tech_tree.is_maxed(upgrade_id):
			btn.text = "%s [MAX Lv.%d]" % [def["name"], lvl]
			btn.disabled = true
		elif not game_state.tech_tree.is_prerequisite_met(upgrade_id):
			btn.text = "%s [LOCKED]" % def["name"]
			btn.disabled = true
		else:
			var cost: float = game_state.tech_tree.get_next_cost(upgrade_id)
			btn.text = "%s (Lv.%d/%d) — %s" % [def["name"], lvl, max_lvl, EnergySystem.format_joules(cost)]
			btn.disabled = false
	for def_id in _build_btn_map.keys():
		var bbtn: Button = _build_btn_map[def_id]
		var mdef: Dictionary = MachineCatalog.get_def(def_id)
		var dyn_cost: float = game_state.get_machine_build_cost(def_id)
		if game_state.is_machine_unlocked(def_id):
			bbtn.text = "Build %s (%s)" % [mdef["name"], EnergySystem.format_joules(dyn_cost)]
			bbtn.disabled = false
		else:
			bbtn.text = "[Locked Tier] %s (%s)" % [mdef["name"], EnergySystem.format_joules(dyn_cost)]
			bbtn.disabled = true
		if _place_btn_map.has(def_id):
			var pbtn: Button = _place_btn_map[def_id]
			pbtn.disabled = not game_state.is_machine_unlocked(def_id)
	for recipe_id in _recipe_btn_map.keys():
		var rbtn: Button = _recipe_btn_map[recipe_id]
		rbtn.disabled = not game_state.is_recipe_unlocked(recipe_id)

func _on_hub_pressed(hub_id: String) -> void:
	var h: Dictionary = game_state.planet.hubs.get(hub_id, {})
	if bool(h.get("activated", false)):
		return
	if not game_state.planet.activate_hub(hub_id, game_state, false):
		_play_sfx("ui_error")
		var req_e: String = EnergySystem.format_joules(float(h.get("required_energy", 0.0)))
		_log("[color=red]Cannot ignite %s yet (requires %s + %s).[/color]" % [
			h.get("name", hub_id), req_e, str(h.get("required_elements", {}))
		])

func _on_hub_activated(hub_id: String) -> void:
	var h: Dictionary = game_state.planet.hubs.get(hub_id, {})
	_play_sfx("hub_ignite")
	_update_hub_buttons()
	_log("[color=aqua]Alien Hub Ignited: %s (+%s passive power)![/color]" % [
		h.get("name", hub_id), EnergySystem.format_watts(float(h.get("passive_power_watts", 0.0)))
	])

func _on_planet_awakened() -> void:
	_play_sfx("planet_awaken")
	_log("[color=gold][b]*** CENTRAL PLANETARY CORE IGNITED — PLANET AWAKENED! ***[/b][/color]")
	if awakening_modal and not _is_headless:
		awakening_modal.visible = true

func _update_hub_buttons() -> void:
	for hub_id in _hub_btn_map.keys():
		var btn: Button = _hub_btn_map[hub_id]
		var h: Dictionary = game_state.planet.hubs[hub_id]
		var watts_str: String = EnergySystem.format_watts(float(h["passive_power_watts"]))
		if bool(h.get("activated", false)):
			btn.text = "%s [ONLINE +%s]" % [h["name"], watts_str]
			btn.disabled = true
		else:
			var cost_e: String = EnergySystem.format_joules(float(h["required_energy"]))
			var compass: String = _format_compass_distance(h["position"])
			btn.text = "Ignite %s (%s -> +%s) [%s]" % [h["name"], cost_e, watts_str, compass]
			btn.disabled = false

func _on_surge_pressed() -> void:
	if game_state.trigger_surge():
		_play_sfx("surge_activate")
	else:
		_play_sfx("ui_error")

func _on_surge_changed(charge: float, remaining_sec: float) -> void:
	if surge_bar:
		if remaining_sec > 0.0:
			var dur: float = max(1.0, game_state.tech_tree.get_surge_duration())
			surge_bar.value = (remaining_sec / dur) * 100.0
		else:
			surge_bar.value = charge
	if surge_button:
		if remaining_sec > 0.0:
			surge_button.text = "SURGE x%.2f (%.1fs)" % [game_state.tech_tree.get_surge_multiplier(), remaining_sec]
			surge_button.disabled = true
		elif charge >= GameState.SURGE_MAX_CHARGE - 0.001:
			surge_button.text = "[R] ACTIVATE SURGE!"
			surge_button.disabled = false
		else:
			surge_button.text = "[R] SURGE (%d%%)" % int(charge)
			surge_button.disabled = true

func _on_surge_activated(multiplier: float, duration_sec: float) -> void:
	_log("[color=gold][b]CATALYTIC SURGE ACTIVE![/b] x%.2f output for %.0fs![/color]" % [multiplier, duration_sec])

func _on_ascend_pressed() -> void:
	var gained: int = game_state.prestige.perform_ascension(game_state)
	if gained <= 0:
		_play_sfx("ui_error")
		return
	_play_sfx("planet_awaken")
	game_state.sync_chamber_modifiers(chamber)
	if world_3d:
		world_3d.rebuild_from_state()
	_last_machine_count = -1
	_refresh_all_ui()

func _on_ascended(new_count: int, catalysts_gained: int, total_catalysts: int) -> void:
	_log("[color=violet][b]STAR-FORGE ASCENSION #%d![/b] +%d Dark Catalysts (%d total).[/color]" % [
		new_count, catalysts_gained, total_catalysts
	])

func _on_mission_completed(_mission_id: String, title: String, reward_joules: float) -> void:
	_play_sfx("upgrade_buy")
	_log("[color=gold][b]Mission Complete:[/b] %s (+%s reward!)[/color]" % [
		title, EnergySystem.format_joules(reward_joules)
	])
	_update_mission_ui()

# --- USER INTERACTIONS (MINING & REACTIONS) ---

func _on_mine_hydrogen_pressed() -> void:
	_on_mine_element_pressed("H", 2.0)

func _on_mine_oxygen_pressed() -> void:
	_on_mine_element_pressed("O", 1.0)

func _on_mine_carbon_pressed() -> void:
	_on_mine_element_pressed("C", 1.0)

func _on_mine_uranium_pressed() -> void:
	_on_mine_element_pressed("U", 1.0)

func _on_mine_element_pressed(elem_id: String, base_amount: float) -> void:
	if not game_state.is_element_unlocked(elem_id):
		_play_sfx("ui_error")
		_log("[color=red]%s requires a higher Tech Tier unlock![/color]" % ElementData.get_substance_name(elem_id))
		return
	var added: float = inventory.add_element(elem_id, base_amount * game_state.tech_tree.get_mining_multiplier())
	game_state.add_surge_charge(2.0)
	_play_sfx("mine_ping", randf_range(0.92, 1.12))
	_log("Mined [color=cyan]+%.1f %s (%s)[/color]" % [added, ElementData.get_substance_name(elem_id), elem_id])

func _on_start_water_reaction_pressed() -> void:
	_trigger_recipe("combustion_water")

func _on_start_methane_reaction_pressed() -> void:
	_trigger_recipe("hydrocarbon_methane")

func _on_start_fission_reaction_pressed() -> void:
	_trigger_recipe("uranium_fission")

func _on_auto_repeat_toggled(button_pressed: bool) -> void:
	chamber.auto_repeat = button_pressed
	_play_sfx("ui_click")
	_log("Auto-repeat reactor set to: [b]%s[/b]" % ("ON" if button_pressed else "OFF"))

func _on_toggle_deck_pressed() -> void:
	if command_deck:
		command_deck.visible = not command_deck.visible
		_update_minimap_anchor()
		if command_deck.visible:
			_update_codex_ui()
		_play_sfx("ui_click")

func _update_minimap_anchor() -> void:
	if not minimap_container or not command_deck:
		return
	if command_deck.visible:
		minimap_container.offset_left = -766.0
		minimap_container.offset_right = -520.0
	else:
		minimap_container.offset_left = -256.0
		minimap_container.offset_right = -10.0

func _on_toggle_fullscreen_pressed() -> void:
	if _is_headless:
		return
	var cur: int = DisplayServer.window_get_mode()
	if cur == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_play_sfx("ui_click")

func _is_on_title_screen() -> bool:
	return title_overlay != null and title_overlay.visible

func _set_hud_visible(show_hud: bool) -> void:
	if top_bar: top_bar.visible = show_hud
	if mission_panel: mission_panel.visible = show_hud
	if minimap_container: minimap_container.visible = show_hud
	if compass_bar: compass_bar.visible = show_hud
	if log_panel: log_panel.visible = show_hud
	if bottom_center_bar: bottom_center_bar.visible = show_hud
	if not show_hud and blackout_banner:
		blackout_banner.visible = false
	if not show_hud and command_deck:
		command_deck.visible = false
		_update_minimap_anchor()

func _on_emergency_solar_pressed() -> void:
	energy_system.add_energy(15000.0, false)
	_play_sfx("reaction_complete")
	_log("[color=yellow]Emergency solar capacitor discharged (+15.0 kJ).[/color]")
	_update_blackout_banner()

func _on_vent_excess_pressed() -> void:
	var keep_cap: float = max(10.0, inventory.max_capacity * 0.5)
	var active_types: int = max(1, game_state.get_distinct_extractor_element_count())
	var per_elem_keep: float = keep_cap / float(active_types)
	var total_dumped: float = 0.0
	for elem_id in inventory.elements.keys():
		if not PlayerInventory.is_capacity_limited(elem_id):
			continue
		var have: float = inventory.get_amount(elem_id)
		if have > per_elem_keep:
			total_dumped += inventory.dump_element(elem_id, have - per_elem_keep)
	_play_sfx("ui_click")
	_log("[color=orange]Vented %.1f excess raw elements to free storage.[/color]" % total_dumped)

func _update_blackout_banner() -> void:
	if blackout_banner:
		blackout_banner.visible = (not _is_on_title_screen()) and game_state.is_power_blackout()

func _on_start_expedition_pressed() -> void:
	if title_overlay:
		title_overlay.visible = false
	_set_hud_visible(true)
	if world_3d:
		world_3d.set_cinematic_orbit(false)
	if synth_audio:
		synth_audio.start_ambient()
	_play_sfx("ui_click")
	if _has_pending_offline:
		_has_pending_offline = false
		_show_offline_modal(float(_pending_offline_report.get("elapsed_seconds", 0.0)),
			float(_pending_offline_report.get("energy_gained", 0.0)))

func _on_new_expedition_pressed() -> void:
	_on_reset_game_pressed()
	_has_pending_offline = false
	_on_start_expedition_pressed()

func _on_quick_craft_pressed(recipe_id: String) -> void:
	_trigger_recipe(recipe_id)

func _on_toggle_radar_pressed() -> void:
	if minimap_container:
		minimap_container.visible = not minimap_container.visible
		_play_sfx("ui_click")

func _on_toggle_audio_pressed() -> void:
	if synth_audio:
		synth_audio.set_muted(not synth_audio.muted)
		if audio_toggle_button:
			audio_toggle_button.text = "SFX: OFF" if synth_audio.muted else "SFX: ON"

func _on_save_pressed() -> void:
	if SaveSystem.save_to_file(game_state):
		_play_sfx("ui_click")
		_log("[color=lime]Game saved to %s.[/color]" % SaveSystem.DEFAULT_SAVE_PATH)
	else:
		_play_sfx("ui_error")
		_log("[color=red]Failed to save game![/color]")

func _on_load_pressed() -> void:
	var res: Dictionary = SaveSystem.load_from_file(game_state, sim)
	if not res.get("ok", false):
		_play_sfx("ui_error")
		_log("[color=red]Load failed (%s).[/color]" % str(res.get("error", "unknown")))
		return
	game_state.sync_chamber_modifiers(chamber)
	if world_3d:
		world_3d.rebuild_from_state()
	_last_machine_count = -1
	_refresh_all_ui()
	var offline: Dictionary = res.get("offline", {})
	var elapsed: float = float(offline.get("elapsed_seconds", 0.0))
	var gained: float = float(offline.get("energy_gained", 0.0))
	_play_sfx("upgrade_buy")
	_log("[color=lime]Game loaded![/color] Offline %.1fs -> Generated [b]+%s[/b]." % [
		elapsed, EnergySystem.format_joules(gained)
	])

func _on_simulate_offline_pressed() -> void:
	var report: Dictionary = SaveSystem.apply_offline_progress(game_state, sim, 60.0)
	_refresh_all_ui()
	_play_sfx("upgrade_buy")
	_log("[color=aqua]Offline +60s simulated:[/color] Generated [b]+%s[/b]." % EnergySystem.format_joules(report["energy_gained"]))

func _on_reset_game_pressed() -> void:
	game_state.energy.current_energy_joules = 0.0
	game_state.energy.total_lifetime_energy = 0.0
	game_state.energy.peak_power_watts = 0.0
	game_state.inventory.clear()
	game_state.tech_tree.levels.clear()
	var ids: Array[int] = []
	for m in game_state.machines:
		ids.append(m.id)
	for mid in ids:
		game_state.remove_machine(mid)
	game_state.planet.reset()
	game_state.missions.reset()
	game_state.surge_charge = 0.0
	game_state.surge_remaining_sec = 0.0
	game_state.prestige.ascension_count = 0
	game_state.prestige.dark_catalysts = 0
	game_state.prestige.total_all_time_energy = 0.0
	game_state.apply_tech_modifiers()
	game_state.sync_chamber_modifiers(chamber)
	if world_3d:
		world_3d.rebuild_from_state()
	_last_machine_count = -1
	_refresh_all_ui()
	_log("[color=orange]Started a fresh game.[/color]")

func _on_dismiss_offline_modal() -> void:
	if offline_modal:
		offline_modal.visible = false
	_play_sfx("ui_click")

func _on_dismiss_awakening_modal() -> void:
	if awakening_modal:
		awakening_modal.visible = false
	_play_sfx("ui_click")

func _show_offline_modal(elapsed: float, gained: float) -> void:
	if offline_modal and offline_modal_label:
		offline_modal_label.text = "While away for %.0f seconds, your automated facilities generated +%s of energy!" % [
			elapsed, EnergySystem.format_joules(gained)
		]
		offline_modal.visible = true

func _trigger_recipe(recipe_id: String) -> void:
	var recipe: Dictionary = ElementData.get_recipe(recipe_id)
	if not game_state.is_recipe_unlocked(recipe_id):
		_play_sfx("ui_error")
		_log("[color=red]%s requires a higher Tech Tier unlock![/color]" % recipe.get("name", recipe_id))
		return
	if chamber.state == ReactionChamber.State.PROCESSING:
		_log("[color=orange]Reaction Chamber is currently busy![/color]")
		return
	if not inventory.has_elements(recipe.get("inputs", {})):
		_play_sfx("ui_error")
		_log("[color=red]Missing required ingredients for %s![/color]" % recipe.get("name", recipe_id))
		return
	chamber.start_reaction(recipe_id, inventory)
	_play_sfx("ui_click")

# --- SIGNAL HANDLERS ---

func _on_energy_changed(_current: float, _delta: float) -> void:
	_update_energy_ui()

func _on_power_rate_updated(watts: float) -> void:
	if power_label:
		power_label.text = "Output: %s  |  Draw: %s  |  Net: %s  |  Peak: %s" % [
			EnergySystem.format_watts(watts),
			EnergySystem.format_watts(energy_system.current_draw_watts),
			EnergySystem.format_watts(energy_system.net_power_watts),
			EnergySystem.format_watts(energy_system.peak_power_watts)
		]

func _on_inventory_updated(_elem_id: String, _amount: float) -> void:
	_update_inventory_ui()

func _on_reaction_started(recipe_id: String) -> void:
	var recipe: Dictionary = ElementData.get_recipe(recipe_id)
	status_label.text = "Reacting: " + recipe.get("name", recipe_id)
	progress_bar.value = 0.0

func _on_reaction_progress(_recipe_id: String, ratio: float) -> void:
	progress_bar.value = ratio * 100.0

func _on_reaction_completed(recipe_id: String, energy_generated: float) -> void:
	var recipe: Dictionary = ElementData.get_recipe(recipe_id)
	status_label.text = "Status: Idle"
	progress_bar.value = 0.0
	game_state.add_surge_charge(8.0)
	_play_sfx("reaction_complete")
	_log("[color=green]Reaction complete (%s)![/color] Produced [b]+%s[/b]" % [
		recipe.get("name", recipe_id),
		EnergySystem.format_joules(energy_generated)
	])

func _on_mining_beam_fired(_element_id: String) -> void:
	_play_sfx("mine_ping", randf_range(0.95, 1.15))

func _on_3d_interaction_performed(res: Dictionary) -> void:
	if str(res.get("type", "")) == "mine":
		if bool(res.get("ok", false)):
			_log("[3D Mine] Extracted [b]+%.1f %s[/b] from %s!" % [
				float(res.get("added", 0.0)), str(res.get("element", "")), str(res.get("deposit_name", ""))
			])
		elif str(res.get("reason", "")) == "tier_locked":
			_play_sfx("ui_error")
			_log("[color=red][3D Mine] %s requires a higher Tech Tier unlock![/color]" % str(res.get("deposit", "Deposit")))
		else:
			_log("[color=gray][3D] Move closer to a glowing resource vent or alien hub to interact.[/color]")
	_update_planet_status_ui()

# --- UI REFRESH HELPERS ---

func _refresh_all_ui() -> void:
	_update_energy_ui()
	_update_inventory_ui()
	_update_machine_list()
	_update_upgrade_buttons()
	_update_hub_buttons()
	_update_planet_status_ui()
	_update_mission_ui()
	_update_prestige_ui()
	_update_deposit_directory()
	_update_affordability_tints()
	_update_blackout_banner()
	_update_codex_ui()
	_on_surge_changed(game_state.surge_charge, game_state.surge_remaining_sec)

func _update_affordability_tints() -> void:
	var ready_col := Color(1.0, 1.0, 1.0, 1.0)
	var dim_col := Color(0.65, 0.7, 0.78, 0.85)
	for def_id in _build_btn_map.keys():
		var b: Button = _build_btn_map[def_id]
		var can_buy: bool = game_state.is_machine_unlocked(def_id) \
			and energy_system.has_energy(game_state.get_machine_build_cost(def_id))
		b.modulate = ready_col if can_buy else dim_col
	for upgrade_id in _upgrade_btn_map.keys():
		var u: Button = _upgrade_btn_map[upgrade_id]
		var can_u: bool = game_state.tech_tree.can_purchase(upgrade_id, energy_system)
		u.modulate = ready_col if can_u else dim_col
	for hub_id in _hub_btn_map.keys():
		var hb: Button = _hub_btn_map[hub_id]
		var can_h: bool = game_state.planet.can_activate_hub(hub_id, game_state, false)
		hb.modulate = ready_col if can_h else dim_col
	if quick_craft_row:
		var qc_recipes := ["combustion_water", "hydrocarbon_methane", "sulfuric_acid", "thermite_ignition", "hydrogen_fusion"]
		for idx in min(qc_recipes.size(), quick_craft_row.get_child_count()):
			var qbtn := quick_craft_row.get_child(idx) as Button
			if qbtn == null:
				continue
			var r_id: String = qc_recipes[idx]
			var r: Dictionary = ElementData.get_recipe(r_id)
			var can_craft: bool = game_state.is_recipe_unlocked(r_id) and inventory.has_elements(r.get("inputs", {}))
			qbtn.modulate = ready_col if can_craft else dim_col

func _update_codex_ui() -> void:
	if not codex_text:
		return
	var lines: Array[String] = []
	lines.append("[color=gold][b]Expedition Telemetry[/b][/color]")
	lines.append("• Playtime: %.0f s  •  Machines Deployed: %d" % [_playtime_sec, game_state.machines.size()])
	lines.append("• Lifetime Run Energy: %s  •  All-Time: %s" % [
		EnergySystem.format_joules(energy_system.total_lifetime_energy),
		EnergySystem.format_joules(game_state.prestige.total_all_time_energy + energy_system.total_lifetime_energy)
	])
	lines.append("• Peak Output Power: %s  •  Missions: %d/%d" % [
		EnergySystem.format_watts(energy_system.peak_power_watts),
		game_state.missions.get_completed_count(),
		game_state.missions.get_total_count()
	])
	lines.append("\n[color=aqua][b]Elements[/b][/color]")
	for elem_id in ElementData.ELEMENTS.keys():
		var e: Dictionary = ElementData.ELEMENTS[elem_id]
		lines.append("• [b]%s (%s)[/b] Z=%d — %s" % [e["name"], e["symbol"], int(e["atomic_number"]), e["description"]])
	lines.append("\n[color=aqua][b]Compounds[/b][/color]")
	for comp_id in ElementData.COMPOUNDS.keys():
		var c: Dictionary = ElementData.COMPOUNDS[comp_id]
		lines.append("• [b]%s (%s)[/b] — %s" % [c["name"], c["formula"], c["description"]])
	lines.append("\n[color=yellow][b]Reaction Recipes[/b][/color]")
	for recipe_id in ElementData.RECIPES.keys():
		var r: Dictionary = ElementData.RECIPES[recipe_id]
		lines.append("• [b]%s[/b]: %s (%.1fs, +%s)" % [
			r["name"], r["description"], float(r["duration_sec"]), EnergySystem.format_joules(float(r["energy_joules"]))
		])
	codex_text.text = "\n".join(lines)

func _update_energy_ui() -> void:
	if energy_label:
		energy_label.text = "Stored Energy: " + EnergySystem.format_joules(energy_system.current_energy_joules)

func _update_planet_status_ui() -> void:
	if planet_status_label and world_3d:
		planet_status_label.text = world_3d.get_proximity_prompt()

func _update_mission_ui() -> void:
	if not mission_label:
		return
	var hubs_on: int = 0
	for h in game_state.planet.hubs.values():
		if bool(h.get("activated", false)):
			hubs_on += 1
	var hub_total: int = game_state.planet.hubs.size()
	var core_txt: String = "[color=gold]AWAKENED[/color]" if game_state.planet.is_planet_awakened else "Dormant"
	var active: Dictionary = game_state.missions.get_active_mission()
	if active.is_empty():
		mission_label.text = "[color=gold][b]ALL MISSIONS COMPLETE![/b][/color]\nHubs: %d/%d  •  Core: %s" % [hubs_on, hub_total, core_txt]
	else:
		mission_label.text = "[color=aqua][b]Mission %d/%d: %s[/b][/color]\n%s\n[color=yellow]%s  (Reward: +%s)[/color]\nHubs: %d/%d  •  Core: %s" % [
			game_state.missions.get_completed_count() + 1,
			game_state.missions.get_total_count(),
			str(active["title"]),
			str(active["description"]),
			game_state.missions.get_progress_text(game_state),
			EnergySystem.format_joules(float(active["reward_joules"])),
			hubs_on, hub_total, core_txt
		]

func _update_prestige_ui() -> void:
	if ascension_label:
		ascension_label.text = "Ascension #%d • %d Dark Catalysts (x%.1f E / x%.1f Ext)" % [
			game_state.prestige.ascension_count,
			game_state.prestige.dark_catalysts,
			game_state.prestige.get_energy_multiplier(),
			game_state.prestige.get_extraction_multiplier()
		]
	if prestige_info_label:
		prestige_info_label.text = "Lifetime Energy: %s\nCurrent Bonus: x%.1f Reaction Energy, x%.1f Extraction Rate\nReq: Awaken Planetary Core OR reach 1.00 GJ lifetime energy." % [
			EnergySystem.format_joules(game_state.energy.total_lifetime_energy),
			game_state.prestige.get_energy_multiplier(),
			game_state.prestige.get_extraction_multiplier()
		]
	if ascend_button:
		var pending: int = game_state.prestige.calculate_pending_catalysts(game_state)
		if pending > 0:
			ascend_button.text = "Ascend Planet (+%d Dark Catalysts)" % pending
			ascend_button.disabled = false
		else:
			ascend_button.text = "Ascend Planet (Locked)"
			ascend_button.disabled = true

func _update_deposit_directory() -> void:
	if not deposit_directory:
		return
	var lines: Array[String] = []
	for d in game_state.planet.deposits:
		var compass: String = _format_compass_distance(d["position"])
		var elem: String = str(d["element"])
		var locked_tag: String = "" if game_state.is_element_unlocked(elem) else " [color=red](LOCKED)[/color]"
		lines.append("• %s [%s x%.1f] — %s%s" % [d["name"], elem, float(d["richness"]), compass, locked_tag])
	deposit_directory.text = "\n".join(lines)

func _format_compass_distance(target: Vector3) -> String:
	var p: Vector3 = game_state.planet.player_position
	var delta_v := Vector2(target.x - p.x, target.z - p.z)
	var dist: float = delta_v.length()
	if dist < 1.5:
		return "HERE"
	var ns: String = "N" if delta_v.y < -0.5 else ("S" if delta_v.y > 0.5 else "")
	var ew: String = "E" if delta_v.x > 0.5 else ("W" if delta_v.x < -0.5 else "")
	return "%.0fm %s%s" % [dist, ns, ew]

func _update_inventory_ui() -> void:
	if inventory_label:
		var rates: Dictionary = game_state.get_element_rates()
		var lines: Array[String] = []
		for elem_id in inventory.elements.keys():
			var amount: float = inventory.elements[elem_id]
			var display_name: String = ElementData.get_substance_name(elem_id)
			var rate: float = float(rates.get(elem_id, 0.0))
			var rate_txt: String = " (%+.2f/s)" % rate if absf(rate) > 0.001 else ""
			lines.append("• %s (%s): %.1f%s" % [display_name, elem_id, amount, rate_txt])
		if lines.is_empty():
			inventory_label.text = "Inventory empty.\nMine elements above or in 3D with [F]."
		else:
			lines.insert(0, "Capacity: %.1f / %.0f (raw elements)" % [inventory.get_capacity_usage(), inventory.max_capacity])
			inventory_label.text = "\n".join(lines)

	if resource_strip:
		var cap_str: String = "Cap %.0f/%.0f" % [inventory.get_capacity_usage(), inventory.max_capacity]
		var pills: Array[String] = []
		for k in ["H", "O", "C", "S", "Fe", "U", "EX_119", "H2O", "CH4", "H2SO4", "He"]:
			var amt: float = inventory.get_amount(k)
			if amt > 0.05:
				var hex: String = ElementData.get_substance_color(k).lightened(0.25).to_html(false)
				pills.append("[color=#%s]%s:%.0f[/color]" % [hex, k, amt])
		if pills.is_empty():
			resource_strip.text = "[center]%s  |  No elements yet — walk to a crystal & press F[/center]" % cap_str
		else:
			resource_strip.text = "[center]%s  |  %s[/center]" % [cap_str, "  ".join(pills)]

func _play_sfx(sound_id: String, pitch_scale: float = 1.0) -> void:
	if synth_audio:
		synth_audio.play(sound_id, pitch_scale)

func _log(msg: String) -> void:
	if log_box:
		log_box.append_text(msg + "\n")
