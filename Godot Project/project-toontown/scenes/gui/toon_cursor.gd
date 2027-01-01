extends Node

## The pointer from phase_3/models/gui/toonmono.cur. The hotspot is the tip
## stored in that cursor file. Buttons and the chat line keep this picture
## instead of the system hand or text beam.
##
## With a controller, the left stick moves the pointer whenever a screen is open or the Toon is
## standing still for something. Jump clicks and drags, the right stick scrolls, and Back closes.
## The Toon Menu button brings the pointer out anywhere the Toon Menu can't open. Choosing a
## place to type brings up pad_keyboard.gd.

const _CURSOR := preload("res://assets/gui/toon_cursor.png")
const _HOTSPOT := Vector2(1, 2)
const _COLORS := preload("res://scenes/gui/color_help.gd")
const _KEYBOARD := preload("res://scenes/gui/pad_keyboard.gd")

## Screens that need the pointer, by the name of their node or their script.
const _PANELS: PackedStringArray = [
	"BankGui", "Catalog", "Wardrobe", "FishSell", "TicketShop", "PetShop", "DoodleTrainer",
	"TrackChoice", "QuestChoice", "VaultChoice", "TunnelCard", "GagShop",
	"JellybeanJar", "Doodle", "MailboxScreen", "Decorating",
]
const _SCREENS: PackedStringArray = [
	"bright_screen", "battle_menu", "reward_panel", "gag_shop_gui", "auto_fill_card", "house_panel",
	"crd_prize", "crd_ranger", "garden_drop", "fish_sell_gui", "fishing_dock", "friend_ask", "party_window",
	"doodle_trainer", "doodle_closet", "pet_shop_gui", "quest_choice", "track_choice", "race_results", "race_prompt",
	"ticket_shop", "golf_hud", "reward_picker", "screen_mover", "cog_gallery", "disconnect_notice",
	"shticker_book", "toon_menu", "speed_chat",
]
const _SPEED := 920.0
## Clicks and keys made here carry this, so they are not taken for the player's own mouse.
const MADE := 77
const _SCROLL_EVERY := 0.09

var _pointer := false
var _free := false
var _screens: Array[Node] = []
var _kept: Dictionary[Script, bool] = {}
var _down := false
var _scrolled := 0.0
var _keyboard: CanvasLayer


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.set_custom_mouse_cursor(_CURSOR, Input.CURSOR_ARROW, _HOTSPOT)
	Input.set_custom_mouse_cursor(_CURSOR, Input.CURSOR_IBEAM, _HOTSPOT)
	Input.set_custom_mouse_cursor(_CURSOR, Input.CURSOR_POINTING_HAND, _HOTSPOT)
	get_tree().node_added.connect(_on_node_added)
	_COLORS.apply()


func pointer_active() -> bool:
	return _pointer


func _on_node_added(node: Node) -> void:
	if not (node is CanvasItem or node is CanvasLayer):
		return
	if _PANELS.has(String(node.name)) or _is_screen(node.get_script() as Script):
		_screens.append(node)


func _is_screen(script: Script) -> bool:
	if script == null:
		return false
	if not _kept.has(script):
		var found := false
		var part := script
		while part != null and not found:
			found = _SCREENS.has(part.resource_path.get_file().get_basename())
			part = part.get_base_script()
		_kept[script] = found
	return _kept[script]


func _process(delta: float) -> void:
	_pointer = _wants_pointer()
	_mind_keyboard()
	if not _pointer:
		_let_go()
		return
	_scroll(delta)
	var stick := Vector2(Keybinds._axis(JOY_AXIS_LEFT_X), Keybinds._axis(JOY_AXIS_LEFT_Y))
	# A small push moves it slowly, to land on small buttons.
	var move := stick * stick.length() + Keybinds.pointer_nudge() * 0.55
	if move.length_squared() < 0.001:
		return
	var view := get_viewport().get_visible_rect().size
	var from := get_viewport().get_mouse_position()
	var pos := from + move * _SPEED * (view.y / 720.0) * delta
	pos.x = clampf(pos.x, 0.0, view.x - 1.0)
	pos.y = clampf(pos.y, 0.0, view.y - 1.0)
	get_viewport().warp_mouse(pos)
	if _down:
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		drag.position = _in_window(pos)
		drag.global_position = drag.position
		drag.relative = drag.position - _in_window(from)
		drag.device = MADE
		Input.parse_input_event(drag)


