extends Node3D

signal ball_potted(number: int)
signal cue_ball_respawned(ball: Ball)

const BALL_RADIUS: float = 0.029

const BALL_Y: float = 0.072 + BALL_RADIUS + 0.0002
const RACK_GAP: float = 0.0005

@export var foot_spot: Vector3 = Vector3(0.0, BALL_Y, -0.615)
@export var head_spot: Vector3 = Vector3(0.0, BALL_Y, 0.615)
@export var respawn_delay: float = 1.0
@export var fell_off_y: float = -0.5

const RACK_ORDER: Array[int] = [1, 9, 2, 10, 8, 3, 11, 4, 12, 5, 6, 13, 7, 14, 15]

@onready var balls: Node3D = $Balls


func _ready() -> void:
	rack_balls()
	spawn_cue_ball()
	for pocket: Node in get_tree().get_nodes_in_group("pockets"):
		(pocket as Pocket).ball_potted.connect(_on_ball_potted)


func _physics_process(_delta: float) -> void:
	for b: Node in get_tree().get_nodes_in_group("balls"):
		if not b.is_queued_for_deletion() and (b as Node3D).global_position.y < fell_off_y:
			var number: int = (b as Ball).number
			b.queue_free()
			_on_ball_potted(number, null)


func _on_ball_potted(number: int, _pocket: Pocket) -> void:
	ball_potted.emit(number)
	if number == 0:
		await get_tree().create_timer(respawn_delay, false, true).timeout
		respawn_cue_ball()


func respawn_cue_ball() -> Ball:
	for existing: Node in get_tree().get_nodes_in_group("cue_ball"):
		if not existing.is_queued_for_deletion():
			return existing as Ball
	var ball: Ball = spawn_cue_ball(find_free_spot(head_spot))
	cue_ball_respawned.emit(ball)
	return ball


func find_free_spot(spot: Vector3) -> Vector3:
	var step: float = 2.0 * BALL_RADIUS + 0.004
	for i: int in 21:
		var offset: float = ceili(i / 2.0) * step * (1.0 if i % 2 == 1 else -1.0)
		var candidate: Vector3 = spot + Vector3(offset, 0.0, 0.0)
		if absf(candidate.x) > 0.55:
			continue
		var clear: bool = true
		for b: Node in get_tree().get_nodes_in_group("balls"):
			if not b.is_queued_for_deletion() and (b as Node3D).global_position.distance_to(candidate) < step:
				clear = false
				break
		if clear:
			return candidate
	return spot


func rack_positions() -> Array[Vector3]:
	var d: float = 2.0 * BALL_RADIUS + RACK_GAP
	var row_step: float = d * sqrt(3.0) / 2.0
	var out: Array[Vector3] = []
	for row: int in 5:
		for i: int in row + 1:
			out.append(foot_spot + Vector3((i - row / 2.0) * d, 0.0, -row * row_step))
	return out


func rack_balls() -> void:
	var slots: Array[Vector3] = rack_positions()
	for i: int in RACK_ORDER.size():
		var ball: Ball = make_ball(RACK_ORDER[i])
		ball.position = slots[i]
		balls.add_child(ball)


func spawn_cue_ball(at: Vector3 = head_spot) -> Ball:
	var ball: Ball = make_ball(0)
	ball.position = at
	balls.add_child(ball)
	return ball


func make_ball(number: int) -> Ball:
	return (load("res://scenes/balls/ball_%d.tscn" % number) as PackedScene).instantiate() as Ball
