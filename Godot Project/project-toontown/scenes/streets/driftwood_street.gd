extends "res://scenes/streets/farm_street.gd"

## Driftwood Drive, zone 1400, between Donald's Dock and Hickory Hollow: a road over
## four islands. It goes through an old wreck, down a boardwalk on the water, past the
## tugboat Toon HQ, and over a drawbridge to where autumn begins. Inky the octopus
## lives in the lagoon in the middle. The land and everything on it are one model with
## the moving parts named. driftwood_street.json places the shops and lists the solids,
## the signs and the docks. tools/driftwood_drive builds it.

const _GROUND := preload("res://assets/neighborhoods/donalds_dock/driftwood/driftwood_street.glb")
const _HQ_MODEL := preload("res://assets/neighborhoods/donalds_dock/driftwood/tug_hq.glb")
const _HUT := preload("res://assets/neighborhoods/donalds_dock/driftwood/hut.glb")
const _HUT_DOOR := preload("res://assets/neighborhoods/donalds_dock/driftwood/hut_door.glb")
const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
const _WOODS := preload("res://scenes/places/acorn_playground.gd")
const _FARM := preload("res://scenes/places/farm_playground.gd")
const _SHOPS := "res://assets/neighborhoods/donalds_dock/driftwood/shops/%s.glb"
const _CREAK := "res://assets/neighborhoods/donalds_dock/audio/dock_creak.ogg"
const _HQ_AT := Vector3(-44.0, 0.0, 78.0)
## Half of the doorway, and how wide and deep the tugboat is.
const _HQ_HALF := 2.8
const _HQ_HALL := Vector2(33.0, 14.5)
## The far islands, Inky and the wreck are always drawn. The rest waits until it is this near.
const _BLOCK_FAR := 380.0
const _ALWAYS: Array[String] = ["land", "inky", "deco_wreck", "drift_sz_water"]

## The drawbridge goes up when nobody is around and is down again before anyone gets
## there. What Toons stand on never moves, so it can't hold anybody up.
const _BRIDGE_NEAR := 48.0
const _BRIDGE_WAIT := 2.5
const _BRIDGE_UP := 0.92
const _BRIDGE_RISE := 2.8
const _BRIDGE_FALL := 0.8

const _TURN_SPEED := 0.7
const _BLINK_TIME := 0.16

var _clock := 0.0
var _inky: Node3D
var _lids: Node3D
var _blink_in := 2.0
var _arms: Array[Dictionary] = []
var _halves: Array[Node3D] = []
var _chains: Array[Node3D] = []
var _bridge := {}
var _raised := 0.0
var _alone := 0.0
var _creak: AudioStreamPlayer3D
## Everything that floats, with where it rests.
var _floats: Array[Dictionary] = []


func _zone_name() -> String:
	return "1400"


func _plan_path() -> String:
	return "res://assets/neighborhoods/donalds_dock/driftwood/driftwood_street.json"


func _names_path() -> String:
	return "res://assets/neighborhoods/donalds_dock/streets/driftwood_drive_buildings.json"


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
	_WOODS.gate(zone, "linktunnel_dd_1000_DNARoot", Vector3(186.0, 0.0, -86.0), Vector3(-1.0, 0.0, 0.0), "DONALD'S DOCK", false)
	_WOODS.gate(zone, "linktunnel_aa_19100_DNARoot", Vector3(186.0, 0.0, 98.0), Vector3(-1.0, 0.0, 0.0), "HICKORY HOLLOW", false)


## The beach is solid as it is drawn, so a Toon can wade. The planks are flat boxes.
func _make_solid(plan: Dictionary) -> void:
	for model in get_children():
		for part in model.get_children():
			if String(part.name).begins_with("ground_"):
				_YARD._mesh_solid(part)
	_FARM._solids(self, plan["woods"])


