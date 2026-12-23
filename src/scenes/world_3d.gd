class_name PlanetWorld3D
extends Node3D

## Playable 3D third-person planetary surface view.
## Renders sculpted vertex-colored terrain, dynamic alien atmosphere, energy
## conduits, articulated chemist avatar, multi-part animated machines/hubs,
## mining laser & CPUParticles3D bursts, floating 3D popups, and ghost build mode.

signal interaction_performed(result: Dictionary)
signal mining_beam_fired(element_id: String)
signal build_mode_changed(active_def_id: String)

const MOVE_SPEED: float = 10.0
const SPRINT_MULTIPLIER: float = 1.65
const TURN_SPEED_RAD: float = 2.2
const HOLD_MINE_INTERVAL: float = 0.35
const BUILD_PREVIEW_DISTANCE: float = 3.8
const TERRAIN_SUBDIVISIONS: int = 64
const TERRAIN_SIZE: float = 144.0

var game_state: GameState
var camera_yaw: float = 0.0
var camera_pitch: float = -0.42
var camera_distance: float = 8.5

var world_env: WorldEnvironment
var sky_material: ProceduralSkyMaterial
var env_resource: Environment
var sun_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var ground_body: StaticBody3D
var terrain_mesh_inst: MeshInstance3D
var rocks_root: Node3D
var conduits_root: Node3D

var player_root: Node3D
var player_Visual: Node3D
var camera_pivot: Node3D
var camera_3d: Camera3D
var deposits_root: Node3D
var hubs_root: Node3D
var machines_root: Node3D
var effects_root: Node3D

# Articulated avatar parts
var _left_leg: MeshInstance3D
var _right_leg: MeshInstance3D
var _left_arm: MeshInstance3D
var _right_arm: MeshInstance3D
var _tank_left_mat: StandardMaterial3D
var _tank_right_mat: StandardMaterial3D
var _thruster_cone: MeshInstance3D
var _mining_beam: MeshInstance3D
var _mining_beam_mat: StandardMaterial3D
var _mining_sparks: CPUParticles3D
var _laser_timer: float = 0.0

# Build ghost state
var _build_def_id: String = ""
var _build_ghost_root: Node3D
var _build_ghost_mat: StandardMaterial3D
var _build_ghost_label: Label3D
var _build_tether: MeshInstance3D

# Tracked scene visuals
var _deposit_nodes: Dictionary = {}  # { deposit_id: Node3D }
var _deposit_rings: Dictionary = {}  # { deposit_id: MeshInstance3D }
var _hub_nodes: Dictionary = {}      # { hub_id: Node3D }
var _hub_cores: Dictionary = {}      # { hub_id: Node3D }
var _hub_core_base_y: Dictionary = {} # { hub_id: float }
var _hub_halos: Dictionary = {}      # { hub_id: Node3D }
var _hub_beacons: Dictionary = {}    # { hub_id: MeshInstance3D }
var _conduit_mats: Dictionary = {}   # { hub_id: StandardMaterial3D }
var _conduit_pulses: Array[Dictionary] = []  # { hub_id, start, end, phase, node }
var _machine_nodes: Dictionary = {}  # { machine_id: Node3D }
var _machine_parts: Dictionary = {}  # { machine_id: Dictionary }
var _reactor_popup_cooldowns: Dictionary = {}  # { machine_id: float }
var _floating_texts: Array[Dictionary] = []
var _world_labels: Array[Label3D] = []
var _gun_muzzle: Marker3D

var sky_spectacle_root: Node3D
var _surge_aura_ring: MeshInstance3D
var cinematic_orbit: bool = false

# Switchable 3D asset theme ("mixed", "kenney", or "procedural")
var asset_theme: String = AssetCatalog.get_active_theme()
var _player_model_root: Node3D
var _player_anim_player: AnimationPlayer
var _player_skeleton: Skeleton3D
var _tail_root: Node3D
var _tail_segments: Array[Node3D] = []
var _player_anim_idle: String = ""
var _player_anim_walk: String = ""
var _player_anim_run: String = ""
var _player_last_anim: String = ""

var _anim_time: float = 0.0
var _walk_phase: float = 0.0
var _is_moving_this_frame: bool = false
var _is_sprinting: bool = false
var _hold_mine_timer: float = 0.0
var _is_headless: bool = false

func _ready() -> void:
	_is_headless = DisplayServer.get_name().to_lower().contains("headless")
	_build_environment()
	_build_sky_spectacle()
	_build_terrain()
	_build_rocks()
	_build_player_and_camera()

	conduits_root = Node3D.new()
	conduits_root.name = "ConduitsRoot"
	add_child(conduits_root)

	deposits_root = Node3D.new()
	deposits_root.name = "DepositsRoot"
	add_child(deposits_root)

	hubs_root = Node3D.new()
	hubs_root.name = "HubsRoot"
	add_child(hubs_root)

	machines_root = Node3D.new()
	machines_root.name = "MachinesRoot"
	add_child(machines_root)

	effects_root = Node3D.new()
	effects_root.name = "EffectsRoot"
	add_child(effects_root)

	_build_mining_effects()
	_build_ghost_rig()

func bind_state(state: GameState) -> void:
	game_state = state
	game_state.planet.player_moved.connect(_on_player_moved)
	game_state.planet.hub_activated.connect(_on_hub_activated)
	game_state.machine_added.connect(_on_machine_added)
	game_state.machine_removed.connect(_on_machine_removed)
	game_state.inventory.capacity_changed.connect(_on_capacity_changed)
	rebuild_from_state()

func rebuild_from_state() -> void:
	if game_state == null:
		return
	_clear_children(conduits_root)
	_clear_children(deposits_root)
	_clear_children(hubs_root)
	_clear_children(machines_root)
	_deposit_nodes.clear()
	_deposit_rings.clear()
	_hub_nodes.clear()
	_hub_cores.clear()
	_hub_core_base_y.clear()
	_hub_halos.clear()
	_hub_beacons.clear()
	_conduit_mats.clear()
	_conduit_pulses.clear()
	_machine_nodes.clear()
	_machine_parts.clear()
	_reactor_popup_cooldowns.clear()
	_world_labels.clear()

	_rebuild_terrain_colors()
	_spawn_energy_conduits()

	for dep in game_state.planet.deposits:
		_spawn_deposit_node(dep)
	for hub_id in game_state.planet.hubs.keys():
		_spawn_hub_node(game_state.planet.hubs[hub_id])
	for m in game_state.machines:
		_spawn_machine_node(m)

	_sync_player_transform()
	_update_tank_visuals()
	_update_atmosphere()

## Switches the active 3D asset theme and cleanly rebuilds world visuals.
func set_asset_theme(theme_id: String) -> void:
	asset_theme = theme_id
	_build_rocks()
	_build_player_visual()
	if game_state != null:
		rebuild_from_state()

func _process(delta: float) -> void:
	_anim_time += delta
	_is_moving_this_frame = false
	_is_sprinting = false

	for r_id in _reactor_popup_cooldowns.keys():
		var rem: float = float(_reactor_popup_cooldowns[r_id]) - delta
		if rem <= 0.0:
			_reactor_popup_cooldowns.erase(r_id)
		else:
			_reactor_popup_cooldowns[r_id] = rem

	if game_state != null:
		if cinematic_orbit:
			rotate_camera_yaw(0.18 * delta)
			_animate_avatar(delta)
			_animate_world(delta)
			_update_laser_effect(delta)
			_update_floating_texts(delta)
			return

		var input_dir := Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			input_dir.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			input_dir.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			input_dir.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			input_dir.x += 1.0

		if Input.is_key_pressed(KEY_Q):
			rotate_camera_yaw(TURN_SPEED_RAD * delta)
		if Input.is_key_pressed(KEY_E):
			rotate_camera_yaw(-TURN_SPEED_RAD * delta)

		_is_sprinting = Input.is_key_pressed(KEY_SHIFT)

		if input_dir.length_squared() > 0.001:
			_is_moving_this_frame = true
			move_in_view_direction(input_dir.normalized(), delta)

		# Hold F to continuously mine nearby deposits
		if Input.is_key_pressed(KEY_F) and not is_in_build_mode():
			_hold_mine_timer += delta
			if _hold_mine_timer >= HOLD_MINE_INTERVAL:
				_hold_mine_timer = 0.0
				var pos: Vector3 = game_state.planet.player_position
				if not game_state.planet.get_nearest_deposit(pos).is_empty():
					interact_at_player()
		else:
			_hold_mine_timer = 0.0

		_animate_avatar(delta)
		_animate_world(delta)
		_update_build_ghost()

	_update_laser_effect(delta)
	_update_floating_texts(delta)

func _unhandled_key_input(event: InputEvent) -> void:
	if game_state == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_F or ke.keycode == KEY_SPACE:
			if is_in_build_mode():
				confirm_build_placement()
			else:
				interact_at_player()

## Moves the player on the XZ plane relative to the current third-person camera yaw.
func move_in_view_direction(input_dir: Vector2, delta: float) -> void:
	if game_state == null:
		return
	var forward := Vector3(sin(camera_yaw), 0.0, cos(camera_yaw))
	var right := Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	var world_dir: Vector3 = (right * input_dir.x + forward * input_dir.y).normalized()
	var speed_mult: float = game_state.tech_tree.get_move_speed_multiplier()
	if _is_sprinting:
		speed_mult *= SPRINT_MULTIPLIER
	game_state.planet.move_player_collided(world_dir * MOVE_SPEED * speed_mult * delta, game_state.machines)
	if player_Visual and world_dir.length_squared() > 0.001:
		var target_yaw: float = atan2(-world_dir.x, -world_dir.z)
		player_Visual.rotation.y = lerp_angle(player_Visual.rotation.y, target_yaw, min(1.0, delta * 12.0))

func set_cinematic_orbit(enabled: bool) -> void:
	cinematic_orbit = enabled
	if cinematic_orbit:
		camera_distance = 14.0
		camera_pitch = -0.45
	else:
		camera_distance = 8.5
		camera_pitch = -0.42
	_apply_camera_offset()

