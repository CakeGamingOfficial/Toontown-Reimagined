class_name BoardingParty
extends Node

## DistributedBoardingParty for the Cog HQ elevators. The district keeps the
## groups. A leader invites toons in the same area, picks a car, and Go or a
## walk up to that car boards everybody together.

const _CANNOT_LEAVE := "You cannot leave this area because you are part of a Boarding Group."
const _ONLY_LEADER := "Only your group leader can\n decide when to board."
const _GROUP := [
	"Let's form a Boarding Group.",
	"Join my Boarding Group.",
	"Can you invite me to your Boarding Group?",
	"I'm already in a Boarding Group.",
	"Leave your Boarding Group.",
]
const _READY := [
	"We are boarding now.",
	"Where are we going?",
	"Are we ready?",
	"Let's Go!",
	"Don't leave this area or you will leave the Boarding Group.",
]

## The laff each place is made for only warns a Toon. Nobody is turned away for it. The
## boss lobbies take eight. One party per area.
const _ZONES := {
	"sellbot_factory_exterior.tscn": {
		"max": 4, "seats": 4, "kind": "factory", "promo": -1,
		"ride": "sellbot_factory.tscn",
		"names": ["Oil Factory", "Gear Factory", "Wire Factory", "Body Factory"],
		"laff": [0, 30, 40, 80],
		"lets": ["Let's go to the Oil Factory.", "Let's go to the Gear Factory.", "Let's go to the Wire Factory.", "Let's go to the Body Factory."],
		"going": ["We're going to the Oil Factory.", "We're going to the Gear Factory.", "We're going to the Wire Factory.", "We're going to the Body Factory."],
	},
	"sellbot_lobby.tscn": {
		"max": 8, "seats": 8, "kind": "boss", "promo": 3,
		"ride": "sellbot_vp.tscn",
		"names": ["Senior V.P. Battle"],
		"laff": [0],
		"lets": ["Let's go to the Senior V.P Battle."],
		"going": ["We're going to the Senior V.P Battle."],
	},
	"cashbot_trainyard.tscn": {
		"max": 4, "seats": 4, "kind": "mint", "promo": -1,
		"ride": "cashbot_mint.tscn",
		"names": ["Coin Mint", "Dollar Mint", "Bullion Mint", "Gemstone Mint"],
		"laff": [60, 65, 70, 90],
		"lets": ["Let's go to the Coin Mint.", "Let's go to the Dollar Mint.", "Let's go to the Bullion Mint.", "Let's go to the Gemstone Mint."],
		"going": ["We're going to the Coin Mint.", "We're going to the Dollar Mint.", "We're going to the Bullion Mint.", "We're going to the Gemstone Mint."],
	},
	"cashbot_lobby.tscn": {
		"max": 8, "seats": 8, "kind": "boss", "promo": 2,
		"ride": "cashbot_cfo.tscn",
		"names": ["C.F.O. Battle"],
		"laff": [0],
		"lets": ["Let's go to the C.F.O. Battle."],
		"going": ["We're going to the C.F.O. Battle."],
	},
	"lawbot_da_lobby.tscn": {
		"max": 4, "seats": 4, "kind": "office", "promo": -1,
		"ride": "lawbot_office.tscn",
		"names": ["Lawbot A Office", "Lawbot B Office", "Lawbot C Office", "Lawbot D Office"],
		"laff": [80, 85, 90, 105],
		"lets": ["Let's go to the Lawbot A Office.", "Let's go to the Lawbot B Office.", "Let's go to the Lawbot C Office.", "Let's go to the Lawbot D Office."],
		"going": ["We're going to the Lawbot A Office.", "We're going to the Lawbot B Office.", "We're going to the Lawbot C Office.", "We're going to the Lawbot D Office."],
	},
	"lawbot_lobby.tscn": {
		"max": 8, "seats": 8, "kind": "boss", "promo": 1,
		"ride": "lawbot_cj.tscn",
		"names": ["Chief Justice Battle"],
		"laff": [0],
		"lets": ["Let's go to the Chief Justice Battle."],
		"going": ["We're going to the Chief Justice Battle."],
	},
	"bossbot_country_club.tscn": {
		"max": 4, "seats": 4, "kind": "course", "promo": -1,
		"ride": "bossbot_course.tscn",
		"names": ["Front Two", "Middle Four", "Back Eight", "Side Six"],
		"laff": [100, 102, 115, 104],
		"lets": ["Let's go to the Front Two.", "Let's go to the Middle Four.", "Let's go to the Back Eight.", "Let's go to Side Six."],
		"going": ["We're going to the Front Two.", "We're going to the Middle Four.", "We're going to the Back Eight.", "We're going to Side Six."],
	},
	"protobot_yard.tscn": {
		"max": 4, "seats": 4, "kind": "blueprint", "promo": -1,
		"ride": ["protobot_blueprint.tscn", "protobot_works.tscn", "protobot_chamber.tscn", "protobot_concept.tscn"],
		"names": ["Blueprint Hall", "Prototype Works", "Test Chamber", "Concept Lab"],
		"laff": [111, 116, 130, 106],
		"lets": ["Let's go to Blueprint Hall.", "Let's go to Prototype Works.", "Let's go to the Test Chamber.", "Let's go to the Concept Lab."],
		"going": ["We're going to Blueprint Hall.", "We're going to Prototype Works.", "We're going to the Test Chamber.", "We're going to the Concept Lab."],
	},
	"bossbot_lobby.tscn": {
		"max": 8, "seats": 8, "kind": "boss", "promo": 0,
		"ride": "bossbot_ceo.tscn",
		"names": ["C.E.O. Battle"],
		"laff": [0],
		"lets": ["Let's go to the C.E.O. Battle."],
		"going": ["We're going to the C.E.O. Battle."],
	},
	"protobot_lobby.tscn": {
		"max": 8, "seats": 8, "kind": "boss", "promo": 4,
		"ride": "protobot_crd.tscn",
		"story": true,
		"names": ["C.R.D. Battle"],
		"laff": [0],
		"lets": ["Let's go to the C.R.D. Battle."],
		"going": ["We're going to the C.R.D. Battle."],
		"refuse": "You cannot board this elevator until you have a finished Protobot disguise and all the schematics for your next promotion.",
		"short": "schematics",
	},
}

