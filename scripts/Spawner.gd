class_name Spawner
extends RefCounted

var _dist_since_spawn: float = 0.0
var _next_spawn_dist: float = 210.0
var _wave_count: int = 0
var _time_since_shield: float = 0.0


func reset() -> void:
	_dist_since_spawn = 0.0
	_next_spawn_dist = 180.0
	_wave_count = 0
	_time_since_shield = 0.0


func update(delta: float, scroll_speed: float, difficulty: float, track_left: float, track_right: float, container: Node2D) -> Array[Obstacle]:
	var spawned: Array[Obstacle] = []
	_dist_since_spawn += scroll_speed * delta
	_time_since_shield += delta

	if _dist_since_spawn < _next_spawn_dist:
		return spawned

	_dist_since_spawn = 0.0
	_wave_count += 1

	# Spacing shrinks gently as difficulty increases from 0.0 -> 1.0
	_next_spawn_dist = lerpf(245.0, 170.0, difficulty) + randf_range(-18.0, 22.0)

	var track_w := track_right - track_left
	var spawn_y := -44.0
	var gap_w := lerpf(132.0, 90.0, difficulty)

	var pattern := randi() % 100
	if pattern < 42:
		# Split gate with a guaranteed passable gap
		var gap_center := randf_range(track_left + gap_w * 0.55, track_right - gap_w * 0.55)
		var left_w := (gap_center - gap_w * 0.5) - track_left
		var right_w := track_right - (gap_center + gap_w * 0.5)

		if left_w > 26.0:
			var ob_l := Obstacle.new()
			ob_l.setup_bar(Vector2(track_left + left_w * 0.5, spawn_y), Vector2(left_w, 22.0), false, track_left, track_right, 0.0)
			container.add_child(ob_l)
			spawned.append(ob_l)
		if right_w > 26.0:
			var ob_r := Obstacle.new()
			ob_r.setup_bar(Vector2(track_right - right_w * 0.5, spawn_y), Vector2(right_w, 22.0), false, track_left, track_right, 0.0)
			container.add_child(ob_r)
			spawned.append(ob_r)

		# Place a crystal near the gap edge for rewarding risk/reward
		if randf() < 0.65:
			var offset := randf_range(-gap_w * 0.22, gap_w * 0.22)
			var cr := Obstacle.new()
			cr.setup_pickup(Vector2(gap_center + offset, spawn_y - 52.0), false)
			container.add_child(cr)
			spawned.append(cr)

	elif pattern < 76:
		# Moving laser sweeper bar
		var bar_w := clampf(track_w * lerpf(0.32, 0.44, difficulty), 86.0, track_w - gap_w)
		var speed := lerpf(95.0, 215.0, difficulty)
		var start_x := randf_range(track_left + bar_w * 0.5, track_right - bar_w * 0.5)
		var mob := Obstacle.new()
		mob.setup_bar(Vector2(start_x, spawn_y), Vector2(bar_w, 22.0), true, track_left, track_right, speed)
		container.add_child(mob)
		spawned.append(mob)

		if randf() < 0.55:
			var cr := Obstacle.new()
			cr.setup_pickup(Vector2(randf_range(track_left + 32.0, track_right - 32.0), spawn_y - 68.0), false)
			container.add_child(cr)
			spawned.append(cr)

	else:
		# Staggered dual blocks (chicane)
		var bar_w := clampf(track_w * 0.46, 110.0, track_w - gap_w)
		var on_left := randf() > 0.5
		var x1 := (track_left + bar_w * 0.5) if on_left else (track_right - bar_w * 0.5)
		var x2 := (track_right - bar_w * 0.5) if on_left else (track_left + bar_w * 0.5)

		var ob1 := Obstacle.new()
		ob1.setup_bar(Vector2(x1, spawn_y), Vector2(bar_w, 22.0), false, track_left, track_right, 0.0)
		container.add_child(ob1)
		spawned.append(ob1)

		var ob2 := Obstacle.new()
		ob2.setup_bar(Vector2(x2, spawn_y - 96.0), Vector2(bar_w, 22.0), false, track_left, track_right, 0.0)
		container.add_child(ob2)
		spawned.append(ob2)

		var cr := Obstacle.new()
		cr.setup_pickup(Vector2(lerpf(track_left, track_right, 0.5), spawn_y - 48.0), false)
		container.add_child(cr)
		spawned.append(cr)

	# Periodic shield orb
	if _time_since_shield >= 15.0 and randf() < 0.45:
		_time_since_shield = 0.0
		var sh := Obstacle.new()
		sh.setup_pickup(Vector2(randf_range(track_left + 40.0, track_right - 40.0), spawn_y - 110.0), true)
		container.add_child(sh)
		spawned.append(sh)

	return spawned
