class_name CatalogCloset
extends RefCounted

## What this toon has bought from Clarabelle. An order waits in the mailbox
## until it is accepted, and accepting it wears the clothes.
## Records are keyed by the toon's avatar id. A pick-a-toon slot is only a
## seat, so a new toon made there must not inherit the last toon's closet.
## The toon slot file is left alone, because writing it clears jellybeans and tasks.
##
## Clothes, accessories and gloves are shared. Whatever one Toon gets goes under _SHARED, where
## every Toon on the account can wear it, new ones too. What each Toon has on is their own.
## The exception is anything given with earn(). That is character-bound: only the Toon who
## earned it can wear it, so another Toon can still earn one too.
##
## Gloves are a pair and two colors, the way ToonStyle.gloves() gives them. A Toon with none
## written down has never picked any, and keeps the gloves they were made with.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _TAGS := preload("res://scenes/toons/tag_looks.gd")
const _PATH := "user://catalog.json"
const _ISSUE := "res://assets/catalog/issue.json"
const _ACCESSORIES := "res://assets/toons/accessories/catalog.json"
const _MAIL := "user://mailbox.json"
## Seconds from an order to the mailbox.
const DELIVERY := 300
const _BOARD := preload("res://scenes/catalog/board_items.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _TANK := preload("res://scenes/fishing/fish_tank.gd")
const _GARDEN := preload("res://scenes/estate/garden.gd")
const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _EMOTE := [
	"Wave", "Happy", "Sad", "Angry", "Sleepy", "Shrug", "Dance", "Think", "Bored",
	"Applause", "Cringe", "Confused", "Belly Flop", "Bow", "Banana Peel",
	"Resistance Salute", "Laugh", "Yes", "No", "OK", "Surprise", "Cry", "Delighted",
	"Furious", "Laugh",
]
const _EMOTE_SAY := [
	"%s waves.", "%s is happy.", "%s is sad.", "%s is angry.", "%s is sleepy.",
	"%s shrugs.", "%s dances.", "%s thinks.", "%s is bored.", "%s applauds.",
	"%s cringes.", "%s is confused.", "%s does a belly flop.", "%s bows.",
	"%s slips on a banana peel.", "%s gives the resistance salute.", "%s laughs.",
	"%s says yes.", "%s says no.", "%s says OK.", "%s is surprised.", "%s cries.",
	"%s is delighted.", "%s is furious.", "%s laughs.",
]
## The emotions that come with words of their own. Every other one only moves the Toon.
const EMOTE_LINES: Dictionary[int, String] = {15: "Toons of the world unite!"}

const _SHARED := "account"
## What the wardrobe holds. Everything else a Toon buys is only theirs.
const _WARDROBE: Array[String] = ["clothing", "accessory", _GLOVE_BOOK.KIND]

static var _loaded := false
static var _book: Dictionary = {}
static var _mail_loaded := false
static var _mail: Dictionary = {}


static func owns(item: Dictionary) -> bool:
	# A garden can use any number of statues.
	if String(item.get("kind", "")) == "garden" and _GARDEN.is_statue(int(item.get("id", -1))):
		return false
	if _pending(item):
		return true
	var row := _row()
	var kind := String(item.get("kind", ""))
	var item_id := int(item.get("id", -1))
	if kind in _WARDROBE:
		return may_wear(item)
	if kind == "emote":
		return _ints(_list(row, "emotes")).has(item_id)
	if kind == "phrase":
		return _phrase_ids(row).has(item_id)
	if kind == "nametag":
		return shared_ids("accessories").has(_TAGS.font_id(String(item.get("font", ""))))
	if kind == "pole":
		return _TANK.rod() >= item_id
	if kind == "garden":
		return _GARDEN.special_count(item_id) > 0
	if kind == "house":
		return has_house(item_id)
	if kind == "doodle":
		return _KENNEL.owns(item_id / 100, item_id % 100)
	if _kept(kind):
		return _list(row, "catalog").has(_token(item))
	return false


## Catalog purchases land in the mailbox. The closet changes when the mail is accepted.
## A present is there at once.
static func order(item: Dictionary, now := false) -> void:
	var owner := _slot()
	if owner <= 0:
		return
	var rows := _slot_rows()
	var posted := item.duplicate(true)
	var wait := 0 if now else _delivery_seconds(String(item.get("kind", "")))
	posted["due"] = int(Time.get_unix_time_from_system()) + wait
	# Whoever ordered it hears right there that this one is in the mailbox already.
	if wait <= 0:
		posted["told"] = true
	rows.append(posted)
	_mail[str(owner)] = rows
	_write_mail()


## A gift from a friend takes as long as an order does, counted from when it was sent.
static func order_gift(item: Dictionary, from: String, gift: String, sent: int) -> void:
	item["gift_from"] = from
	item["gift"] = gift
	order(item)
	var now := int(Time.get_unix_time_from_system())
	item["due"] = mini(sent, now) + _delivery_seconds(String(item.get("kind", "")))
	var posted := _slot_rows().back() as Dictionary
	posted["due"] = item["due"]
	# The message about the gift says that it is there.
	if _arrived(posted):
		posted["told"] = true
	_write_mail()


static func has_gift(gift: String) -> bool:
	return _slot_rows().any(func(row: Variant) -> bool: return row is Dictionary and String((row as Dictionary).get("gift", "")) == gift)


static func arrived(item: Dictionary) -> bool:
	return _arrived(item)


## Whether anything came that the player has not heard about. After this they have.
static func note_arrivals() -> bool:
	var fresh := false
	for row: Dictionary in mail_rows():
		if not bool(row.get("told", false)):
			row["told"] = true
			fresh = true
	if fresh:
		_write_mail()
	return fresh


static func mail_count() -> int:
	return mail_rows().size()


static func mail_waiting() -> int:
	return _slot_rows().size() - mail_rows().size()


## Orders still on their way, soonest first.
static func later_rows() -> Array:
	var rows := _slot_rows().filter(func(row: Variant) -> bool: return row is Dictionary and not _arrived(row))
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("due", 0)) < int(b.get("due", 0)))
	return rows