func rotate_camera_yaw(delta_rad: float) -> void:
	camera_yaw += delta_rad
	if camera_pivot:
		camera_pivot.rotation.y = camera_yaw

func rotate_camera_pitch(delta_rad: float) -> void:
	camera_pitch = clamp(camera_pitch + delta_rad, -1.05, -0.16)
	_apply_camera_offset()

func zoom_camera(delta_dist: float) -> void:
	camera_distance = clamp(camera_distance + delta_dist, 4.5, 18.0)
	_apply_camera_offset()

func _apply_camera_offset() -> void:
	if not camera_3d:
		return
	var horiz: float = cos(-camera_pitch) * camera_distance
	var vert: float = sin(-camera_pitch) * camera_distance + 1.4
	camera_3d.position = Vector3(0.0, vert, horiz)
	camera_3d.rotation = Vector3(camera_pitch, 0.0, 0.0)

# --- BUILD GHOST MODE ---

func enter_build_mode(def_id: String) -> void:
	if not MachineCatalog.DEFS.has(def_id):
		return
	_build_def_id = def_id
	if _build_ghost_root:
		_build_ghost_root.visible = true
	_update_build_ghost()
	build_mode_changed.emit(_build_def_id)

func cancel_build_mode() -> void:
	if _build_def_id == "":
		return
	_build_def_id = ""
	if _build_ghost_root:
		_build_ghost_root.visible = false
	if _build_tether:
		_build_tether.visible = false
	build_mode_changed.emit("")

func is_in_build_mode() -> bool:
	return _build_def_id != ""

func get_build_def_id() -> String:
	return _build_def_id

func get_build_preview_position() -> Vector3:
	if game_state == null:
		return Vector3.ZERO
	var yaw: float = player_Visual.rotation.y if player_Visual else camera_yaw
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var p: Vector3 = game_state.planet.player_position + forward * BUILD_PREVIEW_DISTANCE
	return game_state.planet.find_clear_placement(p, game_state.machines)

func get_build_preview_synergy() -> Dictionary:
	if game_state == null or _build_def_id == "":
		return {}
	var def: Dictionary = MachineCatalog.get_def(_build_def_id)
	if str(def.get("type", "")) != "extractor":
		return {}
	return game_state.planet.find_matching_deposit(get_build_preview_position(), str(def.get("element", "")))

func confirm_build_placement() -> Machine:
	if game_state == null or _build_def_id == "":
		return null
	var target_pos: Vector3 = get_build_preview_position()
	var def_id: String = _build_def_id
	var machine: Machine = game_state.build_machine_at(def_id, target_pos)
	if machine != null:
		var y: float = TerrainMath.get_height(target_pos.x, target_pos.z)
		var synergy_note: String = ""
		if machine is AutoExtractor and (machine as AutoExtractor).linked_deposit_id != "":
			synergy_note = " (SYNERGY x%.1f!)" % (machine as AutoExtractor).deposit_bonus_multiplier
		spawn_floating_text(Vector3(target_pos.x, y + 2.2, target_pos.z),
			"+ " + machine.display_name + synergy_note, Color(0.4, 0.95, 1.0))
		cancel_build_mode()
	return machine

# --- INTERACTION ---

## Performs context-sensitive 3D interaction at the player's position:
## 1. If a dormant Alien Hub is in range and can be activated, ignites it.
## 2. Otherwise, mines the nearest elemental deposit in range.
func interact_at_player() -> Dictionary:
	if game_state == null:
		return { "ok": false, "reason": "no_state" }
	var pos: Vector3 = game_state.planet.player_position
	var near_hub: Dictionary = game_state.planet.get_nearest_hub(pos)
	if not near_hub.is_empty() and not bool(near_hub.get("activated", false)):
		var hub_id: String = str(near_hub["id"])
		if game_state.planet.activate_hub(hub_id, game_state, true):
			var hp: Vector3 = near_hub["position"]
			var hy: float = TerrainMath.get_height(hp.x, hp.z)
			spawn_floating_text(Vector3(hp.x, hy + 6.0, hp.z), "HUB ONLINE!", Color(0.3, 1.0, 0.95))
			var res: Dictionary = {
				"ok": true,
				"type": "hub_activated",
				"hub_id": hub_id,
				"hub_name": near_hub["name"]
			}
			interaction_performed.emit(res)
			return res

	var near_dep: Dictionary = game_state.planet.get_nearest_deposit(pos)
	var mine_res: Dictionary = game_state.planet.mine_nearest_deposit(game_state, 2.0)
	mine_res["type"] = "mine"
	if bool(mine_res.get("ok", false)) and not near_dep.is_empty():
		var elem_id: String = str(mine_res.get("element", ""))
		var added: float = float(mine_res.get("added", 0.0))
		var dp: Vector3 = near_dep["position"]
		var dy: float = TerrainMath.get_height(dp.x, dp.z)
		_fire_mining_beam(Vector3(dp.x, dy + 1.2, dp.z), ElementData.get_substance_color(elem_id))
		var jitter_x: float = sin(_anim_time * 13.7) * 0.45
		spawn_floating_text(Vector3(dp.x + jitter_x, dy + 3.7, dp.z), "+%.1f %s" % [added, elem_id],
			ElementData.get_substance_color(elem_id).lightened(0.25))
		game_state.add_surge_charge(3.0)
		mining_beam_fired.emit(elem_id)
	interaction_performed.emit(mine_res)
	return mine_res

## Returns a short HUD string describing the player's 3D coordinates, biome, and nearest target.
func get_proximity_prompt() -> String:
	if game_state == null:
		return ""
	var pos: Vector3 = game_state.planet.player_position
	var biome: String = PlanetGrid.get_biome_at(pos).replace("_", " ").capitalize()
	var coord_str: String = "%s (%.1f, %.1f)" % [biome, pos.x, pos.z]
	if is_in_build_mode():
		var def: Dictionary = MachineCatalog.get_def(_build_def_id)
		var syn: Dictionary = get_build_preview_synergy()
		var syn_txt: String = " [SYNERGY x%.1f: %s]" % [float(syn["richness"]), syn["name"]] if not syn.is_empty() else ""
		return "%s | BUILD: %s (%s)%s — [LMB/F] Place | [Esc/B] Cancel" % [
			coord_str, def.get("name", _build_def_id),
			EnergySystem.format_joules(float(def.get("build_cost_joules", 0.0))), syn_txt
		]
	var dep: Dictionary = game_state.planet.get_nearest_deposit(pos)
	if not dep.is_empty():
		return "%s | Near: %s (%s x%.1f) [Press/Hold F to Mine]" % [
			coord_str, dep["name"], dep["element"], float(dep["richness"])
		]
	var hub: Dictionary = game_state.planet.get_nearest_hub(pos)
	if not hub.is_empty():
		var state_txt: String = "ONLINE" if bool(hub.get("activated", false)) else "Press F to Ignite"
		return "%s | Near Hub: %s [%s]" % [coord_str, hub["name"], state_txt]
	return "%s | WASD Move • Shift Sprint • RMB/Q,E Orbit • Wheel Zoom • F Interact • Tab Deck" % coord_str

# --- FLOATING TEXT POPUPS ---

func spawn_floating_text(world_pos: Vector3, text: String, color: Color = Color.WHITE) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = world_pos
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 46
	lbl.modulate = color
	lbl.outline_size = 8
	if effects_root:
		effects_root.add_child(lbl)
	else:
		add_child(lbl)
	_floating_texts.append({ "node": lbl, "age": 0.0, "lifetime": 1.25, "base_color": color })

func _update_floating_texts(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for item in _floating_texts:
		var age: float = float(item["age"]) + delta
		var life: float = float(item["lifetime"])
		var lbl: Label3D = item["node"]
		if not is_instance_valid(lbl):
			continue
		if age >= life:
			lbl.queue_free()
		else:
			item["age"] = age
			lbl.position.y += delta * 1.4
			var c: Color = item["base_color"]
			c.a = clamp(1.0 - (age / life), 0.0, 1.0)
			lbl.modulate = c
			keep.append(item)
	_floating_texts = keep

# --- 3D SCENE CONSTRUCTION ---

func _build_environment() -> void:
	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	env_resource = Environment.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.05, 0.08, 0.17)
	sky_material.sky_horizon_color = Color(0.24, 0.22, 0.34)
	sky_material.ground_horizon_color = Color(0.14, 0.12, 0.2)
	sky_material.ground_bottom_color = Color(0.06, 0.06, 0.09)
	var sky := Sky.new()
	sky.sky_material = sky_material
	env_resource.sky = sky
	env_resource.background_mode = Environment.BG_SKY
	env_resource.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_resource.ambient_light_energy = 0.42
	env_resource.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_resource.glow_enabled = true
	env_resource.glow_intensity = 0.65
	env_resource.glow_bloom = 0.28
	env_resource.glow_hdr_threshold = 1.05
	env_resource.fog_enabled = true
	env_resource.fog_light_color = Color(0.14, 0.16, 0.24)
	env_resource.fog_density = 0.0052
	world_env.environment = env_resource
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "DirectionalSun"
	sun_light.rotation_degrees = Vector3(-42.0, 38.0, 0.0)
	sun_light.light_color = Color(1.0, 0.88, 0.74)
	sun_light.light_energy = 1.15
	sun_light.shadow_enabled = not _is_headless
	add_child(sun_light)

	fill_light = DirectionalLight3D.new()
	fill_light.name = "RimFillLight"
	fill_light.rotation_degrees = Vector3(-25.0, -142.0, 0.0)
	fill_light.light_color = Color(0.42, 0.68, 1.0)
	fill_light.light_energy = 0.38
	fill_light.shadow_enabled = false
	add_child(fill_light)

