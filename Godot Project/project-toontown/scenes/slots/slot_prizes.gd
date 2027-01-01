extends RefCounted

## The prizes that only the slot machine gives. Clarabelle never sells them. tools/casino makes the
## models and pictures, and puts the accessories and clothes in the game's lists.

const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _CLOTHES := "res://assets/toons/clothes/custom/%s_%s.png"
## The golden slot machine. Only a Mega Jackpot gives it.
const GOLDEN := 11001
## Name, how often it comes up next to the others, and what is in the box: the kind and number, and
## for clothes the picture as well. The outfit is the rarest.
const LIST: Array[Array] = [
	["Lucky Sevens Shirt", 10, ["shirt", 30301, "lucky_sevens"]],
	["Royal Flush Shirt", 10, ["shirt", 30302, "royal_flush"]],
	["Rolling Dice Shirt", 10, ["shirt", 30303, "high_dice"]],
	["Poker Chip Shirt", 10, ["shirt", 30304, "poker_chips"]],
	["Roulette Shirt", 8, ["shirt", 30305, "roulette"]],
	["Jackpot Shirt", 6, ["shirt", 30306, "jackpot"]],
	["High Roller Hat", 6, ["hat", 2001]],
	["Dealer's Visor", 10, ["hat", 2002]],
	["Slot Machine Hat", 4, ["hat", 2003]],
	["Dice Glasses", 10, ["glasses", 2011]],
	["Lucky Seven Shades", 8, ["glasses", 2012]],
	["Poker Chip Pack", 10, ["backpack", 2021]],
	["Card Fan Pack", 8, ["backpack", 2022]],
	["High Roller Hi Tops", 8, ["shoes", 2031]],
	["Gold Sparkle Gloves", 5, ["gloves", 71]],
	["Roulette Wheel Hole", 5, ["teleport", 2051]],
	["High Roller Name Tag", 5, ["nametag", 2061]],
	["Casino Neon Sign", 8, ["furniture", 11010]],
	["Card Table", 8, ["furniture", 11011]],
	["Giant Dice Seat", 8, ["furniture", 11012]],
	["Jellybean Fountain", 4, ["furniture", 11013]],
	["Doodle Dealer Visor", 8, ["doodle", 10]],
	["Poker Chip Collar", 8, ["doodle", 109]],
	["Gambler's Outfit", 2, ["shirt", 30311, "gambler"], ["shorts", 30312, "gambler"], ["skirt", 30313, "gambler"]],
]


## One thing out of a prize's box, the way Clarabelle's Cattlelog lists things.
static func row(what: Array, called: String) -> Dictionary:
	var kind := String(what[0])
	var id := int(what[1])
	if what.size() > 2:
		var shirt := kind == "shirt"
		return {
			"kind": "clothing", "id": id, "name": called, "price": 0, "gender": "", "piece": "shirt" if shirt else "bottom", "tex": id, "color": 27,
			"map": _CLOTHES % [what[2], kind], "sleeve": _CLOTHES % [what[2], "sleeve"] if shirt else "", "skirt": kind == "skirt", "color_index": 0, "prize": -1,
		}
	if kind == "furniture" or kind == "doodle":
		return {"kind": kind, "id": id, "name": called, "price": 0, "gender": ""}
	if kind == _GLOVE_BOOK.KIND:
		return _GLOVE_BOOK.item(id)
	return {"kind": "accessory", "id": id, "name": called, "price": 0, "gender": "", "slot": kind}


static func rows(prize: Array) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for what: Array in prize.slice(2):
		found.append(row(what, String(prize[0])))
	return found


static func golden() -> Dictionary:
	return row(["furniture", GOLDEN], "Golden Slot Machine")


static func has(prize: Array) -> bool:
	return rows(prize).all(func(item: Dictionary) -> bool: return _CLOSET.owns(item))


## How many of the prizes this Toon has. The golden machine is not counted.
static func owned() -> int:
	return LIST.filter(has).size()


## Sends one prize this Toon does not have yet. A bigger bet makes the rare ones likelier. Gives the
## first thing in the box, or nothing when the Toon has them all. `step` is which bet it was, from 0.
static func give(step: int) -> Dictionary:
	var left := LIST.filter(func(prize: Array) -> bool: return not has(prize))
	var all := 0
	for prize: Array in left:
		all += int(prize[1]) + step * 2
	var at := randi_range(1, maxi(all, 1))
	for prize: Array in left:
		at -= int(prize[1]) + step * 2
		if at <= 0:
			return send(prize)
	return {}


static func send(prize: Array) -> Dictionary:
	var box := rows(prize)
	for item: Dictionary in box:
		if not _CLOSET.owns(item):
			_CLOSET.order(item, true)
	return box[0].merged({"label": String(prize[0]), "casino": true})


## The furniture's names, for the house editor.
static func furniture() -> Array[Dictionary]:
	var found: Array[Dictionary] = [golden()]
	for prize: Array in LIST:
		found.append_array(rows(prize).filter(func(item: Dictionary) -> bool: return String(item["kind"]) == "furniture"))
	return found
