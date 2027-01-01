extends Node3D
## The shaft the Toons fly down: its walls, lamps, ducts, paper stacks, fans and whirlwinds,
## and what there is to pick up. Every piece of one kind shares a mesh and a material.
## Nothing in it is a physics body, because a held Toon has no collision. The game asks
## solid_at() instead. Places are along, across and up, as field_flight_rules.gd says.

const _RULES := preload("res://scenes/buildings/field_flight_rules.gd")
const _LINE := preload("res://scenes/buildings/field_flight_line.gd")
const _BLOCKS := preload("res://scenes/buildings/field_flight_blocks.gd")
const _PAINT := preload("res://scenes/battle/gag_paint.gd")
const _BUILDINGS := preload("res://scenes/buildings/building_rules.gd")
const _ART := "res://assets/buildings/field_office/lawbot/"
const _LIFT := "res://assets/buildings/field_office/field_lift_l.glb"
const _MEMO := "res://assets/buildings/field_office/field_maze_memo.glb"
const _PIECES: PackedStringArray = [
	"shaft_wall", "start_platform", "end_platform", "lamp_platform", "eagle_nest", "propeller_pack",
	"propeller_blades", "whirlwind", "wall_fan", "duct", "paper_stack", "red_tape_ring",
]
## What the other layouts have no use for.
const _ONLY_FIRST: PackedStringArray = ["shaft_wall", "duct", "paper_stack"]
const _KINDS: PackedStringArray = [
	"shaft_wall", "start_platform", "end_platform", "lamp_platform", "cone", "eagle_nest", "propeller1",
	"ring1", "wall_fan", "duct", "paper_stack", "memo", "feather", "redtape",
]
const AIR := Color(0.18, 0.19, 0.32)
const _DOOR_SLIDE := 3.5
const _HEAL_INK := Color(0.0, 0.9, 0.0)
const _BLADE_SIZE := 1.6
const _FEATHER_SIZE := 1.7
const _TAPE_SIZE := 2.4
## How wide a Toon is, to each side, and how tall.
const _HALF := 0.9
const TALL := 5.0
const _WHIRL_FOOT := -22.0
const _SPIN: Array[float] = [200.0, 260.0, 320.0, 380.0]
const _WIND_LONG := 35.0
const _WIND_WIDE := 4.5
const _WIND_PUSH := 40.0
const _STREAKS := 3
const _RAIN_HIGH := 40.0

## Layouts 2 to 5 have a look of their own. Layout 1 has none and is built as it always was.
var layout := 1
var look: Dictionary = {}
var air := AIR
## The way the course goes. Every place and every facing comes from it.
var line := _LINE.new()
var _maker: _BLOCKS
## The walls and floor of each kind of room, by its shape. "" is a straight one.
var _forms: Dictionary[String, _BLOCKS.Form] = {}
var _scenes: Dictionary[String, ArrayMesh] = {}
var _whirl_foot := _WHIRL_FOOT
var _rain: MeshInstance3D
var layouts := PackedStringArray()
var length := 0.0
var sections: Array[Section] = []
## Every lamp in order, for checkpoints.
var lamps := PackedVector3Array()
var _stars := 1
var _pace := 1.0
var _parts: Dictionary[String, Part] = {}
var _near := -99
var _left_door: Node3D
var _right_door: Node3D
var _left_open := Vector3.ZERO
var _right_open := Vector3.ZERO
var _streak_mesh: BoxMesh
var _guide_nest: Node3D
var _peeks: Node3D
## A whirlwind's four rings, as they are and see-through.
var _ring_skins: Array[Material] = []
var _ring_ghosts: Array[Material] = []


## One mesh out of a model, with where it sits in it.
class Part:
	var mesh: Mesh
	var at := Transform3D.IDENTITY
	var skin: Material
	var ghost: Material


class Solid:
	var low := Vector3.ZERO
	var high := Vector3.ZERO
	var shown: Array[MeshInstance3D] = []
	var skin: Material
	var ghost: Material
	var clear := false


## A big prop of layouts 2 to 5: one mesh with a surface for each paint, and its solid boxes.
class Block:
	var node: MeshInstance3D
	var boxes: Array = []
	var skins: Array[Material] = []
	var ghosts: Array[Material] = []
	var clear := false


class Prop:
	var at := Vector3.ZERO
	var node: Node3D
	var back_at := -1.0
	var lamp := false


class Whirl:
	var row := Vector4.ZERO
	var node: Node3D
	var rings: Array[MeshInstance3D] = []
	var clear := false


class Fan:
	var from := Vector3.ZERO
	var way := Vector3.ZERO
	var blades: Node3D
	var streaks: MultiMesh