static func mail_rows() -> Array:
	var ready: Array = []
	for row in _slot_rows():
		if row is Dictionary and _arrived(row):
			ready.append(row)
	return ready


static func cannon_rental_active() -> bool:
	return cannons_of(_slot())


## The other Toons on this estate have a house, mail and cannons of their own.
static func cannons_of(owner: int) -> bool:
	var row := _row_of(owner)
	if int(row.get("rental_type", 0)) != 1:
		return false
	return int(row.get("rental_until", 0)) > int(Time.get_unix_time_from_system())


static func take_mail(style: ToonStyle, include_rentals: bool = true) -> int:
	var owner := _slot()
	if owner <= 0:
		return 0
	var kept: Array = []
	var taken: Array = []
	for row in _slot_rows():
		if row is Dictionary and _arrived(row):
			if not include_rentals and String(row.get("kind", "")) == "rental":
				kept.append(row)
			else:
				taken.append(row)
		else:
			kept.append(row)
	_mail[str(owner)] = kept
	_write_mail()
	for item in taken:
		if item is Dictionary:
			# Who it came from was only for the mailbox.
			(item as Dictionary).erase("gift_from")
			(item as Dictionary).erase("gift")
			buy(style, item)
	return taken.size()


static func buy(style: ToonStyle, item: Dictionary) -> void:
	var owner := _slot()
	if owner <= 0:
		return
	var row := _row()
	var kind := String(item.get("kind", ""))
	var item_id := int(item.get("id", -1))
	if kind == "clothing":
		_share("clothes", item_id)
		if String(item.get("piece", "")) == "shirt":
			row["shirt"] = item
			style.top_tex = int(item.get("tex", style.top_tex))
			style.top_color = int(item.get("color", style.top_color))
			style.top_map = String(item.get("map", ""))
			style.sleeve_map = String(item.get("sleeve", ""))
		else:
			row["bottom"] = item
			style.bot_tex = int(item.get("tex", style.bot_tex))
			style.bot_color = int(item.get("color", style.bot_color))
			style.bottom_map = String(item.get("map", ""))
			if style.torso.length() > 1:
				style.torso = style.torso.substr(0, 1) + ("d" if bool(item.get("skirt", false)) else "s")
	elif kind == "accessory":
		var worn := _dict(row, "accessories")
		worn[String(item.get("slot", ""))] = item_id
		row["accessories"] = worn
		_share("accessories", item_id)
	elif kind == _GLOVE_BOOK.KIND:
		_share("gloves", item_id)
		if item_id > 0 and may_wear(item):
			row["gloves"] = ToonStyle.fresh_gloves(item_id)
			style.put_on_gloves(row["gloves"])
	elif kind == "emote":
		var emotes := _ints(_list(row, "emotes"))
		if not emotes.has(item_id):
			emotes.append(item_id)
		row["emotes"] = emotes
	elif kind == "phrase":
		var lines := _phrase_rows(row)
		lines.append({"id": item_id, "text": String(item.get("name", ""))})
		row["phrases"] = lines
	elif kind == "nametag":
		# The original's name tags are fonts, which are worn now and can be changed back.
		var letters := _TAGS.font_id(String(item.get("font", "")))
		if letters > 0:
			var has_on := _dict(row, "accessories")
			has_on["font"] = letters
			row["accessories"] = has_on
			_share("accessories", letters)
	elif kind == "pole":
		_TANK.set_rod(item_id)
	elif kind == "doodle":
		_KENNEL.own(item_id / 100, item_id % 100)
	elif kind == "garden":
		_GARDEN.add_special(item_id)
	elif kind == "house":
		var houses := _list(row, "houses")
		if not houses.has(item_id):
			houses.append(item_id)
		row["houses"] = houses
		row["house"] = item_id
	elif kind == "rental" and item_id == 1:
		_start_cannon_rental(int(item.get("minutes", 2880)))
	elif _kept(kind):
		var owned := _list(row, "catalog")
		var token := _token(item)
		if not owned.has(token):
			owned.append(token)
		row["catalog"] = owned
	_book[str(owner)] = row
	_write()


