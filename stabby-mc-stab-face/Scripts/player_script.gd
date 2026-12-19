extends CharacterBody2D

@export var speed = 140
@export var sprint_speed = 240
@export var stab_range = 44.0
@export var cloak_time = 3.0
@export var cloak_cooldown = 6.0

var cloaked = false
var cloak_left = 0.0
var cloak_recharge = 0.0
var frozen = false
var stab_timer = 0.0
var knife_sprite
var camera

@onready var sprite = $AnimatedSprite2D


func _ready():
	collision_layer = 2
	collision_mask = 1
	z_index = 2
	knife_sprite = Sprite2D.new()
	knife_sprite.texture = load("res://Sprites/knife.png")
	knife_sprite.scale = Vector2(0.5, 0.5)
	knife_sprite.rotation = PI / 4
	add_child(knife_sprite)
	camera = Camera2D.new()
	camera.zoom = Vector2(2, 2)
	camera.position_smoothing_enabled = true
	add_child(camera)


func get_input():
	var input_direction = Input.get_vector("left", "right", "up", "down")
	var current_speed = speed
	if Game.has("sprint") and Input.is_action_pressed("sprint"):
		current_speed = sprint_speed
	velocity = input_direction * current_speed
	if input_direction != Vector2.ZERO:
		rotate_to(input_direction)
		sprite.play("Walk")
		sprite.speed_scale = float(current_speed) / speed
	else:
		sprite.play("Idle")
	if Input.is_action_just_pressed("attack") and Game.has("knife"):
		stab()
	if Input.is_action_just_pressed("cloak") and Game.has("cloak") and not cloaked and cloak_recharge <= 0.0:
		cloaked = true
		cloak_left = cloak_time


func _physics_process(delta):
	if frozen:
		velocity = Vector2.ZERO
		sprite.play("Idle")
		return
	get_input()
	move_and_slide()
	update_cloak(delta)
	update_knife(delta)


func rotate_to(direction):
	rotation = direction.angle() + Vector2(0, 1).angle()


func stab():
	stab_timer = 0.15
	if cloaked:
		end_cloak()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if global_position.distance_to(enemy.global_position) <= stab_range:
			enemy.die()
			return


func end_cloak():
	cloaked = false
	cloak_recharge = cloak_cooldown


func update_cloak(delta):
	if cloaked:
		cloak_left -= delta
		if cloak_left <= 0.0:
			end_cloak()
	elif cloak_recharge > 0.0:
		cloak_recharge -= delta
	modulate.a = 0.3 if cloaked else 1.0


func update_knife(delta):
	knife_sprite.visible = Game.has("knife")
	stab_timer = max(0.0, stab_timer - delta)
	knife_sprite.position = Vector2(12, -18) if stab_timer > 0.0 else Vector2(12, -6)


func cloak_status():
	if not Game.has("cloak"):
		return "locked"
	if cloaked:
		return "active %.1fs" % cloak_left
	if cloak_recharge > 0.0:
		return "recharging %.1fs" % cloak_recharge
	return "ready"
