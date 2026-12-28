extends Node3D

## The player's other Toons, at home while nobody is playing them. They walk the
## trail, tend their gardens, fish, sit on the benches and so on. An empty seat
## on Pick a Toon has nobody to stand here.
## What each one does comes from the clock and their number, never from chance, so
## a friend who is visiting sees them in the same places without being told.
## tools/estate_yard works out where they can walk and what there is to do.

const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _CANNON := preload("res://scenes/estate/estate_cannon.gd")
const _RIDER := preload("res://scenes/estate/cannon_rider.gd")
const _PLAN := "res://assets/estate/yard/estate_yard.json"
const _POLE := "res://assets/props/fishing_pole.glb"
## Every so often everybody sets off for something else to do.
const _SPELL := 80.0
## They get there with this long left to do it in.
const _TRAVEL := 48.0
const _STROLL := 6.0
const _RUN := 13.0
## Getting onto a seat and down from it.
const _HOP := 0.6
const _BEAT := 9.0
## How high each seat is, over the ground.
const _SEATS := {"bench": 1.72, "log": 1.62}
## What they do where they stand, one after another with a rest in between.
const _ACTS := {
	"garden": ["feedPet", "think", "feedPet", "happy"],
	"mail": ["pushbutton", "think", "happy"],
	"porch": ["wave", "bored", "shrug"],
	"fountain": ["applause", "think", "happy"],
	"telescope": ["think", "confused", "applause"],
	"ring": ["happy", "victory", "applause"],
	"bunting": ["victory", "happy", "wave"],
	"sandbox": ["feedPet", "happy", "applause"],
	"castle": ["feedPet", "think", "happy"],
	"well": ["toss", "think", "happy"],
	"cannon": ["think", "applause", "happy"],
}
const _EXTRA: Array[String] = ["feedPet"]
## While the cannons are rented, this many out of ten head for one.
const _GUNNERS := 4
## One go in a cannon: a look at it, up into the barrel, aiming, the flight, a second
## head down in the dirt, and a cheer. Then it is back to the cannon for another.
const _LOOK_AT := 1.5
const _CLIMB := 0.9
const _AIM := 4.0
const _HEAD_DOWN := 1.0
const _CHEER := 2.6
const _HELLO := 7.0
const _HELLO_AGAIN := 45.0

static var _spots: Array = []
static var _grid: AStarGrid2D
static var _corner := Vector2.ZERO
static var _step := 2.0

var _people: Array[Dictionary] = []
var _waiting: Array[int] = []
var _pause := 0.6
var _spell := -1


static func place(host: Node) -> void:
	if host.get_node_or_null("EstateFamily") != null:
		return
	var family := (load("res://scenes/estate/estate_family.gd") as GDScript).new() as Node3D
	family.name = "EstateFamily"
	host.add_child(family)


## How a Toon in one of the seats looks, in the clothes from their closet.
static func look_of(seat: int) -> Dictionary:
	if _VISIT.visiting():
		return _VISIT.resident(seat).get("look", {})
	var kept := ToonRoster.get_slot(seat)
	if kept == null:
		return {}
	var style := ToonStyle.from_dict(kept.to_dict())
	_CLOSET.dress_as(style, kept.av_id)
	var look := style.to_dict()
	# A name that is waiting for a review is nobody else's business.
	look.erase("wish_name")
	look.erase("wish_state")
	return look


func _ready() -> void:
	_read_plan()
	for seat in _VISIT.SEATS:
		if seat != _VISIT.yard_seat() and _VISIT.lived_in(seat) and not look_of(seat).is_empty():
			_waiting.append(seat)


static func _read_plan() -> void:
	if _grid != null:
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PLAN))
	if not (parsed is Dictionary):
		return
	var walk: Dictionary = (parsed as Dictionary)["walk"]
	var rows: Array = walk["rows"]
	_spots = (parsed as Dictionary)["do"]
	_corner = Vector2(float(walk["x"]), float(walk["z"]))
	_step = float(walk["step"])
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, String(rows[0]).length(), rows.size())
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for z in rows.size():
		var row := String(rows[z])
		for x in row.length():
			var cell := Vector2i(x, z)
			if row[x] == "#":
				_grid.set_point_solid(cell)
			elif row[x] == ".":
				# The trail is the way to go unless it is a long way around.
				_grid.set_point_weight_scale(cell, 1.7)