## This Toon's house on the estate. 0 is the cottage everyone starts with.
static func house() -> int:
	return house_of(_slot())


static func house_of(owner: int) -> int:
	return int(_row_of(owner).get("house", 0))


static func mail_for(owner: int) -> bool:
	return _rows_for(owner).any(func(row: Variant) -> bool: return row is Dictionary and _arrived(row))


static func tokens_of(owner: int) -> PackedStringArray:
	var tokens := PackedStringArray()
	for item in _list(_row_of(owner), "catalog"):
		tokens.append(String(item))
	return tokens


static func accessories_of(owner: int) -> Dictionary:
	return _dict(_row_of(owner), "accessories").duplicate()


## JSON hands numbers back as floats, so these are compared as ints.
static func has_house(item_id: int) -> bool:
	if item_id == 0:
		return true
	for owned: Variant in _list(_row(), "houses"):
		if int(owned) == item_id:
			return true
	return false


static func move_in(item_id: int) -> void:
	if not has_house(item_id):
		return
	_row()["house"] = item_id
	_write()


static func dress(style: ToonStyle) -> void:
	dress_as(style, _slot())


static func dress_as(style: ToonStyle, owner: int) -> void:
	if style == null:
		return
	var row := _row_of(owner)
	var shirt: Dictionary = row.get("shirt", {})
	if not shirt.is_empty():
		style.top_tex = int(shirt.get("tex", style.top_tex))
		style.top_color = int(shirt.get("color", style.top_color))
		style.top_map = String(shirt.get("map", ""))
		style.sleeve_map = String(shirt.get("sleeve", ""))
	var bottom: Dictionary = row.get("bottom", {})
	if not bottom.is_empty():
		style.bot_tex = int(bottom.get("tex", style.bot_tex))
		style.bot_color = int(bottom.get("color", style.bot_color))
		style.bottom_map = String(bottom.get("map", ""))
		if style.torso.length() > 1:
			style.torso = style.torso.substr(0, 1) + ("d" if bool(bottom.get("skirt", false)) else "s")
	if row.get("gloves") is Dictionary:
		style.put_on_gloves(row["gloves"])


## "Flippy waves." for the chat log. The eight singing notes are not in the lists.
static func emote_words(who: String, emote: int) -> String:
	return (_EMOTE_SAY[emote] if emote >= 0 and emote < _EMOTE_SAY.size() else "%s sings a note.").replace("%s", who)


static func emote_rows() -> Array:
	var rows: Array = []
	for item_id in _list(_row(), "emotes"):
		if item_id < 0 or item_id >= _EMOTE.size():
			continue
		rows.append({
			"text": _EMOTE[item_id],
			"say": _EMOTE_SAY[item_id],
			"emote": item_id,
		})
	return rows


static func phrase_rows() -> Array:
	var rows: Array = []
	for item in _phrase_rows(_row()):
		rows.append({"text": String(item.get("text", "")), "say": String(item.get("text", ""))})
	return rows


## The shirt or bottom this Toon got from the wardrobe or Clarabelle, or nothing.
static func piece_on(piece: String) -> Dictionary:
	return _dict(_row(), piece).duplicate()


## Everything Clarabelle sells and when, with every piece of clothing there is.
static func issue() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ISSUE))
	var found: Dictionary = parsed if parsed is Dictionary else {}
	found["clothes"] = (found.get("clothes", []) as Array) + _BOARD.clothes()
	return found


## Every accessory there is, by number.
static func every_accessory() -> Dictionary[int, Dictionary]:
	var rows: Dictionary[int, Dictionary] = {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ACCESSORIES))
	if parsed is Dictionary:
		var items := _dict(parsed as Dictionary, "items")
		for number: String in items:
			rows[int(number)] = items[number]
	var special := _BOARD.accessories()
	for number: String in special:
		rows[int(number)] = special[number]
	return rows


