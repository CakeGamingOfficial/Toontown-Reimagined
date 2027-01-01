extends RefCounted

## The surprises hidden in Toontown's shops. Each one waits for a Toon to say the right thing
## from the SpeedChat menu while the right shopkeeper is there, the way the original's managers
## for Polar Place, the Resistance, Green Bean Jeans, trick-or-treating and caroling did.

const _CHEESY := preload("res://scenes/toons/cheesy.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")

const _PAULA := 3306
const _WILLOW := 9228
const _EUGENE := 5312
const _SALUTE := 15
const _HOUR := 60
const _BRRRGH := 3000

const _TRICK_OR_TREAT := 13
const _CAROLING := 57
## The shopkeepers to visit in each holiday hunt, one in every playground of the original. The
## shops are All Fun and Games, Rudderly Ridiculous, Rake It Inn, Ursatz for Kool Katz,
## Snowplace Like Home and Relax to the Max, and for the carols Joy Buzzers to the World, Gifts
## With a Porpoise, Pine Needle Crafts, Shave and a Haircut for a Song, Snowman's Land and
## Talking In Your Sleep.
const _HUNTS: Dictionary = {
	_TRICK_OR_TREAT: [2125, 1331, 5122, 4308, 3212, 9106],
	_CAROLING: [2130, 1213, 5128, 4115, 3304, 9228],
}
const _PRIZE: Dictionary = {_TRICK_OR_TREAT: _CHEESY.PUMPKIN, _CAROLING: _CHEESY.SNOWMAN}
const _TREAT := 100
## The same song twice in a row counts once.
const _REST := 15000
static var _heard_at := -_REST
## The black fur nobody can pick when they make a Toon.
const BLACK := 26


## Something the player picked from the SpeedChat menu.
static func hear(toon: Node, tasks: ToonTasks, text: String) -> void:
	var said := text.replace("\n", " ")
	var secret := _secret(said)
	if secret == "" or tasks == null:
		return
	var here := _shopkeepers(toon.get_tree().current_scene)
	match secret:
		"howdy":
			if here.has(_PAULA) and _wear(tasks, _CHEESY.BIG_WHITE, _HOUR, _BRRRGH):
				_tell(toon, ["Paula Behr: Welcome to Polar Place!", "Paula Behr: Try this on for size.", "Paula Behr: Your new look will only work in The Brrrgh."])
		"help":
			if here.has(_WILLOW) and not _CLOSET.owns({"kind": "emote", "id": _SALUTE}):
				_CLOSET.buy(ToonRoster.selected_style(), {"kind": "emote", "id": _SALUTE})
				var chat := _chat(toon)
				if chat != null:
					chat.call("apply_catalog")
				_tell(toon, ["Whispering Willow: Welcome to the Resistance!", "Whispering Willow: Use your new emote to identify yourself to other members.", "Whispering Willow: Good luck!"])
		"green":
			if here.has(_EUGENE) and _wear(tasks, _CHEESY.GREEN, _HOUR, 0):
				_tell(toon, ["Eugene: You look Toontastic in green!"])
		"treat":
			_hunt(toon, tasks, _TRICK_OR_TREAT, here)
		"carol":
			_hunt(toon, tasks, _CAROLING, here)


static func _secret(said: String) -> String:
	if said == "Howdy!":
		return "howdy"
	if said == "Would you like some help?":
		return "help"
	if said == "It's easy to be green!":
		return "green"
	if said == "Trick or Treat!" and _HOLIDAYS.running(_TRICK_OR_TREAT):
		return "treat"
	if said.ends_with(" Happy Winter Holiday!") and _HOLIDAYS.running(_CAROLING):
		return "carol"
	return ""


## Nobody is home while the Cogs have the building, so there is nothing to find then either.
static func _shopkeepers(scene: Node) -> Array[int]:
	var found: Array[int] = []
	if scene == null or not scene.scene_file_path.begins_with("res://scenes/interiors/"):
		return found
	for node in scene.find_children("*", "StaticBody3D", true, false):
		if node.has_meta("npc_id"):
			found.append(int(node.get_meta("npc_id")))
	return found


