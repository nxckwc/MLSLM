extends AudioStreamPlayer

@export_category("Audio Ducking")
@export var voice_group: StringName = &"voiceline"
@export_range(0.0, 40.0, 0.5) var duck_amount_db: float = 12.0
@export_range(0.01, 2.0, 0.01) var attack_time: float = 0.15
@export_range(0.01, 5.0, 0.01) var release_time: float = 0.6

var _original_volume: float


func _ready() -> void:
	_original_volume = volume_db


func _process(delta: float) -> void:
	var ducking := _is_voice_playing()
	var target := _original_volume - duck_amount_db if ducking else _original_volume
	var duration := attack_time if ducking else release_time

	volume_db = move_toward(
		volume_db,
		target,
		duck_amount_db / maxf(duration, 0.01) * delta
	)


func _is_voice_playing() -> bool:
	for node in get_tree().get_nodes_in_group(voice_group):
		if not is_instance_valid(node):
			continue

		if node is AudioStreamPlayer \
		or node is AudioStreamPlayer2D \
		or node is AudioStreamPlayer3D:
			if node.playing and not node.stream_paused:
				return true

	return false