## Puts every shirt, bottom, accessory and pair of gloves in the account's wardrobe, with the ones
## Clarabelle never sells. Toons still have to earn what belongs to one Toon. Gives how many the wardrobe
## holds now.
static func own_everything() -> int:
	_ensure()
	for row: Dictionary in issue().get("clothes", []):
		if not row.has("prize"):
			_share("clothes", int(row["id"]))
	for number in every_accessory():
		_share("accessories", number)
	for row: Dictionary in _GLOVE_BOOK.all():
		if not _GLOVE_BOOK.is_earned(int(row["id"])):
			_share("gloves", int(row["id"]))
	_write()
	return shared_ids("clothes").size() + shared_ids("accessories").size() + shared_ids("gloves").size()


static func set_accessory(slot: String, item_id: int) -> void:
	var row := _row()
	var worn := _dict(row, "accessories")
	if item_id < 0:
		worn.erase(slot)
	else:
		worn[slot] = item_id
		_share("accessories", item_id)
	row["accessories"] = worn
	_write()


## Everything the wardrobe put on this Toon, by slot.
static func wear_accessories(worn: Dictionary) -> void:
	_row()["accessories"] = worn.duplicate()
	for item_id: Variant in worn.values():
		_share("accessories", int(item_id))
	_write()


## The gloves a Toon has on, by avatar id, or by nothing for the Toon being played. A Toon who
## never picked any has the ones they were made with.
static func gloves(owner: String = "") -> Dictionary:
	var av_id := _slot() if owner.is_empty() else owner.to_int()
	var worn: Variant = _row_of(av_id).get("gloves")
	if worn is Dictionary:
		return _clean_gloves(worn)
	for style: ToonStyle in ToonRoster.slots():
		if style != null and av_id > 0 and style.av_id == av_id:
			return style.gloves()
	return ToonStyle.fresh_gloves(0)


## Saves the gloves the Toon being played has on. False for a pair they don't have, and then
## nothing changes. The pair that is on already, even if it is only being tried on, can always
## change its colors.
static func wear_gloves(worn: Dictionary) -> bool:
	var number: Variant = worn.get("id")
	if _slot() <= 0 or not (number is int or number is float):
		return false
	var item_id := int(number)
	if item_id < 0 or not (may_wear({"kind": _GLOVE_BOOK.KIND, "id": item_id}) or item_id == int(gloves()["id"])):
		return false
	_row()["gloves"] = _clean_gloves(worn)
	_write()
	return true


## The custom gloves the Toon being played can wear, in the order of the list. Everybody has
## Classic, so that isn't in here.
static func glove_ids() -> Array[int]:
	var mine := wearable_ids("gloves")
	var ids: Array[int] = []
	for pair in _GLOVE_BOOK.all():
		if mine.has(int(pair["id"])):
			ids.append(int(pair["id"]))
	return ids


## A pair on the list, colors on the palette, and whole numbers again after a save file.
static func _clean_gloves(worn: Dictionary) -> Dictionary:
	var hands := ToonStyle.new()
	hands.put_on_gloves(worn)
	return hands.gloves()


## The "clothes", "accessories" or "gloves" that any Toon on the account has ever gotten.
static func shared_ids(key: String) -> Array[int]:
	_ensure()
	return _ints(_list(_dict(_book, _SHARED), key))


## Whole looks saved in the wardrobe. Each has a name, a shirt, a bottom, and what is worn
## with them by slot. Every Toon on the account can put them on. One from before custom gloves
## has no "gloves", and leaves the ones a Toon has on alone.
static func outfits() -> Array[Dictionary]:
	_ensure()
	var rows: Array[Dictionary] = []
	for saved: Variant in _list(_dict(_book, _SHARED), "outfits"):
		if saved is not Dictionary:
			continue
		var outfit := (saved as Dictionary).duplicate(true)
		var worn := {}
		var kept := _dict(outfit, "worn")
		for slot: Variant in kept:
			worn[String(slot)] = int(kept[slot])
		outfit["worn"] = worn
		outfit["shirt"] = _dict(outfit, "shirt")
		outfit["bottom"] = _dict(outfit, "bottom")
		if outfit.get("gloves") is Dictionary:
			outfit["gloves"] = _clean_gloves(outfit["gloves"])
		else:
			outfit.erase("gloves")
		rows.append(outfit)
	return rows


static func keep_outfits(rows: Array[Dictionary]) -> void:
	_ensure()
	var shared := _dict(_book, _SHARED)
	shared["outfits"] = rows.duplicate(true)
	_book[_SHARED] = shared
	_write()


## The "clothes", "accessories" or "gloves" that only the Toon being played can wear.
static func own_ids(key: String) -> Array[int]:
	return _ints(_list(_dict(_row(), "bound"), key))


## Everything the Toon being played can wear, both shared and their own.
static func wearable_ids(key: String) -> Array[int]:
	var ids := shared_ids(key)
	for item_id in own_ids(key):
		if not ids.has(item_id):
			ids.append(item_id)
	return ids


