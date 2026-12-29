extends RefCounted

## The one Jellybean Jar the whole game shows. `art` is the picture for screens and
## barrels, and `model` is the jar a toon holds at the bank. Both are made here, so a
## change to the jar shows up everywhere.

const _INK := "#291f4d"
const _DYES: Array[String] = ["#ff5a78", "#ffc525", "#4cc04c", "#4aa3ff", "#b06ae0", "#ff9a2a", "#38d0d6", "#ff7ab8"]
## The pictures go from an empty jar to a full one in this many steps.
const _STEPS := 20
## The middle of the number plate, as a share of the picture's height.
const PLATE_Y := 0.875
const NUMBER := Color(1.0, 0.93, 0.2)
## The number turns this color once the jar cannot take any more.
const FULL := Color(1.0, 0.5, 0.42)

static var _pictures := {}


## `full` is how much of the jar holds beans, from 0 to 1. `plate` adds the dark
## plate that a number goes on.
static func art(full := 0.75, plate := false) -> Texture2D:
	var step := ceili(clampf(full, 0.0, 1.0) * _STEPS)
	var key := step * 2 + int(plate)
	if not _pictures.has(key):
		var image := Image.new()
		if image.load_svg_from_string(_svg(float(step) / _STEPS, plate)) != OK:
			return null
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_pictures[key] = ImageTexture.create_from_image(image)
	return _pictures[key]


## Shows `count` beans of `most` in `picture`, with the number on its plate. `words`
## takes the number's place on the plate when there is more to say.
static func show(picture: TextureRect, label: Label, count: int, most: int, words := "", tint := NUMBER) -> void:
	picture.texture = art(float(count) / maxi(most, 1), true)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label.text = words if not words.is_empty() else str(count)
	seat_number(label, picture.get_rect(), tint)


## Puts a label's words on the plate of a jar or bucket drawn over `area`, as large as fits.
static func seat_number(label: Label, area: Rect2, tint := NUMBER) -> void:
	var side := minf(area.size.x, area.size.y)
	var px := maxi(int(side * 0.165), 6)
	while px > 6 and ToonGui.sign_font().get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > side * 0.55:
		px -= 1
	ToonGui.style_title(label, tint, px)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var plate := Vector2(side * 0.6, side * 0.2)
	label.size = plate
	label.position = area.get_center() + Vector2(-plate.x * 0.5, side * (PLATE_Y - 0.5) - plate.y * 0.5)


