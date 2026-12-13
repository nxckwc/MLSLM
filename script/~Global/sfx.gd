extends Node

@export_category("Library")
@export var sounds: Dictionary[StringName, AudioStream] = {}

@export_category("Playback")
@export var volume_db: float = 0.0
@export var pitch_variation: float = 0.05

@export_category("Automatic UI")
@export var enable_ui_click: bool = true
@export var enable_ui_hover: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	get_tree().node_added.connect(_register_button)

	for node in get_tree().root.find_children("*", "BaseButton", true, false):
		_register_button(node)


# Playback ------------------------------------------------

func play(
	sound_name: StringName,
	random_pitch: bool = false
) -> void:
	var stream: AudioStream = sounds.get(sound_name)

	if stream == null:
		return

	var player := AudioStreamPlayer.new()

	player.stream = stream
	if AudioServer.get_bus_index(&"SFX") != -1:
		player.bus = &"SFX"
	player.volume_db = volume_db

	if random_pitch:
		player.pitch_scale = randf_range(
			1.0 - pitch_variation,
			1.0 + pitch_variation
		)

	add_child(player)

	player.finished.connect(player.queue_free)
	player.play()


func stop(sound_name: StringName) -> void:
	var target_stream: AudioStream = sounds.get(sound_name)
	for child in get_children():
		if not child is AudioStreamPlayer:
			continue

		var player := child as AudioStreamPlayer
		if player.stream == target_stream:
			player.stop()
			player.queue_free()


func stop_all() -> void:
	for child in get_children():
		if not child is AudioStreamPlayer:
			continue

		var player := child as AudioStreamPlayer
		player.stop()
		player.queue_free()


# Automatic UI --------------------------------------------

func _register_button(node: Node) -> void:
	if not node is BaseButton:
		return

	var button := node as BaseButton

	if not button.button_down.is_connected(_on_button_clicked):
		button.button_down.connect(_on_button_clicked.bind(button))

	if not button.mouse_entered.is_connected(_on_button_hovered):
		button.mouse_entered.connect(_on_button_hovered.bind(button))


func _on_button_clicked(button: BaseButton) -> void:
	if not enable_ui_click:
		return

	if button.disabled or not button.can_process():
		return

	play(&"ui_click", true)


func _on_button_hovered(button: BaseButton) -> void:
	if not enable_ui_hover:
		return

	if button.disabled or not button.can_process():
		return

	if not button.is_visible_in_tree():
		return

	play(&"ui_hover", true)
