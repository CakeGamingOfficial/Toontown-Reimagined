class_name CogPanel
extends Control

## SuitAvatarPanel. Clicking a cog nametag opens phase_3.5 suit_detail_panel
## at (1.1, 0, 0.525). The head is the cog's own head parts, turned to face
## the card. A cog card has no Friends button. Close is the black suit-font word at the bottom.

const _CARD := preload("res://assets/gui/cogs/suit_panel.png")
const _CORP := preload("res://assets/gui/cogs/CorpIcon.png")
const _SALES := preload("res://assets/gui/cogs/SalesIcon.png")
const _PROTO := preload("res://assets/gui/cogs/ProtoIcon.png")
const _LEGAL := preload("res://assets/gui/cogs/LegalIcon.png")
const _MONEY := preload("res://assets/gui/cogs/MoneyIcon.png")

const _SPOT := preload("res://scenes/battle/spotlight.gd")
const _FACE := preload("res://scenes/battle/effect_look.gd")

# suit_detail_panel avatar_panel bounds, then geom_scale 0.21 and geom_pos z 0.02.
const _FRAME := Vector2(1.1, 0.525)
const _CARD_SIZE := Vector2(2.4, 4.4) * 0.21
const _CARD_SHIFT := Vector2(-0.1, -0.1) * 0.21 + Vector2(0.0, 0.02)
const _HEAD_VIEW := 2.2
# Model space to the card: up is +Y and the face looks at the camera (+Z).
const _TO_CARD := Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
const _BODY := ["legs", "hands", "torso", "arms", "node", "CorpIcon"]

var _open := false
var _actor: Node3D
var _dept := "c"
var _card: TextureRect
var _head_port: SubViewport
var _head_view: TextureRect
var _stage: Node3D
var _head: Node3D
var _camera: Camera3D
var _name_label: Label
var _level_label: Label
var _dept_label: Label
var _icon: TextureRect
var _close: Button
## What a Project Spotlight Cog can do, on a plate under the card.
var _trick: PanelContainer
var _trick_words: Label
var _light: StandardMaterial3D
var _lights: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 30
	_build()
	var view := get_viewport()
	if not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)
	_layout()


func _exit_tree() -> void:
	# The picture goes before the light it is drawn with.
	_clear_head()


func _process(_delta: float) -> void:
	if not _open:
		return
	if _filming() or not is_instance_valid(_actor):
		hide_panel()


func show_cog(actor: Node3D, cog_name: String, dept: String) -> void:
	_actor = actor
	_dept = dept
	_open = true
	visible = true
	_name_label.text = cog_name
	_level_label.text = "Level: %d" % int(actor.get("cog_level"))
	_dept_label.text = Cog.dept_name(dept)
	_icon.texture = _icon_for(dept)
	var beam := int(actor.call("beam")) if actor.has_method("beam") else 0
	_trick.visible = beam > 0
	_trick_words.text = _SPOT.ABOUT[beam]
	_mount_head(actor)
	_obscure_friends(true)
	_layout()


func hide_panel() -> void:
	if not _open and not visible:
		return
	_open = false
	visible = false
	_clear_head()
	_obscure_friends(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _open or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
		hide_panel()
		get_viewport().set_input_as_handled()


func _build() -> void:
	_card = TextureRect.new()
	_card.texture = _CARD
	_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card.stretch_mode = TextureRect.STRETCH_SCALE
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_card)
	_head_port = SubViewport.new()
	_head_port.transparent_bg = true
	_head_port.own_world_3d = true
	_head_port.size = Vector2i(384, 384)
	_head_port.msaa_3d = Viewport.MSAA_4X
	_head_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_head_port)
	_stage = Node3D.new()
	_head_port.add_child(_stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.9
	world.environment = env
	_stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.3
	_stage.add_child(key)
	_head = Node3D.new()
	_stage.add_child(_head)
	_camera = Camera3D.new()
	# The original card is flat, with no perspective. A head whose longest
	# side is 1 fills 1 / _HEAD_VIEW of the picture.
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = _HEAD_VIEW
	_camera.current = true
	_stage.add_child(_camera)
	_head_view = TextureRect.new()
	_head_view.texture = _head_port.get_texture()
	_head_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_head_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_head_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_head_view)
	_name_label = _suit_label()
	_level_label = _suit_label()
	_dept_label = _suit_label()
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	_close = Button.new()
	_close.text = "Close"
	_close.flat = true
	_close.focus_mode = Control.FOCUS_NONE
	_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close.pressed.connect(hide_panel)
	ToonGui.button_sounds(_close)
	var empty := StyleBoxEmpty.new()
	_close.add_theme_stylebox_override("normal", empty)
	_close.add_theme_stylebox_override("hover", empty)
	_close.add_theme_stylebox_override("pressed", empty)
	_close.add_theme_stylebox_override("focus", empty)
	add_child(_close)
	_trick = PanelContainer.new()
	_trick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trick.add_theme_stylebox_override("panel", _FACE.panel())
	_trick.draw.connect(func() -> void: _FACE.rivets(_trick, Rect2(Vector2.ZERO, _trick.size), 1.0))
	_trick_words = _suit_label()
	remove_child(_trick_words)
	_trick.add_child(_trick_words)
	add_child(_trick)


