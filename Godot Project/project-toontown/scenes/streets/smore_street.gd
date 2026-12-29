extends "res://scenes/streets/farm_street.gd"

## S'more Street, zone 19200, off the south side of Acorn Acres: one ring road round a
## campfire. The land and everything beside the road are one model with the moving parts
## named. smore_street.json places the shops and lists the solids, the signs, the docks
## and the tunnels. tools/smore_street builds it.
## Toon HQ is straight ahead. The road goes through the Tent Tunnel on the east side and
## past Canoe Lake on the west. The tunnel at the far end is boarded up until there is
## somewhere for it to go.

const _GROUND := preload("res://assets/neighborhoods/acorn_playground/smore/smore_street.glb")
const _HQ_MODEL := preload("res://assets/neighborhoods/acorn_playground/smore/smore_hq.glb")
const _HUT := preload("res://assets/neighborhoods/acorn_playground/smore/hut.glb")
const _HUT_DOOR := preload("res://assets/neighborhoods/acorn_playground/smore/hut_door.glb")
const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
const _WOODS := preload("res://scenes/places/acorn_playground.gd")
const _FARM := preload("res://scenes/places/farm_playground.gd")
const _SHOPS := "res://assets/neighborhoods/acorn_playground/smore/shops/%s.glb"
const _HQ_AT := Vector3(0.0, 0.0, -79.0)
const _HQ_YAW := 180.0
## Half of the doorway, and how wide and deep the tower is.
const _HQ_HALF := 2.8
const _HQ_HALL := Vector2(17.0, 17.0)
## The hills are always drawn. Everything else waits until it is this near.
const _BLOCK_FAR := 360.0
## The beaver goes round and round the lake, once in this many seconds.
const _SWIM_TIME := 46.0
const _LAKE := Vector3(-174.0, -1.7, 0.0)
const _SWIM := Vector2(15.0, 42.0)

var _flames: Array[Node3D] = []
var _boats: Array[Node3D] = []
var _toast: Node3D
var _beaver: Node3D
var _tail: Node3D
var _toast_rest := 0.0
var _clock := 0.0

func _zone_name() -> String:
	return "19200"


func _plan_path() -> String:
	return "res://assets/neighborhoods/acorn_playground/smore/smore_street.json"


func _names_path() -> String:
	return "res://assets/neighborhoods/acorn_playground/streets/smore_street_buildings.json"


func _ground() -> PackedScene:
	return _GROUND


func _model(key: String) -> PackedScene:
	return load(_SHOPS % key) as PackedScene


func _sign_of(row: Dictionary) -> Array:
	var the_sign: Array = row["sign"]
	return [Vector3(the_sign[0], the_sign[1], the_sign[2]), Vector2(the_sign[3], the_sign[4]), the_sign[5], the_sign[6]]


func _cog_house() -> PackedScene:
	return _HUT


func _cog_house_door() -> PackedScene:
	return _HUT_DOOR


func _gates(zone: Node3D) -> void:
	_WOODS.gate(zone, "linktunnel_aa_19000_DNARoot", Vector3(0.0, 0.0, -178.0), Vector3(0.0, 0.0, 1.0), "ACORN ACRES", false)
	_WOODS.gate(zone, "smore_far_end", Vector3(0.0, 0.0, 178.0), Vector3(0.0, 0.0, -1.0), "COMING SOON", true)


## The road and the grass are solid as they are drawn, so the water has a real bank.
func _make_solid(plan: Dictionary) -> void:
	for model in get_children():
		for part in model.get_children():
			if String(part.name).begins_with("ground_"):
				_YARD._mesh_solid(part)
	_FARM._solids(self, plan["woods"])


