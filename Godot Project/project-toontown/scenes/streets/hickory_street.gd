extends "res://scenes/streets/farm_street.gd"

## Hickory Hollow, zone 19100, off the west side of Acorn Acres: a road that winds
## through the woods in one big S. The land and everything beside the road are one
## model with the moving parts named. hickory_street.json places the shops and lists
## the solids, the signs, the docks and the tunnels. tools/hickory_hollow builds it.
## The road goes past the first ten shops, then Toon HQ and the cider mill's pond,
## through the Big Hollow, and around the Nutcracker to the tunnel to Driftwood Drive.

const _GROUND := preload("res://assets/neighborhoods/acorn_playground/hickory/hickory_street.glb")
const _HQ_MODEL := preload("res://assets/neighborhoods/acorn_playground/hickory/hickory_hq.glb")
const _HUT := preload("res://assets/neighborhoods/acorn_playground/hickory/hut.glb")
const _HUT_DOOR := preload("res://assets/neighborhoods/acorn_playground/hickory/hut_door.glb")
const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
const _WOODS := preload("res://scenes/places/acorn_playground.gd")
const _FARM := preload("res://scenes/places/farm_playground.gd")
const _SHOPS := "res://assets/neighborhoods/acorn_playground/hickory/shops/%s.glb"
const _HQ_AT := Vector3(0.0, 0.0, -21.0)
## Half of the doorway, and how wide and deep the pinecone is.
const _HQ_HALF := 2.8
const _HQ_HALL := Vector2(17.0, 19.0)
## The hills are always drawn. Everything else waits until it is this near.
const _BLOCK_FAR := 360.0
const _WHEEL_SPEED := 0.5
## The Nutcracker opens wide, waits, and snaps shut, over and over.
const _CRACK_TIME := 3.6
const _JAW_DROP := 1.25

var _wheel: Node3D
var _jaw: Node3D
var _jaw_rest := 0.0
var _clock := 0.0


func _zone_name() -> String:
	return "19100"


func _plan_path() -> String:
	return "res://assets/neighborhoods/acorn_playground/hickory/hickory_street.json"


func _names_path() -> String:
	return "res://assets/neighborhoods/acorn_playground/streets/hickory_hollow_buildings.json"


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
	_WOODS.gate(zone, "linktunnel_aa_19000_DNARoot", Vector3(150.0, 0.0, -104.0), Vector3(-1.0, 0.0, 0.0), "ACORN ACRES", false)
	_WOODS.gate(zone, "linktunnel_dd_1400_DNARoot", Vector3(-150.0, 0.0, 104.0), Vector3(1.0, 0.0, 0.0), "DRIFTWOOD DRIVE", false)


## The road and the grass are solid as they are drawn, so the pond has a real bank.
func _make_solid(plan: Dictionary) -> void:
	for model in get_children():
		for part in model.get_children():
			if String(part.name).begins_with("ground_"):
				_YARD._mesh_solid(part)
	_FARM._solids(self, plan["woods"])


func _dress(ground: Node, plan: Dictionary) -> void:
	# Where a Toon who teleports here lands, and which way they face.
	set_meta("street_drop", Vector4(130.0, 0.35, -104.0, 90.0))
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
	# The farm streets' shops stand on a raised walk. Here everything is on the ground.
	for slot in get_children():
		if slot is Node3D and String(slot.name).begins_with("sb") and String(slot.name).ends_with("_slot"):
			(slot as Node3D).position.y -= _DECK_TOP
	_FARM._pond(self, plan)
	_pinecone()
	for row: Dictionary in plan["label"]:
		_FARM._label(self, row)
	_wheel = ground.find_child("spin_wheel", true, false) as Node3D
	_jaw = ground.find_child("nut_jaw", true, false) as Node3D
	if _jaw != null:
		_jaw_rest = _jaw.position.y


## Toon HQ. Its own two leaves swing, so the doors are told where they are.
func _pinecone() -> void:
	var model := _HQ_MODEL.instantiate() as Node3D
	model.name = "PineconeHQ"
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
	words.position = _HQ_AT + Vector3(0.0, 11.4, 1.12)
	add_child(words)


## The mill wheel always turns, and the Nutcracker is always hungry.
func _process(delta: float) -> void:
	super(delta)
	_clock = fmod(_clock + delta, _CRACK_TIME * 100.0)
	if _wheel != null:
		_wheel.rotation.x = fmod(_wheel.rotation.x + delta * _WHEEL_SPEED, TAU)
	if _jaw != null:
		var along := fmod(_clock, _CRACK_TIME) / _CRACK_TIME
		var open := smoothstep(0.0, 0.45, along) if along < 0.7 else clampf(1.0 - (along - 0.7) / 0.035, 0.0, 1.0)
		_jaw.position.y = _jaw_rest - _JAW_DROP * open