static func _svg(full: float, plate: bool) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var beans := ""
	var top := 200.0 if full <= 0.0 else lerpf(158.0 if plate else 182.0, 60.0, full)
	var row := 0
	var y := 66.0
	while y < 188.0:
		var x := 14.0 + (row % 2) * 9.0
		while x < 190.0:
			var at := Vector2(x + rng.randf_range(-2.5, 2.5), y + rng.randf_range(-2.0, 2.0))
			var turn := rng.randf_range(-50.0, 50.0)
			var dye := _DYES[rng.randi() % _DYES.size()]
			var side := pow((absf(at.x - 100.0) + 11.0) / 90.0, 2.6) + pow((absf(at.y - 119.0) + 9.0) / 72.0, 2.6)
			if side <= 1.0 and at.y >= top:
				beans += "<g transform='translate(%.1f %.1f) rotate(%.0f)'><ellipse rx='12.5' ry='8.5' fill='%s' stroke='%s' stroke-width='2.4'/><ellipse cx='-3' cy='-3.4' rx='5' ry='1.9' fill='#fff' fill-opacity='0.75'/></g>" % [at.x, at.y, turn, dye, _INK]
			x += 18.0
		y += 11.5
		row += 1
	var body := "M50 48C20 60 7 88 8 119 9 162 34 192 62 192H138C166 192 191 162 192 119 193 88 180 60 150 48Z"
	var words := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 200 200' width='320' height='320'><defs>"
	words += "<linearGradient id='g' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#f4fdff' stop-opacity='0.72'/><stop offset='1' stop-color='#a9defa' stop-opacity='0.9'/></linearGradient>"
	words += "<linearGradient id='l' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#ff8a78'/><stop offset='1' stop-color='#dc3030'/></linearGradient>"
	words += "<linearGradient id='p' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#4b6fe0'/><stop offset='1' stop-color='#2a3a9c'/></linearGradient></defs>"
	words += "<path d='%s' fill='url(#g)'/>%s" % [body, beans]
	words += "<path d='M31 76Q18 96 19 124' fill='none' stroke='#fff' stroke-opacity='0.9' stroke-width='8' stroke-linecap='round'/><path d='M178 104Q180 128 171 148' fill='none' stroke='#fff' stroke-opacity='0.6' stroke-width='5' stroke-linecap='round'/>"
	words += "<path d='%s' fill='none' stroke='%s' stroke-width='6' stroke-linejoin='round'/>" % [body, _INK]
	words += "<rect x='40' y='9' width='120' height='40' rx='11' fill='url(#l)' stroke='%s' stroke-width='6'/>" % _INK
	words += "<path d='M60 27V42M80 27V42M100 27V42M120 27V42M140 27V42' stroke='#a81f28' stroke-width='4' stroke-linecap='round'/><rect x='51' y='15' width='98' height='7' rx='3.5' fill='#fff' fill-opacity='0.6'/>"
	if plate:
		words += plate_svg()
	return words + "</svg>"


## The dark blue plate with a gold rim that the jar and the fish bucket wear.
static func plate_svg() -> String:
	var words := "<rect x='33' y='150' width='134' height='49' rx='14' fill='%s'/><rect x='36' y='153' width='128' height='43' rx='11.5' fill='#ffcc26'/><rect x='41' y='158' width='118' height='33' rx='8' fill='#33459f' stroke='%s' stroke-width='2.5'/>" % [_INK, _INK]
	return words + "<rect x='46' y='161' width='108' height='9' rx='4.5' fill='#fff' fill-opacity='0.16'/>"


## The jar as a solid thing, in the old model's place and size: its own up is Z, it
## is 2.35 across, and it stands from -0.59 to 1.56.
static func model(full := 0.75) -> Node3D:
	var jar := Node3D.new()
	jar.name = "JellybeanJar"
	var stand := Node3D.new()
	stand.transform = Transform3D(Basis(Vector3.RIGHT, Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0)), Vector3(0.0, 0.0, -0.592))
	jar.add_child(stand)
	var side := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.92, 0.12), Vector2(1.11, 0.42), Vector2(1.176, 0.78), Vector2(1.12, 1.12), Vector2(0.94, 1.42), Vector2(0.66, 1.62), Vector2(0.62, 1.7)])
	var lid := PackedVector2Array([Vector2(0.0, 1.64), Vector2(0.72, 1.64), Vector2(0.74, 1.68), Vector2(0.74, 2.04), Vector2(0.68, 2.12), Vector2(0.0, 2.156)])
	_add(stand, "Beans", null, null)
	var beans := stand.get_node("Beans") as MultiMeshInstance3D
	beans.multimesh = _beans(side, full)
	beans.material_override = _paint(Color.WHITE, true)
	_add(stand, "Rim", _turned(side, 0.045, Color("#291f4d"), Color("#291f4d")), _paint(Color.WHITE, true, BaseMaterial3D.CULL_FRONT))
	_add(stand, "Glass", _turned(side, 0.0, Color(0.62, 0.85, 1.0, 0.38), Color(0.93, 1.0, 1.0, 0.3)), _paint(Color.WHITE, true, BaseMaterial3D.CULL_BACK, true))
	_add(stand, "LidRim", _turned(lid, 0.045, Color("#291f4d"), Color("#291f4d")), _paint(Color.WHITE, true, BaseMaterial3D.CULL_FRONT))
	_add(stand, "Lid", _turned(lid, 0.0, Color("#d22c2e"), Color("#ff8a78")), _paint(Color.WHITE, true))
	return jar


