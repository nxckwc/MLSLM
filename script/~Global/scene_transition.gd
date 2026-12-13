extends CanvasLayer
## Autoload "SceneTransition".
## Fades the screen to black, swaps the scene, then fades back in.
##
## Usage from any script:
##     SceneTransition.change_scene(my_packed_scene)
##     SceneTransition.change_scene_to_file("res://scene/main.tscn")
##
## Do NOT `await` change_scene() from a node that lives in the scene being
## replaced. That node gets freed during the change and Godot will print an
## error when the await tries to resume. Call it fire-and-forget instead.

signal fade_out_finished
signal fade_in_finished
signal failed(reason: String)

const DEFAULT_FADE_OUT := 0.45
const DEFAULT_FADE_IN := 0.45
const FADE_COLOR := Color.BLACK

var _rect: ColorRect
var _busy := false


func _ready() -> void:
	layer = 100 # above everything, including the ending overlay (layer 20)
	process_mode = Node.PROCESS_MODE_ALWAYS # keeps fading while the tree is paused

	_rect = ColorRect.new()
	_rect.name = "FadeRect"
	_rect.color = Color(FADE_COLOR, 0.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func is_busy() -> bool:
	return _busy


func change_scene(
	scene: PackedScene,
	fade_out_time: float = DEFAULT_FADE_OUT,
	fade_in_time: float = DEFAULT_FADE_IN
) -> void:
	if scene == null:
		_fail("Scene is null.")
		return

	_run(
		func() -> int: return get_tree().change_scene_to_packed(scene),
		fade_out_time,
		fade_in_time
	)


func change_scene_to_file(
	path: String,
	fade_out_time: float = DEFAULT_FADE_OUT,
	fade_in_time: float = DEFAULT_FADE_IN
) -> void:
	_run(
		func() -> int: return get_tree().change_scene_to_file(path),
		fade_out_time,
		fade_in_time
	)


## Fade to black and stay black (e.g. before quitting the game).
func fade_out(time: float = DEFAULT_FADE_OUT) -> void:
	await _fade_to(1.0, time)
	fade_out_finished.emit()


## Fade from black back to the scene.
func fade_in(time: float = DEFAULT_FADE_IN) -> void:
	await _fade_to(0.0, time)
	fade_in_finished.emit()


func _run(change: Callable, fade_out_time: float, fade_in_time: float) -> void:
	if _busy:
		return
	_busy = true

	await fade_out(fade_out_time)

	# A paused tree (e.g. the ending screen) must be unpaused for the new scene.
	get_tree().paused = false

	var error: int = change.call()
	if error != OK:
		_fail("Scene change failed: %s" % error_string(error))
	else:
		# The swap happens at the end of the frame, so wait for it to finish.
		await get_tree().process_frame
		await get_tree().process_frame

	await fade_in(fade_in_time)
	_busy = false


func _fade_to(target_alpha: float, time: float) -> void:
	# Block clicks while the screen is fading so buttons can't be pressed twice.
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	if time <= 0.0:
		_rect.color.a = target_alpha
	else:
		var tween := create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.set_trans(Tween.TRANS_SINE)
		tween.set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(_rect, "color:a", target_alpha, time)
		await tween.finished

	if target_alpha <= 0.0:
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _fail(reason: String) -> void:
	push_error("SceneTransition: " + reason)
	failed.emit(reason)