## Whether a piece belongs to one Toon and not to the whole account. What the Bounty Boards
## and the Sprocket Shops sell is always like that, even before anybody has bought it.
static func toon_bound(item: Dictionary) -> bool:
	_ensure()
	return _is_bound(_list_name(item), int(item.get("id", -1)))


## Whether the Toon being played has a piece. Starter clothes and "None" have no number.
## Classic gloves are number 0, and everybody has those.
static func may_wear(item: Dictionary) -> bool:
	var item_id := int(item.get("id", -1))
	if item_id >= 0 and _list_name(item) == "gloves" and _GLOVE_BOOK.by_id(item_id).is_empty():
		return item_id == 0
	return item_id < 0 or wearable_ids(_list_name(item)).has(item_id)


## Puts a piece in the wardrobe without putting it on.
static func keep(item: Dictionary) -> void:
	_ensure()
	if _share(_list_name(item), int(item.get("id", -1))):
		_write()


## Gives the Toon being played a piece that only they can wear. False when they have it already.
static func earn(item: Dictionary) -> bool:
	return not earn_all([item]).is_empty()


## The same for several at once, with one save. Gives the ones that are new.
static func earn_all(items: Array[Dictionary]) -> Array[Dictionary]:
	var given: Array[Dictionary] = []
	if _slot() <= 0:
		return given
	for item in items:
		var item_id := int(item.get("id", -1))
		if item_id < 0 or may_wear(item):
			continue
		var key := _list_name(item)
		if key == "gloves" and not _GLOVE_BOOK.is_earned(item_id):
			# Clarabelle's gloves are for every Toon, however somebody got them.
			if _share(key, item_id):
				given.append(item)
			continue
		# The account remembers which pieces are like this, even after the Toon is gone.
		var shared := _dict(_book, _SHARED)
		_add_id(shared, key, item_id)
		_book[_SHARED] = shared
		_add_id(_row(), key, item_id)
		given.append(item)
	if not given.is_empty():
		_write()
	return given


## Gives the Toon being played a piece of furniture from a Sprocket Shop. It goes in their attic
## right away, with no day in the mail. False when they have it already.
static func earn_furniture(item: Dictionary) -> bool:
	if _slot() <= 0 or String(item.get("kind", "")) != "furniture" or owns(item):
		return false
	buy(null, item)
	return owns(item)


## Puts a piece from a shop on the Toon being played, who has to have it already.
static func put_on(item: Dictionary) -> void:
	var style := ToonRoster.selected_style()
	if style == null or not may_wear(item):
		return
	match String(item.get("kind", "")):
		"accessory":
			set_accessory(String(item["slot"]), int(item["id"]))
		_GLOVE_BOOK.KIND:
			wear_gloves(ToonStyle.fresh_gloves(int(item["id"])))
		"clothing":
			var piece := item.duplicate()
			# What it cost is not part of the outfit.
			for extra: String in ["badges", "boss", "sprockets"]:
				piece.erase(extra)
			var shirt := String(item["piece"]) == "shirt"
			wear_outfit(style, piece if shirt else {}, {} if shirt else piece)
	dress(style)


## The pieces of an outfit that a ToonTask pays, for the kind of Toon being played.
static func prize_clothes(reward_id: int) -> Array[Dictionary]:
	var style := ToonRoster.selected_style()
	var found: Array[Dictionary] = []
	for row: Dictionary in issue().get("clothes", []):
		if int(row.get("prize", 0)) == reward_id and (String(row["gender"]) == "" or style == null or String(row["gender"]) == style.gender):
			found.append(row)
	return found


static func _add_id(record: Dictionary, key: String, item_id: int) -> void:
	var bound := _dict(record, "bound")
	var ids := _ints(_list(bound, key))
	if not ids.has(item_id):
		ids.append(item_id)
	bound[key] = ids
	record["bound"] = bound


static func _is_bound(key: String, item_id: int) -> bool:
	if key == "gloves":
		return _GLOVE_BOOK.is_earned(item_id)
	return _BOARD.has(key, item_id) or _ints(_list(_dict(_dict(_book, _SHARED), "bound"), key)).has(item_id)


static func _list_name(item: Dictionary) -> String:
	match String(item.get("kind", "")):
		"accessory":
			return "accessories"
		_GLOVE_BOOK.KIND:
			return "gloves"
	return "clothes"


## Puts something in the wardrobe every Toon on the account shares.
static func _share(key: String, item_id: int) -> bool:
	if item_id < 0 or _is_bound(key, item_id):
		return false
	if key == "gloves" and _GLOVE_BOOK.by_id(item_id).is_empty():
		return false
	var shared := _dict(_book, _SHARED)
	var ids := _ints(_list(shared, key))
	if ids.has(item_id):
		return false
	ids.append(item_id)
	shared[key] = ids
	_book[_SHARED] = shared
	return true


