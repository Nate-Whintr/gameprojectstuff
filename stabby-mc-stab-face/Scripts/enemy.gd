extends CharacterBody2D

signal spotted

const VIEW_RANGE = 160.0
const VIEW_ANGLE = 0.6
const RAYS = 16
const SPOT_TIME = 0.35
const PATROL_SPEED = 60.0
const TURN_PAUSE = 0.8
const SENTRY_TURN = 2.5

var mode = "patrol"
var direction = Vector2.RIGHT
var alive = true
var active = true
var wait = 0.0
var turn_timer = SENTRY_TURN
var suspicion = 0.0
var player = null
var cone = PackedVector2Array()
var sprite


func setup(kind, target):
	player = target
	if kind == "V":
		direction = Vector2.DOWN
	elif kind == "G":
		mode = "sentry"
		direction = Vector2.DOWN
	rotation = direction.angle()


func _ready():
	collision_layer = 4
	collision_mask = 1
	z_index = 1
	add_to_group("enemies")
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 11.0
	shape.shape = circle
	add_child(shape)
	sprite = Sprite2D.new()
	sprite.texture = load("res://Sprites/Enemy.png")
	sprite.scale = Vector2(0.7, 0.7)
	add_child(sprite)


func _physics_process(delta):
	if not alive or not active:
		return
	if mode == "patrol":
		patrol(delta)
	else:
		turn_timer -= delta
		if turn_timer <= 0.0:
			turn_timer = SENTRY_TURN
			direction = direction.rotated(PI / 2)
	rotation = lerp_angle(rotation, direction.angle(), min(1.0, delta * 6.0))
	update_cone()
	watch(delta)


func patrol(delta):
	if wait > 0.0:
		wait -= delta
		velocity = Vector2.ZERO
		return
	velocity = direction * PATROL_SPEED
	move_and_slide()
	if get_slide_collision_count() > 0:
		direction = -direction
		wait = TURN_PAUSE


func update_cone():
	var space = get_world_2d().direct_space_state
	var points = PackedVector2Array([Vector2.ZERO])
	for i in RAYS + 1:
		var angle = rotation - VIEW_ANGLE + 2.0 * VIEW_ANGLE * float(i) / RAYS
		var target = global_position + Vector2.RIGHT.rotated(angle) * VIEW_RANGE
		var query = PhysicsRayQueryParameters2D.create(global_position, target, 1)
		var hit = space.intersect_ray(query)
		points.append(to_local(hit.position if hit else target))
	cone = points
	queue_redraw()


func can_see_player():
	if player == null or not is_instance_valid(player) or player.cloaked:
		return false
	var offset = player.global_position - global_position
	if offset.length() > VIEW_RANGE:
		return false
	if abs(angle_difference(rotation, offset.angle())) > VIEW_ANGLE:
		return false
	var query = PhysicsRayQueryParameters2D.create(global_position, player.global_position, 3)
	var hit = get_world_2d().direct_space_state.intersect_ray(query)
	return hit and hit.collider == player


func watch(delta):
	if can_see_player():
		suspicion += delta
		if suspicion >= SPOT_TIME:
			active = false
			spotted.emit()
	else:
		suspicion = max(0.0, suspicion - delta)


func freeze():
	active = false


func die():
	alive = false
	remove_from_group("enemies")
	collision_layer = 0
	z_index = 0
	sprite.modulate = Color(0.35, 0.05, 0.05)
	sprite.rotation = 0.6
	cone = PackedVector2Array()
	queue_redraw()


func _draw():
	if not alive or cone.size() < 3:
		return
	var color = Color(1.0, 0.9, 0.2, 0.2).lerp(Color(1.0, 0.1, 0.1, 0.4), clamp(suspicion / SPOT_TIME, 0.0, 1.0))
	var colors = PackedColorArray([color, color, color])
	for i in range(1, cone.size() - 1):
		draw_primitive(PackedVector2Array([Vector2.ZERO, cone[i], cone[i + 1]]), colors, PackedVector2Array())
