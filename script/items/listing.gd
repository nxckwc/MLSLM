class_name Listing
extends Item

enum StorefrontCondition { ITEM_QUALITY, NEW, LIKE_NEW, GOOD, FAIR, POOR }

@export_category("Listing")
@export_range(1, 999, 1) var quantity: int = 1
@export_range(0.0, 100.0, 0.1) var deal_discount_percent: float = 0.0
@export var has_asking_price: bool = false
@export var asking_price: float = 0.0

@export_category("Player Resale")
## When true, current_price follows the live market price (modifiers included)
## and then applies price_adjustment_percent on top of it.
@export var floats_with_market: bool = false
@export_range(-100.0, 1000.0, 0.1) var price_adjustment_percent: float = 0.0

var purchase_price: float = 0.0
var pending_buyer_name: String = ""
var pending_quantity: int = 0

@export_category("Storefront Display")
@export var seller_name: String = "Marketplace"
@export var badge_text: String = ""
@export var base_rotation: float = 0.0
@export var display_old_price: float = 0.0
@export var storefront_condition: StorefrontCondition = StorefrontCondition.ITEM_QUALITY

var current_price: float:
	get:
		# Fixed price (old behaviour, still used by any hand-priced listing).
		if has_asking_price and not floats_with_market:
			return asking_price

		var market_price: float = GameManagerScene.get_market_manager().get_price(self)
		if market_price < 0:
			return market_price

		# Player resale: live market price +/- the chosen percent.
		if floats_with_market:
			return price_with_adjustment(market_price, price_adjustment_percent)

		# Normal store listing.
		return market_price * (1.0 - clampf(deal_discount_percent, 0.0, 100.0) / 100.0)

## Shared by Listing and PlayerInventory so card previews and real payouts always match.
static func price_with_adjustment(market_price: float, adjustment_percent: float) -> float:
	var multiplier := 1.0 + adjustment_percent / 100.0
	return roundf(maxf(0.0, market_price * multiplier) * 100.0) / 100.0

static func from_item(source: Item) -> Listing:
	var listing := Listing.new()
	listing.item_name = source.item_name
	listing.item_description = source.item_description
	listing.item_texture = source.item_texture
	listing.item_category = source.item_category
	listing.item_quality = source.item_quality
	listing.item_base_value = source.item_base_value
	return listing