## Closets from before sharing, and what those Toons have on.
static func _share_old_closets() -> void:
	var changed := false
	for owner: Variant in _book.keys():
		if String(owner) == _SHARED:
			continue
		var row := _dict(_book, String(owner))
		for item_id in _ints(_list(row, "clothes")):
			changed = _share("clothes", item_id) or changed
		for piece: String in ["shirt", "bottom"]:
			var worn := _dict(row, piece)
			changed = _share("clothes", int(worn.get("id", -1))) or changed
			if not worn.is_empty() and int(worn.get("id", -1)) < 0:
				changed = _keep_starter(worn.duplicate()) or changed
		for item_id in _ints(_dict(row, "accessories").values()):
			changed = _share("accessories", item_id) or changed
	for outfit in outfits():
		for piece: String in ["shirt", "bottom"]:
			changed = _share("clothes", int(outfit[piece].get("id", -1))) or changed
	for index in ToonRoster.SLOT_COUNT:
		changed = _keep_starters(ToonRoster.get_slot(index)) or changed
	if changed:
		_write()


## Twenty pairs of gloves were accessories for a short while, 501 to 520. Whoever bought one has it
## as pair 51 to 70 now, still on if it was on.
static func _move_old_gloves() -> void:
	var changed := false
	var shared := _dict(_book, _SHARED)
	var kept: Array[int] = []
	var ids := _ints(_list(shared, "accessories"))
	for item_id in ids:
		if _GLOVE_BOOK.was_accessory(item_id):
			_share("gloves", item_id - _GLOVE_BOOK.OLD)
		else:
			kept.append(item_id)
	if kept.size() < ids.size():
		_dict(_book, _SHARED)["accessories"] = kept
		changed = true
	for owner: Variant in _book.keys():
		if String(owner) == _SHARED:
			continue
		var row := _dict(_book, String(owner))
		var pair := _take_old_gloves(_dict(row, "accessories"))
		if pair > 0:
			row["gloves"] = ToonStyle.fresh_gloves(pair)
			_share("gloves", pair)
			changed = true
	for saved: Variant in _list(_dict(_book, _SHARED), "outfits"):
		if saved is Dictionary:
			var pair := _take_old_gloves(_dict(saved, "worn"))
			if pair > 0:
				(saved as Dictionary)["gloves"] = ToonStyle.fresh_gloves(pair)
				changed = true
	if changed:
		_write()
	var posted := false
	for owner: Variant in _mail.keys():
		for item: Variant in _rows_for(int(String(owner))):
			if item is Dictionary and String(item.get("kind", "")) == "accessory" and _GLOVE_BOOK.was_accessory(int(item.get("id", -1))):
				(item as Dictionary).merge(_GLOVE_BOOK.moved(item), true)
				(item as Dictionary).erase("slot")
				posted = true
	if posted:
		_write_mail()


## Takes the old gloves off what is worn, and gives their new number, or 0.
static func _take_old_gloves(worn: Dictionary) -> int:
	if not worn.has("gloves"):
		return 0
	var item_id := int(worn["gloves"])
	worn.erase("gloves")
	return item_id - _GLOVE_BOOK.OLD if _GLOVE_BOOK.was_accessory(item_id) else 0


## The shirts or bottoms that the Toons on the account were made in. They have no number,
## since Clarabelle does not sell them.
static func starters(piece: String) -> Array[Dictionary]:
	_ensure()
	var rows: Array[Dictionary] = []
	for item: Variant in _list(_dict(_book, _SHARED), "starters"):
		# Clothes from a Bounty Board are no starters, but an older save may have some in here.
		if item is Dictionary and String(item.get("piece", "")) == piece and not _BOARD.has("clothes", int(item.get("tex", -1))):
			rows.append((item as Dictionary).duplicate())
	return rows


static func keep_starters(style: ToonStyle) -> void:
	_ensure()
	if _keep_starters(style):
		_write()


static func _keep_starters(style: ToonStyle) -> bool:
	if style == null:
		return false
	var changed := _keep_starter({
		"kind": "clothing", "id": -1, "name": "Starter Shirt", "piece": "shirt", "skirt": false,
		"tex": style.top_tex, "color": style.top_color, "map": style.top_map, "sleeve": style.sleeve_map,
	})
	return _keep_starter({
		"kind": "clothing", "id": -1, "name": "Starter Bottoms", "piece": "bottom", "skirt": style.wears_skirt(),
		"tex": style.bot_tex, "color": style.bot_color, "map": style.bottom_map, "sleeve": "",
	}) or changed