func _dress(ground: Node, plan: Dictionary) -> void:
	# Where a Toon who teleports here lands, and which way they face.
	set_meta("street_drop", Vector4(160.0, 0.35, -86.0, 90.0))
	ground.set_meta("no_solid", true)
	_LIQUIDS.dress(ground)
	for part in ground.get_children():
		var title := String(part.name)
		if title.begins_with("wob_") or title.begins_with("bob_"):
			var boat := title.begins_with("bob_")
			_floats.append({"node": part, "rest": (part as Node3D).position, "tall": 0.35 if boat else 0.05, "tip": 0.07 if boat else 0.012, "pace": 1.1 if boat else 1.7, "at": _floats.size() * 1.3})
		if not (part is GeometryInstance3D):
			continue
		var shape := part as GeometryInstance3D
		if title in ["land", "drift_sz_water"] or title.begins_with("ground_"):
			shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not _ALWAYS.has(title):
			shape.visibility_range_end = _BLOCK_FAR
	# The farm streets' shops stand on a raised walk. Here everything is on the ground.
	for slot in get_children():
		if slot is Node3D and String(slot.name).begins_with("sb") and String(slot.name).ends_with("_slot"):
			(slot as Node3D).position.y -= _DECK_TOP
	_FARM._pond(self, plan)
	_tugboat()
	for row: Dictionary in plan["label"]:
		_FARM._label(self, row)
	_inky = ground.find_child("inky", true, false) as Node3D
	_lids = ground.find_child("inky_lids", true, false) as Node3D
	if _lids != null:
		_lids.visible = false
	var turns: Array = plan["arms"]
	for index in turns.size():
		var parts: Array[Node3D] = []
		for piece: String in ["low", "mid", "top"]:
			parts.append(ground.find_child("arm_%d_%s" % [index, piece], true, false) as Node3D)
		if not parts.has(null):
			_arms.append({"parts": parts, "yaw": deg_to_rad(float(turns[index]))})
	_bridge = plan["bridge"]
	for index in 2:
		_halves.append(ground.find_child("bridge_%d" % index, true, false) as Node3D)
	for index in 4:
		_chains.append(ground.find_child("chain_%d" % index, true, false) as Node3D)
	if _halves.has(null) or _chains.has(null):
		_halves.clear()
		return
	_creak = AudioStreamPlayer3D.new()
	_creak.stream = load(_CREAK) as AudioStream
	_creak.max_distance = 110.0
	_creak.unit_size = 14.0
	_creak.position = Vector3(25.0, 6.0, 98.0)
	add_child(_creak)
	_set_bridge(0.0)


## Toon HQ. Its own two leaves swing, so the doors are told where they are.
func _tugboat() -> void:
	var model := _HQ_MODEL.instantiate() as Node3D
	model.name = "TugboatHQ"
	model.set_meta("no_solid", true)
	model.position = _HQ_AT
	add_child(model)
	_limit(model, _FAR)
	_toon_hq(_HQ_AT, 0.0, _HQ_HALF, _HQ_HALL)
	for index in 2:
		var door := find_child("door_%d" % index, true, false)
		if door != null:
			door.set_meta("own_leaves", model)
	var words := _words("TOON HQ", Vector2(9.6, 2.1))
	words.name = "HQLetters"
	words.modulate = _CREAM
	words.position = _HQ_AT + Vector3(0.0, 11.3, 0.95)
	add_child(words)


func _process(delta: float) -> void:
	super(delta)
	_clock = fmod(_clock + delta, 3600.0)
	for row in _floats:
		var node: Node3D = row["node"]
		var turn: float = _clock * float(row["pace"]) + float(row["at"])
		node.position.y = (row["rest"] as Vector3).y + sin(turn) * float(row["tall"])
		node.rotation.x = sin(turn * 0.8 + 1.0) * float(row["tip"])
		node.rotation.z = cos(turn * 0.7) * float(row["tip"])
	_play_inky(delta)
	_play_bridge(delta)