func _process(delta: float) -> void:
	if _grid == null:
		return
	if not _waiting.is_empty():
		_pause -= delta
		if _pause <= 0.0:
			# One at a time, because a Toon takes a moment to load.
			_pause = 0.4
			_welcome(_waiting.pop_front())
	var now := Time.get_unix_time_from_system()
	var spell := int(now / _SPELL)
	if spell != _spell:
		_spell = spell
		for person in _people:
			person["leg"] = {}
	var into := now - float(spell) * _SPELL
	for person in _people:
		if (person["leg"] as Dictionary).is_empty():
			_leave_cannon(person)
			var leg := _plan_leg(person, spell)
			person["leg"] = leg
			person["last"] = leg["to"]
			person["last_spell"] = spell
			person["goes"] = []
			for mark: String in ["fired", "thud", "skip"]:
				person[mark] = -1
			_live(person, into, delta)
			# One route a frame is plenty. The rest hold still until theirs.
			break
		_live(person, into, delta)


func _welcome(seat: int) -> void:
	var actor := ToonActor.new()
	actor.name = "Resident%d" % seat
	actor.set_meta("at_home", true)
	add_child(actor)
	actor.show_style(ToonStyle.from_dict(look_of(seat)))
	var worn: Variant = _VISIT.resident(seat).get("worn", {}) if _VISIT.visiting() else _CLOSET.accessories_of(_VISIT.av_in(seat))
	actor.wear_accessories(worn if worn is Dictionary else {})
	# These are not in the everyday set, and have to be read before the first pose.
	for clip in _EXTRA:
		actor.ensure_clip(clip)
	_people.append({"seat": seat, "actor": actor, "leg": {}, "clip": "", "fresh": true, "hello": 0.0, "wave": -1.0, "last": [], "last_spell": -9, "goes": [], "fired": -1, "thud": -1, "skip": -1})


func _tag(person: Dictionary) -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	var board := toon.find_child("Nametags", true, false) if toon != null else null
	if board != null and board.has_method("add"):
		board.call("add", person["actor"], _VISIT.name_in(int(person["seat"])), "npc")
		person["tagged"] = true


## Which thing everybody is doing in one spell. Nobody picks a taken place.
func _choice(seat: int, spell: int) -> Array:
	var taken: Array[int] = []
	var busy: Array[int] = []
	var renting := _CANNON.rented()
	for other in _VISIT.SEATS:
		if other == _VISIT.yard_seat() or not _VISIT.lived_in(other):
			continue
		if renting and absi(hash("cannon %d:%d" % [_VISIT.av_in(other), spell])) % 10 < _GUNNERS:
			var which := absi(hash("which %d:%d" % [_VISIT.av_in(other), spell])) % _CANNON.count()
			while busy.has(which):
				which = (which + 1) % _CANNON.count()
			busy.append(which)
			if other == seat:
				return _cannon_spot(which)
			continue
		var pick := absi(hash("%d:%d" % [_VISIT.av_in(other), spell])) % _spots.size()
		while taken.has(pick) or (int(_spots[pick][4]) >= 0 and int(_spots[pick][4]) != other):
			pick = (pick + 1) % _spots.size()
		taken.append(pick)
		if other == seat:
			return _spots[pick]
	return _spots[0]


## Beside a cannon and out of the way of its barrel, facing it.
static func _cannon_spot(which: int) -> Array:
	var drop := _CANNON.drop(which)
	var at := Vector2(drop.x, -drop.y)
	var back := Vector2(sin(deg_to_rad(drop.w)), cos(deg_to_rad(drop.w)))
	var best := at + back * 5.0
	var best_gap := INF
	var middle := Vector2i(((at - _corner) / _step).round())
	for x in range(middle.x - 4, middle.x + 5):
		for z in range(middle.y - 4, middle.y + 5):
			var cell := Vector2i(x, z)
			if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
				continue
			var spot := _corner + Vector2(cell) * _step
			var gap := spot.distance_to(at + back * 5.0)
			if gap < best_gap and spot.distance_to(at) > 3.4:
				best_gap = gap
				best = spot
	var look := at - best
	return ["cannon", best.x, best.y, rad_to_deg(atan2(-look.x, -look.y)) - 180.0, -1, which]


