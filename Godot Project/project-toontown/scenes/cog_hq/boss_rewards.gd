extends RefCounted

## What a department boss leaves behind. The V.P. files an SOS card
## (attemptAddNPCFriend, two calls, 48 cards). The C.F.O. leaves a Resistance
## unite. The C.J. leaves a cog summon. The C.E.O. leaves pink slips. The C.R.D.
## leaves a Prototype, which is used from the SOS page in battle. SOS and
## Fire are the battle inventory buttons. A unite is said with the
## Unites button on the screen and also from the disguise page. A summons is spent from that cog's
## button on the Cog Gallery, or picked from the disguise page.

const _LAB := preload("res://scenes/battle/prototypes.gd")
const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PATH := "user://boss_rewards.json"
const _SOS_FILE := "res://scenes/shticker/sos_toons.json"
## Three pages of sixteen on the SOS page.
const MAX_SOS := 48
## The most a toon can hold of any one boss reward: calls on an SOS card, one unite, one
## summons, pink slips, and one Prototype.
const CAP := 100
const _CALLS := 2
const _POCKETS := "res://scenes/battle/toon_loadout.gd"
const _BEANS := "res://scenes/toons/jellybeans.gd"
const _HOLIDAYS := "res://scenes/shticker/calendar_holidays.gd"
const _NET := "res://scenes/net/toon_net.gd"
const _SUITS := "res://scenes/streets/street_suits.gd"
const _BUILDING := preload("res://scenes/buildings/building_rules.gd")
## ~max gives a Toon at least this many Sprockets.
const _MAX_SPROCKETS := 1000

const _CODES: Array = [
	["f", "p", "ym", "mm", "ds", "hh", "cr", "tbc"],
	["bf", "b", "dt", "ac", "bs", "sd", "le", "bw"],
	["sc", "pp", "tw", "bc", "nc", "mb", "ls", "rb"],
	["cc", "tm", "nd", "gh", "ms", "tf", "m", "mh"],
]
const _DEPT_LETTER: PackedStringArray = ["c", "l", "m", "s"]
const _TRACKS: PackedStringArray = ["Toon-up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop", "Gag-up", "Toons Hit", "Cogs Miss"]
const _TOONUP: PackedInt32Array = [10, 20, 40, 80, -1]
const _MONEY: PackedInt32Array = [100, 200, 350, 600]
## How many Toon-up, jellybean and gag unites there are.
const _UNITE_ITEMS: PackedInt32Array = [5, 4, 8]
const _KINDS: PackedStringArray = ["single", "building", "invasion"]

static var _catalog: Array = []
static var _kept: Dictionary = {}
static var _kept_at := 0


static var _held: Dictionary = {}
static var _held_gift := 0


static func grant_sos() -> String:
	return _store_sos(_roll_sos(), _CALLS)


## A group rescues the same Toon. The gift is the number they all share, or 0 alone.
static func hold_vp_sos(rentals: int = 0, gift: int = 0) -> Dictionary:
	if _held.is_empty() or gift != _held_gift:
		_held = _roll_sos(rentals, gift)
		_held_gift = gift
	return _held.duplicate(true)


static func grant_held_sos() -> String:
	var card := _held.duplicate(true)
	_held.clear()
	if card.is_empty():
		return grant_sos()
	return _store_sos(card, _CALLS)


## chooseSOSCard. One call. The more stars the Field Office has, 1 to 5, the more its SOS
## card can have.
static func grant_field_sos(stars: int) -> String:
	if stars < 1:
		return ""
	var span := _BUILDING.sos_stars(stars)
	var card := _roll_band(span.x, span.y)
	if card.is_empty():
		return ""
	var stored := _store_sos(card, 1)
	if not stored.contains("joined your SOS") and not stored.begins_with("You can now"):
		return stored
	var friend := String(card.get("name", "a friend"))
	return "Thanks for the rescue!\nIf you need help in a fight, use this SOS card to call my friend %s." % friend


static func give_sos_named(query: String) -> String:
	_load_catalog()
	var needle := query.strip_edges().to_lower()
	if needle == "" or _catalog.is_empty():
		return "No SOS Toon matches %s." % query
	var exact: Dictionary = {}
	var partial: Array = []
	for item in _catalog:
		if not (item is Dictionary):
			continue
		var name := String((item as Dictionary).get("name", "")).to_lower()
		if name == needle:
			exact = item
			break
		if name.contains(needle):
			partial.append(item)
	if not exact.is_empty():
		return _store_sos(exact.duplicate(true), _CALLS)
	if partial.size() == 1:
		return _store_sos((partial[0] as Dictionary).duplicate(true), _CALLS)
	if partial.is_empty():
		return "No SOS Toon matches %s." % query
	var names := PackedStringArray()
	for item in partial:
		names.append(String((item as Dictionary).get("name", "")))
		if names.size() >= 4:
			break
	return "Which SOS Toon? %s." % ", ".join(names)


static func give_sos_pages() -> String:
	_load_catalog()
	if _catalog.is_empty():
		return "No SOS Toons are listed."
	var added := 0
	var last := ""
	for item in _catalog:
		if not (item is Dictionary):
			continue
		var line := _store_sos((item as Dictionary).duplicate(true), _CALLS)
		if line.begins_with("Your SOS"):
			last = line
			break
		if line.begins_with("You already"):
			continue
		added += 1
		last = line
	if added == 0:
		return last if last != "" else "Your SOS pages are full."
	return "Filed %d SOS cards." % added


