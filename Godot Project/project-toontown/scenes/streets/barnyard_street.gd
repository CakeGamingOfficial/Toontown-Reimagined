extends Node3D

## Barnyard Boulevard, zone 7100, from Funny Farm to Sleep Street.
## The road, gardens and barns are one model. The shops, hay and flower beds are
## placed from barnyard_street.json, which also lists what is solid.
## Cogs from a taken shop come and go through the outhouses, since there are no
## side doors here. barnyard_boulevard_buildings.json says which one.
## This node sits under the street scene as Geometry. It is ready before the
## street is, so the tunnels are here when the toon looks for them.

const _PLAN := "res://assets/neighborhoods/funny_farm/barnyard_new/barnyard_street.json"
## Preloaded, so the tunnel trip loads them in the background.
const _GROUND := preload("res://assets/neighborhoods/funny_farm/barnyard_new/barnyard_street.glb")
const _OUTHOUSE := preload("res://assets/neighborhoods/funny_farm/barnyard_new/outhouse.glb")
const _OUTHOUSE_DOOR := preload("res://assets/neighborhoods/funny_farm/barnyard_new/outhouse_door.glb")
const _OPEN_SFX := preload("res://assets/interiors/hq/Door_Open_1.ogg")
const _CLOSE_SFX := preload("res://assets/interiors/hq/Door_Close_1.ogg")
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
const _YARD := preload("res://scenes/places/farm_yard.gd")
const _LINK := preload("res://scenes/places/farm_link.gd")
## Small things stop drawing this far away.
const _NEAR := {"hay": 150.0, "flowers": 120.0}
const _FAR := 300.0
## Taller than a toon can jump.
const _WALL_TOP := 20.0
const _DECK_TOP := 0.45
const _BANK_TOP := 0.7
const _DOCK_TOP := 0.95
const _DOOR_HINGE := Vector3(-2.3, 0.3, -0.1)
const _DOOR_WIDE := -115.0
## How close a Cog is to the seat while the door stays open.
const _DOOR_REACH := 7.5
## A suit building's width before it is squeezed to the lot.
const _TOWER_WIDE := 30.0
const _TOWER_SQUEEZE := 0.543667

var _outhouses: Array[Dictionary] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PLAN))
	if not (parsed is Dictionary):
		push_error("Barnyard Boulevard's layout did not load.")
		return
	var plan: Dictionary = parsed
	add_child(_GROUND.instantiate())
	_place(plan["place"])
	_make_solid(plan)
	_place_outhouses(plan["outhouse"])
	# A tunnel takes its own zone from the first numbered node above it.
	var zone := Node3D.new()
	zone.name = "7100"
	add_child(zone)
	_gate(zone, "linktunnel_ff_7000_DNARoot", "FUNNY FARMS", "PLAYGROUND", Vector3(-71.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0))
	_gate(zone, "linktunnel_dl_9300_DNARoot", "SLEEP STREET", "DONALD'S DREAMLAND", Vector3(61.0, 0.0, 300.0), Vector3(-1.0, 0.0, 0.0))


func _place(rows: Array) -> void:
	for row: Dictionary in rows:
		var key := String(row["m"])
		var scene := _MODELS.get(key) as PackedScene
		if scene == null:
			continue
		var node := scene.instantiate() as Node3D
		var holder := Node3D.new()
		holder.name = "farm_" + key
		if row.has("b"):
			# This is the name a street building goes by, so Cogs can take it.
			holder.name = "tb%d_toon_landmark_farm_%s" % [int(row["b"]), key.replace("-", "_")]
		add_child(holder, true)
		var at: Array = row["p"]
		holder.position = Vector3(at[0], at[1], at[2])
		holder.rotation_degrees.y = float(row["yaw"])
		holder.scale = Vector3.ONE * float(row["s"])
		holder.add_child(node)
		_limit(holder, float(_NEAR.get(key, _FAR)))
		if row.has("b"):
			_lot(holder, int(row["b"]), float(row["w"]), float(row["d"]))


## The shop's own solid, and the spot a Cog building stands on when it lands.
func _lot(shop: Node3D, block: int, wide: float, deep: float) -> void:
	var body := StaticBody3D.new()
	body.name = "LandmarkSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	shop.add_child(body)
	_box(body, Vector3(0.0, _WALL_TOP * 0.5, -deep * 0.5 - 0.05), Vector3(wide, _WALL_TOP, deep - 0.1))
	var squeeze := maxf(_TOWER_SQUEEZE, wide / _TOWER_WIDE)
	var slot := Node3D.new()
	slot.name = "sb%d_slot" % block
	add_child(slot)
	# A slot keeps its height on Z, the way the street files store it.
	var turn := Basis(Vector3.UP, shop.rotation.y)
	var stand := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))
	var corner := shop.position + turn * Vector3(-_TOWER_WIDE * 0.5 * squeeze, 0.0, -2.0)
	corner.y = _DECK_TOP
	slot.transform = Transform3D(turn * stand * Basis.from_scale(Vector3(squeeze, 1.0, 1.0)), corner)


