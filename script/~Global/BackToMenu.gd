extends Control

@onready var timer: Timer = $Timer
@onready var mainMenuPackedScene: PackedScene = preload("res://scene/MainMenu.tscn")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	timer.start()
	timer.timeout.connect(_on_Timer_timeout)


func _on_Timer_timeout() -> void:
	SceneTransition.change_scene(mainMenuPackedScene)