## A Toon who is already on the page brings more calls instead of a second card.
static func _store_sos(card: Dictionary, calls: int) -> String:
	if card.is_empty():
		return "The caged Toon got away before you could take their card."
	var friend := String(card.get("name", "An SOS Toon"))
	var record := _read()
	var cards: Array = record.get("sos", [])
	for item: Variant in cards:
		if not (item is Dictionary) or int((item as Dictionary).get("id", 0)) != int(card.get("id", 0)):
			continue
		var held := int((item as Dictionary).get("calls", 0))
		if held >= CAP:
			return "You already have %d calls for %s, the most you can hold." % [CAP, friend]
		(item as Dictionary)["calls"] = mini(held + calls, CAP)
		_write(record)
		return "You can now call %s %d times." % [friend, int((item as Dictionary)["calls"])]
	if cards.size() >= MAX_SOS:
		return "Your SOS pages are full, so %s's card did not fit." % friend
	card["calls"] = mini(calls, CAP)
	cards.append(card)
	record["sos"] = cards
	_write(record)
	return "%s joined your SOS cards (%s)." % [friend, "1 call" if calls == 1 else "%d calls" % calls]


## True when a saved entry is for the same unite or summons as `card`.
static func _same(entry: Variant, card: Dictionary) -> bool:
	if not (entry is Dictionary):
		return false
	for part: String in card:
		var mine: Variant = (entry as Dictionary).get(part)
		if card[part] is String:
			if str(mine) != String(card[part]):
				return false
		elif mine == null or int(mine) != int(card[part]):
			return false
	return true


## An entry with no count, from an older save, stands for one.
static func _count_of(list: Array, card: Dictionary) -> int:
	var total := 0
	for entry: Variant in list:
		if _same(entry, card):
			total += int((entry as Dictionary).get("count", 1))
	return mini(total, CAP)


## Adds to a unite or a summons, up to the cap, and puts it last. Gives back how many fit.
static func _add(pile: String, card: Dictionary, by: int) -> int:
	var record := _read()
	var list: Array = record.get(pile, [])
	var held := _count_of(list, card)
	var added := clampi(by, 0, CAP - held)
	if added <= 0:
		return 0
	_put(list, card, held + added)
	record[pile] = list
	_write(record)
	return added


static func _put(list: Array, card: Dictionary, count: int) -> void:
	for index: int in range(list.size() - 1, -1, -1):
		if _same(list[index], card):
			list.remove_at(index)
	if count > 0:
		var entry := card.duplicate()
		entry["count"] = count
		list.append(entry)


static func _take(pile: String, card: Dictionary) -> bool:
	var record := _read()
	var list: Array = record.get(pile, [])
	var held := _count_of(list, card)
	if held <= 0:
		return false
	_put(list, card, held - 1)
	record[pile] = list
	_write(record)
	return true


static func _dice(gift: int) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	if gift > 0:
		dice.seed = gift
	return dice


## The C.F.O.'s phrase is one draw for the whole group.
static func grant_unite(gift: int = 0) -> String:
	var dice := _dice(gift)
	var menu := dice.randi() % 3
	var item := dice.randi() % _UNITE_ITEMS[menu]
	if _add("unites", {"menu": menu, "item": item}, 1) == 0:
		return "You already have %d of this unite, the most you can hold: %s." % [CAP, _unite_label(menu, item)]
	return "The Resistance gave you a unite: %s." % _unite_label(menu, item)


static func latest_unite() -> Dictionary:
	var unites: Array = _read().get("unites", [])
	if unites.is_empty() or not (unites[unites.size() - 1] is Dictionary):
		return {}
	return (unites[unites.size() - 1] as Dictionary).duplicate()


static func unite_phrase(menu: int, item: int) -> String:
	return _phrase_label(menu, item)


static func unite_name(menu: int, item: int) -> String:
	return _unite_label(menu, item)


## The gag that goes with a Toon-up or a restock. The bigger the Toon-up, the bigger the gag.
static func unite_picture(menu: int, item: int) -> Texture2D:
	var slot := clampi(item, 0, 5) if menu == 0 else (4 * 7 + 5 if item >= 7 else item * 7 + 3)
	return load(_GAG_ICONS[clampi(slot, 0, _GAG_ICONS.size() - 1)]) as Texture2D


static func unite_when(menu: int, item: int) -> String:
	# ResistanceToonToonupInstructions and the money and restock lines.
	if menu == 0:
		var amount := int(_TOONUP[clampi(item, 0, _TOONUP.size() - 1)])
		if amount < 0:
			return "all the Toons near you will gain full Laff points"
		return "all the Toons near you will gain %d Laff points" % amount
	if menu == 1:
		var beans := int(_MONEY[clampi(item, 0, _MONEY.size() - 1)])
		return "all the Toons near you will gain %d jellybeans" % beans
	if item >= 7:
		return "all the Toons near you will restock all their gags"
	return "all the Toons near you will restock their \"%s\" gags" % _TRACKS[clampi(item, 0, 6)]


static func rehearse_unite() -> String:
	# doEffect during the goodbye. The card stays for the one real use.
	var card := latest_unite()
	if card.is_empty():
		return ""
	return _apply_unite(int(card.get("menu", 0)), int(card.get("item", 0)))


static func give_unite(menu: int, item: int, count: int = 1) -> String:
	var copies := _add("unites", {"menu": menu, "item": item}, maxi(count, 1))
	var label := _unite_label(menu, item)
	if copies == 0:
		return "You already have %d of this unite, the most you can hold: %s." % [CAP, label]
	if copies == 1:
		return "The Resistance gave you a unite: %s." % label
	return "The Resistance gave you %d unites: %s." % [copies, label]


