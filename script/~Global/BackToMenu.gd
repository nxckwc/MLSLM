extends Control

@onready var timer: Timer = $Timer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	timer.start()
	timer.timeout.connect(_on_Timer_timeout)


func _on_Timer_timeout() -> void:
	get_tree().change_scene_to_file("res://scene/MainMenu.tscn")