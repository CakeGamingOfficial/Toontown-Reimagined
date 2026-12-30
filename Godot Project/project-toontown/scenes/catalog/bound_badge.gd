extends RefCounted

## The badge on clothing and accessories. Two Toons means account-bound, for every Toon on
## the account. One Toon with a lock means character-bound, only for the Toon who earned it.
## tools/taskicons/make.py draws the pictures.

const ACCOUNT := preload("res://assets/gui/wardrobe/account_bound.png")
const TOON := preload("res://assets/gui/wardrobe/toon_bound.png")


## The right badge for one piece of clothing or accessory.
static func draw(on: CanvasItem, item: Dictionary, hub: Vector2, wide: float) -> void:
	stamp(on, CatalogCloset.toon_bound(item), hub, wide)


static func stamp(on: CanvasItem, toon_only: bool, hub: Vector2, wide: float) -> void:
	on.draw_texture_rect(TOON if toon_only else ACCOUNT, Rect2(hub - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), false)
