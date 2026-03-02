extends Sprite2D

const BALL_RADIUS: float = 22.0
const BALL_COLOR: Color = Color(1.0, 0.55, 0.12, 1.0)
const MAX_DRAG_DISTANCE: float = 240.0
const ARROW_SCALE: float = 1.0
const ARROW_COLOR: Color = Color(1.0, 1.0, 1.0, 0.95)
const HOOP_RIM_RADIUS: float = 24.0
const HOOP_RIM_COLOR: Color = Color(1.0, 0.2, 0.12, 1.0)
const HOOP_BOARD_COLOR: Color = Color(0.95, 0.95, 0.95, 1.0)
const COURT_WOOD_COLOR: Color = Color(0.79, 0.61, 0.42, 1.0)
const COURT_LINE_COLOR: Color = Color(0.98, 0.98, 0.98, 1.0)
const PAINT_COLOR: Color = Color(0.16, 0.25, 0.60, 0.92)
const CROWD_COLOR: Color = Color(0.12, 0.12, 0.12, 0.22)
const TEAM_COLOR: Color = Color(0.96, 0.96, 0.96, 1.0)
const OPP_COLOR: Color = Color(0.90, 0.18, 0.18, 1.0)
const SKIN_COLOR: Color = Color(0.97, 0.79, 0.65, 1.0)
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.22)
const STAR_RING_COLOR: Color = Color(0.96, 0.96, 0.22, 0.95)

var is_dragging: bool = false
var drag_mouse_global: Vector2 = Vector2.ZERO
var center_global: Vector2 = Vector2.ZERO
var hoop_global: Vector2 = Vector2.ZERO
var controlled_player_local: Vector2 = Vector2(-220.0, 120.0)

var team_offsets: Array[Vector2] = [
	Vector2(-220.0, 120.0),
	Vector2(-100.0, 160.0),
	Vector2(140.0, 120.0),
	Vector2(250.0, 40.0)
]

var opponent_offsets: Array[Vector2] = [
	Vector2(-160.0, -30.0),
	Vector2(40.0, -80.0),
	Vector2(190.0, -30.0),
	Vector2(280.0, 90.0)
]

func _ready() -> void:
	center_global = get_viewport_rect().size * 0.5
	global_position = center_global
	hoop_global = Vector2(center_global.x + 220.0, center_global.y - 150.0)
	queue_redraw()

func _process(_delta: float) -> void:
	var viewport_center: Vector2 = get_viewport_rect().size * 0.5
	if viewport_center != center_global:
		center_global = viewport_center
		hoop_global = _get_clamped_hoop_position(hoop_global)
		if not is_dragging:
			queue_redraw()
	global_position = center_global

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if event.position.distance_to(global_position) <= BALL_RADIUS:
				is_dragging = true
				drag_mouse_global = event.position
				queue_redraw()
		elif is_dragging:
			hoop_global = _get_clamped_hoop_position(event.position)
			is_dragging = false
			queue_redraw()

	if event is InputEventMouseMotion and is_dragging:
		drag_mouse_global = event.position
		queue_redraw()

func _draw() -> void:
	_draw_court()
	_draw_players()
	_draw_hud()

	if is_dragging:
		_draw_trajectory(_get_clamped_hoop_position(drag_mouse_global))
	else:
		_draw_trajectory(hoop_global)

	draw_circle(Vector2.ZERO, BALL_RADIUS, BALL_COLOR)
	_draw_ball_lines()
	_draw_hoop(to_local(hoop_global))

	if is_dragging:
		var pull_vector: Vector2 = _get_clamped_pull_vector(drag_mouse_global)
		var arrow_end: Vector2 = -pull_vector * ARROW_SCALE
		draw_line(Vector2.ZERO, arrow_end, ARROW_COLOR, 8.0)
		_draw_arrow_head(arrow_end)

func _get_clamped_pull_vector(mouse_global: Vector2) -> Vector2:
	return (mouse_global - global_position).limit_length(MAX_DRAG_DISTANCE)

