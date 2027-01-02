extends StaticBody3D

## A Toon Resistance leader, Ranger or gag seller at an outpost. Leaders and
## Rangers talk when a toon walks up. The gag sellers join the street sellers'
## group, so the shop opens the same way it does on the streets. A Ranger with a
## Sprocket stall opens that shop instead, and so does its counter.

const _LORE := preload("res://scenes/resistance/resistance_lore.gd")
const _NPC_LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _STREET_CLERK := preload("res://scenes/streets/street_clerk.gd")
const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _CLOTHES := "res://assets/resistance/uniform/"
## Clothing color 27 is plain white, so the uniform keeps the colors it is drawn in.
const _WHITE := 27
const _REACH := 3.4
const _LEAVE := 3.0
## The far end of a counter is this much farther from the Ranger beside it.
const _SHOP_LEAVE := 17.0
## Half of how wide the spot in front of a counter is, and how deep.
const _COUNTER := Vector2(5.5, 3.0)
## A shop gets ready once somebody is this close, and lets go once they are farther than the second.
const _WALKING_UP := 22.0
const _WALKED_OFF := 28.0
## How close somebody has to stand around for the Ranger to chat, and how many seconds go by each time.
const _AROUND := 12.0
const _QUIET := 25.0
## Lord Lowden Clear stands behind his counter, so he calls out from farther off.
const _CALLS_OUT := {"Lord Lowden Clear": 8.5}
const _SEEN := 130.0
## The ones who hand out ToonTasks. toon_tasks.gd has their names.
const _LEADERS := {"Lord Lowden Clear": 90000, "Noah Sale": 90001, "Loosie Change": 90002, "Justin Case": 90003, "Birdie Fore": 90004, "Tess Tube": 90005, "Doug Tunnels": 90006}

var _actor: ToonActor
var _home := 0.0
var _seller := false
var _reach := _REACH
var _away := true
## Only for a Ranger with a stall: the department, the stall, and how far out its counter ends.
var _shop := ""
var _stall: Node3D
var _front := 0.0
var _quiet := 0.0
## The shop's own script. It is read with the rest of the yard, so opening the shop doesn't have to.
var _screen: GDScript
## What the shop shows, how much of it was asked for, and how much is here. It is read in the
## background while somebody walks up.
var _asked: Array[String] = []
var _next := 0
var _here := 0
var _art: Array[Resource] = []
## Files that were still being read when the Toon walked away.
var _unwanted: Array[String] = []
## Only one of them talks at a time.
static var _talker: Node3D = null


## row: name, head, torso, legs, gender, fur color, shirt, bottoms, accessories.
func dress(row: Array, heading: float, seller: bool) -> void:
	_home = heading
	_seller = seller
	_reach = float(_CALLS_OUT.get(String(row[0]), _REACH))
	if seller:
		add_to_group(_STREET_CLERK.GROUP)
	if _LEADERS.has(String(row[0])):
		# The arrow of a ToonTask looks for this.
		set_meta("npc_id", _LEADERS[String(row[0])])
		set_meta("resistance", true)
	_actor = make_actor(row)
	_actor.set_meta("at_home", true)
	add_child(_actor)
	_turn(heading)
	_shape()


## Gives this Ranger the stall beside them. front is how far out its counter ends.
func keep_shop(dept: String, stall: Node3D, front: float) -> void:
	_shop = dept
	_stall = stall
	_front = front
	_screen = load("res://scenes/resistance/sprocket_shop.gd") as GDScript


## The row of the leader with this number, or nothing. The task cards show their faces.
static func leader_row(npc_id: int) -> Array:
	var called: Variant = _LEADERS.find_key(npc_id)
	if called == null:
		return []
	var sites: Dictionary = (load("res://scenes/resistance/resistance.gd") as GDScript).get_script_constant_map()["_SITES"]
	for site: Dictionary in sites.values():
		var first: Array = (site["crew"] as Array)[0]
		if String(first[2]) == String(called):
			return first.slice(2)
	return []


static func style_of(row: Array) -> ToonStyle:
	var style := ToonStyle.new()
	style.first_name = String(row[0])
	style.head = String(row[1])
	style.torso = String(row[2])
	style.legs = String(row[3])
	style.gender = String(row[4])
	style.head_color = int(row[5])
	style.arm_color = int(row[5])
	style.leg_color = int(row[5])
	style.glove_color = 0
	style.top_map = _CLOTHES + String(row[6]) + "_shirt.png"
	style.sleeve_map = _CLOTHES + String(row[6]) + "_sleeve.png"
	style.bottom_map = _CLOTHES + String(row[7]) + ".png"
	style.top_color = _WHITE
	style.bot_color = _WHITE
	_NPC_LOOKS.dress(style, _NPC_LOOKS.resistance_key(style.first_name))
	return style


## The models and pictures of one of them, to read ahead of time.
static func files(row: Array) -> Array[String]:
	var found: Array[String] = [
		"res://assets/toons/parts/legs_%s.glb" % String(row[3]),
		"res://assets/toons/parts/torso_%s.glb" % String(row[2]),
		"res://assets/toons/heads/%s.glb" % String(row[1]),
		_CLOTHES + String(row[6]) + "_shirt.png", _CLOTHES + String(row[6]) + "_sleeve.png", _CLOTHES + String(row[7]) + ".png",
	]
	found.append_array(_NPC_LOOKS.files(_NPC_LOOKS.resistance_key(String(row[0]))))
	return found.filter(ResourceLoader.exists)


