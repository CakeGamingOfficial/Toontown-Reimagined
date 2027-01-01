extends RefCounted

## The Cog suits Toons wear in the five boss lobbies. The lobby's door puts one on everybody who
## comes in, as DistributedCogHQDoorAI.requestExit does, and it comes off on the way out. A Toon
## without a finished suit stays as they are, unless an event is lending out the lowest one.

const _WORN_HEAD := preload("res://scenes/cogs/worn_head.gd")
## Each boss lobby and its department. The D.A. Office lobby and the yards have no suits.
const LOBBIES: Dictionary[String, String] = {
	"sellbot_lobby.tscn": "s",
	"cashbot_lobby.tscn": "m",
	"lawbot_lobby.tscn": "l",
	"bossbot_lobby.tscn": "c",
	"protobot_lobby.tscn": "p",
}
## The place in front of each lobby.
const YARDS: Dictionary[String, String] = {
	"s": "res://scenes/cog_hq/sellbot_courtyard.tscn",
	"m": "res://scenes/cog_hq/cashbot_trainyard.tscn",
	"l": "res://scenes/cog_hq/lawbot_courtyard.tscn",
	"c": "res://scenes/cog_hq/bossbot_country_club.tscn",
	"p": "res://scenes/cog_hq/protobot_yard.tscn",
}
## The holiday that lends its department's suit to everybody. 96 is Operation: Storm Sellbot.
const _EVENTS: Dictionary[String, int] = {"s": 96}
# SuitDNA sellbot ladder, the same order putOnSuit uses for a finished suit.
const SELLBOT: Array = [
	{"code": "cc", "name": "Cold Caller", "body": "c", "height": 4.63},
	{"code": "tm", "name": "Telemarketer", "body": "b", "height": 5.24},
	{"code": "nd", "name": "Name Dropper", "body": "a", "height": 5.98},
	{"code": "gh", "name": "Glad Hander", "body": "c", "height": 6.4},
	{"code": "ms", "name": "Mover & Shaker", "body": "b", "height": 6.7},
	{"code": "tf", "name": "Two-Face", "body": "a", "height": 6.95},
	{"code": "m", "name": "The Mingler", "body": "a", "height": 7.61},
	{"code": "mh", "name": "Mr. Hollywood", "body": "a", "height": 8.95},
]
const BOSSBOT: Array = [
	{"code": "f", "name": "Flunky", "body": "c", "height": 4.88},
	{"code": "p", "name": "Pencil Pusher", "body": "b", "height": 5.0},
	{"code": "ym", "name": "Yesman", "body": "a", "height": 5.28},
	{"code": "mm", "name": "Micromanager", "body": "c", "height": 3.25},
	{"code": "ds", "name": "Downsizer", "body": "b", "height": 6.08},
	{"code": "hh", "name": "Head Hunter", "body": "a", "height": 7.45},
	{"code": "cr", "name": "Corporate Raider", "body": "c", "height": 8.23},
	{"code": "tbc", "name": "The Big Cheese", "body": "a", "height": 9.34},
]
# Suit.setHeight for the cashbot ladder, the same order putOnSuit uses.
const CASHBOT: Array = [
	{"code": "sc", "name": "Short Change", "body": "c", "height": 4.77},
	{"code": "pp", "name": "Penny Pincher", "body": "a", "height": 5.26},
	{"code": "tw", "name": "Tightwad", "body": "c", "height": 5.41},
	{"code": "bc", "name": "Bean Counter", "body": "b", "height": 5.95},
	{"code": "nc", "name": "Number Cruncher", "body": "a", "height": 7.22},
	{"code": "mb", "name": "Money Bags", "body": "c", "height": 6.97},
	{"code": "ls", "name": "Loan Shark", "body": "b", "height": 8.58},
	{"code": "rb", "name": "Robber Baron", "body": "a", "height": 8.95},
]
const PROTOBOT: Array = [
	{"code": "rd", "name": "Rough Draft", "body": "c", "height": 4.63},
	{"code": "td", "name": "Test Dummy", "body": "b", "height": 6.17},
	{"code": "lr", "name": "Lab Rat", "body": "b", "height": 4.8},
	{"code": "bt", "name": "Beta Tester", "body": "c", "height": 6.4},
	{"code": "te", "name": "Trial and Error", "body": "a", "height": 6.71},
	{"code": "ts", "name": "Test Subject", "body": "b", "height": 7.9},
	{"code": "tk", "name": "Think Tank", "body": "c", "height": 8.23},
	{"code": "cl", "name": "Classified", "body": "a", "height": 8.95},
]
const LAWBOT: Array = [
	{"code": "bf", "name": "Bottom Feeder", "body": "c", "height": 4.81},
	{"code": "b", "name": "Bloodsucker", "body": "b", "height": 6.17},
	{"code": "dt", "name": "Double Talker", "body": "a", "height": 5.63},
	{"code": "ac", "name": "Ambulance Chaser", "body": "b", "height": 6.39},
	{"code": "bs", "name": "Back Stabber", "body": "a", "height": 6.71},
	{"code": "sd", "name": "Spin Doctor", "body": "b", "height": 7.9},
	{"code": "le", "name": "Legal Eagle", "body": "a", "height": 8.27},
	{"code": "bw", "name": "Big Wig", "body": "a", "height": 8.69},
]


