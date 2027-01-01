extends Control

## Make a Toon in the original room: boy or girl, body, color, clothes, name.
## The toon is the original head, torso, and legs. Done saves the slot.

const _SharpView := preload("res://scenes/gui/sharp_view.gd")
const PICK_SCENE := "res://scenes/toons/pick_a_toon.tscn"
const _CHOOSER := preload("res://scenes/toons/pick_a_toon.gd")
const _PARTS := preload("res://scenes/toons/make_a_toon_parts.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _REVIEW := preload("res://scenes/toons/name_review.gd")
const _STEPS: PackedStringArray = ["Start", "Type", "Color", "Clothes", "Name"]
const _COLOR_PARTS: PackedStringArray = ["all", "head", "arm", "leg"]
const _TITLES: PackedStringArray = [
	"CHOOSE  BOY  OR  GIRL",
	"CHOOSE  YOUR  TYPE",
	"CHOOSE  YOUR  COLOR",
	"CHOOSE  YOUR  CLOTHES",
	"CHOOSE  YOUR  NAME",
]
const _TITLE_COLORS: Array[Color] = [
	Color(1, 0.92, 0.2),
	Color(0, 0.98, 0.5),
	Color(0, 1, 1),
	Color(1, 0.92, 0.2),
	Color(0, 0.98, 0.5),
]
const _TITLE_SCALES: Array[float] = [0.18, 0.18, 0.18, 0.16, 0.15]
## NameShop MAX_NAME_WIDTH. Both preview boxes wrap after this many font sizes.
const _NAME_WRAP := 8.0
const _UBER_LIMITS: Array[int] = [1, 5, 15, 25, 50]
const _ONE_LIFE := "This Toon has only one life. The first time they go sad, you go back to Pick a Toon. There you delete them forever, or keep them and lose permadeath for good.\n\nIt starts after the Toontorial. Once you agree, only going sad can end it!"
const _UBER := "An Uber Toon never has more Laff than the limit you pick here. Laff boosts from ToonTasks turn into jellybeans.\n\nOnce your Toon is made, the limit is there for good!"
const _HARD := "It is the same story, but ToonTasks ask for more, the Cogs you track down are a level higher, and mini-bosses are tougher when you lead the group. ToonTasks pay about twice the jellybeans, too.\n\nOnce you agree, this Toon stays in Hard Mode for good. It cannot be turned off!"
const _SFX_BACK := "res://assets/toons/audio/GUI_create_toon_back.mp3"
const _SFX_ENTER: Array[String] = [
	"",
	"res://assets/toons/audio/GUI_create_toon_bodyshop.mp3",
	"res://assets/toons/audio/GUI_create_toon_art.mp3",
	"res://assets/toons/audio/GUI_create_toon_store.mp3",
	"",
]
const _SFX_CRASH: Array[String] = [
	"res://assets/toons/audio/tt_s_ara_mat_crash_boing.mp3",
	"res://assets/toons/audio/tt_s_ara_mat_crash_glassBoing.mp3",
	"res://assets/toons/audio/tt_s_ara_mat_crash_wood.mp3",
	"res://assets/toons/audio/tt_s_ara_mat_crash_woodBoing.mp3",
	"res://assets/toons/audio/tt_s_ara_mat_crash_woodGlass.mp3",
]
## roomAnim_roomDrop, roomSquish, and propSquish, 24 fps. The egg channel k
## scales Panda Z only. The room root turns that into Godot's up axis, so on
## these pieces it is local Z. The drop hits the floor on frame 5.
const _DROP_Y: PackedFloat32Array = [15, 15, 14.6828, 12.8618, 8.38508, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const _DROP_SCALE: PackedFloat32Array = [1, 1, 1, 1, 1, 0.757422, 0.805925, 0.900352, 0.998161, 1.05681, 1.03752, 0.973827, 0.931636, 0.940088, 0.970044, 1, 1, 1, 1, 1, 1]
const _SQUISH_Y: PackedFloat32Array = [0, 0, 0, 0, 0, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1]
const _SQUISH_SCALE: PackedFloat32Array = [1, 1, 0.978795, 0.857423, 0.558954, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001, 0.001]
const _PROP_Y: PackedFloat32Array = [0, 0, 0, 0, 0, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391, -0.637391]
const _PROP_SCALE: PackedFloat32Array = [1, 1, 0.980802, 0.961603, 0.816513, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const _ROOM_PARENTS: PackedStringArray = ["genderAll", "bodyAll", "colorAll", "cothAll", "nameAll"]
const _ROOM_WALLS: PackedStringArray = ["genderWalls", "bodyWalls", "colorWalls", "clothWalls", "nameWalls"]
const _ROOM_PROPS: PackedStringArray = ["genderProps", "bodyProps", "colorProps", "clothProps", "nameProps"]
const _SPECIES_HEADS: Array[Texture2D] = [
	preload("res://assets/gui/tutorial/laff/doghead.png"),
	preload("res://assets/gui/tutorial/laff/cathead.png"),
	preload("res://assets/gui/tutorial/laff/horsehead.png"),
	preload("res://assets/gui/tutorial/laff/mousehead.png"),
	preload("res://assets/gui/tutorial/laff/bunnyhead.png"),
	preload("res://assets/gui/tutorial/laff/duckhead.png"),
	preload("res://assets/gui/tutorial/laff/monkeyhead.png"),
	preload("res://assets/gui/tutorial/laff/bearhead.png"),
	preload("res://assets/gui/tutorial/laff/pighead.png"),
	preload("res://assets/gui/tutorial/laff/sheephead.png"),
	preload("res://assets/gui/tutorial/laff/froghead.png"),
]

## Where the original's camera stands.
const _CAMERA_SPOT := Vector3(-5.7, 2.15, 12.3501)
## Where the top of the ears and the feet go, as parts of half the screen's height.
const _CROWN_LINE := 0.7
const _FOOT_LINE := 0.7
## How tall the tallest toon is.
const _TALLEST := 5.5
## The three kinds of bottoms, in the order of their buttons.
const _SKIRT := 0
const _POCKETS := 1
const _BELT := 2

var _shop := 0
var _style: ToonStyle
var _color_menu: Control
var _color_card: _PARTS.Board
var _color_picker: ColorPicker
var _color_confirm: _FORM.Push
var _color_close: _FORM.Push
var _color_part := ""
var _actor: ToonActor
var _room: Node3D
var _viewport: SubViewport
var _spotlight: MeshInstance3D
var _slide: Control
var _shop_box: Control
var _dropping := false
var _leaving := false
var _room_tween: Tween
var _title: Label
var _next: TextureButton
var _next_caption: Label
var _cancel_caption: Label
var _back_caption: Label
var _back: Control
var _rotate_left: Control
var _rotate_right: Control
var _spin := 0.0
var _placed: Array = []
var _typing := false
var _submitted_name := ""
var _name_edit: LineEdit
var _name_view: Label
var _name_caret: ColorRect
var _smoke: Node3D
var _smoke_frames: Array[MeshInstance3D] = []
var _smoke_mat: StandardMaterial3D
var _smoke_tween: Tween
var _smoke_frames_tween: Tween
var _titles: PackedStringArray = PackedStringArray()
var _firsts: PackedStringArray = PackedStringArray()
var _prefixes: PackedStringArray = PackedStringArray()
var _suffixes: PackedStringArray = PackedStringArray()
var _title_i := 0
var _first_i := 0
var _prefix_i := 0
var _suffix_i := 0
var _title_on := false
var _first_on := true
var _last_on := true
var _name_gender := ""
var _body_key := ""
var _mesh_key := ""
## 0 stays put. -1 rides the left edge and 1 rides the right edge.
var _dock := 0
var _name_panel: Control
var _scan_left := 1.0
var _toon_left_cached := NAN
var _gap_view := Vector2.ZERO
var _trail: _PARTS.Trail
var _name_sign: _PARTS.Sign
## Brings the open page's marks and colors up to date with the toon.
var _paint_page := Callable()
var _color_tab := 0
## Set by Pick a Toon to rename the toon in pending_slot instead of making one.
static var renaming := false
var _rename := false
var _color_was := {}
var _history: Array[Dictionary] = []
var _ask: Control
var _finishing := false
## Hard Mode was agreed to for this Toon. There is no going back.
var _hard := false
## The most Laff an Uber Toon can have. 0 is no limit.
var _uber := 0
## Permadeath was agreed to. Like Hard Mode, it stays.
var _one_life := false
## How far the toon is turned from facing the camera.
var _turn := 0.0
var _grabbed := false
var _grab_moved := 0.0
## The clip the toon is acting out, if any.
var _act := ""
var _last_act := ""
var _act_time := 0.0
var _act_span := 0.0
## How far up the camera looks, which way it faces, and its lens.
var _view := Vector3.ZERO
var _view_goal := Vector3.ZERO
var _view_glide: Tween
var _tall := 0.0
var _tall_key := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_rename = renaming and ToonRoster.get_slot(ToonRoster.pending_slot) != null
	renaming = false
	_build_view()
	_build_chrome()
	if _rename:
		_style = ToonStyle.from_dict(ToonRoster.get_slot(ToonRoster.pending_slot).to_dict())
		_shop = _TITLES.size() - 1
		_load_name_lists()
	_show_shop()
	resized.connect(_layout)
	_layout()
	_fade_in()
	var player := ToonAudio.music_player()
	player.stream = preload("res://assets/toons/audio/create_a_toon.ogg")
	player.volume_db = -4.0
	player.autoplay = true
	add_child(player)


func _process(delta: float) -> void:
	if _actor and _style:
		if _act != "":
			_act_time += delta
			if _act_time < _act_span:
				_actor.pose_action(_act, _act_time)
			else:
				_stop_act()
		if _act == "":
			_actor.set_locomotion(0.0, false, false, delta)
	if _spin != 0.0 and _style != null:
		_turn_toon(_spin * delta)
	_aim_spotlight()
	_blink_name_caret()


func _build_view() -> void:
	var box := _SharpView.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_viewport = SubViewport.new()
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.size = Vector2i(1280, 720)
	box.add_child(_viewport)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.55, 0.75, 0.95)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(1, 1, 1)
	environment.ambient_light_energy = 1.0
	world.environment = environment
	_viewport.add_child(world)
	_room = (load("res://assets/toons/room.glb") as PackedScene).instantiate() as Node3D
	_viewport.add_child(_room)
	_unshade(_room)
	_lengthen_walls()
	_build_smoke()
	_claim_spotlight()
	# Leftover export cards: an untextured gray quad, and the camera helper
	# that was sitting in front of the clothing rack.
	for leftover_name in ["polySurface1", "camera_arrow"]:
		var leftover := _find(_room, leftover_name)
		if leftover:
			leftover.visible = false
	_actor = ToonActor.new()
	_actor.load_extra_clips = false
	_viewport.add_child(_actor)
	var camera := Camera3D.new()
	camera.name = "MatCamera"
	camera.current = true
	_viewport.add_child(camera)
	camera.position = _CAMERA_SPOT
	_pose_toon()


func _build_chrome() -> void:
	# Behind everything else: drag to turn the toon, or click it to say hello.
	var grab := Control.new()
	grab.name = "Grab"
	grab.set_anchors_preset(Control.PRESET_FULL_RECT)
	grab.gui_input.connect(_on_grab)
	add_child(grab)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)

	# Top-left sized panel so sliding it does not stretch a full-rect anchor.
	_slide = Control.new()
	_slide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child(_slide)
	_shop_box = Control.new()
	_shop_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide.add_child(_shop_box)

	_dock = 0
	_trail = _PARTS.Trail.new(_STEPS)
	_trail.name = "Trail"
	_trail.pressed.connect(_transition_to)
	add_child(_trail)
	_track(_trail, 0.0, -0.872, 1.32, 0.185)

	var cancel := _image_button(
		preload("res://assets/toons/gui/tt_t_gui_mat_closeUp.png"),
		preload("res://assets/toons/gui/tt_t_gui_mat_closeDown.png")
	)
	cancel.name = "Cancel"
	cancel.pressed.connect(_ask_to_leave)
	add_child(cancel)
	_dock = -1
	_track(cancel, -1.2, -0.85, 0.17, 0.17)
	_hover_grow(cancel, 0.7 / 0.6)
	_cancel_caption = _button_caption("Cancel", -1.2, -0.958)

	_back = _flipped_arrow()
	add_child(_back)
	_dock = 1
	_track(_back, 0.79, -0.85, 0.17, 0.17)
	var back_hit := _back.get_child(1) as BaseButton
	back_hit.mouse_entered.connect(func() -> void: _back.scale = Vector2(0.35 / 0.3, 0.35 / 0.3))
	back_hit.mouse_exited.connect(func() -> void: _back.scale = Vector2.ONE)
	_back_caption = _button_caption("Back", 0.79, -0.958)

	_next = _image_button(
		preload("res://assets/toons/gui/tt_t_gui_mat_nextUp.png"),
		preload("res://assets/toons/gui/tt_t_gui_mat_nextDown.png")
	)
	_next.name = "Next"
	_next.pressed.connect(_on_next)
	add_child(_next)
	_track(_next, 1.16, -0.835, 0.22, 0.22)
	_hover_grow(_next, 0.35 / 0.3)
	_next_caption = _button_caption("Next", 1.16, -0.958)

	var options := _FORM.Push.new("Options", _FORM.YELLOW)
	options.name = "Options"
	options.pressed.connect(_toggle_options)
	add_child(options)
	_track(options, 1.12, 0.905, 0.36, 0.115)

	_dock = 0
	_rotate_left = _rotate_button(true)
	_shop_box.add_child(_rotate_left)
	_rotate_right = _rotate_button(false)
	_shop_box.add_child(_rotate_right)


func _show_shop() -> void:
	_close_color_card()
	_paint_page = Callable()
	for child in _shop_box.get_children():
		if child == _rotate_left or child == _rotate_right:
			continue
		_shop_box.remove_child(child)
		child.queue_free()
	var kept: Array = []
	for item in _placed:
		if not is_instance_valid(item[0]):
			continue
		var control: Control = item[0]
		if control.is_queued_for_deletion() or control.get_parent() == null:
			continue
		kept.append(item)
	_placed = kept
	_title.text = _TITLES[_shop]
	var done := _shop == _TITLES.size() - 1
	_next.texture_normal = preload("res://assets/toons/gui/tt_t_gui_mat_okUp.png") if done else preload("res://assets/toons/gui/tt_t_gui_mat_nextUp.png")
	_next.texture_pressed = preload("res://assets/toons/gui/tt_t_gui_mat_okDown.png") if done else preload("res://assets/toons/gui/tt_t_gui_mat_nextDown.png")
	_next.texture_disabled = preload("res://assets/toons/gui/tt_t_gui_mat_nextDisabled.png") if not done else preload("res://assets/toons/gui/tt_t_gui_mat_okUp.png")
	_next_caption.text = "Done!" if done else "Next"
	_back.visible = _shop > 0 and not _rename
	_trail.visible = not _rename
	_back_caption.visible = _back.visible
	_ready_steps()
	if not _dropping:
		_settle_pieces()
	_show_room(_shop)
	_pose_toon()
	match _shop:
		0:
			_build_gender()
		1:
			_build_body()
		2:
			_build_color()
		3:
			_build_clothes()
		4:
			_build_name()
	_place_spotlight()
	_layout()
	if _paint_page.is_valid():
		_paint_page.call()


## The arrows and the step trail wake up once there is a toon.
func _ready_steps() -> void:
	_next.disabled = _style == null
	_next_caption.modulate.a = 0.5 if _style == null else 1.0
	_trail.go(_shop, _style != null)
	var spinning := _style != null
	_rotate_left.visible = spinning
	_rotate_right.visible = spinning


func _button_caption(text: String, x: float, z: float) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 1
	add_child(label)
	_track(label, x, z, 0.4, 0.07)
	return label


func _on_grab(event: InputEvent) -> void:
	if _style == null or _finishing:
		return
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_grabbed = true
			_grab_moved = 0.0
		elif _grabbed:
			_grabbed = false
			if _grab_moved < 6.0 and _on_toon(click.position):
				_greet()
	var move := event as InputEventMouseMotion
	if move != null and _grabbed:
		_grab_moved += absf(move.relative.x)
		_turn_toon(move.relative.x * 5.0 / maxf(size.y, 1.0))


## How far right of the middle of the screen the toon stands, in pixels.
func _toon_middle() -> float:
	return _toon_side() * size.x * 0.5


func _on_toon(at: Vector2) -> bool:
	var unit := size.y * 0.5
	var middle := size.x * 0.5 + _toon_middle()
	return absf(at.x - middle) < unit * 0.42 and at.y > unit * 0.25


func _turn_toon(by: float) -> void:
	_turn = wrapf(_turn + by, -PI, PI)
	_actor.global_rotate(Vector3.UP, by)


## A wave, a cheer or a bow, never the same one twice in a row.
func _greet() -> void:
	var known: PackedStringArray = ["wave", "happy", "shrug", "curtsy" if _style.wears_skirt() else "bow", "applause"]
	var index := randi() % known.size()
	if known[index] == _last_act:
		index = (index + 1) % known.size()
	_act_out(known[index])


func _act_out(what: String) -> void:
	_stop_act()
	var span := _actor.action_length(what)
	if span <= 0.0:
		return
	_act = what
	_last_act = what
	_act_time = 0.0
	_act_span = span


func _stop_act() -> void:
	if _act != "":
		_actor.end_action(_act)
	_act = ""


## Remembers the toon as it is now, so Undo can bring it back.
func _remember() -> void:
	if _style == null:
		return
	_history.append(_style.to_dict())
	if _history.size() > 60:
		_history.pop_front()


func _undo() -> void:
	if _history.is_empty() or _style == null:
		return
	var first := _style.first_name
	var last := _style.last_name
	_style = ToonStyle.from_dict(_history.pop_back())
	_style.first_name = first
	_style.last_name = last
	_refresh()


func _refresh() -> void:
	_pose_toon()
	if _paint_page.is_valid():
		_paint_page.call()


## One change to the toon that Undo can take back.
func _change(how: Callable) -> void:
	if _style == null or _finishing:
		return
	_remember()
	how.call()
	_refresh()


func _board(caption: String, tint: Color, x: float, z: float, wide: float, tall: float) -> _PARTS.Board:
	var board := _PARTS.Board.new(caption, tint)
	_shop_box.add_child(board)
	_track(board, x, z, wide, tall)
	return board


func _press(host: Control, words: String, tint: Color, action: Callable) -> _FORM.Push:
	var button := _FORM.Push.new(words, tint)
	button.pressed.connect(action)
	host.add_child(button)
	return button


## Lays controls out in rows of equal boxes.
func _grid(parts: Array, area: Rect2, columns: int, gap: float, px: int) -> void:
	var rows := ceili(float(parts.size()) / float(columns))
	var box := Vector2((area.size.x - gap * float(columns - 1)) / float(columns), (area.size.y - gap * float(rows - 1)) / float(rows))
	# One size of lettering for the whole row, set by its longest word.
	var letters := mini(px, int(box.y / 1.6))
	for part: _FORM.Press in parts:
		var wide := ToonGui.font().get_string_size(part.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		var room := box.x - box.y * 0.52
		if part is _FORM.Push and wide > room:
			letters = int(letters * room / wide)
	for index in parts.size():
		var at := Vector2(float(index % columns), float(index / columns)) * (box + Vector2(gap, gap))
		(parts[index] as _FORM.Press).put(Rect2(area.position + at, box), letters)


func _build_gender() -> void:
	_dock = 0
	var cards: Array[_PARTS.Pick] = []
	for gender: String in ["m", "f"]:
		var boy := gender == "m"
		var card := _PARTS.Pick.new("Boy" if boy else "Girl", Color(0.2, 0.45, 0.95) if boy else Color(0.95, 0.4, 0.7))
		card.picture = preload("res://assets/toons/gui/tt_t_gui_mat_boyUp.png") if boy else preload("res://assets/toons/gui/tt_t_gui_mat_girlUp.png")
		card.name = card.caption
		card.pressed.connect(_start_gender.bind(gender))
		_shop_box.add_child(card)
		_track(card, -0.78 if boy else 0.78, -0.02, 0.52, 0.66)
		cards.append(card)
	var surprise := _FORM.Push.new("Surprise Me!", _FORM.YELLOW)
	surprise.name = "Surprise"
	surprise.pressed.connect(_surprise)
	_shop_box.add_child(surprise)
	_track(surprise, 0.78, -0.5, 0.52, 0.13)
	var hard := _FORM.Push.new("", _FORM.GREY)
	hard.name = "HardMode"
	hard.pressed.connect(_ask_hard)
	_shop_box.add_child(hard)
	_track(hard, -0.78, -0.5, 0.52, 0.13)
	var uber := _FORM.Push.new("", _FORM.GREY)
	uber.name = "Uber"
	uber.pressed.connect(_ask_uber)
	_shop_box.add_child(uber)
	_track(uber, -0.78, -0.65, 0.52, 0.13)
	var life := _FORM.Push.new("", _FORM.GREY)
	life.name = "OneLife"
	life.pressed.connect(_ask_one_life)
	_shop_box.add_child(life)
	_track(life, 0.78, -0.65, 0.52, 0.13)
	_paint_page = func() -> void:
		cards[0].choose(_style != null and _style.gender == "m")
		cards[1].choose(_style != null and _style.gender == "f")
		hard.say("Hard Mode: On" if _hard else "Hard Mode: Off")
		hard.recolor(Color(1.0, 0.5, 0.2) if _hard else _FORM.GREY)
		hard.mark(_hard)
		uber.say("Uber: %d Laff" % _uber if _uber > 0 else "Uber: Off")
		uber.recolor(Color(0.72, 0.55, 1.0) if _uber > 0 else _FORM.GREY)
		uber.mark(_uber > 0)
		life.say("Permadeath: On" if _one_life else "Permadeath: Off")
		life.recolor(Color(0.95, 0.3, 0.35) if _one_life else _FORM.GREY)
		life.mark(_one_life)
		_ready_steps()


## The first press makes a toon. After that the toon is kept, clothes and all,
## since every toon can wear every shirt, skirt and pair of shorts.
func _start_gender(gender: String) -> void:
	if _finishing:
		return
	if _style == null:
		_style = ToonStyle.random_body(gender)
	elif _style.gender != gender:
		_remember()
		_style.gender = gender
		_submitted_name = ""
	_refresh()
	_layout()
	_act_out("wave")


## Hard Mode is for the whole life of a Toon, so nobody gets it by one stray click.
func _ask_hard() -> void:
	if _finishing:
		return
	if _hard:
		_question("Hard Mode", _FORM.RED, "This Toon is in Hard Mode for good.", ["OK"], [_FORM.GREEN], [_stay])
		return
	_question("Hard Mode?", _FORM.RED, _HARD, ["No Thanks", "I Agree"], [_FORM.YELLOW, _FORM.RED], [_stay, _agree_hard])


func _agree_hard() -> void:
	_stay()
	_hard = true
	if _paint_page.is_valid():
		_paint_page.call()


func _ask_one_life() -> void:
	if _finishing:
		return
	if _one_life:
		_question("Permadeath", _FORM.RED, "This Toon has only one life. Be careful out there!", ["OK"], [_FORM.GREEN], [_stay])
		return
	_question("Permadeath?", _FORM.RED, _ONE_LIFE, ["No Thanks", "I Agree"], [_FORM.YELLOW, _FORM.RED], [_stay, _agree_one_life])


func _agree_one_life() -> void:
	_stay()
	_one_life = true
	if _paint_page.is_valid():
		_paint_page.call()


func _ask_uber() -> void:
	if _finishing:
		return
	var words := PackedStringArray()
	var tints: Array[Color] = []
	var calls: Array[Callable] = []
	for limit in _UBER_LIMITS + ([0] as Array[int]):
		words.append("%d Laff" % limit if limit > 0 else "No Limit")
		tints.append(Color(0.72, 0.55, 1.0) if limit > 0 else _FORM.GREEN)
		calls.append(_pick_uber.bind(limit))
	_question("Uber Toon", _FORM.BLUE, _UBER, words, tints, calls)


func _pick_uber(limit: int) -> void:
	_stay()
	_uber = limit
	if _paint_page.is_valid():
		_paint_page.call()


func _surprise() -> void:
	if _finishing:
		return
	_remember()
	_style = ToonStyle.random_body("m" if randf() < 0.5 else "f")
	_submitted_name = ""
	_refresh()
	_layout()
	# Shrugs on the spot. A jump moved the new toon too much to get a good look at it.
	_act_out("shrug")


## A row of buttons where one is marked.
func _choices(host: Control, words: Array[String], tint: Color, chosen: Callable) -> Array[_FORM.Push]:
	var made: Array[_FORM.Push] = []
	for index in words.size():
		made.append(_press(host, words[index], tint, chosen.bind(index)))
	return made


func _mark(buttons: Array[_FORM.Push], chosen: int, tint: Color) -> void:
	for index in buttons.size():
		buttons[index].mark(index == chosen)
		buttons[index].recolor(tint if index == chosen else tint.lerp(Color.WHITE, 0.55))


func _tools(board: _PARTS.Board, shuffle: Callable) -> Array[_FORM.Push]:
	var made: Array[_FORM.Push] = [_press(board, "Shuffle", _FORM.YELLOW, shuffle), _press(board, "Undo", _FORM.RED, _undo)]
	made[0].name = "Shuffle"
	made[1].name = "Undo"
	return made


func _seat_tools(tools: Array[_FORM.Push], box: Vector2, unit: float) -> void:
	var edge := unit * 0.05
	_grid(tools, Rect2(edge, box.y - unit * 0.165, box.x - edge * 2.0, unit * 0.12), 2, unit * 0.03, int(unit * 0.062))


func _build_body() -> void:
	_dock = -1
	var purple := Color(0.62, 0.42, 0.9)
	var animals := _board("Animal", purple, -0.91, 0.02, 0.78, 1.16)
	var tiles: Array[_PARTS.Tile] = []
	for index in ToonStyle.SPECIES.size():
		var code := String(ToonStyle.SPECIES[index])
		var tile := _PARTS.Tile.new(String(ToonStyle.SPECIES_NAME[code]), purple)
		tile.name = tile.caption
		tile.picture = _SPECIES_HEADS[index]
		tile.pressed.connect(func() -> void: _change(_pick_species.bind(code)))
		animals.add_child(tile)
		tiles.append(tile)
	animals.seat = func(box: Vector2, unit: float) -> void:
		_grid(tiles, Rect2(unit * 0.045, unit * 0.085, box.x - unit * 0.09, box.y - unit * 0.13), 2, unit * 0.018, int(unit * 0.06))
	_dock = 1
	var teal := Color(0.1, 0.72, 0.62)
	var shape := _board("Shape", teal, 0.91, 0.02, 0.78, 1.16)
	var titles: Array[_PARTS.Heading] = []
	var rows: Array = []
	for line: Array in [["Head", ["Short", "Tall"]], ["Muzzle", ["Short", "Long"]], ["Body", ["Small", "Medium", "Large"]], ["Legs", ["Short", "Medium", "Long"]]]:
		var heading := _PARTS.Heading.new(line[0], teal)
		shape.add_child(heading)
		titles.append(heading)
		var words: Array[String] = []
		words.assign(line[1])
		rows.append(_choices(shape, words, teal, _pick_size.bind(String(line[0]))))
	var tools := _tools(shape, _change.bind(_shuffle_body))
	shape.seat = func(box: Vector2, unit: float) -> void:
		var edge := unit * 0.05
		var pitch := (box.y - unit * 0.27) / 4.0
		for index in rows.size():
			var top := unit * 0.075 + pitch * float(index)
			titles[index].put(Rect2(edge, top, box.x - edge * 2.0, pitch * 0.38))
			_grid(rows[index], Rect2(edge, top + pitch * 0.39, box.x - edge * 2.0, pitch * 0.53), (rows[index] as Array).size(), unit * 0.015, int(unit * 0.055))
		_seat_tools(tools, box, unit)
	_paint_page = func() -> void:
		for index in tiles.size():
			tiles[index].paint(_style.painted_color("head"), _style.species() == String(ToonStyle.SPECIES[index]))
		_mark(rows[0], 1 if _style.head[1] == "l" else 0, teal)
		_mark(rows[1], 1 if _style.head[2] == "l" else 0, teal)
		_mark(rows[2], _style.torso_size(), teal)
		_mark(rows[3], _style.leg_size(), teal)
		# A mouse only comes with a short muzzle.
		var long_nose := rows[1][1] as _FORM.Push
		long_nose.disabled = ToonStyle.heads_for(_style.species()).size() < 4
		long_nose.queue_redraw()
		titles[1].words = "Bill" if _style.species() == "f" else "Muzzle"
		titles[1].queue_redraw()
		tools[1].disabled = _history.is_empty()
		tools[1].queue_redraw()


func _pick_size(index: int, part: String) -> void:
	_change(func() -> void:
		match part:
			"Head":
				_style.head = _style.head[0] + ("l" if index == 1 else "s") + _style.head[2]
			"Muzzle":
				_style.head = _style.head.substr(0, 2) + ("l" if index == 1 else "s")
			"Body":
				_style.torso = ToonStyle.SIZES[index] + ("d" if _style.wears_skirt() else "s")
			"Legs":
				_style.legs = ToonStyle.SIZES[index]
	)


func _dots(host: Control, colors: Array[Color], chosen: Callable) -> Array[_PARTS.Dot]:
	var made: Array[_PARTS.Dot] = []
	for index in colors.size():
		var dot := _PARTS.Dot.new()
		dot.color = colors[index]
		dot.pressed.connect(chosen.bind(index))
		host.add_child(dot)
		made.append(dot)
	return made


func _build_color() -> void:
	_dock = 1
	var tint := Color(0.95, 0.45, 0.25)
	var board := _board("Color", tint, 0.91, 0.02, 0.78, 1.16)
	var parts := _choices(board, ["All", "Head", "Body", "Legs"], tint, func(index: int) -> void:
		_color_tab = index
		_paint_page.call()
	)
	var colors: Array[Color] = []
	for index in range(1, 25):
		colors.append(ToonStyle.fur_color(index))
	var dots := _dots(board, colors, func(index: int) -> void:
		_change(_paint_fur.bind(_COLOR_PARTS[_color_tab], index + 1))
	)
	var any := _press(board, "More Colors...", _FORM.BLUE, func() -> void: _open_color_card(_COLOR_PARTS[_color_tab]))
	any.name = "MoreColors"
	var tools := _tools(board, _change.bind(_shuffle_color))
	board.seat = func(box: Vector2, unit: float) -> void:
		var edge := unit * 0.045
		var wide := box.x - edge * 2.0
		_grid(parts, Rect2(edge, unit * 0.095, wide, unit * 0.115), 4, unit * 0.012, int(unit * 0.052))
		_grid(dots, Rect2(edge, unit * 0.235, wide, box.y - unit * 0.58), 5, 0.0, 10)
		any.put(Rect2(edge, box.y - unit * 0.315, wide, unit * 0.12), int(unit * 0.062))
		_seat_tools(tools, box, unit)
	_paint_page = func() -> void:
		_mark(parts, _color_tab, tint)
		var part: String = _COLOR_PARTS[_color_tab]
		var alike := part != "all" or (_style.painted_color("head") == _style.painted_color("arm") and _style.painted_color("arm") == _style.painted_color("leg"))
		var worn := _style.painted_color("head" if part == "all" else part)
		for dot in dots:
			dot.choose(alike and dot.color.to_html(false) == worn.to_html(false))
		tools[1].disabled = _history.is_empty()
		tools[1].queue_redraw()


func _paint_fur(part: String, index: int) -> void:
	if part == "all" or part == "head":
		_style.head_color = index
	if part == "all" or part == "arm":
		_style.arm_color = index
	if part == "all" or part == "leg":
		_style.leg_color = index
	_style.clear_painted(part)


## The colors one cut of shirt, shorts or skirt comes in.
func _cloth_colors(choices: Array, cut: int) -> Array[int]:
	var found: Array[int] = []
	for item: Array in choices:
		if int(item[0]) == cut:
			found.append(int(item[1]))
	return found


func _build_clothes() -> void:
	_dock = 1
	var green := Color(0.35, 0.72, 0.3)
	var blue := Color(0.25, 0.55, 0.95)
	var board := _board("Clothes", green, 0.91, 0.06, 0.78, 1.18)
	var tops := ToonStyle.tops_for(_style.gender)
	var shirt_title := _PARTS.Heading.new("Shirt", green)
	var low_title := _PARTS.Heading.new("Skirt or Shorts", blue)
	board.add_child(shirt_title)
	board.add_child(low_title)
	var shirt_cuts := _choices(board, ["Plain", "Two-Tone"], green, func(cut: int) -> void:
		_change(func() -> void: _wear_top(cut, _style.top_color))
	)
	var bottom_cuts := _choices(board, ["Skirt", "Pockets", "Belt"], blue, func(cut: int) -> void:
		_change(func() -> void: _wear_cut(cut, _style.bot_color))
	)
	var all_tops := _cloth_colors(tops, 0)
	var most_lows := _low_colors(_POCKETS)
	var shirt_dots := _dots(board, _cloth_paint(all_tops), func(index: int) -> void:
		_change(func() -> void: _wear_top(_style.top_tex, all_tops[index]))
	)
	var low_dots := _dots(board, _cloth_paint(most_lows), func(index: int) -> void:
		_change(func() -> void: _wear_cut(_low_cut(), _low_colors(_low_cut())[index]))
	)
	var tools := _tools(board, _change.bind(_shuffle_clothes))
	board.seat = func(box: Vector2, unit: float) -> void:
		var edge := unit * 0.045
		var wide := box.x - edge * 2.0
		var dot := wide / 7.0
		var y := unit * 0.075
		for group: Array in [[shirt_title, shirt_cuts, shirt_dots], [low_title, bottom_cuts, low_dots]]:
			(group[0] as _PARTS.Heading).put(Rect2(edge, y, wide, unit * 0.068))
			_grid(group[1], Rect2(edge, y + unit * 0.072, wide, unit * 0.105), (group[1] as Array).size(), unit * 0.015, int(unit * 0.055))
			var lines := ceili(float((group[2] as Array).size()) / 7.0)
			var deep := dot * 0.93
			_grid(group[2], Rect2(edge, y + unit * 0.187, wide, deep * float(lines)), 7, 0.0, 10)
			y += unit * 0.205 + deep * float(lines)
		_seat_tools(tools, box, unit)
	_paint_page = func() -> void:
		_mark(shirt_cuts, _style.top_tex, green)
		_mark(bottom_cuts, _low_cut(), blue)
		var top_colors := _cloth_colors(tops, _style.top_tex)
		var low_colors := _low_colors(_low_cut())
		for index in shirt_dots.size():
			shirt_dots[index].choose(all_tops[index] == _style.top_color)
			shirt_dots[index].visible = top_colors.has(all_tops[index])
		for index in low_dots.size():
			# Each cut has colors of its own, so the dots are painted again.
			low_dots[index].visible = index < low_colors.size()
			if index < low_colors.size():
				low_dots[index].color = ToonStyle.clothes_color(low_colors[index])
				low_dots[index].choose(low_colors[index] == _style.bot_color)
				low_dots[index].queue_redraw()
		tools[1].disabled = _history.is_empty()
		tools[1].queue_redraw()


func _cloth_paint(indices: Array[int]) -> Array[Color]:
	var colors: Array[Color] = []
	for index in indices:
		colors.append(ToonStyle.clothes_color(index))
	return colors


func _wear_top(cut: int, color: int) -> void:
	var colors := _cloth_colors(ToonStyle.tops_for(_style.gender), cut)
	_style.top_tex = cut
	_style.top_color = color if colors.has(color) else colors[0]


## The skirt, the shorts with pockets or the shorts with a belt.
func _low_cut() -> int:
	if _style.wears_skirt():
		return _SKIRT
	return _BELT if _style.bot_tex == 1 else _POCKETS


func _fits_cut(bottom: Array, cut: int) -> bool:
	return bool(bottom[2]) == (cut == _SKIRT) and int(bottom[0]) == (1 if cut == _BELT else 0)


func _low_colors(cut: int) -> Array[int]:
	var found: Array[int] = []
	for bottom: Array in ToonStyle.BOTTOMS:
		if _fits_cut(bottom, cut):
			found.append(int(bottom[1]))
	return found


func _wear_cut(cut: int, color: int) -> void:
	var best: Array = []
	for bottom: Array in ToonStyle.BOTTOMS:
		if _fits_cut(bottom, cut) and (best.is_empty() or int(bottom[1]) == color):
			best = bottom
	_wear_bottom(best)


func _wear_bottom(bottom: Array) -> void:
	_style.bot_tex = int(bottom[0])
	_style.bot_color = int(bottom[1])
	_style.torso = ToonStyle.SIZES[_style.torso_size()] + ("d" if bool(bottom[2]) else "s")


func _build_name() -> void:
	_dock = -1
	if _typing:
		_build_type_name()
	else:
		_build_pick_name()


func _build_type_name() -> void:
	var board := _board("Type Your Name", _FORM.BLUE, -0.42, 0.02, 1.4, 1.16)
	_name_panel = board
	var the_sign := _PARTS.Sign.new()
	the_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(board, the_sign, 0.5, 0.28, 0.72, 0.29)
	_name_edit = LineEdit.new()
	# A name typed earlier is still there after a look at the lists.
	_name_edit.text = _submitted_name
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	# DirectEntry numLines is 2 and width is NSmaxNameWidth. The field stops
	# accepting letters once that second line is full, which is longer than 24.
	_name_edit.max_length = 0
	_name_edit.custom_minimum_size = Vector2.ZERO
	_name_edit.focus_mode = Control.FOCUS_ALL
	# Enter would otherwise stop the typing while the box still looks ready.
	_name_edit.keep_editing_on_text_submit = true
	# The field keeps the keystrokes. The label draws them, wrapped the way
	# PGEntry wraps: spaces first, then the middle of a word, two lines max.
	_name_edit.modulate = Color(1, 1, 1, 0)
	var blank := StyleBoxEmpty.new()
	_name_edit.add_theme_stylebox_override("normal", blank)
	_name_edit.add_theme_stylebox_override("focus", blank)
	_name_edit.add_theme_stylebox_override("read_only", blank)
	_name_edit.text_changed.connect(_on_typed_name)
	_name_edit.text_submitted.connect(func(_text: String) -> void:
		_submit_typed_name()
	)
	_pin(board, _name_edit, 0.5, 0.28, 0.56, 0.24)
	_name_view = Label.new()
	_name_view.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_view.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_view.autowrap_mode = TextServer.AUTOWRAP_OFF
	_name_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_name_view.add_theme_constant_override("line_spacing", 0)
	_name_view.gui_input.connect(_on_name_click)
	_pin(board, _name_view, 0.5, 0.28, 0.56, 0.24)
	_name_caret = ColorRect.new()
	_name_caret.color = Color(0.08, 0.08, 0.1)
	_name_caret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_caret.visible = false
	board.add_child(_name_caret)
	_name_view.resized.connect(_refresh_typed_name)
	_panel_text(board, "All new names must be approved\nby the Toon Council.", 0.5, 0.52, 0.9, 0.13, _FORM.INK, 0.052)
	_panel_text(board, "Be creative and remember:\nno Disney-related names, please.", 0.5, 0.67, 0.9, 0.13, Color(0.75, 0.3, 0.1), 0.046)
	var use := _press(board, "Use This Name", _FORM.GREEN, _submit_typed_name)
	use.name = "UseName"
	var lists := _press(board, "Pick a Name", _FORM.YELLOW, func() -> void:
		_typing = false
		_load_name_lists()
		_show_shop_after_click()
	)
	board.seat = func(box: Vector2, unit: float) -> void:
		var pair: Array[_FORM.Push] = [lists, use]
		_grid(pair, Rect2(unit * 0.1, box.y - unit * 0.235, box.x - unit * 0.2, unit * 0.15), 2, unit * 0.05, int(unit * 0.075))
	_name_edit.grab_focus.call_deferred()
	_name_edit.set_deferred("caret_column", _name_edit.text.length())


func _build_pick_name() -> void:
	_load_name_lists()
	var board := _board("Pick Your Name", _FORM.BLUE, -0.42, 0.02, 1.5, 1.3)
	_name_panel = board
	_name_sign = _PARTS.Sign.new()
	_name_sign.name = "PickedName"
	_name_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(_name_sign)
	var titles: Array[_PARTS.Heading] = []
	var switches: Array[_FORM.Switch] = []
	for words: String in ["Title", "First", "Last"]:
		var heading := _PARTS.Heading.new(words)
		board.add_child(heading)
		titles.append(heading)
		var toggle := _FORM.Switch.new()
		toggle.name = words + "Switch"
		toggle.pressed.connect(_toggle_name.bind(words))
		board.add_child(toggle)
		switches.append(toggle)
	var wheels: Array[_PARTS.Wheel] = []
	for index in 4:
		var wheel := _PARTS.Wheel.new([Color(1.0, 0.8, 0.8), Color(0.78, 0.97, 0.78), Color(0.8, 0.84, 1.0), Color(0.8, 0.84, 1.0)][index])
		wheel.name = ["TitleWheel", "FirstWheel", "PrefixWheel", "SuffixWheel"][index]
		wheel.turned.connect(_turn_name.bind(index))
		board.add_child(wheel)
		wheels.append(wheel)
	var shuffle := _press(board, "Shuffle", _FORM.YELLOW, _shuffle_name)
	shuffle.name = "Shuffle"
	var type := _press(board, "Type a Name", _FORM.GREEN, func() -> void:
		_typing = true
		_show_shop_after_click()
	)
	board.seat = func(box: Vector2, unit: float) -> void:
		var edge := unit * 0.06
		var wide := box.x - edge * 2.0
		_name_sign.position = Vector2(box.x * 0.17, unit * 0.09)
		_name_sign.size = Vector2(box.x * 0.66, unit * 0.23)
		var gap := unit * 0.025
		var column := (wide - gap * 3.0) / 4.0
		for index in 3:
			var room := column if index < 2 else column * 2.0 + gap
			var left := edge + (column + gap) * float(index)
			titles[index].put(Rect2(left, unit * 0.345, room * 0.5, unit * 0.085))
			var slip := unit * 0.165
			switches[index].put(Rect2(left + room * 0.5 + (0.0 if index == 2 else unit * 0.005), unit * 0.35, slip, unit * 0.075), 10)
		for index in 4:
			wheels[index].position = Vector2(edge + (column + gap) * float(index), unit * 0.45)
			wheels[index].size = Vector2(column, box.y - unit * 0.67)
		var pair: Array[_FORM.Push] = [shuffle, type]
		_grid(pair, Rect2(unit * 0.16, box.y - unit * 0.195, box.x - unit * 0.32, unit * 0.14), 2, unit * 0.05, int(unit * 0.072))
	_paint_page = func() -> void:
		var live: Array[bool] = [_title_on, _first_on, _last_on]
		for index in 3:
			switches[index].turn(live[index])
		wheels[0].fill(_titles, _title_i, _title_on)
		wheels[1].fill(_firsts, _first_i, _first_on)
		wheels[2].fill(_prefixes, _prefix_i, _last_on)
		wheels[3].fill(_suffixes, _suffix_i, _last_on)
		_name_sign.say(_picked_name())
	if _submitted_name.is_empty():
		_apply_picked()


func _turn_name(to: int, part: int) -> void:
	match part:
		0:
			_title_i = to
		1:
			_first_i = to
		2:
			_prefix_i = to
		3:
			_suffix_i = to
	_apply_picked()
	_name_sign.say(_picked_name())


func _toggle_name(part: String) -> void:
	match part:
		"Title":
			_title_on = not _title_on
		"First":
			_first_on = not _first_on
			_last_on = _last_on or not _first_on
		"Last":
			_last_on = not _last_on
			_first_on = _first_on or not _last_on
	_apply_picked()
	_paint_page.call()


func _shuffle_name() -> void:
	_title_on = randf() < 0.35
	_first_on = true
	_last_on = true
	_title_i = randi() % maxi(_titles.size(), 1)
	_first_i = randi() % maxi(_firsts.size(), 1)
	_prefix_i = randi() % maxi(_prefixes.size(), 1)
	_suffix_i = randi() % maxi(_suffixes.size(), 1)
	_apply_picked()
	_paint_page.call()


func _show_room(shop: int) -> void:
	for group_name in _ROOM_PARENTS:
		var group := _find(_room, group_name)
		if group:
			group.visible = false
	for group_name in _ROOM_WALLS:
		var group := _find(_room, group_name)
		if group:
			group.visible = false
	for group_name in _ROOM_PROPS:
		var group := _find(_room, group_name)
		if group:
			group.visible = false
	_reveal_room(shop)


func _reveal_room(shop: int) -> void:
	var parent := _find(_room, _ROOM_PARENTS[shop])
	if parent:
		parent.visible = true
	var walls := _find(_room, _ROOM_WALLS[shop])
	var props := _find(_room, _ROOM_PROPS[shop])
	if walls:
		walls.visible = true
	if props:
		props.visible = true


func _pose_toon() -> void:
	if _actor == null:
		return
	if _shop == 4:
		_actor.position = Vector3(1.55, 0.0, 4.05)
	else:
		_actor.position = Vector3(-1.62, 0.0, 3.49)
	if _style == null:
		return
	var mesh := "%s|%s|%s" % [_style.head, _style.torso, _style.legs]
	var paint := "%d|%d|%d|%d|%d|%d|%d|%s|%s|%s" % [
		_style.top_tex, _style.top_color, _style.bot_tex, _style.bot_color,
		_style.head_color, _style.arm_color, _style.leg_color,
		_style.custom_hex("head"), _style.custom_hex("arm"), _style.custom_hex("leg"),
	]
	var key := mesh + "|" + paint
	if mesh != _mesh_key:
		_stop_act()
		_mesh_key = mesh
		_body_key = key
		_actor.swap_style(_style)
		# A new shape needs a new view.
		_layout.call_deferred()
	elif key != _body_key:
		_body_key = key
		_actor.recolor(_style)
	_stand_toon()


func _stand_toon() -> void:
	if _actor == null or _style == null:
		return
	var extra := deg_to_rad(-55.0) if _shop == 4 else 0.0
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, PI + extra + _turn)
	_actor.transform.basis = upright.scaled(Vector3.ONE * _style.body_scale())


func _pin(host: Control, node: Control, cx: float, cy: float, w: float, h: float) -> void:
	host.add_child(node)
	node.anchor_left = cx - w * 0.5
	node.anchor_top = cy - h * 0.5
	node.anchor_right = cx + w * 0.5
	node.anchor_bottom = cy + h * 0.5
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0


func _panel_text(host: Control, text: String, cx: float, cy: float, w: float, h: float, color: Color, font_ratio: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(host, label, cx, cy, w, h)
	label.resized.connect(func() -> void:
		ToonGui.style_label(label, color, maxi(int(host.size.y * font_ratio), 1), Color(0, 0, 0, 0), 0)
	)
	return label


func _rotate_button(left: bool) -> Control:
	var box := Control.new()
	var image := TextureRect.new()
	image.texture = preload("res://assets/toons/gui/tt_t_gui_mat_arrowRotateUp.png")
	image.flip_h = left
	image.set_anchors_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(image)
	var button := Button.new()
	button.flat = true
	button.set_anchors_preset(Control.PRESET_FULL_RECT)
	var direction := 1.6 if left else -1.6
	button.button_down.connect(func() -> void:
		_spin = direction
		ToonGui.play_sfx(button, ToonGui.CLICK_SFX)
	)
	button.button_up.connect(func() -> void: _spin = 0.0)
	button.mouse_entered.connect(func() -> void:
		box.scale = Vector2(1.25, 1.25)
		ToonGui.play_sfx(button, ToonGui.ROLLOVER_SFX)
	)
	button.mouse_exited.connect(func() -> void: box.scale = Vector2.ONE)
	box.add_child(button)
	_track(box, -0.319 if left else 0.320, -0.657 if left else -0.654, 0.107, 0.107)
	return box


func _name_gap_x(panel_width: float) -> float:
	# Halfway between the left edge and the toon's left side. The toon keeps
	# idling, so the edge is measured once per window size. Measuring again on
	# every scroll walks the posed mesh and slides the whole panel.
	var edge := size.x / maxf(size.y, 1.0)
	var half := panel_width * 0.5
	if _gap_view != size or is_nan(_toon_left_cached):
		_gap_view = size
		_toon_left_cached = _toon_left_aspect()
	var toon_left := _toon_left_cached
	var x := (toon_left - edge) * 0.5
	var low := -edge + half + 0.03
	var high := toon_left - half - 0.03
	if high >= low:
		x = clampf(x, low, high)
	return x


func _toon_left_aspect() -> float:
	var edge := size.x / maxf(size.y, 1.0)
	var camera := _viewport.get_node_or_null("MatCamera") as Camera3D if _viewport else null
	if camera == null or _actor == null or _viewport.size.x < 2:
		return edge * 0.35
	_scan_left = 1.0
	_scan_toon(_actor, camera)
	if _scan_left >= 0.98:
		return edge * 0.35
	var unit := size.y * 0.5
	return (_scan_left * size.x - size.x * 0.5) / unit


func _scan_toon(node: Node, camera: Camera3D) -> void:
	if String(node.name) == "drop_shadow":
		return
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh:
			var bounds := mesh_node.global_transform * mesh_node.mesh.get_aabb()
			var vp := Vector2(_viewport.size)
			for corner in 8:
				var point := bounds.get_endpoint(corner)
				if camera.is_position_behind(point):
					continue
				_scan_left = minf(_scan_left, camera.unproject_position(point).x / vp.x)
	for child in node.get_children():
		_scan_toon(child, camera)


func _layout() -> void:
	if size.y < 2.0:
		return
	# The panels are placed for where the camera is going to end up.
	var before := _view
	var goal := _toon_view()
	if not goal.is_equal_approx(_view_goal):
		_view_goal = goal
		_gap_view = Vector2.ZERO
	_aim_camera(goal)
	# The stored coordinates sit on a 4:3 screen. Wider windows push the side
	# columns out so they keep that same gap from the screen edge.
	var extra := maxf(size.x / size.y - 4.0 / 3.0, 0.0)
	for item in _placed:
		if not is_instance_valid(item[0]):
			continue
		var control: Control = item[0]
		var dock := int(item[6]) if item.size() > 6 else 0
		var x := float(item[1]) + float(dock) * extra
		if control == _rotate_left or control == _rotate_right:
			# One on each side of the toon, wherever it stands.
			x += _toon_middle() / (size.y * 0.5)
		if control == _name_panel:
			x = _name_gap_x(float(item[3]))
		ToonGui.place(control, size, x, item[2], item[3], item[4])
		control.rotation_degrees = item[5]
	if _slide:
		_slide.position = Vector2.ZERO
		_slide.size = size
	if _color_menu != null and _color_menu.visible:
		_place_color_card()
	var unit := size.y * 0.5
	if _title:
		_title.position = Vector2(0, size.y * 0.012)
		_title.size = Vector2(size.x, size.y * 0.12)
		# Shrinks on a narrow window so it stays clear of the Options button.
		var px := int(_TITLE_SCALES[_shop] * unit)
		var wide := ToonGui.sign_font().get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var room := size.x - unit * 0.98
		ToonGui.style_title(_title, _TITLE_COLORS[_shop], px if wide <= room else int(px * room / wide))
	for caption: Label in [_next_caption, _back_caption, _cancel_caption]:
		if caption != null:
			ToonGui.style_label(caption, Color.WHITE, int(unit * 0.062), _FORM.INK, int(unit * 0.02))
	var options := get_node_or_null("Options") as _FORM.Push
	if options != null:
		options.px = int(unit * 0.062)
	var surprise := _shop_box.get_node_or_null("Surprise") as _FORM.Push
	if surprise != null:
		surprise.px = int(unit * 0.07)
	_refresh_typed_name()
	_glide_camera(before, goal)


func _toggle_options() -> void:
	var open := get_node_or_null("OptionsPanel") as OptionsPanel
	if open != null:
		open.call("_request_close")
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	var panel := OptionsPanel.open_popup(self)
	panel.name = "OptionsPanel"


func _track(control: Control, x: float, z: float, width: float, height: float, rot: float = 0.0) -> void:
	_placed.append([control, x, z, width, height, rot, _dock])


func _pick_species(code: String) -> void:
	if _style == null:
		return
	var suffix := _style.head.substr(1)
	var heads := ToonStyle.heads_for(code)
	var chosen := String(heads[0])
	for head in heads:
		if String(head).substr(1) == suffix:
			chosen = String(head)
			break
	_style.head = chosen


func _shuffle_body() -> void:
	if _style == null:
		return
	var code := String(ToonStyle.SPECIES[randi() % ToonStyle.SPECIES.size()])
	var heads := ToonStyle.heads_for(code)
	_style.head = String(heads[randi() % heads.size()])
	var bottom := "d" if _style.wears_skirt() else "s"
	_style.torso = ToonStyle.SIZES[randi() % 3] + bottom
	_style.legs = ToonStyle.SIZES[randi() % 3]


func _shuffle_color() -> void:
	if _style == null:
		return
	_style.head_color = 1 + randi() % 24
	_style.arm_color = 1 + randi() % 24
	_style.leg_color = 1 + randi() % 24
	_style.clear_painted("all")


func _open_color_card(part: String) -> void:
	if _style == null:
		return
	_ensure_color_card()
	_swap_color_copy(_color_picker)
	_color_part = part
	_color_card.caption = _color_caption(part)
	_color_card.queue_redraw()
	_color_picker.color = _style.painted_color("head" if part == "all" else part)
	_color_was = _style.to_dict()
	_color_menu.visible = true
	_place_color_card()


func _color_caption(part: String) -> String:
	match part:
		"all":
			return "Whole Toon"
		"head":
			return "Head"
		"arm":
			return "Body"
		_:
			return "Legs"


func _ensure_color_card() -> void:
	if _color_menu != null:
		return
	_color_menu = Control.new()
	_color_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_color_menu.z_index = 40
	_color_menu.visible = false
	_color_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_color_menu.gui_input.connect(_on_color_dim)
	add_child(_color_menu)
	_color_card = _PARTS.Board.new("", _FORM.BLUE)
	_color_menu.add_child(_color_card)
	_color_picker = ColorPicker.new()
	_color_picker.edit_alpha = false
	_color_picker.sampler_visible = false
	_color_picker.presets_visible = false
	_color_picker.color_modes_visible = false
	_color_picker.edit_intensity = false
	_color_picker.color_changed.connect(_try_color)
	_color_picker.color_mode = ColorPicker.MODE_RGB
	_color_picker.theme = _FORM.dress(_FORM.BLUE, 16)
	_color_card.add_child(_color_picker)
	_swap_color_copy(_color_picker)
	_color_confirm = _FORM.Push.new("Use It", _FORM.GREEN)
	_color_confirm.pressed.connect(_confirm_color_card)
	_color_card.add_child(_color_confirm)
	_color_close = _FORM.Push.new("Cancel", _FORM.RED)
	_color_close.pressed.connect(_cancel_color_card)
	_color_card.add_child(_color_close)


func _place_color_card() -> void:
	if _color_menu == null:
		return
	var area := size
	_color_menu.position = Vector2.ZERO
	_color_menu.size = area
	var card_w := minf(maxf(area.x * 0.42, 320.0), 420.0)
	var inner_w := card_w - 24.0
	_color_picker.custom_minimum_size = Vector2(inner_w, 0)
	var picker_h := _color_picker.get_combined_minimum_size().y
	if picker_h < 1.0:
		picker_h = 460.0
	var title_h := 40.0
	var close_h := 36.0
	var gap := 8.0
	var card_h := title_h + picker_h + gap + close_h + 14.0
	_color_card.position = Vector2(maxf(area.x - card_w - 16.0, 8.0), maxf((area.y - card_h) * 0.5, 8.0))
	_color_card.size = Vector2(card_w, card_h)
	_color_picker.position = Vector2(12, title_h)
	_color_picker.size = Vector2(inner_w, picker_h)
	var button_w := minf(card_w * 0.36, 140.0)
	var row_y := title_h + picker_h + gap
	var pair_x := (card_w - button_w * 2.0 - gap) * 0.5
	_color_confirm.put(Rect2(pair_x + button_w + gap, row_y, button_w, close_h), 18)
	_color_close.put(Rect2(pair_x, row_y, button_w, close_h), 18)


func _close_color_card() -> void:
	if _color_menu != null:
		_color_menu.visible = false


func _on_color_dim(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or not event.pressed:
		return
	var click := event as InputEventMouseButton
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	if Rect2(_color_card.position, _color_card.size).has_point(click.position):
		return
	_cancel_color_card()


func _confirm_color_card() -> void:
	if _style != null and _color_menu.visible:
		_history.append(_color_was)
		_try_color(_color_picker.color)
	_close_color_card()


## The toon wears a color while it is being chosen.
func _try_color(color: Color) -> void:
	if _style == null or _color_part == "" or not _color_menu.visible:
		return
	_style.set_painted(_color_part, color)
	_refresh()


func _cancel_color_card() -> void:
	if _style != null and _color_menu.visible:
		_style = ToonStyle.from_dict(_color_was)
	_close_color_card()
	_refresh()


func _swap_color_copy(node: Node) -> bool:
	for child in node.get_children(true):
		if child is Button:
			var button := child as Button
			var hint := (button.text + " " + button.tooltip_text).to_lower()
			if hint.contains("copy"):
				_replace_color_copy(button)
				return true
		if child is LineEdit:
			var field := child as LineEdit
			var field_hint := (field.placeholder_text + " " + field.tooltip_text).to_lower()
			if field_hint.contains("hex"):
				var copy := _color_button_after(field)
				if copy != null:
					_replace_color_copy(copy)
					return true
		if _swap_color_copy(child):
			return true
	return false


func _color_button_after(field: LineEdit) -> Button:
	var row := field.get_parent()
	if row == null:
		return null
	var found := false
	for sibling in row.get_children():
		if sibling == field:
			found = true
		elif found and sibling is Button:
			return sibling as Button
	return null


func _replace_color_copy(copy: Button) -> void:
	copy.visible = false
	copy.disabled = true
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := copy.get_parent()
	if row == null or row.has_node("PasteHex"):
		return
	var paste := Button.new()
	paste.name = "PasteHex"
	paste.text = "Paste"
	paste.tooltip_text = "Paste a color from your clipboard."
	paste.custom_minimum_size = Vector2(72, 0)
	paste.focus_mode = Control.FOCUS_NONE
	row.add_child(paste)
	paste.pressed.connect(_paste_color_card)


func _paste_color_card() -> void:
	var color: Variant = _color_from_clipboard()
	if color == null or _color_picker == null:
		return
	_color_picker.color = color
	_try_color(color)


func _color_from_clipboard() -> Variant:
	var raw := DisplayServer.clipboard_get().strip_edges().trim_prefix("#")
	if raw.length() == 3 and raw.is_valid_hex_number():
		raw = "%s%s%s%s%s%s" % [raw[0], raw[0], raw[1], raw[1], raw[2], raw[2]]
	if raw.length() == 8 and raw.is_valid_hex_number():
		raw = raw.substr(0, 6)
	if raw.length() == 6 and raw.is_valid_hex_number():
		return Color.html(raw)
	var pieces := raw.replace(",", " ").split(" ", false)
	if pieces.size() < 3:
		return null
	var numbers: Array[int] = []
	for i in 3:
		if not pieces[i].is_valid_int():
			return null
		numbers.append(clampi(int(pieces[i]), 0, 255))
	return Color8(numbers[0], numbers[1], numbers[2])


func _shuffle_clothes() -> void:
	if _style == null:
		return
	var tops := ToonStyle.tops_for(_style.gender)
	var top: Array = tops[randi() % tops.size()]
	_style.top_tex = int(top[0])
	_style.top_color = int(top[1])
	_wear_bottom(ToonStyle.BOTTOMS[randi() % ToonStyle.BOTTOMS.size()])


func _claim_spotlight() -> void:
	var card := _find(_room, "spotlight__billboard") as MeshInstance3D
	if card == null:
		return
	var parent := card.get_parent()
	if parent:
		parent.remove_child(card)
	_viewport.add_child(card)
	card.visible = true
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var the_material := ShaderMaterial.new()
	the_material.shader = preload("res://scenes/toons/mat_spotlight.gdshader")
	card.material_override = the_material
	_spotlight = card
	_place_spotlight()


func _place_spotlight() -> void:
	if _spotlight == null or not is_instance_valid(_spotlight):
		return
	# The beam is centered on the mark the toon uses, including the boy-or-girl
	# screen before a body exists. Name shop stands the toon further right.
	# It sits just past that mark so the body covers the middle and the light
	# shows on the wall around them.
	var stand := Vector3(1.55, 1.55, 4.05) if _shop == 4 else Vector3(-1.62, 1.55, 3.49)
	var away := stand - _CAMERA_SPOT
	if away.length() < 0.001:
		return
	_spotlight.global_position = stand + away.normalized() * 1.4
	_aim_spotlight()


func _aim_spotlight() -> void:
	if _spotlight == null or not is_instance_valid(_spotlight) or _viewport == null:
		return
	var camera := _viewport.get_camera_3d()
	if camera == null:
		return
	var to_camera := camera.global_position - _spotlight.global_position
	if to_camera.length() < 0.001:
		return
	# The card is flat along local Y and its visible side faces -Y.
	var y_axis := -to_camera.normalized()
	var side := Vector3.UP.cross(y_axis)
	if side.length() < 0.001:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := y_axis.cross(side).normalized()
	# The card is about 4 units across. This scale keeps the beam on the toon
	# instead of flooding the room. The column is a little taller than it is wide.
	var amount := 0.85 if _shop == 4 else 0.95
	_spotlight.global_transform = Transform3D(Basis(side, y_axis, up).scaled(Vector3(amount, 1.0, amount * 1.35)), _spotlight.global_position)


## The rooms were built for a 4:3 screen, so the walls and floor stop just
## outside the original view. A mirrored copy past each end carries them on.
func _lengthen_walls() -> void:
	for room_name in _ROOM_WALLS:
		var walls := _piece(room_name)
		if walls == null:
			continue
		for part: Node in walls.find_children("wall*", "MeshInstance3D", true, false):
			var wall := part as MeshInstance3D
			if wall.mesh == null:
				continue
			var box := wall.global_transform * wall.mesh.get_aabb()
			if box.size.x > box.size.z:
				_mirror_past(wall, Vector3.LEFT, Vector3(0.0, -0.06, -0.03))
			else:
				# This wall runs a little outward as it comes toward the camera.
				var along := Vector3(1.5, 0.0, 13.2).normalized()
				_mirror_past(wall, along, Vector3(along.z * 0.03, -0.06, -along.x * 0.03))
	var floor_mesh := _find(_room, "floor") as MeshInstance3D
	if floor_mesh != null and floor_mesh.mesh != null:
		_mirror_past(floor_mesh, Vector3.LEFT, Vector3.DOWN * 0.02)


## The ends are cut at a slant, so the copy starts at the shortest point and
## tucks just behind the piece it carries on.
func _mirror_past(piece: MeshInstance3D, along: Vector3, tuck: Vector3) -> void:
	var reach: Array[float] = []
	for surface in piece.mesh.get_surface_count():
		var points: PackedVector3Array = piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for point in points:
			reach.append((piece.global_transform * point).dot(along))
	if reach.is_empty():
		return
	var last: float = reach.max()
	for value in reach:
		if value > float(reach.max()) - 3.0:
			last = minf(last, value)
	last -= 0.4
	var flip := Basis(
		Vector3.RIGHT - along * (2.0 * along.x),
		Vector3.UP,
		Vector3.BACK - along * (2.0 * along.z)
	)
	var more := piece.duplicate() as MeshInstance3D
	more.name = "%s_more" % piece.name
	# Under the same parent, so it drops and squishes with the room.
	piece.get_parent().add_child(more)
	more.global_transform = Transform3D(flip, along * (2.0 * last) + tuck) * piece.global_transform


## Turns the camera so the whole toon fits between the title and the step trail.
## The camera stays where the original had it, and only its aim and lens change.
## The answer is how far up it looks, which way it faces, and its lens.
func _toon_view() -> Vector3:
	var spot := _actor.position
	var tall := _toon_height()
	# Short toons are brought closer, but still look shorter than tall ones.
	var room := lerpf(tall, maxf(_TALLEST, tall), 0.3)
	var away := Vector2(spot.x - _CAMERA_SPOT.x, spot.z - _CAMERA_SPOT.z)
	var aspect := size.x / maxf(size.y, 1.0)
	var aside := _toon_side()
	var up := 0.0
	var lens := 0.35
	var turn := 0.0
	# The turn needs the lens, and the lens needs the turn. A few rounds settle both.
	for round_index in 6:
		turn = atan(aside * aspect * lens * cos(up))
		var deep := away.length() * cos(turn)
		var foot := atan2(-_CAMERA_SPOT.y, deep)
		var crown := atan2(room - _CAMERA_SPOT.y, deep)
		var low := foot
		var high := crown
		for step in 24:
			up = (low + high) * 0.5
			if tan(crown - up) / _CROWN_LINE > tan(up - foot) / _FOOT_LINE:
				low = up
			else:
				high = up
		lens = tan(crown - up) / _CROWN_LINE
	return Vector3(up, atan2(-away.x, -away.y) + turn, rad_to_deg(atan(lens)) * 2.0)


## Where the toon stands across the screen, from -1 on the left to 1 on the right.
func _toon_side() -> float:
	return 0.62 if _shop == 4 else 0.0


## From the floor to the tips of the ears.
func _toon_height() -> float:
	if _style == null:
		return _TALLEST * 0.7
	if _tall_key != _mesh_key:
		_tall_key = _mesh_key
		_tall = 0.0
		for part: Node in _actor.find_children("*", "MeshInstance3D", true, false):
			var mesh := part as MeshInstance3D
			if mesh.mesh != null and mesh.is_visible_in_tree() and mesh.name != "drop_shadow":
				_tall = maxf(_tall, (mesh.global_transform * mesh.mesh.get_aabb()).end.y - _actor.position.y)
	return _tall if _tall > 0.5 else _style.avatar_height()


func _aim_camera(view: Vector3) -> void:
	var camera := _viewport.get_node("MatCamera") as Camera3D
	camera.rotation = Vector3(view.x, view.y, 0.0)
	camera.fov = view.z
	_view = view


## Eases over to the toon's new shape, or to the next room.
func _glide_camera(from: Vector3, to: Vector3) -> void:
	if _view_glide != null and _view_glide.is_valid():
		_view_glide.kill()
	if from == Vector3.ZERO or from.is_equal_approx(to):
		_aim_camera(to)
		return
	_aim_camera(from)
	_view_glide = create_tween()
	_view_glide.tween_method(_aim_camera, from, to, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_back() -> void:
	if _shop == 0:
		return
	_transition_to(_shop - 1)


func _transition_to(target: int) -> void:
	if target == _shop or target < 0 or target >= _TITLES.size() or _finishing or _style == null:
		return
	_dropping = true
	var forward := target > _shop
	if not forward:
		_play_sfx(_SFX_BACK)
	_play_sfx(_SFX_ENTER[target])
	# The original drop starts the crash as the walls leave, not when they land.
	_play_crash()
	_play_smoke()
	var leaving_walls := _piece(_ROOM_WALLS[_shop])
	var leaving_props := _piece(_ROOM_PROPS[_shop])
	var arriving_walls := _piece(_ROOM_WALLS[target])
	var arriving_props := _piece(_ROOM_PROPS[target])
	_release_other_rooms(_ROOM_WALLS[_shop], _ROOM_WALLS[target])
	_reveal_room(target)
	_pose_piece(arriving_walls, 15.0, 1.0)
	_pose_piece(arriving_props, 15.0, 1.0)
	_shop = target
	_turn = 0.0
	_show_shop()
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2(1.0, 0.2)
	create_tween().tween_property(_title, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _room_tween != null and _room_tween.is_valid():
		_room_tween.kill()
	_room_tween = create_tween()
	_room_tween.tween_method(func(frame: float) -> void:
		_pose_piece(leaving_walls, _curve(_SQUISH_Y, frame), _curve(_SQUISH_SCALE, frame))
		_pose_piece(leaving_props, _curve(_PROP_Y, frame), _curve(_PROP_SCALE, frame))
		var drop_y := _curve(_DROP_Y, frame)
		var drop_scale := _curve(_DROP_SCALE, frame)
		_pose_piece(arriving_walls, drop_y, drop_scale)
		_pose_piece(arriving_props, drop_y, drop_scale)
	, 0.0, 20.0, 20.0 / 24.0)
	_room_tween.tween_callback(func() -> void:
		_dropping = false
		_settle_pieces()
		_show_room(_shop)
	)


func _piece(node_name: String) -> Node3D:
	return _find(_room, node_name) as Node3D


func _pose_piece(node: Node3D, height: float, amount: float) -> void:
	if node == null:
		return
	# Local Z is up. Scaling every axis pulls the room into its middle.
	node.position = Vector3(0.0, 0.0, height)
	node.scale = Vector3(1.0, 1.0, amount)


func _curve(values: PackedFloat32Array, frame: float) -> float:
	if values.is_empty():
		return 0.0
	var index := clampi(int(frame), 0, values.size() - 1)
	var following := mini(index + 1, values.size() - 1)
	return lerpf(values[index], values[following], frame - float(index))


func _release_other_rooms(leaving: String, arriving: String) -> void:
	for index in _ROOM_WALLS.size():
		var walls_name := _ROOM_WALLS[index]
		if walls_name == leaving or walls_name == arriving:
			continue
		var walls := _piece(walls_name)
		var props := _piece(_ROOM_PROPS[index])
		_pose_piece(walls, 0.0, 1.0)
		_pose_piece(props, 0.0, 1.0)
		if walls:
			walls.visible = false
		if props:
			props.visible = false
		var parent := _find(_room, _ROOM_PARENTS[index])
		if parent:
			parent.visible = false


func _settle_pieces() -> void:
	for node_name in _ROOM_WALLS:
		_pose_piece(_piece(node_name), 0.0, 1.0)
	for node_name in _ROOM_PROPS:
		_pose_piece(_piece(node_name), 0.0, 1.0)


func _play_crash() -> void:
	_play_sfx(_SFX_CRASH[randi() % _SFX_CRASH.size()])


## tt_m_ara_mat_smoke. Six floor cards, played backwards at 12 fps, scaled to
## 0.75 on the up axis. The puff shows 0.25s into the drop and fades over 0.5s.
func _build_smoke() -> void:
	var puffs := load("res://assets/toons/mat_smoke_palette.png") as Texture2D
	if puffs == null:
		return
	var description: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/toons/mat_smoke.json"))
	if not (description is Dictionary):
		return
	var frames: Array = (description as Dictionary).get("frames", [])
	_smoke = Node3D.new()
	_smoke.name = "MatSmoke"
	_room.add_child(_smoke)
	# The room root stays identity. Each room mesh turns Panda (x, y, z) into
	# Godot (x, z, -y). The smoke cards are still in that Panda space, so they
	# need the same turn or they stand on edge and slice through the walls.
	_smoke.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	# setScale(1, 1, 0.75) squashes Panda Z, which this basis maps to world up.
	_smoke.scale = Vector3(1.0, 1.0, 0.75)
	_smoke.visible = false
	_smoke_mat = StandardMaterial3D.new()
	_smoke_mat.albedo_texture = puffs
	_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_smoke_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_smoke_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_smoke_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_smoke_mat.albedo_color = Color(1, 1, 1, 0.5)
	for frame in frames:
		var row: Dictionary = frame
		var inst := MeshInstance3D.new()
		inst.name = String(row.get("name", "smoke"))
		inst.mesh = _smoke_mesh(row.get("verts", []))
		inst.material_override = _smoke_mat
		inst.visible = false
		_smoke.add_child(inst)
		_smoke_frames.append(inst)


func _smoke_mesh(source: Variant) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var rows: Array = source
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var cursor := 0
	while cursor + 3 < rows.size():
		var base := verts.size()
		for offset in 4:
			var point: Array = rows[cursor + offset]
			verts.append(Vector3(float(point[0]), float(point[1]), float(point[2])))
			uvs.append(Vector2(float(point[3]), float(point[4])))
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base + 1, base + 2, base + 3]))
		cursor += 4
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _play_smoke() -> void:
	if _smoke == null or _smoke_frames.is_empty() or _smoke_mat == null:
		return
	_stop_smoke_tweens()
	for frame in _smoke_frames:
		frame.visible = false
	_smoke.visible = false
	_smoke_mat.albedo_color = Color(1, 1, 1, 0.5)
	# MakeAToon waits a quarter second, then shows the puff as the walls land.
	_smoke_tween = create_tween()
	_smoke_tween.tween_interval(0.25)
	_smoke_tween.tween_callback(_run_smoke)


func _stop_smoke_tweens() -> void:
	if _smoke_tween != null and _smoke_tween.is_valid():
		_smoke_tween.kill()
	if _smoke_frames_tween != null and _smoke_frames_tween.is_valid():
		_smoke_frames_tween.kill()


func _run_smoke() -> void:
	if _smoke == null or _smoke_frames.is_empty():
		return
	_smoke.visible = true
	_show_smoke_frame(0)
	_smoke_tween = create_tween()
	_smoke_tween.tween_method(_fade_smoke, 0.5, 0.0, 0.5)
	_smoke_tween.tween_callback(func() -> void:
		if _smoke != null:
			_smoke.visible = false
	)
	_smoke_frames_tween = create_tween()
	for index in range(1, _smoke_frames.size()):
		_smoke_frames_tween.tween_interval(1.0 / 12.0)
		_smoke_frames_tween.tween_callback(_show_smoke_frame.bind(index))


func _fade_smoke(alpha: float) -> void:
	if _smoke_mat != null:
		_smoke_mat.albedo_color = Color(1, 1, 1, alpha)


func _show_smoke_frame(index: int) -> void:
	for frame_index in _smoke_frames.size():
		_smoke_frames[frame_index].visible = frame_index == index


func _play_sfx(path: String) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var player := ToonAudio.effect_player()
	player.stream = load(path)
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _on_next() -> void:
	if _style == null or _finishing:
		return
	if _shop < _TITLES.size() - 1:
		_transition_to(_shop + 1)
		return
	# A second click in the same drop would skip naming. Done waits until this
	# room has landed; Next and Back do not.
	if _dropping:
		return
	_style.first_name = _style.first_name.strip_edges()
	_style.last_name = _style.last_name.strip_edges()
	if _style.first_name.is_empty() and _style.last_name.is_empty():
		_title.text = _TITLES[_shop]
		_layout()
		return
	if _REVIEW.on() and (_typing or not _submitted_name.is_empty()):
		var typed := _style.display_name()
		if not _REVIEW.from_lists(typed, _style.gender):
			_ask_council(typed)
			return
	_finish_naming()


func _finish_naming() -> void:
	if not _style.wish_state.is_empty() and _style.wish_state != _REVIEW.PENDING:
		_style.wish_name = ""
		_style.wish_state = ""
	_celebrate()


## NameShop's Approval state. A name that breaks a rule goes back to the box,
## and any other may be sent to the Toon Council.
func _ask_council(typed: String) -> void:
	if _ask != null:
		return
	var wrong := _REVIEW.problem(typed, ToonRoster.pending_slot)
	if wrong != "":
		_question("Oops!", _FORM.RED, wrong, ["OK"], [_FORM.GREEN], [_stay])
		return
	_question("Toon Council", _FORM.BLUE, _REVIEW.COUNCIL % _REVIEW.temp_name(_style), ["Choose Another", "Submit Name"], [_FORM.YELLOW, _FORM.GREEN], [_choose_another, _send_to_council.bind(typed)])


func _choose_another() -> void:
	_stay()
	_typing = false
	_submitted_name = ""
	_load_name_lists()
	_show_shop_after_click()


func _send_to_council(typed: String) -> void:
	_stay()
	_REVIEW.submit(_style, typed)
	_finish_naming()


## The finished toon takes a bow before the Toontorial opens. A click skips it.
func _celebrate() -> void:
	_finishing = true
	if _rename:
		ToonRoster.update_slot(ToonRoster.pending_slot, _style)
	else:
		ToonRoster.set_slot(ToonRoster.pending_slot, _style)
		if _hard:
			ToonTasks.for_slot(ToonRoster.pending_slot).start_hard()
		if _uber > 0 or _one_life:
			var loadout := ToonLoadout.for_slot(ToonRoster.pending_slot)
			loadout.laff_cap = -_uber
			loadout.one_life = -1 if _one_life else 0
			loadout.save()
	ToonRoster.select_slot(ToonRoster.pending_slot)
	for control: Control in [_shop_box, _trail, _back, _back_caption, _next, _next_caption, _cancel_caption, get_node("Cancel"), get_node("Options")]:
		control.visible = false
	_title.text = "NAME  YOUR  TOON" if _rename else "WELCOME  TO  TOONTOWN"
	_turn = 0.0
	_stand_toon()
	_act_out("victory")
	add_child(_PARTS.Confetti.new())
	var the_sign := _PARTS.Sign.new()
	the_sign.name = "Welcome"
	the_sign.say(_style.display_name())
	add_child(the_sign)
	_dock = 0
	_track(the_sign, -0.35, 0.05, 1.1, 0.34)
	_layout()
	the_sign.scale = Vector2.ZERO
	var pop := create_tween()
	pop.tween_property(the_sign, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ToonGui.play_sfx(self, "res://assets/audio/emotes/applause.ogg")
	var skip := Button.new()
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.set_anchors_preset(Control.PRESET_FULL_RECT)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		skip.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	skip.pressed.connect(_enter_toontown)
	add_child(skip)
	get_tree().create_timer(2.6).timeout.connect(_enter_toontown)


func _enter_toontown() -> void:
	if _leaving or not is_inside_tree():
		return
	if _rename:
		_cancel_to_chooser()
		return
	_leaving = true
	ToonLoading.change_to("res://scenes/interiors/toontorial.tscn")


## A toon that has been started is not thrown away by one stray click.
func _ask_to_leave() -> void:
	if _style == null or _rename:
		_cancel_to_chooser()
		return
	_question("Leave?", _FORM.RED, "Your new Toon has not been saved.\nDo you want to leave without it?", ["Leave", "Keep Making"], [_FORM.RED, _FORM.GREEN], [_cancel_to_chooser, _stay])


## A card in the middle of the screen with one or two answers.
func _question(heading: String, tint: Color, words: String, captions: PackedStringArray, tints: Array[Color], calls: Array[Callable]) -> void:
	if _ask != null:
		return
	var dim := ColorRect.new()
	_ask = dim
	dim.color = Color(0.0, 0.0, 0.0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.z_index = 30
	add_child(dim)
	var board := _PARTS.Board.new(heading, tint)
	dim.add_child(board)
	_dock = 0
	# Long messages get a taller card and keep the same size of lettering.
	var lines := 0
	for line in words.split("\n"):
		lines += ceili(maxf(float(line.length()), 1.0) / 38.0)
	# More than three answers go in rows of three.
	var columns := captions.size() if captions.size() < 4 else 3
	var foot := 0.145 + 0.17 * float(ceili(float(captions.size()) / float(columns)) - 1)
	var plain := 0.175 + foot
	var tall := 0.1 + plain + 0.1 * float(lines)
	_track(board, 0.0, 0.05, 1.2, tall)
	_panel_text(board, words, 0.5, (0.09 + (tall - plain) * 0.5) / tall, 0.9, (tall - plain) / tall, _FORM.INK, 0.0713 / tall)
	var buttons: Array[_FORM.Push] = []
	for index in captions.size():
		var button := _press(board, captions[index], tints[index], calls[index])
		button.name = captions[index].validate_node_name().replace(" ", "")
		buttons.append(button)
	board.seat = func(box: Vector2, unit: float) -> void:
		var wide := box.x - unit * 0.16 if buttons.size() > 1 else unit * 0.5
		_grid(buttons, Rect2((box.x - wide) * 0.5, box.y - unit * (0.065 + foot), wide, unit * foot), columns, unit * 0.025 if columns < captions.size() else unit * 0.05, int(unit * 0.075))
	_layout()


func _stay() -> void:
	if _ask != null:
		_ask.queue_free()
	_ask = null
	# Back to the letters, so a name can be fixed without another click.
	if _typing and _name_edit != null and is_instance_valid(_name_edit):
		_name_edit.edit.call_deferred()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _leaving or get_node_or_null("OptionsPanel") != null:
		return
	if key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _ask != null:
			_stay()
		elif _color_menu != null and _color_menu.visible:
			_cancel_color_card()
		elif not _finishing:
			_ask_to_leave()
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		if _ask == null and not _dropping and (_color_menu == null or not _color_menu.visible):
			get_viewport().set_input_as_handled()
			_on_next()


func _cancel_to_chooser() -> void:
	if _leaving:
		return
	_leaving = true
	_CHOOSER.arrive_from_black = true
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	fade.z_index = 20
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.5)
	tween.finished.connect(func() -> void:
		ToonLoading.change_to(PICK_SCENE)
	)


func _fade_in() -> void:
	# Pick a Toon fades out, then this screen fades in. Both use the original
	# half-second transition.
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.5)
	tween.finished.connect(fade.queue_free)


func _field_font_px(width: float) -> int:
	# NSmaxNameWidth is 8 font sizes, and that width is the white field.
	if width < 8.0:
		return 0
	return maxi(int(width / _NAME_WRAP), 1)


func _entry_budget() -> Vector2:
	if _name_view == null or not is_instance_valid(_name_view):
		return Vector2.ZERO
	var px := _field_font_px(_name_view.size.x)
	if px <= 0:
		return Vector2.ZERO
	return Vector2(float(px) * _NAME_WRAP, float(px))


func _wrap_entry(text: String, budget: float, px: int, max_lines: int) -> PackedStringArray:
	var lines := PackedStringArray()
	if text.is_empty() or px <= 0 or budget < 1.0:
		lines.append(text)
		return lines
	var font := ToonGui.font()
	var line := ""
	var index := 0
	while index < text.length():
		var trial := line + text[index]
		var too_wide := font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > budget
		if too_wide and not line.is_empty():
			var space := line.rfind(" ", line.length() - 1)
			if space > 0:
				lines.append(line.substr(0, space))
				index -= line.length() - space - 1
			else:
				lines.append(line)
			line = ""
			if lines.size() >= max_lines:
				break
			continue
		line = trial
		index += 1
	if lines.size() < max_lines:
		lines.append(line)
	return lines


func _entry_fits(text: String, budget: float, px: int) -> bool:
	var lines := _wrap_entry(text, budget, px, 2)
	if lines.size() > 2:
		return false
	var shown := 0
	for line_index in lines.size():
		shown += lines[line_index].length()
		if line_index + 1 < lines.size() and shown < text.length() and text[shown] == " ":
			shown += 1
	return shown >= text.length()


func _limit_name(text: String, budget: float, px: int) -> String:
	var kept := ""
	for index in text.length():
		var trial := kept + text[index]
		if not _entry_fits(trial, budget, px):
			break
		kept = trial
	return kept


func _caret_spot(text: String, lines: PackedStringArray, caret: int) -> Vector2i:
	var consumed := 0
	for line_index in lines.size():
		var shown := lines[line_index]
		var boundary := consumed + shown.length()
		var broke_on_space := text.length() > boundary and text[boundary] == " "
		if caret <= boundary or line_index == lines.size() - 1:
			return Vector2i(line_index, caret - consumed)
		consumed = boundary + (1 if broke_on_space else 0)
	return Vector2i(0, caret)


func _refresh_typed_name() -> void:
	if _name_view == null or _name_edit == null:
		return
	if not is_instance_valid(_name_view) or not is_instance_valid(_name_edit):
		return
	var budget := _entry_budget()
	var px := int(budget.y)
	if px <= 0:
		return
	ToonGui.style_label(_name_view, Color(0.08, 0.08, 0.1), px, Color(0, 0, 0, 0), 0)
	var lines := _wrap_entry(_name_edit.text, budget.x, px, 2)
	_name_view.text = "\n".join(lines)
	_place_name_caret()


func _place_name_caret() -> void:
	if _name_caret == null or _name_view == null or _name_edit == null:
		return
	if not is_instance_valid(_name_caret) or not is_instance_valid(_name_view) or not is_instance_valid(_name_edit):
		return
	var budget := _entry_budget()
	var px := int(budget.y)
	if px <= 0:
		return
	var font := ToonGui.font()
	var text := _name_edit.text
	var lines := _wrap_entry(text, budget.x, px, 2)
	var caret := clampi(_name_edit.caret_column, 0, text.length())
	var spot := _caret_spot(text, lines, caret)
	var shown := lines[spot.x] if spot.x < lines.size() else ""
	var column := clampi(spot.y, 0, shown.length())
	var line_w := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var before_w := font.get_string_size(shown.substr(0, column), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var line_h := font.get_height(px)
	var block_h := line_h * lines.size()
	var top := _name_view.position.y + (_name_view.size.y - block_h) * 0.5
	var left := _name_view.position.x + (_name_view.size.x - line_w) * 0.5
	_name_caret.position = Vector2(left + before_w, top + line_h * spot.x)
	_name_caret.size = Vector2(maxi(2, int(px * 0.06)), line_h * 0.82)


func _blink_name_caret() -> void:
	if _name_caret == null or _name_edit == null:
		return
	if not is_instance_valid(_name_caret) or not is_instance_valid(_name_edit):
		return
	var focused := _name_edit.has_focus()
	if focused:
		_place_name_caret()
	_name_caret.visible = focused and int(Time.get_ticks_msec() / 530.0) % 2 == 0


func _on_name_click(event: InputEvent) -> void:
	if _name_edit == null or not is_instance_valid(_name_edit):
		return
	if not (event is InputEventMouseButton):
		return
	var click := event as InputEventMouseButton
	if not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	_name_edit.grab_focus()
	var budget := _entry_budget()
	var px := int(budget.y)
	if px <= 0:
		return
	var font := ToonGui.font()
	var text := _name_edit.text
	var lines := _wrap_entry(text, budget.x, px, 2)
	var line_h := font.get_height(px)
	var block_h := line_h * lines.size()
	var top := (_name_view.size.y - block_h) * 0.5
	var line := 0
	if lines.size() > 1 and click.position.y >= top + line_h:
		line = 1
	var shown := lines[line] if line < lines.size() else ""
	var line_w := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var left := (_name_view.size.x - line_w) * 0.5
	var column := shown.length()
	for index in shown.length():
		var width := font.get_string_size(shown.substr(0, index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if click.position.x < left + width - font.get_string_size(shown.substr(index, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5:
			column = index
			break
	var consumed := 0
	for earlier in line:
		consumed += lines[earlier].length()
		if text.length() > consumed and text[consumed] == " ":
			consumed += 1
	_name_edit.caret_column = consumed + column
	_place_name_caret()


func _on_typed_name(value: String) -> void:
	if _style == null:
		return
	var cleaned := _clean_name(value)
	var budget := _entry_budget()
	if budget.y > 0.0:
		cleaned = _limit_name(cleaned, budget.x, int(budget.y))
	if _name_edit and cleaned != _name_edit.text:
		var column := mini(_name_edit.caret_column, cleaned.length())
		_name_edit.text = cleaned
		_name_edit.caret_column = column
	var parts := cleaned.split(" ", false)
	if parts.is_empty():
		_style.first_name = ""
		_style.last_name = ""
	elif parts.size() == 1:
		_style.first_name = parts[0]
		_style.last_name = ""
	else:
		_style.first_name = parts[0]
		_style.last_name = " ".join(parts.slice(1))
	_refresh_typed_name()


func _clean_name(value: String) -> String:
	var cleaned := ""
	for index in value.length():
		var letter := value[index]
		if (letter >= "A" and letter <= "Z") or (letter >= "a" and letter <= "z") or letter == " " or letter == "'" or letter == "-" or letter == ".":
			cleaned += letter
	return cleaned


func _load_name_lists() -> void:
	var gender := "m" if _style == null else _style.gender
	if gender == _name_gender and not _titles.is_empty():
		return
	_name_gender = gender
	_titles = ToonNames.titles(gender)
	_firsts = ToonNames.firsts(gender)
	_prefixes = ToonNames.prefixes()
	_suffixes = ToonNames.suffixes()
	_title_i = randi() % maxi(_titles.size(), 1)
	_first_i = randi() % maxi(_firsts.size(), 1)
	_prefix_i = randi() % maxi(_prefixes.size(), 1)
	_suffix_i = randi() % maxi(_suffixes.size(), 1)


func _submit_typed_name() -> void:
	if _name_edit == null or not is_instance_valid(_name_edit):
		return
	_on_typed_name(_name_edit.text)
	var typed := _name_edit.text.strip_edges()
	# NameShop.__typedAName takes the name and moves on, the same as Done. Backing
	# out later finds this name still in place of the lists.
	_submitted_name = typed
	_on_next()


func _show_shop_after_click() -> void:
	var tree := get_tree()
	if tree == null:
		_show_shop()
		return
	tree.process_frame.connect(func() -> void:
		if is_inside_tree():
			_show_shop()
	, CONNECT_ONE_SHOT)


func _picked_name() -> String:
	if not _submitted_name.is_empty():
		return _submitted_name
	var title := _at(_titles, _title_i) if _title_on else ""
	var first := _at(_firsts, _first_i) if _first_on else ""
	var last := ToonNames.last_name(_at(_prefixes, _prefix_i), _at(_suffixes, _suffix_i)) if _last_on else ""
	var given := ToonNames.join_name(title, first, "")
	if given.is_empty():
		return last
	if last.is_empty():
		return given
	return given + " " + last
func _apply_picked() -> void:
	_submitted_name = ""
	if _style == null:
		return
	var title := _at(_titles, _title_i) if _title_on else ""
	var first := _at(_firsts, _first_i) if _first_on else ""
	_style.first_name = ToonNames.join_name(title, first, "")
	_style.last_name = ToonNames.last_name(_at(_prefixes, _prefix_i), _at(_suffixes, _suffix_i)) if _last_on else ""


func _at(values: PackedStringArray, index: int) -> String:
	if values.is_empty():
		return ""
	return values[posmod(index, values.size())]


func _flipped_arrow() -> Control:
	var box := Control.new()
	var image := TextureRect.new()
	image.texture = preload("res://assets/toons/gui/tt_t_gui_mat_nextUp.png")
	image.flip_h = true
	image.set_anchors_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(image)
	var button := Button.new()
	button.flat = true
	button.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(_on_back)
	ToonGui.button_sounds(button)
	box.add_child(button)
	return box


func _hover_grow(button: Control, amount: float) -> void:
	button.mouse_entered.connect(func() -> void:
		if button is BaseButton and (button as BaseButton).disabled:
			return
		button.scale = Vector2(amount, amount)
	)
	button.mouse_exited.connect(func() -> void:
		button.scale = Vector2.ONE
	)


func _image_button(up: Texture2D, down: Texture2D) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = up
	button.texture_pressed = down
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	ToonGui.button_sounds(button)
	return button


func _unshade(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var mesh := mesh_instance.mesh
		if mesh:
			for surface in mesh.get_surface_count():
				var source := mesh.surface_get_material(surface)
				if source is StandardMaterial3D:
					# Wall paint is stored in the vertex colors. The imported
					# material ignores them, which leaves the rooms white.
					var the_material := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
					the_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					the_material.vertex_color_use_as_albedo = true
					the_material.vertex_color_is_srgb = true
					# The spotlight adds the bright column back. The rest of the
					# room sits a little under that so the beam reads.
					# Prop shadows are black cards at the alpha they were
					# exported with (0.5, or 0.28 on the floor ovals). A tint
					# with alpha 1 paints those cards solid and turns the
					# soft floor shadows into hard black shapes.
					if String(mesh_instance.name) != "spotlight__billboard":
						var shadow_alpha := the_material.albedo_color.a
						if shadow_alpha >= 0.99:
							the_material.albedo_color = Color(0.84, 0.84, 0.84, shadow_alpha)
					mesh_instance.set_surface_override_material(surface, the_material)
	for child in node.get_children():
		_unshade(child)


func _find(node: Node, wanted: String) -> Node:
	if node != null and String(node.name) == wanted:
		return node
	if node == null:
		return null
	for child in node.get_children():
		var found := _find(child, wanted)
		if found:
			return found
	return null
