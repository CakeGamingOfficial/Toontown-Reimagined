extends RefCounted

## What a code can give. `read` turns typed words such as "500 beans" or "Top Hat" into a
## prize, `words` puts one back into words, and `give` hands it to the Toon being played.
## A prize is a dictionary with a "kind": beans, gags, laff, sos, unite, title or item.

const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _GOODS := "res://scenes/shticker/dev_catalog.gd"
const MOST_BEANS := 10000
## Only these come from Clarabelle's list. A fishing rod or a house could take away a better one.
const _ITEM_KINDS: PackedStringArray = ["clothing", "accessory", "gloves", "furniture", "wallpaper", "flooring", "moulding", "wainscoting", "window", "phrase", "emote", "nametag", "trick", "garden", "doodle"]
## Other words for a kind, so "hat 101" and "shirt 1001" work.
const _SAID := {
	"shirt": "clothing", "shorts": "clothing", "skirt": "clothing", "bottom": "clothing", "clothes": "clothing", "clothing": "clothing",
	"hat": "accessory", "glasses": "accessory", "backpack": "accessory", "shoes": "accessory", "teleport": "accessory", "accessory": "accessory",
	"glove": "gloves", "gloves": "gloves",
	"furniture": "furniture", "wallpaper": "wallpaper", "flooring": "flooring", "floor": "flooring", "moulding": "moulding", "molding": "moulding",
	"wainscoting": "wainscoting", "window": "window", "phrase": "phrase", "emote": "emote", "emotion": "emote", "nametag": "nametag",
	"trick": "trick", "doodle": "doodle", "statue": "garden", "garden": "garden",
}
const _SHOWN := 12


## The prize the words ask for as {"prize": ...}, or {"wrong": why not}.
static func read(said: String) -> Dictionary:
	var words := said.strip_edges()
	var low := words.to_lower()
	var parts := low.split(" ", false)
	if parts.is_empty():
		return {"wrong": "Say what the prize is."}
	if parts.size() == 2 and parts[1] in ["bean", "beans", "jellybean", "jellybeans"]:
		var many := int(parts[0]) if parts[0].is_valid_int() else 0
		if many < 1 or many > MOST_BEANS:
			return {"wrong": "Jellybeans can be from 1 to %d." % MOST_BEANS}
		return {"prize": {"kind": "beans", "many": many}}
	if low in ["bean", "beans", "jellybean", "jellybeans"]:
		return {"wrong": "Say how many jellybeans, such as 500 beans."}
	if low in ["gags", "all gags", "restock"]:
		return {"prize": {"kind": "gags"}}
	if low in ["laff", "full laff", "heal"]:
		return {"prize": {"kind": "laff"}}
	if low in ["unite", "a unite"]:
		return {"prize": {"kind": "unite"}}
	if parts[0] == "sos":
		return _read_sos(words.substr(3).strip_edges())
	if parts[0] == "title":
		return _read_title(low.substr(5).strip_edges())
	return _read_item(low)


static func _read_sos(called: String) -> Dictionary:
	if called == "":
		return {"prize": {"kind": "sos", "name": ""}}
	_REWARDS._load_catalog()
	var close: PackedStringArray = []
	for card: Variant in _REWARDS._catalog:
		var friend := String((card as Dictionary).get("name", "")) if card is Dictionary else ""
		if friend.to_lower() == called.to_lower():
			return {"prize": {"kind": "sos", "name": friend}}
		if friend.to_lower().contains(called.to_lower()):
			close.append(friend)
	if close.size() == 1:
		return {"prize": {"kind": "sos", "name": close[0]}}
	return {"wrong": "No SOS Toon is called %s." % called if close.is_empty() else "Which SOS Toon? %s" % ", ".join(close)}


static func _read_title(called: String) -> Dictionary:
	var names: PackedStringArray = []
	for number: int in ToonTasks.CODE_TITLES:
		var title := String(ToonTasks.TITLES[number])
		if title.to_lower() == called:
			return {"prize": {"kind": "title", "id": number}}
		names.append(title)
	return {"wrong": "The titles codes can give are: %s." % ", ".join(names)}