func _build_terrain() -> void:
	ground_body = StaticBody3D.new()
	ground_body.name = "PlanetGround"
	terrain_mesh_inst = MeshInstance3D.new()
	terrain_mesh_inst.name = "TerrainMesh"
	var terrain_shader: Shader = load("res://src/shaders/alien_terrain.gdshader") as Shader
	if terrain_shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = terrain_shader
		terrain_mesh_inst.material_override = smat
	else:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.88
		mat.metallic = 0.08
		terrain_mesh_inst.material_override = mat
	ground_body.add_child(terrain_mesh_inst)
	add_child(ground_body)
	_rebuild_terrain_colors()

	# Landing pad glowing ring marker
	var pad_ring := MeshInstance3D.new()
	pad_ring.name = "LandingPadRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 4.6
	torus.outer_radius = 4.95
	pad_ring.mesh = torus
	pad_ring.position = Vector3(0.0, 0.03, 0.0)
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.25, 0.75, 0.95)
	pad_mat.emission_enabled = true
	pad_mat.emission = Color(0.2, 0.7, 0.95) * 0.65
	pad_ring.material_override = pad_mat
	add_child(pad_ring)

func _rebuild_terrain_colors() -> void:
	if terrain_mesh_inst == null:
		return
	var awakened_ratio: float = _get_awakened_ratio()
	var n: int = TERRAIN_SUBDIVISIONS
	var half: float = TERRAIN_SIZE * 0.5
	var step: float = TERRAIN_SIZE / float(n)

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	for iz in (n + 1):
		var z: float = -half + float(iz) * step
		for ix in (n + 1):
			var x: float = -half + float(ix) * step
			var y: float = TerrainMath.get_height(x, z)
			verts.append(Vector3(x, y, z))
			normals.append(TerrainMath.get_normal(x, z))
			colors.append(TerrainMath.get_biome_color(x, z, awakened_ratio))

	var stride: int = n + 1
	for iz in n:
		for ix in n:
			var a: int = iz * stride + ix
			var b: int = a + 1
			var c: int = a + stride
			var d: int = c + 1
			indices.append(a)
			indices.append(b)
			indices.append(c)
			indices.append(b)
			indices.append(d)
			indices.append(c)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	terrain_mesh_inst.mesh = mesh

func _build_rocks() -> void:
	if rocks_root == null:
		rocks_root = Node3D.new()
		rocks_root.name = "BasaltRocks"
		add_child(rocks_root)
	else:
		_clear_children(rocks_root)

	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.22, 0.24, 0.29)
	rock_mat.roughness = 0.94

	var rock_slots := ["rock_a", "rock_b", "rock_c"]
	var idx: int = 0
	for rock_spec in TerrainMath.get_rock_positions():
		var rp: Vector3 = rock_spec["pos"]
		var h: float = float(rock_spec["height"])
		var slot: String = rock_slots[idx % rock_slots.size()]
		idx += 1
		var asset_rock: Node3D = AssetCatalog.instantiate_slot(asset_theme, slot, clamp(h * 0.85, 1.4, 5.2))
		if asset_rock != null:
			asset_rock.position = Vector3(rp.x, rp.y - 0.12, rp.z)
			asset_rock.rotation = Vector3(0.0, float((rock_spec["rot"] as Vector3).y), 0.0)
			rocks_root.add_child(asset_rock)
		else:
			var spire := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = float(rock_spec["top_radius"])
			cyl.bottom_radius = float(rock_spec["radius"])
			cyl.height = h
			cyl.radial_segments = 6
			spire.mesh = cyl
			spire.position = Vector3(rp.x, rp.y + h * 0.42, rp.z)
			spire.rotation = rock_spec["rot"]
			spire.material_override = rock_mat
			rocks_root.add_child(spire)

func _is_near_pad(x: float, z: float, min_dist: float) -> bool:
	if Vector2(x, z).length() < min_dist + 2.0:
		return true
	for d in PlanetGrid.DEPOSIT_DEFS:
		var dp: Vector3 = d["position"]
		if Vector2(x - dp.x, z - dp.z).length() < min_dist:
			return true
	for hub_id in PlanetGrid.HUB_DEFS.keys():
		var hp: Vector3 = PlanetGrid.HUB_DEFS[hub_id]["position"]
		if Vector2(x - hp.x, z - hp.z).length() < min_dist + 1.0:
			return true
	return false

func _build_player_and_camera() -> void:
	player_root = Node3D.new()
	player_root.name = "PlayerRoot"
	add_child(player_root)

	player_Visual = Node3D.new()
	player_Visual.name = "PlayerVisual"
	player_root.add_child(player_Visual)

	_build_player_visual()

	# Catalytic Surge golden energy aura ring (visible only while Surge is active)
	_surge_aura_ring = MeshInstance3D.new()
	_surge_aura_ring.name = "SurgeAuraRing"
	var aura_torus := TorusMesh.new()
	aura_torus.inner_radius = 0.88
	aura_torus.outer_radius = 1.02
	_surge_aura_ring.mesh = aura_torus
	_surge_aura_ring.position = Vector3(0.0, 0.25, 0.0)
	var aura_mat := StandardMaterial3D.new()
	aura_mat.albedo_color = Color(1.0, 0.86, 0.2, 0.78)
	aura_mat.emission_enabled = true
	aura_mat.emission = Color(1.0, 0.82, 0.15) * 2.1
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_surge_aura_ring.material_override = aura_mat
	_surge_aura_ring.visible = false
	player_root.add_child(_surge_aura_ring)

	# Over-the-shoulder Third-Person Camera Rig
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	player_root.add_child(camera_pivot)

	camera_3d = Camera3D.new()
	camera_3d.name = "ThirdPersonCamera"
	camera_3d.fov = 62.0
	camera_3d.current = true
	camera_pivot.add_child(camera_3d)
	_apply_camera_offset()

func _build_player_visual() -> void:
	if player_Visual == null:
		return
	_clear_children(player_Visual)
	_left_leg = null
	_right_leg = null
	_left_arm = null
	_right_arm = null
	_tank_left_mat = null
	_tank_right_mat = null
	_thruster_cone = null
	_gun_muzzle = null
	_player_model_root = null
	_player_anim_player = null
	_player_skeleton = null
	_tail_root = null
	_tail_segments.clear()
	_player_anim_idle = ""
	_player_anim_walk = ""
	_player_anim_run = ""
	_player_last_anim = ""

	# Jetpack sprint thruster cone shared by both asset and procedural avatars
	_thruster_cone = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.18
	cone.bottom_radius = 0.02
	cone.height = 0.65
	_thruster_cone.mesh = cone
	_thruster_cone.position = Vector3(0.0, 0.68, 0.34)
	var th_mat := StandardMaterial3D.new()
	th_mat.albedo_color = Color(0.3, 0.9, 1.0, 0.8)
	th_mat.emission_enabled = true
	th_mat.emission = Color(0.3, 0.9, 1.0) * 2.2
	th_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_thruster_cone.material_override = th_mat
	_thruster_cone.visible = false
	player_Visual.add_child(_thruster_cone)

	# Try curated 3D asset model first
	var asset_avatar: Node3D = AssetCatalog.instantiate_slot(asset_theme, "player")
	if asset_avatar != null:
		_player_model_root = asset_avatar
		player_Visual.add_child(asset_avatar)
		var avatar_h: float = AssetCatalog.get_slot_top_y(asset_avatar, 1.85)
		var is_panda: bool = asset_avatar.has_meta("is_red_panda")
		_gun_muzzle = Marker3D.new()
		_gun_muzzle.position = Vector3(0.28, 0.72, -0.45) if is_panda else Vector3(0.35, min(1.05, avatar_h * 0.58), -0.58)
		player_Visual.add_child(_gun_muzzle)
		if is_panda:
			_thruster_cone.position = Vector3(0.0, 0.56, 0.28)
			_thruster_cone.scale = Vector3.ONE * 0.72
			_player_skeleton = AssetCatalog.apply_red_panda_proportions(asset_avatar)
			_build_red_panda_tail()

		_player_anim_player = AssetCatalog.find_animation_player(asset_avatar)
		if _player_anim_player != null:
			var clips: PackedStringArray = _player_anim_player.get_animation_list()
			_player_anim_idle = _pick_anim(clips, ["Idle_Gun", "Idle", "idle"])
			_player_anim_walk = _pick_anim(clips, ["Walk_Gun", "Walk", "walk"])
			_player_anim_run = _pick_anim(clips, ["Run_Gun", "Run", "sprint", "walk"])
			if _player_anim_idle != "":
				_player_anim_player.play(_player_anim_idle)
				_player_last_anim = _player_anim_idle
		return

	# Procedural fallback avatar
	var suit_mat := StandardMaterial3D.new()
	suit_mat.albedo_color = Color(0.92, 0.94, 0.98)
	suit_mat.roughness = 0.42

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.16, 0.19, 0.25)
	dark_mat.roughness = 0.6

	var torso := MeshInstance3D.new()
	var t_box := BoxMesh.new()
	t_box.size = Vector3(0.68, 0.72, 0.42)
	torso.mesh = t_box
	torso.position = Vector3(0.0, 1.02, 0.0)
	torso.material_override = suit_mat
	player_Visual.add_child(torso)

	var helmet := MeshInstance3D.new()
	var h_sph := SphereMesh.new()
	h_sph.radius = 0.32
	h_sph.height = 0.64
	helmet.mesh = h_sph
	helmet.position = Vector3(0.0, 1.62, 0.0)
	helmet.material_override = suit_mat
	player_Visual.add_child(helmet)

	var collar := MeshInstance3D.new()
	var col_cyl := CylinderMesh.new()
	col_cyl.top_radius = 0.34
	col_cyl.bottom_radius = 0.35
	col_cyl.height = 0.1
	collar.mesh = col_cyl
	collar.position = Vector3(0.0, 1.4, 0.0)
	collar.material_override = dark_mat
	player_Visual.add_child(collar)

	var rear_band := MeshInstance3D.new()
	var rb_box := BoxMesh.new()
	rb_box.size = Vector3(0.56, 0.12, 0.22)
	rear_band.mesh = rb_box
	rear_band.position = Vector3(0.0, 1.62, 0.22)
	rear_band.material_override = dark_mat
	player_Visual.add_child(rear_band)

	var visor := MeshInstance3D.new()
	var v_box := BoxMesh.new()
	v_box.size = Vector3(0.46, 0.22, 0.24)
	visor.mesh = v_box
	visor.position = Vector3(0.0, 1.62, -0.24)
	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = Color(0.2, 0.92, 1.0)
	visor_mat.emission_enabled = true
	visor_mat.emission = Color(0.2, 0.92, 1.0) * 1.1
	visor.material_override = visor_mat
	player_Visual.add_child(visor)

	_tank_left_mat = StandardMaterial3D.new()
	_tank_left_mat.albedo_color = Color(0.2, 0.85, 1.0)
	_tank_left_mat.emission_enabled = true
	_tank_left_mat.emission = Color(0.2, 0.85, 1.0) * 0.2
	_tank_right_mat = _tank_left_mat.duplicate()

	for side in [-1.0, 1.0]:
		var tank := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 0.13
		tc.bottom_radius = 0.13
		tc.height = 0.56
		tank.mesh = tc
		tank.position = Vector3(side * 0.18, 1.06, 0.3)
		tank.material_override = _tank_left_mat if side < 0.0 else _tank_right_mat
		player_Visual.add_child(tank)

	_left_leg = _make_limb(Vector3(0.22, 0.66, 0.24), Vector3(-0.18, 0.33, 0.0), dark_mat)
	_right_leg = _make_limb(Vector3(0.22, 0.66, 0.24), Vector3(0.18, 0.33, 0.0), dark_mat)
	_left_arm = _make_limb(Vector3(0.18, 0.58, 0.18), Vector3(-0.46, 1.02, 0.0), suit_mat)
	_right_arm = _make_limb(Vector3(0.18, 0.58, 0.18), Vector3(0.46, 1.02, 0.0), suit_mat)
	player_Visual.add_child(_left_leg)
	player_Visual.add_child(_right_leg)
	player_Visual.add_child(_left_arm)
	player_Visual.add_child(_right_arm)

	for side in [-1.0, 1.0]:
		var pauldron := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.26, 0.16, 0.3)
		pauldron.mesh = pb
		pauldron.position = Vector3(side * 0.44, 1.32, 0.0)
		pauldron.material_override = dark_mat
		player_Visual.add_child(pauldron)

		var boot := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(0.25, 0.16, 0.34)
		boot.mesh = bb
		boot.position = Vector3(0.0, -0.26, -0.05)
		boot.material_override = dark_mat
		if side < 0.0:
			_left_leg.add_child(boot)
		else:
			_right_leg.add_child(boot)

	var rifle := MeshInstance3D.new()
	var rf_box := BoxMesh.new()
	rf_box.size = Vector3(0.12, 0.16, 0.62)
	rifle.mesh = rf_box
	rifle.position = Vector3(0.04, -0.1, -0.28)
	rifle.material_override = dark_mat
	_right_arm.add_child(rifle)

	var muzzle_tip := MeshInstance3D.new()
	var mt_sph := SphereMesh.new()
	mt_sph.radius = 0.065
	mt_sph.height = 0.13
	muzzle_tip.mesh = mt_sph
	muzzle_tip.position = Vector3(0.0, 0.0, -0.34)
	muzzle_tip.material_override = visor_mat
	rifle.add_child(muzzle_tip)

	_gun_muzzle = Marker3D.new()
	_gun_muzzle.position = Vector3(0.0, 0.0, -0.36)
	rifle.add_child(_gun_muzzle)

