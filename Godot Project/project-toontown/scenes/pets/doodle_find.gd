extends Node3D

## What a doodle digs up at home: the hole with the dirt flying out of it, the prize that pops
## up, and who gets what. The hole and the prize are for everyone to see. Only the doodle's own
## Toon is given anything.
##
## To change how often it digs, edit A_DAY and _WAIT. To change the prizes, edit _CHANCES.

const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _EDITS := preload("res://scenes/catalog/catalog_edits.gd")
const _FURNITURE := preload("res://scenes/interiors/house_furniture.gd")
const _ISSUE := "res://assets/catalog/issue.json"
const _MOUND := "res://assets/estate/garden/dirt_mound.glb"
const _TREAT := "res://assets/neighborhoods/toontown_central/props/icecream_solid.glb"
const _DIRT_SOUND := "res://assets/audio/emotes/dirt.ogg"
const _FOUND_SOUND := "res://assets/audio/sfx/SZ_DD_treasure.ogg"
const _EARTH := Color(0.42, 0.27, 0.14)
const _SWEETS: Array[Color] = [Color(0.95, 0.2, 0.25), Color(0.25, 0.5, 1.0), Color(0.3, 0.82, 0.3), Color(1.0, 0.82, 0.15), Color(0.75, 0.35, 0.9)]

const BEANS := 0
const TREAT := 1
const PARCEL := 2
## How many times one doodle digs something up in a day.
const A_DAY := 5
## Seconds before the first dig after coming home, and between the others.
const _FIRST := Vector2(35.0, 80.0)
const _WAIT := Vector2(110.0, 210.0)
## A happy doodle digs soonest. An unhappy one hardly feels like it.
const _SLOWER := 1.6
const _SLOWEST := 3.0
## Out of a hundred. The rest are jellybeans.
const _CHANCES := {PARCEL: 6, TREAT: 24}
const _FEW := 5
const _MANY := 20
## The dearest thing that turns up in the ground.
const _DEAREST := 1000

## The mound next to the size of a garden plot.
const _WIDE := 0.7

var _mound: Node3D
var _dirt: CPUParticles3D
var _prize: Node3D
var _age := 0.0
var _up := 0.0
var _closing := -1.0


static func wait(first: bool, happy: bool, unhappy: bool) -> float:
	var span := _FIRST if first else _WAIT
	return randf_range(span.x, span.y) * (_SLOWEST if unhappy else (1.0 if happy else _SLOWER))


## Decides on a prize and gives it. Returns the kind for the show, and the words for its Toon.
static func give(toon: Node, pet_name: String) -> Array:
	var roll := randi() % 100
	if roll < int(_CHANCES[PARCEL]):
		var item := _pick_item()
		if not item.is_empty():
			_CLOSET.order(item, true)
			return [PARCEL, "%s dug up something special: %s! It's in your mailbox." % [pet_name, _MODEL.title(item)]]
	elif roll < int(_CHANCES[PARCEL]) + int(_CHANCES[TREAT]):
		var missing := int(toon.call("laff_missing"))
		if missing > 0:
			var amount := mini(randi_range(6, 12), missing)
			toon.call("heal", amount)
			return [TREAT, "%s dug up a treasure! You got %d Laff." % [pet_name, amount]]
	var beans := randi_range(_FEW, _MANY)
	_BEANS.add_beans(beans)
	return [BEANS, "%s dug up %d jellybeans!" % [pet_name, beans]]


## Furniture or clothes out of any week of the Cattlelog that this Toon does not have yet.
static func _pick_item() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ISSUE))
	if not parsed is Dictionary:
		return {}
	var style := ToonRoster.selected_style()
	var found: Array[Dictionary] = []
	for week: Variant in (parsed as Dictionary).get("weeks", []):
		for row: Variant in week:
			if row is Dictionary and _would_do(row, style):
				found.append(row)
	if found.is_empty():
		return {}
	var item: Dictionary = _EDITS.applied(found.pick_random()).duplicate(true)
	item["name"] = _MODEL.title(item)
	return item


static func _would_do(item: Dictionary, style: ToonStyle) -> bool:
	var kind := String(item.get("kind", ""))
	if not kind in ["furniture", "clothing"] or int(item.get("price", 0)) > _DEAREST:
		return false
	var gender := String(item.get("gender", ""))
	if gender != "" and (style == null or gender != style.gender):
		return false
	if kind == "furniture":
		var piece := str(int(item.get("id", -1)))
		if not _FURNITURE.known(piece) or _FURNITURE.is_trunk(piece):
			return false
	elif _CLOSET.toon_bound(item):
		return false
	return not _EDITS.taken_over(item) and not _CLOSET.owns(item)


