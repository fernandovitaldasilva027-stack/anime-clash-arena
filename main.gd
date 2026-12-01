extends Node2D

var player: ArenaFighter
var enemy: ArenaFighter
var player_hp: ProgressBar
var enemy_hp: ProgressBar
var status_label: Label
var ui_layer: CanvasLayer
var buttons: Dictionary = {}   # ação -> Button (apenas visual)
var controls: Dictionary = {}  # ação -> pressionada?
var touches: Dictionary = {}   # índice do dedo -> ação
var round_over := false
var enemy_attack_clock := 1.0

func _ready() -> void:
	# chão
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(480, 445)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(1000, 30)
	floor_shape.shape = floor_rect
	floor_body.add_child(floor_shape)
	add_child(floor_body)

	player = ArenaFighter.new()
	player.fighter_name = "Akio"
	player.is_player = true
	player.body_color = Color(0.18, 0.42, 0.88)
	player.hair_color = Color(0.08, 0.10, 0.18)
	player.position = Vector2(270, 430)
	add_child(player)

	enemy = ArenaFighter.new()
	enemy.fighter_name = "Ryuzen"
	enemy.body_color = Color(0.82, 0.19, 0.25)
	enemy.hair_color = Color(0.22, 0.05, 0.08)
	enemy.position = Vector2(690, 430)
	add_child(enemy)

	player.opponent = enemy
	enemy.opponent = player
	player.health_changed.connect(_on_player_health)
	enemy.health_changed.connect(_on_enemy_health)
	player.defeated.connect(_on_player_defeated)
	enemy.defeated.connect(_on_enemy_defeated)

	_make_ui()
	_on_player_health(100, 100)
	_on_enemy_health(100, 100)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color(0.10, 0.13, 0.22))
	# silhuetas de cidade / dojo ao fundo
	for i in range(12):
		var x := i * 86.0
		var h := 100.0 + float((i * 37) % 115)
		draw_rect(Rect2(x, 330 - h, 70, h), Color(0.15, 0.19, 0.30))
		for w in range(3):
			draw_rect(Rect2(x + 12 + w * 18, 345 - h, 7, 12), Color(0.48, 0.58, 0.72, 0.35))
	draw_rect(Rect2(0, 430, 960, 110), Color(0.22, 0.23, 0.30))
	draw_line(Vector2(0, 430), Vector2(960, 430), Color(0.72, 0.78, 0.9), 3)
	for i in range(10):
		draw_line(Vector2(i * 110, 431), Vector2(i * 110 - 55, 540), Color(0.32, 0.35, 0.43), 1)