func _plan_leg(person: Dictionary, spell: int) -> Dictionary:
	var seat := int(person["seat"])
	# Where they really are, since cannons can come and go in between.
	var from: Array = person["last"] if int(person["last_spell"]) == spell - 1 else _choice(seat, spell - 1)
	var to := _choice(seat, spell)
	var path := PackedVector2Array()
	if from != to:
		path = _route(Vector2(float(from[1]), float(from[2])), Vector2(float(to[1]), float(to[2])))
		# A seat is hopped onto, from beside it.
		if not _sits(from):
			path.insert(0, Vector2(float(from[1]), float(from[2])))
		if not _sits(to):
			path.append(Vector2(float(to[1]), float(to[2])))
	var marks := PackedFloat32Array()
	var far := 0.0
	for index in path.size():
		if index > 0:
			far += path[index].distance_to(path[index - 1])
		marks.append(far)
	var speed := _STROLL if far / _STROLL <= _TRAVEL else maxf(_RUN, far / _TRAVEL)
	if String(to[0]) == "cannon":
		# They can't wait to get there, and a go takes a while.
		speed = maxf(_RUN, far / _TRAVEL)
	return {"from": from, "to": to, "path": path, "marks": marks, "far": far, "speed": speed, "still": from == to}


static func _sits(spot: Array) -> bool:
	return _SEATS.has(String(spot[0])) or String(spot[0]) == "swing"


static func _route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var cells := _grid.get_id_path(_open_cell(from), _open_cell(to))
	var points := PackedVector2Array()
	for index in cells.size():
		# Only the corners matter.
		if index > 0 and index < cells.size() - 1 and cells[index] - cells[index - 1] == cells[index + 1] - cells[index]:
			continue
		points.append(_corner + Vector2(cells[index]) * _step)
	# Two passes of cutting each corner turn the squares into a stroll.
	for _pass in 2:
		if points.size() < 3:
			break
		var soft := PackedVector2Array([points[0]])
		for index in points.size() - 1:
			var a := points[index]
			var b := points[index + 1]
			var cut := minf(0.25, 2.0 / maxf(a.distance_to(b), 0.01))
			soft.append(a.lerp(b, cut))
			soft.append(b.lerp(a, cut))
		soft.append(points[points.size() - 1])
		points = soft
	return points


static func _open_cell(at: Vector2) -> Vector2i:
	var middle := Vector2i(((at - _corner) / _step).round())
	var best := middle
	var best_gap := INF
	for x in range(middle.x - 4, middle.x + 5):
		for z in range(middle.y - 4, middle.y + 5):
			var cell := Vector2i(x, z)
			if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
				continue
			var gap := (_corner + Vector2(cell) * _step).distance_squared_to(at)
			if gap < best_gap:
				best_gap = gap
				best = cell
	return best


func _live(person: Dictionary, into: float, delta: float) -> void:
	var actor := person["actor"] as ToonActor
	var leg: Dictionary = person["leg"]
	var from: Array = leg["from"]
	var to: Array = leg["to"]
	var still := bool(leg["still"])
	var down := _HOP if _sits(from) and not still else 0.0
	var going := 0.0 if still else float(leg["far"]) / float(leg["speed"])
	var up := _HOP if _sits(to) and not still else 0.0
	var fresh := bool(person["fresh"])
	if into < down:
		_hop(person, from, (leg["path"] as PackedVector2Array)[0], 1.0 - into / _HOP)
	elif into < down + going:
		_drop_pole(person)
		_rest(person)
		var way := _along(leg, (into - down) * float(leg["speed"]))
		_stand(actor, way[0], fresh)
		_turn(actor, rad_to_deg(atan2(-(way[1] as Vector2).x, -(way[1] as Vector2).y)), 1.0 if fresh else 1.0 - exp(-9.0 * delta))
		actor.set_locomotion(float(leg["speed"]), false, false, delta)
	elif into < down + going + up:
		var path: PackedVector2Array = leg["path"]
		_hop(person, to, path[path.size() - 1], (into - down - going) / _HOP)
	elif _sits(to):
		_sit(person, to)
	elif String(to[0]) == "cannon":
		_shoot(person, to, into - down - going, _SPELL - down - going, delta)
	else:
		_do(person, to, into - down - going, delta)
	person["fresh"] = false
	if not person.has("tagged"):
		_tag(person)


