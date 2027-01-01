extends CanvasLayer

## The Toon Resistance talks to the party in a Field Office. CogdoGameMovie
## puts the line on a white card with the dog in his Cog suit beside it.
## CogdoElevatorMovie and CogdoExecutiveSuiteIntro add the riveted panel,
## with a dark window for his head and a speech bubble.

const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _SharpView := preload("res://scenes/gui/sharp_view.gd")
const _LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _PANEL := "res://assets/buildings/field_office/field_flythru.glb"
const _BARK := "res://assets/audio/dial/AV_dog_long.mp3"
const _TITLE_INK := Color(1.0, 0.33, 0.33)
# The part of the screen the panel and its bubble cover: middle, then size.
const _BOARD := Rect2(0.05, -0.67, 2.5, 0.68)
# The dog is 0.18 of his size with his feet at -1.27, cut off 2.45 up.
const _DOG_SCALE := 0.18
const _DOG_CUT := 2.45
const _DOG_AT := Vector2(-0.73, -1.27)
const _DOG_BOX := Vector2(0.7, 0.4)
# How wide a line can be inside the bubble.
const _BUBBLE_ROOM := 1.45
## The office's stars, across and down, over the words on the plain card.
const _STAR_ROOM := 0.13
## Bronze, silver and gold, and the darker line around each.
const _STAR_FILL: Array[Color] = [Color(0.82, 0.48, 0.22), Color(0.66, 0.7, 0.76), Color(1.0, 0.8, 0.12)]
const _STAR_EDGE: Array[Color] = [Color(0.42, 0.2, 0.06), Color(0.27, 0.3, 0.37), Color(0.55, 0.33, 0.0)]

var _board: _SharpView
var _bubble: Control
var _title: Label
var _card: ColorRect
var _line: Label
var _portrait: _SharpView
var _suit: StreetCog
var _star_row: Control
var _stars := 0
var _said := ""
var _framed := false


func _ready() -> void:
	layer = 23
	_build_board()
	_card = ColorRect.new()
	_card.color = Color.WHITE
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_title = _words()
	_line = _words()
	_star_row = Control.new()
	_star_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star_row.draw.connect(_draw_stars)
	_star_row.resized.connect(_star_row.queue_redraw)
	add_child(_star_row)
	visible = false


## What the card is made of, for whoever wants to read it ahead of time.
static func files() -> PackedStringArray:
	var found := PackedStringArray([_PANEL, "res://assets/cogs/suits/sc.glb", "res://assets/toons/parts/legs_m.glb", "res://assets/toons/parts/torso_ss.glb", "res://assets/toons/heads/dss.glb"])
	found.append_array(_LOOKS.files("field.ranger"))
	return found


## The dog takes longer to put together than the rest of the card, so whoever makes the
## card ahead of time can leave him for another frame.
func finish() -> void:
	if _portrait == null:
		_build_portrait()


## tt_m_gui_csa_flyThru. The panel is a model with its picture folded over it, so
## the flat picture cannot stand in for it. It is drawn here at one unit to the
## screen's one, in the original's scales and places.
func _build_board() -> void:
	_board = _SharpView.new()
	_board.name = "Board"
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	var view := SubViewport.new()
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	_board.add_child(view)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = _BOARD.size.y
	cam.near = 0.05
	cam.position = Vector3(_BOARD.position.x, _BOARD.position.y, 2.0)
	view.add_child(cam)
	var packed := load(_PANEL) as PackedScene
	if packed == null:
		return
	var model := packed.instantiate()
	_board_piece(view, model, "background", Vector3(0.14, -0.6667, 0.0), Vector3(5.2, 5.2, 5.2))
	model.free()
	_bubble = Control.new()
	_bubble.name = "Bubble"
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.draw.connect(_draw_bubble)
	_bubble.resized.connect(_bubble.queue_redraw)
	add_child(_bubble)