func _draw_court() -> void:
	var view_size: Vector2 = get_viewport_rect().size
	var margin: float = 44.0
	var court_rect: Rect2 = Rect2(-view_size * 0.5 + Vector2(margin, margin), view_size - Vector2.ONE * margin * 2.0)

	draw_rect(Rect2(-view_size * 0.5, view_size), Color(0.17, 0.40, 0.17, 1.0))
	draw_rect(court_rect, COURT_WOOD_COLOR)

	for i in range(8):
		var y: float = court_rect.position.y + (float(i + 1) * court_rect.size.y / 9.0)
		draw_line(Vector2(court_rect.position.x, y), Vector2(court_rect.end.x, y), Color(1.0, 1.0, 1.0, 0.07), 2.0)

	draw_rect(Rect2(court_rect.position + Vector2(8.0, 8.0), Vector2(court_rect.size.x - 16.0, court_rect.size.y - 16.0)), Color(1, 1, 1, 0), false, 4.0)

	var paint_size: Vector2 = Vector2(220.0, 180.0)
	var paint_pos: Vector2 = Vector2(court_rect.end.x - paint_size.x - 24.0, -paint_size.y * 0.5)
	draw_rect(Rect2(paint_pos, paint_size), PAINT_COLOR)
	draw_rect(Rect2(paint_pos, paint_size), COURT_LINE_COLOR, false, 3.0)

	var arc_center: Vector2 = Vector2(paint_pos.x, 0.0)
	draw_arc(arc_center, 170.0, -PI * 0.52, PI * 0.52, 46, COURT_LINE_COLOR, 3.0)

	var crowd_top: Rect2 = Rect2(Vector2(court_rect.position.x, court_rect.position.y - 26.0), Vector2(court_rect.size.x, 20.0))
	var crowd_bottom: Rect2 = Rect2(Vector2(court_rect.position.x, court_rect.end.y + 6.0), Vector2(court_rect.size.x, 20.0))
	draw_rect(crowd_top, CROWD_COLOR)
	draw_rect(crowd_bottom, CROWD_COLOR)

func _draw_players() -> void:
	for player_offset in team_offsets:
		_draw_player(player_offset, TEAM_COLOR)
	for player_offset in opponent_offsets:
		_draw_player(player_offset, OPP_COLOR)

	draw_arc(controlled_player_local, 26.0, 0.0, TAU, 40, STAR_RING_COLOR, 4.0)
	draw_circle(controlled_player_local + Vector2(0.0, -33.0), 6.0, STAR_RING_COLOR)

	for player_offset in team_offsets:
		if player_offset == controlled_player_local:
			continue
		var dir: Vector2 = (Vector2(320.0, -120.0) - player_offset).normalized()
		var arrow_start: Vector2 = player_offset + dir * 18.0
		var arrow_end: Vector2 = arrow_start + dir * 28.0
		draw_line(arrow_start, arrow_end, Color(1.0, 1.0, 1.0, 0.55), 3.0)
		var side: Vector2 = dir.orthogonal() * 5.0
		draw_colored_polygon(PackedVector2Array([arrow_end, arrow_end - dir * 10.0 + side, arrow_end - dir * 10.0 - side]), Color(1.0, 1.0, 1.0, 0.55))

func _draw_player(local_position: Vector2, jersey_color: Color) -> void:
	draw_circle(local_position + Vector2(2.0, 4.0), 20.0, SHADOW_COLOR)
	draw_circle(local_position, 17.0, jersey_color)
	draw_circle(local_position + Vector2(0.0, -2.0), 9.0, SKIN_COLOR)

func _draw_hud() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var top_left: Vector2 = -get_viewport_rect().size * 0.5 + Vector2(24.0, 30.0)
	var top_right: Vector2 = Vector2(get_viewport_rect().size.x * 0.5 - 280.0, -get_viewport_rect().size.y * 0.5 + 30.0)

	draw_rect(Rect2(top_left + Vector2(0.0, 8.0), Vector2(170.0, 18.0)), Color(0.10, 0.10, 0.10, 0.7))
	draw_rect(Rect2(top_left + Vector2(2.0, 10.0), Vector2(120.0, 14.0)), Color(0.15, 0.85, 0.20, 0.9))
	draw_string(font, top_left, "NRG", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color(1, 1, 1, 1))

	draw_rect(Rect2(top_right + Vector2(-10.0, -20.0), Vector2(260.0, 34.0)), Color(0.08, 0.08, 0.08, 0.72))
	draw_string(font, top_right, "HOME 84 - AWAY 82   01:12", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, Color(1, 1, 1, 1))