class Section:
	var root: Node3D
	var solids: Array[Solid] = []
	var blocks: Array[Block] = []
	var props: Array[Prop] = []
	var whirls: Array[Whirl] = []
	var fans: Array[Fan] = []
	var jokes := PackedVector3Array()
	var joke_mesh: MultiMesh
	var got: Array[bool] = []
	var feather := Vector3.ZERO
	var feather_node: Node3D
	var tape := Vector3.ZERO
	var tape_node: Node3D


static func files(wanted: int = 1) -> PackedStringArray:
	var found := PackedStringArray([_LIFT, _MEMO, "res://assets/battle/gags/feather.glb", "res://assets/battle/gags/redtape.glb"])
	for piece: String in _PIECES:
		if not (wanted > 1 and piece in _ONLY_FIRST):
			found.append(_ART + piece + ".glb")
	found.append_array(_BLOCKS.files(_RULES.look(wanted)))
	return found


## The building steps, a few milliseconds each.
func steps(plan: PackedStringArray, stars: int, wanted: int = 1) -> Array[Callable]:
	layouts = plan
	layout = wanted
	look = _RULES.look(layout)
	line.plan(look, plan.size())
	length = float(plan.size()) * _RULES.SECTION
	_stars = stars
	_pace = _RULES.PACE[clampi(stars, 1, 5) - 1]
	var found: Array[Callable] = []
	for piece: String in _PIECES:
		if layout > 1 and piece in _ONLY_FIRST:
			continue
		found.append(_read_part.bind(_ART + piece + ".glb", piece, false))
		found.append(let_draw)
	found.append(_read_small_parts)
	if layout > 1:
		_maker = _BLOCKS.new()
		_maker.look = look
		air = look["air"]
		_whirl_foot = float(look["floor"]) + 0.5
		for skin: String in look["skins"]:
			found.append(_maker.read_skin.bind(skin))
		for model: String in look["art"]:
			found.append(_maker.read_art.bind(model, paint_of))
	for kind: String in _KINDS:
		if not (layout > 1 and kind in _ONLY_FIRST):
			found.append(_peek.bind(kind))
	if layout == 1:
		found.append(_build_shell)
	else:
		for index in range(-1, plan.size()):
			var key := _form_key(index)
			if _forms.has(key):
				continue
			_forms[key] = _form_of(index)
			for first in range(0, (look["scene"] as Array).size(), 3):
				found.append(_maker.scene_rows.bind(_forms[key], first, 3))
			found.append(_finish_form.bind(key))
		found.append(_build_scene)
	found.append(let_draw)
	for index in plan.size():
		found.append(_build_section.bind(index))
		found.append(_hang_pickups.bind(index))
	found.append(let_draw)
	found.append(_build_end)
	found.append(let_draw)
	found.append(_build_guide_nest)
	for index in mini(3, plan.size()):
		found.append(_show_one.bind(index))
	found.append(show_near.bind(0))
	found.append(_drop_peeks)
	return found


## Drawing everything for the first time in one frame would freeze the ride.
func let_draw() -> bool:
	return true


## One of each kind, too small to see, so each is sent to the graphics card on its own.
func _peek(wanted: String) -> bool:
	if _peeks == null:
		_peeks = Node3D.new()
		_peeks.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.01), _RULES.spot(Vector3(-14.0, 0.0, 5.0)))
		add_child(_peeks)
	piece(wanted, _peeks, Transform3D.IDENTITY)
	return true


func _drop_peeks() -> void:
	if _peeks != null:
		_peeks.queue_free()
		_peeks = null


func _show_one(index: int) -> bool:
	sections[index].root.visible = true
	return true


## The art is painted with its own light and shade, so it is drawn as it is. That also makes
## it look the same on every street, whatever sun the street has.
static func paint_of(source: Material, part_name: String) -> Material:
	var base := source as BaseMaterial3D
	if base == null:
		return source
	var skin := base.duplicate() as BaseMaterial3D
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if part_name != "cone":
		skin.albedo_color = Color(0.9, 0.9, 0.93, base.albedo_color.a)
	return skin


func _read_part(path: String, wanted: String, any: bool) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("The Lawbot Field Office is missing %s." % path)
		return
	var model := packed.instantiate() as Node3D
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var part := Part.new()
		part.mesh = piece.mesh
		var above: Node = piece
		while above != model:
			part.at = (above as Node3D).transform * part.at
			above = above.get_parent()
		part.skin = paint_of(piece.get_active_material(0), String(piece.name))
		var ghost := part.skin.duplicate() as BaseMaterial3D
		if ghost != null:
			ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ghost.albedo_color.a = 0.35
			ghost.cull_mode = BaseMaterial3D.CULL_BACK
			part.ghost = ghost
		_parts[wanted if any else String(piece.name)] = part
	model.free()