func _dress(ground: Node, plan: Dictionary) -> void:
	# Where a Toon who teleports here lands, and which way they face.
	set_meta("street_drop", Vector4(0.0, 0.35, -158.0, 180.0))
	ground.set_meta("no_solid", true)
	_LIQUIDS.dress(ground)
	for part in ground.get_children():
		if not (part is GeometryInstance3D):
			continue
		var title := String(part.name)
		if title == "land":
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		(part as GeometryInstance3D).visibility_range_end = _BLOCK_FAR
		if title.begins_with("far_") or title.begins_with("ground_"):
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var heights := {}
	for row: Dictionary in plan["place"]:
		heights[int(row["b"])] = float(row["p"][1])
	# The farm streets' shops stand on a raised walk. Here everything is on the ground.
	for slot in get_children():
		if slot is Node3D and String(slot.name).begins_with("sb") and String(slot.name).ends_with("_slot"):
			(slot as Node3D).position.y += float(heights.get(int(String(slot.name).trim_prefix("sb")), 0.0)) - _DECK_TOP
	_FARM._pond(self, plan)
	_headquarters()
	for row: Dictionary in plan["label"]:
		_FARM._label(self, row)
	for index in 3:
		var flame := ground.find_child("fire_%d" % index, true, false) as Node3D
		if flame != null:
			_flames.append(flame)
			if flame is GeometryInstance3D:
				(flame as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var boat := ground.find_child("canoe_%d" % index, true, false) as Node3D
		if boat != null:
			boat.rotation_degrees.y = 70.0 + 35.0 * float(index)
			_boats.append(boat)
	_toast = ground.find_child("big_toast", true, false) as Node3D
	if _toast != null:
		_toast_rest = _toast.position.y
	_beaver = ground.find_child("beaver", true, false) as Node3D
	_tail = ground.find_child("beaver_tail", true, false) as Node3D
	if _beaver != null and _tail != null:
		_tail.reparent(_beaver, false)


## Toon HQ. Its own two leaves swing, so the doors are told where they are.
func _headquarters() -> void:
	var model := _HQ_MODEL.instantiate() as Node3D
	model.name = "StreetHQ"
	model.set_meta("no_solid", true)
	model.position = _HQ_AT
	model.rotation_degrees.y = _HQ_YAW
	add_child(model)
	_limit(model, _FAR)
	_toon_hq(_HQ_AT, _HQ_YAW, _HQ_HALF, _HQ_HALL)
	for index in 2:
		var door := find_child("door_%d" % index, true, false)
		if door != null:
			door.set_meta("own_leaves", model)
	var words := _words("TOON HQ", Vector2(9.6, 2.1))
	words.name = "HQLetters"
	words.modulate = _CREAM
	words.rotation_degrees.y = _HQ_YAW
	words.position = _HQ_AT + Basis(Vector3.UP, deg_to_rad(_HQ_YAW)) * Vector3(0.0, 11.3, 1.05)
	add_child(words)


## The fire flickers, the marshmallow wobbles, the canoes bob and the beaver swims laps.
func _process(delta: float) -> void:
	super(delta)
	_clock = fmod(_clock + delta, _SWIM_TIME * 100.0)
	for index in _flames.size():
		var beat := _clock * (5.0 + 1.7 * float(index))
		_flames[index].scale = Vector3(1.0 + 0.04 * sin(beat * 1.3), 1.0 + 0.1 * sin(beat) + 0.05 * sin(beat * 2.7), 1.0 + 0.04 * cos(beat * 1.1))
	if _toast != null:
		_toast.position.y = _toast_rest + 0.22 * sin(_clock * 1.6)
		_toast.rotation.z = 0.03 * sin(_clock * 1.1)
	for index in _boats.size():
		_boats[index].position.y = _LAKE.y + 0.12 * sin(_clock * 1.4 + float(index) * 2.0)
		_boats[index].rotation.z = 0.05 * sin(_clock * 1.1 + float(index) * 1.7)
	if _beaver != null:
		var turn := _clock / _SWIM_TIME * TAU
		_beaver.position = _LAKE + Vector3(_SWIM.x * cos(turn), 0.1 * sin(_clock * 2.6), _SWIM.y * sin(turn))
		_beaver.rotation.y = atan2(-_SWIM.x * sin(turn), _SWIM.y * cos(turn))
	if _tail != null:
		_tail.rotation.x = 0.22 * sin(_clock * 3.4)