## ~max. A card for every SOS Toon, and the most of every boss reward,
## for one Toon. Without an avatar id it is the Toon being played.
static func max_stock(av_id: int = 0) -> String:
	_load_catalog()
	var record := _read(av_id)
	var cards: Array = record.get("sos", [])
	var held := {}
	for card: Variant in cards:
		if card is Dictionary:
			(card as Dictionary)["calls"] = CAP
			held[int((card as Dictionary).get("id", 0))] = true
	for item: Variant in _catalog:
		if cards.size() >= MAX_SOS:
			break
		if item is Dictionary and not held.has(int((item as Dictionary).get("id", 0))):
			var card := (item as Dictionary).duplicate(true)
			card["calls"] = CAP
			cards.append(card)
	record["sos"] = cards
	var unites: Array = []
	for menu: int in 3:
		for item: int in _UNITE_ITEMS[menu]:
			unites.append({"menu": menu, "item": item, "count": CAP})
	record["unites"] = unites
	var summons: Array = []
	for dept: int in 4:
		for cog_type: int in 8:
			for kind: String in _KINDS:
				summons.append({"dept": dept, "type": cog_type, "kind": kind, "count": CAP})
	record["summons"] = summons
	record["pink"] = CAP
	record["sprockets"] = maxi(int(record.get("sprockets", 0)), _MAX_SPROCKETS)
	record["prototypes"] = _full_prototypes()
	_write(record, av_id)
	return "Filled %d SOS cards, %d unites, %d summons, %d Prototypes and the Pink Slips, with %d of each. You have %d Sprockets." % [cards.size(), unites.size(), summons.size(), _LAB.COUNT, CAP, int(record["sprockets"])]


static func give_every_unite() -> String:
	var added := 0
	for menu: int in 3:
		for item: int in _UNITE_ITEMS[menu]:
			added += _add("unites", {"menu": menu, "item": item}, 1)
	if added == 0:
		return "You already have %d of every unite, the most you can hold." % CAP
	return "The Resistance gave you one of every unite (%d)." % added


static func grant_summon(average: float) -> String:
	# giveCogSummonReward. The cog tier is the party's average suit, and a
	# summon the toon already carries is skipped for a different one. A toon
	# with all of them gets more of one, up to the cap.
	var cog_type := mini(int(average / 77.0 * 8.0), 7)
	var picked := _choose_summon(randi() % 4, cog_type, _roll_kind())
	if picked.is_empty():
		return "The Chief Justice had no new summon to sign."
	_add("summons", picked, 1)
	var kind := String(picked.get("kind", "single"))
	var label := "a single cog"
	if kind == "building":
		label = "a cog building"
	elif kind == "invasion":
		label = "an invasion"
	return "The Chief Justice signed a summon for %s." % label


static func give_summon(dept: int, cog_type: int, kind: String, cog_name: String = "") -> String:
	var safe_dept := clampi(dept, 0, 3)
	var safe_type := clampi(cog_type, 0, 7)
	var safe_kind := kind
	if safe_kind != "building" and safe_kind != "invasion":
		safe_kind = "single"
	if _add("summons", {"dept": safe_dept, "type": safe_type, "kind": safe_kind}, 1) == 0:
		return "You already have %d of that summons, the most you can hold." % CAP
	var who := cog_name if cog_name != "" else "cog"
	if safe_kind == "building":
		return "The Chief Justice signed a summon for a %s building." % who
	if safe_kind == "invasion":
		return "The Chief Justice signed a summon for a %s invasion." % who
	return "The Chief Justice signed a summon for a single %s." % who


static func grant_pink(count: int) -> String:
	var held := pink_slips()
	var added := mini(maxi(count, 1), CAP - held)
	if added <= 0:
		return "You already have %d pink slips, the most you can hold." % CAP
	var record := _read()
	record["pink"] = held + added
	_write(record)
	if added == 1:
		return "The C.E.O. dropped a pink slip."
	return "The C.E.O. dropped %d pink slips." % added


## How many of each Prototype this Toon holds.
static func prototypes() -> PackedInt32Array:
	var saved: Array = _read().get("prototypes", [])
	var held := PackedInt32Array()
	for which: int in _LAB.COUNT:
		held.append(clampi(int(saved[which]), 0, CAP) if which < saved.size() else 0)
	return held


static func prototype_count() -> int:
	var total := 0
	for held: int in prototypes():
		total += held
	return total


## One more, any of the three when which is -1. Returns the one it was, or -1
## when the Toon is already holding all they can.
static func grant_prototype(which: int = -1) -> int:
	var held := prototypes()
	var open: Array[int] = []
	for each: int in _LAB.COUNT:
		if held[each] < CAP and (which < 0 or which == each):
			open.append(each)
	if open.is_empty():
		return -1
	var picked: int = open.pick_random()
	_change_prototype(picked, 1)
	return picked


static func consume_prototype(which: int) -> void:
	if which >= 0 and which < _LAB.COUNT and prototypes()[which] > 0:
		_change_prototype(which, -1)


static func fill_prototypes() -> void:
	var record := _read()
	record["prototypes"] = _full_prototypes()
	_write(record)


static func _full_prototypes() -> Array:
	var full: Array = []
	full.resize(_LAB.COUNT)
	full.fill(CAP)
	return full