## The Joke, and the two gags. Their pictures come from a file of their own, so each is made
## once here and its mesh is shared.
func _read_small_parts() -> void:
	_read_part(_MEMO, "memo", true)
	for gag: String in ["feather", "redtape"]:
		var model := _PAINT.make(gag)
		if model == null:
			continue
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var piece := node as MeshInstance3D
			if piece.mesh == null:
				continue
			var part := Part.new()
			part.mesh = piece.mesh
			part.skin = piece.material_override if piece.material_override != null else piece.get_active_material(0)
			_parts[gag] = part
		model.free()
	for ring in 4:
		var found := part("ring%d" % (ring + 1))
		_ring_skins.append(found.skin if found != null else null)
		_ring_ghosts.append(found.ghost if found != null else null)
	_streak_mesh = BoxMesh.new()
	_streak_mesh.size = Vector3(0.14, 0.14, 3.2)
	var pale := StandardMaterial3D.new()
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pale.albedo_color = Color(0.9, 0.96, 1.0, 0.45)
	_streak_mesh.material = pale


func part(wanted: String) -> Part:
	return _parts.get(wanted)


## A piece on its own node, at a place in its parent.
func piece(wanted: String, host: Node3D, at: Transform3D) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var found := part(wanted)
	if found != null:
		made.mesh = found.mesh
		made.material_override = found.skin
		made.transform = at * found.at
	host.add_child(made)
	return made


func _wall_row(host: Node3D, places: Array[Transform3D]) -> void:
	var found := part("shaft_wall")
	if found == null:
		return
	var row := MultiMesh.new()
	row.transform_format = MultiMesh.TRANSFORM_3D
	row.mesh = found.mesh
	row.instance_count = places.size()
	for index in places.size():
		row.set_instance_transform(index, places[index] * found.at)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = row
	shown.material_override = found.skin
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(shown)


func _side_walls(places: Array[Transform3D], along: float) -> void:
	for side: float in [-1.0, 1.0]:
		places.append(Transform3D(Basis(Vector3.UP, PI * 0.5 * side), _RULES.spot(Vector3(along, 34.0 * side, -26.0))))


func _build_shell() -> void:
	piece("start_platform", self, Transform3D.IDENTITY)
	piece("end_platform", self, Transform3D(line.facing(length) * Basis(Vector3.UP, PI), line.spot(Vector3(length + 27.0, 0.0, _RULES.END_FLOOR))))
	var ends: Array[Transform3D] = []
	for along: float in [-85.0, -51.0, -17.0]:
		_side_walls(ends, along)
	for side: float in [-17.0, 17.0]:
		ends.append(Transform3D(Basis.IDENTITY, _RULES.spot(Vector3(-72.0, side, -26.0))))
	_wall_row(self, ends)
	ends.clear()
	for along: float in [length + 17.0, length + 51.0]:
		_side_walls(ends, along)
	for side: float in [-17.0, 17.0]:
		ends.append(Transform3D(Basis(Vector3.UP, PI), _RULES.spot(Vector3(length + 64.0, side, -26.0))))
	_wall_row(self, ends)
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color = AIR
	flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(68.0, length + 140.0)
	sheet.material = flat
	for high: float in [-20.0, 44.0]:
		var shown := MeshInstance3D.new()
		shown.mesh = sheet
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.position = _RULES.spot(Vector3(length * 0.5 - 4.0, 0.0, high))
		add_child(shown)


## The square turn at the start or end of a section, or nothing.
func _bend_on(along: float) -> _LINE.Bend:
	for bend: _LINE.Bend in line.bends:
		if not bend.round_walls and along > bend.from and along < bend.to:
			return bend
	return null


## What makes a section's room different: its turns and its bays. -1 is a plain one.
func _form_of(index: int) -> _BLOCKS.Form:
	var form := _BLOCKS.Form.new()
	if index < 0:
		return form
	var from := float(index) * _RULES.SECTION
	for ends in 2:
		var bend := _bend_on(from + _RULES.SECTION * float(ends))
		if bend == null:
			continue
		var half := (bend.to - bend.from) * bend.bent * 0.5
		var more := absf(tan(half) / bend.bent) - (bend.to - bend.from) * 0.5
		if ends == 0:
			form.lean_in = tan(half)
			form.more_in = more
		else:
			form.lean_out = tan(half)
			form.more_out = more
	for bend: _LINE.Bend in line.bends:
		if bend.round_walls and bend.from < from + 1.0 and bend.to > from + 1.0:
			form.curve = bend.bent
			form.starts_curve = absf(bend.from - from) < 1.0
	for bay: _LINE.Bay in line.bays:
		if bay.section == index:
			form.bays.append([bay.side, bay.from - from, bay.to - from, bay.deep])
	return form


func _form_key(index: int) -> String:
	var form := _form_of(index)
	if form.lean_in == 0.0 and form.lean_out == 0.0 and form.curve == 0.0 and form.bays.is_empty():
		return ""
	return str([form.lean_in, form.lean_out, form.curve, form.starts_curve, form.bays])


func _finish_form(key: String) -> bool:
	_scenes[key] = _maker.scene_done(_forms[key], PackedStringArray())
	return true