## Inky watches the Toon who is playing, blinks, and waves one arm at a time.
func _play_inky(delta: float) -> void:
	if _inky != null:
		_inky.position.y = sin(_clock * 0.8) * 0.5
		var toon := get_parent().get_node_or_null("Player") as Node3D
		if toon != null:
			var way := toon.global_position - _inky.global_position
			_inky.rotation.y = rotate_toward(_inky.rotation.y, atan2(way.x, way.z), delta * _TURN_SPEED)
	if _lids != null:
		_blink_in -= delta
		_lids.visible = _blink_in < _BLINK_TIME
		if _blink_in <= 0.0:
			_blink_in = randf_range(2.0, 5.0)
	var waving := int(_clock / 5.0) % maxi(_arms.size(), 1)
	for index in _arms.size():
		var parts: Array = _arms[index]["parts"]
		var turn := _clock * 1.1 + index * 1.9
		var hello := sin(fmod(_clock, 5.0) / 5.0 * PI) * sin(_clock * 6.5) if index == waving else 0.0
		(parts[0] as Node3D).basis = Basis(Vector3.UP, float(_arms[index]["yaw"])) * Basis(Vector3.RIGHT, -0.12 + sin(turn) * 0.1)
		(parts[1] as Node3D).basis = Basis(Vector3.RIGHT, 0.22 + sin(turn - 0.8) * 0.17) * Basis(Vector3.BACK, hello * 0.18)
		(parts[2] as Node3D).basis = Basis(Vector3.RIGHT, 0.42 + sin(turn - 1.6) * 0.25) * Basis(Vector3.BACK, hello * 0.5)


func _play_bridge(delta: float) -> void:
	if _halves.is_empty():
		return
	_alone = 0.0 if _anyone_near() else _alone + delta
	var goal := 1.0 if _alone > _BRIDGE_WAIT else 0.0
	if goal == _raised:
		return
	if (_raised == 0.0 or _raised == 1.0) and _creak != null and _creak.is_inside_tree():
		_creak.play()
	_raised = move_toward(_raised, goal, delta / (_BRIDGE_RISE if goal > _raised else _BRIDGE_FALL))
	_set_bridge(_raised)


## Toons and Cogs both. Somebody a building away counts, so it is always down in time.
func _anyone_near() -> bool:
	var middle := global_transform * Vector3((float(_bridge["x"][0]) + float(_bridge["x"][1])) * 0.5, 0.0, float(_bridge["z"]))
	var host := get_parent()
	var player := host.get_node_or_null("Player") as Node3D
	if player != null and _flat_gap(player, middle) < _BRIDGE_NEAR:
		return true
	for crowd: String in ["RemoteToons", "StreetSuits"]:
		var holder := host.get_node_or_null(crowd)
		if holder == null:
			continue
		for one in holder.get_children():
			if one is Node3D and _flat_gap(one as Node3D, middle) < _BRIDGE_NEAR:
				return true
	return false


func _flat_gap(one: Node3D, middle: Vector3) -> float:
	return Vector2(one.global_position.x - middle.x, one.global_position.z - middle.z).length()


## Both halves tip up from their own bank, and a chain runs from each turret to its corner.
func _set_bridge(raised: float) -> void:
	var angle := smoothstep(0.0, 1.0, raised) * _BRIDGE_UP
	var wide := float(_bridge["tower"][0])
	var top := float(_bridge["tower"][1])
	for index in 2:
		var way := 1.0 if index == 0 else -1.0
		var half := _halves[index]
		half.rotation.z = angle * way
		for side in 2:
			var across := -1.0 if side == 0 else 1.0
			var low := half.position + half.basis * Vector3(way * float(_bridge["tip"][0]), 0.2, across * float(_bridge["tip"][1]))
			var high := Vector3(half.position.x - way, top, float(_bridge["z"]) + across * (wide - 2.4))
			var along := high - low
			var up := along.normalized()
			var out := up.cross(Vector3.BACK).normalized()
			_chains[index * 2 + side].transform = Transform3D(Basis(out, along, out.cross(up)), low)
