extends StaticBody3D

## A Toon Resistance leader, Ranger or gag seller at an outpost. Leaders and
## Rangers talk when a toon walks up. The gag sellers join the street sellers'
## group, so the shop opens the same way it does on the streets.

const _LORE := preload("res://scenes/resistance/resistance_lore.gd")
const _STREET_CLERK := preload("res://scenes/streets/street_clerk.gd")
const _CLOTHES := "res://assets/resistance/uniform/"
## Clothing color 27 is plain white, so the uniform keeps the colors it is drawn in.
const _WHITE := 27
const _REACH := 3.4
const _LEAVE := 3.0
## Lord Lowden Clear stands behind his counter, so he calls out from farther off.
const _CALLS_OUT := {"Lord Lowden Clear": 8.5}
const _SEEN := 130.0
## The ones who hand out ToonTasks. toon_tasks.gd has their names.
const _LEADERS := {"Lord Lowden Clear": 90000, "Noah Sale": 90001, "Loosie Change": 90002, "Justin Case": 90003, "Birdie Fore": 90004, "Tess Tube": 90005}

var _actor: ToonActor
var _home := 0.0
var _seller := false
var _reach := _REACH
var _away := true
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
	return style


## A Toon in the Resistance uniform. It gets dressed once it is added to a scene.
static func make_actor(row: Array) -> ToonActor:
	var style := style_of(row)
	var actor := ToonActor.new()
	actor.name = String(row[0])
	# A node's name cannot hold the dot in Al E. Bye.
	actor.set_meta("called", String(row[0]))
	actor.ready.connect(func() -> void:
		actor.show_style(style)
		actor.wear_accessories(row[8] as Dictionary), CONNECT_ONE_SHOT)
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
	if gap > _reach + 0.8:
		_away = true
	if gap > _reach or not _away:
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
