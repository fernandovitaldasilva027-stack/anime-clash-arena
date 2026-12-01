extends CharacterBody2D
class_name ArenaFighter

signal health_changed(current: int, maximum: int)
signal defeated

@export var fighter_name: String = "Kaito"
@export var is_player: bool = false
@export var body_color: Color = Color(0.18, 0.48, 0.92)
@export var hair_color: Color = Color(0.08, 0.08, 0.12)

var max_health: int = 100
var health: int = 100
var facing: float = 1.0
var move_axis: float = 0.0
var guarding: bool = false
var attack_cooldown: float = 0.0
var stun_time: float = 0.0
var attack_flash: float = 0.0
var knockback: float = 0.0
var defeated_sent: bool = false
var opponent: ArenaFighter

const SPEED := 245.0
const JUMP_SPEED := -490.0
const GRAVITY := 1250.0

func _ready() -> void:
	add_to_group("fighters")
	# Lutadores ficam na camada 2 e só colidem com o chão (camada 1),
	# assim não ficam travados um no outro.
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 20.0
	capsule.height = 88.0
	shape.shape = capsule
	shape.position.y = -44.0
	add_child(shape)
	health_changed.emit(health, max_health)
	queue_redraw()

func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	stun_time = maxf(0.0, stun_time - delta)
	attack_flash = maxf(0.0, attack_flash - delta)

	if health > 0 and opponent and is_instance_valid(opponent):
		facing = 1.0 if opponent.global_position.x > global_position.x else -1.0

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = maxf(0.0, velocity.y)

	var axis := move_axis
	if stun_time > 0.0 or health <= 0:
		axis = 0.0
	var walk := axis * SPEED
	if guarding:
		walk *= 0.28
	# O knockback é somado ao movimento (antes era sobrescrito e nunca funcionava).
	knockback = move_toward(knockback, 0.0, 900.0 * delta)
	velocity.x = walk + knockback
	move_and_slide()
	global_position.x = clampf(global_position.x, 45.0, 915.0)
	queue_redraw()

func move_left() -> void:
	move_axis = -1.0

func move_right() -> void:
	move_axis = 1.0

func stop_move() -> void:
	move_axis = 0.0

func jump() -> void:
	if is_on_floor() and stun_time <= 0.0 and health > 0:
		velocity.y = JUMP_SPEED

func attack() -> void:
	if attack_cooldown > 0.0 or health <= 0 or stun_time > 0.0:
		return
	attack_cooldown = 0.48
	attack_flash = 0.18
	if opponent and is_instance_valid(opponent) and opponent.health > 0:
		var distance := absf(opponent.global_position.x - global_position.x)
		if distance < 112.0 and absf(opponent.global_position.y - global_position.y) < 95.0:
			var damage := 7 if opponent.guarding else 13
			var push := 90.0 if opponent.guarding else 260.0
			opponent.take_hit(damage, facing * push)

func take_hit(amount: int, push: float) -> void:
	if health <= 0:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	stun_time = 0.22
	knockback = push
	if health == 0 and not defeated_sent:
		defeated_sent = true
		defeated.emit()

func _draw() -> void:
	# Lutador original feito de formas. O desenho é espelhado conforme "facing"
	# (antes ele sempre olhava para a direita).
	var skin := Color(0.96, 0.73, 0.56)
	var outfit := body_color

	# sombra (draw_ellipse não existe no Godot 4: usamos um círculo achatado)
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.27))
	draw_circle(Vector2.ZERO, 30.0, Color(0, 0, 0, 0.28))

	if health <= 0:
		draw_set_transform(Vector2(0, -30), -facing * PI / 2.0, Vector2(facing, 1.0))
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))

	# pernas e botas
	draw_rect(Rect2(-17, -39, 14, 34), outfit.darkened(0.22))
	draw_rect(Rect2(3, -39, 14, 34), outfit.darkened(0.22))
	draw_rect(Rect2(-20, -9, 19, 9), Color(0.12, 0.12, 0.17))
	draw_rect(Rect2(1, -9, 19, 9), Color(0.12, 0.12, 0.17))
	# tronco
	draw_rect(Rect2(-22, -76, 44, 39), outfit)
	draw_rect(Rect2(-5, -75, 10, 38), Color(1, 1, 1, 0.20))
	# braços
	var arm_y := -66.0
	if attack_flash > 0.0:
		draw_rect(Rect2(12, arm_y, 38, 13), skin)
		draw_circle(Vector2(51, arm_y + 6), 7, skin)
		draw_line(Vector2(20, arm_y + 5), Vector2(55, arm_y + 5), Color(1.0, 0.85, 0.28), 4)
	else:
		draw_rect(Rect2(-30, arm_y, 13, 29), skin)
		draw_rect(Rect2(17, arm_y, 13, 29), skin)
	# pescoço e cabeça
	draw_rect(Rect2(-7, -83, 14, 9), skin)
	draw_rect(Rect2(-21, -112, 42, 32), skin)
	# cabelo espetado
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, -105), Vector2(-28, -121), Vector2(-14, -116),
		Vector2(-8, -129), Vector2(0, -117), Vector2(11, -126),
		Vector2(15, -115), Vector2(27, -120), Vector2(23, -103),
		Vector2(16, -109), Vector2(-15, -109)
	]), hair_color)
	# olhos e testeira
	draw_rect(Rect2(-18, -107, 36, 5), Color(0.92, 0.18, 0.20))
	draw_circle(Vector2(-9, -97), 2.3, Color(0.08, 0.08, 0.1))
	draw_circle(Vector2(9, -97), 2.3, Color(0.08, 0.08, 0.1))
	draw_line(Vector2(-6, -88), Vector2(6, -88), Color(0.25, 0.08, 0.08), 2)
	if guarding and health > 0:
		draw_arc(Vector2(0, -62), 42, -1.0, 1.0, 18, Color(0.6, 0.9, 1.0, 0.8), 3.0)
	if attack_flash > 0.0:
		draw_arc(Vector2(54, -61), 28, -0.8, 0.8, 16, Color(1.0, 0.88, 0.35, 0.9), 4.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