static func _pick_anim(clips: PackedStringArray, candidates: Array) -> String:
	for cand in candidates:
		for c in clips:
			if str(c).to_lower() == str(cand).to_lower():
				return str(c)
	return ""

func _build_red_panda_tail() -> void:
	if player_Visual == null:
		return
	_tail_root = Node3D.new()
	_tail_root.name = "RedPandaTail"
	_tail_root.position = Vector3(0.0, 0.38, 0.14)
	player_Visual.add_child(_tail_root)

	var rust_mat := StandardMaterial3D.new()
	rust_mat.albedo_color = Color(0.76, 0.33, 0.14)
	rust_mat.roughness = 0.92

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.22, 0.12, 0.08)
	dark_mat.roughness = 0.94

	var specs := [
		{ "r": 0.095, "zs": 1.25, "step": 0.10, "pitch": -4.0,  "dark": false },
		{ "r": 0.125, "zs": 1.25, "step": 0.12, "pitch": 4.0,   "dark": true },
		{ "r": 0.150, "zs": 1.25, "step": 0.13, "pitch": 10.0,  "dark": false },
		{ "r": 0.158, "zs": 1.25, "step": 0.13, "pitch": 8.0,   "dark": true },
		{ "r": 0.142, "zs": 1.25, "step": 0.12, "pitch": 8.0,   "dark": false },
		{ "r": 0.118, "zs": 1.25, "step": 0.11, "pitch": 5.0,   "dark": true },
		{ "r": 0.088, "zs": 1.35, "step": 0.10, "pitch": 3.0,   "dark": true },
	]

	var parent_node: Node3D = _tail_root
	for i in specs.size():
		var sp: Dictionary = specs[i]
		var seg := Node3D.new()
		seg.name = "TailSeg_%d" % i
		var step_z: float = float(sp["step"])
		seg.position = Vector3(0.0, 0.0, step_z if i > 0 else 0.0)
		var base_pitch: float = deg_to_rad(float(sp["pitch"]))
		seg.rotation.x = base_pitch
		seg.set_meta("base_pitch", base_pitch)
		parent_node.add_child(seg)

		var puff := MeshInstance3D.new()
		var sph := SphereMesh.new()
		var r: float = float(sp["r"])
		sph.radius = r
		sph.height = r * 2.0
		sph.radial_segments = 10
		sph.rings = 6
		puff.mesh = sph
		puff.scale = Vector3(1.0, 0.94, float(sp["zs"]))
		puff.position = Vector3(0.0, 0.0, step_z * 0.45)
		puff.material_override = dark_mat if bool(sp["dark"]) else rust_mat
		seg.add_child(puff)

		_tail_segments.append(seg)
		parent_node = seg

