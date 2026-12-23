class_name AssetCatalog
extends RefCounted

## Switchable 3D asset theme registry for Project Chemical.
## Maps semantic world slots to curated CC0 .glb/.gltf scenes across:
## - "mixed": KayKit (Space Base / Resource Bits) + Quaternius + Kenney crystal accent
## - "kenney": Kenney unified suite (Space / Factory / Station / Nature)
## - "procedural": Returns null for all slots so world_3d uses primitive fallbacks

const DEFAULT_THEME: String = "mixed"

const THEMES: Dictionary = {
	"mixed": {
		"player": {
			"path": "res://assets/models/quaternius/Astronaut_RaeTheRedPanda.gltf",
			"target_height": 1.52,
			"rot_y": PI,
			"y_offset": -0.02,
			"red_panda_proportions": true,
		},
		"extractor_t1": {
			"path": "res://assets/models/kaykit/space_base/drill_structure.gltf",
			"target_height": 2.25,
			"max_footprint": 2.1,
			"rot_y": 0.0,
		},
		"extractor_t2": {
			"path": "res://assets/models/kaykit/space_base/drill_structure.gltf",
			"target_height": 2.55,
			"max_footprint": 2.3,
			"rot_y": PI * 0.25,
		},
		"extractor_t3": {
			"path": "res://assets/models/kaykit/space_base/windturbine_low.gltf",
			"target_height": 2.9,
			"rot_y": 0.0,
		},
		"extractor_t4": {
			"path": "res://assets/models/kaykit/space_base/windturbine_tall.gltf",
			"target_height": 3.4,
			"rot_y": 0.0,
		},
		"reactor_t1": {
			"path": "res://assets/models/kaykit/space_base/basemodule_A.gltf",
			"target_height": 1.45,
			"max_footprint": 2.35,
			"rot_y": 0.0,
		},
		"reactor_t2": {
			"path": "res://assets/models/kaykit/space_base/basemodule_B.gltf",
			"target_height": 1.65,
			"max_footprint": 2.6,
			"rot_y": 0.0,
		},
		"reactor_t3": {
			"path": "res://assets/models/quaternius/SolarPanel_Structure.gltf",
			"target_height": 2.5,
			"rot_y": 0.0,
		},
		"reactor_t4": {
			"path": "res://assets/models/kaykit/space_base/basemodule_C.gltf",
			"target_height": 2.4,
			"rot_y": 0.0,
		},
		"hub_minor": {
			"path": "res://assets/models/kaykit/space_base/structure_tall.gltf",
			"target_height": 4.0,
			"rot_y": 0.0,
		},
		"hub_core": {
			"path": "res://assets/models/quaternius/GeodesicDome.gltf",
			"target_height": 4.6,
			"rot_y": 0.0,
		},
		"deposit_base": {
			"path": "res://assets/models/kaykit/resource_bits/Stone_Chunks_Large.gltf",
			"target_height": 0.65,
			"max_footprint": 1.25,
			"rot_y": 0.0,
			"tint": Color(0.45, 0.48, 0.56),
		},
		"deposit_crystal": {
			"path": "res://assets/models/kenney/space/rock_crystalsLargeA.glb",
			"target_height": 2.0,
			"max_footprint": 2.8,
			"rot_y": 0.0,
		},
		"deposit_prop": {
			"path": "res://assets/models/kaykit/resource_bits/Fuel_A_Barrel.gltf",
			"target_height": 0.78,
			"rot_y": 0.3,
		},
		"rock_a": {
			"path": "res://assets/models/kenney/nature/rock_tallA.glb",
			"target_height": 2.8,
			"rot_y": 0.0,
			"tint": Color(0.42, 0.44, 0.52),
		},
		"rock_b": {
			"path": "res://assets/models/kenney/nature/rock_tallB.glb",
			"target_height": 3.6,
			"rot_y": 0.0,
			"tint": Color(0.4, 0.42, 0.5),
		},
		"rock_c": {
			"path": "res://assets/models/kenney/nature/rock_tallD.glb",
			"target_height": 2.5,
			"rot_y": 0.0,
			"tint": Color(0.44, 0.46, 0.54),
		},
	},
	"kenney": {
		"player": {
			"path": "res://assets/models/kenney/space/astronautA.glb",
			"target_height": 1.85,
			"rot_y": 0.0,
		},
		"extractor_t1": {
			"path": "res://assets/models/kenney/factory/hopper-high-round.glb",
			"target_height": 2.3,
			"max_footprint": 1.9,
			"rot_y": 0.0,
		},
		"extractor_t2": {
			"path": "res://assets/models/kenney/factory/machine-window.glb",
			"target_height": 2.2,
			"max_footprint": 2.2,
			"rot_y": 0.0,
		},
		"extractor_t3": {
			"path": "res://assets/models/kenney/factory/scanner-high.glb",
			"target_height": 2.65,
			"rot_y": 0.0,
		},
		"extractor_t4": {
			"path": "res://assets/models/kenney/factory/machine-fortified.glb",
			"target_height": 2.75,
			"rot_y": 0.0,
		},
		"reactor_t1": {
			"path": "res://assets/models/kenney/space/machine_generatorLarge.glb",
			"target_height": 1.75,
			"max_footprint": 2.4,
			"rot_y": 0.0,
		},
		"reactor_t2": {
			"path": "res://assets/models/kenney/space/machine_wirelessCable.glb",
			"target_height": 2.25,
			"max_footprint": 2.2,
			"rot_y": 0.0,
		},
		"reactor_t3": {
			"path": "res://assets/models/kenney/space/machine_wirelessCable.glb",
			"target_height": 2.4,
			"rot_y": 0.0,
		},
		"reactor_t4": {
			"path": "res://assets/models/kenney/space/chimney_detailed.glb",
			"target_height": 3.0,
			"rot_y": 0.0,
		},
		"hub_minor": {
			"path": "res://assets/models/kenney/space/satelliteDish_large.glb",
			"target_height": 3.6,
			"max_footprint": 3.8,
			"rot_y": 0.0,
		},
		"hub_core": {
			"path": "res://assets/models/kenney/space/hangar_roundGlass.glb",
			"target_height": 3.8,
			"max_footprint": 6.2,
			"rot_y": 0.0,
		},
		"deposit_base": {
			"path": "res://assets/models/kenney/space/rock_crystals.glb",
			"target_height": 0.75,
			"max_footprint": 1.4,
			"rot_y": 0.0,
		},
		"deposit_crystal": {
			"path": "res://assets/models/kenney/space/rock_crystalsLargeB.glb",
			"target_height": 2.0,
			"max_footprint": 2.8,
			"rot_y": 0.0,
		},
		"deposit_prop": {
			"path": "res://assets/models/kenney/space/machine_barrel.glb",
			"target_height": 0.78,
			"rot_y": 0.25,
		},
		"rock_a": {
			"path": "res://assets/models/kenney/nature/rock_tallA.glb",
			"target_height": 2.8,
			"rot_y": 0.0,
			"tint": Color(0.42, 0.44, 0.52),
		},
		"rock_b": {
			"path": "res://assets/models/kenney/nature/rock_tallB.glb",
			"target_height": 3.6,
			"rot_y": 0.0,
			"tint": Color(0.4, 0.42, 0.5),
		},
		"rock_c": {
			"path": "res://assets/models/kenney/nature/rock_tallD.glb",
			"target_height": 2.5,
			"rot_y": 0.0,
			"tint": Color(0.44, 0.46, 0.54),
		},
	},
	"procedural": {},
}

