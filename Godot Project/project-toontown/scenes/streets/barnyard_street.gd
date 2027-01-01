extends "res://scenes/streets/farm_street.gd"

## Barnyard Boulevard, zone 7100, from Funny Farm to Sleep Street.
## The road, gardens and barns are one model. The shops, hay and flower beds are
## placed from barnyard_street.json, which also lists what is solid.
## Cogs from a taken shop come and go through the outhouses, since there are no
## side doors here. barnyard_boulevard_buildings.json says which one.

const _PLAN := "res://assets/neighborhoods/funny_farm/barnyard_new/barnyard_street.json"
const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
const _SEAMS := preload("res://scenes/streets/curb_seams.gd")
## How far the painted pond reaches, once around from east.
const _POND_RIM: PackedFloat32Array = [27.1, 26.4, 25.7, 25.2, 25.3, 26.1, 27.3, 28.5, 29.1, 28.9, 28.1, 27.1, 26.3, 25.9, 26.0, 26.3, 26.5, 26.6, 26.5, 26.6, 26.9, 27.6, 28.3, 28.8, 28.7, 27.9, 26.7, 25.5, 24.9, 25.1, 25.9, 26.9, 27.7, 28.1, 28.0, 27.7, 27.5, 27.4, 27.5, 27.4]
## Preloaded, so the tunnel trip loads them in the background.
const _GROUND := preload("res://assets/neighborhoods/funny_farm/barnyard_new/barnyard_street.glb")
const _OUTHOUSE := preload("res://assets/neighborhoods/funny_farm/barnyard_new/outhouse.glb")
const _OUTHOUSE_DOOR := preload("res://assets/neighborhoods/funny_farm/barnyard_new/outhouse_door.glb")
const _MODELS := {
	"hay": preload("res://assets/neighborhoods/funny_farm/FF_Haybale.glb"),
	"flowers": preload("res://assets/neighborhoods/funny_farm/FF_Flowers.glb"),
	"bigmill": preload("res://assets/neighborhoods/funny_farm/FF_Windmill.glb"),
	"hq": preload("res://assets/neighborhoods/funny_farm/FF_ToonHQ.glb"),
	"apple-orchard": preload("res://assets/neighborhoods/funny_farm/street_buildings/apple-orchard.glb"),
	"beehive-honey-stand": preload("res://assets/neighborhoods/funny_farm/street_buildings/beehive-honey-stand.glb"),
	"carrot-root-cellar": preload("res://assets/neighborhoods/funny_farm/street_buildings/carrot-root-cellar.glb"),
	"chicken-roof": preload("res://assets/neighborhoods/funny_farm/street_buildings/chicken-roof.glb"),
	"corn-crib": preload("res://assets/neighborhoods/funny_farm/street_buildings/corn-crib.glb"),
	"farm-parcel": preload("res://assets/neighborhoods/funny_farm/street_buildings/farm-parcel.glb"),
	"farm-tool-shed": preload("res://assets/neighborhoods/funny_farm/street_buildings/farm-tool-shed.glb"),
	"flour-bakery": preload("res://assets/neighborhoods/funny_farm/street_buildings/flour-bakery.glb"),
	"flower-bulb": preload("res://assets/neighborhoods/funny_farm/street_buildings/flower-bulb.glb"),
	"greenhouse": preload("res://assets/neighborhoods/funny_farm/street_buildings/greenhouse.glb"),
	"jam-shop": preload("res://assets/neighborhoods/funny_farm/street_buildings/jam-shop.glb"),
	"milk-can": preload("res://assets/neighborhoods/funny_farm/street_buildings/milk-can.glb"),
	"pickle-barrel": preload("res://assets/neighborhoods/funny_farm/street_buildings/pickle-barrel.glb"),
	"produce-market": preload("res://assets/neighborhoods/funny_farm/street_buildings/produce-market.glb"),
	"pumpkin-pie": preload("res://assets/neighborhoods/funny_farm/street_buildings/pumpkin-pie.glb"),
	"red-barn": preload("res://assets/neighborhoods/funny_farm/street_buildings/red-barn.glb"),
	"seed-packet": preload("res://assets/neighborhoods/funny_farm/street_buildings/seed-packet.glb"),
	"tractor-garage": preload("res://assets/neighborhoods/funny_farm/street_buildings/tractor-garage.glb"),
	"windmill": preload("res://assets/neighborhoods/funny_farm/street_buildings/windmill.glb"),
	"wool-shop": preload("res://assets/neighborhoods/funny_farm/street_buildings/wool-shop.glb"),
}
const _NAMES := "res://assets/neighborhoods/funny_farm/streets/barnyard_boulevard_buildings.json"
## The blank sign on each shop: its center, the room for letters, how far it leans
## and whether it is dark wood, which takes light letters.
const _SIGNS := {
	"red-barn": [Vector3(0, 8.8, 0.16), Vector2(6, 2), 0.026, false],
	"milk-can": [Vector3(0.1, 9.45, 0.32), Vector2(5, 2.4), -0.069, false],
	"corn-crib": [Vector3(0.85, 4.38, 0.35), Vector2(3.3, 0.85), 0, false],
	"apple-orchard": [Vector3(0, 7.1, 0.09), Vector2(5.4, 1.7), 0.017, false],
	"jam-shop": [Vector3(0.05, 7, 0.86), Vector2(5.6, 1.8), 0.057, true],
	"flour-bakery": [Vector3(0, 5.25, -0.04), Vector2(3.5, 1.3), -0.022, false],
	"tractor-garage": [Vector3(0, 13.35, -2.15), Vector2(5.2, 2.2), -0.025, false],
	"beehive-honey-stand": [Vector3(0.05, 6.17, 0.22), Vector2(4, 1.2), -0.023, false],
	"chicken-roof": [Vector3(0.05, 10.3, -0.12), Vector2(4.9, 2.4), -0.095, false],
	"carrot-root-cellar": [Vector3(-0.5, 4.93, 0.02), Vector2(3.6, 1.05), -0.018, false],
	"greenhouse": [Vector3(0, 9.35, 0.87), Vector2(6.4, 2), 0.008, false],
	"pumpkin-pie": [Vector3(0, 6.2, 1.31), Vector2(4.4, 1.3), -0.066, true],
	"farm-tool-shed": [Vector3(-0.05, 5.6, 0.35), Vector2(4.3, 1.1), 0.005, false],
	"windmill": [Vector3(0.2, 4.7, 0.27), Vector2(3, 1), -0.016, false],
	"farm-parcel": [Vector3(-0.05, 6.8, 0.62), Vector2(4.6, 1.5), 0, false],
	"flower-bulb": [Vector3(0, 5.6, 1.46), Vector2(3.6, 1.15), -0.003, false],
	"seed-packet": [Vector3(-0.3, 7.3, 0.46), Vector2(4.5, 1.7), -0.056, false],
	"wool-shop": [Vector3(0.1, 8.2, 0.27), Vector2(4.8, 1.6), 0.058, true],
	"pickle-barrel": [Vector3(-0.1, 8.6, 1.18), Vector2(4.6, 2.4), 0.003, true],
	"produce-market": [Vector3(-0.05, 8.12, -1.77), Vector2(5.6, 2), -0.023, false],
}
## These two are too close together for a Cog building, so that list leaves them out.
const _QUIET_SHOPS := {37: "Root Awakening", 38: "Bright Bulb Ideas"}
const _BANK_TOP := 0.7
const _DOCK_TOP := 0.95
## The outer two units of boardwalk, which make it as wide as the older streets'.
const _EDGE := preload("res://assets/neighborhoods/funny_farm/barnyard_new/boardwalk_edge.glb")
const _EDGE_FAR := 600.0
## The HQ model's front wall, before it is scaled up, and half its doorway.
const _HQ_FRONT := 0.49
const _HQ_HALF := 2.4
const _HQ_HALL := Vector2(17.2, 14.4)