## A mini-boss's street, or the hall he is over, is an area of its own. Its group is started at his
## door, anybody there can join it, and its leader picks Standard or Hard Mode. See _boss_zone.
const MINI_BOSS := "miniboss"
## A Cog Stronghold's group comes together at its door in the same way, but it has no Hard Mode.
const STRONGHOLD := "stronghold"
const _DEEP := preload("res://scenes/cog_nation/deep_offices.gd")
const _BOSSES := preload("res://scenes/buildings/boss_places.gd")

const _TOO_SOON := "The Director is not seeing anybody yet. Finish the ToonTasks in Funny Farm first."
## A toon that could not board this long after GO is left where it is.
const _PULL_LASTS := 6.0
## Everyone is walking into the car by now, so a leader who is free has hopped off.
const _PULL_SETTLES := 4.0

var _groups: Array = []
var _notes: Array = []
var _next_note := 1
var _next_pull := 1
var _wait := 0.0


static func live() -> BoardingParty:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("StreetTraffic/BoardingParty") as BoardingParty


static func request(action: String, payload: Dictionary) -> void:
	if action == "invite" or action == "start":
		payload["hard"] = ToonTasks.for_selected().hard_on()
	ToonNet.boarding_act(action, payload)


static func scene_file() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return ""
	return tree.current_scene.scene_file_path.get_file()


static func zone_info(file: String = "") -> Dictionary:
	var key := file if file != "" else scene_file()
	var found: Variant = _ZONES.get(key, {})
	if found is Dictionary and not (found as Dictionary).is_empty():
		return found
	return _boss_zone(key)


## True for the areas where a group is started at a door.
static func by_door(info: Dictionary) -> bool:
	return String(info.get("kind", "")) in [MINI_BOSS, STRONGHOLD]


static func _boss_zone(file: String) -> Dictionary:
	if _DEEP.has(file.get_basename()):
		var key_boss: Dictionary = _BOSSES.PLACES.get(near_boss, {})
		if String(key_boss.get("slug", "-")) == file.get_basename():
			var who := String((key_boss["boss"] as Dictionary)["name"])
			return {
				"max": 4, "seats": 4, "kind": STRONGHOLD, "promo": -1, "ride": "", "boss": STRONGHOLD, "names": [who], "laff": [0],
				"lets": ["Let's go fight %s." % who], "going": ["We're going to fight %s." % who],
			}
		return {
			"max": 4, "seats": 4, "kind": STRONGHOLD, "promo": -1, "ride": "", "boss": STRONGHOLD, "names": ["a Cog Stronghold"], "laff": [0],
			"lets": ["Let's take on a Cog Stronghold."], "going": ["We're going into a Cog Stronghold."],
		}
	for id: String in _BOSSES.PLACES:
		if String(_BOSSES.PLACES[id]["slug"]) == file.get_basename() and file != "":
			var boss := String((_BOSSES.PLACES[id]["boss"] as Dictionary)["name"])
			return {
				"max": 4, "seats": 4, "kind": MINI_BOSS, "promo": -1, "ride": "", "boss": id, "names": [boss], "laff": [0],
				"lets": ["Let's go fight %s." % boss], "going": ["We're going to fight %s." % boss],
			}
	return {}


