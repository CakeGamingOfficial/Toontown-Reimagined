extends "res://scenes/streets/farm_street.gd"

## Haywire Highway, zone 7200, off the west side of Funny Farm.
## The road and everything beside it are one model with the moving parts named.
## haywire_street.json places the shops and lists the solids, the billboards and
## what spins. Cogs from a taken shop come and go through the tin sheds.
## The pond is on the haystack's south side, past the Tractor Wash sign, with Toon
## HQ across from it. From there the road goes on past the upside-down barn and
## ends, for now, at the World's Largest Ball of Wire.

const _GROUND := preload("res://assets/neighborhoods/funny_farm/haywire/haywire_street.glb")
const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
## How far the painted pond reaches, once around from east.
const _POND_RIM: PackedFloat32Array = [24.1, 23.7, 23.1, 22.7, 22.5, 22.7, 23.3, 24.1, 24.9, 25.6, 25.8, 25.5, 24.9, 24.2, 23.5, 23.1, 23.1, 23.2, 23.5, 23.7, 23.7, 23.7, 23.6, 23.6, 23.9, 24.3, 24.9, 25.3, 25.5, 25.3, 24.7, 23.9, 23.1, 22.4, 22.2, 22.5, 23.1, 23.8, 24.5, 24.9, 24.9, 24.8, 24.5, 24.3, 24.3, 24.3, 24.4, 24.4]
const _SHED := preload("res://assets/neighborhoods/funny_farm/haywire/shed.glb")
const _SHED_DOOR := preload("res://assets/neighborhoods/funny_farm/haywire/shed_door.glb")
const _HQ_DOOR := preload("res://assets/neighborhoods/funny_farm/haywire/hq_door.glb")
const _HQ_LEAF := preload("res://assets/neighborhoods/funny_farm/haywire/hq_door_leaf.glb")
const _HQ_HALL := Vector2(19.0, 15.0)
const _DOCK_TOP := 0.95
const _MODELS := {
	"boot_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/boot_0.glb"),
	"boot_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/boot_1.glb"),
	"boot_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/boot_2.glb"),
	"clock_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/clock_0.glb"),
	"clock_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/clock_1.glb"),
	"cow_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/cow_0.glb"),
	"cow_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/cow_1.glb"),
	"diner_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/diner_0.glb"),
	"diner_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/diner_1.glb"),
	"diner_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/diner_2.glb"),
	"diner_3": preload("res://assets/neighborhoods/funny_farm/haywire/shops/diner_3.glb"),
	"fiddle_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/fiddle_0.glb"),
	"fiddle_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/fiddle_1.glb"),
	"fiddle_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/fiddle_2.glb"),
	"hat_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/hat_0.glb"),
	"hat_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/hat_1.glb"),
	"hat_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/hat_2.glb"),
	"hat_3": preload("res://assets/neighborhoods/funny_farm/haywire/shops/hat_3.glb"),
	"hayhouse_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/hayhouse_0.glb"),
	"hayhouse_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/hayhouse_1.glb"),
	"hayhouse_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/hayhouse_2.glb"),
	"popcorn_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/popcorn_0.glb"),
	"popcorn_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/popcorn_1.glb"),
	"popcorn_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/popcorn_2.glb"),
	"pump_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/pump_0.glb"),
	"pump_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/pump_1.glb"),
	"pump_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/pump_2.glb"),
	"scarecrow_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/scarecrow_0.glb"),
	"scarecrow_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/scarecrow_1.glb"),
	"scarecrow_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/scarecrow_2.glb"),
	"signpost_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/signpost_0.glb"),
	"signpost_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/signpost_1.glb"),
	"signpost_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/signpost_2.glb"),
	"signpost_3": preload("res://assets/neighborhoods/funny_farm/haywire/shops/signpost_3.glb"),
	"teapot_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/teapot_0.glb"),
	"teapot_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/teapot_1.glb"),
	"tires_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/tires_0.glb"),
	"tires_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/tires_1.glb"),
	"tires_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/tires_2.glb"),
	"tires_3": preload("res://assets/neighborhoods/funny_farm/haywire/shops/tires_3.glb"),
	"toolbox_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/toolbox_0.glb"),
	"toolbox_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/toolbox_1.glb"),
	"toolbox_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/toolbox_2.glb"),
	"washtub_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/washtub_0.glb"),
	"washtub_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/washtub_1.glb"),
	"wires_0": preload("res://assets/neighborhoods/funny_farm/haywire/shops/wires_0.glb"),
	"wires_1": preload("res://assets/neighborhoods/funny_farm/haywire/shops/wires_1.glb"),
	"wires_2": preload("res://assets/neighborhoods/funny_farm/haywire/shops/wires_2.glb"),
}

## The hills and fields are always drawn. Everything else waits until it is this near.
const _BLOCK_FAR := 360.0

var _movers: Array[Dictionary] = []
var _clock := 0.0


func _zone_name() -> String:
	return "7200"


func _plan_path() -> String:
	return "res://assets/neighborhoods/funny_farm/haywire/haywire_street.json"


func _names_path() -> String:
	return "res://assets/neighborhoods/funny_farm/streets/haywire_highway_buildings.json"


func _ground() -> PackedScene:
	return _GROUND


func _model(key: String) -> PackedScene:
	return _MODELS.get(key) as PackedScene


func _sign_of(row: Dictionary) -> Array:
	var the_sign: Array = row["sign"]
	return [Vector3(the_sign[0], the_sign[1], the_sign[2]), Vector2(the_sign[3], the_sign[4]), the_sign[5], the_sign[6]]


func _cog_house() -> PackedScene:
	return _SHED


func _cog_house_door() -> PackedScene:
	return _SHED_DOOR


func _gates(zone: Node3D) -> void:
	_gate(zone, "linktunnel_ff_7000_DNARoot", "FUNNY FARMS", "PLAYGROUND", Vector3(-71.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0))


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
	_LIQUIDS.lay_pond(self, Vector3(-54.0, 0.19, 246.0), _POND_RIM, "funny_farm")
	for part in ground.get_children():
		if part is GeometryInstance3D and String(part.name) != "land":
			(part as GeometryInstance3D).visibility_range_end = _BLOCK_FAR
	var stand: Array = plan["pond"]["fisher"]
	_fishing(Vector3(stand[0], stand[1], stand[2]), 0.0)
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


## The baler, the windmills and the ball of wire never stop.
func _process(delta: float) -> void:
	super(delta)
	_clock = fmod(_clock + delta, 1000.0 * TAU)
	for row in _movers:
		var part: Node3D = row["part"]
		var rest: Transform3D = row["rest"]
		if float(row["bob"]) > 0.0:
			part.position.y = rest.origin.y + sin(_clock * 3.0 + float(row["phase"])) * float(row["bob"])
		else:
			part.basis = Basis(row["axis"], fmod(_clock * float(row["speed"]), TAU)) * rest.basis
