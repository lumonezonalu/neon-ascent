extends Node2D

enum State {
	MENU,
	PLAYING,
	GAMEOVER,
}

var state: State = State.MENU

var save_mgr := SaveManager.new()
var spawner := Spawner.new()
var sfx: SoundSynth
var world_root: Node2D
var obstacle_layer: Node2D
var player: Player

# Viewport & playfield metrics
var vp_size := Vector2(GameConfig.BASE_WIDTH, GameConfig.BASE_HEIGHT)
var track_left: float = GameConfig.TRACK_MARGIN
var track_right: float = GameConfig.BASE_WIDTH - GameConfig.TRACK_MARGIN
var player_y: float = GameConfig.BASE_HEIGHT * GameConfig.PLAYER_Y_RATIO

# Run state
var obstacles: Array[Obstacle] = []
var score: float = 0.0
var distance_px: float = 0.0
var elapsed: float = 0.0
var scroll_speed: float = GameConfig.BASE_SCROLL_SPEED
var energy: float = 35.0
var dash_timer: float = 0.0
var combo: int = 1
var combo_timer: float = 0.0

# Juice: hitstop, shake, background scroll, particles, floating popups
var hitstop_timer: float = 0.0
var shake_strength: float = 0.0
var grid_offset_y: float = 0.0
var stars: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var popups: Array[Dictionary] = []

# Touch / pointer gesture tracking
var _pointer_down: bool = false
var _pointer_index: int = -1
var _press_start_pos := Vector2.ZERO
var _press_start_time: float = 0.0
var _press_moved_dist: float = 0.0
var _last_pointer_pos := Vector2.ZERO

# UI nodes
var ui_font: SystemFont
var ui_layer: CanvasLayer
var hud_root: Control
var score_label: Label
var height_label: Label
var combo_label: Label
var energy_bar_bg: ColorRect
var energy_bar_fill: ColorRect
var dash_hint_label: Label
var mute_btn: Button

var menu_panel: Control
var menu_best_label: Label
var gameover_panel: Control
var go_score_label: Label
var go_best_label: Label
var go_new_best_label: Label


func _ready() -> void:
	randomize()
	save_mgr.load_data()

	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "SF Pro Display", "Helvetica Neue", "Noto Sans CJK SC", "sans-serif"])
	ui_font.multichannel_signed_distance_field = false

	world_root = Node2D.new()
	add_child(world_root)

	obstacle_layer = Node2D.new()
	world_root.add_child(obstacle_layer)

	player = Player.new()
	world_root.add_child(player)

	sfx = SoundSynth.new()
	sfx.muted = save_mgr.muted
	add_child(sfx)

	_init_stars()
	_build_ui()
	_update_layout()
	get_viewport().size_changed.connect(_update_layout)

	player.reset_state(Vector2(vp_size.x * 0.5, player_y), track_left + GameConfig.PLAYER_RADIUS, track_right - GameConfig.PLAYER_RADIUS)
	_enter_menu()


func _init_stars() -> void:
	stars.clear()
	for i in 48:
		stars.append({
			"x": randf(),
			"y": randf(),
			"speed": randf_range(0.25, 0.95),
			"size": randf_range(1.2, 2.8),
			"alpha": randf_range(0.2, 0.75),
		})


func _update_layout() -> void:
	vp_size = get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(GameConfig.BASE_WIDTH, GameConfig.BASE_HEIGHT)

	var playable_w := minf(vp_size.x - GameConfig.TRACK_MARGIN * 2.0, 440.0)
	track_left = (vp_size.x - playable_w) * 0.5
	track_right = track_left + playable_w
	player_y = vp_size.y * GameConfig.PLAYER_Y_RATIO

	if player != null:
		player.update_bounds(track_left + GameConfig.PLAYER_RADIUS, track_right - GameConfig.PLAYER_RADIUS, player_y)

	_layout_ui()