## Where a section's room goes. It is straight in its middle, unless its walls are curved.
func _room_frame(index: int) -> Transform3D:
	var from := float(index) * _RULES.SECTION
	if _form_of(index).curve != 0.0:
		return line.frame(from)
	return line.frame(from + _RULES.SECTION * 0.5) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -_RULES.SECTION * 0.5))


## The shell of layouts 2 to 5. One mesh is the walls and the floor of every section, and it
## also stands behind the start and past the end.
func _build_scene() -> void:
	var names := PackedStringArray()
	for piece_name: String in ["start_platform", "end_platform"]:
		var found := part(piece_name)
		if found != null and found.skin is BaseMaterial3D:
			(found.skin as BaseMaterial3D).albedo_color *= look["tint"] as Color
	piece("start_platform", self, Transform3D.IDENTITY)
	piece("end_platform", self, Transform3D(line.facing(length) * Basis(Vector3.UP, PI), line.spot(Vector3(length + 27.0, 0.0, _RULES.END_FLOOR))))
	_add_mesh(self, _scenes[""], line.frame(-_RULES.SECTION))
	_add_mesh(self, _scenes[""], line.frame(length))
	var floor_at := float(look["floor"])
	var roof_at := float(look["roof"])
	var base := String(look["base"])
	# What the two platforms stand on, and the walls behind the two elevators.
	_add_mesh(self, _maker.boxes([
		["box", base, Vector3(-56.0, -29.5, floor_at), Vector3(-3.0, 29.5, -2.2)],
		["box", base, Vector3(-76.0, -60.0, floor_at), Vector3(-72.0, 60.0, roof_at)],
	], names), Transform3D.IDENTITY)
	_add_mesh(self, _maker.boxes([
		["box", base, Vector3(3.0, -29.5, floor_at), Vector3(56.0, 29.5, _RULES.END_FLOOR - 2.2)],
		["box", base, Vector3(64.0, -60.0, floor_at), Vector3(68.0, 60.0, roof_at)],
	], names), line.frame(length))
	if look.has("rain"):
		_build_rain()


func _add_mesh(host: Node3D, mesh: Mesh, at: Transform3D) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.transform = at
	host.add_child(made)
	return made


## Streaks round the camera, all in one mesh that slips down and starts over.
func _build_rain() -> void:
	var roll := RandomNumberGenerator.new()
	roll.seed = 7
	var spots := PackedVector3Array()
	for index in 150:
		var at := Vector3(roll.randf_range(-34.0, 34.0), roll.randf_range(-20.0, 20.0), roll.randf_range(4.0, 80.0))
		for high: float in [-_RAIN_HIGH, 0.0, _RAIN_HIGH]:
			var foot := at + Vector3(0.0, high, 0.0)
			spots.append_array([foot, foot + Vector3(0.45, 2.6, 0.0), foot + Vector3(0.09, 0.0, 0.0)])
	var rows := []
	rows.resize(Mesh.ARRAY_MAX)
	rows[Mesh.ARRAY_VERTEX] = spots
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rows)
	var wet := StandardMaterial3D.new()
	wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.cull_mode = BaseMaterial3D.CULL_DISABLED
	wet.disable_fog = true
	wet.albedo_color = Color(0.75, 0.8, 1.0, 0.28)
	mesh.surface_set_material(0, wet)
	_rain = _add_mesh(self, mesh, Transform3D.IDENTITY)
	_rain.custom_aabb = AABB(Vector3(-50.0, -90.0, -90.0), Vector3(100.0, 180.0, 180.0))


## The storm's sky now and then grows lighter for a moment, softly. Other skies stay as they are.
func air_at(t: float) -> Color:
	if not look.has("flash"):
		return air
	var since := fposmod(t, 13.0)
	return air.lerp(look["flash"] as Color, smoothstep(0.0, 0.25, since) * (1.0 - smoothstep(0.25, 1.3, since)))


func _add_block(section: Section, kind: String, at: Vector3) -> void:
	var made := Block.new()
	var names := PackedStringArray()
	# Some go from wall to wall, wherever the walls are here.
	var walls := line.room_at(at.x, _LINE.WALL) - Vector2.ONE * at.y
	made.node = _add_mesh(section.root, _maker.block(kind, Vector3(0.0, 0.0, at.z), names, walls), line.frame(at.x, at.y))
	for paint: String in names:
		made.skins.append(_maker.skins.get(paint))
		made.ghosts.append(_maker.ghosts.get(paint))
	for box: Array in _maker.solids(kind, Vector3(0.0, 0.0, at.z)):
		var both := _BLOCKS.to_walls(box, walls)
		var low := both[0] as Vector3
		var high := both[1] as Vector3
		# In a bend one unit along is shorter on the inside. The prop is as long as it looks.
		var long := line.stretch(Vector3(at.x, at.y + (low.y + high.y) * 0.5, 0.0))
		var solid := _solid(section, Vector3(at.x + low.x / long, at.y + low.y, low.z), Vector3(at.x + high.x / long, at.y + high.y, high.z))
		made.boxes.append([solid.low, solid.high])
	section.blocks.append(made)