## Where they are on the way, and which way they are going.
func _along(leg: Dictionary, far: float) -> Array:
	var path: PackedVector2Array = leg["path"]
	var marks: PackedFloat32Array = leg["marks"]
	var next := clampi(marks.bsearch(far, false), 1, path.size() - 1)
	var long := maxf(marks[next] - marks[next - 1], 0.001)
	return [path[next - 1].lerp(path[next], clampf((far - marks[next - 1]) / long, 0.0, 1.0)), path[next] - path[next - 1]]


func _do(person: Dictionary, spot: Array, spent: float, delta: float) -> void:
	var actor := person["actor"] as ToonActor
	_stand(actor, Vector2(float(spot[1]), float(spot[2])), bool(person["fresh"]))
	var facing := float(spot[3]) + 180.0
	if String(spot[0]) == "fish":
		_turn(actor, facing, 1.0 - exp(-6.0 * delta))
		_fish(person, spent)
		return
	_drop_pole(person)
	if _greets(person, delta):
		return
	_turn(actor, facing, 1.0 if bool(person["fresh"]) else 1.0 - exp(-6.0 * delta))
	var acts: Array = _ACTS.get(String(spot[0]), ["think"])
	var clip := String(acts[int(spent / _BEAT) % acts.size()])
	var time := fposmod(spent, _BEAT) - 1.0
	if time >= 0.0 and time < actor.action_length(clip):
		_pose(person, clip, time)
	else:
		_rest(person)


# ---- The cannons ----