static func _change_prototype(which: int, by: int) -> void:
	var record := _read()
	var held := prototypes()
	held[which] += by
	record["prototypes"] = Array(held)
	_write(record)


static func sos_count() -> int:
	return (_read().get("sos", []) as Array).size()


static func pink_slips() -> int:
	return clampi(int(_read().get("pink", 0)), 0, CAP)


static func set_pink(count: int) -> String:
	var record := _read()
	record["pink"] = clampi(count, 0, CAP)
	_write(record)
	return "Pink slips set to %d." % int(record["pink"])


## Field Offices pay these, and there is no most a Toon can hold.
static func sprockets() -> int:
	return maxi(int(_read().get("sprockets", 0)), 0)


## Gives back the new total.
static func add_sprockets(count: int) -> int:
	var record := _read()
	record["sprockets"] = sprockets() + maxi(count, 0)
	_write(record)
	return int(record["sprockets"])


## Pays for something. False when the Toon has too few, and then nothing is taken. slip says what
## it is for, and is saved together with the new total. If the game stops before the Toon has it,
## the shop finds the slip later and gives the Sprockets back.
static func take_sprockets(cost: int, slip: Dictionary = {}) -> bool:
	var held := sprockets()
	if cost < 0 or cost > held:
		return false
	var record := _read()
	record["sprockets"] = held - cost
	if not slip.is_empty():
		record["sprocket_slip"] = slip
	_write(record)
	return true


## What the Toon paid for and may not have yet, or nothing.
static func sprocket_slip() -> Dictionary:
	var slip: Variant = _read().get("sprocket_slip", {})
	return slip if slip is Dictionary else {}


## Throws the slip away. back is how many Sprockets the Toon gets back, in the same save. This
## waits its turn behind the other saves, so it never gets to the disk before what was bought.
static func clear_sprocket_slip(back := 0) -> void:
	var record := _read()
	record.erase("sprocket_slip")
	record["sprockets"] = sprockets() + maxi(back, 0)
	_kept_at = Time.get_ticks_msec()
	_SAFE.write_soon(_PATH, JSON.stringify(_kept))


static func set_sprockets(count: int) -> String:
	var record := _read()
	record["sprockets"] = maxi(count, 0)
	_write(record)
	return "Sprockets set to %d." % int(record["sprockets"])


## The Rangers with a Sprocket stall this Toon has met, by department. Each one explains
## Sprockets once.
static func has_met_ranger(dept: String) -> bool:
	return (_read().get("rangers_met", []) as Array).has(dept)


static func meet_ranger(dept: String) -> void:
	if has_met_ranger(dept):
		return
	var record := _read()
	var met: Array = record.get("rangers_met", [])
	met.append(dept)
	record["rangers_met"] = met
	_write(record)


static func sos_cards() -> Array:
	var cards: Array = (_read().get("sos", []) as Array).duplicate(true)
	# A card filed long ago has the name the Toon had then.
	for card: Variant in cards:
		if card is Dictionary:
			(card as Dictionary)["calls"] = mini(int((card as Dictionary).get("calls", 1)), CAP)
			(card as Dictionary)["name"] = String(sos_by_id(int((card as Dictionary).get("id", 0))).get("name", (card as Dictionary).get("name", "")))
	return cards


static func sos_by_id(npc_id: int) -> Dictionary:
	_load_catalog()
	for item in _catalog:
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == npc_id:
			return (item as Dictionary).duplicate(true)
	return {}


static func consume_id(npc_id: int) -> void:
	var record := _read()
	var cards: Array = record.get("sos", [])
	for index in cards.size():
		if not (cards[index] is Dictionary):
			continue
		var card: Dictionary = cards[index]
		if int(card.get("id", 0)) != npc_id:
			continue
		card["calls"] = int(card.get("calls", 1)) - 1
		if int(card["calls"]) <= 0:
			cards.remove_at(index)
		else:
			cards[index] = card
		record["sos"] = cards
		_write(record)
		return


static func consume_encoded(encoded: int) -> void:
	var track := int(encoded / 10)
	var level := 0 if track >= 7 else encoded % 10
	var record := _read()
	var cards: Array = record.get("sos", [])
	for index in cards.size():
		if not (cards[index] is Dictionary):
			continue
		var card: Dictionary = cards[index]
		if int(card.get("track", -1)) != track:
			continue
		if track < 7 and int(card.get("level", -1)) != level:
			continue
		card["calls"] = int(card.get("calls", 1)) - 1
		if int(card["calls"]) <= 0:
			cards.remove_at(index)
		else:
			cards[index] = card
		record["sos"] = cards
		_write(record)
		return


static func consume_pink() -> void:
	var record := _read()
	record["pink"] = maxi(pink_slips() - 1, 0)
	_write(record)


## InventoryBase.NPCMaxOutInv. Level -1 fills every track. A track number fills that one.
static func restock_track(loadout: ToonLoadout, track: int) -> void:
	if loadout != null:
		loadout.max_out(track)


## TTSCResistanceTerminal. One charge of this exact phrase, then the chat line.
static func speak_unite(menu: int, item: int) -> String:
	if not take_unite(menu, item):
		return ""
	# A Bounty can ask for a fight without any help. Jellybeans are no help in one.
	if menu != 1:
		ToonNet.facility_act("task_unite", {})
	_apply_effect(menu, item)
	_play_unite_fx(menu, item, _own_body())
	_announce(menu, item)
	return unite_chat(menu)


static func take_unite(menu: int, item: int) -> bool:
	return _take("unites", {"menu": menu, "item": item})