## The area a Toon can start a group in right now. On a street that is only by the mini-boss's door.
static func zone_here() -> Dictionary:
	var info := zone_info()
	if by_door(info) and near_boss == "" and my_group().is_empty():
		return {}
	return info


## The mini-boss whose door or elevator this Toon is beside. boarding_group.gd looks for it.
static var near_boss := ""


## A group somebody started at this door that still has room.
static func open_group() -> Dictionary:
	for item: Variant in snapshot().get("groups", []):
		if item is Dictionary and bool((item as Dictionary).get("open", false)) and String((item as Dictionary)["zone"]) == scene_file() and _members(item).size() < int(zone_info().get("max", 4)):
			return item
	return {}


static func phrases() -> Dictionary:
	var info := zone_here()
	if info.is_empty():
		return {}
	return {
		"group": _GROUP,
		"ready": _READY,
		"lets": info.get("lets", []),
		"going": info.get("going", []),
	}


## Low laff or no gags is brought up before a Toon starts a group or joins one.
static func ready_to_group(joining: bool) -> bool:
	var scene := (Engine.get_main_loop() as SceneTree).current_scene
	var toon := scene.get_node_or_null("PlaygroundToon") if scene != null else null
	return toon == null or bool(await toon.call("confirm_group", joining))


static func snapshot() -> Dictionary:
	return ToonNet.latest("boarding:%d" % ToonNet.district_id())


static func my_group() -> Dictionary:
	var me := ToonNet.peer_id()
	for item in snapshot().get("groups", []):
		if item is Dictionary and _involved(item, me):
			return item
	return {}


static func has_active_group() -> bool:
	var group := my_group()
	if group.is_empty():
		return false
	return _members(group).size() > 1 and _members(group).has(ToonNet.peer_id())


## The same, or one this Toon just started and nobody else is in yet.
static func in_group() -> bool:
	return has_active_group() or (bool(my_group().get("open", false)) and _members(my_group()).has(ToonNet.peer_id()))


static func leading() -> bool:
	var group := my_group()
	return not group.is_empty() and int(group.get("leader", -1)) == ToonNet.peer_id()


static func waiting_on_leader() -> bool:
	var group := my_group()
	if group.is_empty():
		return false
	var leader := int(group.get("leader", -1))
	if leader == ToonNet.peer_id():
		return false
	return _members(group).has(ToonNet.peer_id()) or _ids(group, "invites").has(ToonNet.peer_id())


static func dest_name(group: Dictionary) -> String:
	var info := zone_info(String(group.get("zone", "")))
	var names: Array = info.get("names", [])
	var index := clampi(int(group.get("dest", 0)), 0, maxi(names.size() - 1, 0))
	if index < 0 or index >= names.size():
		return ""
	return String(names[index])


static func allow_scene(path: String) -> bool:
	if not has_active_group():
		return true
	var info := zone_info(String(my_group().get("zone", "")))
	# A street is not closed off like a Cog HQ. Whoever walks away leaves the group.
	if by_door(info):
		return true
	var ride: Variant = info.get("ride", "")
	return (ride as Array).has(path.get_file()) if ride is Array else path.get_file() == String(ride)


static func warn_leave() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var toon := tree.current_scene.get_node_or_null("PlaygroundToon")
	if toon != null and toon.has_method("show_popup"):
		toon.call("show_popup", _CANNOT_LEAVE)


static func leader_line() -> String:
	return _ONLY_LEADER


## 1 means the toon may board. 0 means a rejection was already shown.
## -1 means this call showed it.
static func gate(toon: Node, file: String, _the_dest: int, told: bool) -> int:
	if toon == null:
		return 0
	if waiting_on_leader():
		if not told and toon.has_method("show_popup"):
			toon.call("show_popup", _ONLY_LEADER)
		return -1 if not told else 0
	if zone_info(file).has("story") and _story_waits():
		if not told and toon.has_method("show_popup"):
			toon.call("show_popup", _TOO_SOON)
		return -1 if not told else 0
	var promo := int(zone_info(file).get("promo", -1))
	if promo >= 0 and not DisguisePage.ready_for_promotion(promo):
		if not told and toon.has_method("show_popup"):
			toon.call("show_popup", String(zone_info(file).get("refuse", "You cannot board this elevator until you have earned a promotion.")))
		return -1 if not told else 0
	return 1


static func _story_waits() -> bool:
	var tasks := ToonTasks.live()
	return tasks != null and tasks.crd_waits()