func _ready() -> void:
	_mound = (load(_MOUND) as PackedScene).instantiate() as Node3D
	_mound.scale = Vector3.ONE * 0.01
	add_child(_mound)
	_dirt = CPUParticles3D.new()
	_dirt.amount = 40
	_dirt.lifetime = 0.7
	_dirt.randomness = 0.6
	_dirt.position = Vector3(0.0, 0.25, 0.2)
	# The doodle faces away from +Z, so the dirt flies back past its legs.
	_dirt.direction = Vector3(0.0, 1.0, 0.55)
	_dirt.spread = 32.0
	_dirt.initial_velocity_min = 4.0
	_dirt.initial_velocity_max = 7.5
	_dirt.gravity = Vector3(0.0, -20.0, 0.0)
	_dirt.angle_max = 360.0
	_dirt.scale_amount_min = 0.5
	_dirt.scale_amount_max = 1.5
	_dirt.color = _EARTH
	var clod := SphereMesh.new()
	clod.radius = 0.12
	clod.height = 0.19
	clod.radial_segments = 6
	clod.rings = 3
	var earth := StandardMaterial3D.new()
	earth.vertex_color_use_as_albedo = true
	earth.roughness = 1.0
	clod.material = earth
	_dirt.mesh = clod
	add_child(_dirt)
	_sound(_DIRT_SOUND)


func _process(delta: float) -> void:
	_age += delta
	if _closing >= 0.0:
		_closing += delta
		# The prize hangs there for a moment before the hole closes.
		if _closing > 3.2:
			var gone := clampf((_closing - 3.2) / 0.5, 0.0, 1.0)
			_mound.scale = Vector3.ONE * maxf(1.0 - gone, 0.01) * _WIDE
			if gone >= 1.0:
				queue_free()
				return
	else:
		_mound.scale = Vector3.ONE * clampf(_age / 1.6, 0.05, 1.0) * _WIDE
	if _prize != null:
		_up += delta
		var rise := 1.0 - pow(1.0 - minf(_up / 0.45, 1.0), 3.0)
		_prize.position = Vector3(0.0, rise * 2.2 + sin(_up * 3.0) * 0.08 * rise, 0.0)
		_prize.rotation.y += delta * 2.5
		var size := minf(_up / 0.2, 1.0) * (1.0 - clampf((_up - 2.5) / 0.35, 0.0, 1.0))
		_prize.scale = Vector3.ONE * maxf(size, 0.01)
		_prize.visible = size > 0.01


## The digging is over, with or without a prize.
func finish() -> void:
	if _closing < 0.0:
		_closing = 0.0
		_dirt.emitting = false
		_mound.scale = Vector3.ONE * _WIDE


func pop(kind: int) -> void:
	finish()
	if _prize != null:
		return
	_prize = Node3D.new()
	_prize.scale = Vector3.ONE * 0.01
	add_child(_prize)
	match kind:
		TREAT:
			var treat := (load(_TREAT) as PackedScene).instantiate() as Node3D
			treat.scale *= 0.45
			_prize.add_child(treat)
		PARCEL:
			_wrap_parcel()
		_:
			_pour_beans()
	_sound(_FOUND_SOUND)


func _pour_beans() -> void:
	for at: int in _SWEETS.size():
		var bean := MeshInstance3D.new()
		var shape := CapsuleMesh.new()
		shape.radius = 0.19
		shape.height = 0.58
		shape.material = _shiny(_SWEETS[at])
		bean.mesh = shape
		var turn := TAU * at / float(_SWEETS.size())
		bean.position = Vector3(cos(turn) * 0.42, 0.18 * (at % 2), sin(turn) * 0.42)
		bean.rotation = Vector3(0.9, turn, 0.5)
		_prize.add_child(bean)


func _wrap_parcel() -> void:
	_block(Vector3(0.95, 0.75, 0.95), Vector3.ZERO, Color(0.35, 0.55, 0.95))
	_block(Vector3(1.05, 0.2, 1.05), Vector3(0.0, 0.42, 0.0), Color(0.45, 0.65, 1.0))
	_block(Vector3(0.2, 0.98, 1.08), Vector3(0.0, 0.05, 0.0), Color(1.0, 0.82, 0.2))
	_block(Vector3(1.08, 0.98, 0.2), Vector3(0.0, 0.05, 0.0), Color(1.0, 0.82, 0.2))
	for side: float in [-1.0, 1.0]:
		var loop := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.1
		ring.outer_radius = 0.22
		ring.material = _shiny(Color(1.0, 0.82, 0.2))
		loop.mesh = ring
		loop.position = Vector3(side * 0.18, 0.66, 0.0)
		loop.rotation = Vector3(PI * 0.5, 0.0, side * 0.5)
		_prize.add_child(loop)


func _block(size: Vector3, at: Vector3, color: Color) -> void:
	var box := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	shape.material = _shiny(color)
	box.mesh = shape
	box.position = at
	_prize.add_child(box)


func _shiny(color: Color) -> StandardMaterial3D:
	var coat := StandardMaterial3D.new()
	coat.albedo_color = color
	coat.roughness = 0.35
	return coat


func _sound(path: String) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var player := ToonAudio.effect_3d()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