func _make_limb(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	inst.mesh = box
	inst.position = pos
	inst.material_override = mat
	return inst

func _build_mining_effects() -> void:
	_mining_beam = MeshInstance3D.new()
	_mining_beam.name = "MiningLaserBeam"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.06
	cyl.height = 1.0
	_mining_beam.mesh = cyl
	_mining_beam_mat = StandardMaterial3D.new()
	_mining_beam_mat.albedo_color = Color(0.3, 0.95, 1.0)
	_mining_beam_mat.emission_enabled = true
	_mining_beam_mat.emission = Color(0.3, 0.95, 1.0) * 2.5
	_mining_beam.material_override = _mining_beam_mat
	_mining_beam.visible = false
	effects_root.add_child(_mining_beam)

	_mining_sparks = CPUParticles3D.new()
	_mining_sparks.name = "MiningSparks"
	_mining_sparks.emitting = false
	_mining_sparks.one_shot = true
	_mining_sparks.amount = 16
	_mining_sparks.lifetime = 0.48
	_mining_sparks.explosiveness = 0.88
	_mining_sparks.spread = 120.0
	_mining_sparks.initial_velocity_min = 2.0
	_mining_sparks.initial_velocity_max = 5.4
	var p_mesh := SphereMesh.new()
	p_mesh.radial_segments = 4
	p_mesh.rings = 2
	p_mesh.radius = 0.075
	p_mesh.height = 0.15
	_mining_sparks.mesh = p_mesh
	_mining_sparks.material_override = _make_additive_particle_material()
	effects_root.add_child(_mining_sparks)

func _fire_mining_beam(target_pos: Vector3, color: Color) -> void:
	if player_root == null or _mining_beam == null:
		return
	var origin: Vector3 = _gun_muzzle.global_position if (_gun_muzzle != null and _gun_muzzle.is_inside_tree()) \
		else player_root.position + Vector3(0.0, 1.15, 0.0)
	_position_beam_between(_mining_beam, origin, target_pos, 0.055)
	_mining_beam_mat.albedo_color = color.lightened(0.2)
	_mining_beam_mat.emission = color * 2.4
	_mining_beam.visible = true
	_laser_timer = 0.22

	if _mining_sparks:
		_mining_sparks.position = target_pos
		_mining_sparks.color = color.lightened(0.3)
		_mining_sparks.restart()
		_mining_sparks.emitting = true

func _update_laser_effect(delta: float) -> void:
	if _laser_timer > 0.0:
		_laser_timer -= delta
		if _laser_timer <= 0.0 and _mining_beam:
			_mining_beam.visible = false

func _build_ghost_rig() -> void:
	_build_ghost_root = Node3D.new()
	_build_ghost_root.name = "BuildGhost"
	_build_ghost_root.visible = false

	_build_ghost_mat = StandardMaterial3D.new()
	_build_ghost_mat.albedo_color = Color(0.25, 0.9, 1.0, 0.45)
	_build_ghost_mat.emission_enabled = true
	_build_ghost_mat.emission = Color(0.25, 0.9, 1.0) * 0.9
	_build_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.65
	cyl.bottom_radius = 0.78
	cyl.height = 1.6
	body.mesh = cyl
	body.position = Vector3(0.0, 0.8, 0.0)
	body.material_override = _build_ghost_mat
	_build_ghost_root.add_child(body)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.05
	ring.mesh = torus
	ring.position = Vector3(0.0, 0.06, 0.0)
	ring.material_override = _build_ghost_mat
	_build_ghost_root.add_child(ring)

	_build_ghost_label = Label3D.new()
	_build_ghost_label.position = Vector3(0.0, 2.2, 0.0)
	_build_ghost_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_build_ghost_label.font_size = 40
	_build_ghost_root.add_child(_build_ghost_label)

	effects_root.add_child(_build_ghost_root)

	_build_tether = MeshInstance3D.new()
	var t_cyl := CylinderMesh.new()
	t_cyl.top_radius = 0.05
	t_cyl.bottom_radius = 0.05
	t_cyl.height = 1.0
	_build_tether.mesh = t_cyl
	var t_mat := StandardMaterial3D.new()
	t_mat.albedo_color = Color(1.0, 0.85, 0.2)
	t_mat.emission_enabled = true
	t_mat.emission = Color(1.0, 0.85, 0.2) * 1.8
	_build_tether.material_override = t_mat
	_build_tether.visible = false
	effects_root.add_child(_build_tether)

func _update_build_ghost() -> void:
	if not is_in_build_mode() or _build_ghost_root == null:
		return
	var p: Vector3 = get_build_preview_position()
	var py: float = TerrainMath.get_height(p.x, p.z)
	_build_ghost_root.position = Vector3(p.x, py, p.z)
	var def: Dictionary = MachineCatalog.get_def(_build_def_id)
	var syn: Dictionary = get_build_preview_synergy()
	var affordable: bool = game_state.energy.has_energy(MachineCatalog.get_build_cost(_build_def_id)) \
		and game_state.is_machine_unlocked(_build_def_id)

	var col: Color
	if not affordable:
		col = Color(1.0, 0.28, 0.28, 0.45)
	elif not syn.is_empty():
		col = Color(1.0, 0.88, 0.22, 0.55)
	else:
		col = Color(0.25, 0.92, 1.0, 0.45)
	_build_ghost_mat.albedo_color = col
	_build_ghost_mat.emission = Color(col.r, col.g, col.b) * 0.9
	_build_ghost_label.modulate = Color(col.r, col.g, col.b).lightened(0.3)

	if not syn.is_empty():
		_build_ghost_label.text = "%s [SYNERGY x%.1f]" % [def.get("name", ""), float(syn["richness"])]
		var dp: Vector3 = syn["position"]
		_position_beam_between(_build_tether, Vector3(p.x, py + 0.8, p.z),
			Vector3(dp.x, TerrainMath.get_height(dp.x, dp.z) + 0.9, dp.z), 0.05)
		_build_tether.visible = true
	else:
		_build_ghost_label.text = "%s%s" % [def.get("name", ""), "" if affordable else " [INSUFFICIENT ENERGY]"]
		_build_tether.visible = false

# --- ENERGY CONDUITS ---

func _spawn_energy_conduits() -> void:
	if game_state == null or not game_state.planet.hubs.has("planetary_core"):
		return
	var core_pos: Vector3 = game_state.planet.hubs["planetary_core"]["position"]
	for hub_id in game_state.planet.hubs.keys():
		if hub_id == "planetary_core":
			continue
		var h: Dictionary = game_state.planet.hubs[hub_id]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.22, 0.26, 0.34)
		_conduit_mats[hub_id] = mat

		var start_p: Vector3 = h["position"]
		var segs: int = 24
		var collar_mat := StandardMaterial3D.new()
		collar_mat.albedo_color = Color(0.28, 0.34, 0.42)
		collar_mat.metallic = 0.65
		for i in segs:
			var t0: float = float(i) / float(segs)
			var t1: float = float(i + 1) / float(segs)
			var p0: Vector3 = start_p.lerp(core_pos, t0)
			var p1: Vector3 = start_p.lerp(core_pos, t1)
			p0.y = TerrainMath.get_height(p0.x, p0.z) + 0.14
			p1.y = TerrainMath.get_height(p1.x, p1.z) + 0.14
			var beam := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.13
			cyl.bottom_radius = 0.13
			cyl.height = 1.0
			beam.mesh = cyl
			beam.material_override = mat
			conduits_root.add_child(beam)
			_position_beam_between(beam, p0, p1, 0.13)
			if i > 0 and i % 4 == 0:
				var j_ring := MeshInstance3D.new()
				var jb := BoxMesh.new()
				jb.size = Vector3(0.36, 0.34, 0.36)
				j_ring.mesh = jb
				j_ring.position = p0
				j_ring.material_override = collar_mat
				conduits_root.add_child(j_ring)

		# Spawn 2 traveling plasma energy pulse orbs per conduit
		var pulse_mat := StandardMaterial3D.new()
		pulse_mat.albedo_color = Color(0.55, 0.98, 1.0)
		pulse_mat.emission_enabled = true
		pulse_mat.emission = Color(0.35, 0.95, 1.0) * 2.6
		for orb_idx in 2:
			var orb := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.28
			sph.height = 0.56
			orb.mesh = sph
			orb.material_override = pulse_mat
			orb.visible = game_state.planet.is_hub_activated(hub_id)
			conduits_root.add_child(orb)
			_conduit_pulses.append({
				"hub_id": hub_id,
				"start": start_p,
				"end": core_pos,
				"phase": float(orb_idx) * 0.5,
				"node": orb
			})
		_refresh_conduit_visual(hub_id)

func _refresh_conduit_visual(hub_id: String) -> void:
	if not _conduit_mats.has(hub_id) or game_state == null:
		return
	var mat: StandardMaterial3D = _conduit_mats[hub_id]
	var active: bool = game_state.planet.is_hub_activated(hub_id)
	if active:
		mat.albedo_color = Color(0.2, 0.95, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.15, 0.9, 1.0) * 1.4
	else:
		mat.albedo_color = Color(0.22, 0.26, 0.34)
		mat.emission_enabled = false

# --- DEPOSITS, HUBS & MACHINES ---