func _draw_trajectory(target_global: Vector2) -> void:
	var target_local: Vector2 = to_local(target_global)
	var p0: Vector2 = Vector2.ZERO
	var p2: Vector2 = target_local
	var mid: Vector2 = (p0 + p2) * 0.5 + Vector2(0.0, -80.0)

	for i in range(16):
		var t: float = float(i) / 15.0
		var point: Vector2 = _quadratic_bezier(p0, mid, p2, t)
		draw_circle(point, 3.5, Color(1.0, 0.95, 0.45, 0.72))

func _quadratic_bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	var omt: float = 1.0 - t
	return omt * omt * p0 + 2.0 * omt * t * p1 + t * t * p2

func _draw_ball_lines() -> void:
	draw_arc(Vector2.ZERO, BALL_RADIUS - 4.0, -PI * 0.35, PI * 0.35, 20, Color(0.1, 0.1, 0.1, 0.9), 2.0)
	draw_arc(Vector2.ZERO, BALL_RADIUS - 4.0, PI * 0.65, PI * 1.35, 20, Color(0.1, 0.1, 0.1, 0.9), 2.0)
	draw_line(Vector2(-BALL_RADIUS + 4.0, 0.0), Vector2(BALL_RADIUS - 4.0, 0.0), Color(0.1, 0.1, 0.1, 0.9), 2.0)
	draw_line(Vector2(0.0, -BALL_RADIUS + 4.0), Vector2(0.0, BALL_RADIUS - 4.0), Color(0.1, 0.1, 0.1, 0.9), 2.0)

func _draw_arrow_head(tip: Vector2) -> void:
	var direction: Vector2 = tip.normalized()
	if direction == Vector2.ZERO:
		return

	var head_size: float = 26.0
	var side: Vector2 = direction.orthogonal() * (head_size * 0.55)
	var base: Vector2 = tip - direction * head_size
	var points: PackedVector2Array = PackedVector2Array([tip, base + side, base - side])
	draw_colored_polygon(points, ARROW_COLOR)

func _draw_hoop(local_hoop_position: Vector2) -> void:
	var board_size: Vector2 = Vector2(76.0, 10.0)
	var board_pos: Vector2 = local_hoop_position + Vector2(-board_size.x * 0.5, -34.0)
	draw_rect(Rect2(board_pos, board_size), HOOP_BOARD_COLOR)
	draw_arc(local_hoop_position, HOOP_RIM_RADIUS, PI * 0.05, PI * 0.95, 28, HOOP_RIM_COLOR, 6.0)
	draw_arc(local_hoop_position, HOOP_RIM_RADIUS + 8.0, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.22), 2.0)
	draw_line(local_hoop_position + Vector2(-9.0, 0.0), local_hoop_position + Vector2(9.0, 0.0), Color(1.0, 1.0, 0.25, 0.95), 2.0)
	draw_line(local_hoop_position + Vector2(0.0, -9.0), local_hoop_position + Vector2(0.0, 9.0), Color(1.0, 1.0, 0.25, 0.95), 2.0)

func _get_clamped_hoop_position(mouse_global: Vector2) -> Vector2:
	var viewport_size: Vector2 = get_viewport_rect().size
	var margin_x: float = HOOP_RIM_RADIUS + 16.0
	var margin_y_top: float = 70.0
	var margin_y_bottom: float = viewport_size.y - 70.0
	return Vector2(
		clampf(mouse_global.x, margin_x, viewport_size.x - margin_x),
		clampf(mouse_global.y, margin_y_top, margin_y_bottom)
	)
