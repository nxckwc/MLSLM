class_name CallData
extends Resource


@export var is_mother: bool = false
@export var caller_image: Texture2D = null
@export var caller_imgae_active: Texture2D = null
@export var call_audio: AudioStream = null

enum Outcome { NO_MONEY, TAKE_MONEY, GIVE_MONEY }

@export var outcome: Outcome = Outcome.NO_MONEY
@export_range(0, 1000000, 1, "or_greater") var money_min: int = 50
@export_range(0, 1000000, 1, "or_greater") var money_max: int = 300

func roll_money_change() -> int:
    if outcome == Outcome.NO_MONEY:
        return 0
    var amount := randi_range(mini(money_min, money_max), maxi(money_min, money_max))
    return amount if outcome == Outcome.GIVE_MONEY else -amount