## The chat bubble, in the place and size the original gives its own. That one is
## a few triangles, and black shows through at its corners when it is this wide.
func _draw_bubble() -> void:
	var room := _bubble.size
	var edge := maxf(room.y * 0.04, 1.5)
	var left := room.x * 0.075
	var the_round := room.y * 0.22
	var shape := PackedVector2Array()
	var corners: Array[Vector2] = [Vector2(room.x - edge - the_round, edge + the_round), Vector2(room.x - edge - the_round, room.y - edge - the_round), Vector2(left + the_round, room.y - edge - the_round), Vector2(left + the_round, edge + the_round)]
	for corner in corners.size():
		for step in 9:
			shape.append(corners[corner] + Vector2.from_angle(PI * 0.5 * (float(corner) - 1.0 + float(step) / 8.0)) * the_round)
		if corner == 2:
			shape.append(Vector2(left, room.y * 0.74))
			shape.append(Vector2(edge, room.y * 0.58))
			shape.append(Vector2(left, room.y * 0.6))
	_bubble.draw_colored_polygon(shape, Color.WHITE)
	shape.append(shape[0])
	_bubble.draw_polyline(shape, Color.BLACK, edge, true)


func _board_piece(view: SubViewport, model: Node, piece: String, at: Vector3, size: Vector3) -> void:
	var source := model.find_child(piece, true, false) as MeshInstance3D
	if source == null:
		return
	var the_show := MeshInstance3D.new()
	the_show.mesh = source.mesh
	# The model lies in Panda's X and Z.
	the_show.transform = Transform3D(Basis.from_scale(size) * Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), at)
	for surface in source.mesh.get_surface_count():
		var made := source.get_active_material(surface) as BaseMaterial3D
		if made == null:
			continue
		var skin := made.duplicate() as BaseMaterial3D
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		the_show.set_surface_override_material(surface, skin)
	view.add_child(the_show)


func _words() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


## A title puts the line on the wooden panel. Without one it is the plain card, which
## can have a row of gold stars over the words.
func say(text: String, title: String = "", framed: bool = false, stars: int = 0) -> void:
	finish()
	_framed = framed
	_stars = 0 if framed else stars
	_star_row.queue_redraw()
	_title.text = title
	_line.text = text
	visible = true
	if _said != text:
		_said = text
		_bark()
	_lay_out()


func _draw_stars() -> void:
	if _stars <= 0:
		return
	var wide := _star_row.size.x / float(_stars)
	for index in _stars:
		var metal: int = _RULES.star_metal(index + 1)
		var middle := Vector2(wide * (float(index) + 0.5), _star_row.size.y * 0.54)
		var shape := PackedVector2Array()
		for point in 10:
			var reach := _star_row.size.y * (0.46 if point % 2 == 0 else 0.2)
			shape.append(middle + Vector2.from_angle(-PI * 0.5 + PI * 0.2 * float(point)) * reach)
		_star_row.draw_colored_polygon(shape, _STAR_FILL[metal])
		shape.append(shape[0])
		_star_row.draw_polyline(shape, _STAR_EDGE[metal], maxf(_star_row.size.y * 0.05, 1.0), true)


func quiet() -> void:
	visible = false
	_said = ""


func _bark() -> void:
	var stream := ToonAudio.stream(_BARK)
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	add_child(player)
	player.stream = stream
	player.finished.connect(player.queue_free)
	player.play()


func _process(delta: float) -> void:
	if visible:
		_lay_out()
		if _suit != null:
			_suit.play_step(false, delta)