## The Unites this Toon holds. Order is Toon-up, Gag-up, jellybeans.
static func unite_groups() -> Array:
	var counts := {}
	for card in _read().get("unites", []):
		if not (card is Dictionary):
			continue
		var menu := int((card as Dictionary).get("menu", -1))
		var item := int((card as Dictionary).get("item", -1))
		var key := "%d:%d" % [menu, item]
		counts[key] = int(counts.get(key, 0)) + int((card as Dictionary).get("count", 1))
	var rows: Array = []
	var order: Array = [[0, 5], [2, 8], [1, 4]]
	for pair in order:
		var menu := int((pair as Array)[0])
		var count := int((pair as Array)[1])
		for item in count:
			var charges := mini(int(counts.get("%d:%d" % [menu, item], 0)), CAP)
			if charges <= 0:
				continue
			rows.append({
				"menu": menu,
				"item": item,
				"charges": charges,
				"label": _phrase_label(menu, item),
			})
	return rows


static func unite_chat(menu: int) -> String:
	if menu == 0:
		return "Toons of the World, Toon-up!"
	if menu == 1:
		return "Toons of the World, Spend Wisely!"
	return "Toons of the World, Gag-up!"


## Another Toon said the phrase. Everyone sees it around them, and those close enough are
## helped. Nobody but the speaker spends one.
static func receive_unite(menu: int, item: int, speaker: Node3D, close: bool) -> void:
	if close:
		_apply_effect(menu, item)
	_play_unite_fx(menu, item, speaker)


static func unite_count() -> int:
	var total := 0
	for group: Dictionary in unite_groups():
		total += int(group["charges"])
	return total


static func summon_count() -> int:
	var total := 0
	for row: Dictionary in summon_rows():
		total += int(row["charges"])
	return total


## Every summons the toon holds, in the order of the Taskline, with how many of each.
static func summon_rows() -> Array:
	var counts := {}
	for card: Variant in _read().get("summons", []):
		if card is Dictionary:
			var held: Dictionary = card
			var key := "%d:%d:%s" % [int(held.get("dept", -1)), int(held.get("type", -1)), String(held.get("kind", ""))]
			counts[key] = int(counts.get(key, 0)) + int(held.get("count", 1))
	var rows: Array = []
	for dept: int in [3, 2, 1, 0]:
		for type: int in 8:
			for kind: String in ["single", "building", "invasion"]:
				var charges := mini(int(counts.get("%d:%d:%s" % [dept, type, kind], 0)), CAP)
				if charges > 0:
					rows.append({"dept": dept, "type": type, "kind": kind, "charges": charges})
	return rows


static func has_summon(dept: int, cog_type: int, kind: String) -> bool:
	return _has_summon(dept, cog_type, kind)


## reqCogSummons. The card is removed only when the summons lands.
## "busy" keeps it, the same way an invasion already in progress does.
static func spend_summon(dept: int, cog_type: int, kind: String) -> String:
	var safe_dept := clampi(dept, 0, 3)
	var safe_type := clampi(cog_type, 0, 7)
	if kind != "single" and kind != "building" and kind != "invasion":
		return "fail"
	if not _has_summon(safe_dept, safe_type, kind):
		return "fail"
	if kind == "invasion" and bool(load(_HOLIDAYS).invading()):
		return "busy"
	var card := {"dept": safe_dept, "type": safe_type, "kind": kind}
	if _refused(_apply_summon(card)):
		return "badlocation"
	_take("summons", card)
	return "success"


static func _refused(result: String) -> bool:
	return result.begins_with("Stand") or result.begins_with("This street") or result.begins_with("There is") or result.begins_with("This cog") or result.begins_with("Unknown") or result.begins_with("Name a") or result.begins_with("Can't") or result.begins_with("A v2") or result.begins_with("A waiter") or result.begins_with("Only Bossbots")


static func _apply_unite(menu: int, item: int) -> String:
	if not _apply_effect(menu, item):
		return "The unite fizzled."
	_play_unite_fx(menu, item, _own_body())
	if menu == 0:
		return "Toons of the world, Toon-up!"
	if menu == 1:
		return "Toons of the world, spend some jellybeans!"
	if item >= 7:
		return "Toons of the world, restock all gags!"
	return "Toons of the world, restock %s!" % _TRACKS[clampi(item, 0, 6)]


static func _apply_effect(menu: int, item: int) -> bool:
	if menu == 1:
		var beans := int(_MONEY[clampi(item, 0, _MONEY.size() - 1)])
		beans *= int(load(_HOLIDAYS).bean_scale("boss"))
		load(_BEANS).earn(beans)
		return true
	# The copy the Toon on the screen is using. Another copy would be lost at the next save.
	var loadout: ToonLoadout = load(_POCKETS).in_play()
	if loadout == null:
		return false
	if menu == 0:
		var amount := int(_TOONUP[clampi(item, 0, _TOONUP.size() - 1)])
		give_laff(loadout, loadout.max_hp if amount < 0 else amount, 0)
		return true
	restock_track(loadout, -1 if item >= 7 else item)
	var fight := _fight()
	if fight != null:
		fight.call("pouch_changed")
	return true


## Adds Laff, and Laff points to the limit, to the Toon being played. A battle keeps its own
## count of everyone's Laff, so it is told as well.
static func give_laff(loadout: ToonLoadout, amount: int, more: int) -> void:
	loadout.set_hp(loadout.hp + amount, loadout.max_hp + more)
	loadout.save()
	ToonNet.gain_laff(amount, loadout.hp, loadout.max_hp)
	var fight := _fight()
	if fight != null:
		fight.call("gain_laff", amount, loadout.hp, loadout.max_hp)


