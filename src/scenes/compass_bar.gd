class_name CompassBar
extends Control

## Horizontal 3D horizon compass tape centered below the TopBar.
## Displays scrolling cardinal headings (N, NE, E, SE, S, SW, W, NW) based on
## the camera yaw, plus diamond markers for Alien Hubs and nearby deposits.

const FOV_SPAN_RAD: float = PI * 0.72  # ~130 deg visible across the tape
const CARDINALS: Array[Dictionary] = [
	{ "label": "N", "yaw": 0.0 },
	{ "label": "NE", "yaw": -PI * 0.25 },
	{ "label": "E", "yaw": -PI * 0.5 },
	{ "label": "SE", "yaw": -PI * 0.75 },
	{ "label": "S", "yaw": PI },
	{ "label": "SW", "yaw": PI * 0.75 },
	{ "label": "W", "yaw": PI * 0.5 },
	{ "label": "NW", "yaw": PI * 0.25 }
]

var game_state: GameState
var world_3d: PlanetWorld3D

var _redraw_timer: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(480.0, 28.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func bind(state: GameState, world: PlanetWorld3D) -> void:
	game_state = state
	world_3d = world
	queue_redraw()

func _process(delta: float) -> void:
	if not visible or game_state == null:
		return
	_redraw_timer += delta
	if _redraw_timer >= 0.04:
		_redraw_timer = 0.0
		queue_redraw()

func _wrap_angle(a: float) -> float:
	var r: float = fmod(a + PI, TAU)
	if r < 0.0:
		r += TAU
	return r - PI

func _draw() -> void:
	var w: float = size.x if size.x > 1.0 else custom_minimum_size.x
	var h: float = size.y if size.y > 1.0 else custom_minimum_size.y
	var cx: float = w * 0.5
	var cy: float = h * 0.5

	# Subtle translucent compass strip
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0.04, 0.07, 0.13, 0.72), true)
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0.28, 0.7, 0.9, 0.45), false, 1.0)
	# Center reticle notch
	draw_line(Vector2(cx, 0.0), Vector2(cx, 6.0), Color(1.0, 0.86, 0.25, 0.95), 2.0)
	draw_line(Vector2(cx, h - 6.0), Vector2(cx, h), Color(1.0, 0.86, 0.25, 0.95), 2.0)

	var cam_yaw: float = world_3d.camera_yaw if world_3d != null else 0.0
	var font: Font = ThemeDB.fallback_font
	var font_size: int = 12

	# Cardinal heading ticks
	for item in CARDINALS:
		var diff: float = _wrap_angle(float(item["yaw"]) - cam_yaw)
		if absf(diff) > FOV_SPAN_RAD * 0.5:
			continue
		var sx: float = cx - (diff / (FOV_SPAN_RAD * 0.5)) * (w * 0.46)
		var is_major: bool = str(item["label"]).length() == 1
		var col := Color(0.85, 0.95, 1.0, 0.9) if is_major else Color(0.55, 0.72, 0.85, 0.6)
		draw_string(font, Vector2(sx - 18.0, cy + 5.0), str(item["label"]), HORIZONTAL_ALIGNMENT_CENTER, 36.0, font_size, col)

	if game_state == null:
		return

	var p: Vector3 = game_state.planet.player_position

	# Deposit dots (within 32m)
	for dep in game_state.planet.deposits:
		var dp: Vector3 = dep["position"]
		var dv := Vector2(dp.x - p.x, dp.z - p.z)
		if dv.length() < 1.5 or dv.length() > 32.0:
			continue
		var bearing: float = atan2(-dv.x, -dv.y)
		var diff: float = _wrap_angle(bearing - cam_yaw)
		if absf(diff) > FOV_SPAN_RAD * 0.5:
			continue
		var sx: float = cx - (diff / (FOV_SPAN_RAD * 0.5)) * (w * 0.46)
		draw_circle(Vector2(sx, h - 6.0), 3.0, ElementData.get_substance_color(str(dep["element"])))

	# Alien Hub diamond markers (always visible regardless of distance)
	for hub_id in game_state.planet.hubs.keys():
		var hub: Dictionary = game_state.planet.hubs[hub_id]
		var hp: Vector3 = hub["position"]
		var dv := Vector2(hp.x - p.x, hp.z - p.z)
		if dv.length() < 1.5:
			continue
		var bearing: float = atan2(-dv.x, -dv.y)
		var diff: float = _wrap_angle(bearing - cam_yaw)
		if absf(diff) > FOV_SPAN_RAD * 0.5:
			continue
		var sx: float = cx - (diff / (FOV_SPAN_RAD * 0.5)) * (w * 0.46)
		var active: bool = bool(hub.get("activated", false))
		var is_core: bool = bool(hub.get("is_core", false))
		var h_col := Color(1.0, 0.86, 0.25) if (active and is_core) else (Color(0.25, 0.96, 1.0) if active else Color(0.96, 0.44, 0.24))
		var r: float = 5.0 if is_core else 4.0
		var tri := PackedVector2Array([
			Vector2(sx, 2.0),
			Vector2(sx + r, 2.0 + r),
			Vector2(sx, 2.0 + r * 2.0),
			Vector2(sx - r, 2.0 + r)
		])
		draw_colored_polygon(tri, h_col)