## Saying it again starts the time over, and never adds to it. False when there is nothing new.
static func _wear(tasks: ToonTasks, id: int, minutes: int, hood: int) -> bool:
	if tasks.effect_now() == id:
		if tasks.effect_left() > minutes * 60 - 30:
			return false
		tasks.effect = {}
	tasks.give_effect(id, minutes, hood)
	return true


static func _hunt(toon: Node, tasks: ToonTasks, holiday: int, here: Array[int]) -> void:
	var spots: Array = _HUNTS[holiday]
	var spot := 0
	for npc_id in here:
		if spots.has(npc_id):
			spot = npc_id
	var now := Time.get_ticks_msec()
	if spot == 0 or now - _heard_at < _REST:
		return
	_heard_at = now
	var ends := _HOLIDAYS.end_of(holiday)
	var year := int(Time.get_datetime_dict_from_unix_time(int(ends)).get("year", 0))
	var hunts: Dictionary = tasks.line.get("hunts", {})
	var hunt: Dictionary = hunts.get(str(holiday), {})
	# Every year it starts over.
	if int(hunt.get("year", 0)) != year:
		hunt = {"year": year, "found": []}
	# Saves bring numbers back with a fraction.
	var found: Array = (hunt["found"] as Array).map(func(item: Variant) -> int: return int(item))
	var fresh := not found.has(spot)
	var lines: Array[String] = []
	if fresh:
		found.append(spot)
		hunt["found"] = found
		hunts[str(holiday)] = hunt
		tasks.line["hunts"] = hunts
		tasks.save()
		var paid := _BEANS.earn(_TREAT)
		var what := "You found a treat!" if holiday == _TRICK_OR_TREAT else "What a lovely carol!"
		lines.append("%s %s That's %d of %d shops." % [what, "Here are %d jellybeans!" % paid if paid > 0 else "You have no room for more jellybeans, though.", found.size(), spots.size()])
	else:
		lines.append("You have already found this treat!" if holiday == _TRICK_OR_TREAT else "You have already been caroling here!")
	# All of them together turn a Toon's head, and coming back puts it on again.
	if found.size() >= spots.size():
		var id := int(_PRIZE[holiday])
		if tasks.effect_now() != id:
			tasks.give_effect(id, clampi(ceili((ends - _HOLIDAYS.local_now()) / 60.0), 1, 30 * 24 * 60))
			lines.append("You found them all! Enjoy your %s until the holiday is over!" % ("pumpkin head" if holiday == _TRICK_OR_TREAT else "snowman head"))
	_tell(toon, lines)


static func _chat(toon: Node) -> Node:
	return toon.call("_hud").get_node_or_null("SpeedChat") as Node


static func _tell(toon: Node, lines: Array[String]) -> void:
	var chat := _chat(toon)
	if chat == null:
		return
	for line in lines:
		chat.call("alert", line)


## The black cat. On the right days, a cat who says "Toontastic!" in the Toontorial turns black
## for good. True when it happened, and then style is the new look.
static func black_cat(style: ToonStyle, text: String) -> bool:
	if text != "Toontastic!" or style == null or style.species() != "c" or style.head_color == BLACK:
		return false
	if not _HOLIDAYS.running(9) and not _friday_13(ToonNet.clock()):
		return false
	for part: String in ["head", "arm", "leg"]:
		if style.has_meta(part + "_hex"):
			style.remove_meta(part + "_hex")
	style.head_color = BLACK
	style.arm_color = BLACK
	style.leg_color = BLACK
	ToonRoster.update_slot(ToonRoster.selected_index(), style)
	return true


static func _friday_13(day: Dictionary) -> bool:
	return int(day.get("day", 0)) == 13 and int(day.get("weekday", 0)) == Time.WEEKDAY_FRIDAY
