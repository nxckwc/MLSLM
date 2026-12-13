extends Control

@export_category("Dialogue")
@export var pages: Array[TutorialPage] = []
@export_range(1.0, 200.0, 1.0) var text_speed: float = 40.0

@export_category("After Tutorial")
## Scene to fade into when the dialogue ends. Leave empty to just close the tutorial.
@export var next_scene: PackedScene

@onready var dialogue: RichTextLabel = $DialogueBox/Dialogue
@onready var timer: Timer = $Timer

var _current_page: int = 0
var _transitioning := false
var _typing := false
var _initialized := false

var _typed: float = 0.0
var _total_chars: int = 0

var _voice_player := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	set_process(false)

	add_child(_voice_player)

	if timer != null:
		timer.timeout.connect(_finish)

	# Wait for the screen fade-in so the typing is actually visible.
	# Looked up by path so the tutorial still works if the autoload is missing.
	var transition = get_node_or_null("/root/SceneTransition")
	if transition != null and transition.is_busy():
		transition.fade_in_finished.connect(_show_page, CONNECT_ONE_SHOT)
	else:
		_show_page.call_deferred()


func _process(delta: float) -> void:
	if not _typing:
		return

	_typed += delta * text_speed
	var visible_count := mini(int(_typed), _total_chars)
	dialogue.visible_characters = visible_count

	if visible_count >= _total_chars:
		_complete_text()


func _input(event: InputEvent) -> void:
	if _transitioning or not _initialized:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			get_viewport().set_input_as_handled()

			if _typing:
				_complete_text()
			else:
				_next_page()


func _show_page() -> void:
	while _current_page < pages.size():
		if pages[_current_page] != null:
			break

		_current_page += 1

	if _current_page >= pages.size():
		_finish()
		return

	var page := pages[_current_page]

	if timer != null:
		timer.stop()
		timer.wait_time = page.voice_line.get_length()
		timer.start()

	_play_voice(page.voice_line)
	_animate_text(page.dialogue)

	_initialized = true


# Dialogue ------------------------------------------------

func _animate_text(text: String) -> void:
	dialogue.text = text
	_total_chars = dialogue.get_total_character_count()

	if _total_chars == 0:
		_complete_text()
		return

	dialogue.visible_characters = 0
	_typed = 0.0
	_typing = true
	set_process(true)


func _complete_text() -> void:
	_typing = false
	set_process(false)
	dialogue.visible_characters = -1


func _next_page() -> void:
	SFX.play(&"ui_panel_next_back")

	_current_page += 1
	_show_page()


# Voice ---------------------------------------------------

func _play_voice(voice_line: AudioStream) -> void:
	_voice_player.stop()
	_voice_player.stream = voice_line

	if voice_line != null:
		_voice_player.play()


# Finish tutorial -----------------------------------------

func _finish() -> void:
	if _transitioning:
		return

	_transitioning = true

	_voice_player.stop()

	_complete_text()
	set_process_input(false)

	# Go to the next scene with a fade (SceneTransition unpauses the tree itself).
	if next_scene != null:
		var transition = get_node_or_null("/root/SceneTransition")
		if transition != null:
			transition.change_scene(next_scene)
		else:
			get_tree().paused = false
			get_tree().change_scene_to_packed(next_scene)
		return

	# No next scene: just close the tutorial and keep playing.
	hide()
	get_tree().paused = false
	queue_free()