static var _scene_cache: Dictionary = {}

static func get_active_theme() -> String:
	var env_theme: String = OS.get_environment("PC_ASSET_THEME").strip_edges().to_lower()
	if env_theme != "" and THEMES.has(env_theme):
		return env_theme
	return DEFAULT_THEME

static func get_theme_slots(theme_id: String) -> Dictionary:
	return THEMES.get(theme_id, {})

static func has_slot(theme_id: String, slot: String) -> bool:
	var slots: Dictionary = get_theme_slots(theme_id)
	if not slots.has(slot):
		return false
	var path: String = str((slots[slot] as Dictionary).get("path", ""))
	return path != "" and ResourceLoader.exists(path)

static func instantiate_slot(theme_id: String, slot: String, target_height_override: float = -1.0, emissive_tint: Color = Color(0, 0, 0, 0)) -> Node3D:
	var slots: Dictionary = get_theme_slots(theme_id)
	if not slots.has(slot):
		return null
	var spec: Dictionary = slots[slot]
	var path: String = str(spec.get("path", ""))
	if path == "" or not ResourceLoader.exists(path):
		return null

	var packed: PackedScene = _scene_cache.get(path) as PackedScene
	if packed == null:
		packed = load(path) as PackedScene
		if packed == null:
			return null
		_scene_cache[path] = packed

	var raw_node: Node = packed.instantiate()
	if not (raw_node is Node3D):
		raw_node.free()
		return null
	var inner := raw_node as Node3D

	var bounds: Dictionary = _compute_merged_aabb(inner)
	var aabb: AABB = bounds["aabb"]
	var has_mesh: bool = bool(bounds["has"])
	var target_h: float = target_height_override if target_height_override > 0.0 else float(spec.get("target_height", 1.8))

	var wrapper := Node3D.new()
	wrapper.name = "Asset_%s" % slot

	if has_mesh and aabb.size.y > 0.001:
		var scale_f: float = target_h / aabb.size.y
		if spec.has("max_footprint"):
			var max_fp: float = float(spec["max_footprint"])
			var horiz: float = max(aabb.size.x, aabb.size.z)
			if max_fp > 0.0 and horiz > 0.001:
				scale_f = min(scale_f, max_fp / horiz)
		var actual_h: float = aabb.size.y * scale_f
		inner.scale = Vector3.ONE * scale_f
		# Center XZ on wrapper origin and rest bottom flush at y = 0.0
		var center_x: float = aabb.position.x + aabb.size.x * 0.5
		var center_z: float = aabb.position.z + aabb.size.z * 0.5
		var y_offset: float = float(spec.get("y_offset", 0.0))
		inner.position = Vector3(-center_x * scale_f, -aabb.position.y * scale_f + y_offset, -center_z * scale_f)
		wrapper.set_meta("asset_height", max(0.2, actual_h + y_offset))
		wrapper.set_meta("asset_radius", max(aabb.size.x, aabb.size.z) * 0.5 * scale_f)
	else:
		wrapper.set_meta("asset_height", target_h)
		wrapper.set_meta("asset_radius", 0.8)

	var rot_y: float = float(spec.get("rot_y", 0.0))
	if absf(rot_y) > 0.0001:
		var pivot := Node3D.new()
		pivot.rotation.y = rot_y
		pivot.add_child(inner)
		wrapper.add_child(pivot)
	else:
		wrapper.add_child(inner)

	var tint: Variant = spec.get("tint", null)
	if tint is Color:
		apply_tint(inner, tint as Color, false)
	if emissive_tint.a > 0.01:
		apply_crystal_material(inner, emissive_tint, 1.05)
	if bool(spec.get("red_panda_proportions", false)):
		apply_red_panda_proportions(inner)
		wrapper.set_meta("is_red_panda", true)

	return wrapper