static func _keep_starter(item: Dictionary) -> bool:
	# A Toon can be saved in clothes from a Bounty Board, and those are only for who bought them.
	if _BOARD.has("clothes", int(item.get("tex", -1))):
		return false
	# A Toon is sometimes saved with bought clothes on. Those are in the closet already.
	for owner: Variant in _book.keys():
		if String(owner) == _SHARED:
			continue
		var worn := _dict(_dict(_book, String(owner)), String(item["piece"]))
		if int(worn.get("id", -1)) >= 0 and _same_cloth(worn, item):
			return false
	var shared := _dict(_book, _SHARED)
	var kept := _list(shared, "starters")
	for old: Variant in kept:
		if old is Dictionary and _same_cloth(old as Dictionary, item):
			return false
	kept.append(item)
	shared["starters"] = kept
	_book[_SHARED] = shared
	return true


static func _same_cloth(one: Dictionary, other: Dictionary) -> bool:
	if String(one.get("piece", "")) != String(other.get("piece", "")):
		return false
	if String(one.get("piece", "")) == "bottom" and bool(one.get("skirt", false)) != bool(other.get("skirt", false)):
		return false
	if String(one.get("map", "")) != String(other.get("map", "")):
		return false
	return int(one.get("tex", -1)) == int(other.get("tex", -1)) and int(one.get("color", -1)) == int(other.get("color", -1))


## JSON hands numbers back as floats, and a list of those never has an int in it.
static func _ints(values: Array) -> Array[int]:
	var ids: Array[int] = []
	for value: Variant in values:
		ids.append(int(value))
	return ids


static func wear_outfit(_style: ToonStyle, shirt: Dictionary, bottom: Dictionary) -> void:
	var row := _row()
	_keep_piece(row, "shirt", shirt)
	_keep_piece(row, "bottom", bottom)
	_write()


static func _keep_piece(row: Dictionary, key: String, item: Dictionary) -> void:
	if item.is_empty():
		return
	row[key] = item
	_share("clothes", int(item.get("id", -1)))


static func accessory_ids() -> Dictionary:
	return accessories_of(_slot())


## Name tags bought before fonts were worn go in the wardrobe, with the last one put on.
static func _move_old_fonts() -> void:
	var moved := false
	for owner: Variant in _book:
		var row: Variant = _book[owner]
		if not (row is Dictionary) or not (row as Dictionary).has("font"):
			continue
		var letters := _TAGS.font_id(String((row as Dictionary)["font"]))
		(row as Dictionary).erase("font")
		(row as Dictionary).erase("nametag")
		moved = true
		if letters > 0:
			var worn := _dict(row as Dictionary, "accessories")
			worn["font"] = letters
			(row as Dictionary)["accessories"] = worn
			_share("accessories", letters)
	if moved:
		_write()


static func _row() -> Dictionary:
	return _row_of(_slot())


static func _row_of(owner: int) -> Dictionary:
	_ensure()
	if owner <= 0:
		return {}
	var key := str(owner)
	var row: Dictionary = _book.get(key, {})
	_book[key] = row
	return row


## The closet follows the toon. The slot index is only where they sit on the
## Pick a Toon screen.
static func _slot() -> int:
	return ToonRoster.avatar_id()


static func _list(row: Dictionary, key: String) -> Array:
	var value: Variant = row.get(key, [])
	return value as Array if value is Array else []


static func _dict(row: Dictionary, key: String) -> Dictionary:
	var value: Variant = row.get(key, {})
	return value as Dictionary if value is Dictionary else {}


static func _slot_rows() -> Array:
	return _rows_for(_slot())


static func _rows_for(owner: int) -> Array:
	_ensure_mail()
	if owner <= 0:
		return []
	var value: Variant = _mail.get(str(owner), [])
	if value is Array:
		return value
	return []


## A deleted or replaced toon takes their closet with them. Slot-index records
## from older saves are dropped too, so the next toon in that seat starts bare.
## Their clothes, accessories and gloves stay with the account, even ones still in the mail.
static func reset_slot(index: int) -> void:
	_ensure()
	if index < 0 or index >= ToonRoster.SLOT_COUNT:
		return
	var keys: Array[String] = [str(index)]
	var style := ToonRoster.get_slot(index)
	if style != null and style.av_id > 0:
		keys.append(str(style.av_id))
	var changed := false
	var mail_changed := false
	for key in keys:
		if _book.has(key):
			_book.erase(key)
			changed = true
		if _mail.has(key):
			for item: Variant in _list(_mail, key):
				if item is Dictionary:
					if String(item.get("kind", "")) in _WARDROBE:
						changed = _share(_list_name(item), int(item.get("id", -1))) or changed
			_mail.erase(key)
			mail_changed = true
	if changed:
		_write()
	if mail_changed:
		_write_mail()


