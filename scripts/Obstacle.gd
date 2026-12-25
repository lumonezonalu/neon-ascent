class_name Obstacle
extends Node2D

enum Kind {
	STATIC_BAR,
	MOVING_BAR,
	CRYSTAL,
	SHIELD,
}

var kind: Kind = Kind.STATIC_BAR
var box_size: Vector2 = Vector2(96.0, 22.0)
var pickup_radius: float = 14.0

var move_speed: float = 0.0
var move_min_x: float = 40.0
var move_max_x: float = 350.0
var move_dir: float = 1.0

var grazed: bool = false
var collected_or_smashed: bool = false
var _anim_t: float = 0.0


func setup_bar(pos: Vector2, size: Vector2, moving: bool, min_x: float, max_x: float, speed: float) -> void:
	position = pos
	box_size = size
	kind = Kind.MOVING_BAR if moving else Kind.STATIC_BAR
	move_min_x = min_x + size.x * 0.5
	move_max_x = max_x - size.x * 0.5
	move_speed = speed
	move_dir = 1.0 if randf() > 0.5 else -1.0
	queue_redraw()


func setup_pickup(pos: Vector2, is_shield: bool) -> void:
	position = pos
	kind = Kind.SHIELD if is_shield else Kind.CRYSTAL
	pickup_radius = 15.0 if is_shield else 13.0
	queue_redraw()


func is_hazard() -> bool:
	return kind == Kind.STATIC_BAR or kind == Kind.MOVING_BAR


func step(delta: float, scroll_speed: float) -> void:
	_anim_t += delta * 5.0
	position.y += scroll_speed * delta
	if kind == Kind.MOVING_BAR:
		position.x += move_dir * move_speed * delta
		if position.x < move_min_x:
			position.x = move_min_x
			move_dir = 1.0
		elif position.x > move_max_x:
			position.x = move_max_x
			move_dir = -1.0
	if not is_hazard():
		queue_redraw()


func distance_to_circle(center: Vector2) -> float:
	if is_hazard():
		var half := box_size * 0.5
		var closest := Vector2(
			clampf(center.x, position.x - half.x, position.x + half.x),
			clampf(center.y, position.y - half.y, position.y + half.y)
		)
		return center.distance_to(closest)
	return center.distance_to(position) - pickup_radius


func _draw() -> void:
	match kind:
		Kind.STATIC_BAR, Kind.MOVING_BAR:
			var col := GameConfig.COL_OBSTACLE_MOVING if kind == Kind.MOVING_BAR else GameConfig.COL_OBSTACLE_STATIC
			var rect := Rect2(-box_size * 0.5, box_size)
			# Soft neon halo
			var halo := col
			halo.a = 0.22
			draw_rect(rect.grow(5.0), halo, true)
			# Core bar
			draw_rect(rect, col, true)
			# Bright inner highlight strip
			var inner := Rect2(-box_size.x * 0.44, -box_size.y * 0.22, box_size.x * 0.88, box_size.y * 0.44)
			draw_rect(inner, Color(1.0, 1.0, 1.0, 0.45), true)
			if kind == Kind.MOVING_BAR:
				# Directional chevrons hint
				var dot_col := Color(1.0, 1.0, 1.0, 0.85)
				draw_circle(Vector2(-box_size.x * 0.34, 0.0), 2.8, dot_col)
				draw_circle(Vector2(box_size.x * 0.34, 0.0), 2.8, dot_col)

		Kind.CRYSTAL:
			var pulse := 1.0 + sin(_anim_t) * 0.12
			var r := pickup_radius * pulse
			var glow := GameConfig.COL_CRYSTAL
			glow.a = 0.24
			draw_circle(Vector2.ZERO, r * 1.55, glow)
			var pts := PackedVector2Array([
				Vector2(0.0, -r),
				Vector2(r * 0.78, 0.0),
				Vector2(0.0, r),
				Vector2(-r * 0.78, 0.0),
			])
			draw_colored_polygon(pts, GameConfig.COL_CRYSTAL)
			var inner := PackedVector2Array([
				Vector2(0.0, -r * 0.52),
				Vector2(r * 0.38, 0.0),
				Vector2(0.0, r * 0.52),
				Vector2(-r * 0.38, 0.0),
			])
			draw_colored_polygon(inner, Color(1.0, 1.0, 1.0, 0.9))

		Kind.SHIELD:
			var pulse := 1.0 + sin(_anim_t * 1.2) * 0.1
			var r := pickup_radius * pulse
			var glow := GameConfig.COL_SHIELD
			glow.a = 0.24
			draw_circle(Vector2.ZERO, r * 1.5, glow)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, GameConfig.COL_SHIELD, 3.0, true)
			draw_circle(Vector2.ZERO, r * 0.42, Color(1.0, 1.0, 1.0, 0.9))