func _suit_label() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	var edge := view.x / view.y
	var frame_x := maxf(_FRAME.x, edge - 0.02 - _CARD_SIZE.x * 0.5 - _CARD_SHIFT.x)
	var frame := Vector2(frame_x, _FRAME.y)
	ToonGui.place(_card, view, frame.x + _CARD_SHIFT.x, frame.y + _CARD_SHIFT.y, _CARD_SIZE.x, _CARD_SIZE.y)
	# The neck joint sits on the frame origin. SuitAvatarPanel scales the
	# head so its longest side is 0.3.
	_place(view, frame, _head_view, 0.0, 0.0, 0.3 * _HEAD_VIEW, 0.3 * _HEAD_VIEW)
	_place(view, frame, _name_label, 0.0125, 0.36, 0.36, 0.1)
	_place(view, frame, _level_label, 0.0, -0.1, 0.4, 0.07)
	_place(view, frame, _icon, 0.0, -0.175, 0.139, 0.139)
	_place(view, frame, _dept_label, 0.0, -0.28, 0.4, 0.07)
	_place(view, frame, _close, 0.0, -0.36, 0.28, 0.07)
	var unit := view.y * 0.5
	var face := ToonGui.suit_font()
	ToonGui.style_label(_trick_words, _FACE.INK, int(unit * 0.042), Color(0, 0, 0, 0), 0)
	if face:
		_trick_words.add_theme_font_override("font", face)
	_trick_words.custom_minimum_size.x = _card.size.x - 38.0
	_trick.reset_size()
	_trick.position = Vector2(_card.position.x, _card.position.y + _card.size.y + unit * 0.01)
	ToonGui.style_label(_name_label, Color.BLACK, int(unit * 0.047), Color.WHITE, maxi(int(unit * 0.004), 1))
	ToonGui.style_label(_level_label, Color.BLACK, int(unit * 0.05), Color(0, 0, 0, 0), 0)
	ToonGui.style_label(_dept_label, Color.BLACK, int(unit * 0.05), Color(0, 0, 0, 0), 0)
	if face:
		_name_label.add_theme_font_override("font", face)
		_level_label.add_theme_font_override("font", face)
		_dept_label.add_theme_font_override("font", face)
		_close.add_theme_font_override("font", face)
	_close.add_theme_font_size_override("font_size", int(unit * 0.05))
	_close.add_theme_color_override("font_color", Color.BLACK)
	_close.add_theme_color_override("font_hover_color", Color(1, 0, 0))
	_close.add_theme_color_override("font_pressed_color", Color(0.5, 0, 0))


func _place(view: Vector2, frame: Vector2, control: Control, x: float, z: float, width: float, height: float) -> void:
	ToonGui.place(control, view, frame.x + x, frame.y + z, width, height)


func _mount_head(actor: Node3D) -> void:
	_clear_head()
	_light = null
	var beam := int(actor.call("beam")) if actor.has_method("beam") else 0
	if beam > 0 and _lights.has(beam):
		_light = _lights[beam]
	elif beam > 0:
		# Light only adds to what is behind it, and there is nothing behind it here.
		_light = StandardMaterial3D.new()
		var ink: Color = _SPOT.ink(beam)
		_light.albedo_color = ink
		_light.emission_enabled = true
		_light.emission = ink
		_light.emission_energy_multiplier = 0.35
		_lights[beam] = _light
	# avatar.headParts: only what is fixed to the head joint. The fly-in
	# propeller stays parented there after it hides, and is not a head part.
	var joint := actor.find_child("joint_head", true, false) as Node3D
	if joint != null:
		_copy_parts(joint, joint.global_transform.affine_inverse(), Transform3D(_TO_CARD))
	if _head.get_child_count() == 0:
		# No separate head. The actor itself faces -Z, so turn it around.
		_copy_parts(actor, actor.global_transform.affine_inverse(), Transform3D(Basis(Vector3.UP, PI)))
		_frame_head(true)
		return
	_frame_head(false)


func _copy_parts(node: Node, to_origin: Transform3D, turn: Transform3D) -> void:
	for child in node.get_children():
		var part := String(child.name)
		if part == "Propeller" or part == "HealthLight" or _BODY.has(part):
			continue
		var mesh := child as MeshInstance3D
		if mesh != null and mesh.mesh != null and mesh.visible:
			var copy := MeshInstance3D.new()
			copy.mesh = mesh.mesh
			copy.material_override = mesh.material_override
			for index in mesh.get_surface_override_material_count():
				copy.set_surface_override_material(index, mesh.get_surface_override_material(index))
			if _light != null:
				copy.material_override = _light
			copy.transform = turn * to_origin * mesh.global_transform
			_head.add_child(copy)
		_copy_parts(child, to_origin, turn)


func _frame_head(centered: bool) -> void:
	var merged := AABB()
	var found := false
	for node in _head.get_children():
		var mesh := node as MeshInstance3D
		var box := mesh.transform * mesh.get_aabb()
		merged = box if not found else merged.merge(box)
		found = true
	if not found:
		return
	var biggest := maxf(merged.get_longest_axis_size(), 0.001)
	_head.scale = Vector3.ONE / biggest
	_head.rotation = Vector3.ZERO
	_head.position = Vector3.ZERO
	if centered:
		_head.position = Vector3(0.0, 0.5, 0.0) - merged.get_center() / biggest
	_camera.position = Vector3(0.0, 0.0, 4.0)
	_camera.rotation = Vector3.ZERO


func _clear_head() -> void:
	for node in _head.get_children():
		_head.remove_child(node)
		node.free()


func _icon_for(dept: String) -> Texture2D:
	if dept == "s":
		return _SALES
	if dept == "p":
		return _PROTO
	if dept == "l":
		return _LEGAL
	if dept == "m":
		return _MONEY
	return _CORP


func _obscure_friends(the_hidden: bool) -> void:
	var hud := get_parent()
	if hud == null:
		return
	var friends := hud.get_node_or_null("FriendsList") as FriendsList
	if friends != null:
		friends.obscure_button(the_hidden)


func _filming() -> bool:
	var node := get_parent()
	while node != null:
		if node.has_method("in_cutscene") and bool(node.call("in_cutscene")):
			return true
		node = node.get_parent()
	return false
