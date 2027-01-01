extends Node3D

## The inside of an estate house, made to match the outside. The room keeps its old
## walls, so furniture, windows and wallpaper all stay where Toons put them. This adds
## the trim, ceiling, archways and front door of whichever house the owner lives in, and
## gives the furniture a house comes with the same look. tools/estate_rooms makes it all.

const _HOUSE := preload("res://scenes/estate/estate_house.gd")
const _UPSTAIRS := preload("res://scenes/interiors/house_upstairs.gd")
const _MODEL := "res://assets/estate/rooms/estate_rooms.glb"
const _TEX := "res://assets/estate/rooms/tex/"
const _LOOK := 0.5
## The models have y up and face +z. The room's old pieces have z up and face -y.
const _TURNED := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
const _DRESS := {
	"s_bed": "bed", "s_closet": "closet", "s_fireplace": "fireplace",
	"s_chair1": "chair", "s_chair2": "chair", "s_chair3": "chair",
	"s_rug1": "rug", "s_rug2": "rug", "s_rug3": "rug",
}
## The cottage's walls are tinted for the seat, like its outside.
const _TINTS: Array[Color] = [
	Color(1.0, 0.95, 0.80), Color(1.0, 0.89, 0.82), Color(0.87, 0.94, 0.99),
	Color(0.94, 0.90, 0.99), Color(0.90, 0.97, 0.83), Color(1.0, 0.94, 0.74),
]
const _CEILINGS := {
	"cottage": Color(0.98, 0.93, 0.82), "mushroom": Color(0.93, 0.82, 0.65), "pumpkin": Color(0.95, 0.66, 0.32),
	"treehouse": Color(0.55, 0.72, 0.38), "bigtop": Color(0.89, 0.34, 0.29), "pie": Color(0.99, 0.88, 0.88),
	"lighthouse": Color(0.80, 0.90, 0.96), "spooky": Color(0.24, 0.18, 0.35), "rocket": Color(0.20, 0.28, 0.50),
}
const _PARTS := {"wallpaper": "paper", "border": "border", "wainscoting": "panel", "flooring": "floor", "moulding": "mould"}
## The walls, as x and z along the floor, with the room on the right-hand side.
const _WALLS: Array[Array] = [
	[Vector2(-19, 26), Vector2(7, 26), Vector2(10, 25), Vector2(14, 22), Vector2(16, 17), Vector2(16, 7), Vector2(13.7, 1.8), Vector2(10, -1), Vector2(7, -2), Vector2(-19, -2), Vector2(-19, 26)],
	[Vector2(-1, -3), Vector2(-1, -26), Vector2(-24, -26), Vector2(-24, -3), Vector2(-1, -3)],
	[Vector2(-16, 27), Vector2(-16, 33), Vector2(-8, 33), Vector2(-8, 27), Vector2(-16, 27)],
]

static var _meshes: Dictionary = {}
static var _paints: Dictionary = {}
static var _now := ""
static var _seat := 0

## The second storey and the stairs up to it.
var upstairs: _UPSTAIRS
var _shown := -1
var _wait := _LOOK


static func place(host: Node) -> void:
	_now = ""
	if host == null or host.get_node_or_null("HouseRoom") != null or not ResourceLoader.exists(_MODEL):
		return
	_seat = clampi(int(host.get("estate_slot")), 0, 5) if "estate_slot" in host else 0
	_now = _name_of(_HOUSE.wanted(_seat))
	var room := (load("res://scenes/interiors/house_rooms.gd") as GDScript).new() as Node3D
	room.name = "HouseRoom"
	host.add_child(room)


static func _name_of(id: int) -> String:
	var kind := String(_HOUSE.row(id)["model"])
	return "cottage%d" % _seat if kind == "base" else kind


static func look_name() -> String:
	return _now


## What the walls and floor look like until the owner picks something else.
static func surface(kind: String) -> Dictionary:
	if _now == "":
		return {}
	var plain := "cottage" if _now.begins_with("cottage") else _now
	var row := {"texture": _TEX + plain + "_" + String(_PARTS[kind]) + ".png", "own": true}
	if kind == "wallpaper":
		var tint := _TINTS[_seat] if plain == "cottage" else Color.WHITE
		row["color"] = [tint.r, tint.g, tint.b]
		row["border"] = _TEX + plain + "_border.png"
		row["border_color"] = row["color"]
		var above: Color = _CEILINGS[plain]
		row["ceiling"] = [above.r, above.g, above.b]
	return row


static func dresses(id: String) -> bool:
	return _DRESS.has(id)


## Swaps the old bed, wardrobe and the rest for this house's own. The bank and the
## phone keep their models, because Toons act on their moving parts.
static func dress(id: String, source: Node3D, holder: Node3D) -> void:
	if _now == "" or not _DRESS.has(id):
		return
	for old in source.get_children():
		source.remove_child(old)
		old.free()
	var part := String(_DRESS[id])
	source.add_child(_piece(part))
	if part == "fireplace":
		var flame := _piece("fire")
		flame.name = "Fire"
		flame.material_override = _flames()
		source.add_child(flame)
	holder.set_meta("dressed", true)


static func _piece(part: String) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = "Look"
	piece.mesh = _mesh(_now + "_" + part)
	piece.basis = _TURNED
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_coat(piece)
	return piece


static func _mesh(called: String) -> Mesh:
	if _meshes.is_empty():
		var model := (load(_MODEL) as PackedScene).instantiate()
		for node in model.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = (node as MeshInstance3D).mesh
		model.free()
	return _meshes.get(called) as Mesh


