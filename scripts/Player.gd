class_name Player
extends Node2D

var target_x: float = 195.0
var min_x: float = 40.0
var max_x: float = 350.0

var is_dashing: bool = false
var has_shield: bool = false
var alive: bool = true

var _vel_x: float = 0.0
var _tilt: float = 0.0
var _pulse: float = 0.0
var _trail: Array[Vector2] = []
const MAX_TRAIL := 16


func reset_state(start_pos: Vector2, left_bound: float, right_bound: float) -> void:
	min_x = left_bound
	max_x = right_bound
	position = start_pos
	target_x = start_pos.x
	is_dashing = false
	has_shield = false
	alive = true
	_vel_x = 0.0
	_tilt = 0.0
	_trail.clear()
	queue_redraw()


func update_bounds(left_bound: float, right_bound: float, y_pos: float) -> void:
	min_x = left_bound
	max_x = right_bound
	position.y = y_pos
	target_x = clampf(target_x, min_x, max_x)
	position.x = clampf(position.x, min_x, max_x)


func apply_drag_delta(dx: float) -> void:
	target_x = clampf(target_x + dx * GameConfig.DRAG_SENSITIVITY, min_x, max_x)


func step(delta: float, scroll_speed: float) -> void:
	if not alive:
		queue_redraw()
		return

	_pulse += delta * 6.5

	# Snappy yet buttery follow toward target_x
	var prev_x := position.x
	var follow_rate := 28.0
	position.x = lerpf(position.x, target_x, 1.0 - exp(-follow_rate * delta))
	position.x = clampf(position.x, min_x, max_x)
	_vel_x = (position.x - prev_x) / maxf(delta, 0.001)

	var desired_tilt := clampf(_vel_x * 0.00055, -0.42, 0.42)
	_tilt = lerpf(_tilt, desired_tilt, 1.0 - exp(-18.0 * delta))

	# Shift existing trail points downward to simulate high-speed upward flight
	var dy := scroll_speed * delta
	for i in _trail.size():
		_trail[i].y += dy
	_trail.push_front(position)
	if _trail.size() > MAX_TRAIL:
		_trail.resize(MAX_TRAIL)

	queue_redraw()


func _draw() -> void:
	if not alive:
		return

	var main_col := GameConfig.COL_PLAYER_DASH if is_dashing else GameConfig.COL_PLAYER

	# Motion trail (drawn in local space relative to current position)
	for i in range(1, _trail.size()):
		var t := 1.0 - float(i) / float(MAX_TRAIL)
		var local_pt := _trail[i] - position
		var r := GameConfig.PLAYER_RADIUS * (0.72 if is_dashing else 0.52) * t
		var col := main_col
		col.a = t * (0.48 if is_dashing else 0.30)
		draw_circle(local_pt, r, col)

	# Outer glow aura
	var glow := main_col
	glow.a = 0.22 if is_dashing else 0.14
	draw_circle(Vector2.ZERO, GameConfig.PLAYER_RADIUS * (2.25 if is_dashing else 1.75), glow)

	# Shield ring if active
	if has_shield:
		var shield_r := GameConfig.PLAYER_RADIUS + 9.0 + sin(_pulse) * 1.6
		var scol := GameConfig.COL_SHIELD
		scol.a = 0.85
		draw_arc(Vector2.ZERO, shield_r, 0.0, TAU, 36, scol, 2.6, true)
		scol.a = 0.14
		draw_circle(Vector2.ZERO, shield_r, scol)

	# Sleek neon dart ship rotated by horizontal tilt
	var stretch_y := 1.18 if is_dashing else 1.0
	var squash_x := 0.88 if is_dashing else 1.0
	var pts := PackedVector2Array([
		Vector2(0.0, -21.0 * stretch_y),
		Vector2(15.0 * squash_x, 14.0),
		Vector2(0.0, 7.0),
		Vector2(-15.0 * squash_x, 14.0),
	])
	var inner_pts := PackedVector2Array([
		Vector2(0.0, -12.0 * stretch_y),
		Vector2(6.5 * squash_x, 6.0),
		Vector2(0.0, 2.0),
		Vector2(-6.5 * squash_x, 6.0),
	])

	var rot := Transform2D(_tilt, Vector2.ZERO)
	for i in pts.size():
		pts[i] = rot * pts[i]
	for i in inner_pts.size():
		inner_pts[i] = rot * inner_pts[i]

	draw_colored_polygon(pts, main_col)
	draw_colored_polygon(inner_pts, Color(1.0, 1.0, 1.0, 0.92))