static func _fight() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return null
	return tree.current_scene.get_node_or_null("StreetFight")


static func _own_body() -> Node3D:
	var tree := Engine.get_main_loop() as SceneTree
	return _local_body(tree.root) if tree != null else null


static func _announce(menu: int, item: int) -> void:
	var social := ToonSocial.live()
	if social == null:
		return
	var body := _own_body()
	social.share_unite(menu, item, body.global_position if body != null else Vector3.ZERO)


static func _local_body(node: Node) -> Node3D:
	if node is Node3D and int(node.get_meta("av", 0)) == ToonRoster.avatar_id():
		return node as Node3D
	for child in node.get_children():
		var found := _local_body(child)
		if found != null:
			return found
	return null


const _SPARKLE := "res://assets/effects/fireworks/tt_t_efx_ext_particleSparkle.png"
const _GAG_ICONS: PackedStringArray = [
	"res://assets/gui/tutorial/gags/inventory_feather.png",
	"res://assets/gui/tutorial/gags/inventory_megaphone.png",
	"res://assets/gui/tutorial/gags/inventory_lipstick.png",
	"res://assets/gui/tutorial/gags/inventory_bamboo_cane.png",
	"res://assets/gui/tutorial/gags/inventory_pixiedust.png",
	"res://assets/gui/tutorial/gags/inventory_juggling_cubes.png",
	"res://assets/gui/tutorial/gags/inventory_ladder.png",
	"res://assets/gui/tutorial/gags/inventory_bannana_peel.png",
	"res://assets/gui/tutorial/gags/inventory_rake.png",
	"res://assets/gui/tutorial/gags/inventory_marbles.png",
	"res://assets/gui/tutorial/gags/inventory_quicksand_icon.png",
	"res://assets/gui/tutorial/gags/inventory_trapdoor.png",
	"res://assets/gui/tutorial/gags/inventory_tnt.png",
	"res://assets/gui/tutorial/gags/inventory_traintracks.png",
	"res://assets/gui/tutorial/gags/inventory_1dollarbill.png",
	"res://assets/gui/tutorial/gags/inventory_small_magnet.png",
	"res://assets/gui/tutorial/gags/inventory_5dollarbill.png",
	"res://assets/gui/tutorial/gags/inventory_big_magnet.png",
	"res://assets/gui/tutorial/gags/inventory_10dollarbill.png",
	"res://assets/gui/tutorial/gags/inventory_hypno_goggles.png",
	"res://assets/gui/tutorial/gags/inventory_screen.png",
	"res://assets/gui/tutorial/gags/inventory_bikehorn.png",
	"res://assets/gui/tutorial/gags/inventory_whistle.png",
	"res://assets/gui/tutorial/gags/inventory_bugle.png",
	"res://assets/gui/tutorial/gags/inventory_aoogah.png",
	"res://assets/gui/tutorial/gags/inventory_elephant.png",
	"res://assets/gui/tutorial/gags/inventory_fog_horn.png",
	"res://assets/gui/tutorial/gags/inventory_opera_singer.png",
	"res://assets/gui/tutorial/gags/inventory_tart.png",
	"res://assets/gui/tutorial/gags/inventory_fruit_pie_slice.png",
	"res://assets/gui/tutorial/gags/inventory_cream_pie_slice.png",
	"res://assets/gui/tutorial/gags/inventory_fruitpie.png",
	"res://assets/gui/tutorial/gags/inventory_creampie.png",
	"res://assets/gui/tutorial/gags/inventory_cake.png",
	"res://assets/gui/tutorial/gags/inventory_wedding.png",
	"res://assets/gui/tutorial/gags/inventory_squirt_flower.png",
	"res://assets/gui/tutorial/gags/inventory_glass_of_water.png",
	"res://assets/gui/tutorial/gags/inventory_water_gun.png",
	"res://assets/gui/tutorial/gags/inventory_seltzer_bottle.png",
	"res://assets/gui/tutorial/gags/inventory_firehose.png",
	"res://assets/gui/tutorial/gags/inventory_storm_cloud.png",
	"res://assets/gui/tutorial/gags/inventory_geyser.png",
	"res://assets/gui/tutorial/gags/inventory_flower_pot.png",
	"res://assets/gui/tutorial/gags/inventory_sandbag.png",
	"res://assets/gui/tutorial/gags/inventory_anvil.png",
	"res://assets/gui/tutorial/gags/inventory_weight.png",
	"res://assets/gui/tutorial/gags/inventory_safe_box.png",
	"res://assets/gui/tutorial/gags/inventory_piano.png",
	"res://assets/gui/tutorial/gags/inventory_ship.png",
]


static func _play_unite_fx(menu: int, item: int, body: Node3D) -> void:
	# ResistanceChat.doEffect. The burst lasts 3 seconds on the speaker, and
	# every toon within 30 units takes the phrase color for a moment.
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or body == null:
		return
	var tint := Color(1.0, 0.5, 1.0, 1.0)
	if menu == 1:
		tint = Color(0.0, 1.0, 0.0, 1.0)
	elif menu != 0:
		tint = Color(0.0, 0.0, 1.0, 1.0)
	_flash_near(body, tint)
	var host := Node3D.new()
	host.name = "UniteFx"
	body.add_child(host)
	if menu == 0:
		host.add_child(_burst(_SPARKLE, Color(1, 1, 1, 1), 80, 0.35))
	elif menu == 1:
		var colors: Array[Color] = [Color(1, 1, 0), Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1), Color(1, 0, 1)]
		for color in colors:
			var beans := _burst("", color, 20, 0.18)
			beans.draw_pass_1 = _bean_mesh(color)
			host.add_child(beans)
	else:
		for icon in _restock_icons(item):
			host.add_child(_burst(icon, Color.WHITE, 16, 0.5))
	tree.create_timer(3.2).timeout.connect(func() -> void:
		if is_instance_valid(host):
			host.queue_free()
	)


