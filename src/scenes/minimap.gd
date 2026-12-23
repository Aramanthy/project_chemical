class_name MinimapControl
extends Control

## Live planetary radar widget (180x180) displaying deposits, alien power hubs,
## deployed machines, and the player's position and facing/camera direction.

var game_state: GameState
var world_3d: PlanetWorld3D

var _redraw_timer: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(180.0, 180.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func bind(state: GameState, world: PlanetWorld3D) -> void:
	game_state = state
	world_3d = world
	queue_redraw()

func _process(delta: float) -> void:
	if not visible or game_state == null:
		return
	_redraw_timer += delta
	if _redraw_timer >= 0.08:
		_redraw_timer = 0.0
		queue_redraw()

func _world_to_map(pos: Vector3, center: Vector2, scale: float) -> Vector2:
	return center + Vector2(pos.x * scale, pos.z * scale)

func _draw() -> void:
	var rect_size: Vector2 = size
	if rect_size.x <= 1.0 or rect_size.y <= 1.0:
		rect_size = custom_minimum_size
	var center: Vector2 = rect_size * 0.5
	var radius: float = min(rect_size.x, rect_size.y) * 0.5 - 6.0
	var scale: float = radius / PlanetGrid.WORLD_HALF_EXTENT

	# Radar backdrop & rings
	draw_rect(Rect2(Vector2.ZERO, rect_size), Color(0.05, 0.08, 0.14, 0.82), true)
	draw_rect(Rect2(Vector2.ZERO, rect_size), Color(0.28, 0.72, 0.92, 0.65), false, 1.5)
	draw_circle(center, radius, Color(0.08, 0.13, 0.2, 0.65))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.3, 0.75, 0.92, 0.5), 1.2)
	draw_arc(center, radius * 0.5, 0.0, TAU, 36, Color(0.3, 0.75, 0.92, 0.25), 1.0)
	draw_line(Vector2(center.x - radius, center.y), Vector2(center.x + radius, center.y), Color(0.3, 0.75, 0.92, 0.18), 1.0)
	draw_line(Vector2(center.x, center.y - radius), Vector2(center.x, center.y + radius), Color(0.3, 0.75, 0.92, 0.18), 1.0)

	if game_state == null:
		return

	# Deposit dots
	for dep in game_state.planet.deposits:
		var pt: Vector2 = _world_to_map(dep["position"], center, scale)
		var col: Color = ElementData.get_substance_color(str(dep["element"]))
		draw_circle(pt, 3.8, col)

	# Deployed machines
	for m in game_state.machines:
		var mpt: Vector2 = _world_to_map(m.world_position, center, scale)
		var mc: Color = Color(0.45, 0.95, 1.0) if m is AutoExtractor else Color(1.0, 0.62, 0.22)
		draw_rect(Rect2(mpt - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), mc, true)

	# Alien hubs (diamonds)
	for hub_id in game_state.planet.hubs.keys():
		var h: Dictionary = game_state.planet.hubs[hub_id]
		var hpt: Vector2 = _world_to_map(h["position"], center, scale)
		var active: bool = bool(h.get("activated", false))
		var is_core: bool = bool(h.get("is_core", false))
		var d: float = 6.5 if is_core else 5.0
		var h_col: Color
		if active:
			h_col = Color(1.0, 0.88, 0.25) if is_core else Color(0.25, 0.98, 1.0)
		else:
			h_col = Color(0.95, 0.42, 0.25)
		var diamond := PackedVector2Array([
			hpt + Vector2(0.0, -d),
			hpt + Vector2(d, 0.0),
			hpt + Vector2(0.0, d),
			hpt + Vector2(-d, 0.0)
		])
		draw_colored_polygon(diamond, h_col)

	# Player directional arrow matching camera_yaw
	var p_pt: Vector2 = _world_to_map(game_state.planet.player_position, center, scale)
	var yaw: float = world_3d.camera_yaw if world_3d else 0.0
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var right := Vector2(cos(yaw), -sin(yaw))
	var arrow := PackedVector2Array([
		p_pt + fwd * 7.5,
		p_pt - fwd * 4.5 + right * 4.5,
		p_pt - fwd * 2.5,
		p_pt - fwd * 4.5 - right * 4.5
	])
	draw_colored_polygon(arrow, Color.WHITE)
