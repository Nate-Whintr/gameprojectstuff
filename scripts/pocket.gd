class_name Pocket
extends Area3D

signal ball_potted(number: int, pocket: Pocket)


func _ready() -> void:
	add_to_group("pockets")
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not body is Ball or body.is_queued_for_deletion():
		return
	var number: int = (body as Ball).number
	body.queue_free()
	ball_potted.emit(number, self)
