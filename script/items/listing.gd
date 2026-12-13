class_name Listing
extends Item

enum StorefrontCondition { ITEM_QUALITY, NEW, LIKE_NEW, GOOD, FAIR, POOR }

@export_category("Listing")
@export_range(1, 999, 1) var quantity: int = 1
@export_range(0.0, 100.0, 0.1) var deal_discount_percent: float = 0.0
@export var has_asking_price: bool = false
@export var asking_price: float = 0.0

var is_player_listing := false

var purchase_price: float = 0.0
var pending_buyer_name: String = ""
var pending_quantity: int = 0

@export_category("Storefront Display")
@export var seller_name: String = "Marketplace"
@export var badge_text: String = ""
@export var base_rotation: float = 0.0
@export var display_old_price: float = 0.0
@export var storefront_condition: StorefrontCondition = StorefrontCondition.ITEM_QUALITY

## Hand-priced deals already include their advertised discount.
var regular_price: float:
	get:
		if has_asking_price:
			return asking_price
		return price_with_adjustment(base_price, -deal_discount_percent)

var current_price: float:
	get:
		if is_player_listing:
			return asking_price
		return GameManagerScene.get_market_manager().get_store_price(self, regular_price)

static func price_with_adjustment(price: float, adjustment_percent: float) -> float:
	var multiplier := 1.0 + adjustment_percent / 100.0
	return roundf(maxf(0.0, price * multiplier) * 100.0) / 100.0

static func from_item(source: Item) -> Listing:
	var listing := Listing.new()
	listing.item_name = source.item_name
	listing.item_description = source.item_description
	listing.item_texture = source.item_texture
	listing.item_category = source.item_category
	listing.item_quality = source.item_quality
	listing.item_base_value = source.item_base_value
	return listing