static func _burst(texture_path: String, tint: Color, amount: int, size: float) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = 3.0
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.local_coords = true
	particles.visibility_aabb = AABB(Vector3(-16, -8, -16), Vector3(32, 24, 32))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 2.0
	process.direction = Vector3(0, 1, 0)
	process.spread = 180.0
	process.initial_velocity_min = 12.0
	process.initial_velocity_max = 20.0
	process.gravity = Vector3(0, -6.0, 0)
	process.scale_min = size * 0.7
	process.scale_max = size
	process.color = tint
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_color = tint
	if texture_path != "" and ResourceLoader.exists(texture_path):
		mat.albedo_texture = load(texture_path)
	quad.material = mat
	particles.draw_pass_1 = quad
	particles.emitting = true
	return particles


static func _bean_mesh(color: Color) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 0.7
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	return mesh


static func _restock_icons(item: int) -> PackedStringArray:
	var icons := PackedStringArray()
	if item < 7:
		for level in 6:
			var index := item * 7 + level
			if index >= 0 and index < _GAG_ICONS.size():
				icons.append(_GAG_ICONS[index])
		return icons
	var tracks: Array[int] = [0, 1, 2, 3, 4, 5, 6]
	tracks.shuffle()
	for index in 6:
		var level := randi() % 6
		var slot := tracks[index] * 7 + level
		if slot >= 0 and slot < _GAG_ICONS.size():
			icons.append(_GAG_ICONS[slot])
	return icons


static func _flash_near(origin: Node3D, tint: Color) -> void:
	var tree := origin.get_tree()
	if tree == null:
		return
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(tint, 0.0)
	var painted: Array[MeshInstance3D] = []
	for node in tree.root.find_children("*", "ToonActor", true, false):
		if not (node is Node3D):
			continue
		var actor := node as Node3D
		# Only players are helped, so shopkeepers and other characters keep their color.
		if int(actor.get_meta("av", 0)) <= 0:
			continue
		if actor.global_position.distance_to(origin.global_position) > 30.0:
			continue
		_overlay(actor, mat, painted)
	var fade := tree.create_tween()
	fade.tween_interval(0.2)
	fade.tween_property(mat, "albedo_color:a", 0.6, 0.3)
	fade.tween_property(mat, "albedo_color:a", 0.0, 0.3)
	fade.tween_callback(func() -> void:
		for mesh in painted:
			if is_instance_valid(mesh):
				mesh.material_overlay = null
	)


