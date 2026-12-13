class_name CallManager
extends PanelContainer

signal incoming_call(call_data: CallData)

@export_category("Call Data")
@export var call_pool: Array[CallData] = []
@export var call_ring_audio: AudioStream = null

@export_category("Timers")
@export var minimum_call_delay: float = 10.0
@export var maximum_call_delay: float = 30.0
@onready var timer: Timer = get_node_or_null("RandomCallTime") as Timer

@onready var off_screen: ColorRect = get_node_or_null("OffScreen") as ColorRect
@onready var phone_display: TextureRect = get_node_or_null("PhoneCall") as TextureRect
@onready var call_audio_player: AudioStreamPlayer2D = get_node_or_null("CallAudio") as AudioStreamPlayer2D

@onready var call_timeout: Timer = $CallTimeout

var current_call: CallData
var active := false

func _ready() -> void:
    if timer == null or off_screen == null or phone_display == null or call_audio_player == null:
        push_error("CallManager requires RandomCallTime, OffScreen, PhoneCall, and CallAudio child nodes.")
        return
	
    call_timeout.timeout.connect(_on_call_timeout)  
    call_audio_player.finished.connect(_finish_call)
    timer.one_shot = true
    timer.wait_time = _get_random_call_time()
    timer.start()

func _get_random_call_time() -> float:
    return randf_range(minimum_call_delay, maximum_call_delay)

func _set_active(value: bool) -> void:
    active = value
    $PhoneCall/Accept.visible = not value
    $PhoneCall/Cancel.visible = not value
    $PhoneCall/CancelActive.visible = value

func _end_call() -> void:
    if current_call == null:
        return
    call_timeout.stop()
    call_audio_player.stop()
    current_call = null
    _set_active(false)
    off_screen.visible = true
    timer.start(_get_random_call_time())

func _on_call_timeout() -> void:
    if active:
        _finish_call()
    else:
        _end_call()

func _finish_call() -> void:
    if not active:
        return
    var change := current_call.roll_money_change()
    _end_call()
    if change != 0:
        PlayerStats.Money += change
        SFX.play(&"money_earn" if change > 0 else &"money_lose")

# Signals -------------------------------
func _on_random_call_time_timeout() -> void:
    if call_pool.is_empty():
        push_error("CallManager has no CallData in its call_pool.")
        return
        
    var random_index: int = randi() % call_pool.size()
    current_call = call_pool[random_index]
    if current_call.caller_image == null:
        push_error("CallData has no caller_image assigned.")
        current_call = null
        return
	
    call_audio_player.stream = call_ring_audio
    call_audio_player.play()
    phone_display.texture = current_call.caller_image
    off_screen.visible = false
    _set_active(false)
    call_timeout.start(10.0)
    incoming_call.emit(current_call)

func _on_cancel_active_pressed() -> void:
    if active:
        _end_call()

func _on_cancel_pressed() -> void:  
    if not active:
        _end_call()

func _on_accept_pressed() -> void:  
    if current_call == null or active:
        return
    _set_active(true)
    if current_call.caller_imgae_active != null:
        phone_display.texture = current_call.caller_imgae_active

    var audio := current_call.call_audio
    if audio == null:
        call_timeout.start(10.0)
        return

    call_timeout.stop()
    call_audio_player.stop() # Cancel any previous audio playback
    call_audio_player.stream = audio
    call_audio_player.play()
    var duration := audio.get_length()
    if duration > 0.0:
        call_timeout.start(duration)
