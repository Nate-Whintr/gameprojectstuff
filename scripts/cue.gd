class_name Cue
extends RigidBody3D

signal charge_changed(charge: float)
signal shot_fired(speed: float)

const TIP_OFFSET: float = 0.7365
const TIP_RADIUS: float = 0.006
const BALL_RADIUS: float = 0.029
const LAYER_CUE_BALL: int = 1 << 1
const LAYER_CUE: int = 1 << 2

@export_group("Aiming")
@export var hover_height: float = 0.101
@export var start_tip_position: Vector3 = Vector3(0.0, 0.101, 0.665)
@export var start_yaw: float = PI
@export var move_speed: float = 0.5          
@export var turn_speed_deg: float = 60.0      
@export var tilt_speed_deg: float = 10.0      
@export var max_tilt_deg: float = 15.0
@export var bounds: Vector2 = Vector2(0.6, 1.22)

@export_group("Shot")
@export var charge_time: float = 2.0
@export var min_strike_speed: float = 0.5    
@export var max_strike_speed: float = 10.0    
@export var follow_through: float = 0.3       
@export var max_strike_time: float = 1.0     

var tip_position: Vector3
var yaw: float = 0.0
var tilt: float = 0.0                          
var charge: float = 0.0                       
var striking: bool = false

var _charging: bool = false
var _strike_start: Vector3
var _strike_dir: Vector3
var _strike_time: float = 0.0
var _aim_tip: Vector3                         


func _ready() -> void:
	tip_position = start_tip_position
	tip_position.y = hover_height
	yaw = start_yaw
	_set_aiming_body()


func _physics_process(delta: float) -> void:
	if striking:
		_update_strike(delta)
		return
	_update_aim(delta)
	_update_charge(delta)
	if not striking:
		global_transform = aim_transform()



func aim_direction() -> Vector3:
	return aim_basis() * Vector3.BACK


func aim_basis() -> Basis:
	
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)


func aim_transform() -> Transform3D:
	var b: Basis = aim_basis()
	return Transform3D(b, tip_position - b * Vector3(0.0, 0.0, TIP_OFFSET))


func camera_move_axes() -> Array[Vector3]:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return [Vector3.FORWARD, Vector3.RIGHT]
	var basis: Basis = cam.global_transform.basis
	var forward: Vector3 = -basis.z
	forward.y = 0.0
	if forward.length() < 0.1:
		forward = basis.y
		forward.y = 0.0
	forward = forward.normalized()
	return [forward, forward.cross(Vector3.UP)]


func _update_aim(delta: float) -> void:

	var input: Vector2 = Input.get_vector("cue_left", "cue_right", "cue_back", "cue_forward")
	var axes: Array[Vector3] = camera_move_axes()
	var move: Vector3 = axes[0] * input.y + axes[1] * input.x
	tip_position += move * move_speed * delta
	tip_position.x = clampf(tip_position.x, -bounds.x, bounds.x)
	tip_position.z = clampf(tip_position.z, -bounds.y, bounds.y)
	tip_position.y = hover_height
	yaw += Input.get_axis("cue_rotate_right", "cue_rotate_left") * deg_to_rad(turn_speed_deg) * delta
	yaw = wrapf(yaw, -PI, PI)
	tilt += Input.get_axis("cue_tilt_down", "cue_tilt_up") * deg_to_rad(tilt_speed_deg) * delta
	tilt = clampf(tilt, 0.0, deg_to_rad(max_tilt_deg))



func strike_speed_for(c: float) -> float:
	return lerpf(min_strike_speed, max_strike_speed, clampf(c, 0.0, 1.0))


func _update_charge(delta: float) -> void:
	if Input.is_action_pressed("cue_shoot"):
		_charging = true
		charge = minf(charge + delta / charge_time, 1.0)
		charge_changed.emit(charge)
	elif _charging:
		_charging = false
		strike(strike_speed_for(charge))


func strike(speed: float) -> void:
	_aim_tip = tip_position
	_place_tip_at_contact()
	global_transform = aim_transform()
	_strike_dir = aim_direction()
	_strike_start = global_position
	_strike_time = 0.0
	striking = true
	collision_layer = LAYER_CUE
	collision_mask = LAYER_CUE_BALL
	freeze = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	apply_central_impulse(_strike_dir * mass * speed)
	charge = 0.0
	charge_changed.emit(charge)
	shot_fired.emit(speed)


func _update_strike(delta: float) -> void:
	_strike_time += delta
	var travelled: float = (global_position - _strike_start).dot(_strike_dir)
	if travelled >= follow_through or _strike_time >= max_strike_time:
		_end_strike()


func _end_strike() -> void:
	striking = false
	tip_position = _aim_tip 
	_set_aiming_body()
	global_transform = aim_transform()


func _set_aiming_body() -> void:
	freeze = true
	collision_layer = 0
	collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


func _place_tip_at_contact() -> void:
	var dir: Vector3 = aim_direction()
	var tip_centre: Vector3 = tip_position - dir * TIP_RADIUS
	var reach: float = BALL_RADIUS + TIP_RADIUS
	var best_t: float = INF
	for ball: Node in get_tree().get_nodes_in_group("cue_ball"):
		var to_ball: Vector3 = (ball as Node3D).global_position - tip_centre
		var along: float = to_ball.dot(dir)
		var miss_sq: float = to_ball.length_squared() - along * along
		if miss_sq >= reach * reach:
			continue  
		var t: float = along - sqrt(reach * reach - miss_sq)
		if t > -reach and t < best_t:
			best_t = t
	if best_t <= follow_through:
		tip_position += dir * (best_t - 0.0005)