func _get_top_safe_inset() -> float:
	var win_size := Vector2(DisplayServer.window_get_size())
	if win_size.y <= 0.0:
		return 44.0
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.y <= 0:
		return 44.0
	var ratio := vp_size.y / win_size.y
	return maxf(float(safe.position.y) * ratio, 20.0)


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_root)

	score_label = _make_label("0", 42, Color(0.96, 0.99, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	hud_root.add_child(score_label)

	height_label = _make_label("0 m", 15, Color(0.58, 0.76, 0.96, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	hud_root.add_child(height_label)

	combo_label = _make_label("", 20, GameConfig.COL_GRAZE, HORIZONTAL_ALIGNMENT_CENTER)
	hud_root.add_child(combo_label)

	energy_bar_bg = ColorRect.new()
	energy_bar_bg.color = Color(0.14, 0.19, 0.32, 0.85)
	energy_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(energy_bar_bg)

	energy_bar_fill = ColorRect.new()
	energy_bar_fill.color = GameConfig.COL_CRYSTAL
	energy_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_bar_bg.add_child(energy_bar_fill)

	dash_hint_label = _make_label("ENERGY 35%", 13, Color(0.75, 0.92, 1.0, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	hud_root.add_child(dash_hint_label)

	mute_btn = _make_button("SFX ON" if not save_mgr.muted else "SFX OFF", 13)
	mute_btn.pressed.connect(_on_toggle_mute)
	ui_layer.add_child(mute_btn)

	# --- Menu overlay ---
	menu_panel = Control.new()
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(menu_panel)

	var title := _make_label("NEON\nASCENT", 54, GameConfig.COL_PLAYER, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "Title"
	menu_panel.add_child(title)

	var sub := _make_label("单指左右拖动闪避 · 贴边擦弹充能\n能量满时点按或上滑发动无敌冲刺", 15, Color(0.80, 0.88, 1.0, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	sub.name = "Subtitle"
	menu_panel.add_child(sub)

	menu_best_label = _make_label("BEST 0", 16, GameConfig.COL_GRAZE, HORIZONTAL_ALIGNMENT_CENTER)
	menu_panel.add_child(menu_best_label)

	var start_btn := _make_button("点击开始  PLAY", 22)
	start_btn.name = "StartBtn"
	start_btn.pressed.connect(_start_game)
	menu_panel.add_child(start_btn)

	# --- Game Over overlay ---
	gameover_panel = Control.new()
	gameover_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	gameover_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gameover_panel.visible = false
	ui_layer.add_child(gameover_panel)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.07, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gameover_panel.add_child(dim)

	var go_title := _make_label("SIGNAL LOST", 36, GameConfig.COL_OBSTACLE_STATIC, HORIZONTAL_ALIGNMENT_CENTER)
	go_title.name = "GoTitle"
	gameover_panel.add_child(go_title)

	go_score_label = _make_label("0", 56, Color(1.0, 1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	gameover_panel.add_child(go_score_label)

	go_new_best_label = _make_label("★ NEW BEST ★", 18, GameConfig.COL_GRAZE, HORIZONTAL_ALIGNMENT_CENTER)
	gameover_panel.add_child(go_new_best_label)

	go_best_label = _make_label("BEST 0  ·  0 m", 16, Color(0.75, 0.85, 1.0, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	gameover_panel.add_child(go_best_label)

	var retry_btn := _make_button("再来一局  RETRY", 22)
	retry_btn.name = "RetryBtn"
	retry_btn.pressed.connect(_start_game)
	gameover_panel.add_child(retry_btn)


func _layout_ui() -> void:
	if hud_root == null:
		return
	var top := _get_top_safe_inset()
	var w := vp_size.x
	var h := vp_size.y

	score_label.position = Vector2(0.0, top + 6.0)
	score_label.size = Vector2(w, 50.0)

	height_label.position = Vector2(0.0, top + 54.0)
	height_label.size = Vector2(w, 22.0)

	combo_label.position = Vector2(0.0, top + 78.0)
	combo_label.size = Vector2(w, 28.0)

	mute_btn.position = Vector2(w - 86.0, top + 8.0)
	mute_btn.size = Vector2(72.0, 32.0)

	var bar_w := minf(w - 64.0, 280.0)
	energy_bar_bg.position = Vector2((w - bar_w) * 0.5, h - 56.0)
	energy_bar_bg.size = Vector2(bar_w, 12.0)

	dash_hint_label.position = Vector2(0.0, h - 38.0)
	dash_hint_label.size = Vector2(w, 24.0)

	# Menu layout
	var title: Label = menu_panel.get_node("Title")
	title.position = Vector2(0.0, h * 0.18)
	title.size = Vector2(w, 136.0)

	var sub: Label = menu_panel.get_node("Subtitle")
	sub.position = Vector2(20.0, h * 0.37)
	sub.size = Vector2(w - 40.0, 56.0)

	menu_best_label.position = Vector2(0.0, h * 0.47)
	menu_best_label.size = Vector2(w, 28.0)

	var start_btn: Button = menu_panel.get_node("StartBtn")
	start_btn.position = Vector2((w - 230.0) * 0.5, h * 0.56)
	start_btn.size = Vector2(230.0, 58.0)

	# Game over layout
	var go_title: Label = gameover_panel.get_node("GoTitle")
	go_title.position = Vector2(0.0, h * 0.23)
	go_title.size = Vector2(w, 48.0)

	go_score_label.position = Vector2(0.0, h * 0.32)
	go_score_label.size = Vector2(w, 68.0)

	go_new_best_label.position = Vector2(0.0, h * 0.42)
	go_new_best_label.size = Vector2(w, 28.0)

	go_best_label.position = Vector2(0.0, h * 0.47)
	go_best_label.size = Vector2(w, 28.0)

	var retry_btn: Button = gameover_panel.get_node("RetryBtn")
	retry_btn.position = Vector2((w - 230.0) * 0.5, h * 0.57)
	retry_btn.size = Vector2(230.0, 58.0)


func _make_label(text: String, font_size: int, col: Color, align: HorizontalAlignment) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if ui_font != null:
		lbl.add_theme_font_override("font", ui_font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _make_button(text: String, font_size: int) -> Button:
	var btn := Button.new()
	btn.text = text
	if ui_font != null:
		btn.add_theme_font_override("font", ui_font)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0, 1.0))

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.24, 0.42, 0.92)
	normal.border_color = GameConfig.COL_PLAYER
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(14)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.15, 0.36, 0.58, 0.96)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.24, 0.60, 0.80, 0.98)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	return btn


func _on_toggle_mute() -> void:
	sfx.muted = not sfx.muted
	save_mgr.muted = sfx.muted
	save_mgr.save_data()
	mute_btn.text = "SFX OFF" if sfx.muted else "SFX ON"


func _enter_menu() -> void:
	state = State.MENU
	hud_root.visible = false
	menu_panel.visible = true
	gameover_panel.visible = false
	menu_best_label.text = "BEST  %d   ·   %d m" % [save_mgr.best_score, save_mgr.best_height]


func _start_game() -> void:
	for ob in obstacles:
		if is_instance_valid(ob):
			ob.queue_free()
	obstacles.clear()
	particles.clear()
	rings.clear()
	popups.clear()

	spawner.reset()
	score = 0.0
	distance_px = 0.0
	elapsed = 0.0
	scroll_speed = GameConfig.BASE_SCROLL_SPEED
	energy = 35.0
	dash_timer = 0.0
	combo = 1
	combo_timer = 0.0
	hitstop_timer = 0.0
	shake_strength = 0.0
	_pointer_down = false
	_pointer_index = -1

	player.reset_state(Vector2(vp_size.x * 0.5, player_y), track_left + GameConfig.PLAYER_RADIUS, track_right - GameConfig.PLAYER_RADIUS)

	state = State.PLAYING
	hud_root.visible = true
	menu_panel.visible = false
	gameover_panel.visible = false
	sfx.play("start")
	_refresh_hud()


func _trigger_dash() -> void:
	if state != State.PLAYING or player.is_dashing or energy < GameConfig.ENERGY_MAX:
		return
	energy = 0.0
	dash_timer = GameConfig.DASH_DURATION
	player.is_dashing = true
	shake_strength = maxf(shake_strength, 8.0)
	_spawn_ring(player.position, GameConfig.COL_PLAYER_DASH, 16.0, 96.0, 0.34)
	_spawn_particles(player.position, GameConfig.COL_PLAYER_DASH, 18, 220.0)
	_spawn_popup(player.position + Vector2(0.0, -34.0), "HYPER DASH!", GameConfig.COL_PLAYER_DASH)
	sfx.play("dash")
	Input.vibrate_handheld(35)


func _end_game() -> void:
	state = State.GAMEOVER
	player.alive = false
	shake_strength = 16.0
	_spawn_ring(player.position, GameConfig.COL_OBSTACLE_STATIC, 14.0, 120.0, 0.45)
	_spawn_particles(player.position, GameConfig.COL_OBSTACLE_STATIC, 32, 300.0)
	_spawn_particles(player.position, GameConfig.COL_PLAYER, 18, 240.0)
	sfx.play("crash")
	Input.vibrate_handheld(90)

	var final_score := int(round(score))
	var final_height := int(distance_px / 22.0)
	var is_new := save_mgr.submit_run(final_score, final_height)

	go_score_label.text = str(final_score)
	go_new_best_label.visible = is_new
	go_best_label.text = "BEST %d   ·   HEIGHT %d m" % [save_mgr.best_score, final_height]
	gameover_panel.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if state == State.MENU:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
			_start_game()
		return

	if state == State.GAMEOVER:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
			_start_game()
		return

	# Touch input (primary for iPhone)
	if event is InputEventScreenTouch:
		if event.pressed and not _pointer_down:
			_pointer_down = true
			_pointer_index = event.index
			_press_start_pos = event.position
			_last_pointer_pos = event.position
			_press_start_time = Time.get_ticks_msec() * 0.001
			_press_moved_dist = 0.0
		elif not event.pressed and _pointer_down and event.index == _pointer_index:
			var held := (Time.get_ticks_msec() * 0.001) - _press_start_time
			if _press_moved_dist < 20.0 and held < 0.26:
				_trigger_dash()
			_pointer_down = false
			_pointer_index = -1

	elif event is InputEventScreenDrag and _pointer_down and event.index == _pointer_index:
		var delta_vec: Vector2 = event.position - _last_pointer_pos
		_last_pointer_pos = event.position
		_press_moved_dist += delta_vec.length()
		player.apply_drag_delta(delta_vec.x)
		# Flick up to trigger dash immediately when charged
		if energy >= GameConfig.ENERGY_MAX and (_press_start_pos.y - event.position.y) > 48.0:
			_trigger_dash()
			_press_start_pos = event.position

	# Mouse fallback for desktop / Web testing
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pointer_down = true
			_press_start_pos = event.position
			_last_pointer_pos = event.position
			_press_start_time = Time.get_ticks_msec() * 0.001
			_press_moved_dist = 0.0
		else:
			if _pointer_down:
				var held := (Time.get_ticks_msec() * 0.001) - _press_start_time
				if _press_moved_dist < 18.0 and held < 0.25:
					_trigger_dash()
			_pointer_down = false

	elif event is InputEventMouseMotion and _pointer_down:
		var delta_vec: Vector2 = event.position - _last_pointer_pos
		_last_pointer_pos = event.position
		_press_moved_dist += delta_vec.length()
		player.apply_drag_delta(delta_vec.x)
		if energy >= GameConfig.ENERGY_MAX and (_press_start_pos.y - event.position.y) > 48.0:
			_trigger_dash()
			_press_start_pos = event.position

	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_UP or event.keycode == KEY_W:
			_trigger_dash()


func _process(delta: float) -> void:
	_step_fx(delta)

	if hitstop_timer > 0.0:
		hitstop_timer -= delta
		queue_redraw()
		return

	# Camera shake decay
	if shake_strength > 0.05:
		shake_strength = lerpf(shake_strength, 0.0, 1.0 - exp(-14.0 * delta))
		world_root.position = Vector2(randf_range(-shake_strength, shake_strength), randf_range(-shake_strength, shake_strength))
	else:
		shake_strength = 0.0
		world_root.position = Vector2.ZERO

	if state != State.PLAYING:
		var idle_speed := 120.0
		_step_background(delta, idle_speed)
		if state == State.MENU:
			player.target_x = vp_size.x * 0.5 + sin(Time.get_ticks_msec() * 0.0022) * 58.0
			player.step(delta, idle_speed * 1.4)
		queue_redraw()
		return

	# Keyboard steering support for desktop testing
	var move_dir := 0.0
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		move_dir -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		move_dir += 1.0
	if move_dir != 0.0:
		player.apply_drag_delta(move_dir * GameConfig.KEYBOARD_SPEED * delta)

	elapsed += delta
	var base_speed := minf(GameConfig.BASE_SCROLL_SPEED + elapsed * GameConfig.SPEED_ACCEL_PER_SEC, GameConfig.MAX_SCROLL_SPEED)
	var difficulty := clampf((base_speed - GameConfig.BASE_SCROLL_SPEED) / (GameConfig.MAX_SCROLL_SPEED - GameConfig.BASE_SCROLL_SPEED), 0.0, 1.0)

	if player.is_dashing:
		dash_timer -= delta
		scroll_speed = base_speed * GameConfig.DASH_SPEED_MULT
		if dash_timer <= 0.0:
			player.is_dashing = false
	else:
		scroll_speed = base_speed
		energy = minf(GameConfig.ENERGY_MAX, energy + GameConfig.ENERGY_PASSIVE_PER_SEC * delta)

	if combo > 1:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 1

	distance_px += scroll_speed * delta
	score += (scroll_speed * delta * 0.045) * float(combo)

	_step_background(delta, scroll_speed)
	player.step(delta, scroll_speed)

	# Spawn new wave
	var newly_spawned := spawner.update(delta, scroll_speed, difficulty, track_left, track_right, obstacle_layer)
	for ob in newly_spawned:
		obstacles.append(ob)

	# Step & collide obstacles
	var i := obstacles.size() - 1
	while i >= 0:
		var ob := obstacles[i]
		if not is_instance_valid(ob):
			obstacles.remove_at(i)
			i -= 1
			continue

		ob.step(delta, scroll_speed)
		if ob.position.y > vp_size.y + 80.0:
			ob.queue_free()
			obstacles.remove_at(i)
			i -= 1
			continue

		var dist := ob.distance_to_circle(player.position)
		if ob.is_hazard():
			if dist < GameConfig.PLAYER_RADIUS:
				if player.is_dashing:
					# Smash through!
					var pts := 40 * combo
					score += pts
					combo = mini(combo + 1, 12)
					combo_timer = GameConfig.COMBO_TIMEOUT
					hitstop_timer = 0.028
					shake_strength = maxf(shake_strength, 7.5)
					_spawn_particles(ob.position, GameConfig.COL_PLAYER_DASH, 14, 240.0)
					_spawn_popup(ob.position, "SMASH +%d" % pts, GameConfig.COL_PLAYER_DASH)
					sfx.play("smash", randf_range(0.95, 1.18))
					Input.vibrate_handheld(20)
					ob.queue_free()
					obstacles.remove_at(i)
				elif player.has_shield:
					player.has_shield = false
					hitstop_timer = 0.055
					shake_strength = 12.0
					_spawn_ring(player.position, GameConfig.COL_SHIELD, 18.0, 110.0, 0.35)
					_spawn_particles(ob.position, GameConfig.COL_SHIELD, 20, 260.0)
					_spawn_popup(player.position + Vector2(0.0, -32.0), "SHIELD SAVED!", GameConfig.COL_SHIELD)
					sfx.play("shield_break")
					Input.vibrate_handheld(45)
					ob.queue_free()
					obstacles.remove_at(i)
				else:
					_end_game()
					break
			elif not ob.grazed and not player.is_dashing and dist < GameConfig.PLAYER_RADIUS + GameConfig.GRAZE_EXTRA_RADIUS and ob.position.y > player.position.y - 12.0:
				ob.grazed = true
				combo = mini(combo + 1, 12)
				combo_timer = GameConfig.COMBO_TIMEOUT
				var g_pts := 25 * combo
				score += g_pts
				energy = minf(GameConfig.ENERGY_MAX, energy + GameConfig.ENERGY_GRAZE)
				_spawn_particles(player.position.lerp(ob.position, 0.5), GameConfig.COL_GRAZE, 8, 150.0)
				_spawn_popup(player.position + Vector2(0.0, -28.0), "GRAZE! x%d" % combo, GameConfig.COL_GRAZE)
				sfx.play("graze", minf(0.95 + float(combo) * 0.06, 1.55))
				Input.vibrate_handheld(12)
		else:
			if dist < GameConfig.PLAYER_RADIUS + 4.0:
				if ob.kind == Obstacle.Kind.CRYSTAL:
					var c_pts := 30 * combo
					score += c_pts
					energy = minf(GameConfig.ENERGY_MAX, energy + GameConfig.ENERGY_CRYSTAL)
					combo_timer = maxf(combo_timer, GameConfig.COMBO_TIMEOUT * 0.8)
					_spawn_particles(ob.position, GameConfig.COL_CRYSTAL, 10, 160.0)
					_spawn_popup(ob.position, "+%d" % c_pts, GameConfig.COL_CRYSTAL)
					sfx.play("crystal", randf_range(0.96, 1.12))
					Input.vibrate_handheld(10)
				elif ob.kind == Obstacle.Kind.SHIELD:
					player.has_shield = true
					score += 50
					_spawn_ring(player.position, GameConfig.COL_SHIELD, 12.0, 70.0, 0.30)
					_spawn_popup(ob.position, "SHIELD UP!", GameConfig.COL_SHIELD)
					sfx.play("shield")
					Input.vibrate_handheld(22)
				ob.queue_free()
				obstacles.remove_at(i)
		i -= 1

	_refresh_hud()
	queue_redraw()


func _refresh_hud() -> void:
	score_label.text = str(int(round(score)))
	height_label.text = "%d m" % int(distance_px / 22.0)
	combo_label.text = ("COMBO x%d" % combo) if combo > 1 else ""

	var pct := clampf(energy / GameConfig.ENERGY_MAX, 0.0, 1.0)
	if player.is_dashing:
		pct = clampf(dash_timer / GameConfig.DASH_DURATION, 0.0, 1.0)
		energy_bar_fill.color = GameConfig.COL_PLAYER_DASH
		dash_hint_label.text = "⚡ HYPER DASH ACTIVE ⚡"
		dash_hint_label.add_theme_color_override("font_color", GameConfig.COL_PLAYER_DASH)
	elif energy >= GameConfig.ENERGY_MAX:
		energy_bar_fill.color = GameConfig.COL_PLAYER_DASH
		dash_hint_label.text = "⚡ 冲刺就绪！点按或上滑发动 ⚡"
		dash_hint_label.add_theme_color_override("font_color", GameConfig.COL_PLAYER_DASH)
	else:
		energy_bar_fill.color = GameConfig.COL_CRYSTAL
		dash_hint_label.text = "ENERGY %d%%" % int(round(pct * 100.0))
		dash_hint_label.add_theme_color_override("font_color", Color(0.70, 0.88, 1.0, 0.85))

	energy_bar_fill.size = Vector2(energy_bar_bg.size.x * pct, energy_bar_bg.size.y)


func _step_background(delta: float, speed: float) -> void:
	grid_offset_y = fmod(grid_offset_y + speed * delta * 0.55, 56.0)
	for s in stars:
		s["y"] = fmod(float(s["y"]) + (speed * float(s["speed"]) * delta) / maxf(vp_size.y, 1.0), 1.0)


func _spawn_particles(pos: Vector2, col: Color, count: int, speed: float) -> void:
	for i in count:
		var ang := randf() * TAU
		var spd := randf_range(speed * 0.35, speed)
		particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"col": col,
			"life": randf_range(0.22, 0.48),
			"max_life": 0.48,
			"size": randf_range(2.2, 5.0),
		})


func _spawn_ring(pos: Vector2, col: Color, r0: float, r1: float, dur: float) -> void:
	rings.append({
		"pos": pos,
		"col": col,
		"r0": r0,
		"r1": r1,
		"t": 0.0,
		"dur": dur,
	})


func _spawn_popup(pos: Vector2, text: String, col: Color) -> void:
	popups.append({
		"pos": pos,
		"text": text,
		"col": col,
		"life": 0.65,
		"max_life": 0.65,
	})


func _step_fx(delta: float) -> void:
	var i := particles.size() - 1
	while i >= 0:
		var p := particles[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			particles.remove_at(i)
		else:
			p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
			p["vel"] = (p["vel"] as Vector2) * (1.0 - minf(delta * 4.5, 0.9))
		i -= 1

	i = rings.size() - 1
	while i >= 0:
		var r := rings[i]
		r["t"] = float(r["t"]) + delta
		if float(r["t"]) >= float(r["dur"]):
			rings.remove_at(i)
		i -= 1

	i = popups.size() - 1
	while i >= 0:
		var pop := popups[i]
		pop["life"] = float(pop["life"]) - delta
		if float(pop["life"]) <= 0.0:
			popups.remove_at(i)
		else:
			pop["pos"] = (pop["pos"] as Vector2) + Vector2(0.0, -52.0 * delta)
		i -= 1


func _draw() -> void:
	# Deep space background
	draw_rect(Rect2(Vector2.ZERO, vp_size), GameConfig.COL_BG, true)

	# Parallax starfield / speed streaks
	var streak_len := 14.0 if (player != null and player.is_dashing) else 3.0
	for s in stars:
		var sx := float(s["x"]) * vp_size.x
		var sy := float(s["y"]) * vp_size.y
		var c := Color(0.62, 0.84, 1.0, float(s["alpha"]))
		if streak_len > 4.0:
			draw_line(Vector2(sx, sy), Vector2(sx, sy + streak_len * float(s["speed"])), c, float(s["size"]) * 0.7)
		else:
			draw_circle(Vector2(sx, sy), float(s["size"]) * 0.6, c)

	# Subtle neon track rails & scrolling grid
	var rail_col := GameConfig.COL_PLAYER_DASH if (player != null and player.is_dashing) else GameConfig.COL_PLAYER
	rail_col.a = 0.32
	draw_line(Vector2(track_left, 0.0), Vector2(track_left, vp_size.y), rail_col, 2.0)
	draw_line(Vector2(track_right, 0.0), Vector2(track_right, vp_size.y), rail_col, 2.0)

	var y := grid_offset_y
	while y < vp_size.y:
		draw_line(Vector2(track_left, y), Vector2(track_right, y), GameConfig.COL_GRID, 1.0)
		y += 56.0

	# Particles & rings
	for p in particles:
		var alpha := clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var c: Color = p["col"]
		c.a = alpha
		draw_circle(p["pos"] as Vector2, float(p["size"]) * alpha, c)

	for r in rings:
		var prog := clampf(float(r["t"]) / float(r["dur"]), 0.0, 1.0)
		var rad := lerpf(float(r["r0"]), float(r["r1"]), 1.0 - pow(1.0 - prog, 3.0))
		var c: Color = r["col"]
		c.a = (1.0 - prog) * 0.85
		draw_arc(r["pos"] as Vector2, rad, 0.0, TAU, 36, c, 3.0 * (1.0 - prog * 0.5), true)

	# Floating combat/graze popups
	var font := ThemeDB.fallback_font
	if font != null:
		for pop in popups:
			var alpha := clampf(float(pop["life"]) / float(pop["max_life"]), 0.0, 1.0)
			var c: Color = pop["col"]
			c.a = alpha
			var txt: String = pop["text"]
			var pos: Vector2 = pop["pos"]
			draw_string(font, pos - Vector2(46.0, 0.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 92.0, 15, c)
