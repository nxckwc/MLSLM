extends Control

@export_file("*.tscn") var main_menu_path: String = "res://scene/MainMenu.tscn"

@onready var video: VideoStreamPlayer = %VideoStreamPlayer

var _leaving := false


func _ready() -> void:
	if video.stream == null:
		push_warning("Credits: Assign a video stream in the Inspector.")
		return

	video.play()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_return_to_menu()


func _return_to_menu() -> void:
	if _leaving:
		return

	_leaving = true

	# If the opening fade is still running, finish it before leaving.
	if SceneTransition.is_busy():
		await SceneTransition.fade_in_finished

	# The transition clears its busy flag after emitting fade_in_finished.
	SceneTransition.change_scene_to_file.call_deferred(main_menu_path)
