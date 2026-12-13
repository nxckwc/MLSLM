extends Node

signal money_changed

const STARTING_MONEY := 2000.0

var Money: float = STARTING_MONEY:
	set(value):
		if Money == value:
			return
		Money = value
		money_changed.emit()


func reset() -> void:
	Money = STARTING_MONEY