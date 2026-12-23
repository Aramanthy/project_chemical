class_name TerrainMath
extends RefCounted

## Pure deterministic planetary height, normal, and biome color functions.
## All landing, deposit, and hub pads are smoothly flattened to y = 0.0 so
## structures sit cleanly on the ground while PlanetGrid.player_position.y
## stays 0.0 for headless logic compatibility.

const LANDING_FLAT_RADIUS: float = 7.0
const PAD_FLAT_RADIUS: float = 4.5
const PAD_BLEND_RADIUS: float = 8.5

static func get_height(x: float, z: float) -> float:
	# Multi-octave smooth alien hills
	var h: float = 0.0
	h += sin(x * 0.075 + 0.4) * cos(z * 0.068 - 0.3) * 2.1
	h += sin(x * 0.16 - z * 0.14) * 0.75
	h += cos(x * 0.032 + z * 0.041) * 1.4

	# Subtle crater rim beyond radius 48
	var dist_origin: float = sqrt(x * x + z * z)
	if dist_origin > 48.0:
		var rim_t: float = clamp((dist_origin - 48.0) / 22.0, 0.0, 1.0)
		h += rim_t * rim_t * 10.5

	# Smoothly flatten around landing pad (0, 0)
	var flatten: float = _pad_factor(dist_origin, LANDING_FLAT_RADIUS, LANDING_FLAT_RADIUS + 5.0)

	# Smoothly flatten around every deposit and alien hub pad
	for d in PlanetGrid.DEPOSIT_DEFS:
		var p: Vector3 = d["position"]
		var dist: float = Vector2(x - p.x, z - p.z).length()
		flatten = min(flatten, _pad_factor(dist, PAD_FLAT_RADIUS, PAD_BLEND_RADIUS))

	for hub_id in PlanetGrid.HUB_DEFS.keys():
		var hp: Vector3 = PlanetGrid.HUB_DEFS[hub_id]["position"]
		var dist_h: float = Vector2(x - hp.x, z - hp.z).length()
		flatten = min(flatten, _pad_factor(dist_h, PAD_FLAT_RADIUS + 0.5, PAD_BLEND_RADIUS + 1.0))

	return h * flatten

static func _pad_factor(dist: float, flat_r: float, blend_r: float) -> float:
	if dist <= flat_r:
		return 0.0
	if dist >= blend_r:
		return 1.0
	var t: float = (dist - flat_r) / max(0.001, blend_r - flat_r)
	# Smoothstep
	return t * t * (3.0 - 2.0 * t)

static func get_normal(x: float, z: float) -> Vector3:
	const EPS: float = 0.25
	var h_l: float = get_height(x - EPS, z)
	var h_r: float = get_height(x + EPS, z)
	var h_d: float = get_height(x, z - EPS)
	var h_u: float = get_height(x, z + EPS)
	return Vector3(h_l - h_r, 2.0 * EPS, h_d - h_u).normalized()

static func get_biome_color(x: float, z: float, awakened_ratio: float = 0.0) -> Color:
	# Richer, darker alien basalt palette (~28% darker) so emissive neon pops sharply
	var c_landing := Color(0.11, 0.14, 0.19)
	var c_cryo := Color(0.14, 0.23, 0.33)
	var c_volcanic := Color(0.22, 0.12, 0.10)
	var c_uranium := Color(0.11, 0.19, 0.12)
	var c_astral := Color(0.16, 0.10, 0.24)

	var col: Color = c_landing
	var w_cryo: float = _smooth_band(-x - 6.0, 0.0, 12.0)
	col = col.lerp(c_cryo, w_cryo)

	var w_east: float = _smooth_band(x - 6.0, 0.0, 12.0)
	var east_col: Color = c_volcanic.lerp(c_uranium, _smooth_band(-z - 2.0, 0.0, 10.0))
	col = col.lerp(east_col, w_east)

	var w_astral: float = _smooth_band(-z - 20.0, 0.0, 12.0)
	col = col.lerp(c_astral, w_astral)

	# Subtle height rock tinting
	var h: float = get_height(x, z)
	col = col.lerp(col.lightened(0.24), clamp(h / 12.0, 0.0, 0.42))

	# Subtle living teal/emerald bloom tint as alien hubs awaken the planet
	var ratio: float = clamp(awakened_ratio, 0.0, 1.0)
	if ratio > 0.0:
		var life_tint := Color(0.14, 0.32, 0.30)
		col = col.lerp(life_tint, ratio * 0.24)

	return col

## Deterministic basalt rock spire positions shared by both rendering and obstacle collision.
static func get_rock_positions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in 38:
		var angle: float = float(i) * 2.39996
		var radius: float = 11.0 + fmod(float(i) * 7.3, 42.0)
		var rx: float = cos(angle) * radius
		var rz: float = sin(angle) * radius
		if _is_near_flat_pad(rx, rz, 6.2):
			continue
		var h: float = 1.2 + fmod(float(i) * 1.37, 3.8)
		var top_r: float = 0.25 + fmod(float(i) * 0.19, 0.7)
		var bot_r: float = top_r + 0.65
		result.append({
			"pos": Vector3(rx, get_height(rx, rz), rz),
			"top_radius": top_r,
			"radius": bot_r,
			"height": h,
			"rot": Vector3(sin(float(i)) * 0.14, float(i) * 0.9, cos(float(i)) * 0.12)
		})
	return result

static func _is_near_flat_pad(x: float, z: float, min_dist: float) -> bool:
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

static func _smooth_band(val: float, edge0: float, edge1: float) -> float:
	var t: float = clamp((val - edge0) / max(0.001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
