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
	var c_landing := Color(0.18, 0.22, 0.28)
	var c_cryo := Color(0.24, 0.36, 0.48)
	var c_volcanic := Color(0.32, 0.19, 0.16)
	var c_uranium := Color(0.18, 0.27, 0.19)
	var c_astral := Color(0.24, 0.16, 0.34)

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
	col = col.lerp(col.lightened(0.22), clamp(h / 12.0, 0.0, 0.45))

	# Subtle living teal/emerald bloom tint as alien hubs awaken the planet
	var ratio: float = clamp(awakened_ratio, 0.0, 1.0)
	if ratio > 0.0:
		var life_tint := Color(0.22, 0.45, 0.42)
		col = col.lerp(life_tint, ratio * 0.22)

	return col

static func _smooth_band(val: float, edge0: float, edge1: float) -> float:
	var t: float = clamp((val - edge0) / max(0.001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
