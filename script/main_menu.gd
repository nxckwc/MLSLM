extends Control

@export var game_scene: PackedScene
@export var credits_scene: PackedScene


func _ready() -> void:
	$VBoxContainer/PlayButton.grab_focus()


func _on_play_pressed() -> void:
	if game_scene == null:
		push_error("MainMenu: Game scene is not assigned.")
		return

	# Fire and forget: this node is freed when the scene changes.
	GameReset.resetValues()
	SceneTransition.change_scene(game_scene)


func _on_credits_pressed() -> void:
	if credits_scene == null:
		push_error("MainMenu: Credits scene is not assigned.")
		return

	SceneTransition.change_scene(credits_scene)


func _on_quit_pressed() -> void:
	if SceneTransition.is_busy():
		return

	await SceneTransition.fade_out()
	get_tree().quit()