func _zone_name() -> String:
	return "7100"


func _plan_path() -> String:
	return _PLAN


func _names_path() -> String:
	return _NAMES


func _ground() -> PackedScene:
	return _GROUND


func _model(key: String) -> PackedScene:
	return _MODELS.get(key) as PackedScene


func _sign_of(row: Dictionary) -> Array:
	return _SIGNS.get(String(row["m"]), [])


func _quiet_shops() -> Dictionary:
	return _QUIET_SHOPS


func _cog_house() -> PackedScene:
	return _OUTHOUSE


func _cog_house_door() -> PackedScene:
	return _OUTHOUSE_DOOR


func _gates(zone: Node3D) -> void:
	_gate(zone, "linktunnel_ff_7000_DNARoot", "FUNNY FARMS", "PLAYGROUND", Vector3(-71.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0))
	_gate(zone, "linktunnel_dl_9300_DNARoot", "SLEEP STREET", "DONALD'S DREAMLAND", Vector3(61.0, 0.0, 300.0), Vector3(-1.0, 0.0, 0.0))


## The boardwalk's edge, a fisherman on the bank by the west dock, and the door on
## the painted HQ.
func _dress(ground: Node, plan: Dictionary) -> void:
	# The grass is cut into squares, and some stop a hair short of the next one.
	var squares: Array[MeshInstance3D] = []
	for part in ground.find_children("grass_*", "MeshInstance3D", true, false):
		squares.append(part as MeshInstance3D)
	_SEAMS.close(squares)
	_LIQUIDS.lay_pond(self, Vector3(83.0, 0.19, 165.0), _POND_RIM, "funny_farm")
	var edge := _EDGE.instantiate()
	add_child(edge)
	_limit(edge, _EDGE_FAR)
	_fishing(Vector3(50.6, _BANK_TOP, 172.0), 90.0)
	for row: Dictionary in plan["place"]:
		if String(row["m"]) == "hq":
			var at: Array = row["p"]
			var turn := Basis(Vector3.UP, deg_to_rad(float(row["yaw"])))
			var tip := Vector3(at[0], _DECK_TOP, at[2]) + turn * Vector3(0.0, 0.0, _HQ_FRONT * float(row["s"]))
			_toon_hq(tip, float(row["yaw"]), _HQ_HALF, _HQ_HALL)


## The pond's bank and its four docks.
func _more_solid(body: StaticBody3D, plan: Dictionary) -> void:
	var pond: Array = plan["pond"]
	var center := Vector2(pond[0], pond[1])
	var reach := float(pond[2])
	_bank(body, center, reach, _BANK_TOP)
	for turn in 4:
		var way := Vector2.from_angle(PI * 0.5 * float(turn))
		var side := way.orthogonal().abs() * 2.4
		var near := center + way * 18.0
		var far := center + way * (reach - 0.2)
		_ramped(body, Rect2(near.min(far) - side, (near - far).abs() + side * 2.0), _DOCK_TOP)
