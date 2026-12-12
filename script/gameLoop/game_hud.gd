extends Control

@onready var game_time_label: Label = $ScreenContent/ClockLabel
@onready var due_amount_panel: PanelContainer = $ScreenContent/DueAmountPanel
@onready var due_amount_label: Label = $ScreenContent/DueAmountPanel/DueContent/DueAmountLabel
@onready var mini_quota_panel: PanelContainer = $ScreenContent/MiniQuotaPanel
@onready var mini_quota_content: VBoxContainer = $ScreenContent/MiniQuotaPanel/MiniQuotaContent
@onready var instant_pay_button: Button = $ScreenContent/MiniQuotaPanel/MiniQuotaContent/InstantPayButton
@onready var deadline_progress: ProgressBar = $ScreenContent/MiniQuotaPanel/MiniQuotaContent/DeadlineProgress
@export_category("Audio")
@export var time_warning_seconds: int = 60
@export var countdown_seconds: int = 10
@export var mini_quota_countdown_seconds: int = 5

var _last_mini_quota_seconds: int = -1
var _game_manager: GameManager
var _last_game_seconds: int = -1


func _ready() -> void:
	instant_pay_button.pressed.connect(_on_instant_pay_button_pressed)
	resized.connect(_fit_content)
	call_deferred("_fit_content")

	var current_scene := get_tree().current_scene
	if current_scene == null:
		push_error("iPad HUD requires an active game scene.")
		return
	_game_manager = current_scene.get_node_or_null("GameManager") as GameManager
	if _game_manager == null:
		push_error("iPad HUD requires a GameManager node in the active scene.")
		return

	PlayerStats.money_changed.connect(_refresh_ui)
	_game_manager.quota_changed.connect(_refresh_ui)
	_game_manager.mini_quota_changed.connect(_refresh_ui)
	_refresh_ui()
	_update_clock()


func _process(_delta: float) -> void:
	if _game_manager != null:
		_update_clock()
		_update_mini_quota_deadline()


func _refresh_ui() -> void:
	if _game_manager == null:
		return

	var due_amount := maxf(_game_manager.current_quota_target - PlayerStats.Money, 0.0)
	due_amount_label.text = "$%.0f" % due_amount
	var has_active_task := _game_manager.has_active_mini_quota
	due_amount_panel.visible = not has_active_task
	mini_quota_panel.visible = has_active_task

	if has_active_task:
		instant_pay_button.text = "INSTANT PAY\n$%.0f" % _game_manager.current_mini_quota_amount
		instant_pay_button.disabled = PlayerStats.Money < _game_manager.current_mini_quota_amount
	else:
		instant_pay_button.disabled = true


func _on_instant_pay_button_pressed() -> void:
	if _game_manager == null:
		return
	_game_manager.pay_current_mini_quota()


func _update_clock() -> void:
	if _game_manager.timer == null:
		return

	var game_seconds := int(ceil(maxf(
		_game_manager.timer.time_left, 0.0
	)))

	if game_seconds == _last_game_seconds:
		return

	_last_game_seconds = game_seconds
	game_time_label.text = _format_time(game_seconds)

	if _game_manager.is_game_over:
		return

	if game_seconds == time_warning_seconds:
		SFX.play(&"time_warning")


func _update_mini_quota_deadline() -> void:
	if _game_manager.is_game_over:
		return

	if not _game_manager.has_active_mini_quota:
		_last_mini_quota_seconds = -1
		return

	if _game_manager.mini_quota_timer == null:
		return

	var remaining := maxf(
		_game_manager.mini_quota_timer.time_left, 0.0
	)

	deadline_progress.max_value = maxf(
		_game_manager.current_mini_quota_deadline_seconds, 1.0
	)
	deadline_progress.value = clampf(
		remaining, 0.0, deadline_progress.max_value
	)

	var seconds := ceili(remaining)

	if seconds == _last_mini_quota_seconds:
		return

	_last_mini_quota_seconds = seconds

	if seconds > 0 and seconds <= mini_quota_countdown_seconds:
		SFX.play(&"timer_countdown_auctions")


func _fit_content() -> void:
	if size.x <= 0.0 or scale.x == 0.0:
		return

	var visual_scale := absf(scale.x)
	game_time_label.add_theme_font_size_override("font_size", roundi(15.0 / visual_scale))
	$ScreenContent/DueAmountPanel/DueContent/DueLabel.add_theme_font_size_override("font_size", roundi(9.0 / visual_scale))
	due_amount_label.add_theme_font_size_override("font_size", roundi(18.0 / visual_scale))
	instant_pay_button.add_theme_font_size_override("font_size", roundi(10.0 / visual_scale))
	deadline_progress.custom_minimum_size.y = 6.0 / visual_scale
	mini_quota_content.add_theme_constant_override("separation", roundi(4.0 / visual_scale))


func _format_time(total_seconds: int) -> String:
	var minutes := floori(float(total_seconds) / 60.0)
	var seconds := total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]