## One go after another for as long as there is time to get back before the spell ends.
func _shoot(person: Dictionary, spot: Array, spent: float, time: float, delta: float) -> void:
	var yard := get_parent().get_node_or_null("EstateCannons")
	if yard == null or yard.is_queued_for_deletion():
		_leave_cannon(person)
		_do(person, spot, spent, delta)
		return
	var goes: Array = person["goes"]
	var at := 0.0
	var number := 0
	while true:
		if number >= goes.size():
			var next := _plan_go(int(person["seat"]), spot, number, yard)
			if next.is_empty() or at + float(next["long"]) > time:
				next = {"long": INF}
			goes.append(next)
		var long := float((goes[number] as Dictionary)["long"])
		if spent < at + long:
			break
		at += long
		number += 1
	var go: Dictionary = goes[number]
	var actor := person["actor"] as ToonActor
	var which := int(spot[5])
	var into := spent - at
	if not go.has("yaw") or int(person["skip"]) == number:
		_leave_cannon(person)
		_do(person, spot, spent, delta)
		return
	if into < _LOOK_AT:
		_leave_cannon(person)
		# Somebody else's turn.
		person["skip"] = number if bool(yard.call("taken", which)) and into > _LOOK_AT - 0.3 else -1
		_do(person, spot, 0.0, delta)
		return
	into -= _LOOK_AT
	_drop_pole(person)
	var yaw := float(go["yaw"])
	var pitch := float(go["pitch"])
	var barrel := yard.call("barrel_at", which) as Node3D
	var foot := Vector3(float(spot[1]), _ground_at(Vector2(float(spot[1]), float(spot[2]))), float(spot[2]))
	if into < _CLIMB + _AIM and person.get("rider") == null and bool(yard.call("taken", which)):
		person["skip"] = number
		return
	if into < _CLIMB:
		yard.call("lend", which, 0.0, 15.0)
		_pose(person, "sit-start", actor.action_length("sit-start") * into / _CLIMB)
		_turn(actor, float(spot[3]) + 180.0, 1.0)
		var up := into / _CLIMB
		actor.global_position = foot.lerp(yard.call("mouth_at", which) - Vector3.UP * 2.0, smoothstep(0.0, 1.0, up)) + Vector3.UP * sin(up * PI) * 2.5
		return
	into -= _CLIMB
	var rider := _riding(person)
	if into < _AIM:
		# A look around on the way to where they mean to fire.
		var turn := smoothstep(0.1, 0.85, into / _AIM)
		var lean := smoothstep(0.3, 0.95, into / _AIM)
		yard.call("lend", which, yaw * turn, lerpf(15.0, pitch, lean))
		actor.set_locomotion(0.0, false, false, delta)
		rider.in_barrel(barrel)
		return
	into -= _AIM
	if int(person["fired"]) != number:
		person["fired"] = number
		if into < 0.5:
			yard.call("bang", which)
	var heading := _CANNON.drop(which).w + yaw
	var flight := float(go["flight"])
	if into < flight:
		var first: Vector3 = go["first"]
		var vel := first + Vector3.DOWN * 32.0 * into
		var spot_now := (go["from"] as Vector3) + first * into + Vector3.DOWN * 16.0 * into * into
		rider.fly(spot_now, heading, rad_to_deg(atan2(vel.y, Vector2(vel.x, vel.z).length())), into, _ground_at(Vector2(spot_now.x, spot_now.z)))
		return
	into -= flight
	var land: Vector3 = go["land"]
	if int(person["thud"]) != number:
		person["thud"] = number
		if into < 0.5:
			yard.call("thud", land)
	if into < _HEAD_DOWN:
		rider.crash(land, heading, into)
		return
	into -= _HEAD_DOWN
	_leave_cannon(person)
	var path: PackedVector2Array = go["path"]
	if into < _CHEER:
		_stand(actor, Vector2(land.x, land.z), true)
		_turn(actor, heading, 1.0)
		_pose(person, "victory" if number % 2 == 0 else "happy", minf(into, actor.action_length("happy")))
		return
	into -= _CHEER
	_rest(person)
	var way := _along(go, into * _RUN)
	_stand(actor, way[0], false)
	_turn(actor, rad_to_deg(atan2(-(way[1] as Vector2).x, -(way[1] as Vector2).y)), 1.0 - exp(-9.0 * delta))
	actor.set_locomotion(_RUN if path.size() > 1 else 0.0, false, false, delta)


## A shot that comes down somewhere they can walk back from, and hits nothing on the way.
func _plan_go(seat: int, spot: Array, number: int, yard: Node) -> Dictionary:
	var which := int(spot[5])
	for attempt in 40:
		var dice := absi(hash("shot %d:%d:%d:%d" % [_VISIT.av_in(seat), _spell, number, attempt]))
		var yaw := float(dice % 90) - 45.0
		@warning_ignore("integer_division")
		var pitch := 42.0 + float((dice / 90) % 40)
		var from := _mouth(which, yaw, pitch, yard)
		var first := _CANNON.shot(which, yaw, pitch)
		var flight := _fly_time(from, first, yard)
		if flight <= 0.0:
			continue
		var land := from + first * flight + Vector3.DOWN * 16.0 * flight * flight
		var flat := Vector2(land.x, land.z)
		var cell := Vector2i(((flat - _corner) / _step).round())
		if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
			continue
		land.y = _ground_at(flat)
		var home := Vector2(float(spot[1]), float(spot[2]))
		var path := _route(flat, home)
		if path.is_empty() or path[path.size() - 1].distance_to(home) > 3.0:
			continue
		path.insert(0, flat)
		path.append(home)
		var marks := PackedFloat32Array()
		var far := 0.0
		for index in path.size():
			if index > 0:
				far += path[index].distance_to(path[index - 1])
			marks.append(far)
		var long := _LOOK_AT + _CLIMB + _AIM + flight + _HEAD_DOWN + _CHEER + far / _RUN
		return {"yaw": yaw, "pitch": pitch, "from": from, "first": first, "flight": flight, "land": land, "path": path, "marks": marks, "long": long}
	return {}