func _solid(section: Section, low: Vector3, high: Vector3, shown: Array[MeshInstance3D] = [], wanted: String = "") -> Solid:
	var made := Solid.new()
	made.low = low
	made.high = high
	made.shown = shown
	var found := part(wanted)
	if found != null:
		made.skin = found.skin
		made.ghost = found.ghost
	section.solids.append(made)
	return made


func _around(section: Section, middle: Vector3, half: Vector3, shown: Array[MeshInstance3D], wanted: String) -> void:
	_solid(section, middle - half, middle + half, shown, wanted)


func _build_section(index: int) -> void:
	var from := Vector3(float(index) * _RULES.SECTION, 0.0, 0.0)
	var table: Dictionary = _RULES.table(layout, layouts[index])
	var section := Section.new()
	section.root = Node3D.new()
	section.root.visible = false
	add_child(section.root)
	sections.append(section)
	var host := section.root
	if layout == 1:
		var walls: Array[Transform3D] = []
		for along: float in [17.0, 51.0, 85.0, 119.0, 153.0]:
			_side_walls(walls, from.x + along)
		_wall_row(host, walls)
	else:
		_add_mesh(host, _scenes[_form_key(index)], _room_frame(index))
		for block: Array in table["blocks"]:
			_add_block(section, String(block[0]), from + (block[1] as Vector3))
	if index == 0:
		_platform(section, -60.0, -4.0, 0.0)
		for step in 3:
			_platform(section, -4.0 + 1.33 * float(step), -4.0 + 1.33 * float(step + 1), -0.57 * float(step + 1))
	if index == layouts.size() - 1:
		_platform(section, length + 4.0, length + 70.0, _RULES.END_FLOOR)
		for step in 3:
			_platform(section, length + 4.0 - 1.33 * float(step + 1), length + 4.0 - 1.33 * float(step), _RULES.END_FLOOR - 0.57 * float(step + 1))
		# The columns on each side of the elevator.
		for side: float in [-11.5, 11.5]:
			_solid(section, Vector3(length + 46.5, side - 1.8, _RULES.END_FLOOR), Vector3(length + 51.5, side + 1.8, 12.0))
	var lamp_at := 0
	for lamp: Vector3 in table["lamps"]:
		# The start platform stands where the very first lamp would be.
		if index > 0 or lamp_at > 0:
			_add_lamp(section, from + lamp)
			_add_prop(section, from + lamp + Vector3(0.0, 0.0, 3.0), true)
		lamp_at += 1
	if index == 0:
		_add_prop(section, Vector3(-14.0, 0.0, 5.0), true)
	for spare: Vector3 in table["props"]:
		_add_prop(section, from + spare, false)
	for stack: Vector3 in table["stacks"]:
		var fan_on := (table["fans"] as Array).any(func(row: Array) -> bool: return row[2] == "stack" and row[0] == stack)
		var foot := from + Vector3(stack.x, stack.y, _WHIRL_FOOT)
		var tall := (stack.z - _WHIRL_FOOT) / 30.0
		var shown: Array[MeshInstance3D] = [piece("paper_stack", host, Transform3D(Basis.from_scale(Vector3(1.0, tall, 1.0)), _RULES.spot(foot)))]
		_solid(section, foot - Vector3(5.2, 5.7, 2.0), Vector3(foot.x + 5.2, foot.y + 5.7, stack.z + (3.0 if fan_on else 0.0)), shown, "paper_stack")
	for duct: Array in table["ducts"]:
		_add_duct(section, from + (duct[0] as Vector3), String(duct[1]))
	for fan: Array in table["fans"]:
		_add_fan(section, from + (fan[0] as Vector3), fan[1] as Vector3, String(fan[2]))
	for row: Vector4 in table["whirls"]:
		_add_whirl(section, Vector4(row.x + from.x, row.y, row.z, row.w))
	for nest: Vector3 in table["nests"]:
		var place := from + nest
		var shown: Array[MeshInstance3D] = [piece("eagle_nest", host, Transform3D(line.facing(place.x), line.spot(place)))]
		var long := 6.0 / line.stretch(place)
		_solid(section, place - Vector3(long, 6.0, 0.0), place + Vector3(long, 6.0, 4.0), shown, "eagle_nest")
		section.feather = place + Vector3(0.0, 0.0, 7.0)


func _platform(section: Section, from: float, to: float, top: float) -> void:
	_solid(section, Vector3(from, -34.0, -40.0), Vector3(to, 34.0, top))