## Whether a member of a group may see a boss who waits for the end of the main story.
func _story_done(card: Dictionary) -> bool:
	return not bool(card.get("story_waits", false))


## What to ask before going somewhere made for more laff than this Toon has when full.
## The leader of a group hears about everyone in it.
static func warnings(dest: int, max_hp: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var need := need_laff(scene_file(), dest)
	if max_hp < need:
		lines.append("This place is made for Toons with %d laff. You have %d." % [need, max_hp])
	if leading():
		for item: Variant in _members(my_group()):
			var peer := int(item)
			var card := ToonNet.latest("toon:%d" % peer)
			if peer != ToonNet.peer_id() and card.has("max_hp") and int(card["max_hp"]) < need:
				lines.append("%s only has %d laff. This place is made for %d." % [String(card.get("name", "A friend")), int(card["max_hp"]), need])
	return lines


static func need_laff(file: String, dest: int) -> int:
	var laff: Array = zone_info(file).get("laff", [])
	if dest < 0 or dest >= laff.size():
		return 0
	return int(laff[dest])


static func approach(toon: Node, seat: Vector3) -> Vector3:
	if toon == null or not toon.has_method("battle_point"):
		return seat
	var here: Vector3 = toon.call("battle_point")
	if here.distance_to(seat) <= 25.0:
		return here
	var flat := here - seat
	flat.y = 0.0
	if flat.length_squared() < 0.01:
		flat = Vector3(0.0, 0.0, 1.0)
	var outside := seat + flat.normalized() * 4.0
	outside.y = here.y
	if toon.has_method("visit_friend"):
		toon.call("visit_friend", outside, 0.0)
	return outside


static func take_pull(seen: int) -> Dictionary:
	var group := my_group()
	if group.is_empty() or String(group.get("zone", "")) != scene_file():
		return {}
	var pull: Variant = group.get("pull", {})
	if not (pull is Dictionary) or (pull as Dictionary).is_empty():
		return {}
	var order: Dictionary = pull
	var token := int(order.get("token", 0))
	if token == 0 or token == seen:
		return {}
	var late := ToonNet.now() - float(order.get("at", 0.0))
	if late < 0.0 or late > _PULL_LASTS:
		return {}
	if not _members(group).has(ToonNet.peer_id()):
		return {}
	# A sad toon is not pulled into a Cog fight with the group.
	# The laff meter's own copy, because the saved one can be behind it.
	var loadout := ToonLoadout.in_play()
	if loadout != null and loadout.hp < 1:
		return {}
	var toon := (Engine.get_main_loop() as SceneTree).current_scene.get_node_or_null("PlaygroundToon")
	if toon != null and toon.has_method("held_for_battle") and bool(toon.call("held_for_battle")):
		return {}
	return order


func _process(delta: float) -> void:
	if not ToonNet.is_authority():
		return
	_wait -= delta
	_dispatch_pulls()
	if _wait > 0.0:
		return
	_wait = 0.4
	_drop_leavers()
	_free_go()


func act_from(sender: int, action: String, payload: Dictionary) -> void:
	if not ToonNet.is_authority() or sender < 0:
		return
	var card := _card(sender)
	var zone := _file_of(card)
	match action:
		"invite":
			_invite(sender, int(payload.get("who", -1)), zone, bool(payload.get("hard", false)))
		"start":
			_start(sender, zone, bool(payload.get("hard", false)))
		"join":
			_join(sender, int(payload.get("leader", -1)), zone)
		"mode":
			var group := _group_of(sender)
			if int(group.get("leader", -1)) == sender and (group.get("pull", {}) as Dictionary).is_empty():
				group["hard"] = bool(payload.get("on", false))
		"cancel":
			_cancel(sender, int(payload.get("who", -1)))
		"accept":
			_accept(sender, int(payload.get("leader", -1)))
		"reject":
			_reject(sender, int(payload.get("leader", -1)))
		"kick":
			_kick(sender, int(payload.get("who", -1)))
		"leave":
			_leave(sender)
		"dest":
			_dest(sender, int(payload.get("index", 0)))
		"go":
			_go(sender)
		"board":
			_board(sender, int(payload.get("dest", 0)))
	_publish(int(card.get("district", ToonNet.district_id())))


func drop(peer: int) -> void:
	if not ToonNet.is_authority() or peer < 0:
		return
	var group := _group_of(peer)
	if group.is_empty():
		return
	_remove(group, peer, false)
	_publish(int(group.get("district", ToonNet.district_id())))


func _start(sender: int, zone: String, hard: bool) -> void:
	if not by_door(zone_info(zone)) or not _group_of(sender).is_empty():
		return
	var group := _fresh(sender, zone, int(_card(sender).get("district", ToonNet.district_id())))
	group["open"] = true
	group["hard"] = hard
	_groups.append(group)


## Straight into a group that was started at a mini-boss's door. Nobody has to be asked.
func _join(sender: int, leader: int, zone: String) -> void:
	var group := _find_leader(leader)
	if not _group_of(sender).is_empty():
		return
	if not bool(group.get("open", false)) or String(group.get("zone", "")) != zone or int(group.get("district", 0)) != int(_card(sender).get("district", -1)):
		_tell(sender, "That Boarding Group is gone.")
		return
	if _members(group).size() >= int(zone_info(zone).get("max", 4)):
		_tell(sender, "That Boarding Group is already full.")
		return
	if _ids(group, "kicked").has(sender):
		_tell(sender, "You have been removed from the Boarding Group.")
		return
	for member in _members(group):
		_tell(int(member), "%s has joined the Boarding Group." % _name(sender))
	var members := _members(group)
	members.append(sender)
	group["members"] = members


## The leader of the Boarding Group a Toon is in, or -1.
func leader_of(peer: int) -> int:
	var group := _group_of(peer)
	return int(group.get("leader", -1)) if _members(group).has(peer) else -1


## 1 when that group is set to Hard Mode, 0 for standard, and -1 without a mini-boss group.
func mode_of(peer: int) -> int:
	var group := _group_of(peer)
	if not _members(group).has(peer) or String(zone_info(String(group.get("zone", ""))).get("kind", "")) != MINI_BOSS:
		return -1
	return int(bool(group.get("hard", false)))


func _invite(sender: int, invitee: int, zone: String, hard := false) -> void:
	var info := zone_info(zone)
	if info.is_empty() or invitee < 0 or invitee == sender:
		return
	var theirs := _card(invitee)
	if _file_of(theirs) != zone:
		_tell(sender, "%s is not in this area." % _name(invitee))
		return
	if bool(theirs.get("held", false)):
		_tell(sender, "%s is currently busy; try again later." % _name(invitee))
		_tell(invitee, "%s tried to invite you to their Boarding Group." % _name(sender))
		return
	var other := _group_of(invitee)
	if not other.is_empty() and int(other.get("leader", -1)) != sender:
		if _members(other).size() > 1 and _members(other).has(invitee):
			_tell(sender, "%s is already in a different Boarding Group." % _name(invitee))
		elif _ids(other, "invites").has(invitee) or (_ids(other, "invites").size() > 0 and int(other.get("leader", -1)) == invitee):
			_tell(sender, "%s has a pending invite; try again later." % _name(invitee))
		else:
			_remove(other, invitee, false)
		if not _group_of(invitee).is_empty() and int(_group_of(invitee).get("leader", -1)) != sender:
			_tell(invitee, "%s tried to invite you to their Boarding Group." % _name(sender))
			return
	var group := _group_of(sender)
	if group.is_empty():
		group = _fresh(sender, zone, int(_card(sender).get("district", ToonNet.district_id())))
		group["hard"] = hard
		_groups.append(group)
	elif int(group.get("leader", -1)) != sender and not _members(group).has(sender):
		_tell(sender, "You need to deal with the pending invitation first.")
		return
	if _ids(group, "kicked").has(invitee) and int(group.get("leader", -1)) != sender:
		_tell(sender, "%s had been removed by your leader. Only the leader can re-invite removed members." % _name(invitee))
		return
	if _members(group).size() >= int(info.get("max", 4)):
		_tell(sender, "Your Boarding Group is already full.")
		return
	if _ids(group, "invites").has(invitee) or _members(group).has(invitee):
		return
	var names: Array = info.get("names", [])
	if names.size() == 1:
		var reason := _qualify(invitee, sender, info)
		if reason != "":
			_tell(sender, reason)
			return
		reason = _qualify(sender, sender, info)
		if reason != "":
			_tell(sender, reason)
			return
	if int(group.get("leader", -1)) == sender:
		var kicked := _ids(group, "kicked")
		kicked.erase(invitee)
		group["kicked"] = kicked
	var invites := _ids(group, "invites")
	invites.append(invitee)
	group["invites"] = invites
	var asked: Dictionary = group.get("asked", {})
	asked[str(invitee)] = sender
	group["asked"] = asked
	for member in _members(group):
		if int(member) != sender:
			_tell(int(member), "%s has invited %s to the Boarding Group." % [_name(sender), _name(invitee)])


func _cancel(sender: int, invitee: int) -> void:
	var group := _group_of(sender)
	if group.is_empty() or not _ids(group, "invites").has(invitee):
		return
	if _inviter(group, invitee) != sender and int(group.get("leader", -1)) != sender:
		return
	_remove(group, invitee, false)
	_tell(invitee, "")


func _accept(sender: int, leader: int) -> void:
	var group := _find_leader(leader)
	if group.is_empty() or not _ids(group, "invites").has(sender):
		_tell(sender, "Something went wrong; try again later.")
		return
	if _members(group).has(sender):
		return
	var info := zone_info(String(group.get("zone", "")))
	if _members(group).size() >= int(info.get("max", 4)):
		var host := _inviter(group, sender)
		_remove(group, sender, false)
		_tell(sender, "You cannot accept this invitation because the group is already full.")
		_tell(host, "%s tried to accept your invitation but your group was full." % _name(sender))
		return
	var invites := _ids(group, "invites")
	invites.erase(sender)
	group["invites"] = invites
	var asked: Dictionary = group.get("asked", {})
	asked.erase(str(sender))
	group["asked"] = asked
	var members := _members(group)
	members.append(sender)
	group["members"] = members


func _reject(sender: int, leader: int) -> void:
	var group := _find_leader(leader)
	if group.is_empty() or not _ids(group, "invites").has(sender):
		return
	var host := _inviter(group, sender)
	_remove(group, sender, false)
	_tell(host, "%s has rejected to join your Boarding Group." % _name(sender))


## Any member can ask a toon along, not only the leader.
func _inviter(group: Dictionary, invitee: int) -> int:
	return int((group.get("asked", {}) as Dictionary).get(str(invitee), group.get("leader", -1)))


func _kick(sender: int, who: int) -> void:
	var group := _group_of(sender)
	if group.is_empty() or int(group.get("leader", -1)) != sender or who == sender:
		return
	if not _members(group).has(who) and not _ids(group, "invites").has(who):
		return
	var kicked := _ids(group, "kicked")
	if not kicked.has(who):
		kicked.append(who)
	group["kicked"] = kicked
	_remove(group, who, true)
	_tell(who, "You have been removed from the Boarding Group.")


func _leave(sender: int) -> void:
	var group := _group_of(sender)
	if group.is_empty():
		return
	# Nobody drops out between GO and the ride.
	var order: Dictionary = group.get("pull", {})
	if not order.is_empty() and not bool(order.get("done", false)):
		return
	_remove(group, sender, false)


func _dest(sender: int, index: int) -> void:
	var group := _group_of(sender)
	if group.is_empty() or int(group.get("leader", -1)) != sender:
		return
	if not (group.get("pull", {}) as Dictionary).is_empty():
		return
	var names: Array = zone_info(String(group.get("zone", ""))).get("names", [])
	if names.is_empty():
		return
	group["dest"] = posmod(index, names.size())


func _go(sender: int) -> void:
	var group := _group_of(sender)
	if group.is_empty() or int(group.get("leader", -1)) != sender:
		return
	if not (group.get("pull", {}) as Dictionary).is_empty():
		return
	var dest := int(group.get("dest", 0))
	var reason := _can_board(group, dest, false)
	if reason != "":
		_tell(sender, reason)
		return
	_start_pull(group, dest, 4.0)


func _board(sender: int, dest: int) -> void:
	var group := _group_of(sender)
	if group.is_empty() or int(group.get("leader", -1)) != sender:
		return
	if not (group.get("pull", {}) as Dictionary).is_empty():
		return
	var names: Array = zone_info(String(group.get("zone", ""))).get("names", [])
	if dest < 0 or dest >= names.size():
		return
	group["dest"] = dest
	var reason := _can_board(group, dest, true)
	if reason != "":
		_tell(sender, reason)
		return
	_start_pull(group, dest, 0.0)


func _start_pull(group: Dictionary, dest: int, delay: float) -> void:
	preload("res://scenes/cog_hq/party_scale.gd").note_group(_members(group))
	# A leader who hopped off goes back to the car the others are still in.
	var joining := false
	for id in _members(group):
		joining = joining or _in_car(group, int(id), dest)
	if not joining:
		group["ride"] = _next_pull
		group["ride_dest"] = dest
	group["pull"] = {
		"token": _next_pull,
		"dest": dest,
		"at": ToonNet.now() + delay,
		"done": false,
	}
	_next_pull += 1


func _dispatch_pulls() -> void:
	var now := ToonNet.now()
	for item in _groups:
		if not (item is Dictionary):
			continue
		var group: Dictionary = item
		var pull: Variant = group.get("pull", {})
		if not (pull is Dictionary):
			continue
		var order: Dictionary = pull
		if order.is_empty() or bool(order.get("done", false)):
			continue
		if now < float(order.get("at", 0.0)):
			continue
		var info := zone_info(String(group.get("zone", "")))
		if String(info.get("kind", "")) == "factory":
			_seat_factory(group, int(order.get("dest", 0)))
		order["done"] = true
		group["pull"] = order
		_publish(int(group.get("district", ToonNet.district_id())))


## The leader can press GO again after hopping off the car.
func _free_go() -> void:
	for item in _groups:
		if not (item is Dictionary):
			continue
		var group: Dictionary = item
		var order: Dictionary = group.get("pull", {})
		if not bool(order.get("done", false)) or ToonNet.now() < float(order.get("at", 0.0)) + _PULL_SETTLES:
			continue
		if bool(_card(int(group.get("leader", -1))).get("held", false)):
			continue
		group["pull"] = {}
		_publish(int(group.get("district", ToonNet.district_id())))


func _seat_factory(group: Dictionary, dest: int) -> void:
	var board := get_node_or_null("../FactoryBoard")
	if board == null or not board.has_method("act"):
		return
	var district := int(group.get("district", 1))
	for id in _members(group):
		var card := _card(int(id))
		board.call("act", int(id), "board", {
			"district": district,
			"entrance": dest,
			"name": _name(int(id)),
			"hp": int(card.get("hp", 1)),
			"max": int(card.get("max_hp", 1)),
		})


func _can_board(group: Dictionary, dest: int, need_space: bool) -> String:
	var info := zone_info(String(group.get("zone", "")))
	if info.is_empty():
		return "Something went wrong; try again later."
	var failed: Array[int] = []
	var kind := ""
	var aboard := 0
	for id in _members(group):
		var card := _card(int(id))
		if _in_car(group, int(id), dest):
			aboard += 1
		elif bool(card.get("held", false)):
			if kind == "" or kind == "battle":
				kind = "battle"
				failed.append(int(id))
		elif info.has("story") and not _story_done(card):
			if kind != "story":
				failed.clear()
			kind = "story"
			failed.append(int(id))
		elif int(info.get("promo", -1)) >= 0 and not _promoted(card, int(info.get("promo", -1))):
			if kind == "" or kind == "promo":
				kind = "promo"
				failed.append(int(id))
	if kind == "story":
		return _who_failed(group, failed, "you have not finished the ToonTasks in Funny Farm.", "%s has not finished the ToonTasks in Funny Farm.", "%s have not finished the ToonTasks in Funny Farm.")
	if kind == "promo":
		var short := String(info.get("short", "promotion merits"))
		return _who_failed(group, failed, "you do not have enough %s." % short, "%%s does not have enough %s." % short, "%%s do not have enough %s." % short)
	if kind == "battle":
		return _who_failed(group, failed, "you are in battle.", "%s is in battle.", "%s are in battle.")
	if need_space and _members(group).size() > int(info.get("seats", 4)):
		return "Your group cannot board because there is not enough space."
	if need_space and String(info.get("kind", "")) == "factory":
		var snap := ToonNet.latest("factory-car:%d:%d" % [int(group.get("district", 1)), dest])
		var riding: Array = snap.get("toons", [])
		var state := String(snap.get("state", "open"))
		if state != "open" and state != "boarding" and state != "":
			return "Something went wrong; try again later."
		if riding.size() + _members(group).size() - aboard > int(info.get("seats", 4)):
			return "Your group cannot board because there is not enough space."
	return ""


## A member who is already in the car the group is going to is not busy.
func _in_car(group: Dictionary, peer: int, dest: int) -> bool:
	var info := zone_info(String(group.get("zone", "")))
	if String(info.get("kind", "")) == "factory":
		var car := ToonNet.latest("factory-car:%d:%d" % [int(group.get("district", 1)), dest])
		for rider in car.get("toons", []):
			if rider is Dictionary and int((rider as Dictionary).get("id", 0)) == peer:
				return true
		return false
	var trips := get_node_or_null("../FacilityTrips")
	return trips != null and int(group.get("ride_dest", -1)) == dest and bool(trips.call("waiting", peer, int(group.get("ride", 0))))


func _who_failed(group: Dictionary, failed: Array[int], leader_bit: String, one: String, many: String) -> String:
	var leader := int(group.get("leader", 0))
	if failed.has(leader):
		return "Your group cannot board because %s" % leader_bit
	var names: PackedStringArray = []
	for id in failed:
		if int(id) != leader:
			names.append(_name(int(id)))
	if names.is_empty():
		return "Your group cannot board because %s" % leader_bit
	var listed := _join_names(names)
	if names.size() == 1:
		return "Your group cannot board because %s" % one.replace("%s", listed)
	return "Your group cannot board because %s" % many.replace("%s", listed)


func _qualify(peer: int, inviter: int, info: Dictionary) -> String:
	var card := _card(peer)
	var called := _name(peer)
	if info.has("story") and not _story_done(card):
		if peer == inviter:
			return _TOO_SOON
		return "The Director is not seeing %s yet. They have to finish the ToonTasks in Funny Farm first." % called
	if int(info.get("promo", -1)) >= 0 and not _promoted(card, int(info.get("promo", -1))):
		if peer == inviter:
			return "You need to earn a promotion before being a member of this Boarding Group."
		return "%s needs to earn a promotion before being a member of this Boarding Group." % called
	return ""


func _drop_leavers() -> void:
	var dirty: Dictionary = {}
	for item in _groups.duplicate():
		if not (item is Dictionary):
			continue
		var group: Dictionary = item
		var zone := String(group.get("zone", ""))
		var gone: Array[int] = []
		for id in _members(group) + _ids(group, "invites"):
			var card := _card(int(id))
			var where := _file_of(card)
			if where != "" and where != zone:
				gone.append(int(id))
		for id in gone:
			_remove(group, id, false)
			dirty[int(group.get("district", 1))] = true
	for district in dirty.keys():
		_publish(int(district))


func _remove(group: Dictionary, peer: int, _kicked: bool) -> void:
	var members := _members(group)
	var invites := _ids(group, "invites")
	var was_leader := int(group.get("leader", -1)) == peer
	var was_member := members.has(peer)
	members.erase(peer)
	invites.erase(peer)
	var asked: Dictionary = group.get("asked", {})
	asked.erase(str(peer))
	group["asked"] = asked
	group["invites"] = invites
	var dissolve := was_leader or members.size() < (1 if bool(group.get("open", false)) else 2)
	if dissolve:
		if was_leader:
			for member in members:
				_tell(int(member), "Your Boarding Group was disbanded by the group leader.")
		elif was_member:
			for member in members:
				_tell(int(member), "%s has left the Boarding Group." % _name(peer))
		_forget(group)
		return
	group["members"] = members
	group["invites"] = invites
	if was_member:
		for member in members:
			_tell(int(member), "%s has left the Boarding Group." % _name(peer))


func _fresh(leader: int, zone: String, district: int) -> Dictionary:
	return {
		"district": district,
		"zone": zone,
		"leader": leader,
		"members": [leader],
		"invites": [],
		"kicked": [],
		"asked": {},
		"dest": 0,
		"pull": {},
	}


func _forget(group: Dictionary) -> void:
	var kept: Array = []
	for item in _groups:
		if item != group:
			kept.append(item)
	_groups = kept


func _tell(peer: int, text: String) -> void:
	if peer < 0 or text == "":
		return
	_notes.append({"id": _next_note, "to": peer, "text": text})
	_next_note += 1
	if _notes.size() > 24:
		_notes = _notes.slice(_notes.size() - 24)


func _publish(district: int) -> void:
	var groups: Array = []
	for item in _groups:
		if item is Dictionary and int((item as Dictionary).get("district", 0)) == district:
			groups.append(item)
	ToonNet.publish("boarding:%d" % district, {"groups": groups, "notes": _notes.duplicate()})


func _group_of(peer: int) -> Dictionary:
	for item in _groups:
		if item is Dictionary and _involved(item, peer):
			return item
	return {}


func _find_leader(leader: int) -> Dictionary:
	for item in _groups:
		if item is Dictionary and int((item as Dictionary).get("leader", -1)) == leader:
			return item
	return {}


func _card(peer: int) -> Dictionary:
	return ToonNet.latest("toon:%d" % peer)


func _name(peer: int) -> String:
	var called := String(_card(peer).get("name", "")).strip_edges()
	if called == "":
		return "A Toon"
	return called


func _file_of(card: Dictionary) -> String:
	return String(card.get("place", "")).get_file()


func _promoted(card: Dictionary, dept: int) -> bool:
	var promo: Variant = card.get("promo", [])
	if promo is Array and dept >= 0 and dept < (promo as Array).size():
		return bool((promo as Array)[dept])
	return false


static func _involved(group: Dictionary, peer: int) -> bool:
	if int(group.get("leader", -1)) == peer:
		return true
	return _members(group).has(peer) or _ids(group, "invites").has(peer)


static func _members(group: Dictionary) -> Array:
	return _ids(group, "members")


static func _ids(group: Dictionary, key: String) -> Array:
	var found: Variant = group.get(key, [])
	if found is Array:
		return (found as Array).duplicate()
	return []


static func _join_names(names: PackedStringArray) -> String:
	if names.size() == 1:
		return names[0]
	if names.size() == 2:
		return "%s and %s" % [names[0], names[1]]
	var head := ""
	for index in names.size() - 1:
		if index > 0:
			head += ", "
		head += names[index]
	return "%s and %s" % [head, names[names.size() - 1]]
