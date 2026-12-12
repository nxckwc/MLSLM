class_name PlayerStore
extends Control

const LISTING_CARD_SCENE: PackedScene = preload("res://scene/webpages/Player/PlayerSellCard.tscn")

## Cards sit a bit crooked, like they were put out by hand.
const TILTS: Array[float] = [-2.2, 1.4, -0.8, 2.0, -1.5]

const SECTIONS := "Margin/Page/InventoryScroll/Sections/"
const LISTED := SECTIONS + "Table/TableMargin/ListedSection/"

@onready var balance_label: Label = $Margin/Page/Top/CashBox/Wallet/BalanceLabel
@onready var owned_grid: GridContainer = get_node(SECTIONS + "OwnedSection/OwnedMargin/OwnedGrid")
@onready var owned_empty_label: Label = get_node(SECTIONS + "OwnedSection/OwnedEmptyLabel")
@onready var listed_grid: GridContainer = get_node(LISTED + "ListedMargin/ListedGrid")
@onready var listed_empty_label: Label = get_node(LISTED + "ListedEmptyLabel")

var _price_tiers: Array[Dictionary] = []
var _listed_cards: Dictionary = {}


func _ready() -> void:
	# Containers reset rotation when they sort, so tilt the cards again afterwards.
	for grid: GridContainer in [owned_grid, listed_grid]:
		grid.sort_children.connect(_tilt_cards.bind(grid))

	# One option only: list at the live market price (modifiers included).
	_price_tiers = [
		{"label": "SELL", "adjustment_percent": 0.0},
	]

	var inventory: PlayerInventoryService = PlayerInventory
	inventory.owned_items_changed.connect(_refresh_owned_items)
	inventory.item_listed.connect(_on_item_listed)
	inventory.item_purchased.connect(_on_item_purchased)
	inventory.item_removed.connect(_on_item_removed)
	inventory.item_stock_changed.connect(_on_item_stock_changed)

	var buyer := inventory.get_node_or_null("Buyer") as Buyer
	if buyer == null:
		push_error("PlayerStore requires the PlayerInventory buyer.")
		return
	buyer.purchase_warning.connect(_on_purchase_warning)

	# Prices follow the market now, so refresh cards whenever a modifier starts/ends.
	var market_manager := GameManagerScene.get_market_manager()
	if market_manager != null:
		market_manager.modifier_started.connect(_on_market_changed)
		market_manager.modifier_ended.connect(_on_market_changed)

	if not PlayerStats.money_changed.is_connected(_update_balance):
		PlayerStats.money_changed.connect(_update_balance)

	_update_balance()
	_refresh_owned_items()

	for item: Listing in inventory.get_listed_items():
		_add_listed_card(item)


func _tilt_cards(grid: GridContainer) -> void:
	for i in grid.get_child_count():
		var card := grid.get_child(i) as ListingCard
		if card != null:
			card.pivot_offset = card.size / 2.0
			card.base_rotation = TILTS[i % TILTS.size()]


func _on_market_changed(_id: StringName, _modifier: Modifier) -> void:
	_refresh_owned_items()
	for item: Listing in _listed_cards:
		var card := _listed_cards[item] as ListingCard
		if card != null:
			card.item_price = item.current_price


func _refresh_owned_items() -> void:
	for child in owned_grid.get_children():
		owned_grid.remove_child(child)
		child.queue_free()

	var owned_items := PlayerInventory.get_owned_items()
	owned_empty_label.visible = owned_items.is_empty()

	for item: Listing in owned_items:
		var card := LISTING_CARD_SCENE.instantiate() as ListingCard
		if card == null:
			push_error("PlayerStore could not instantiate an owned item card.")
			continue

		var item_price_tiers: Array[Dictionary] = []
		for tier: Dictionary in _price_tiers:
			var item_tier := tier.duplicate()
			item_tier["price"] = PlayerInventory.get_asking_price(
				item,
				float(tier.adjustment_percent)
			)
			item_price_tiers.append(item_tier)

		card.configure_for_player_inventory(item, item_price_tiers)

		# The price is already on the sticker, so keep the sell button short.
		for button: Button in card.get_node("Content/PriceTiers").get_children():
			button.text = "SELL IT!"
			button.add_theme_font_size_override("font_size", 18)

		card.resale_price_selected.connect(_on_resale_price_selected)
		owned_grid.add_child(card)


func _add_listed_card(item: Listing) -> void:
	if _listed_cards.has(item):
		return

	var card := LISTING_CARD_SCENE.instantiate() as ListingCard
	if card == null:
		push_error("PlayerStore could not instantiate a listing card.")
		return

	card.configure_as_player_listing()
	card.item_texture = item.item_texture
	card.item_name = item.item_name
	card.item_price = item.current_price
	card.stock = item.quantity
	card.seller_name = "You"
	card.description = item.item_description
	card.condition = ListingCard.condition_from_quality(item.item_quality)

	card.cancel_pressed.connect(_on_cancel_pressed.bind(item))
	listed_grid.add_child(card)
	_listed_cards[item] = card
	_update_listed_empty_state()


func _on_resale_price_selected(item: Listing, adjustment_percent: float) -> void:
	PlayerInventory.list_owned_item(item, adjustment_percent)


func _on_cancel_pressed(item: Listing) -> void:
	PlayerInventory.cancel_listing(item)


func _on_item_listed(item: Item) -> void:
	var listing := item as Listing
	if listing == null:
		return

	_add_listed_card(listing)


func _on_item_purchased(item: Listing, _quantity: int, buyer_name: String) -> void:
	var card := _listed_cards.get(item) as ListingCard
	if card == null:
		return

	if buyer_name == "Player":
		card.update_buyer_warning_quantity(item.pending_quantity)
	else:
		card.clear_buyer_warning()

	card.item_price = item.current_price
	card.stock = item.quantity


func _on_item_stock_changed(item: Listing) -> void:
	var card := _listed_cards.get(item) as ListingCard
	if card != null:
		card.stock = item.quantity


func _on_item_removed(item: Item, _buyer_name: String) -> void:
	var listing := item as Listing
	var card := _listed_cards.get(listing) as ListingCard
	if card == null:
		return

	_listed_cards.erase(listing)
	listed_grid.remove_child(card)
	card.queue_free()
	_update_listed_empty_state()


func _on_purchase_warning(
	item: Listing,
	buyer_name: String,
	quantity: int,
	countdown: float
) -> void:
	var card := _listed_cards.get(item) as ListingCard
	if card != null:
		card.show_buyer_warning(buyer_name, quantity, countdown)


func _update_listed_empty_state() -> void:
	listed_empty_label.visible = _listed_cards.is_empty()


func _update_balance() -> void:
	balance_label.text = "$" + String.num(PlayerStats.Money, 2)