func _add_lamp(section: Section, at: Vector3) -> void:
	lamps.append(at)
	var place := Transform3D(line.facing(at.x), line.spot(at))
	var shown: Array[MeshInstance3D] = [piece("lamp_platform", section.root, place)]
	piece("cone", section.root, place)
	var long := 6.8 / line.stretch(at)
	_solid(section, at - Vector3(long, 6.8, 5.5), at + Vector3(long, 6.8, 0.0), shown, "lamp_platform")


func _add_prop(section: Section, at: Vector3, lamp: bool) -> void:
	var made := Prop.new()
	made.at = at
	made.lamp = lamp
	made.node = Node3D.new()
	made.node.transform = Transform3D(Basis.from_scale(Vector3.ONE * _BLADE_SIZE), line.spot(at))
	section.root.add_child(made.node)
	for blade in 3:
		piece("propeller%d" % (blade + 1), made.node, Transform3D.IDENTITY)
	section.props.append(made)


func _add_duct(section: Section, at: Vector3, kind: String) -> void:
	var shown: Array[MeshInstance3D] = []
	if kind == "x":
		for side: float in [-17.0, 17.0]:
			shown.append(piece("duct", section.root, Transform3D(Basis(Vector3.UP, PI * 0.5), _RULES.spot(at + Vector3(0.0, side, 0.0)))))
		_solid(section, at - Vector3(5.0, 34.0, 0.0), at + Vector3(5.0, 34.0, 10.0), shown, "duct")
		return
	# Stood on its end, its underside is at the back, so it goes 5 back to be in the middle.
	shown.append(piece("duct", section.root, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), _RULES.spot(at + Vector3(-5.0, 0.0, 17.0)))))
	_solid(section, at - Vector3(5.0, 5.0, 0.0), at + Vector3(5.0, 5.0, 34.0), shown, "duct")


func _add_fan(section: Section, at: Vector3, way: Vector3, kind: String) -> void:
	var made := Fan.new()
	made.way = way
	var place := Transform3D.IDENTITY
	if kind == "wall":
		made.from = at + Vector3(0.0, 0.0, 4.5)
		# Its front is +Z, and a fan on the right wall blows to the left.
		place = Transform3D(line.facing(at.x) * Basis(Vector3.UP, PI * 0.5 if way.y < 0.0 else -PI * 0.5), line.spot(at))
	else:
		made.from = at + Vector3(0.0, 0.0, 3.0)
		# On its back, with the blades over the middle of the stack.
		place = Transform3D(line.facing(at.x) * Basis(Vector3.RIGHT, -PI * 0.5), line.spot(at + Vector3(4.5, 0.0, 0.0)))
	piece("wall_fan", section.root, place)
	made.blades = piece("blades", section.root, place)
	var streaks := MultiMesh.new()
	streaks.transform_format = MultiMesh.TRANSFORM_3D
	streaks.mesh = _streak_mesh
	streaks.instance_count = _STREAKS
	made.streaks = streaks
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = streaks
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	section.root.add_child(shown)
	section.fans.append(made)


func _add_whirl(section: Section, row: Vector4) -> void:
	var made := Whirl.new()
	made.row = row
	made.node = Node3D.new()
	made.node.position = line.spot(Vector3(row.x, row.y, _whirl_foot))
	made.node.scale.y = (38.0 - _whirl_foot) / 60.0
	section.root.add_child(made.node)
	for ring in 4:
		made.rings.append(piece("ring%d" % (ring + 1), made.node, Transform3D.IDENTITY))
	section.whirls.append(made)


## Jokes, the feather and the Red Tape.
func _hang_pickups(index: int) -> void:
	var section := sections[index]
	var from := Vector3(float(index) * _RULES.SECTION, 0.0, 0.0)
	var table: Dictionary = _RULES.table(layout, layouts[index])
	# The tables say where a Toon's feet are. The Joke is at his middle.
	for joke: Vector3 in table["jokes"]:
		section.jokes.append(from + joke + Vector3(0.0, 0.0, TALL * 0.5))
		section.got.append(false)
	# Some hang in a pocket of the room, for whoever goes to look.
	for nook: Array in look.get("nooks", []):
		if int(nook[0]) == index:
			section.jokes[int(nook[1])] = from + (nook[2] as Vector3) + Vector3(0.0, 0.0, TALL * 0.5)
	var memo := part("memo")
	if memo != null:
		var row := MultiMesh.new()
		row.transform_format = MultiMesh.TRANSFORM_3D
		row.mesh = memo.mesh
		row.instance_count = section.jokes.size()
		section.joke_mesh = row
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = row
		shown.material_override = memo.skin
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		section.root.add_child(shown)
	section.feather_node = _pickup("feather", section.root, section.feather, _FEATHER_SIZE)
	var tag := Label3D.new()
	tag.text = "+%d" % _BUILDINGS.small_heal(_stars)
	tag.font = ToonGui.sign_font()
	tag.font_size = 64
	tag.pixel_size = 0.032
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = _HEAL_INK
	tag.outline_size = 16
	tag.outline_modulate = Color(0.0, 0.25, 0.0)
	# Above the eagle's hat, so it shows whether he is home or not.
	tag.position.y = 8.5
	section.feather_node.add_child(tag)
	if _RULES.has_tape(index):
		section.tape = from + (table["tape"] as Vector3) + Vector3(0.0, 0.0, TALL * 0.5)
		section.tape_node = _pickup("redtape", section.root, section.tape, _TAPE_SIZE)