static func _read_item(low: String) -> Dictionary:
	var found := find(low)
	if found.is_empty():
		return {"wrong": "There is no prize called \"%s\"." % low}
	# The exact name wins over longer ones that have it inside.
	var exact := found.filter(func(item: Dictionary) -> bool: return _MODEL.title(item).to_lower() == low)
	if not exact.is_empty():
		found = exact
	if found.size() == 2 and _twins(found[0], found[1]):
		return {"prize": {"kind": "item", "item": found[0], "twin": found[1]}}
	if found.size() > 1:
		return {"wrong": "More than one thing matches \"%s\". Use one of these:\n%s" % [low, listing(found)]}
	var item := found[0]
	var prize := {"kind": "item", "item": item}
	if String(item.get("gender", "")) != "":
		for other: Dictionary in _goods():
			if _twins(item, other):
				prize["twin"] = other
				break
	return {"prize": prize}


## The same shirt cut for the other kind of Toon, or shorts that are in the catalog twice.
static func _twins(one: Dictionary, other: Dictionary) -> bool:
	for part: String in ["kind", "name", "piece", "map"]:
		if String(one.get(part, "")) != String(other.get(part, "")):
			return false
	var cuts := String(one.get("gender", "")) + String(other.get("gender", ""))
	var doubled := cuts == "" and String(one.get("piece", "")) == "bottom" and bool(one.get("skirt", false)) == bool(other.get("skirt", false))
	return String(one["kind"]) == "clothing" and (cuts == "mf" or cuts == "fm" or doubled)


## Everything a code can give that matches a name, or a kind and a number.
static func find(said: String) -> Array[Dictionary]:
	var low := said.strip_edges().to_lower()
	var parts := low.split(" ", false)
	var found: Array[Dictionary] = []
	if parts.is_empty():
		return found
	var kind := String(_SAID.get(parts[0], ""))
	var by_number := parts.size() == 2 and kind != "" and parts[1].is_valid_int()
	for item: Dictionary in _goods():
		if by_number:
			if String(item["kind"]) == kind and int(item["id"]) == int(parts[1]) and (kind != "accessory" or parts[0] in ["accessory", String(item.get("slot", ""))]):
				found.append(item)
		elif _MODEL.title(item).to_lower().contains(low) or (parts.size() == 1 and low == _sort(item)):
			found.append(item)
		elif String(item["kind"]) == "gloves" and low.ends_with(" gloves") and _MODEL.title(item).to_lower().contains(low.trim_suffix(" gloves")):
			# "jellybean gloves"
			found.append(item)
	return found


static func _goods() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var had := {}
	for good: Dictionary in load(_GOODS).call("everything"):
		var item: Dictionary = good["item"]
		# Prizes from ToonTasks stay with the ToonTasks. A shirt has one number for all its colors.
		var called := "%s %d" % [String(item["kind"]), int(item["id"])]
		if not _ITEM_KINDS.has(String(item["kind"])) or int(item["id"]) < 0 or item.has("prize") or had.has(called):
			continue
		had[called] = true
		found.append(item)
	return found


static func _sort(item: Dictionary) -> String:
	var kind := String(item["kind"])
	if kind == "accessory":
		return String(item.get("slot", kind))
	if kind == "clothing" and String(item.get("piece", "")) == "shirt":
		return "shirt"
	if kind == "clothing":
		return "skirt" if bool(item.get("skirt", false)) else "shorts"
	return "statue" if kind == "garden" else kind


static func listing(found: Array[Dictionary]) -> String:
	var rows: PackedStringArray = []
	for item: Dictionary in found.slice(0, _SHOWN):
		var cut := String(item.get("gender", ""))
		rows.append("  %s %d   %s%s" % [_sort(item), int(item["id"]), _MODEL.title(item), "" if cut == "" else (" (boy Toons)" if cut == "m" else " (girl Toons)")])
	if found.size() > _SHOWN:
		rows.append("  and %d more. Type more of the name to see fewer." % (found.size() - _SHOWN))
	return "\n".join(rows)