static func _add(to: Node3D, called: String, mesh: Mesh, paint: Material) -> void:
	var piece: GeometryInstance3D = MultiMeshInstance3D.new() if mesh == null else MeshInstance3D.new()
	piece.name = called
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.material_override = paint
	if mesh != null:
		(piece as MeshInstance3D).mesh = mesh
	to.add_child(piece)


static func _paint(tint: Color, by_vertex: bool, cull := BaseMaterial3D.CULL_BACK, clear := false) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = tint
	paint.vertex_color_use_as_albedo = by_vertex
	paint.cull_mode = cull
	if clear:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return paint


## Spins an outline around the jar's middle. `fat` pushes it outward, for the dark rim.
static func _turned(line: PackedVector2Array, fat: float, low: Color, high: Color) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 24
	for step: int in line.size():
		var spot := line[step]
		var before := line[maxi(step - 1, 0)]
		var after := line[mini(step + 1, line.size() - 1)]
		var out := Vector2((after - before).y, -(after - before).x).normalized() * fat
		for turn: int in around + 1:
			var angle := TAU * turn / around
			# One bright stripe down the side makes it look shiny.
			var shine := pow(maxf(cos(angle - 0.9), 0.0), 24.0) * 0.6 if fat <= 0.0 else 0.0
			var dye := low.lerp(high, float(step) / (line.size() - 1))
			tool.set_color(Color(dye.lerp(Color.WHITE, shine), minf(dye.a + shine, 1.0)))
			tool.add_vertex(Vector3(cos(angle) * (spot.x + out.x), spot.y + out.y, sin(angle) * (spot.x + out.x)))
	for step: int in line.size() - 1:
		for turn: int in around:
			var at := step * (around + 1) + turn
			for corner: int in [at, at + 1, at + around + 1, at + 1, at + around + 2, at + around + 1]:
				tool.add_index(corner)
	return tool.commit()


static func _beans(side: PackedVector2Array, full: float) -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots: Array[Vector3] = []
	var top := lerpf(0.1, 1.6, clampf(full, 0.0, 1.0))
	var y := 0.16
	while y <= top and full > 0.0:
		var wide := 0.0
		for step: int in side.size() - 1:
			if y >= side[step].y and y <= side[step + 1].y:
				wide = lerpf(side[step].x, side[step + 1].x, inverse_lerp(side[step].y, side[step + 1].y, y))
		# Only the beans by the glass and on the top can be seen.
		var last := y + 0.2 > top
		var ring := wide - 0.2
		while ring > 0.0:
			var count := maxi(int(TAU * ring / 0.3), 1)
			for bean: int in count:
				var angle := TAU * bean / count + y * 3.0
				spots.append(Vector3(cos(angle) * ring, y + rng.randf_range(-0.03, 0.03), sin(angle) * ring))
			if not last:
				break
			ring -= 0.27
		y += 0.2
	var shape := SphereMesh.new()
	shape.radius = 0.13
	shape.height = 0.26
	shape.radial_segments = 10
	shape.rings = 5
	var beans := MultiMesh.new()
	beans.transform_format = MultiMesh.TRANSFORM_3D
	beans.use_colors = true
	beans.mesh = shape
	beans.instance_count = spots.size()
	for bean: int in spots.size():
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(0.0, TAU), rng.randf_range(-0.7, 0.7)))
		beans.set_instance_transform(bean, Transform3D(turn.scaled_local(Vector3(1.35, 0.9, 0.9)), spots[bean]))
		beans.set_instance_color(bean, Color(_DYES[rng.randi() % _DYES.size()]).darkened(rng.randf_range(0.0, 0.18)))
	return beans
