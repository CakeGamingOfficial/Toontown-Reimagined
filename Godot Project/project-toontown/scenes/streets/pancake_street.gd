extends "res://scenes/streets/farm_street.gd"

## Pancake Pass, zone 19300, off the east side of Acorn Acres: a road that goes round the
## bottom of a hill, winds up it and circles the top. The land and everything beside the
## road are one model with the moving parts named. pancake_street.json places the shops and
## lists the solids, the signs, the docks and the tunnels. tools/pancake_pass builds it.
## Toon HQ is on the low road. The giant stack and Syrup Springs are on top, and the
## Flapjack Flyover goes over the low road to a tunnel that is boarded up until there is
## somewhere for it to go.

const _GROUND := preload("res://assets/neighborhoods/acorn_playground/pancake/pancake_street.glb")
## What fills the hairline gaps in the ground. tools/build_ground_seams.gd makes it.
const _GROUND_SEAMS := preload("res://assets/neighborhoods/acorn_playground/pancake/pancake_street_seams.res")
const _HQ_MODEL := preload("res://assets/neighborhoods/acorn_playground/pancake/pancake_hq.glb")
const _HUT := preload("res://assets/neighborhoods/acorn_playground/pancake/hut.glb")
const _HUT_DOOR := preload("res://assets/neighborhoods/acorn_playground/pancake/hut_door.glb")
const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
const _WOODS := preload("res://scenes/places/acorn_playground.gd")
const _FARM := preload("res://scenes/places/farm_playground.gd")
const _SHOPS := "res://assets/neighborhoods/acorn_playground/pancake/shops/%s.glb"
## The Branch Manager's treehouse. No Cog building ever lands on it. See boss_places.gd.
const _QUIET := {25: "The Branch Office"}
const _HQ_AT := Vector3(5.0, 0.0, 103.0)
const _HQ_YAW := 0.0
## Half of the doorway, and how wide and deep the coffee pot is.
const _HQ_HALF := 2.8
const _HQ_HALL := Vector2(19.0, 19.0)
## The hills are always drawn. Everything else waits until it is this near.
const _BLOCK_FAR := 360.0

var _bottle: Node3D
var _stream: Node3D
var _bottle_rest := 0.0
var _clock := 0.0

func _zone_name() -> String:
	return "19300"


func _plan_path() -> String:
	return "res://assets/neighborhoods/acorn_playground/pancake/pancake_street.json"


func _names_path() -> String:
	return "res://assets/neighborhoods/acorn_playground/streets/pancake_pass_buildings.json"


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
	return _HUT


func _cog_house_door() -> PackedScene:
	return _HUT_DOOR


func _gates(zone: Node3D) -> void:
	_WOODS.gate(zone, "linktunnel_aa_19000_DNARoot", Vector3(-128.0, 0.0, 130.0), Vector3(1.0, 0.0, 0.0), "ACORN ACRES", false)
	_WOODS.gate(zone, "pancake_far_end", Vector3(172.0, 18.0, 0.0), Vector3(-1.0, 0.0, 0.0), "COMING SOON", true)


## The road and the grass are solid as they are drawn, so the water has a real bank.
func _make_solid(plan: Dictionary) -> void:
	for model in get_children():
		for part in model.get_children():
			if String(part.name).begins_with("ground_"):
				_YARD._mesh_solid(part)
	_FARM._solids(self, plan["woods"])


func _dress(ground: Node, plan: Dictionary) -> void:
	# Where a Toon who teleports here lands, and which way they face.
	set_meta("street_drop", Vector4(-108.0, 0.35, 130.0, -90.0))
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
	_fill_seams(ground)
	_FARM._pond(self, plan)
	_headquarters()
	for row: Dictionary in plan["label"]:
		_FARM._label(self, row)
	_bottle = ground.find_child("jolly_bottle", true, false) as Node3D
	if _bottle != null:
		_bottle_rest = _bottle.position.y
	_stream = ground.find_child("syrup_fall", true, false) as Node3D


## The filling is painted with the model's own grass, path and waffle.
func _fill_seams(ground: Node) -> void:
	var paints: Dictionary[String, Material] = {}
	for part in ground.get_children():
		var square := part as MeshInstance3D
		if square == null or square.mesh == null:
			continue
		for surface in square.mesh.get_surface_count():
			var paint := square.get_active_material(surface)
			if paint != null:
				paints[paint.resource_name] = paint
	var seams := MeshInstance3D.new()
	seams.name = "street_seams"
	seams.mesh = _GROUND_SEAMS
	seams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for surface in _GROUND_SEAMS.get_surface_count():
		seams.set_surface_override_material(surface, paints.get(_GROUND_SEAMS.surface_get_name(surface)))
	ground.add_child(seams)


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


## The bottle chuckles, and the syrup it pours swells a little.
func _process(delta: float) -> void:
	super(delta)
	_clock = fmod(_clock + delta, 600.0)
	if _bottle != null:
		_bottle.rotation.z = 0.02 * sin(_clock * 1.7)
		_bottle.position.y = _bottle_rest + 0.12 * absf(sin(_clock * 3.4))
	if _stream != null:
		_stream.scale.x = 1.0 + 0.05 * sin(_clock * 2.2)