static func words(prize: Dictionary) -> String:
	match String(prize.get("kind", "")):
		"beans":
			var many := int(prize.get("many", 0))
			return "1 Jellybean" if many == 1 else "%d Jellybeans" % many
		"gags":
			return "A Full Bag of Gags"
		"laff":
			return "Full Laff"
		"sos":
			return "An SOS Card" if String(prize.get("name", "")) == "" else "%s SOS Card" % String(prize["name"])
		"unite":
			return "A Unite"
		"title":
			return "Title: %s" % String(ToonTasks.TITLES.get(int(prize.get("id", 0)), "?"))
		"item":
			return _MODEL.title(_GLOVE_BOOK.moved(prize.get("item", {})))
	return "A Prize"


static func all_words(prizes: Array) -> String:
	var rows: PackedStringArray = []
	for prize: Dictionary in prizes:
		rows.append(words(prize))
	return ", ".join(rows)


## The item this Toon can use, when a shirt comes in two cuts.
static func fitting(prize: Dictionary, style: ToonStyle) -> Dictionary:
	var item: Dictionary = _GLOVE_BOOK.moved(prize.get("item", {}))
	var cut := String(item.get("gender", ""))
	if style != null and cut != "" and cut != style.gender and prize.has("twin"):
		return prize["twin"]
	return item


## Hands one prize to the Toon being played. The answer is a line about it when there is more
## to say than its name, such as where it went.
static func give(prize: Dictionary, tasks: ToonTasks, bag: ToonLoadout) -> String:
	match String(prize.get("kind", "")):
		"beans":
			_BEANS.add_beans(clampi(int(prize.get("many", 0)), 0, MOST_BEANS))
		"gags":
			bag.restock()
		"laff":
			bag.gain_hp(bag.max_hp)
			bag.save()
		"sos":
			var friend := String(prize.get("name", ""))
			return _REWARDS.grant_sos() if friend == "" else _REWARDS.give_sos_named(friend)
		"unite":
			return _REWARDS.grant_unite()
		"title":
			tasks.give_title(int(prize.get("id", 0)))
			return "Your new title is under your name. You can change it in your Options."
		"item":
			return _give_item(prize)
	return ""


static func _give_item(prize: Dictionary) -> String:
	var style := ToonRoster.selected_style()
	var item := fitting(prize, style).duplicate(true)
	item["name"] = _MODEL.title(item)
	var kind := String(item.get("kind", ""))
	if not _ITEM_KINDS.has(kind):
		return ""
	var worth := maxi(int(item.get("price", 0)), 50)
	var cut := String(item.get("gender", ""))
	if kind == "clothing" and cut != "" and style != null and cut != style.gender:
		_BEANS.add_beans(worth)
		return "The %s doesn't come in your size, so you got %d jellybeans instead." % [String(item["name"]), worth]
	if _CLOSET.owns(item):
		_BEANS.add_beans(worth)
		return "You already had the %s, so you got %d jellybeans too." % [String(item["name"]), worth]
	if _MODEL.is_drawn(item):
		_CLOSET.keep(item)
		return "Your %s is in the wardrobe in your house, under Name Tags and Fonts." % String(item["name"])
	if kind in ["clothing", "accessory", "gloves"]:
		_CLOSET.keep(item)
		return "Look in the wardrobe in your house to put on your %s." % String(item["name"])
	_CLOSET.buy(style, item)
	if kind == "phrase":
		return "You can say \"%s\" from your SpeedChat now." % String(item["name"])
	if kind == "emote":
		return "%s is in your SpeedChat with your other emotions." % String(item["name"])
	if kind == "nametag":
		return "Your name has a new look."
	if kind == "trick":
		return "Your Doodle can learn %s." % String(item["name"])
	return "The %s is waiting at your estate." % String(item["name"])