## Where the mouth of the barrel will be once the cannon has turned.
func _mouth(which: int, yaw: float, pitch: float, yard: Node) -> Vector3:
	var rig := yard.call("rig_at", which) as Node3D
	var barrel := yard.call("barrel_at", which) as Node3D
	# The barrel pivots over the middle of its cannon.
	var pivot := barrel.global_position
	var reach := pivot.distance_to(yard.call("mouth_at", which))
	return Vector3(rig.global_position.x, pivot.y, rig.global_position.z) + _CANNON.shot(which, yaw, pitch).normalized() * reach


## Seconds until the ground, or 0 when something else is hit first.
func _fly_time(from: Vector3, first: Vector3, yard: Node) -> float:
	var space := get_world_3d().direct_space_state
	var body := get_parent().get_node_or_null("Player") as CollisionObject3D
	var before := from
	for step in range(1, 90):
		var time := float(step) * 0.075
		var at := from + first * time + Vector3.DOWN * 16.0 * time * time
		if bool(yard.call("in_the_way", at)):
			return 0.0
		var query := PhysicsRayQueryParameters3D.create(before, at)
		if body != null:
			query.exclude = [body.get_rid()]
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			if (hit["normal"] as Vector3).y < 0.6 or first.y - 32.0 * time > 0.0 or String(yard.call("_hit_kind", hit["collider"])) != "land":
				return 0.0
			var spot: Vector3 = hit["position"]
			return time - 0.075 * spot.distance_to(at) / maxf(before.distance_to(at), 0.01)
		before = at
	return 0.0


func _riding(person: Dictionary) -> _RIDER:
	if person.get("rider") == null:
		_rest(person)
		var actor := person["actor"] as ToonActor
		person["rider"] = _RIDER.new(actor, ToonStyle.from_dict(look_of(int(person["seat"]))).avatar_height())
	return person["rider"]


func _leave_cannon(person: Dictionary) -> void:
	var rider := person.get("rider") as _RIDER
	if rider != null:
		rider.let_go(float((person["actor"] as ToonActor).get_meta("heading", 0.0)))
	person.erase("rider")


## Somebody who walks up gets a wave.
func _greets(person: Dictionary, delta: float) -> bool:
	person["hello"] = maxf(float(person["hello"]) - delta, 0.0)
	var actor := person["actor"] as ToonActor
	var body := get_parent().get_node_or_null("Player") as Node3D
	if body == null:
		return false
	var away := body.global_position - actor.global_position
	away.y = 0.0
	var wave := float(person["wave"])
	if wave < 0.0:
		if float(person["hello"]) > 0.0 or away.length() > _HELLO:
			return false
		person["hello"] = _HELLO_AGAIN
		wave = 0.0
	wave += delta
	if wave >= actor.action_length("wave"):
		person["wave"] = -1.0
		return false
	person["wave"] = wave
	_turn(actor, rad_to_deg(atan2(-away.x, -away.z)), 1.0 - exp(-9.0 * delta))
	_pose(person, "wave", wave)
	return true


## A cast, a long wait, and in it comes again.
func _fish(person: Dictionary, spent: float) -> void:
	var actor := person["actor"] as ToonActor
	if not is_instance_valid(person.get("pole")):
		var pole := (load(_POLE) as PackedScene).instantiate() as Node3D
		var hand := actor.find_child("def_joint_right_hold", true, false)
		(hand if hand != null else actor).add_child(pole)
		person["pole"] = pole
	var cast := actor.action_length("cast")
	var end := actor.action_length("fish-end")
	var wait := 20.0
	var time := fposmod(spent, cast + wait + end)
	if time < cast:
		_pose(person, "cast", time)
	elif time < cast + wait:
		_pose(person, "fish-neutral", fposmod(time - cast, maxf(actor.action_length("fish-neutral"), 0.1)))
	else:
		_pose(person, "fish-end", time - cast - wait)


func _drop_pole(person: Dictionary) -> void:
	if is_instance_valid(person.get("pole")):
		(person["pole"] as Node).queue_free()
	person.erase("pole")