static func _arrived(item: Dictionary) -> bool:
	return int(item.get("due", 0)) <= int(Time.get_unix_time_from_system())


## Everything takes five minutes. In the original, clothes took an hour and furniture a day.
## SpeedChat phrases are ready now.
static func _delivery_seconds(kind: String) -> int:
	if kind == "emote" or kind == "phrase" or kind == "nametag":
		return 0
	# CatalogRentalItem.getDeliveryTime is one minute.
	if kind == "rental":
		return 60
	return DELIVERY


static func _start_cannon_rental(minutes: int) -> void:
	var row := _row()
	var now := int(Time.get_unix_time_from_system())
	var until := now
	if int(row.get("rental_type", 0)) == 1:
		until = maxi(int(row.get("rental_until", 0)), now)
	row["rental_type"] = 1
	row["rental_until"] = until + maxi(minutes, 1) * 60
	_write()


static func _pending(item: Dictionary) -> bool:
	var token := _token(item)
	var piece := String(item.get("piece", ""))
	var worn := String(item.get("slot", ""))
	var rows := _slot_rows()
	if String(item.get("kind", "")) in _WARDROBE:
		# On its way to any of the Toons is on its way to all of them.
		rows = []
		for owner: Variant in _mail.keys():
			rows.append_array(_list(_mail, String(owner)))
	for row in rows:
		if not (row is Dictionary):
			continue
		var other: Dictionary = row
		if _token(other) != token:
			continue
		if String(other.get("piece", "")) != piece:
			continue
		if String(other.get("slot", "")) != worn:
			continue
		return true
	return false


static func _ensure_mail() -> void:
	if _mail_loaded:
		return
	_mail_loaded = true
	if not _SAFE.has(_MAIL):
		return
	var parsed: Variant = JSON.parse_string(_SAFE.read(_MAIL))
	if parsed is Dictionary:
		_mail = parsed
		_hurry_mail()


## Orders from when it took an hour or a day come as soon as a new one would.
static func _hurry_mail() -> void:
	var latest := int(Time.get_unix_time_from_system()) + DELIVERY
	var changed := false
	for rows: Variant in _mail.values():
		if not rows is Array:
			continue
		for row: Variant in rows:
			if row is Dictionary and int((row as Dictionary).get("due", 0)) > latest:
				(row as Dictionary)["due"] = latest
				changed = true
	if changed:
		_write_mail()


static func _write_mail() -> void:
	_SAFE.write(_MAIL, JSON.stringify(_mail))


static func catalog_tokens() -> PackedStringArray:
	return tokens_of(_slot())


## A trashed item that aged out, or was pushed out by a newer one, is gone.
static func drop_catalog(token: String) -> void:
	var row := _row()
	var kept: Array = []
	var changed := false
	for item in _list(row, "catalog"):
		if String(item) == token:
			changed = true
			continue
		kept.append(item)
	if not changed:
		return
	row["catalog"] = kept
	_write()


static func _token(item: Dictionary) -> String:
	return "%s:%d:%d" % [String(item.get("kind", "")), int(item.get("id", -1)), int(item.get("color_index", 0))]


static func _kept(kind: String) -> bool:
	return kind in ["furniture", "wallpaper", "flooring", "moulding", "wainscoting", "window", "trick"]


static func _phrase_rows(row: Dictionary) -> Array:
	return _list(row, "phrases")


static func _phrase_ids(row: Dictionary) -> Array:
	var ids: Array = []
	for item in _phrase_rows(row):
		if item is Dictionary:
			ids.append(int(item.get("id", -1)))
	return ids


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if _SAFE.has(_PATH):
		var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH))
		if parsed is Dictionary:
			_book = parsed
	_ensure_mail()
	_rekey_owners()
	_move_old_gloves()
	_share_old_closets()
	_move_old_fonts()


## Older saves stored the closet under the pick-a-toon slot. Bind that record
## to the toon sitting there now, then forget the slot key.
static func _rekey_owners() -> void:
	var changed := false
	var mail_changed := false
	for index in ToonRoster.SLOT_COUNT:
		var key := str(index)
		var style := ToonRoster.get_slot(index)
		if style == null or style.av_id <= 0:
			continue
		var dest := str(style.av_id)
		if dest == key:
			continue
		if _book.has(key):
			if not _book.has(dest):
				_book[dest] = _book[key]
			_book.erase(key)
			changed = true
		if _mail.has(key):
			if not _mail.has(dest):
				_mail[dest] = _mail[key]
			_mail.erase(key)
			mail_changed = true
	if changed:
		_write()
	if mail_changed:
		_write_mail()


static func _write() -> void:
	_SAFE.write(_PATH, JSON.stringify(_book))