static func _overlay(node: Node, mat: Material, painted: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		mesh.material_overlay = mat
		painted.append(mesh)
	for child in node.get_children():
		_overlay(child, mat, painted)


static func _apply_summon(card: Dictionary) -> String:
	var dept := clampi(int(card.get("dept", 0)), 0, 3)
	var cog_type := clampi(int(card.get("type", 0)), 0, 7)
	var code := String((_CODES[dept] as Array)[cog_type])
	var kind := String(card.get("kind", "single"))
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return "Stand on a street to use this summon."
	if kind == "invasion":
		# doCogInvasion works anywhere in the district, not only on a street.
		var cog: Dictionary = load(_SUITS).match_cog(CogCatalog.cog_rows(), code)
		if cog.is_empty():
			return "This cog does not exist!"
		return String(load(_HOLIDAYS).begin_invasion(cog, 1000, false))
	var suits := tree.root.find_child("StreetSuits", true, false)
	if suits == null or not suits.has_method("summon_named"):
		return "Stand on a street to use this summon."
	var near := Vector3.ZERO
	var body := _own_body()
	if body != null:
		near = body.global_position
	if kind == "building":
		var district := int(suits.get("district_id"))
		var slug := String(suits.get("street_slug"))
		# findClosestDoor. The nearest shop goes, however many buildings the street has.
		var shops := tree.root.find_child("StreetBuildings", true, false)
		var plan: Dictionary = shops.call("shop_near", near, _DEPT_LETTER[dept], cog_type + 1) if shops != null else {}
		if plan.is_empty():
			return "This street has no open shop for a Cog building."
		load(_NET).ask_building(district, slug, "take", plan)
		return "A Cog building is taking over a shop on this street."
	return String(suits.call("summon_named", code, -1, near))


static func _phrase_label(menu: int, item: int) -> String:
	if menu == 0:
		var amount := int(_TOONUP[clampi(item, 0, _TOONUP.size() - 1)])
		var word := "Max" if amount < 0 else str(amount)
		return "%s Toon-up" % word
	if menu == 1:
		return "%s jellybeans" % int(_MONEY[clampi(item, 0, _MONEY.size() - 1)])
	var tracks: PackedStringArray = ["Heal", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop", "All"]
	return "Gag-up %s" % tracks[clampi(item, 0, tracks.size() - 1)]


static func _unite_label(menu: int, item: int) -> String:
	if menu == 0:
		var amount := int(_TOONUP[clampi(item, 0, _TOONUP.size() - 1)])
		if amount < 0:
			return "Max Toon-up"
		return "%d Toon-up" % amount
	if menu == 1:
		return "%d jellybeans" % int(_MONEY[clampi(item, 0, _MONEY.size() - 1)])
	if item >= 7:
		return "Gag-up All"
	return "Gag-up %s" % _TRACKS[clampi(item, 0, 6)]


static func _roll_sos(rentals: int = 0, gift: int = 0) -> Dictionary:
	# A full party of rental suits draws only 3-star cards. One to three
	# rentals stop at 4 stars. No rentals draw 3 through 5.
	var high := 5
	if rentals >= 4:
		high = 3
	elif rentals >= 1:
		high = 4
	return _roll_band(3, high, gift)


static func _roll_kind() -> String:
	var roll := randi() % 100
	if roll >= 97:
		return "invasion"
	if roll >= 70:
		return "building"
	return "single"


static func _has_summon(dept: int, cog_type: int, kind: String) -> bool:
	return _count_of(_read().get("summons", []), {"dept": dept, "type": cog_type, "kind": kind}) > 0


static func _choose_summon(pref_dept: int, cog_type: int, pref_kind: String) -> Dictionary:
	var kinds: PackedStringArray = ["single", "building", "invasion"]
	if not _has_summon(pref_dept, cog_type, pref_kind):
		return {"dept": pref_dept, "type": cog_type, "kind": pref_kind}
	for kind in kinds:
		if not _has_summon(pref_dept, cog_type, kind):
			return {"dept": pref_dept, "type": cog_type, "kind": kind}
	for dept in 4:
		if not _has_summon(dept, cog_type, pref_kind):
			return {"dept": dept, "type": cog_type, "kind": pref_kind}
		for kind in kinds:
			if not _has_summon(dept, cog_type, kind):
				return {"dept": dept, "type": cog_type, "kind": kind}
	for _try in 5:
		var dept := randi() % 4
		var level := randi() % 8
		var kind := _roll_kind()
		if not _has_summon(dept, level, kind):
			return {"dept": dept, "type": level, "kind": kind}
	for kind in kinds:
		for level in 8:
			for dept in 4:
				if not _has_summon(dept, level, kind):
					return {"dept": dept, "type": level, "kind": kind}
	# The toon has one of each, so any with room gets another.
	var room: Array[Dictionary] = [{"dept": pref_dept, "type": cog_type, "kind": pref_kind}]
	var held: Array = _read().get("summons", [])
	if _count_of(held, room[0]) < CAP:
		return room[0]
	room.clear()
	for row: Dictionary in summon_rows():
		if int(row["charges"]) < CAP:
			room.append({"dept": row["dept"], "type": row["type"], "kind": row["kind"]})
	return {} if room.is_empty() else room.pick_random() as Dictionary


static func _roll_band(low: int, high: int, gift: int = 0) -> Dictionary:
	_load_catalog()
	if _catalog.is_empty():
		return {}
	var stars: Array = []
	for item in _catalog:
		if not (item is Dictionary):
			continue
		var rarity := int((item as Dictionary).get("rarity", 0))
		if rarity >= low and rarity <= high:
			stars.append(item)
	if stars.is_empty():
		return {}
	var picked: Dictionary = stars[_dice(gift).randi() % stars.size()]
	return picked.duplicate(true)


static func _load_catalog() -> void:
	if not _catalog.is_empty():
		return
	if not FileAccess.file_exists(_SOS_FILE):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_SOS_FILE))
	if parsed is Array:
		_catalog = parsed


## What this Toon holds. Without an avatar id it is the Toon being played.
static func _read(av_id: int = 0) -> Dictionary:
	var owner := av_id if av_id > 0 else ToonRoster.avatar_id()
	if owner <= 0:
		return _nothing()
	var toons := _all_toons()
	var key := str(owner)
	if not (toons.get(key) is Dictionary):
		toons[key] = _nothing()
	return toons[key]


static func _write(record: Dictionary, av_id: int = 0) -> void:
	var owner := av_id if av_id > 0 else ToonRoster.avatar_id()
	if owner <= 0:
		return
	_all_toons()[str(owner)] = record
	_store_all()


static func _nothing() -> Dictionary:
	return {"sos": [], "unites": [], "summons": [], "pink": 0, "sprockets": 0}


## Every Toon's rewards by avatar id. The battle menu asks for these every frame, so
## what was read is kept for a second.
static func _all_toons() -> Dictionary:
	var now := Time.get_ticks_msec()
	if _kept.is_empty() or now - _kept_at >= 1000:
		_kept_at = now
		_kept = {"toons": {}}
		if _SAFE.has(_PATH):
			var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH))
			if parsed is Dictionary:
				_kept = parsed
	# The old file was one set for every Toon. It goes to whoever is playing.
	if not (_kept.get("toons") is Dictionary):
		var owner := ToonRoster.avatar_id()
		if owner <= 0:
			return {}
		_kept = {"toons": {str(owner): _kept}}
		_store_all()
	return _kept["toons"]


static func _store_all() -> void:
	_kept_at = Time.get_ticks_msec()
	_SAFE.write(_PATH, JSON.stringify(_kept))


## A deleted or replaced Toon takes their rewards with them.
static func reset_slot(index: int) -> void:
	var style := ToonRoster.get_slot(index)
	if style == null or style.av_id <= 0:
		return
	if _all_toons().erase(str(style.av_id)):
		_store_all()
