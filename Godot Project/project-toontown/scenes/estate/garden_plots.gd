extends Node3D

## One Toon's garden plots from GardenGlobals.estatePlots. Each house on the
## estate has its own, and only the Toon who lives there can plant or pick. Flowers, gag
## trees, and a statue each use the plot type the original hard point allows.
## The flowers grow in five wooden beds near the house, with a wheelbarrow
## beside them that buys what was picked. Standing at a plot offers a button.

const _GARDEN := preload("res://scenes/estate/garden.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _PANEL := preload("res://scenes/estate/garden_panel.gd")
const _GARDEN_DIR := "res://assets/estate/garden/"
const _GAGS: PackedStringArray = ["Toon-Up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop"]
## The picture of each track, and of every gag that can be grown.
const _GAG_ART := "res://assets/gui/tutorial/gags/inventory_%s.png"
const _GAG_FILES: Array[Array] = [
	["feather", "megaphone", "lipstick", "bamboo_cane", "pixiedust", "juggling_cubes", "ladder"],
	["bannana_peel", "rake", "marbles", "quicksand_icon", "trapdoor", "tnt", "traintracks"],
	["1dollarbill", "small_magnet", "5dollarbill", "big_magnet", "10dollarbill", "hypno_goggles", "screen"],
	["bikehorn", "whistle", "bugle", "aoogah", "elephant", "fog_horn", "opera_singer"],
	["tart", "fruit_pie_slice", "cream_pie_slice", "fruitpie", "creampie", "cake", "wedding"],
	["squirt_flower", "glass_of_water", "water_gun", "seltzer_bottle", "firehose", "storm_cloud", "geyser"],
	["flower_pot", "sandbag", "anvil", "weight", "safe_box", "piano", "ship"],
]
const _BEAN_LETTERS := "RGOVBPYCS"
const _BEAN_COLORS: Array[Color] = [
	Color(1, 0, 0), Color(0, 1, 0), Color(1, 0.647, 0), Color(0.58, 0, 0.827),
	Color(0, 0, 1), Color(1, 0.753, 0.796), Color(1, 1, 0), Color(0, 1, 1), Color(0.753, 0.753, 0.753),
]
const _FLOWER_TINT := {
	"red": Color(0.804, 0.2, 0.2),
	"orange": Color(0.922, 0.463, 0.0),
	"violet": Color(0.5, 0.2, 1.0),
	"blue": Color(0.4, 0.4, 1.0),
	"pink": Color(0.953, 0.545, 0.757),
	"yellow": Color(0.992, 0.843, 0.392),
	"white": Color(1, 1, 1),
	"green": Color(0.5, 0.8, 0.5),
}
## The gag that grows on each tree, by track and level. Pixie dust has no shape
## of its own, so that tree grows balls of gold.
const _FRUIT: Array[Array] = [
	["feather", "megaphone", "lipstick", "cane", "", "cubes", "ladder"],
	["banana", "rake", "marbles", "quicksand", "trapdoor", "tnt", "train"],
	["1dollar", "magnet", "5dollar", "magnet", "10dollar", "hypno-goggles", "slideshow"],
	["bikehorn", "whistle", "bugle", "aoogah", "elephant", "fog_horn", "singing"],
	["tart", "fruitpie-slice", "creampie-slice", "fruitpie", "creampie", "birthday-cake", "wedding-cake"],
	["squirting-flower", "glass", "water-gun", "bottle", "firehose", "stormcloud", "geyser"],
	["flowerpot", "sandbag", "anvil", "weight", "safe", "piano", "ship"],
]
const _FRUIT_SIZE := 1.9
const _FLOWER_MODEL := {
	49: "daisy.glb", 50: "tulip.glb", 51: "carnation.glb", 52: "lily.glb",
	53: "narcissi.glb", 54: "pansy.glb", 55: "petunia.glb", 56: "rose.glb",
}

## Which way each garden faces and where it sits: a clear, level patch near
## that toon's own house, off the path and away from the trees.
const _BEDS: Array[Vector3] = [
	Vector3(-37.0, 57.0, 60.0), Vector3(106.0, 86.0, 75.0), Vector3(-91.0, 135.0, 135.0),
	Vector3(52.0, 15.0, 0.0), Vector3(58.0, -96.0, 150.0), Vector3(-30.0, -80.0, 15.0),
]
## The five beds hold one, one, three, three, and two flowers.
const _BED_SIZE: Array[int] = [1, 1, 3, 3, 2]
const _BED_AT: Array[Vector2] = [
	Vector2(-7.8, 3.5), Vector2(7.8, 3.5), Vector2(-5.6, -3.5), Vector2(5.6, -3.5), Vector2(0.0, 3.5),
]
const _BARROW_AT := Vector2(0.0, 8.8)
const _SPACING := 2.9
const _BED_TOP := 0.6
const _REACH := 3.4
const _BARROW := 100
const _STATUE := preload("res://scenes/estate/garden_statue.gd")
const _MELT: PackedStringArray = ["It is fresh and frosty. It never needs any water.", "It is starting to melt!", "It has almost melted away."]

var estate_index := 0
var _estate := 0
var _busy := false
var _look := 0.0
var _spot := -1
var _recipe := ""
var _layer: CanvasLayer
var _panel: Control
var _prompt: Button
var _barrow: Node3D
var _wood: StandardMaterial3D
var _soil: StandardMaterial3D
var _packed: Dictionary = {}
var _seen: PackedStringArray = []
var _markers: Array[Node3D] = []


static func place(host: Node, estate: int) -> void:
	if host.get_node_or_null("GardenPlots%d" % estate) != null:
		return
	var yard: Node = load("res://scenes/estate/garden_plots.gd").new()
	yard.name = "GardenPlots%d" % estate
	yard.set("estate_index", estate)
	host.add_child(yard)


func _ready() -> void:
	_estate = clampi(estate_index, 0, 5)
	var beds := _build_beds()
	var layout: Array = _GARDEN.layout(_estate)
	for index in layout.size():
		var spot: Dictionary = layout[index]
		var kind := int(spot.get("kind", 1))
		var marker := Node3D.new()
		marker.name = "Plot%d" % index
		marker.set_meta("kind", kind)
		if kind == 1:
			# A flower's two numbers are its bed and its place in that bed.
			# They are not a spot on the ground.
			var bed := clampi(int(spot.get("x", 0)), 0, _BED_SIZE.size() - 1)
			var place_in := int(spot.get("y", 0))
			beds[bed].add_child(marker)
			marker.position = Vector3((float(place_in) - float(_BED_SIZE[bed] - 1) * 0.5) * _SPACING, _BED_TOP, 0.0)
		else:
			add_child(marker)
			marker.position = _ground(Vector3(float(spot.get("x", 0.0)), 4.0, -float(spot.get("y", 0.0))))
			marker.rotation.y = deg_to_rad(-float(spot.get("h", 0.0)))
		_markers.append(marker)
		_seen.append("")
	_dress_all()
	_layer = CanvasLayer.new()
	_layer.layer = 101  # Over the chat box and the frame rate panel.
	add_child(_layer)
	_prompt = _BUTTON.make(_layer, "", "Garden", _LOOK.GREEN, _press)
	_prompt.set("letters", 20.0)
	_prompt.visible = false
	get_viewport().size_changed.connect(_place_prompt)
	_place_prompt()


func _build_beds() -> Array[Node3D]:
	_wood = _planks()
	_soil = _flat(Color(0.36, 0.23, 0.13))
	var site := _BEDS[_estate]
	var root := Node3D.new()
	root.name = "FlowerBeds"
	add_child(root)
	root.position = Vector3(site.x, 0.0, site.y)
	root.rotation.y = deg_to_rad(site.z)
	var beds: Array[Node3D] = []
	for index in _BED_SIZE.size():
		var bed := Node3D.new()
		bed.name = "Bed%d" % index
		root.add_child(bed)
		var long := float(_BED_SIZE[index]) * _SPACING + 0.2
		_settle(bed, root, _BED_AT[index], Vector2(long * 0.5, 1.5))
		_make_bed(bed, long)
		beds.append(bed)
	_barrow = Node3D.new()
	_barrow.name = "Wheelbarrow"
	root.add_child(_barrow)
	_settle(_barrow, root, _BARROW_AT, Vector2(1.2, 1.2))
	_make_barrow(_barrow)
	return beds


## The yard rolls, so a bed leans with the ground under its four corners.
func _settle(piece: Node3D, root: Node3D, at: Vector2, half: Vector2) -> void:
	var west := _ground(root.to_global(Vector3(at.x - half.x, 4.0, at.y)))
	var east := _ground(root.to_global(Vector3(at.x + half.x, 4.0, at.y)))
	var north := _ground(root.to_global(Vector3(at.x, 4.0, at.y - half.y)))
	var south := _ground(root.to_global(Vector3(at.x, 4.0, at.y + half.y)))
	var along := (east - west).normalized()
	var up := (south - north).cross(along).normalized()
	piece.global_transform = Transform3D(Basis(along, up, along.cross(up)), (west + east + north + south) * 0.25)


func _make_bed(bed: Node3D, long: float) -> void:
	var deep := 3.0
	var rim := 0.32
	var high := _BED_TOP + 0.12
	var sunk := 0.8
	var tall := high + sunk
	var mid := (high - sunk) * 0.5
	_slab(bed, Vector3(long, _BED_TOP + sunk, deep), Vector3(0.0, (_BED_TOP - sunk) * 0.5, 0.0), _soil)
	for side: float in [-1.0, 1.0]:
		_slab(bed, Vector3(long + rim * 2.0, tall, rim), Vector3(0.0, mid, side * (deep + rim) * 0.5), _wood)
		_slab(bed, Vector3(rim, tall, deep), Vector3(side * (long + rim) * 0.5, mid, 0.0), _wood)
		for end: float in [-1.0, 1.0]:
			_slab(bed, Vector3(0.5, tall + 0.2, 0.5), Vector3(end * (long + rim) * 0.5, mid + 0.1, side * (deep + rim) * 0.5), _wood)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(long + rim * 2.0, 4.0, deep + rim * 2.0)
	shape.shape = block
	shape.position.y = 1.2
	wall.add_child(shape)
	bed.add_child(wall)


func _make_barrow(root: Node3D) -> void:
	var paint := _flat(Color(0.80, 0.22, 0.18))
	var dark := _flat(Color(0.60, 0.15, 0.13))
	var tire := _flat(Color(0.22, 0.20, 0.22))
	_slab(root, Vector3(1.9, 0.16, 2.3), Vector3(0.0, 1.05, 0.0), dark)
	for side: float in [-1.0, 1.0]:
		_slab(root, Vector3(0.14, 0.85, 2.4), Vector3(side * 1.05, 1.45, 0.0), paint, Vector3(0.0, 0.0, -side * 14.0))
		_slab(root, Vector3(0.16, 0.16, 5.0), Vector3(side * 0.72, 0.98, 0.7), _wood, Vector3(-6.0, 0.0, 0.0))
		_slab(root, Vector3(0.16, 1.05, 0.16), Vector3(side * 0.72, 0.5, 1.2), _wood)
	_slab(root, Vector3(2.0, 0.8, 0.14), Vector3(0.0, 1.45, -1.2), paint, Vector3(-16.0, 0.0, 0.0))
	_slab(root, Vector3(2.0, 0.8, 0.14), Vector3(0.0, 1.45, 1.2), paint, Vector3(16.0, 0.0, 0.0))
	_slab(root, Vector3(1.9, 0.3, 2.2), Vector3(0.0, 1.45, 0.0), _soil)
	for layer: Vector3 in [Vector3(0.55, 0.3, 0.0), Vector3(0.2, 0.36, 1.0)]:
		var wheel := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = layer.x
		disc.bottom_radius = layer.x
		disc.height = layer.y
		wheel.mesh = disc
		wheel.rotation_degrees.z = 90.0
		wheel.position = Vector3(0.0, 0.55, -1.75)
		wheel.material_override = tire if layer.z < 0.5 else paint
		root.add_child(wheel)
	var blooms := ["daisy.glb", "rose.glb", "tulip.glb"]
	for index in blooms.size():
		var flower := _place(root, blooms[index], 1.3)
		if flower == null:
			continue
		flower.position = Vector3(-0.55 + float(index) * 0.55, 1.55, -0.3 + float(index % 2) * 0.6)
		_show_bloom(flower, true)
		_tint_meshes(flower, [Color(1, 1, 1), Color(0.9, 0.25, 0.25), Color(0.99, 0.84, 0.39)][index], true)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(2.4, 4.0, 3.2)
	shape.shape = block
	shape.position.y = 1.2
	wall.add_child(shape)
	root.add_child(wall)


func _slab(parent: Node3D, size: Vector3, at: Vector3, paint: Material, lean := Vector3.ZERO) -> void:
	var piece := MeshInstance3D.new()
	var block := BoxMesh.new()
	block.size = size
	piece.mesh = block
	piece.position = at
	piece.rotation_degrees = lean
	piece.material_override = paint
	parent.add_child(piece)


func _flat(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	return paint


## Planks drawn here: long grain, with a dark seam between boards.
func _planks() -> StandardMaterial3D:
	var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		var board := int(y / 16.0)
		var tone := 0.92 + 0.08 * sin(float(board) * 2.4)
		for x in 64:
			var grain := 0.05 * sin(float(y) * 1.9 + 1.6 * sin(float(x) * TAU / 64.0 + float(board)))
			var shade := tone + grain
			if y % 16 == 0:
				shade *= 0.6
			image.set_pixel(x, y, Color(0.70 * shade, 0.46 * shade, 0.25 * shade))
	image.generate_mipmaps()
	var paint := _flat(Color.WHITE)
	paint.albedo_texture = ImageTexture.create_from_image(image)
	paint.uv1_triplanar = true
	paint.uv1_scale = Vector3(0.5, 0.5, 0.5)
	return paint


func _place_prompt() -> void:
	var view := get_viewport().get_visible_rect().size
	var k := _LOOK.step(view, 720.0)
	# In Handheld Mode the task tracker below it is taller.
	_prompt.call("seat", view.x * 0.5 / k - 125.0, view.y * (0.79 if _UI.handheld_on() else 0.83) / k - 24.0, 250.0, 48.0, k)


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_refresh()
	if _busy:
		return
	var body := _body()
	var toon := _toon()
	var near := -1
	if body != null and toon != null and not (toon.has_method("is_held") and bool(toon.call("is_held"))):
		near = _closest(body.global_position)
		if near >= 0 and not _VISIT.mine(_estate) and not _may_look(near):
			near = -1
	if near >= 0 and _reading(toon):
		near = -1
	if near != _spot:
		_spot = near
		if near >= 0:
			_place_prompt()
			_prompt.call("change", "", _offer(near), _LOOK.GREEN, false)
	_prompt.visible = near >= 0


## Anybody else can look at what is growing and water it. The bare plots and the
## wheelbarrow are the owner's.
func _may_look(plot: int) -> bool:
	return plot != _BARROW and not (_GARDEN.plots(_estate)[plot] as Dictionary).is_empty()


func _reading(toon: Node) -> bool:
	var book: Variant = toon.get("_book")
	return book is Object and is_instance_valid(book) and (book as Object).has_method("is_open") and bool((book as Object).call("is_open"))


## What the button under the toon says for the plot they are standing at.
func _offer(plot: int) -> String:
	if plot == _BARROW:
		return "Sell Flowers"
	var plant: Dictionary = _GARDEN.plots(_estate)[plot]
	if plant.is_empty():
		match int(_markers[plot].get_meta("kind", 1)):
			0:
				return "Plant a Gag Tree"
			2:
				return "Place a Statue"
		return "Plant a Flower"
	return _GARDEN.title(plant)


func _press() -> void:
	if _busy or _spot < 0:
		return
	_busy = true
	_prompt.visible = false
	_hold(true)
	# A doodle that was tagging along wanders off while its Toon is gardening.
	var pet := get_parent().get_node_or_null("Doodle")
	if pet != null:
		pet.call("let_be")
	_panel = _PANEL.new()
	_panel.name = "GardenPanel"
	_layer.add_child(_panel)
	if _spot == _BARROW:
		_show_barrow()
	else:
		_show(_spot)


func _show_barrow() -> void:
	_panel.wipe()
	var count: int = _GARDEN.basket_items().size()
	if count < 1:
		_panel.say("Wheelbarrow", "Your flower basket is empty. Pick some flowers and bring them here to sell.")
		_panel.choice("Close", _close)
		return
	var worth: int = _GARDEN.basket_worth()
	_panel.say("Wheelbarrow", "You have %d flower%s in your basket worth %d jellybean%s. Do you want to sell %s?" % [
		count, "" if count == 1 else "s", worth, "" if worth == 1 else "s", "it" if count == 1 else "them all",
	])
	_panel.choice("Sell All", _sell)
	_panel.choice("Cancel", _close)


func _sell() -> void:
	var paid: int = _GARDEN.sell_basket()
	var toon := _toon()
	var book: Variant = toon.get("_book") if toon != null else null
	if book is Object and is_instance_valid(book) and (book as Object).has_method("refresh_jar"):
		(book as Object).call("refresh_jar")
	_result("Wheelbarrow", "You sold your flowers for %d jellybean%s!" % [paid, "" if paid == 1 else "s"])


func _show(plot: int) -> void:
	_panel.wipe()
	var kind := int(_markers[plot].get_meta("kind", 1))
	var plant: Dictionary = _GARDEN.plots(_estate)[plot]
	if plant.is_empty() and kind == 1:
		_recipe = ""
		_show_recipe(plot, "Choose the jellybeans you want to plant.")
		return
	if plant.is_empty() and kind == 0:
		_panel.say("Gag Tree", "Which gag do you want to grow?\n%s, skill %d/%d" % [_GARDEN.shovel_name(), _GARDEN.shovel_skill(), _GARDEN.shovel_goal()])
		for track in _GAGS.size():
			_panel.tile(_GAGS[track], _gag(track, 0), ToonLoadout.TRACK_COLORS[track], _pick_level.bind(plot, track))
	elif plant.is_empty():
		var waiting := _GARDEN.statues()
		_panel.say("Garden Statue", "Place a garden statue here for 125 jellybeans?" if waiting.is_empty() else "Which statue do you want here?\nA garden statue costs 125 jellybeans. The others came from Clarabelle.")
		_panel.picture(_draw_statue)
		_panel.choice("Place Statue", _statue.bind(plot))
		for id in waiting:
			_panel.choice(String(_GARDEN.SPECIALS[id]["name"]), _sent_statue.bind(plot, id))
	else:
		var planted := int(plant.get("kind", kind))
		var wilted := bool(plant.get("wilted", false))
		_tell(plant, planted, wilted)
		if not _VISIT.mine(_estate):
			if planted != 2 and not wilted:
				_panel.choice("Water", _water.bind(plot))
				_panel.choice("Water All", _water_all.bind(plot))
			_panel.choice("Close", _close)
			return
		if planted != 2:
			if not wilted:
				_panel.choice("Water", _water.bind(plot))
				_panel.choice("Water All", _water_all.bind(plot))
			if wilted:
				_panel.choice("Clear", _pick.bind(plot))
			elif int(plant.get("stage", 0)) >= 3:
				_panel.choice("Pick", _pick.bind(plot))
			if not wilted:
				_panel.choice("Bean Game", _bean_game.bind(plot))
		if not wilted:
			_panel.choice("Dig Up", _ask_dig.bind(plot))
	_panel.choice("Close", _close)


## How a plant is doing: its picture, how thirsty it is, and how long until it can be picked.
func _tell(plant: Dictionary, planted: int, wilted: bool) -> void:
	if planted == 2:
		if plant.has("special"):
			_panel.say(_GARDEN.title(plant), "It waves at everyone who comes by." if int(plant["special"]) == 135 else _MELT[_GARDEN.melted(plant)])
			return
		_panel.say(_GARDEN.title(plant), "It never needs any water.")
		_panel.picture(_draw_statue)
		return
	_panel.picture((_draw_tree if planted == 0 else _draw_flower).bind(plant))
	if wilted:
		_panel.say(_GARDEN.title(plant), "Oh no, it wilted! Clear it away to plant something new.")
		return
	_panel.say(_GARDEN.title(plant), "%s, skill %d/%d" % [_GARDEN.can_name(), _GARDEN.can_skill(), _GARDEN.can_goal()])
	var water := int(plant.get("water", 0))
	var thirst := "Thirsty! Give it some water." if water <= 0 else "Good for %d day%s" % [water, "" if water == 1 else "s"]
	_panel.meter("Water", thirst, float(water) / _GARDEN.WATER_MAX, _LOOK.BLUE)
	var goal := _GARDEN.days_to_grow(plant)
	var grown := int(plant.get("growth", 0))
	var left := maxi(goal - grown, 1)
	var done := int(plant.get("stage", 0)) >= 3
	_panel.meter("Growing", "Ready to pick!" if done else "Ready in %d day%s" % [left, "" if left == 1 else "s"], 1.0 if done else float(grown) / goal, _LOOK.GREEN)


func _gag(track: int, level: int) -> Texture2D:
	return load(_GAG_ART % String(_GAG_FILES[clampi(track, 0, 6)][clampi(level, 0, 6)])) as Texture2D


func _draw_statue(on: CanvasItem, hub: Vector2, r: float) -> void:
	var stone := Color(0.72, 0.74, 0.8)
	_LOOK.ART.blob(on, Rect2(hub + Vector2(-0.75, 0.62) * r, Vector2(1.5, 0.34) * r), r * 0.08, stone, stone.darkened(0.3))
	_LOOK.ART.blob(on, Rect2(hub + Vector2(-0.5, 0.1) * r, Vector2(1.0, 0.56) * r), r * 0.08, stone.lightened(0.2), stone.darkened(0.15))
	for side: float in [-1.0, 1.0]:
		on.draw_circle(hub + Vector2(side * 0.42, -0.78) * r, r * 0.25, stone.darkened(0.15), true, -1.0, true)
	on.draw_circle(hub + Vector2(0.0, -0.35) * r, r * 0.52, stone.lightened(0.15), true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		on.draw_circle(hub + Vector2(side * 0.18, -0.45) * r, r * 0.07, stone.darkened(0.5), true, -1.0, true)
	on.draw_arc(hub + Vector2(0.0, -0.3) * r, r * 0.26, 0.3, PI - 0.3, 14, stone.darkened(0.5), r * 0.07, true)


func _draw_tree(on: CanvasItem, hub: Vector2, r: float, plant: Dictionary) -> void:
	var stage := clampi(int(plant.get("stage", 0)), 0, 3)
	var leaf := Color(0.35, 0.72, 0.28) if not bool(plant.get("wilted", false)) else Color(0.6, 0.5, 0.3)
	var big := 0.55 + 0.15 * stage
	_soil_heap(on, hub, r)
	on.draw_line(hub + Vector2(0.0, 0.75) * r, hub + Vector2(0.0, 0.75 - big) * r, Color(0.5, 0.32, 0.16), r * 0.2 * big, true)
	var top := hub + Vector2(0.0, 0.62 - big * 1.05) * r
	for puff: Vector2 in [Vector2(-0.45, 0.12), Vector2(0.45, 0.12), Vector2(0.0, -0.28), Vector2(0.0, 0.15)]:
		on.draw_circle(top + puff * r * big, r * 0.48 * big, leaf.darkened(0.12 if puff.y > 0.13 else 0.0), true, -1.0, true)
	var side := r * (0.75 if stage >= 3 else 0.5)
	on.draw_texture_rect(_gag(int(plant.get("track", 0)), int(plant.get("level", 0))), Rect2(top - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(1, 1, 1, 1.0 if stage >= 3 else 0.55))


func _draw_flower(on: CanvasItem, hub: Vector2, r: float, plant: Dictionary) -> void:
	var stage := clampi(int(plant.get("stage", 0)), 0, 3)
	var wilted := bool(plant.get("wilted", false))
	var green := Color(0.3, 0.68, 0.25) if not wilted else Color(0.6, 0.5, 0.3)
	_soil_heap(on, hub, r)
	var top := hub + Vector2(0.35 if wilted else 0.0, 0.35 - 0.23 * stage) * r
	on.draw_polyline(PackedVector2Array([hub + Vector2(0.0, 0.75) * r, hub + Vector2(0.0, 0.3 - 0.1 * stage) * r, top]), green, r * 0.1, true)
	for side: float in [-1.0, 1.0]:
		on.draw_line(hub + Vector2(0.0, 0.62) * r, hub + Vector2(side * 0.36, 0.38) * r, green, r * 0.15, true)
	if stage < 3 and not wilted:
		on.draw_circle(top, r * 0.16, green.lightened(0.2), true, -1.0, true)
		return
	var tint: Color = _FLOWER_TINT.get(_GARDEN.flower_color(int(plant.get("species", 49)), int(plant.get("variety", 0))), Color.WHITE)
	tint = tint.lerp(Color(0.55, 0.45, 0.3), 0.7 if wilted else 0.0)
	for petal in 8:
		var at := top + Vector2.UP.rotated(TAU * petal / 8.0) * r * 0.3
		on.draw_circle(at, r * 0.2, tint.darkened(0.3), true, -1.0, true)
		on.draw_circle(at, r * 0.165, tint, true, -1.0, true)
	on.draw_circle(top, r * 0.19, Color(1.0, 0.82, 0.2), true, -1.0, true)


func _soil_heap(on: CanvasItem, hub: Vector2, r: float) -> void:
	_LOOK.ART.blob(on, Rect2(hub + Vector2(-0.8, 0.66) * r, Vector2(1.6, 0.34) * r), r * 0.17, Color(0.5, 0.32, 0.17), Color(0.36, 0.22, 0.1))


## Any gag up to what the shovel can dig for.
func _pick_level(plot: int, track: int) -> void:
	_panel.wipe()
	_panel.say("%s Tree" % _GAGS[track], "Which level?\nA better shovel can plant higher levels.")
	var most := clampi(_GARDEN.shovel_power(), 1, 7)
	for level in 7:
		_panel.tile("Level %d" % (level + 1), _gag(track, level), ToonLoadout.TRACK_COLORS[track], _plant_tree.bind(plot, track, level), level >= most)
	_panel.choice("Back", _show.bind(plot))


func _show_recipe(plot: int, line: String) -> void:
	_panel.wipe()
	var slots := mini(_GARDEN.shovel_power(), 8)
	for index in slots:
		var letter := _recipe.substr(index, 1)
		var bean: Variant = null
		if not letter.is_empty():
			bean = _BEAN_COLORS[_BEAN_LETTERS.find(letter)]
		_panel.box(bean, "" if letter.is_empty() else _bean_word(_BEAN_LETTERS.find(letter)))
	for index in _BEAN_LETTERS.length():
		_panel.bean(_BEAN_COLORS[index], _bean_word(index), _append_bean.bind(plot, _BEAN_LETTERS.substr(index, 1)))
	_panel.say("Plant a Flower", "%s\n%s, skill %d/%d" % [line, _GARDEN.shovel_name(), _GARDEN.shovel_skill(), _GARDEN.shovel_goal()])
	_panel.choice("Plant", _commit_beans.bind(plot))
	_panel.choice("Clear", _reset_beans.bind(plot))
	_panel.choice("Close", _close)


func _append_bean(plot: int, letter: String) -> void:
	if _recipe.length() >= mini(_GARDEN.shovel_power(), 8):
		return
	_recipe += letter
	_show_recipe(plot, "Choose the jellybeans you want to plant.")


func _reset_beans(plot: int) -> void:
	_recipe = ""
	_show_recipe(plot, "Choose the jellybeans you want to plant.")


func _commit_beans(plot: int) -> void:
	var result := _GARDEN.plant_recipe(_estate, plot, _recipe)
	_recipe = ""
	_dress(plot)
	if result.begins_with("You planted"):
		ToonTasks.live().note_play("plant")
		_result("Garden", result + " Give it some water.", plot)
		return
	_show_recipe(plot, result)


func _bean_game(plot: int) -> void:
	_layer.visible = false
	var game: Node = load("res://scenes/estate/garden_drop.gd").new()
	add_child(game)
	game.connect("finished", _bean_game_done.bind(plot))


func _bean_game_done(won: bool, plot: int) -> void:
	if won:
		var spots: Array = _GARDEN.plots(_estate)
		if plot >= 0 and plot < spots.size() and spots[plot] is Dictionary and not (spots[plot] as Dictionary).is_empty():
			_note_water(_GARDEN.water(_estate, plot))
		_dress(plot)
	_layer.visible = true
	_show(plot)


func _bean_word(index: int) -> String:
	var words := ["Red", "Green", "Orange", "Violet", "Blue", "Pink", "Yellow", "Cyan", "Silver"]
	return words[index]


func _plant_tree(plot: int, track: int, level: int) -> void:
	var line := _GARDEN.plant_tree(_estate, plot, track, level)
	if line.begins_with("You planted"):
		ToonTasks.live().note_play("plant")
	_dress(plot)
	_result("Gag Tree", line, plot)


func _statue(plot: int) -> void:
	var line := _GARDEN.place_statue(_estate, plot)
	_dress(plot)
	_result("Garden Statue", line)


func _sent_statue(plot: int, id: int) -> void:
	var line := _GARDEN.place_special(_estate, plot, id)
	_dress(plot)
	_result(String(_GARDEN.SPECIALS[id]["name"]), line)


func _ask_dig(plot: int) -> void:
	var plant: Dictionary = _GARDEN.plots(_estate)[plot]
	_panel.wipe()
	_panel.say("Dig Up", "Dig up the %s? It will be gone, and you will not get anything back for it." % _GARDEN.title(plant))
	_panel.choice("Dig It Up", _dig.bind(plot))
	_panel.choice("Keep It", _show.bind(plot))


func _dig(plot: int) -> void:
	var line := _GARDEN.dig_up(_estate, plot)
	_dress(plot)
	_result("Garden", line)


func _water(plot: int) -> void:
	if _VISIT.visiting():
		var plant: Dictionary = _GARDEN.plots(_estate)[plot]
		if plant.is_empty():
			_close()
			return
		var said := _GARDEN.water_for(plant)
		_note_water(said)
		ToonNet.home_act(_VISIT.owner_peer(), "water", {"seat": _estate, "plot": plot, "power": _GARDEN.can_power()})
		_result("Garden", said)
		return
	var line := _GARDEN.water(_estate, plot)
	_note_water(line)
	_dress(plot)
	_result("Garden", line, plot)


## The whole garden in one go. Each plant gets as much as one watering gives.
func _water_all(plot: int) -> void:
	var count := 0
	if _VISIT.visiting():
		for thirsty: int in _GARDEN.thirsty(_estate):
			_GARDEN.water_for(_GARDEN.plots(_estate)[thirsty])
			ToonNet.home_act(_VISIT.owner_peer(), "water", {"seat": _estate, "plot": thirsty, "power": _GARDEN.can_power()})
			count += 1
	else:
		count = _GARDEN.water_all(_estate)
		_dress_all()
	for _each: int in count:
		ToonTasks.live().note_play("water")
	_panel.wipe()
	_panel.say("Garden", "Every plant has all the water it can hold." if count == 0 else "You watered %d plant%s!" % [count, "" if count == 1 else "s"])
	if count > 0:
		_panel.choice("Water Again", _water_all.bind(plot))
	_panel.choice("More", _show.bind(plot))
	_panel.choice("Close", _close)


## A plant that already has all the water it can hold does not count for a ToonTask.
func _note_water(line: String) -> void:
	if line.begins_with("You watered"):
		ToonTasks.live().note_play("water")


func _pick(plot: int) -> void:
	var line := _GARDEN.harvest(_estate, plot)
	if line.begins_with("You picked"):
		ToonTasks.live().note_play("flower")
	_dress(plot)
	_result("Garden", line)


## Says what happened. A plant that is still standing can be tended again.
func _result(title: String, line: String, plot := -1) -> void:
	_panel.wipe()
	_panel.say(title, line)
	if plot >= 0:
		_panel.choice("More", _show.bind(plot))
	_panel.choice("Close", _close)


func _close() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null
	_hold(false)
	_busy = false
	_spot = -1


func _refresh() -> void:
	var spots: Array = _GARDEN.plots(_estate)
	for index in mini(spots.size(), _seen.size()):
		var plant: Dictionary = spots[index] if spots[index] is Dictionary else {}
		if _signature(plant) != _seen[index]:
			_dress(index)


func _dress_all() -> void:
	var spots: Array = _GARDEN.plots(_estate)
	for index in mini(spots.size(), _seen.size()):
		_dress(index)


func _dress(index: int) -> void:
	if index >= _seen.size() or index >= _markers.size():
		return
	var marker := _markers[index]
	for child in marker.get_children():
		child.free()
	var spots: Array = _GARDEN.plots(_estate)
	var plant: Dictionary = {}
	if index < spots.size() and spots[index] is Dictionary:
		plant = spots[index]
	var kind := int(marker.get_meta("kind", 1))
	if plant.is_empty():
		if kind == 2:
			_place(marker, "garden_slab.glb", 0.075)
		elif kind == 0:
			_place(marker, "dirt_mound.glb", 1.5)
		else:
			_place(marker, "dirt_mound.glb", 0.7)
		_seen[index] = _signature(plant)
		return
	var planted_kind := int(plant.get("kind", kind))
	var stage := int(plant.get("stage", 0))
	var wilted := bool(plant.get("wilted", false))
	var water := int(plant.get("water", 0))
	if planted_kind == 0:
		var which := "gag_tree_small"
		if stage >= 2:
			which = "gag_tree_large"
		elif stage == 1:
			which = "gag_tree_med"
		if wilted:
			which += "_wilt"
		var tree := _place(marker, "gag_tree_stages.glb", 1.0)
		_keep_named(tree, which)
		if wilted and tree != null:
			_tint_meshes(tree, Color(0.55, 0.4, 0.25), false)
		if tree != null and stage >= 1:
			_add_trunk(marker, 0.9 if stage >= 2 else 0.6)
		if stage >= 3 and not wilted and tree != null:
			_hang_gags(tree, int(plant.get("track", 0)), int(plant.get("level", 0)))
		var mound_scale := 3.0
		if stage == 0:
			mound_scale = 1.5
		_place_mound(marker, water, mound_scale)
	elif planted_kind == 2 and _STATUE.known(int(plant.get("special", 0))):
		var statue := _STATUE.make(int(plant["special"]), _GARDEN.melted(plant))
		if statue != null:
			marker.add_child(statue)
			_mark_statue(statue, 500)
	elif planted_kind == 2:
		_mark_statue(_place(marker, "garden_mickey_shovel.glb", 0.05), 250)
	else:
		var file_name := "seedling.glb"
		if stage >= 1:
			file_name = String(_FLOWER_MODEL.get(int(plant.get("species", 49)), "daisy.glb"))
		var flower := _place(marker, file_name, 2.0)
		if flower != null:
			# The bloom looks toward the wheelbarrow, where toons walk up from.
			_show_bloom(flower, not wilted)
			if stage >= 1:
				var tint: Color = _FLOWER_TINT.get(_GARDEN.flower_color(int(plant.get("species", 49)), int(plant.get("variety", 0))), Color(0.8, 0.2, 0.2))
				_tint_meshes(flower, tint, true)
		_place_mound(marker, water, 0.73)
	_seen[index] = _signature(plant)


## What a Toon shot out of a cannon scores for bouncing off it.
func _mark_statue(statue: Node3D, score: int) -> void:
	if statue != null:
		statue.set_meta("score", score)
		statue.add_to_group("garden_statues")


func _signature(plant: Dictionary) -> String:
	if plant.is_empty():
		return "empty"
	return "%s|%s|%s|%s|%s|%s|%s|%s" % [
		plant.get("kind", 0), plant.get("species", 0), plant.get("stage", 0),
		plant.get("wilted", false), plant.get("water", 0), plant.get("variety", 0),
		plant.get("special", 0), _GARDEN.melted(plant),
	]


func _place(parent: Node3D, file_name: String, model_scale: float) -> Node3D:
	var path := _GARDEN_DIR + file_name
	if not _packed.has(path):
		_packed[path] = load(path)
	var packed := _packed[path] as PackedScene
	if packed == null:
		return null
	var node := packed.instantiate()
	if not (node is Node3D):
		node.free()
		return null
	var body := node as Node3D
	body.scale = Vector3.ONE * model_scale
	parent.add_child(body)
	_hide_named(body, "collision")
	if file_name.contains("mickey_shovel"):
		preload("res://scenes/liquids/liquids.gd").dress(body)
	return body


func _add_trunk(marker: Node3D, wide: float) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = wide
	post.height = 8.0
	shape.shape = post
	shape.position.y = 4.0
	body.add_child(shape)
	marker.add_child(body)


## A ripe tree carries the gag it grew, one at each place the model marks.
func _hang_gags(tree: Node3D, track: int, level: int) -> void:
	if track < 0 or track >= _FRUIT.size():
		return
	var row: Array = _FRUIT[track]
	var gag_name := String(row[clampi(level, 0, row.size() - 1)])
	if gag_name.is_empty():
		_hang_dust(tree)
		return
	var path := "res://assets/battle/props/%s.glb" % gag_name
	if not _packed.has(path):
		_packed[path] = load(path)
	var packed := _packed[path] as PackedScene
	if packed == null:
		return
	for spot in tree.find_children("locator*", "Node3D", true, false):
		var gag := packed.instantiate() as Node3D
		if gag == null:
			return
		var holder := Node3D.new()
		add_child(holder)
		holder.add_child(gag)
		# Gags come in every size, from a coin to a ship. Each is brought to
		# the size of a fat fruit and hung by its middle.
		var box := AABB()
		var found := false
		for node in gag.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			var part := (holder.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
			box = box.merge(part) if found else part
			found = true
			# Flat gags like the goggles are seen from every side up here.
			for surface in mesh.get_surface_override_material_count():
				var worn := mesh.get_active_material(surface) as BaseMaterial3D
				if worn != null and worn.cull_mode != BaseMaterial3D.CULL_DISABLED:
					var both := worn.duplicate() as BaseMaterial3D
					both.cull_mode = BaseMaterial3D.CULL_DISABLED
					mesh.set_surface_override_material(surface, both)
		var long := maxf(box.size.x, maxf(box.size.y, box.size.z))
		if not found or long < 0.001:
			holder.free()
			return
		var fit := _FRUIT_SIZE / long
		gag.scale *= fit
		gag.position = (gag.position - box.get_center()) * fit
		remove_child(holder)
		tree.get_parent().add_child(holder)
		holder.global_position = (spot as Node3D).global_position
		holder.rotation.y = float(tree.get_parent().get_child_count()) * 2.4


func _hang_dust(tree: Node3D) -> void:
	for spot in tree.find_children("locator*", "Node3D", true, false):
		var holder := Node3D.new()
		tree.get_parent().add_child(holder)
		holder.global_position = (spot as Node3D).global_position
		for grain in 7:
			var speck := MeshInstance3D.new()
			var ball := SphereMesh.new()
			ball.radius = 0.42 if grain == 0 else 0.16
			ball.height = ball.radius * 2.0
			ball.radial_segments = 10
			ball.rings = 5
			speck.mesh = ball
			speck.material_override = _flat(Color(1.0, 0.86, 0.3) if grain % 2 == 0 else Color(1.0, 0.97, 0.75))
			if grain > 0:
				var turn := TAU * float(grain) / 6.0
				speck.position = Vector3(cos(turn), sin(turn * 2.0) * 0.7, sin(turn)) * 0.68
			holder.add_child(speck)


func _place_mound(parent: Node3D, water: int, model_scale: float) -> void:
	var file_name := "sand_mound.glb" if water <= 0 else "dirt_mound.glb"
	var mound := _place(parent, file_name, model_scale)
	if mound != null and water > 0:
		var dark := clampf(1.0 - float(mini(water, 8)) * 0.07, 0.4, 1.0)
		_tint_meshes(mound, Color(dark, dark, dark), false)


func _keep_named(root: Node, wanted: String) -> void:
	if root == null:
		return
	var matches: Array[Node] = []
	_find_exact(root, wanted, matches)
	if matches.is_empty() and wanted.ends_with("_wilt"):
		_find_exact(root, wanted.trim_suffix("_wilt"), matches)
	if matches.is_empty():
		return
	_hide_other_trees(root, matches)


func _find_exact(node: Node, wanted: String, matches: Array[Node]) -> void:
	if String(node.name) == wanted:
		matches.append(node)
	for child in node.get_children():
		_find_exact(child, wanted, matches)


func _hide_other_trees(node: Node, keep: Array[Node]) -> void:
	for child in node.get_children():
		var title := String(child.name)
		# The model's own name starts the same way as the stages inside it.
		if (title.begins_with("gag_tree_small") or title.begins_with("gag_tree_med") or title.begins_with("gag_tree_large")) and child not in keep:
			child.visible = false
		else:
			_hide_other_trees(child, keep)


func _show_bloom(node: Node, bloom: bool) -> void:
	var title := String(node.name)
	if "wilt" in title and "bloom" not in title:
		node.visible = not bloom
	elif "bloom" in title:
		node.visible = bloom
	for child in node.get_children():
		_show_bloom(child, bloom)


func _tint_meshes(node: Node, color: Color, desat_only: bool) -> void:
	var title := String(node.name)
	if node is MeshInstance3D and (not desat_only or "desat" in title) and not title.begins_with("shadow"):
		var mesh := node as MeshInstance3D
		var active := mesh.get_active_material(0) as StandardMaterial3D
		var mat := active.duplicate() as StandardMaterial3D if active != null else StandardMaterial3D.new()
		mat.albedo_color = color
		# Petals are flat cards. They have to show from behind as well.
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = mat
	for child in node.get_children():
		_tint_meshes(child, color, desat_only)


func _hide_named(node: Node, piece: String) -> void:
	if piece in String(node.name):
		node.visible = false
	for child in node.get_children():
		_hide_named(child, piece)


func _closest(at: Vector3) -> int:
	var best := -1
	var best_d := _REACH
	for index in _markers.size():
		var spot := _markers[index].global_position
		var flat := Vector2(at.x, at.z).distance_to(Vector2(spot.x, spot.z))
		if flat < best_d and absf(at.y - spot.y) < 5.0:
			best_d = flat
			best = index
	if _barrow != null:
		var spot := _barrow.global_position
		if Vector2(at.x, at.z).distance_to(Vector2(spot.x, spot.z)) < _REACH + 0.6:
			return _BARROW
	return best


func _ground(at: Vector3) -> Vector3:
	var space := get_world_3d()
	if space == null:
		return at
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 20.0, at + Vector3.DOWN * 40.0)
	var hit := space.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return Vector3(at.x, 0.2, at.z)
	return hit.position


func _body() -> Node3D:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("Player") as Node3D


func _toon() -> Node:
	var host := get_parent()
	return host.get_node_or_null("PlaygroundToon") if host != null else null


func _hold(holding: bool) -> void:
	var toon := _toon()
	if toon != null and toon.has_method("hold_for_race"):
		toon.call("hold_for_race", holding)
