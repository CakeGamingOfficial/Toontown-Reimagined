extends "res://scenes/streets/farm_street.gd"

## Pitchfork Place, zone 7300, off the east side of Funny Farm: the county fair.
## The road and everything beside it are one model with the moving parts named.
## pitchfork_street.json places the shops and lists the solids, the signs and what
## moves. tools/pitchfork_place builds all of it.
## The road goes past the World's Largest Pitchfork, then the apple bobbing pond
## with Toon HQ across from it, the big wheel, and ends at the merry-go-round.

const _GROUND := preload("res://assets/neighborhoods/funny_farm/pitchfork/pitchfork_street.glb")
const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
## How far the painted pond reaches, once around from east.
const _POND_RIM: PackedFloat32Array = [22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0, 22.0]
const _SHED := preload("res://assets/neighborhoods/funny_farm/haywire/shed.glb")
const _SHED_DOOR := preload("res://assets/neighborhoods/funny_farm/haywire/shed_door.glb")
const _HQ_DOOR := preload("res://assets/neighborhoods/funny_farm/haywire/hq_door.glb")
const _HQ_LEAF := preload("res://assets/neighborhoods/funny_farm/haywire/hq_door_leaf.glb")
const _SHOPS := "res://assets/neighborhoods/funny_farm/pitchfork/shops/%s.glb"
const _HQ_FRONT := preload("res://scenes/streets/protobot_gate.gd")
const _HQ_HALL := Vector2(19.0, 15.0)
const _DOCK_TOP := 0.95
## The hills and fields are always drawn. Everything else waits until it is this near.
const _BLOCK_FAR := 360.0
## The Mastermind's barn has its name on its own front. See boss_places.gd.
const _QUIET: Dictionary = {37: "The Think Tank Barn"}
## The big wheel stands above everything, so it shows from farther off.
const _WHEEL_FAR := 520.0

var _movers: Array[Dictionary] = []
var _seats: Array[Dictionary] = []
var _wheel_speed := 0.0
var _clock := 0.0


func _zone_name() -> String:
	return "7300"


func _plan_path() -> String:
	return "res://assets/neighborhoods/funny_farm/pitchfork/pitchfork_street.json"


func _names_path() -> String:
	return "res://assets/neighborhoods/funny_farm/streets/pitchfork_place_buildings.json"


func _ground() -> PackedScene:
	return _GROUND


func _model(key: String) -> PackedScene:
	return load(_SHOPS % key) as PackedScene


func _sign_of(row: Dictionary) -> Array:
	var the_sign: Array = row["sign"]
	if the_sign.is_empty():
		return []
	return [Vector3(the_sign[0], the_sign[1], the_sign[2]), Vector2(the_sign[3], the_sign[4]), the_sign[5], the_sign[6]]


func _quiet_shops() -> Dictionary:
	return _QUIET


func _cog_house() -> PackedScene:
	return _SHED


func _cog_house_door() -> PackedScene:
	return _SHED_DOOR


func _gates(zone: Node3D) -> void:
	_gate(zone, "linktunnel_ff_7000_DNARoot", "FUNNY FARMS", "PLAYGROUND", Vector3(-71.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0))
	var front: _HQ_FRONT = _HQ_FRONT.new()
	front.name = "linktunnel_protohq_14000_DNARoot"
	zone.add_child(front)
	front.build()
	_LINK._seat_mouth(front, Vector3(211.0, 0.0, 500.0), Vector3(-1.0, 0.0, 0.0))


## The four docks. The bank is in the plan with the other round islands.
func _more_solid(body: StaticBody3D, plan: Dictionary) -> void:
	var center := Vector2(plan["pond"]["center"][0], plan["pond"]["center"][1])
	for turn in 4:
		var way := Vector2.from_angle(PI * 0.5 * float(turn))
		var side := way.orthogonal().abs() * 2.4
		var near := center + way * 15.5
		var far := center + way * (float(plan["pond"]["reach"]) - 0.2)
		_ramped(body, Rect2(near.min(far) - side, (near - far).abs() + side * 2.0), _DOCK_TOP)


func _dress(ground: Node, plan: Dictionary) -> void:
	_LIQUIDS.lay_pond(self, Vector3(10.0, 0.19, 199.0), _POND_RIM, "funny_farm")
	for part in ground.get_children():
		if part is GeometryInstance3D and String(part.name) != "land":
			var tall := String(part.name) == "spin_wheel" or String(part.name).begins_with("seat_")
			(part as GeometryInstance3D).visibility_range_end = _WHEEL_FAR if tall else _BLOCK_FAR
	var stand: Array = plan["pond"]["fisher"]
	_fishing(Vector3(stand[0], stand[1], stand[2]), float(stand[3]))
	var hall: Dictionary = plan["hq"]
	var tip: Array = hall["p"]
	_toon_hq(Vector3(tip[0], tip[1], tip[2]), float(hall["yaw"]), float(hall["hw"]), _HQ_HALL, _HQ_DOOR, _HQ_LEAF)
	for row: Dictionary in plan["label"]:
		var label := _words(String(row["t"]), Vector2(row["w"], row["h"]))
		label.name = "Billboard"
		var ink: Array = row["c"]
		label.modulate = Color(ink[0], ink[1], ink[2])
		var at: Array = row["p"]
		label.position = Vector3(at[0], at[1], at[2])
		label.rotation = Vector3(0.0, deg_to_rad(float(row["yaw"])), deg_to_rad(float(row["r"])))
		label.visibility_range_end = _FAR
		add_child(label, true)
	for row: Dictionary in plan["move"]:
		var part := ground.find_child(String(row["n"]), true, false) as Node3D
		if part == null:
			continue
		var axis: Array = row["axis"]
		_movers.append({
			"part": part,
			"rest": part.transform,
			"axis": Vector3(axis[0], axis[1], axis[2]).normalized(),
			"speed": float(row["speed"]),
			"bob": float(row.get("bob", 0.0)),
			"phase": float(row.get("phase", 0.0)),
		})
		if String(row["n"]) == "spin_wheel":
			_wheel_speed = float(row["speed"])
	for row: Dictionary in plan["wheel"]:
		var seat := ground.find_child(String(row["n"]), true, false) as Node3D
		if seat == null:
			continue
		var hub: Array = row["hub"]
		var side: Array = row["side"]
		_seats.append({"part": seat, "hub": Vector3(hub[0], hub[1], hub[2]), "side": Vector3(side[0], side[1], side[2]), "reach": float(row["r"]), "turn": float(row["turn"])})


## The rides, the windmills and the bobbing apples never stop. The seats on the
## big wheel go around with it and stay upright.
func _process(delta: float) -> void:
	super(delta)
	_clock = fmod(_clock + delta, 1000.0 * TAU)
	for row in _movers:
		var part: Node3D = row["part"]
		var rest: Transform3D = row["rest"]
		if float(row["bob"]) > 0.0:
			part.position.y = rest.origin.y + sin(_clock * 2.0 + float(row["phase"])) * float(row["bob"])
		else:
			part.basis = Basis(row["axis"], fmod(_clock * float(row["speed"]), TAU)) * rest.basis
	for row in _seats:
		var angle := float(row["turn"]) - _clock * _wheel_speed
		var seat: Node3D = row["part"]
		seat.position = (row["hub"] as Vector3) + ((row["side"] as Vector3) * sin(angle) + Vector3.UP * cos(angle)) * float(row["reach"])
		seat.rotation.x = sin(_clock * 1.3 + float(row["turn"])) * 0.06
