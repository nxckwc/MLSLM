extends Control

@onready var timer: Timer = $Timer

var _transitioning := false


func _ready() -> void:
	timer.timeout.connect(_on_Timer_timeout)
	timer.start()


func _on_Timer_timeout() -> void:
	if _transitioning:
		return
	_transitioning = true
	timer.stop()

	var main_menu := load("res://scene/MainMenu.tscn") as PackedScene
	if main_menu == null or not main_menu.can_instantiate():
		push_error("Failed to load valid PackedScene at res://scene/MainMenu.tscn")
		_transitioning = false
		return

	if SceneTransition.is_busy():
		_transitioning = false
		return

	SceneTransition.change_scene(main_menu)