## A made-up click is given in the window's own pixels, before the UI is scaled.
func _in_window(spot: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * spot


func _press(button: MouseButton, down: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = down
	click.position = _in_window(get_viewport().get_mouse_position())
	click.global_position = click.position
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT and down else 0
	click.device = MADE
	Input.parse_input_event(click)


func _let_go() -> void:
	if _down:
		_down = false
		_press(MOUSE_BUTTON_LEFT, false)


func _scroll(delta: float) -> void:
	var push := Keybinds.look().y
	_scrolled -= delta * absf(push)
	if absf(push) < 0.3 or _scrolled > 0.0:
		return
	_scrolled = _SCROLL_EVERY
	var wheel := MOUSE_BUTTON_WHEEL_DOWN if push > 0.0 else MOUSE_BUTTON_WHEEL_UP
	_press(wheel, true)
	_press(wheel, false)


func _input(event: InputEvent) -> void:
	_note_device(event)
	if not _pointer or not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	if Keybinds.pointer_click(event):
		_down = true
		_press(MOUSE_BUTTON_LEFT, true)
		get_viewport().set_input_as_handled()
	elif _down and Keybinds.matches(event, "jump") and _released(event):
		_let_go()
		get_viewport().set_input_as_handled()
	elif Keybinds.event_is_cancel(event) and (_free or _screen_open()):
		# Screens close with the Escape key. Without one, it would open the book.
		if _screen_open():
			_escape()
		else:
			_free = false
		get_viewport().set_input_as_handled()


func _released(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		return (event as InputEventJoypadMotion).axis_value < 0.35
	return not event.is_pressed()


## Which of the two the player is using, so signs can name the right buttons.
func _note_device(event: InputEvent) -> void:
	if event.device == MADE or event.has_meta("made"):
		return
	if event is InputEventJoypadButton:
		Keybinds.on_pad = true
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.5:
			Keybinds.on_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		Keybinds.on_pad = false


## Anything the open screen did not want.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion) or Keybinds.typing():
		return
	if Keybinds.event_is(event, "menu"):
		_free = not _free


func _escape() -> void:
	tap(KEY_ESCAPE, 0)


## A key made here. It has to look like it came from the first keyboard, or Godot's own keys
## for places to type would not know it, so it is marked another way.
static func tap(keycode: Key, letter: int) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode
		key.unicode = letter if down else 0
		key.pressed = down
		key.set_meta("made", true)
		Input.parse_input_event(key)


func _mind_keyboard() -> void:
	var wanted := Keybinds.on_pad and Keybinds.typing()
	if wanted and _keyboard == null:
		_keyboard = _KEYBOARD.new()
		add_child(_keyboard)
	elif not wanted and _keyboard != null:
		_keyboard.queue_free()
		_keyboard = null


func _wants_pointer() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	if not Keybinds.has_pad() or Keybinds.typing() or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return false
	var scene := get_tree().current_scene
	if scene == null:
		return false
	# Make a Toon and Pick a Toon are flat menus. A playground, race, or
	# trolley game is a 3D scene, and the stick keeps walking there.
	if _free or scene is Control or _screen_open():
		return true
	var toon := scene.get_node_or_null("PlaygroundToon")
	return toon != null and toon.has_method("wants_pointer") and bool(toon.call("wants_pointer"))


func _screen_open() -> bool:
	var open := false
	for index: int in range(_screens.size() - 1, -1, -1):
		var node := _screens[index]
		if not is_instance_valid(node):
			_screens.remove_at(index)
		elif not open and node.is_inside_tree():
			open = _is_up(node)
	return open


func _is_up(node: Node) -> bool:
	if node.has_method("wants_pointer"):
		return bool(node.call("wants_pointer"))
	if node.has_method("is_open") and not bool(node.call("is_open")):
		return false
	if node is CanvasLayer:
		return (node as CanvasLayer).visible
	return (node as CanvasItem).is_visible_in_tree()
