extends CanvasLayer

## The Toon Resistance talks to the party in a Field Office. CogdoGameMovie
## puts the line on a white card with the dog in his Cog suit beside it.
## CogdoElevatorMovie and CogdoExecutiveSuiteIntro add the wooden panel.

const _PANEL := "res://assets/buildings/field_office/field_flythru_0.png"
const _BUBBLE := "res://assets/buildings/field_office/field_flythru_1.png"
const _BARK := "res://assets/audio/dial/AV_dog_long.mp3"
const _TITLE_INK := Color(1.0, 0.33, 0.33)

var _back: TextureRect
var _paper: TextureRect
var _title: Label
var _card: ColorRect
var _line: Label
var _portrait: SubViewportContainer
var _said := ""
var _framed := false


func _ready() -> void:
	layer = 23
	_back = _picture(_PANEL, Rect2(0.017, 0.209, 0.356, 0.28))
	_paper = _picture(_BUBBLE, Rect2(0.014, 0.526, 0.466, 0.456))
	_card = ColorRect.new()
	_card.color = Color.WHITE
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_title = _words()
	_line = _words()
	_build_portrait()
	visible = false


func _picture(path: String, region: Rect2) -> TextureRect:
	var rect := TextureRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	var sheet := load(path) as Texture2D
	if sheet != null:
		var part := AtlasTexture.new()
		part.atlas = sheet
		var size := sheet.get_size()
		part.region = Rect2(region.position * size, region.size * size)
		rect.texture = part
	# The original sheet is drawn on solid black, which is not part of the panel.
	var clear := Shader.new()
	clear.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 ink = texture(TEXTURE, UV);\n\tfloat lit = max(ink.r, max(ink.g, ink.b));\n\tCOLOR = vec4(ink.rgb, ink.a * smoothstep(0.03, 0.12, lit));\n}"
	var skin := ShaderMaterial.new()
	skin.shader = clear
	rect.material = skin
	add_child(rect)
	return rect


func _words() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


## A title puts the line on the wooden panel. Without one it is the plain card.
func say(text: String, title: String = "", framed: bool = false) -> void:
	_framed = framed
	_title.text = title
	_line.text = text
	visible = true
	if _said != text:
		_said = text
		_bark()
	_lay_out()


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


func _process(_delta: float) -> void:
	if visible:
		_lay_out()


## The numbers are aspect2d places from the original: up is one unit from the
## middle of the screen.
func _lay_out() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 1.0:
		return
	_back.visible = _framed
	_paper.visible = _framed
	_title.visible = _framed
	_card.visible = not _framed
	var unit := view.y * 0.5
	ToonGui.place(_back, view, 0.14, -0.667, 2.45, 0.645)
	ToonGui.place(_paper, view, 0.32, -0.78, 2.23, 0.27)
	var line_px := maxi(int(round(0.06 * unit)), 8)
	ToonGui.style_label(_title, _TITLE_INK, maxi(int(round(0.088 * unit)), 8), Color(0, 0, 0, 0), 0)
	_title.add_theme_font_override("font", ToonGui.sign_font())
	ToonGui.place(_title, view, 0.154, -0.55, 1.6, 0.12)
	ToonGui.style_label(_line, Color.BLACK, line_px, Color(0, 0, 0, 0), 0)
	var words := _line.get_theme_font("font").get_multiline_string_size(_line.text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, line_px) / unit
	var middle := -0.78 if _framed else -0.74
	# The white of the speech bubble starts a third of the way along its art.
	var across := 0.677 if _framed else 0.32
	ToonGui.place(_line, view, across, middle, words.x + 0.04, words.y)
	ToonGui.place(_card, view, across, middle, words.x + 0.06, words.y + 0.02)
	ToonGui.place(_portrait, view, -0.8, -0.6, 0.52, 0.52)


func _build_portrait() -> void:
	# CogdoMazeGameIntro. The resistance dog wears a Short Change suit, head showing.
	var box := SubViewportContainer.new()
	box.name = "Resistance"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.stretch = true
	box.size = Vector2(256.0, 256.0)
	add_child(box)
	var view := SubViewport.new()
	view.size = Vector2i(256, 256)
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
	cam.fov = 26.0
	cam.current = true
	stage.add_child(cam)
	var suit := StreetCog.new()
	stage.add_child(suit)
	suit.present(_cog_row(), {})
	suit.set_process(false)
	suit.play_step(false, 0.0)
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
	actor.show_style(style)
	var neck := suit.find_child("joint_head", true, false) as Node3D
	var head := actor.find_child("head_look", true, false) as Node3D
	if neck != null and head != null:
		for piece in neck.get_children():
			if piece is Node3D:
				(piece as Node3D).visible = false
		var seat := Node3D.new()
		neck.add_child(seat)
		head.reparent(seat)
		head.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.2))
		for child in actor.get_children():
			if child.name == "1000" or child.name == "500" or child.name == "250" or child.name == "0":
				child.visible = false
	var bounds := _merged_bounds(stage)
	if bounds.size.length() > 0.2:
		var focus := bounds.position + Vector3(bounds.size.x * 0.5, bounds.size.y * 0.78, bounds.size.z * 0.5)
		var reach := maxf(bounds.size.y, 1.0) * 0.95
		cam.global_position = focus + Vector3(0.0, bounds.size.y * 0.06, -reach)
		cam.look_at(focus, Vector3.UP)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-8.0, 180.0, 0.0)
	fill.light_energy = 1.2
	stage.add_child(fill)
	_portrait = box


func _cog_row() -> Dictionary:
	for item in CogCatalog.cog_rows():
		if item is Dictionary and String((item as Dictionary).get("code", "")) == "sc":
			return (item as Dictionary).duplicate()
	return {"code": "sc", "name": "Short Change", "dept": "m", "body": "c", "height": 4.0, "level": 1}


func _merged_bounds(root: Node) -> AABB:
	var box := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		if first:
			box = world
			first = false
		else:
			box = box.merge(world)
	return box