## A gag that turns around its own middle.
func _pickup(gag: String, host: Node3D, at: Vector3, size: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = line.spot(at)
	host.add_child(pivot)
	var found := part(gag)
	if found != null:
		var box := found.mesh.get_aabb()
		var turner := Node3D.new()
		turner.name = "Turner"
		pivot.add_child(turner)
		piece(gag, turner, Transform3D(Basis.from_scale(Vector3.ONE * size), -box.get_center() * size))
	return pivot


func _build_end() -> void:
	var packed := load(_LIFT) as PackedScene
	if packed == null:
		return
	var lift := packed.instantiate() as Node3D
	lift.transform = Transform3D(line.facing(length) * Basis(Vector3.UP, PI), line.spot(Vector3(length + _RULES.END_DOOR, 0.0, _RULES.END_FLOOR)))
	add_child(lift)
	_left_door = lift.find_child("left_door", true, false) as Node3D
	_right_door = lift.find_child("right_door", true, false) as Node3D
	if _left_door != null:
		_left_open = _left_door.position
	if _right_door != null:
		_right_open = _right_door.position
	for node: Node in lift.find_children("*", "MeshInstance3D", true, false):
		var shown := node as MeshInstance3D
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in shown.mesh.get_surface_count():
			shown.set_surface_override_material(surface, paint_of(shown.get_active_material(surface), ""))
	set_doors(1.0)


## 1 is shut and 0 is open.
func set_doors(shut: float) -> void:
	if _left_door != null:
		_left_door.position = _left_open.lerp(_left_open + Vector3(_DOOR_SLIDE, 0.0, 0.0), shut)
	if _right_door != null:
		_right_door.position = _right_open.lerp(_right_open - Vector3(_DOOR_SLIDE, 0.0, 0.0), shut)


## One more nest, only for the briefing, where the first lamp would be.
func _build_guide_nest() -> void:
	_guide_nest = Node3D.new()
	add_child(_guide_nest)
	piece("eagle_nest", _guide_nest, Transform3D(Basis.IDENTITY, _RULES.spot(guide_place())))


static func guide_place() -> Vector3:
	return Vector3(16.0, 17.0, -4.0)


func drop_guide_nest() -> void:
	if _guide_nest != null:
		_guide_nest.queue_free()
		_guide_nest = null


## The section a place is in.
func index_at(along: float) -> int:
	return clampi(floori(along / _RULES.SECTION), 0, maxi(sections.size() - 1, 0))


func shows(index: int) -> bool:
	return index >= _near - 1 and index <= _near + 2


## The fog ends before the third section on, so only these are drawn.
func show_near(index: int) -> void:
	if index == _near:
		return
	_near = index
	for at in sections.size():
		sections[at].root.visible = shows(at)


## The solid thing a Toon would be in with his feet here.
func solid_at(at: Vector3) -> Solid:
	if sections.is_empty():
		return null
	for solid: Solid in sections[index_at(at.x)].solids:
		if at.x > solid.low.x - _HALF and at.x < solid.high.x + _HALF and at.y > solid.low.y - _HALF and at.y < solid.high.y + _HALF and at.z > solid.low.z - TALL and at.z < solid.high.z - 0.0001:
			return solid
	return null


## The highest thing to stand on under a Toon, or a very low number.
func ground_under(at: Vector3) -> float:
	var best := -1000.0
	if sections.is_empty():
		return best
	for solid: Solid in sections[index_at(at.x)].solids:
		if at.x > solid.low.x - _HALF and at.x < solid.high.x + _HALF and at.y > solid.low.y - _HALF and at.y < solid.high.y + _HALF and solid.high.z <= at.z + 0.01:
			best = maxf(best, solid.high.z)
	return best


## The wind on a Toon here, a second. Nothing when no fan reaches him.
func wind_at(at: Vector3) -> Vector3:
	var push := Vector3.ZERO
	if sections.is_empty():
		return push
	var middle := at + Vector3(0.0, 0.0, TALL * 0.5)
	for fan: Fan in sections[index_at(at.x)].fans:
		var away := middle - fan.from
		var along := away.dot(fan.way)
		if along <= 0.0 or along >= _WIND_LONG:
			continue
		if (away - fan.way * along).length_squared() < _WIND_WIDE * _WIND_WIDE:
			push += fan.way * _WIND_PUSH * (1.0 - 0.6 * along / _WIND_LONG)
	return push


## What is between the camera and the Toon turns see-through until it is not any more.
func clear_view(eye: Vector3, middle: Vector3, index: int) -> void:
	for at in range(maxi(index - 1, 0), mini(index + 2, sections.size())):
		for solid: Solid in sections[at].solids:
			if solid.shown.is_empty():
				continue
			var hides := _crosses(eye, middle, solid.low, solid.high)
			if hides == solid.clear:
				continue
			solid.clear = hides
			for shown: MeshInstance3D in solid.shown:
				shown.material_override = solid.ghost if hides else solid.skin
		for block: Block in sections[at].blocks:
			var hides := false
			for box: Array in block.boxes:
				hides = hides or _crosses(eye, middle, box[0], box[1])
			if hides == block.clear:
				continue
			block.clear = hides
			for surface in block.skins.size():
				block.node.set_surface_override_material(surface, block.ghosts[surface] if hides else null)
		for whirl: Whirl in sections[at].whirls:
			var hides := whirl.row.x > eye.x - 6.0 and whirl.row.x < middle.x + 1.0
			if hides == whirl.clear:
				continue
			whirl.clear = hides
			for ring in whirl.rings.size():
				whirl.rings[ring].material_override = _ring_ghosts[ring] if hides else _ring_skins[ring]


static func _crosses(from: Vector3, to: Vector3, low: Vector3, high: Vector3) -> bool:
	var near := 0.0
	var far := 1.0
	for axis in 3:
		var way := to[axis] - from[axis]
		if absf(way) < 0.0001:
			if from[axis] < low[axis] or from[axis] > high[axis]:
				return false
			continue
		var one := (low[axis] - from[axis]) / way
		var two := (high[axis] - from[axis]) / way
		near = maxf(near, minf(one, two))
		far = minf(far, maxf(one, two))
	return near <= far


## Turns and moves whatever is near enough to see. `t` is game seconds.
func tick(t: float, delta: float) -> void:
	var turn := fposmod(t * 60.0, 360.0)
	var spin := Basis(Vector3.UP, deg_to_rad(turn))
	if _rain != null:
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			var ahead := -(global_basis.inverse() * camera.global_basis).z
			_rain.transform = Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), to_local(camera.global_position) + Vector3(0.0, -fposmod(t * 70.0, _RAIN_HIGH), 0.0))
	for index in range(maxi(_near - 1, 0), mini(_near + 3, sections.size())):
		var section := sections[index]
		for prop: Prop in section.props:
			var here := t >= prop.back_at
			if prop.node.visible != here:
				prop.node.visible = here
			if here:
				prop.node.rotate_y(delta * 3.0)
		for whirl: Whirl in section.whirls:
			whirl.node.position = line.spot(Vector3(whirl.row.x, _RULES.whirl_across(whirl.row, _pace, t), _whirl_foot))
			for ring in 4:
				whirl.rings[ring].rotation.y = deg_to_rad(fposmod(t * _SPIN[ring], 360.0))
		for fan: Fan in section.fans:
			fan.blades.rotate_object_local(Vector3(0.0, 0.0, 1.0), deg_to_rad(720.0) * delta)
			_blow(fan, t)
		if section.joke_mesh != null:
			for at in section.jokes.size():
				var gone := section.got[at]
				section.joke_mesh.set_instance_transform(at, Transform3D(Basis.from_scale(Vector3.ZERO) if gone else spin * 1.5, line.spot(section.jokes[at])))
		if section.feather_node != null and section.feather_node.visible:
			section.feather_node.get_child(0).set("basis", spin)
		if section.tape_node != null and section.tape_node.visible:
			section.tape_node.get_child(0).set("basis", spin)


func _blow(fan: Fan, t: float) -> void:
	var way := line.facing(fan.from.x) * (_RULES.spot(fan.way) - _RULES.spot(Vector3.ZERO))
	var side := Vector3.UP if absf(way.y) < 0.5 else Vector3.RIGHT
	var facing := Basis.looking_at(way, side)
	var start := line.spot(fan.from)
	for index in _STREAKS:
		var along := fposmod(t * 24.0 + float(index) * _WIND_LONG / float(_STREAKS), _WIND_LONG)
		var round_at := float(index) * TAU / float(_STREAKS) + t * 1.5
		var thin := 1.0 - along / _WIND_LONG
		fan.streaks.set_instance_transform(index, Transform3D(facing.scaled_local(Vector3(thin, thin, 1.0)), start + way * along + facing * Vector3(cos(round_at) * 2.6, sin(round_at) * 2.6, 0.0)))


func take_joke(id: int) -> bool:
	var index := id / _RULES.JOKES
	if id < 0 or index >= sections.size() or sections[index].got[id % _RULES.JOKES]:
		return false
	sections[index].got[id % _RULES.JOKES] = true
	return true