static func get_slot_top_y(node: Node3D, fallback_y: float) -> float:
	if node != null and node.has_meta("asset_height"):
		return float(node.get_meta("asset_height"))
	return fallback_y

static func find_skeleton(root: Node) -> Skeleton3D:
	if root == null:
		return null
	if root is Skeleton3D:
		return root as Skeleton3D
	for c in root.get_children():
		var found: Skeleton3D = find_skeleton(c)
		if found != null:
			return found
	return null

const RED_PANDA_BONE_SCALES: Dictionary = {
	"Abdomen": Vector3(1.16, 0.94, 1.18),
	"Torso": Vector3(1.08, 0.92, 1.12),
	"Neck": Vector3(1.04, 0.82, 1.04),
	"Head": Vector3(1.20, 1.16, 1.20),
	"UpperArm.L": Vector3(0.95, 0.76, 0.95),
	"UpperArm.R": Vector3(0.95, 0.76, 0.95),
	"LowerArm.L": Vector3(0.90, 0.82, 0.90),
	"LowerArm.R": Vector3(0.90, 0.82, 0.90),
	"UpperLeg.L": Vector3(1.10, 0.75, 1.10),
	"UpperLeg.R": Vector3(1.10, 0.75, 1.10),
	"LowerLeg.L": Vector3(1.08, 0.78, 1.08),
	"LowerLeg.R": Vector3(1.08, 0.78, 1.08),
}