## A Toon in the Resistance uniform. It gets dressed once it is added to a scene.
static func make_actor(row: Array) -> ToonActor:
	var style := style_of(row)
	var actor := ToonActor.new()
	actor.name = String(row[0])
	# A node's name cannot hold the dot in Al E. Bye.
	actor.set_meta("called", String(row[0]))
	actor.ready.connect(func() -> void:
		actor.show_style(style)
		actor.wear_accessories(_NPC_LOOKS.worn(_NPC_LOOKS.resistance_key(style.first_name), row[8] as Dictionary)), CONNECT_ONE_SHOT)
	return actor


static func turn_actor(actor: ToonActor, heading: float) -> void:
	var body_scale := actor.global_basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	actor.global_basis = upright.rotated(Vector3.UP, deg_to_rad(heading)).scaled(Vector3.ONE * body_scale)


func _shape() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.6
	shape.height = 3.0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, shape.height * 0.5, 0.0)
	add_child(collision)


func _exit_tree() -> void:
	if _talker == self:
		_talker = null
	_unwanted.append_array(_asked.slice(_here, _next))
	_asked = []
	_let_go(true)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(global_position) < _SEEN
	_actor.visible = near
	if not near:
		return
	_actor.set_locomotion(0.0, false, false, delta)
	_STREET_CLERK.mind_name(_actor, camera)
	if _seller:
		return
	var toon := _walker()
	if toon == null:
		return
	var gap := gap_to_player()
	if _shop != "":
		_get_ready(gap)
	if gap > _reach + 0.8 and not _at_counter(1.0):
		_away = true
	if not _away or gap > _reach and not _at_counter(0.0):
		if _shop != "" and gap > _reach + 0.8 and gap < _AROUND:
			_chat_idly(toon, delta)
		return
	if is_instance_valid(_talker):
		# Walking past one of them to another lets the nearer one speak.
		if gap + 0.4 < float(_talker.call("gap_to_player")):
			toon.call("drop_chat")
		return
	if not bool(toon.call("can_chat")):
		return
	_away = false
	_talk(toon)


func _talk(toon: Node) -> void:
	_talker = self
	_face_player()
	if _shop != "":
		_quiet = 0.0
		var left: Array[String] = await toon.call("sprocket_shop_with", _actor, _shop, _SHOP_LEAVE)
		_unwanted.append_array(left)
		if is_inside_tree():
			_talker = null
			_turn(_home)
		return
	if has_meta("npc_id") and await toon.call("leader_talk", int(get_meta("npc_id")), _actor, _reach + _LEAVE):
		if is_inside_tree():
			_talker = null
			_turn(_home)
		return
	for line in _LORE.next_talk(String(_actor.get_meta("called"))):
		if not await toon.call("chat_line", _actor, line, _reach + _LEAVE):
			break
		if not is_inside_tree():
			return
	if is_instance_valid(toon):
		toon.call("end_chat", _actor)
	_talker = null
	_turn(_home)


## True for somebody in front of the counter. more makes the spot that much wider on each side.
func _at_counter(more: float) -> bool:
	var player := _player()
	if _stall == null or player == null:
		return false
	var spot := _stall.to_local(player.global_position)
	return absf(spot.x) < _COUNTER.x + more and spot.z > _front - more and spot.z < _front + _COUNTER.y + more and absf(spot.y) < 4.0


## Something to say to somebody who is only standing around.
func _chat_idly(toon: Node, delta: float) -> void:
	if is_instance_valid(_talker) or not bool(toon.call("can_chat")):
		return
	_quiet += delta
	if _quiet < _QUIET:
		return
	_quiet = 0.0
	toon.call("say_aside", _actor, _LORE.shop_line(String(_actor.get_meta("called")), "idle"))


## Reads what the shop needs in the background, two files in each frame, and keeps what has come. The
## shop waits for the rest by itself.
func _get_ready(gap: float) -> void:
	if not _unwanted.is_empty():
		_let_go(false)
	if gap < _WALKING_UP:
		if _asked.is_empty() and _screen != null:
			_asked.assign((_screen.call("files", _shop) as Array[String]).filter(ResourceLoader.exists))
			_next = 0
			_here = 0
		if _next < _asked.size():
			for path: String in _asked.slice(_next, _next + 2):
				_AHEAD.ask(path)
			_next = mini(_next + 2, _asked.size())
		if _here < _next and ResourceLoader.load_threaded_get_status(_asked[_here]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_art.append(_AHEAD.take(_asked[_here]))
			_here += 1
	elif gap > _WALKED_OFF and not _asked.is_empty():
		_unwanted.append_array(_asked.slice(_here, _next))
		_asked = []
		_art = []


## Lets go of files that nobody needs anymore, once they have been read. all does not wait for that.
func _let_go(all: bool) -> void:
	var still: Array[String] = []
	for path: String in _unwanted:
		# The shop may have taken it already, or the Toon is back and needs it after all.
		if not _AHEAD._asked.has(path) or _asked.has(path):
			continue
		if not all and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			still.append(path)
		else:
			_AHEAD.take(path)
	_unwanted = still


func gap_to_player() -> float:
	var player := _player()
	return INF if player == null else global_position.distance_to(player.global_position)


func _face_player() -> void:
	var player := _player()
	if player == null:
		return
	var ahead := player.global_position - global_position
	if Vector2(ahead.x, ahead.z).length() > 0.05:
		_turn(rad_to_deg(atan2(-ahead.x, -ahead.z)))


func _turn(heading: float) -> void:
	turn_actor(_actor, heading)


func _host() -> Node:
	return get_meta("host") as Node


func _player() -> Node3D:
	return _host().get_node_or_null("Player") as Node3D


func _walker() -> Node:
	return _host().get_node_or_null("PlaygroundToon")
