class_name CameraRig
extends Camera3D


enum View { FOLLOW, OVERHEAD }

@export var cue: Cue
@export var view: View = View.FOLLOW

@export var follow_distance: float = 0.9
@export var follow_height: float = 0.45
@export var look_ahead: float = 0.6
@export var smoothing: float = 6.0
@export var overhead_height: float = 2.6


func _ready() -> void:

	_apply.call_deferred(1.0)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("camera_toggle"):
		view = View.OVERHEAD if view == View.FOLLOW else View.FOLLOW
	_apply(1.0 - exp(-smoothing * delta))


func _apply(weight: float) -> void:
	var target_pos: Vector3
	var look_target: Vector3
	var up: Vector3 = Vector3.UP
	if view == View.OVERHEAD or cue == null:
		target_pos = Vector3(0.0, overhead_height, 0.0)
		look_target = Vector3.ZERO
		up = Vector3.LEFT
	else:
		var flat: Vector3 = cue.aim_direction()
		flat.y = 0.0
		flat = flat.normalized()
		target_pos = cue.tip_position - flat * follow_distance + Vector3.UP * follow_height
		look_target = cue.tip_position + flat * look_ahead
	var goal: Transform3D = Transform3D(Basis.IDENTITY, target_pos).looking_at(look_target, up)
	global_transform = global_transform.interpolate_with(goal, weight)