static func apply_red_panda_proportions(root: Node) -> Skeleton3D:
	var sk: Skeleton3D = find_skeleton(root)
	if sk == null:
		return null
	for bone_name in RED_PANDA_BONE_SCALES.keys():
		var idx: int = sk.find_bone(str(bone_name))
		if idx >= 0:
			sk.set_bone_pose_scale(idx, RED_PANDA_BONE_SCALES[bone_name] as Vector3)
	return sk

static func find_animation_player(root: Node) -> AnimationPlayer:
	if root == null:
		return null
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for c in root.get_children():
		var found: AnimationPlayer = find_animation_player(c)
		if found != null:
			return found
	return null

static func apply_tint(root: Node, color: Color, override_texture: bool = false) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.mesh != null:
			var base_mat: Material = mi.material_override
			if base_mat == null and mi.mesh.get_surface_count() > 0:
				base_mat = mi.mesh.surface_get_material(0)
			var mat := StandardMaterial3D.new()
			if base_mat is StandardMaterial3D:
				var src := base_mat as StandardMaterial3D
				mat.albedo_color = src.albedo_color * color
				if not override_texture:
					mat.albedo_texture = src.albedo_texture
				mat.roughness = src.roughness
				mat.metallic = src.metallic
			else:
				mat.albedo_color = color
				mat.roughness = 0.9
			mi.material_override = mat
	for c in root.get_children():
		apply_tint(c, color, override_texture)

static func apply_crystal_material(root: Node, color: Color, emission_strength: float = 1.05) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.mesh != null:
			# Duplicate mesh resource so per-surface edits stay local and avoid
			# set_surface_override_material() dummy-renderer errors in Godot 4.7 headless.
			var dup_mesh: Mesh = mi.mesh.duplicate() as Mesh
			if dup_mesh != null:
				var crystal_mat := StandardMaterial3D.new()
				crystal_mat.albedo_color = color
				crystal_mat.emission_enabled = true
				crystal_mat.emission = color * emission_strength
				crystal_mat.roughness = 0.18
				crystal_mat.metallic = 0.2

				var rock_mat := StandardMaterial3D.new()
				rock_mat.albedo_color = Color(0.22, 0.24, 0.30)
				rock_mat.roughness = 0.90
				rock_mat.metallic = 0.05

				for s in dup_mesh.get_surface_count():
					var src_mat: Material = dup_mesh.surface_get_material(s)
					if src_mat != null and src_mat.resource_name.to_lower().contains("crystal"):
						dup_mesh.surface_set_material(s, crystal_mat)
					else:
						dup_mesh.surface_set_material(s, rock_mat)
				mi.mesh = dup_mesh
	for c in root.get_children():
		apply_crystal_material(c, color, emission_strength)

static func _compute_merged_aabb(root: Node) -> Dictionary:
	var state := { "has": false, "aabb": AABB() }
	_walk_aabb(root, Transform3D.IDENTITY, state)
	return state

static func _walk_aabb(node: Node, parent_xf: Transform3D, state: Dictionary) -> void:
	var xf: Transform3D = parent_xf
	if node is Node3D:
		xf = parent_xf * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var m_aabb: AABB = xf * mi.get_aabb()
			if not bool(state["has"]):
				state["has"] = true
				state["aabb"] = m_aabb
			else:
				state["aabb"] = (state["aabb"] as AABB).merge(m_aabb)
	for c in node.get_children():
		_walk_aabb(c, xf, state)
