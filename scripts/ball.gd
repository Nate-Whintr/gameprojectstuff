class_name Ball
extends RigidBody3D


@export_range(0, 15) var number: int = 0


func is_cue_ball() -> bool:
	return number == 0