func _make_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	var title := _label("ANIME CLASH ARENA", Vector2(0, 8), Vector2(960, 34), 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))

	player_hp = _make_bar(Vector2(35, 54), Color(0.18, 0.65, 1.0))
	enemy_hp = _make_bar(Vector2(645, 54), Color(1.0, 0.25, 0.30))
	enemy_hp.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	_label("AKIO", Vector2(35, 26), Vector2(280, 28), 20)
	var e_name := _label("RYUZEN", Vector2(645, 26), Vector2(280, 28), 20)
	e_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label = _label("FIGHT!", Vector2(0, 92), Vector2(960, 40), 30)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_add_button("◀", Vector2(32, 390), Vector2(82, 82), "left")
	_add_button("▶", Vector2(122, 390), Vector2(82, 82), "right")
	_add_button("JUMP", Vector2(215, 390), Vector2(78, 82), "jump")
	_add_button("GUARD", Vector2(620, 410), Vector2(92, 66), "guard")
	_add_button("ATTACK", Vector2(738, 380), Vector2(170, 100), "attack")
	var tip := _label("Mover • Pular • Defender • Atacar", Vector2(0, 505), Vector2(960, 24), 16)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _make_bar(pos: Vector2, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = Vector2(280, 22)
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 100
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", _style(Color(0.05, 0.05, 0.08, 0.9)))
	bar.add_theme_stylebox_override("fill", _style(color))
	ui_layer.add_child(bar)
	return bar

func _style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = 5
	s.corner_radius_top_right = 5
	s.corner_radius_bottom_left = 5
	s.corner_radius_bottom_right = 5
	return s

func _label(text: String, pos: Vector2, size: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	ui_layer.add_child(l)
	return l

# Os botões são só visuais. Quem lê o toque é _input(), o que permite
# multitoque (andar e atacar ao mesmo tempo), algo que Button não faz.
func _add_button(text: String, pos: Vector2, size: Vector2, action: String) -> void:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_font_size_override("font_size", 22 if action != "attack" else 28)
	var normal := _style(Color(0.12, 0.16, 0.25, 0.88))
	var pressed := _style(Color(0.28, 0.43, 0.65, 0.95))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	ui_layer.add_child(b)
	buttons[action] = b

func _action_at(pos: Vector2) -> String:
	for action in buttons:
		var r: Rect2 = (buttons[action] as Button).get_global_rect().grow(10.0)
		if r.has_point(pos):
			return action
	return ""

func _button_start(action: String) -> void:
	controls[action] = true
	if buttons.has(action):
		(buttons[action] as Button).button_pressed = true
	if round_over or not player:
		return
	if action == "attack":
		player.attack()
	elif action == "jump":
		player.jump()

func _button_end(action: String) -> void:
	controls[action] = false
	if buttons.has(action):
		(buttons[action] as Button).button_pressed = false

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var action := _action_at(event.position)
			if action != "":
				touches[event.index] = action
				_button_start(action)
		elif touches.has(event.index):
			_button_end(touches[event.index])
			touches.erase(event.index)
	elif event is InputEventScreenDrag:
		# deslizar o dedo entre ◀ e ▶ troca a direção
		if touches.has(event.index):
			var old: String = touches[event.index]
			var now := _action_at(event.position)
			if old != now and old in ["left", "right"] and now in ["left", "right"]:
				_button_end(old)
				_button_start(now)
				touches[event.index] = now
	elif event is InputEventKey and event.pressed and not event.echo:
		# teclado para testar no PC
		if event.keycode in [KEY_J, KEY_Z, KEY_ENTER]:
			if not round_over:
				player.attack()
		elif event.keycode in [KEY_W, KEY_UP, KEY_SPACE]:
			if not round_over:
				player.jump()

func _key_axis() -> float:
	var a := 0.0
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		a -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		a += 1.0
	return a

func _process(delta: float) -> void:
	if not player or not enemy or round_over:
		return
	player.guarding = bool(controls.get("guard", false)) \
		or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_K) \
		or Input.is_key_pressed(KEY_SHIFT)
	var axis := _key_axis()
	if controls.get("left", false):
		axis -= 1.0
	if controls.get("right", false):
		axis += 1.0
	player.move_axis = clampf(axis, -1.0, 1.0)

	# IA simples: se aproxima, defende às vezes e ataca quando está perto.
	enemy_attack_clock -= delta
	var distance := absf(enemy.global_position.x - player.global_position.x)
	if distance > 95.0:
		enemy.move_axis = 1.0 if player.global_position.x > enemy.global_position.x else -1.0
	else:
		enemy.move_axis = 0.0
	enemy.guarding = enemy_attack_clock > 0.45 and enemy_attack_clock < 0.8
	if enemy_attack_clock <= 0.0:
		if distance < 115.0:
			enemy.attack()
		enemy_attack_clock = 1.25

func _on_player_health(current: int, _maximum: int) -> void:
	if player_hp:
		player_hp.value = current

func _on_enemy_health(current: int, _maximum: int) -> void:
	if enemy_hp:
		enemy_hp.value = current

func _end_round(text: String) -> void:
	round_over = true
	status_label.text = text
	for f in [player, enemy]:
		f.move_axis = 0.0
		f.guarding = false
	for a in buttons.keys():
		_button_end(a)
	touches.clear()
	_add_restart_button()

func _on_player_defeated() -> void:
	_end_round("DERROTA!")

func _on_enemy_defeated() -> void:
	_end_round("VOCÊ VENCEU!")

func _add_restart_button() -> void:
	var b := Button.new()
	b.text = "JOGAR DE NOVO"
	b.position = Vector2(375, 245)
	b.size = Vector2(210, 55)
	b.add_theme_font_size_override("font_size", 20)
	ui_layer.add_child(b)
	b.pressed.connect(func(): get_tree().reload_current_scene())