## The numbers are aspect2d places from the original: up is one unit from the
## middle of the screen.
func _lay_out() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 1.0:
		return
	_board.visible = _framed
	_bubble.visible = _framed
	_title.visible = _framed
	_card.visible = not _framed
	var unit := view.y * 0.5
	ToonGui.place(_board, view, _BOARD.position.x, _BOARD.position.y, _BOARD.size.x, _BOARD.size.y)
	ToonGui.place(_bubble, view, 0.26, -0.765, 1.78, 0.219)
	var line_px := maxi(int(round(0.06 * unit)), 8)
	ToonGui.style_label(_title, _TITLE_INK, maxi(int(round(0.088 * unit)), 8), Color(0, 0, 0, 0), 0)
	_title.add_theme_font_override("font", ToonGui.sign_font())
	ToonGui.place(_title, view, 0.154, -0.55, 1.6, 0.12)
	ToonGui.style_label(_line, Color.BLACK, line_px, Color(0, 0, 0, 0), 0)
	var words := _measure(line_px) / unit
	if _framed and words.x > _BUBBLE_ROOM:
		line_px = maxi(int(float(line_px) * _BUBBLE_ROOM / words.x), 8)
		ToonGui.style_label(_line, Color.BLACK, line_px, Color(0, 0, 0, 0), 0)
		words = _measure(line_px) / unit
	var middle := -0.765 if _framed else -0.76
	var across := 0.32
	ToonGui.place(_line, view, across, middle, words.x + 0.04, words.y)
	var top := _STAR_ROOM if _stars > 0 else 0.0
	ToonGui.place(_card, view, across, middle + top * 0.5, words.x + 0.06, words.y + 0.02 + top)
	_star_row.visible = _stars > 0
	ToonGui.place(_star_row, view, across, middle + words.y * 0.5 + top * 0.5, _STAR_ROOM * float(maxi(_stars, 1)), _STAR_ROOM)
	ToonGui.place(_portrait, view, _DOG_AT.x, _DOG_AT.y + _DOG_CUT * _DOG_SCALE + _DOG_BOX.y * 0.5, _DOG_BOX.x, _DOG_BOX.y)


func _measure(px: int) -> Vector2:
	var size := _line.get_theme_font("font").get_multiline_string_size(_line.text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, px)
	size.y += float(_line.get_theme_constant("line_spacing") * _line.text.count("\n"))
	return size


func _build_portrait() -> void:
	# CogdoMazeGameIntro. The resistance dog wears a Short Change suit, head showing.
	var box := _SharpView.new()
	box.name = "Resistance"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var view := SubViewport.new()
	view.msaa_3d = Viewport.MSAA_4X
	view.transparent_bg = true
	view.own_world_3d = true
	box.add_child(view)
	var stage := Node3D.new()
	view.add_child(stage)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-28.0, 18.0, 0.0)
	light.light_energy = 1.3
	stage.add_child(light)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = _DOG_BOX.y / _DOG_SCALE
	cam.current = true
	stage.add_child(cam)
	var suit := StreetCog.new()
	stage.add_child(suit)
	suit.present(_cog_row(), {})
	suit.set_process(false)
	suit.play_step(false, 0.0)
	# makeSuit pulls the suit to twice its height, so its collar is at his chin.
	suit.scale = Vector3(1.0, 2.0, 1.0)
	suit.position.y = -4.4
	suit.rotation.y = PI
	var actor := ToonActor.new()
	stage.add_child(actor)
	var style := ToonStyle.new()
	style.first_name = "Resistance"
	style.head = "dss"
	style.torso = "ss"
	style.legs = "m"
	style.gender = "m"
	style.arm_color = 2
	style.glove_color = 0
	style.leg_color = 2
	style.head_color = 2
	style.top_tex = 1
	style.top_color = 8
	style.bot_tex = 1
	style.bot_color = 14
	_LOOKS.show(actor, style, "field.ranger")
	actor.set_locomotion(0.0, false, false, 0.0)
	var neck := suit.find_child("joint_head", true, false)
	if neck != null:
		for piece in neck.get_children():
			if piece is Node3D:
				(piece as Node3D).visible = false
	# Only his head and neck show. The suit covers the rest of him.
	var head := actor.find_child("def_head", true, false)
	for mesh in actor.find_children("*", "MeshInstance3D", true, false):
		if (head == null or not head.is_ancestor_of(mesh)) and not String(mesh.name).to_lower().contains("neck"):
			(mesh as MeshInstance3D).visible = false
	# The box ends at the clip plane. He faces +Z.
	cam.position = Vector3(0.0, _DOG_CUT + cam.size * 0.5, 12.0)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-8.0, 180.0, 0.0)
	fill.light_energy = 1.2
	stage.add_child(fill)
	_suit = suit
	_portrait = box


func _cog_row() -> Dictionary:
	for item in CogCatalog.cog_rows():
		if item is Dictionary and String((item as Dictionary).get("code", "")) == "sc":
			return (item as Dictionary).duplicate()
	return {"code": "sc", "name": "Short Change", "dept": "m", "body": "c", "height": 4.0, "level": 1}