func _spawn_deposit_node(dep: Dictionary) -> void:
	var dep_id: String = str(dep["id"])
	var root := Node3D.new()
	root.name = dep_id
	var dp: Vector3 = dep["position"]
	root.position = Vector3(dp.x, TerrainMath.get_height(dp.x, dp.z), dp.z)

	var col: Color = _element_color(str(dep["element"]))
	var top_y: float = 2.6

	var asset_crystal: Node3D = AssetCatalog.instantiate_slot(asset_theme, "deposit_crystal", -1.0, col)
	var base_tint: Color = col if asset_theme == "kenney" else Color(0, 0, 0, 0)
	var asset_base: Node3D = AssetCatalog.instantiate_slot(asset_theme, "deposit_base", -1.0, base_tint)
	if asset_crystal != null:
		root.add_child(asset_crystal)
		if asset_base != null:
			asset_base.position = Vector3(-1.02, 0.0, 0.68)
			root.add_child(asset_base)
		var prop: Node3D = AssetCatalog.instantiate_slot(asset_theme, "deposit_prop")
		if prop != null:
			prop.position = Vector3(1.18, 0.0, 0.68)
			root.add_child(prop)
		top_y = AssetCatalog.get_slot_top_y(asset_crystal, 2.0)
	else:
		# Rock pedestal base fallback
		var rock := MeshInstance3D.new()
		var r_cyl := CylinderMesh.new()
		r_cyl.top_radius = 1.15
		r_cyl.bottom_radius = 1.55
		r_cyl.height = 0.45
		r_cyl.radial_segments = 7
		rock.mesh = r_cyl
		rock.position = Vector3(0.0, 0.2, 0.0)
		var rock_mat := StandardMaterial3D.new()
		rock_mat.albedo_color = Color(0.2, 0.22, 0.27)
		rock_mat.roughness = 0.92
		rock.material_override = rock_mat
		root.add_child(rock)

		# Clustered glowing crystal shards
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col * 0.75
		mat.roughness = 0.2
		mat.metallic = 0.15

		var shard_offsets := [
			{ "pos": Vector3(0.0, 1.25, 0.0), "rot": Vector3(0.05, 0.2, 0.06), "h": 2.4, "b": 0.42 },
			{ "pos": Vector3(-0.55, 0.85, 0.3), "rot": Vector3(0.28, 0.8, 0.35), "h": 1.65, "b": 0.28 },
			{ "pos": Vector3(0.5, 0.9, -0.25), "rot": Vector3(-0.22, 1.4, -0.3), "h": 1.8, "b": 0.3 },
			{ "pos": Vector3(0.18, 0.72, 0.55), "rot": Vector3(0.32, 2.2, -0.15), "h": 1.35, "b": 0.24 }
		]
		for so in shard_offsets:
			var shard := MeshInstance3D.new()
			var sc := CylinderMesh.new()
			sc.top_radius = 0.05
			sc.bottom_radius = float(so["b"])
			sc.height = float(so["h"])
			sc.radial_segments = 5
			shard.mesh = sc
			shard.position = so["pos"]
			shard.rotation = so["rot"]
			shard.material_override = mat
			root.add_child(shard)

	# Rising ambient element vapor particles (additive glowing energy motes)
	var vapor := CPUParticles3D.new()
	vapor.amount = 8
	vapor.lifetime = 2.1
	vapor.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	vapor.emission_sphere_radius = 0.65
	vapor.direction = Vector3(0.0, 1.0, 0.0)
	vapor.spread = 22.0
	vapor.initial_velocity_min = 0.45
	vapor.initial_velocity_max = 1.05
	vapor.gravity = Vector3(0.0, 0.32, 0.0)
	vapor.color = col.lightened(0.25)
	var v_mesh := SphereMesh.new()
	v_mesh.radial_segments = 4
	v_mesh.rings = 2
	v_mesh.radius = 0.075
	v_mesh.height = 0.15
	vapor.mesh = v_mesh
	vapor.material_override = _make_additive_particle_material()
	vapor.position = Vector3(0.0, 1.2, 0.0)
	root.add_child(vapor)

	# Pulsing proximity ring
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.0
	torus.outer_radius = 2.22
	ring.mesh = torus
	ring.position = Vector3(0.0, 0.06, 0.0)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = col
	ring_mat.emission_enabled = true
	ring_mat.emission = col * 1.4
	ring.material_override = ring_mat
	ring.visible = false
	root.add_child(ring)
	_deposit_rings[dep_id] = ring

	var lbl := Label3D.new()
	lbl.text = "%s [%s x%.1f]" % [dep["name"], dep["element"], float(dep["richness"])]
	lbl.position = Vector3(0.0, top_y + 0.55, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.0036
	lbl.font_size = 40
	lbl.modulate = col.lightened(0.35)
	root.add_child(lbl)
	_world_labels.append(lbl)

	deposits_root.add_child(root)
	_deposit_nodes[dep_id] = root

func _spawn_hub_node(hub: Dictionary) -> void:
	var hub_id: String = str(hub["id"])
	var is_core: bool = bool(hub.get("is_core", false))
	var root := Node3D.new()
	root.name = hub_id
	var hp: Vector3 = hub["position"]
	root.position = Vector3(hp.x, TerrainMath.get_height(hp.x, hp.z), hp.z)

	var core_base_y: float = 0.0
	var asset_hub: Node3D = AssetCatalog.instantiate_slot(asset_theme, "hub_core" if is_core else "hub_minor")
	if asset_hub != null:
		root.add_child(asset_hub)
		core_base_y = AssetCatalog.get_slot_top_y(asset_hub, 4.2) + (1.6 if is_core else 1.35)
	else:
		# Stepped obsidian monolith base fallback
		var base := MeshInstance3D.new()
		base.name = "PylonMesh"
		var b_box := BoxMesh.new()
		b_box.size = Vector3(3.4, 1.4, 3.4) if is_core else Vector3(2.2, 1.0, 2.2)
		base.mesh = b_box
		base.position = Vector3(0.0, b_box.size.y * 0.5, 0.0)
		root.add_child(base)

		var mid := MeshInstance3D.new()
		mid.name = "MidPylon"
		var m_box := BoxMesh.new()
		m_box.size = Vector3(2.1, 3.2, 2.1) if is_core else Vector3(1.3, 2.2, 1.3)
		mid.mesh = m_box
		mid.position = Vector3(0.0, b_box.size.y + m_box.size.y * 0.5, 0.0)
		root.add_child(mid)
		core_base_y = (b_box.size.y + m_box.size.y) + 1.65

	# Floating rotating octahedron crystal core
	var core := MeshInstance3D.new()
	core.name = "FloatingCore"
	var c_sph := SphereMesh.new()
	c_sph.radial_segments = 4
	c_sph.rings = 2
	c_sph.radius = 1.15 if is_core else 0.72
	c_sph.height = 2.3 if is_core else 1.45
	core.mesh = c_sph
	core.position = Vector3(0.0, core_base_y, 0.0)
	root.add_child(core)
	_hub_cores[hub_id] = core
	_hub_core_base_y[hub_id] = core.position.y

	# Rotating energy halo
	var halo := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.65 if is_core else 1.05
	torus.outer_radius = 1.85 if is_core else 1.2
	halo.mesh = torus
	halo.position = core.position
	halo.rotation_degrees = Vector3(72.0, 0.0, 0.0)
	root.add_child(halo)
	_hub_halos[hub_id] = halo

	# Sky beacon beam (shown when online)
	var beacon := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.55 if is_core else 0.28
	bc.bottom_radius = 0.8 if is_core else 0.42
	bc.height = 46.0
	beacon.mesh = bc
	beacon.position = Vector3(0.0, core.position.y + 23.0, 0.0)
	beacon.visible = false
	root.add_child(beacon)
	_hub_beacons[hub_id] = beacon

	var lbl := Label3D.new()
	lbl.name = "HubLabel"
	lbl.position = Vector3(0.0, core.position.y + 2.1, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.0036
	lbl.font_size = 46
	root.add_child(lbl)
	_world_labels.append(lbl)

	hubs_root.add_child(root)
	_hub_nodes[hub_id] = root
	_refresh_hub_visual(hub_id)

func _refresh_hub_visual(hub_id: String) -> void:
	if not _hub_nodes.has(hub_id) or game_state == null:
		return
	var root: Node3D = _hub_nodes[hub_id]
	var hub: Dictionary = game_state.planet.hubs[hub_id]
	var active: bool = bool(hub.get("activated", false))
	var is_core: bool = bool(hub.get("is_core", false))
	var pylon: MeshInstance3D = root.get_node_or_null("PylonMesh") as MeshInstance3D
	var mid: MeshInstance3D = root.get_node_or_null("MidPylon") as MeshInstance3D
	var core: MeshInstance3D = _hub_cores[hub_id]
	var halo: MeshInstance3D = _hub_halos[hub_id]
	var beacon: MeshInstance3D = _hub_beacons[hub_id]
	var lbl: Label3D = root.get_node("HubLabel") as Label3D

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.24, 0.26, 0.34) if active else Color(0.18, 0.19, 0.24)
	stone_mat.roughness = 0.65
	if pylon != null:
		pylon.material_override = stone_mat
	if mid != null:
		mid.material_override = stone_mat

	var glow_mat := StandardMaterial3D.new()
	if active:
		var glow := Color(1.0, 0.85, 0.25) if is_core else Color(0.2, 0.95, 1.0)
		glow_mat.albedo_color = glow
		glow_mat.emission_enabled = true
		glow_mat.emission = glow * 1.6
		var beacon_mat := StandardMaterial3D.new()
		beacon_mat.albedo_color = Color(glow.r, glow.g, glow.b, 0.26)
		beacon_mat.emission_enabled = true
		beacon_mat.emission = glow * 1.3
		beacon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beacon.material_override = beacon_mat
		beacon.visible = true
		lbl.text = "%s [ONLINE +%s]" % [hub["name"], EnergySystem.format_watts(float(hub["passive_power_watts"]))]
		lbl.modulate = glow
	else:
		glow_mat.albedo_color = Color(0.45, 0.32, 0.28)
		glow_mat.emission_enabled = true
		glow_mat.emission = Color(0.65, 0.28, 0.18) * 0.45
		beacon.visible = false
		lbl.text = "%s [DORMANT]" % hub["name"]
		lbl.modulate = Color(0.9, 0.56, 0.44)

	core.material_override = glow_mat
	halo.material_override = glow_mat
	_refresh_conduit_visual(hub_id)

func _spawn_machine_node(machine: Machine) -> void:
	if machine.world_position == Vector3.ZERO and game_state != null:
		var idx: int = max(0, machine.id - 1)
		var angle: float = float(idx) * 1.15
		var radius: float = 2.8 + float(idx / 6) * 1.8
		var p: Vector3 = game_state.planet.player_position
		var candidate := Vector3(p.x + cos(angle) * radius, 0.0, p.z + sin(angle) * radius)
		machine.world_position = game_state.planet.find_clear_placement(candidate, game_state.machines)
		game_state.sync_machine_synergy(machine)

	var root := Node3D.new()
	root.name = "Machine_%d" % machine.id
	var my: float = TerrainMath.get_height(machine.world_position.x, machine.world_position.z)
	root.position = Vector3(machine.world_position.x, my, machine.world_position.z)

	var parts: Dictionary = {}
	var def: Dictionary = MachineCatalog.get_def(machine.def_id)
	var tier_num: int = clamp(int(def.get("tier", 0)) + 1, 1, 4)
	var slot_name: String = ("extractor_t%d" if machine is AutoExtractor else "reactor_t%d") % tier_num
	var asset_machine: Node3D = AssetCatalog.instantiate_slot(asset_theme, slot_name)
	var top_y: float = 1.9

	var beacon := MeshInstance3D.new()
	var b_sph := SphereMesh.new()
	b_sph.radius = 0.14
	b_sph.height = 0.28
	beacon.mesh = b_sph
	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.albedo_color = Color(0.3, 1.0, 0.4)
	beacon_mat.emission_enabled = true
	beacon_mat.emission = Color(0.3, 1.0, 0.4) * 1.2
	beacon.material_override = beacon_mat
	root.add_child(beacon)
	parts["beacon_mat"] = beacon_mat

	if asset_machine != null:
		root.add_child(asset_machine)
		top_y = AssetCatalog.get_slot_top_y(asset_machine, 2.1)
		beacon.position = Vector3(0.0, top_y + 0.32, 0.0)

		# Accent ring so element identity & running/surge state remain crisp on 3D assets
		if machine is AutoExtractor:
			var ext := machine as AutoExtractor
			var elem_col: Color = ElementData.get_substance_color(ext.element_id)
			var e_ring := MeshInstance3D.new()
			var et := TorusMesh.new()
			et.inner_radius = 0.85
			et.outer_radius = 0.96
			e_ring.mesh = et
			e_ring.position = Vector3(0.0, 0.08, 0.0)
			var e_mat := StandardMaterial3D.new()
			e_mat.albedo_color = elem_col
			e_mat.emission_enabled = true
			e_mat.emission = elem_col * 1.15
			e_ring.material_override = e_mat
			root.add_child(e_ring)
			if ext.linked_deposit_id != "" and game_state != null:
				_attach_synergy_tether(root, ext, elem_col)
		else:
			# Floating pulsing reactor halo above 3D reactor building
			var r_core := MeshInstance3D.new()
			var r_sph := SphereMesh.new()
			r_sph.radius = 0.28
			r_sph.height = 0.56
			r_core.mesh = r_sph
			r_core.position = Vector3(0.0, top_y + 0.85, 0.0)
			var c_mat := StandardMaterial3D.new()
			c_mat.albedo_color = Color(1.0, 0.58, 0.18)
			c_mat.emission_enabled = true
			c_mat.emission = Color(1.0, 0.58, 0.18) * 1.35
			r_core.material_override = c_mat
			root.add_child(r_core)
			parts["core_mat"] = c_mat
			beacon.position = Vector3(0.0, top_y + 1.35, 0.0)
			top_y += 1.05

			var r_ring_mat := StandardMaterial3D.new()
			r_ring_mat.albedo_color = Color(0.82, 0.9, 1.0)
			r_ring_mat.metallic = 0.78
			r_ring_mat.roughness = 0.22
			var ring_a := MeshInstance3D.new()
			var ta := TorusMesh.new()
			ta.inner_radius = 0.44
			ta.outer_radius = 0.52
			ring_a.mesh = ta
			ring_a.position = r_core.position
			ring_a.material_override = r_ring_mat
			root.add_child(ring_a)
			var ring_b := MeshInstance3D.new()
			var tb := TorusMesh.new()
			tb.inner_radius = 0.55
			tb.outer_radius = 0.62
			ring_b.mesh = tb
			ring_b.position = r_core.position
			ring_b.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			ring_b.material_override = r_ring_mat
			root.add_child(ring_b)
			parts["ring_a"] = ring_a
			parts["ring_b"] = ring_b
	else:
		# Procedural machine fallback
		var base := MeshInstance3D.new()
		var b_cyl := CylinderMesh.new()
		b_cyl.top_radius = 0.72
		b_cyl.bottom_radius = 0.85
		b_cyl.height = 0.26
		b_cyl.radial_segments = 8
		base.mesh = b_cyl
		base.position = Vector3(0.0, 0.13, 0.0)
		var base_mat := StandardMaterial3D.new()
		base_mat.albedo_color = Color(0.24, 0.27, 0.34)
		base_mat.metallic = 0.45
		base.material_override = base_mat
		root.add_child(base)
		beacon.position = Vector3(0.0, 1.85, 0.0)

		if machine is AutoExtractor:
			var ext := machine as AutoExtractor
			var elem_col: Color = ElementData.get_substance_color(ext.element_id)

			for i in 3:
				var ang: float = float(i) * TAU / 3.0
				var strut := MeshInstance3D.new()
				var sb := BoxMesh.new()
				sb.size = Vector3(0.14, 1.4, 0.14)
				strut.mesh = sb
				strut.position = Vector3(cos(ang) * 0.42, 0.78, sin(ang) * 0.42)
				strut.rotation = Vector3(sin(ang) * 0.22, 0.0, -cos(ang) * 0.22)
				strut.material_override = base_mat
				root.add_child(strut)

			var drill := MeshInstance3D.new()
			var dc := CylinderMesh.new()
			dc.top_radius = 0.26
			dc.bottom_radius = 0.06
			dc.height = 1.35
			dc.radial_segments = 6
			drill.mesh = dc
			drill.position = Vector3(0.0, 0.85, 0.0)
			var d_mat := StandardMaterial3D.new()
			d_mat.albedo_color = elem_col
			d_mat.emission_enabled = true
			d_mat.emission = elem_col * 0.55
			drill.material_override = d_mat
			root.add_child(drill)
			parts["drill"] = drill

			if ext.linked_deposit_id != "" and game_state != null:
				_attach_synergy_tether(root, ext, elem_col)
		else:
			var core := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.45
			sph.height = 0.9
			core.mesh = sph
			core.position = Vector3(0.0, 1.0, 0.0)
			var c_mat := StandardMaterial3D.new()
			c_mat.albedo_color = Color(1.0, 0.58, 0.18)
			c_mat.emission_enabled = true
			c_mat.emission = Color(1.0, 0.58, 0.18) * 1.25
			core.material_override = c_mat
			root.add_child(core)
			parts["core_mat"] = c_mat

			var ring_mat := StandardMaterial3D.new()
			ring_mat.albedo_color = Color(0.75, 0.84, 0.95)
			ring_mat.metallic = 0.75
			ring_mat.roughness = 0.25

			var ring_a := MeshInstance3D.new()
			var ta := TorusMesh.new()
			ta.inner_radius = 0.6
			ta.outer_radius = 0.7
			ring_a.mesh = ta
			ring_a.position = Vector3(0.0, 1.0, 0.0)
			ring_a.material_override = ring_mat
			root.add_child(ring_a)

			var ring_b := MeshInstance3D.new()
			var tb := TorusMesh.new()
			tb.inner_radius = 0.72
			tb.outer_radius = 0.8
			ring_b.mesh = tb
			ring_b.position = Vector3(0.0, 1.0, 0.0)
			ring_b.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			ring_b.material_override = ring_mat
			root.add_child(ring_b)

			parts["ring_a"] = ring_a
			parts["ring_b"] = ring_b

	var lbl := Label3D.new()
	lbl.text = "#%d %s" % [machine.id, machine.display_name]
	lbl.position = Vector3(0.0, top_y + 0.68, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.0036
	lbl.font_size = 32
	root.add_child(lbl)
	_world_labels.append(lbl)

	machines_root.add_child(root)
	_machine_nodes[machine.id] = root
	_machine_parts[machine.id] = parts

	if machine is ReactorMachine:
		var rm := machine as ReactorMachine
		var cb := _on_reactor_popup_completed.bind(machine.id)
		if not rm.chamber.reaction_completed.is_connected(cb):
			rm.chamber.reaction_completed.connect(cb)

func _attach_synergy_tether(root: Node3D, ext: AutoExtractor, elem_col: Color) -> void:
	for dep in game_state.planet.deposits:
		if str(dep["id"]) == ext.linked_deposit_id:
			var dp: Vector3 = dep["position"]
			var tether := MeshInstance3D.new()
			var tc := CylinderMesh.new()
			tc.top_radius = 0.05
			tc.bottom_radius = 0.05
			tc.height = 1.0
			tether.mesh = tc
			var t_mat := StandardMaterial3D.new()
			t_mat.albedo_color = elem_col.lightened(0.25)
			t_mat.emission_enabled = true
			t_mat.emission = elem_col * 1.5
			tether.material_override = t_mat
			root.add_child(tether)
			var local_target: Vector3 = Vector3(dp.x, TerrainMath.get_height(dp.x, dp.z) + 1.0, dp.z) - root.position
			_position_beam_between(tether, Vector3(0.0, 0.9, 0.0), local_target, 0.05)
			break

func _on_reactor_popup_completed(_recipe_id: String, energy_generated: float, machine_id: int) -> void:
	if _reactor_popup_cooldowns.has(machine_id) or not _machine_nodes.has(machine_id):
		return
	var node: Node3D = _machine_nodes[machine_id]
	if not is_instance_valid(node):
		return
	_reactor_popup_cooldowns[machine_id] = 2.5
	spawn_floating_text(node.position + Vector3(0.0, 2.5, 0.0),
		"+" + EnergySystem.format_joules(energy_generated), Color(1.0, 0.88, 0.35))

func _build_sky_spectacle() -> void:
	sky_spectacle_root = Node3D.new()
	sky_spectacle_root.name = "SkySpectacle"
	add_child(sky_spectacle_root)

	# Distant ringed alien gas giant clearly visible above northern horizon (UNSHADED + no fog)
	var giant := MeshInstance3D.new()
	giant.name = "RingedGasGiant"
	var g_sph := SphereMesh.new()
	g_sph.radius = 15.0
	g_sph.height = 30.0
	giant.mesh = g_sph
	giant.position = Vector3(-28.0, 22.0, -98.0)
	var g_mat := StandardMaterial3D.new()
	g_mat.albedo_color = Color(0.32, 0.56, 0.9)
	g_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g_mat.disable_fog = true
	giant.material_override = g_mat
	sky_spectacle_root.add_child(giant)

	var giant_ring := MeshInstance3D.new()
	giant_ring.name = "GasGiantRing"
	var r_tor := TorusMesh.new()
	r_tor.inner_radius = 18.5
	r_tor.outer_radius = 26.5
	giant_ring.mesh = r_tor
	giant_ring.position = giant.position
	giant_ring.scale = Vector3(1.0, 0.14, 1.0)
	giant_ring.rotation_degrees = Vector3(18.0, 0.0, -24.0)
	var r_mat := StandardMaterial3D.new()
	r_mat.albedo_color = Color(0.76, 0.88, 1.0, 0.62)
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mat.disable_fog = true
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	giant_ring.material_override = r_mat
	sky_spectacle_root.add_child(giant_ring)

	# Smaller glowing ice moon
	var moon := MeshInstance3D.new()
	moon.name = "IceMoon"
	var m_sph := SphereMesh.new()
	m_sph.radius = 5.0
	m_sph.height = 10.0
	moon.mesh = m_sph
	moon.position = Vector3(32.0, 17.0, -86.0)
	var m_mat := StandardMaterial3D.new()
	m_mat.albedo_color = Color(0.86, 0.94, 1.0)
	m_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_mat.disable_fog = true
	moon.material_override = m_mat
	sky_spectacle_root.add_child(moon)

	# Procedural starfield across elevation 4 deg to 55 deg (UNSHADED + no fog)
	var star_mat := StandardMaterial3D.new()
	star_mat.albedo_color = Color(0.95, 0.98, 1.0)
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.disable_fog = true
	var star_mesh := BoxMesh.new()
	star_mesh.size = Vector3(0.55, 0.55, 0.55)
	for i in 90:
		var theta: float = float(i) * 2.39996
		var phi: float = deg_to_rad(4.0 + fmod(float(i) * 19.7, 51.0))
		var r: float = 115.0
		var star := MeshInstance3D.new()
		star.mesh = star_mesh
		star.material_override = star_mat
		star.position = Vector3(
			cos(theta) * cos(phi) * r,
			sin(phi) * r + 8.0,
			sin(theta) * cos(phi) * r
		)
		sky_spectacle_root.add_child(star)

# --- ANIMATION & ATMOSPHERE ---

func _animate_avatar(delta: float) -> void:
	if _player_anim_player != null:
		var desired: String = _player_anim_idle
		if _is_moving_this_frame:
			desired = _player_anim_run if _is_sprinting else _player_anim_walk
		if desired != "" and desired != _player_last_anim:
			_player_anim_player.play(desired, 0.15)
			_player_last_anim = desired
	if _player_skeleton != null and _player_model_root != null:
		AssetCatalog.apply_red_panda_proportions(_player_model_root)
	if not _tail_segments.is_empty():
		var freq: float = 2.3
		var amp: float = 0.075
		var pitch_bob: float = 0.03
		var base_tuck: float = 0.0
		if _is_moving_this_frame:
			if _is_sprinting:
				freq = 13.0
				amp = 0.09
				pitch_bob = 0.04
				base_tuck = -0.12
			else:
				freq = 7.5
				amp = 0.13
				pitch_bob = 0.06
		for i in _tail_segments.size():
			var seg: Node3D = _tail_segments[i]
			var bp: float = float(seg.get_meta("base_pitch", 0.0))
			if i == 0:
				bp += base_tuck
			seg.rotation.y = sin(_anim_time * freq - float(i) * 0.5) * amp
			seg.rotation.x = bp + cos(_anim_time * freq * 0.5 - float(i) * 0.4) * pitch_bob
	if _player_anim_player == null and _player_model_root != null:
		if _is_moving_this_frame:
			_walk_phase += delta * (13.0 if _is_sprinting else 8.5)
			_player_model_root.position.y = absf(sin(_walk_phase)) * (0.12 if _is_sprinting else 0.07)
			_player_model_root.rotation.z = sin(_walk_phase) * 0.05
		else:
			_player_model_root.position.y = lerp(_player_model_root.position.y, 0.0, min(1.0, delta * 10.0))
			_player_model_root.rotation.z = lerp(_player_model_root.rotation.z, 0.0, min(1.0, delta * 10.0))
	elif _is_moving_this_frame:
		_walk_phase += delta * (13.0 if _is_sprinting else 8.5)
		var swing: float = sin(_walk_phase) * (0.55 if _is_sprinting else 0.38)
		if _left_leg: _left_leg.rotation.x = swing
		if _right_leg: _right_leg.rotation.x = -swing
		if _left_arm: _left_arm.rotation.x = -swing * 0.7
		if _right_arm: _right_arm.rotation.x = swing * 0.7
	else:
		if _left_leg: _left_leg.rotation.x = lerp(_left_leg.rotation.x, 0.0, min(1.0, delta * 10.0))
		if _right_leg: _right_leg.rotation.x = lerp(_right_leg.rotation.x, 0.0, min(1.0, delta * 10.0))
		if _left_arm: _left_arm.rotation.x = lerp(_left_arm.rotation.x, 0.0, min(1.0, delta * 10.0))
		if _right_arm: _right_arm.rotation.x = lerp(_right_arm.rotation.x, 0.0, min(1.0, delta * 10.0))

	if _thruster_cone:
		_thruster_cone.visible = _is_sprinting and _is_moving_this_frame

	if _surge_aura_ring and game_state != null:
		var surge_on: bool = game_state.is_surge_active()
		_surge_aura_ring.visible = surge_on
		if surge_on:
			_surge_aura_ring.rotation.y += delta * 4.0
			var pulse_s: float = 1.0 + sin(_anim_time * 9.0) * 0.1
			_surge_aura_ring.scale = Vector3(pulse_s, 1.0, pulse_s)

func _animate_world(delta: float) -> void:
	var surge_boost: float = 2.4 if game_state.is_surge_active() else 1.0
	var p: Vector3 = game_state.planet.player_position

	# Pulse deposit proximity rings when player is nearby
	for dep in game_state.planet.deposits:
		var dep_id: String = str(dep["id"])
		if _deposit_rings.has(dep_id):
			var ring: MeshInstance3D = _deposit_rings[dep_id]
			var dp: Vector3 = dep["position"]
			var in_range: bool = Vector2(p.x - dp.x, p.z - dp.z).length() <= PlanetGrid.INTERACTION_RANGE
			ring.visible = in_range
			if in_range:
				var s: float = 1.0 + sin(_anim_time * 5.0) * 0.08
				ring.scale = Vector3(s, 1.0, s)

	# Spin & bob alien hub cores and halos
	for hub_id in _hub_cores.keys():
		var core: Node3D = _hub_cores[hub_id]
		var halo: Node3D = _hub_halos[hub_id]
		var active: bool = game_state.planet.is_hub_activated(hub_id)
		var speed: float = 1.6 if active else 0.3
		core.rotation.y += delta * speed
		halo.rotation.z += delta * (speed * 1.4)
		var base_y: float = float(_hub_core_base_y.get(hub_id, core.position.y))
		core.position.y = base_y + sin(_anim_time * (2.2 if active else 0.9)) * 0.22

	# Animate traveling energy pulse orbs along online conduits
	for pulse in _conduit_pulses:
		var orb: MeshInstance3D = pulse["node"]
		if not is_instance_valid(orb):
			continue
		var active_c: bool = game_state.planet.is_hub_activated(str(pulse["hub_id"]))
		orb.visible = active_c
		if active_c:
			var ph: float = fmod(float(pulse["phase"]) + delta * 0.42, 1.0)
			pulse["phase"] = ph
			var sp: Vector3 = pulse["start"]
			var ep: Vector3 = pulse["end"]
			var pos_xz: Vector3 = sp.lerp(ep, ph)
			orb.position = Vector3(pos_xz.x, TerrainMath.get_height(pos_xz.x, pos_xz.z) + 0.25, pos_xz.z)

	# Animate machines
	for m in game_state.machines:
		if not _machine_parts.has(m.id):
			continue
		var parts: Dictionary = _machine_parts[m.id]
		var b_mat: StandardMaterial3D = parts.get("beacon_mat")
		if b_mat:
			var b_col: Color
			match m.status:
				Machine.Status.RUNNING: b_col = Color(0.25, 1.0, 0.45) if not game_state.is_surge_active() else Color(1.0, 0.85, 0.2)
				Machine.Status.NO_POWER: b_col = Color(1.0, 0.25, 0.25)
				Machine.Status.DISABLED: b_col = Color(0.45, 0.45, 0.5)
				_: b_col = Color(1.0, 0.65, 0.2)
			b_mat.albedo_color = b_col
			b_mat.emission = b_col * 1.3

		if parts.has("drill") and m.status == Machine.Status.RUNNING:
			(parts["drill"] as Node3D).rotation.y += delta * 5.2 * surge_boost
		if parts.has("ring_a"):
			var r_speed: float = (2.8 if m.status == Machine.Status.RUNNING else 0.3) * surge_boost
			(parts["ring_a"] as Node3D).rotation.x += delta * r_speed
			(parts["ring_b"] as Node3D).rotation.y += delta * r_speed * 1.25
			var c_mat: StandardMaterial3D = parts.get("core_mat")
			if c_mat:
				var pulse: float = 1.0 + sin(_anim_time * 6.0 * surge_boost) * 0.35
				c_mat.emission = (Color(1.0, 0.85, 0.25) if game_state.is_surge_active() else Color(1.0, 0.55, 0.18)) * (1.1 * pulse)

	# Distance-aware Label3D culling prevents giant close-up text & far HUD clutter
	if camera_3d != null and camera_3d.is_inside_tree():
		var cam_pos: Vector3 = camera_3d.global_position
		var valid_labels: Array[Label3D] = []
		for lbl in _world_labels:
			if not is_instance_valid(lbl):
				continue
			valid_labels.append(lbl)
			var dist: float = cam_pos.distance_to(lbl.global_position)
			lbl.visible = dist >= 3.5 and dist <= 28.0
		_world_labels = valid_labels

func _update_tank_visuals() -> void:
	if game_state == null or _tank_left_mat == null:
		return
	var ratio: float = clamp(game_state.inventory.get_capacity_usage() / max(1.0, game_state.inventory.max_capacity), 0.0, 1.0)
	var col: Color = Color(0.2, 0.85, 1.0).lerp(Color(1.0, 0.45, 0.2), ratio)
	_tank_left_mat.albedo_color = col
	_tank_left_mat.emission = col * (0.25 + ratio * 1.1)
	_tank_right_mat.albedo_color = col
	_tank_right_mat.emission = col * (0.25 + ratio * 1.1)

func _get_awakened_ratio() -> float:
	if game_state == null or game_state.planet.hubs.is_empty():
		return 0.0
	var count: int = 0
	for h in game_state.planet.hubs.values():
		if bool(h.get("activated", false)):
			count += 1
	return float(count) / float(game_state.planet.hubs.size())

func _update_atmosphere() -> void:
	if sky_material == null or env_resource == null:
		return
	var r: float = _get_awakened_ratio()
	sky_material.sky_top_color = Color(0.03, 0.05, 0.13).lerp(Color(0.07, 0.24, 0.44), r)
	sky_material.sky_horizon_color = Color(0.18, 0.17, 0.29).lerp(Color(0.28, 0.54, 0.66), r)
	env_resource.fog_light_color = Color(0.14, 0.16, 0.24).lerp(Color(0.22, 0.42, 0.52), r)
	env_resource.ambient_light_energy = lerp(0.42, 0.72, r)

# --- SIGNAL HANDLERS ---

func _on_player_moved(_new_pos: Vector3) -> void:
	_sync_player_transform()

func _sync_player_transform() -> void:
	if player_root and game_state:
		var p: Vector3 = game_state.planet.player_position
		player_root.position = Vector3(p.x, TerrainMath.get_height(p.x, p.z), p.z)

func _on_capacity_changed(_cur: float, _max: float) -> void:
	_update_tank_visuals()

func _on_hub_activated(hub_id: String) -> void:
	_refresh_hub_visual(hub_id)
	_update_atmosphere()
	_rebuild_terrain_colors()

func _on_machine_added(machine: Machine) -> void:
	_spawn_machine_node(machine)

func _on_machine_removed(machine: Machine) -> void:
	if _machine_nodes.has(machine.id):
		var n: Node3D = _machine_nodes[machine.id]
		_machine_nodes.erase(machine.id)
		_machine_parts.erase(machine.id)
		n.queue_free()

# --- HELPERS ---

static func _position_beam_between(beam: MeshInstance3D, a: Vector3, b: Vector3, radius: float) -> void:
	var diff: Vector3 = b - a
	var length: float = diff.length()
	if length < 0.001:
		return
	var mid: Vector3 = (a + b) * 0.5
	beam.position = mid
	var up: Vector3 = diff / length
	var ref := Vector3.UP if absf(up.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var right: Vector3 = ref.cross(up).normalized()
	var fwd: Vector3 = up.cross(right).normalized()
	beam.basis = Basis(right, up, fwd)
	var cyl := beam.mesh as CylinderMesh
	if cyl:
		cyl.height = length
		cyl.top_radius = radius
		cyl.bottom_radius = radius

static func _make_additive_particle_material() -> StandardMaterial3D:
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.vertex_color_use_as_albedo = true
	return pmat

static func _element_color(elem_id: String) -> Color:
	return ElementData.get_substance_color(elem_id)

static func _clear_children(parent: Node) -> void:
	if parent == null:
		return
	for c in parent.get_children():
		parent.remove_child(c)
		c.free()