func _sit(person: Dictionary, spot: Array) -> void:
	_drop_pole(person)
	var actor := person["actor"] as ToonActor
	var length := maxf(actor.action_length("sit"), 0.1)
	_turn(actor, float(spot[3]) + 180.0, 1.0)
	_pose(person, "sit", fposmod(Time.get_unix_time_from_system(), length))
	_settle(actor, _seat_point(spot))


func _hop(person: Dictionary, spot: Array, ground: Vector2, up: float) -> void:
	var actor := person["actor"] as ToonActor
	_turn(actor, float(spot[3]) + 180.0, 1.0)
	_pose(person, "sit-start", actor.action_length("sit-start") * clampf(up, 0.0, 1.0))
	_settle(actor, _seat_point(spot))
	var seated := actor.global_position
	var foot := Vector3(ground.x, _ground_at(ground), ground.y)
	actor.global_position = foot.lerp(seated, smoothstep(0.0, 1.0, up)) + Vector3.UP * sin(clampf(up, 0.0, 1.0) * PI) * 0.8


func _seat_point(spot: Array) -> Vector3:
	var at := Vector2(float(spot[1]), float(spot[2]))
	if String(spot[0]) == "swing":
		var yard := get_parent().get_node_or_null("EstateYard")
		var swing: Node3D = yard.call("swing_seat", Vector3(at.x, 8.0, at.y)) if yard != null else null
		if swing != null:
			return swing.to_global(Vector3(0.0, -6.35, 0.0))
	return Vector3(at.x, _ground_at(at) + float(_SEATS.get(String(spot[0]), 1.7)), at.y)


## Short legs or long, the hips go on the seat.
func _settle(actor: ToonActor, seat: Vector3) -> void:
	var hips := actor.find_child("joint_hips", true, false) as Node3D
	var from := hips.global_position if hips != null else actor.global_position + Vector3.UP * 1.5
	actor.global_position += seat + Vector3.UP * 0.25 - from


func _pose(person: Dictionary, clip: String, time: float) -> void:
	var actor := person["actor"] as ToonActor
	if String(person["clip"]) != clip:
		_rest(person)
		person["clip"] = clip
	actor.pose_action(clip, time)


func _rest(person: Dictionary) -> void:
	if String(person["clip"]) == "":
		return
	(person["actor"] as ToonActor).end_action(String(person["clip"]))
	person["clip"] = ""


func _stand(actor: ToonActor, at: Vector2, fresh: bool) -> void:
	var high := _ground_at(at) if fresh else _step_at(at, actor.global_position.y)
	actor.global_position = Vector3(at.x, high, at.y)


func _turn(actor: ToonActor, heading: float, weight: float) -> void:
	var now: float = actor.get_meta("heading", heading)
	now = rad_to_deg(lerp_angle(deg_to_rad(now), deg_to_rad(heading), weight))
	actor.set_meta("heading", now)
	var size := actor.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)).rotated(Vector3.UP, deg_to_rad(now))
	actor.transform.basis = upright.scaled(Vector3.ONE * size)


## The ground under somebody walking. It starts at their head, under any branches.
func _step_at(at: Vector2, high: float) -> float:
	var hit := _ray(Vector3(at.x, high + 3.0, at.y), [])
	return (hit["position"] as Vector3).y if not hit.is_empty() else _ground_at(at)


## The lowest thing there is, which is the yard and not a bench or a tree.
func _ground_at(at: Vector2) -> float:
	var skip: Array[RID] = []
	var found := 0.0
	for _look in 6:
		var hit := _ray(Vector3(at.x, 60.0, at.y), skip)
		if hit.is_empty():
			break
		found = (hit["position"] as Vector3).y
		skip.append(hit["rid"])
	return found


func _ray(from: Vector3, skip: Array[RID]) -> Dictionary:
	var body := get_parent().get_node_or_null("Player") as CollisionObject3D
	var without := skip.duplicate()
	if body != null:
		without.append(body.get_rid())
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, Vector3(from.x, -20.0, from.z), 1, without))
