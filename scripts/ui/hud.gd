class_name Hud
extends CanvasLayer

@export var cue: Cue

@onready var power_bar: ProgressBar = %PowerBar
@onready var power_label: Label = %PowerLabel


func _ready() -> void:
	if cue != null:
		cue.charge_changed.connect(_on_charge_changed)
	_on_charge_changed(0.0)


func _on_charge_changed(charge: float) -> void:
	power_bar.value = charge * 100.0
	if charge > 0.0 and cue != null:
		power_label.text = "Power: %.1f m/s" % cue.strike_speed_for(charge)
	else:
		power_label.text = "Power: hold Space"