## The models carry their own shading, so the room's light leaves them alone.
static func _coat(piece: MeshInstance3D) -> void:
	if piece.mesh == null:
		return
	for index in piece.mesh.get_surface_count():
		var from := piece.mesh.surface_get_material(index) as StandardMaterial3D
		if from == null:
			continue
		if not _paints.has(from.resource_name):
			var paint := from.duplicate() as StandardMaterial3D
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true
			_paints[from.resource_name] = paint
		piece.set_surface_override_material(index, _paints[from.resource_name] as Material)


static func _flames() -> ShaderMaterial:
	if not _paints.has("flames"):
		var shader := Shader.new()
		shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;\nvoid vertex() {\n\tfloat up = VERTEX.y - 1.2;\n\tfloat beat = TIME * 7.0 + VERTEX.z * 9.0;\n\tVERTEX.x += sin(beat + up * 2.4) * 0.09 * up;\n\tVERTEX.y += sin(beat * 1.3) * 0.12 * up;\n}\nvoid fragment() {\n\tALBEDO = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb, vec3(float(OUTPUT_IS_SRGB)));\n}\n"
		var paint := ShaderMaterial.new()
		paint.shader = shader
		_paints["flames"] = paint
	return _paints["flames"] as ShaderMaterial


func _ready() -> void:
	upstairs = _UPSTAIRS.new()
	add_child(upstairs)
	upstairs.build(get_parent())
	_build()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _LOOK
	# A new house can be picked over the phone, while the owner stands in the old one.
	if _HOUSE.wanted(_seat) == _shown or _busy():
		return
	_build()
	var host := get_parent()
	(load("res://scenes/interiors/house_furniture.gd") as GDScript).call("redress", host)
	(load("res://scenes/interiors/house_surfaces.gd") as GDScript).call("apply", host)


func _busy() -> bool:
	var leaf := get_parent().find_child("rightDoor", true, false) as Node3D
	return leaf != null and leaf.visible


## The ceiling is lifted off while the owner looks down on the room to decorate it. With it
## goes the floor above, and the furniture there.
func lift_roof(off: bool, up: bool = false) -> void:
	var over := get_node_or_null("Over") as Node3D
	if over != null:
		over.visible = not off
	upstairs.show_floor(-1 if not off else int(up))
	var root := get_parent().get_node_or_null("OrderedFurniture")
	if root == null:
		return
	for node in root.get_children():
		var piece := node as Node3D
		if piece != null:
			piece.visible = not off or _UPSTAIRS.is_up(piece.global_position) == up


func _build() -> void:
	_shown = _HOUSE.wanted(_seat)
	_now = _name_of(_shown)
	for old in get_children():
		if old == upstairs:
			continue
		remove_child(old)
		old.free()
	for part: Array in [["trim", "Trim"], ["over", "Over"]]:
		var piece := _piece(String(part[0]))
		piece.name = String(part[1])
		piece.basis = Basis.IDENTITY
		add_child(piece)
	add_child(_shade(_WALLS, 0.0))
	var above := {"Shade": _shade([_WALLS[0]], _UPSTAIRS.LIFT)}
	for part: Array in [["stairs", "Stairs"], ["up", "Trim"], ["upover", "Over"]]:
		var piece := _piece(String(part[0]))
		piece.name = String(part[1])
		piece.basis = Basis.IDENTITY
		above[part[1]] = piece
	upstairs.dress(above)
	for old_arch: String in ["arch", "arch1"]:
		var arch := get_parent().find_child(old_arch, true, false) as Node3D
		if arch != null:
			arch.visible = false
	var door := get_parent().find_child("door_0", true, false) as Node3D
	if door != null:
		for old in door.get_children():
			door.remove_child(old)
			old.free()
		door.basis = Basis.from_scale(Vector3(1.3, 1.3, 1.3))
		_HOUSE.hang(door, _shown, _seat)


## A soft shadow where the walls meet the floor and under the top trim. Without it
## the room is one flat colour from corner to corner.
func _shade(walls: Array, base: float) -> MeshInstance3D:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for path: Array in walls:
		var count := path.size() - 1
		for index in count:
			var a: Vector2 = path[index]
			var b: Vector2 = path[index + 1]
			var before: Vector2 = path[(index - 1 + count) % count]
			var after: Vector2 = path[(index + 2) % count] if index + 2 != count + 1 else path[1]
			var out_a := _corner(before, a, b)
			var out_b := _corner(a, b, after)
			_strip(made, _at(a, out_a, 0.0, 0.014), _at(b, out_b, 0.0, 0.014), _at(b, out_b, 3.0, 0.014), _at(a, out_a, 3.0, 0.014), 0.34)
			_strip(made, _at(a, out_a, 0.03, 12.1), _at(b, out_b, 0.03, 12.1), _at(b, out_b, 0.03, 8.6), _at(a, out_a, 0.03, 8.6), 0.20)
	var shade := MeshInstance3D.new()
	shade.name = "Shade"
	shade.position.y = base
	shade.mesh = made.commit()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.render_priority = -1
	shade.material_override = paint
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shade


func _corner(a: Vector2, b: Vector2, c: Vector2) -> Vector2:
	var one := (b - a).normalized()
	var two := (c - b).normalized()
	var sum := Vector2(one.y, -one.x) + Vector2(two.y, -two.x)
	return sum * (2.0 / maxf(sum.length_squared(), 0.3))


func _at(wall: Vector2, out: Vector2, far: float, high: float) -> Vector3:
	return Vector3(wall.x + out.x * far, high, wall.y + out.y * far)


func _strip(made: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, dark: float) -> void:
	var ink := Color(0.10, 0.06, 0.12, dark)
	var clear := Color(0.10, 0.06, 0.12, 0.0)
	for corner: Array in [[a, ink], [b, ink], [c, clear], [a, ink], [c, clear], [d, clear]]:
		made.set_color(corner[1] as Color)
		made.add_vertex(corner[0] as Vector3)