func _place_outhouses(rows: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "OuthouseSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for row: Dictionary in rows:
		var at: Array = row["p"]
		var house := _OUTHOUSE.instantiate() as Node3D
		house.name = "Outhouse"
		add_child(house, true)
		house.position = Vector3(at[0], at[1], at[2])
		house.rotation_degrees.y = float(row["yaw"])
		var door := _OUTHOUSE_DOOR.instantiate() as Node3D
		door.name = "Door"
		door.position = _DOOR_HINGE
		house.add_child(door)
		_limit(house, _FAR)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(7.4, _WALL_TOP, 6.4)
		shape.shape = box
		shape.transform = house.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, _WALL_TOP * 0.5, -3.0))
		body.add_child(shape)
		var sound := AudioStreamPlayer3D.new()
		sound.max_distance = 90.0
		sound.unit_size = 12.0
		house.add_child(sound)
		_outhouses.append({"at": house.transform * Vector3(0.0, 0.0, -2.0), "door": door, "sound": sound, "open": false})


## A door swings open while a Cog is on its way out or in.
func _process(delta: float) -> void:
	if _outhouses.is_empty():
		return
	var suits := get_parent().get_node_or_null("StreetSuits")
	var busy: Array[Vector3] = []
	if suits != null:
		for cog in suits.get_children():
			if not (cog is Node3D) or not bool(cog.get_meta("building_suit", false)):
				continue
			var phase := int(cog.get("_phase"))
			if phase == 3 or (phase == 0 and bool(cog.get("_from_building"))):
				busy.append((cog as Node3D).global_position)
	for house in _outhouses:
		var spot: Vector3 = house["at"]
		var open := false
		for at in busy:
			if Vector2(at.x - spot.x, at.z - spot.z).length() < _DOOR_REACH:
				open = true
				break
		var sound: AudioStreamPlayer3D = house["sound"]
		if open != bool(house["open"]):
			house["open"] = open
			sound.stream = _OPEN_SFX if open else _CLOSE_SFX
			sound.play()
		var door: Node3D = house["door"]
		var goal := _DOOR_WIDE if open else 0.0
		door.rotation_degrees.y = move_toward(door.rotation_degrees.y, goal, (320.0 if open else 200.0) * delta)


func _gate(zone: Node3D, link: String, top: String, bottom: String, mouth: Vector3, out: Vector3) -> void:
	var barn: Node3D = _YARD.barn_gate(top, bottom)
	barn.name = link
	zone.add_child(barn)
	_LINK._seat_mouth(barn, mouth, out)
	_limit(barn, _FAR)


func _limit(node: Node, reach: float) -> void:
	for found in node.find_children("*", "GeometryInstance3D", true, false):
		(found as GeometryInstance3D).visibility_range_end = reach


# --- solid ground and walls -----------------------------------------------


func _make_solid(plan: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "StreetSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_box(body, Vector3(0.0, -1.0, 120.0), Vector3(1000.0, 2.0, 1000.0))
	for row: Array in plan["solid"]:
		# Boxes that start overhead, like a barn loft, are only for show.
		if float(row[1]) - float(row[4]) * 0.5 >= 4.0:
			continue
		_box(body, Vector3(row[0], _WALL_TOP * 0.5, row[2]), Vector3(row[3], _WALL_TOP, row[5]))
	for row: Array in plan["deck"]:
		_ramped(body, Rect2(row[0], row[2], row[1] - row[0], row[3] - row[2]), _DECK_TOP)
	var pond: Array = plan["pond"]
	var center := Vector2(pond[0], pond[1])
	var reach := float(pond[2])
	var bank := PackedVector3Array()
	for step in 32:
		var way := Vector2.from_angle(TAU * float(step) / 32.0)
		var low := center + way * (reach + 0.6)
		var high := center + way * (reach - 0.9)
		bank.append(Vector3(low.x, 0.0, low.y))
		bank.append(Vector3(high.x, _BANK_TOP, high.y))
	_hull(body, bank)
	for turn in 4:
		var way := Vector2.from_angle(PI * 0.5 * float(turn))
		var side := way.orthogonal().abs() * 2.4
		var near := center + way * 18.0
		var far := center + way * (reach - 0.2)
		_ramped(body, Rect2(near.min(far) - side, (near - far).abs() + side * 2.0), _DOCK_TOP)


func _box(body: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	body.add_child(node)


## A low deck with sloped sides, so a toon walks up instead of tripping on it.
func _ramped(body: StaticBody3D, area: Rect2, top: float) -> void:
	var points := PackedVector3Array()
	for pair: Array in [[area.grow(top * 1.2), 0.0], [area, top]]:
		var flat: Rect2 = pair[0]
		var high: float = pair[1]
		points.append(Vector3(flat.position.x, high, flat.position.y))
		points.append(Vector3(flat.end.x, high, flat.position.y))
		points.append(Vector3(flat.end.x, high, flat.end.y))
		points.append(Vector3(flat.position.x, high, flat.end.y))
	_hull(body, points)


func _hull(body: StaticBody3D, points: PackedVector3Array) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
