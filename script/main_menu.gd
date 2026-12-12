extends Control

@export var game_scene: PackedScene


func _ready() -> void:
	$Content/VBoxContainer/PlayButton.grab_focus()


func _on_play_pressed() -> void:
	if game_scene == null:
		push_error("MainMenu: Game scene is not assigned.")
		return

	# Fire and forget: this node is freed when the scene changes.
	SceneTransition.change_scene(game_scene)


func _on_quit_pressed() -> void:
	await SceneTransition.fade_out()
	get_tree().quit()