## The department whose suit is worn in a scene, or nothing.
static func lobby(path: String) -> String:
	return LOBBIES.get(path.get_file(), "")


## What to say to somebody who can't drop in on a boss lobby, or "" when they have a suit for it. Its suit has to be finished,
## the same as at the locked doors. A borrowed one only counts while its event is on.
static func kept_out(path: String) -> String:
	var dept := lobby(path)
	if dept == "":
		return ""
	var rows: Dictionary[String, Array] = {"c": [0, "Bossbot"], "l": [1, "Lawbot"], "m": [2, "Cashbot"], "s": [3, "Sellbot"], "p": [4, "Protobot"]}
	if DisguisePage.suit_complete(int(rows[dept][0])) or _lending(dept):
		return ""
	return "You need a finished %s Cog Suit to go in there." % rows[dept][1]


static func _lending(dept: String) -> bool:
	return _EVENTS.has(dept) and bool((load("res://scenes/shticker/calendar_holidays.gd") as GDScript).call("running", _EVENTS[dept]))


## What a suit is made from. Other players' numbers come over the network, so they are checked.
static func spec(dept: String, rank: int, level: int) -> Dictionary:
	var ladders: Dictionary[String, Array] = {"s": SELLBOT, "m": CASHBOT, "l": LAWBOT, "c": BOSSBOT, "p": PROTOBOT}
	if not ladders.has(dept):
		return {}
	var ladder: Array = ladders[dept]
	var found: Dictionary = (ladder[clampi(rank, 0, ladder.size() - 1)] as Dictionary).duplicate()
	found["dept"] = dept
	found["level"] = clampi(level, 1, 50)
	return found


## Which step of its ladder a suit is.
static func rank_of(worn: Dictionary) -> int:
	for ladder: Array in [SELLBOT, CASHBOT, LAWBOT, BOSSBOT, PROTOBOT]:
		for rank: int in ladder.size():
			if ladder[rank]["code"] == worn["code"]:
				return rank
	return 0


static func card(actor: Node3D, worn: Dictionary) -> String:
	return "%s\n%s\nLevel %d" % [ToonActor.name_of(actor), String(worn["name"]), int(worn["level"])]


## putOnSuit. The suit stands beside the Toon, whose body hides and whose head rides on it.
## Nothing comes back when the Toon or the suit is not whole yet.
static func put_on(host: Node, actor: ToonActor, worn: Dictionary) -> StreetCog:
	var suit := StreetCog.new()
	suit.name = "CogSuit"
	host.add_child(suit)
	suit.present({
		"code": worn["code"],
		"name": worn["name"],
		"dept": String(worn.get("dept", "s")),
		"body": worn["body"],
		"height": worn["height"],
		"level": int(worn["level"]),
		"hp": 1,
		"max": 1,
		"waiter": bool(worn.get("waiter", false)),
	}, {})
	var joint := suit.find_child("joint_head", true, false) as Node3D
	var head := actor.find_child("head_look", true, false) as Node3D
	if joint == null or head == null or suit.get_node_or_null("Suit") == null:
		suit.queue_free()
		return null
	_WORN_HEAD.clear(suit, joint)
	# joint_head is still panda Z-up under the suit root. The head sits 0.2 above that joint, at
	# the toon's own size, not the suit's.
	suit.set_meta("toon_head", head)
	suit.set_meta("toon_neck", head.get_parent())
	suit.set_meta("toon_head_xform", head.transform)
	var head_pos := Node3D.new()
	head_pos.name = "headPos"
	joint.add_child(head_pos)
	var toon_scale := actor.transform.basis.get_scale().x
	if toon_scale < 0.01:
		toon_scale = 1.0
	var suit_scale := _chain_scale(joint, suit)
	if suit_scale < 0.01:
		suit_scale = 1.0
	head_pos.scale = Vector3.ONE * (toon_scale / suit_scale)
	head.reparent(head_pos)
	head.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.2))
	# The walk pose turns the body back on. Leave it hidden for the whole lobby.
	actor.wear_disguise()
	for child in actor.get_children():
		if child.name == "1000" or child.name == "500" or child.name == "250" or child.name == "0":
			child.visible = false
	suit.set_meta("disguise", true)
	suit.set_meta("neck_rest", joint.transform)
	return suit


## Gives the Toon their own head and body back. The suit is gone at the end of the frame.
static func take_off(suit: Node3D, actor: Node3D) -> void:
	_WORN_HEAD.wear(suit, false)
	var head: Variant = suit.get_meta("toon_head", null)
	var neck: Variant = suit.get_meta("toon_neck", null)
	if is_instance_valid(head) and is_instance_valid(neck):
		(head as Node3D).reparent(neck as Node3D)
		var restored: Variant = suit.get_meta("toon_head_xform", null)
		if restored is Transform3D:
			(head as Node3D).transform = restored
	if actor != null:
		if actor.has_method("drop_disguise"):
			actor.call("drop_disguise")
		else:
			actor.set("disguised", false)
	suit.queue_free()


static func _chain_scale(joint: Node3D, suit: Node) -> float:
	var scale := 1.0
	var cursor: Node = joint
	while cursor != null and cursor != suit:
		if cursor is Node3D:
			scale *= (cursor as Node3D).transform.basis.get_scale().x
		cursor = cursor.get_parent()
	return scale
