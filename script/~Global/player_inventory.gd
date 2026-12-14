class_name PlayerInventoryService
extends SiteInventory

signal owned_items_changed

const EXTRA_BOTS := 3 # 1 existing bot timer + 3 extra = 4 bots total

var _owned_items: Array[Listing] = []


func _ready() -> void:
	restocking_enabled = false
	super._ready()
	var buyer := get_node_or_null("Buyer") as Buyer
	if buyer == null:
		push_error("Player inventory requires a Buyer child.")
		return
	_add_extra_bots(buyer, EXTRA_BOTS)
	buyer.purchase_one_at_a_time = true
	buyer.purchase_warning.connect(_on_market_offer)
	if not item_purchased.is_connected(_on_listing_purchased):
		item_purchased.connect(_on_listing_purchased)


func reset() -> void:
	for listing: Listing in get_listed_items().duplicate():
		remove_item(listing, "Player")
	_owned_items.clear()
	owned_items_changed.emit()
	_reset_bots()


func _reset_bots() -> void:
	var buyer := get_node_or_null("Buyer") as Buyer
	if buyer == null:
		return
	for i in range(buyer._bot_timers.size()):
		buyer._bot_timers[i].stop()
		buyer._pending_listings[i] = null
		buyer._schedule_bot_timer(i, randf_range(0.1, buyer._get_random_warning_time()))


func _add_extra_bots(buyer: Buyer, extra_count: int) -> void:
	for _i in range(extra_count):
		var bot_index: int = buyer._bot_timers.size()
		var timer := Timer.new()
		timer.one_shot = true
		timer.timeout.connect(buyer._on_purchase_timer_timeout.bind(bot_index))
		buyer.add_child(timer)
		buyer._bot_timers.append(timer)
		buyer._pending_listings.append(null)

		var initial_delay: float = buyer._get_random_warning_time()
		if bot_index > 0:
			initial_delay = randf_range(0.1, initial_delay)
		buyer._schedule_bot_timer(bot_index, initial_delay)


func _on_market_offer(
	_item: Listing,
	_buyer_name: String,
	_quantity: int,
	_countdown: float
) -> void:

	# Worst bandage patch in the world lol
	if GameManagerScene.is_game_over :
		return

	SFX.play(&"market_offer")


func get_owned_items() -> Array[Listing]:
	return _owned_items.duplicate()


func grant_item(source_item: Item, quantity: int = 1, unit_purchase_price: float = 0.0) -> bool:
	if source_item == null \
	or quantity < 1 \
	or not is_finite(unit_purchase_price) \
	or unit_purchase_price < 0.0:
		push_error("Player inventory requires a valid item, positive quantity, and non-negative unit price.")
		return false

	var owned_item := Listing.from_item(source_item)
	owned_item.purchase_price = _round_currency(unit_purchase_price)
	owned_item.quantity = quantity

	for existing_item: Listing in _owned_items:
		if _can_stack(existing_item, owned_item):
			existing_item.quantity += quantity
			owned_items_changed.emit()
			return true

	_owned_items.append(owned_item)
	owned_items_changed.emit()
	return true


func add_purchased_item(source_item: Item, unit_purchase_price: float) -> bool:
	return grant_item(source_item, 1, unit_purchase_price)


func get_asking_price(item: Listing, adjustment_percent: float) -> float:
	if item == null or not is_finite(adjustment_percent):
		push_error("Cannot calculate a player listing price from invalid input.")
		return -1.0

	return Listing.price_with_adjustment(item.base_price, adjustment_percent)


func list_owned_item(item: Listing, adjustment_percent: float) -> bool:
	if item == null or not _owned_items.has(item):
		push_warning("Cannot list an item that is not in player inventory.")
		return false
	if item.quantity < 1:
		push_warning("Cannot list an item with no remaining quantity.")
		return false

	var price := get_asking_price(item, adjustment_percent)
	if price < 0.0:
		return false

	var existing_listing := _find_matching_listing(item, price)
	if existing_listing != null:
		existing_listing.quantity += 1
		item_stock_changed.emit(existing_listing)
	else:
		var listing := item.duplicate(true) as Listing
		if listing == null:
			push_error("Player inventory could not duplicate an owned item for listing.")
			return false
		listing.quantity = 1
		listing.purchase_price = item.purchase_price
		listing.is_player_listing = true
		listing.has_asking_price = true
		listing.asking_price = price
		listing.pending_buyer_name = ""
		listing.pending_quantity = 0
		if not list_item(listing):
			return false

	item.quantity -= 1

	if item.quantity == 0:
		_owned_items.erase(item)

	owned_items_changed.emit()

	SFX.play(&"market_list_item")

	return true


func cancel_listing(listing: Listing) -> bool:
	if not remove_item(listing, "Player"):
		return false
	return grant_item(listing, listing.quantity, listing.purchase_price)


func _find_matching_listing(item: Listing, price: float) -> Listing:
	for listing: Listing in get_listed_items():
		if listing.is_player_listing \
		and _can_stack(listing, item) \
		and is_equal_approx(listing.asking_price, price):
			return listing
	return null


func _on_listing_purchased(
	item: Listing,
	quantity: int,
	buyer_name: String
) -> void:
	if buyer_name == "Player":
		return

	var payout := _round_currency(item.current_price * quantity)

	if not is_finite(payout) or payout < 0.0:
		push_error("Player listing generated an invalid sale payout.")
		return

	PlayerStats.Money += payout

	# Worst bandage patch 2 in the world lol
	if GameManagerScene.is_game_over :
		return

	SFX.play(&"market_sale")


func _can_stack(left: Listing, right: Listing) -> bool:
	return _same_item(left, right) \
		and is_equal_approx(left.purchase_price, right.purchase_price)


func _same_item(left: Item, right: Item) -> bool:
	return left.item_name == right.item_name \
		and left.item_description == right.item_description \
		and left.item_texture == right.item_texture \
		and left.item_category == right.item_category \
		and left.item_quality == right.item_quality \
		and left.item_base_value == right.item_base_value


func _round_currency(value: float) -> float:
	return roundf(value * 100.0) / 100.0