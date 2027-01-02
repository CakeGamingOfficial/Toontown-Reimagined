class_name OptionsPanel
extends Control

## Every setting in the game, on six picture tabs. The Shticker Book embeds this
## page, and Pick a Toon and Make a Toon open the same panel before the game starts.
## A tab builds its lines the first time it is opened.

const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _ChatSettings := preload("res://scenes/shticker/chat_settings.gd")
const _Style := preload("res://scenes/chat/speed_chat_style.gd")
const _COLORS := preload("res://scenes/gui/color_help.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _BUG_FORM := preload("res://scenes/bugs/bug_form.gd")
const _TEST_SOUND := "res://assets/toons/audio/GUI_create_toon_fwd.mp3"
const _TEXT := Color(0.16, 0.12, 0.3)

const _TAB_NAMES: PackedStringArray = ["Audio", "Controls", "Video", "Chat", "Gameplay", "UI"]
const _TAB_ICONS: PackedStringArray = ["audio", "controls", "video", "chat", "play", "ui"]
const _TINTS: Array[Color] = [
	Color(1.0, 0.56, 0.18), Color(0.25, 0.62, 0.98), Color(0.32, 0.76, 0.36),
	Color(0.98, 0.45, 0.72), Color(0.94, 0.34, 0.3), Color(0.62, 0.42, 0.92),
]
const _TAB_HINTS: PackedStringArray = [
	"Point at a setting to see what it does.",
	"Press a yellow key, then the new key you want. Esc leaves it alone.",
	"Pick Fast if the game runs slowly, or Fancy for the smoothest picture.",
	"Choose who shows up in your chat box.",
	"How battles and walking work for you.",
	"What you see on the screen while you play.",
]

var _page: Control
var _title: Label
var _card: Control
var _tip: Control
var _tip_text := ""
var _tip_told := false
var _popup := false
var _locked := false
var _tab := 0
var _control_menu := 0
var _listen := ""
var _pad_armed := false
var _tabs: Array[Control] = []
var _sheets: Dictionary = {}
var _key_faces: Dictionary = {}
var _pad_faces: Dictionary = {}
var _pad_clear: Control
var _audio_sliders: Dictionary = {}
var _audio_fields: Dictionary = {}
var _reset_button: Control
var _reset_armed := false
var _custom_menu: Control
var _custom_card: Panel
var _custom_title: Label
var _custom_picker: ColorPicker
var _custom_confirm: Control
var _custom_close: Control
var _custom_which := ""
var _ui_fill := false
var _switch_button: Control
var _quit_button: Control
var _bug_button: Control
var _close_button: Control
var _on_switch: Callable = Callable()
var _on_quit: Callable = Callable()
var _built := false
var _closing := false
var _close_left := 0
var _body_px := 16
## The screen size the popup is laid out for.
var _laid_out := Vector2.ZERO


static func open_popup(host: Node, ready_made: OptionsPanel = null) -> OptionsPanel:
	var panel := ready_made if ready_made != null else _new_popup()
	host.add_child(panel)
	return panel


## Builds the popup before anyone asks for it, so the click only has to show it.
## The caller owns it until open_popup.
static func prepare_popup(view: Vector2) -> OptionsPanel:
	var panel := _new_popup()
	panel._ensure()
	panel._lay_out_for(view)
	return panel


static func _new_popup() -> OptionsPanel:
	var panel := OptionsPanel.new()
	panel._popup = true
	panel.z_index = 40
	return panel


func enable_game_actions(on_switch: Callable, on_quit: Callable) -> void:
	_on_switch = on_switch
	_on_quit = on_quit


func cancel_listen() -> void:
	_listen = ""
	_pad_armed = false
	_disarm_reset()
	_refresh_binds()


func layout(page_size: Vector2, body_px: int, locked: bool) -> void:
	_locked = locked
	_ensure()
	_page.position = Vector2.ZERO
	_page.size = page_size
	_layout_page(page_size, body_px)


func _ready() -> void:
	_ensure()
	if _popup:
		mouse_filter = MOUSE_FILTER_STOP
		set_anchors_preset(PRESET_FULL_RECT)
		var dim := ColorRect.new()
		dim.color = Color(0.05, 0.12, 0.28, 0.78)
		dim.set_anchors_preset(PRESET_FULL_RECT)
		dim.mouse_filter = MOUSE_FILTER_STOP
		add_child(dim)
		move_child(dim, 0)
		resized.connect(_fit_popup)
		_fit_popup()
	else:
		mouse_filter = MOUSE_FILTER_IGNORE


func _ensure() -> void:
	if _built:
		return
	_built = true
	_ChatSettings.bind(_ChatSettings.current_key())
	_page = Control.new()
	_page.mouse_filter = MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page)
	add_child(_page)
	# The book reads this and paints it on its ribbon. The popup paints its own.
	_title = Label.new()
	_title.name = "Title"
	_title.text = "Options"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = MOUSE_FILTER_IGNORE
	_title.visible = not _popup
	_page.add_child(_title)
	for index in _TAB_NAMES.size():
		var tab := _FORM.Tab.new(_TAB_NAMES[index], _TINTS[index])
		tab.picture = _FORM.icon(_TAB_ICONS[index])
		tab.pressed.connect(_set_tab.bind(index))
		_page.add_child(tab)
		_tabs.append(tab)
	_card = Control.new()
	_card.mouse_filter = MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card)
	_page.add_child(_card)
	_tip = Control.new()
	_tip.mouse_filter = MOUSE_FILTER_IGNORE
	_tip.draw.connect(_draw_tip)
	_page.add_child(_tip)
	_reset_button = _button("Reset Tab", _FORM.GREY, _press_reset)
	if _on_switch.is_valid():
		_switch_button = _button("Switch Toon", _FORM.YELLOW, _on_switch)
		_quit_button = _button("Quit Game", _FORM.RED, _on_quit)
		_bug_button = _button("Report a Bug", _FORM.BLUE, _report_bug)
	if _popup:
		_close_button = _button("Close", _FORM.YELLOW, _request_close)
		(_close_button as BaseButton).button_down.connect(_guard_host)
	_ChatSettings.watch(_paint)


func _button(text: String, tint: Color, the_call: Callable) -> Control:
	var button := _FORM.Push.new(text, tint)
	button.pressed.connect(the_call)
	_page.add_child(button)
	return button


## The form goes over the whole book, which steps out of its own picture.
func _report_bug() -> void:
	var book := get_parent()
	while book != null and not (book is ShtickerBook):
		book = book.get_parent()
	if book != null and not book.has_node("BugForm"):
		_BUG_FORM.open(book as Control)


## Entering the tree reports a new size too, and the page already fits that one.
func _fit_popup() -> void:
	if get_viewport_rect().size != _laid_out:
		_layout_popup()


func _layout_popup() -> void:
	_lay_out_for(get_viewport_rect().size)


func _lay_out_for(view: Vector2) -> void:
	if view.y < 2.0:
		return
	_laid_out = view
	var card_h := view.y * 0.84
	var card_w := minf(card_h * 1.25, view.x * 0.9)
	_page.position = (view - Vector2(card_w, card_h)) * 0.5 + Vector2(0.0, view.y * 0.015)
	_page.size = Vector2(card_w, card_h)
	_layout_page(_page.size, maxi(int(card_h * 0.034), 12))


func _layout_page(page_size: Vector2, body_px: int) -> void:
	_body_px = body_px
	var title_px := maxi(int(page_size.y * 0.07), 18)
	_title.size = Vector2(page_size.x, float(title_px) + 8.0)
	ToonGui.style_label(_title, _TEXT, title_px, Color(0, 0, 0, 0), 0)
	var edge := page_size.x * (0.035 if _popup else 0.018)
	var wide := page_size.x - edge * 2.0
	var tab_y := page_size.y * 0.105
	var tab_h := page_size.y * 0.118
	var gap := wide * 0.01
	var tab_w := (wide - gap * float(_tabs.size() + 1)) / float(_tabs.size())
	for index in _tabs.size():
		var tab := _tabs[index] as _FORM.Tab
		tab.put(Rect2(edge + gap + float(index) * (tab_w + gap), tab_y, tab_w, tab_h), body_px)
		tab.choose(index == _tab)
		tab.mouse_filter = MOUSE_FILTER_IGNORE if _locked else MOUSE_FILTER_STOP
	var foot_h := page_size.y * 0.078
	var foot_y := page_size.y * (0.965 if _popup else 0.985) - foot_h
	var tip_h := page_size.y * 0.058
	var card_y := tab_y + tab_h - 3.0
	_card.position = Vector2(edge, card_y)
	_card.size = Vector2(wide, foot_y - page_size.y * 0.014 - card_y)
	_tip.position = Vector2(edge + 8.0, _card.position.y + _card.size.y - tip_h - 8.0)
	_tip.size = Vector2(wide - 16.0, tip_h)
	_fit_sheet()
	var third := wide * 0.31
	var spare := (wide - third * 3.0) * 0.5
	(_reset_button as _FORM.Push).put(Rect2(edge, foot_y, third, foot_h), body_px)
	_reset_button.visible = not _locked
	if _switch_button != null:
		var quarter := wide * 0.238
		var between := (wide - quarter * 4.0) / 3.0
		var row: Array[Control] = [_reset_button, _bug_button, _switch_button, _quit_button]
		for index: int in row.size():
			row[index].visible = not _locked
			(row[index] as _FORM.Push).put(Rect2(edge + (quarter + between) * float(index), foot_y, quarter, foot_h), body_px)
	if _close_button != null:
		(_close_button as _FORM.Push).put(Rect2(edge + third + spare, foot_y, wide - third - spare, foot_h), body_px)
	if _custom_menu != null and _custom_menu.visible:
		_place_custom_menu()
	_page.queue_redraw()
	_card.queue_redraw()
	_tip.queue_redraw()


func _sheet_key() -> int:
	return _tab * 10 + (_control_menu if _tab == 1 else 0)


func _fit_sheet() -> void:
	var key := _sheet_key()
	if not _sheets.has(key):
		_sheets[key] = _build_sheet()
	for other: int in _sheets:
		(_sheets[other] as Control).visible = other == key
	var sheet := _sheets[key] as _FORM.Sheet
	sheet.theme = _FORM.dress(_TINTS[_tab], _body_px)
	sheet.paint()
	var room := Rect2(_card.position + Vector2(12.0, 12.0), Vector2(_card.size.x - 20.0, _tip.position.y - _card.position.y - 18.0))
	sheet.put(room, _body_px, maxf(_page.size.y * 0.077, 26.0))


func _build_sheet() -> Control:
	var sheet := _FORM.Sheet.new(_TINTS[_tab])
	sheet.pointed.connect(_on_pointed)
	_page.add_child(sheet)
	match _tab:
		0:
			_fill_audio(sheet)
		1:
			_fill_controls(sheet)
		2:
			_fill_video(sheet)
		3:
			_fill_chat(sheet)
		4:
			_fill_play(sheet)
		5:
			_fill_ui(sheet)
	return sheet


func _draw_page() -> void:
	if not _popup:
		return
	var tint := Color(0.55, 0.6, 0.72)
	_ART.card(_page, Rect2(Vector2(0.0, _page.size.y * 0.02), _page.size - Vector2(0.0, _page.size.y * 0.02)), 22.0, tint, 6.0)
	_FORM.ribbon(_page, "Options", Vector2(_page.size.x * 0.5, _page.size.y * 0.047), maxi(int(_page.size.y * 0.062), 16), tint)


func _draw_card() -> void:
	var tint := _TINTS[_tab]
	var area := Rect2(Vector2.ZERO, _card.size)
	_ART.shape(_card, area.grow(-1.5), 14.0, tint.lightened(0.3), tint.darkened(0.05), _TEXT, 2.4)
	_ART.shape(_card, area.grow(-6.0), 10.0, Color.WHITE, _ART.PAPER.lerp(tint, 0.1))


## A strip along the bottom of the page that says what the setting under the pointer does.
func _draw_tip() -> void:
	var tint := _TINTS[_tab]
	var area := Rect2(Vector2.ZERO, _tip.size)
	_ART.shape(_tip, area, area.size.y * 0.4, tint.lightened(0.7), tint.lightened(0.55), Color(tint.darkened(0.2), 0.8), 1.6)
	var by := area.size.y * 0.34
	var hub := Vector2(area.size.y * 0.6, area.size.y * 0.5)
	_tip.draw_circle(hub, by, tint.darkened(0.15), true, -1.0, true)
	_ART.write(_tip, "?", hub, int(by * 1.6), by * 2.0, Color.WHITE)
	var words := _tip_text if _tip_text != "" else _TAB_HINTS[_tab]
	_ART.fit(_tip, words, Vector2(area.size.y * 1.15, area.size.y * 0.5), int(_body_px * 0.9), area.size.x - area.size.y * 1.6, _TEXT, 0.0)


func _on_pointed(at: Control, over: bool) -> void:
	var hint := String(at.get("hint"))
	if over and hint != "":
		_tip_text = hint
		_tip_told = false
	elif not over and _tip_text == hint:
		_tip_text = ""
	_tip.queue_redraw()


## Something that just happened, said on the same strip.
func _tell(words: String) -> void:
	_tip_text = words
	_tip_told = true
	_tip.queue_redraw()


func _set_tab(index: int) -> void:
	if _locked:
		return
	_tab = index
	_tip_text = ""
	_listen = ""
	_pad_armed = false
	_disarm_reset()
	_relayout()
	_refresh_binds()


func _set_control_menu(index: int) -> void:
	if _locked:
		return
	_control_menu = index
	_listen = ""
	_pad_armed = false
	_relayout()
	_refresh_binds()


func _relayout() -> void:
	if _page.size.y > 1.0:
		_layout_page(_page.size, _body_px)


## Shows every setting on the open tab as it is now.
func _paint() -> void:
	var key := _sheet_key()
	if _sheets.has(key):
		(_sheets[key] as _FORM.Sheet).paint()


# ---- Audio ----

func _fill_audio(sheet: Control) -> void:
	var page := sheet as _FORM.Sheet
	page.head("Volume")
	_volume_line(sheet, "Master Volume", "How loud the whole game is.", "master")
	_volume_line(sheet, "Music", "The tunes in every playground, street and battle.", "music")
	_volume_line(sheet, "Sound Effects", "Footsteps, gags, buttons and everything else.", "sfx")
	_volume_line(sheet, "Weather", "Rain and wind outdoors. Sound Effects turns these down too.", "weather")
	page.head("Speakers")
	page.pick_line("Audio Device", "Which speakers or headphones the game plays through.", ToonAudio.device_name, func(by: int) -> void:
		var names := ToonAudio.devices()
		ToonAudio.set_device(names[posmod(maxi(names.find(ToonAudio.device_name()), 0) + by, names.size())])
	)
	page.switch_line("Mute in Background", "Goes quiet while you are using another window.", ToonAudio.hush_on, ToonAudio.set_hush_on)
	page.press_line("Test Sound", "Plays a sound so you can check how loud it is.", ["Play It"], [_test_sound])


func _test_sound() -> void:
	ToonGui.play_sfx(self, _TEST_SOUND)
	if not ToonAudio.sfx_on() or ToonAudio.sfx_volume() <= 0.0 or ToonAudio.master_volume() <= 0.0:
		_tell("Sound effects are turned off or all the way down.")


func _volume_line(sheet: Control, words: String, tip: String, kind: String) -> void:
	var row := _FORM.Row.new(words, tip)
	row.split = 0.32
	var toggle: _FORM.Switch = null
	if kind != "master":
		toggle = _FORM.Switch.new()
		toggle.pressed.connect(_toggle_audio.bind(kind))
		row.add_child(toggle)
	var tube := _FORM.Tube.new()
	tube.tint = _TINTS[_tab]
	tube.set_value_no_signal(_volume_of(kind) * 100.0)
	tube.value_changed.connect(_on_audio_volume.bind(kind))
	row.add_child(tube)
	var field := LineEdit.new()
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.max_length = 3
	field.add_theme_constant_override("minimum_character_width", 0)
	field.context_menu_enabled = false
	field.virtual_keyboard_enabled = false
	field.mouse_filter = MOUSE_FILTER_PASS
	field.text_submitted.connect(_commit_volume.bind(kind))
	field.focus_exited.connect(func() -> void: _commit_volume(field.text, kind))
	row.add_child(field)
	_audio_sliders[kind] = tube
	_audio_fields[kind] = field
	row.paint = func() -> void:
		if toggle != null:
			toggle.turn(_audio_on(kind))
		tube.set_value_no_signal(_volume_of(kind) * 100.0)
		tube.queue_redraw()
		_show_volume(field, int(round(tube.value)))
	row.seat = func(box: Rect2) -> void:
		var side := box.size.y * 2.5
		if toggle != null:
			toggle.put(Rect2(box.position, Vector2(side, box.size.y)), row.px)
		tube.position = box.position + Vector2(side + 10.0, 0.0)
		tube.size = Vector2(box.size.x - side - 10.0 - box.size.y * 2.0 - 8.0, box.size.y)
		field.position = Vector2(box.end.x - box.size.y * 2.0, box.position.y)
		field.add_theme_font_size_override("font_size", mini(row.px, int(box.size.y * 0.6)))
		field.size = Vector2(box.size.y * 2.0, box.size.y)
	(sheet as _FORM.Sheet).add(row)


func _toggle_audio(kind: String) -> void:
	if kind == "music":
		ToonAudio.set_music_on(not ToonAudio.music_on())
	elif kind == "weather":
		ToonAudio.set_weather_sound_on(not ToonAudio.weather_sound_on())
	else:
		ToonAudio.set_sfx_on(not ToonAudio.sfx_on())
	_paint()


func _on_audio_volume(value: float, kind: String) -> void:
	var linear := value / 100.0
	if kind == "master":
		ToonAudio.set_master_volume(linear)
	elif kind == "music":
		ToonAudio.set_music_volume(linear)
	elif kind == "weather":
		ToonAudio.set_weather_volume(linear)
	else:
		ToonAudio.set_sfx_volume(linear)
	_show_volume(_audio_fields[kind] as LineEdit, int(round(value)))


func _commit_volume(text: String, kind: String) -> void:
	var field := _audio_fields[kind] as LineEdit
	var slider := _audio_sliders[kind] as HSlider
	if text.is_valid_int():
		slider.value = float(clampi(int(text), 0, 100))
	field.text = str(int(round(slider.value)))


func _show_volume(field: LineEdit, number: int) -> void:
	if not field.has_focus():
		field.text = str(number)


func _volume_of(kind: String) -> float:
	if kind == "master":
		return ToonAudio.master_volume()
	if kind == "music":
		return ToonAudio.music_volume()
	if kind == "weather":
		return ToonAudio.weather_volume()
	return ToonAudio.sfx_volume()


func _audio_on(kind: String) -> bool:
	if kind == "music":
		return ToonAudio.music_on()
	if kind == "weather":
		return ToonAudio.weather_sound_on()
	return ToonAudio.sfx_on()


# ---- Controls ----

func _fill_controls(sheet: Control) -> void:
	var page := sheet as _FORM.Sheet
	var pad := _control_menu == 1
	var choose := page.press_line("", "Keyboard and controller each have their own list.", ["Keyboard", "Controller"], [_set_control_menu.bind(0), _set_control_menu.bind(1)])
	choose.split = 0.0
	(choose.get_child(_control_menu) as _FORM.Push).mark(true)
	(choose.get_child(1 - _control_menu) as _FORM.Push).tint = _FORM.GREY.lightened(0.35)
	page.head("Controller Buttons" if pad else "Keys")
	var actions := _KEYS.PAD_ACTIONS if pad else _KEYS.ACTIONS
	var names := _KEYS.PAD_LABELS if pad else _KEYS.LABELS
	# Down the left side first, then down the right.
	var deep := ceili(float(actions.size()) * 0.5)
	for line in deep:
		for index: int in [line, line + deep]:
			if index < actions.size():
				_bind_line(page, names[index], actions[index], pad)
	if pad:
		var both := page.press_line("Change Them All", "Unbind, then a button, leaves that action with nothing on it.", ["Unbind", "Restore Defaults"], [_unbind_pad, _restore_pad])
		_pad_clear = both.get_child(0) as Control
	else:
		page.press_line("Change Them All", "Puts every key back to how the game came.", ["Restore Defaults"], [_restore_keys])
	page.head("Camera")
	var percent := func(to: float) -> String: return "%d%%" % int(round(to))
	if pad:
		page.slide_line("Stick Look Speed", "How fast the right stick turns the camera.", 20.0, 300.0, 5.0, func() -> float: return _KEYS.stick_speed() * 100.0, func(to: float) -> void: _KEYS.set_look(_KEYS.mouse_speed(), to / 100.0, _KEYS.flip_look()), percent)
	else:
		page.slide_line("Mouse Look Speed", "How fast dragging the mouse turns the camera.", 20.0, 300.0, 5.0, func() -> float: return _KEYS.mouse_speed() * 100.0, func(to: float) -> void: _KEYS.set_look(to / 100.0, _KEYS.stick_speed(), _KEYS.flip_look()), percent)
	page.switch_line("Flip Up and Down", "Turns looking up and looking down the other way around.", _KEYS.flip_look, func(on: bool) -> void: _KEYS.set_look(_KEYS.mouse_speed(), _KEYS.stick_speed(), on))


func _bind_line(sheet: Control, words: String, action: String, pad: bool) -> void:
	var row := _FORM.Row.new(words, "Press the button, then the new %s for %s." % ["controller button" if pad else "key", words])
	row.half = true
	row.split = 0.52
	var face := _FORM.Face.new()
	face.fill = _FORM.YELLOW.lightened(0.45)
	face.tint = _FORM.YELLOW.darkened(0.1)
	face.pressed.connect((_on_pad if pad else _on_bind).bind(action))
	row.add_child(face)
	if pad:
		_pad_faces[action] = face
	else:
		_key_faces[action] = face
	row.seat = func(box: Rect2) -> void: face.put(box, row.px)
	(sheet as _FORM.Sheet).add(row)
	face.say(_KEYS.pad_label(action) if pad else _KEYS.label(action))


func _on_bind(action: String) -> void:
	if _locked:
		return
	_listen = "" if _listen == action else action
	_pad_armed = false
	_refresh_binds()
	if _listen != "":
		_tell("Press the new key, or Esc to leave it alone.")


func _restore_keys() -> void:
	if _locked:
		return
	_listen = ""
	_KEYS.restore_keys()
	_refresh_binds()
	_tell("Every key is back to how the game came.")


func _restore_pad() -> void:
	if _locked:
		return
	_listen = ""
	_pad_armed = false
	_KEYS.restore_pad()
	_refresh_binds()
	_tell("Every controller button is back to how the game came.")


func _unbind_pad() -> void:
	if _locked:
		return
	if _listen.begins_with("pad:"):
		_KEYS.clear_pad(_listen.substr(4))
		_listen = ""
	elif _listen == "clear-pad":
		_listen = ""
	else:
		_listen = "clear-pad"
		_tell("Now press the button you want to empty.")
	_pad_armed = false
	_refresh_binds()


func _on_pad(action: String) -> void:
	if _locked:
		return
	if _listen == "clear-pad":
		_KEYS.clear_pad(action)
		_listen = ""
		_pad_armed = false
		_refresh_binds()
		return
	_listen = "pad:" + action
	_pad_armed = not _pad_busy()
	_refresh_binds()
	_tell("Press the new controller button, or Esc to leave it alone.")


func _refresh_binds() -> void:
	for action: String in _key_faces:
		var face := _key_faces[action] as _FORM.Face
		face.listen(action == _listen)
		face.say("?" if action == _listen else _KEYS.label(action))
	for action: String in _pad_faces:
		var face := _pad_faces[action] as _FORM.Face
		face.listen("pad:" + action == _listen)
		face.say("?" if "pad:" + action == _listen else _KEYS.pad_label(action))
	if _pad_clear != null:
		(_pad_clear as _FORM.Push).recolor(_FORM.BLUE if _listen == "clear-pad" else _FORM.YELLOW)


# ---- Video ----

func _fill_video(sheet: Control) -> void:
	var page := sheet as _FORM.Sheet
	page.head("Picture")
	page.pick_line("Picture Quality", "Sets Sharpness, Smooth Edges and Sun Shadows for you.", func() -> String:
		var level := DisplaySettings.quality()
		return "Your Own Mix" if level < 0 else DisplaySettings.QUALITY_NAMES[level]
	, func(by: int) -> void:
		var level := DisplaySettings.quality()
		DisplaySettings.set_quality(1 if level < 0 else posmod(level + by, DisplaySettings.QUALITY_NAMES.size()))
	)
	page.pick_line("Sharpness", "Lower is blurrier and runs faster. Words stay sharp.", func() -> String: return "%d%%" % int(round(DisplaySettings.sharpness() * 100.0)), func(by: int) -> void:
		var steps := DisplaySettings.SHARPNESS
		DisplaySettings.set_sharpness(steps[posmod(_nearest(steps, DisplaySettings.sharpness()) + by, steps.size())])
	)
	page.pick_line("Smooth Edges", "Softens the jagged edges on toons and buildings.", func() -> String: return DisplaySettings.SMOOTH_NAMES[DisplaySettings.smooth_edges()], func(by: int) -> void:
		DisplaySettings.set_smooth_edges(posmod(DisplaySettings.smooth_edges() + by, DisplaySettings.SMOOTH_NAMES.size()))
	)
	page.head("Colors")
	page.pick_line("Color Filter", "Moves colors that are hard to tell apart further from each other. Try each one to see which is clearest.", func() -> String: return _COLORS.NAMES[_COLORS.filter()], func(by: int) -> void:
		_COLORS.set_filter(posmod(_COLORS.filter() + by, _COLORS.NAMES.size()))
	)
	page.switch_line("Color Symbols", "Puts a symbol or a letter on things that only a color tells apart, such as the light on a Cog's chest.", _COLORS.marks, _COLORS.set_marks)
	page.head("Window")
	page.pick_line("Display Mode", "In a window, the whole screen, or a window with no frame.", DisplaySettings.mode_label, DisplaySettings.cycle_mode)
	page.pick_line("Resolution", "How big the game's window is.", DisplaySettings.resolution_label, DisplaySettings.cycle_resolution)
	page.pick_line("Frame Limit", "The most pictures drawn each second. A limit keeps the computer cooler.", func() -> String:
		return "No Limit" if DisplaySettings.frame_limit() <= 0 else "%d FPS" % DisplaySettings.frame_limit()
	, func(by: int) -> void:
		var limits := DisplaySettings.FRAME_LIMITS
		DisplaySettings.set_frame_limit(limits[posmod(maxi(limits.find(DisplaySettings.frame_limit()), 0) + by, limits.size())])
	)
	page.switch_line("VSync", "Matches your monitor so the picture never tears.", DisplaySettings.vsync_on, DisplaySettings.set_vsync)
	page.head("Outdoors")
	page.pick_line("Day and Night", "Toontown Time is a new day every hour, the same for everyone. My Clock follows your own clock.", func() -> String:
		return String({"toontown": "Toontown Time", "real": "My Clock", "day": "Always Day"}[DisplaySettings.sky_clock()])
	, func(by: int) -> void:
		var clocks := DisplaySettings.SKY_CLOCKS
		DisplaySettings.set_sky_clock(clocks[posmod(clocks.find(DisplaySettings.sky_clock()) + by, clocks.size())])
	)
	var shade := page.switch_line("Sun Shadows", "Shadows from the Day and Night sun.", DisplaySettings.shadows_on, DisplaySettings.set_shadows)
	var plain := shade.paint
	shade.paint = func() -> void:
		plain.call()
		shade.dim(not DisplaySettings.day_cycle_on())
	page.switch_line("Weather", "Rain, fog and snow come and go in the playgrounds and streets, the same for everyone.", DisplaySettings.weather_on, DisplaySettings.set_weather)
	page.switch_line("My Doodle Comes Along", "Your Doodle follows you around the playgrounds and streets, and watches you battle.", DisplaySettings.doodle_along, DisplaySettings.set_doodle_along)
	page.switch_line("Other Doodles", "Shows the Doodles that follow other players. Turn it off if it gets too crowded.", DisplaySettings.other_doodles, DisplaySettings.set_other_doodles)


func _nearest(steps: Array[float], to: float) -> int:
	var best := 0
	for index in steps.size():
		if absf(steps[index] - to) < absf(steps[best] - to):
			best = index
	return best


# ---- Chat ----

func _fill_chat(sheet: Control) -> void:
	var page := sheet as _FORM.Sheet
	page.head("Colors")
	_color_line(sheet, "SpeedChat Color", "The color of your SpeedChat bubbles.", "speed")
	_color_line(sheet, "SpeedChat++ Color", "The color of the bubbles you type.", "plus")
	page.head("Show in the Chat Box")
	page.press_line("All of Them", "Turns every kind of chat on or off at once.", ["Show All", "Hide All"], [_ChatSettings.set_all.bind(true), _ChatSettings.set_all.bind(false)])
	for item in _ChatSettings.rows():
		var id := String(item["id"])
		var words := String(item["label"])
		var short := words.get_slice(" (", 0).get_slice("/", 0)
		page.switch_line(short, "Shows %s in the chat box." % words, _ChatSettings.enabled.bind(id), func(on: bool) -> void: _ChatSettings.set_enabled(id, on), true)


func _color_line(sheet: Control, words: String, tip: String, which: String) -> void:
	var row := _FORM.Row.new(words, tip)
	var picker := _FORM.Picker.new(_TINTS[_tab])
	row.add_child(picker)
	var own := which == "progress" or which == "done"
	picker.back.pressed.connect(_nudge_color.bind(which, -1))
	picker.next.pressed.connect(_nudge_color.bind(which, 1))
	picker.face.pressed.connect(_open_custom_color.bind(which) if own else _nudge_color.bind(which, 1))
	row.paint = _paint_color.bind(picker, which)
	row.seat = func(box: Rect2) -> void: picker.put(box, row.px)
	(sheet as _FORM.Sheet).add(row)


func _nudge_color(which: String, step: int) -> void:
	if which == "progress" or which == "done":
		_UI.set_color_index(which, _UI.color_index(which) + step)
		_paint()
	elif which == "speed":
		_ChatSettings.set_speed_color(_ChatSettings.speed_color() + step)
	else:
		_ChatSettings.set_plus_color(_ChatSettings.plus_color() + step)


func _paint_color(picker: Control, which: String) -> void:
	var shown := picker as _FORM.Picker
	if which == "progress" or which == "done":
		var chosen := _UI.color_index(which)
		var mixed := _UI.has_custom(which)
		shown.say("#" + _UI.custom_hex(which).to_upper() if mixed else _UI.color_name(chosen))
		shown.face.color(_UI.active_color(which))
		shown.ends(not mixed and chosen <= 0, not mixed and chosen >= _UI.count() - 1)
		return
	var at := _ChatSettings.speed_color() if which == "speed" else _ChatSettings.plus_color()
	shown.say(_Style.style_name(at))
	shown.face.color(_Style.frame(at))
	shown.ends(at <= 0, at >= _Style.count() - 1)


# ---- Gameplay ----

func _fill_play(sheet: Control) -> void:
	var page := sheet as _FORM.Sheet
	page.head("Battles")
	var lock := page.pick_line("Gag Choice Lock", "", func() -> String: return "Manual" if _UI.gag_lock_on() else "Automatic", func(_by: int) -> void: _UI.set_gag_lock_on(not _UI.gag_lock_on()))
	var named := lock.paint
	lock.paint = func() -> void:
		named.call()
		# The words below follow the choice, also while the mouse is still on it.
		var before := lock.hint
		lock.hint = "Your gag is not final until you press Lock In, so you can change your mind." if _UI.gag_lock_on() else "Your gag locks in as soon as you pick it. You can't change it after that."
		if before != "" and _tip_text == before:
			_tip_text = lock.hint
			_tip.queue_redraw()
	page.switch_line("Cog Health Numbers", "Shows a Cog's health as numbers over its head.", _UI.cog_cards_on, _UI.set_cog_cards_on)
	page.switch_line("Gag Order Tips", "Lines up this round's gags in the order they happen.", _UI.gag_tips_on, _UI.set_gag_tips_on)
	page.pick_line("Battle Screen", "Which look the gag menu has in battle.", func() -> String: return _UI.LOOK_NAMES[_UI.battle_look()], func(by: int) -> void: _UI.set_battle_look(_UI.battle_look() - by))
	var rows := page.pick_line("Minimal Gag Menu", "Which way the gags run on the Minimal battle screen.", func() -> String: return "Horizontal" if _UI.gag_rows_across() else "Vertical", func(_by: int) -> void: _UI.set_gag_rows_across(not _UI.gag_rows_across()))
	var plain := rows.paint
	rows.paint = func() -> void:
		plain.call()
		# Only the Minimal screen has gag columns to lay on their side.
		rows.dim(_UI.battle_look() != _UI.LOOK_MINIMAL)
	var tasks := ToonTasks.live()
	if tasks != null and not tasks.titles().is_empty():
		page.head("Name Tag")
		page.pick_line("Title", "The words under your name. The Toon Resistance gives them out at the Cog HQs.", func() -> String: return tasks.title_text() if tasks.title_text() != "" else "None", tasks.turn_title)
	page.head("Walking")
	page.switch_line("Diagonal Movement", "Forward and a side key walk on a slant instead of turning.", _UI.diagonal_on, _UI.set_diagonal_on)
	page.switch_line("Always Run", "The same as pressing the Run key. It stays on until you change it.", _UI.run_on, _UI.set_run_on)


# ---- UI ----

func _fill_ui(sheet: Control) -> void:
	var page := sheet as _FORM.Sheet
	page.head("Screen")
	page.switch_line("Handheld Mode", "Makes gags, buttons and words bigger for a small screen.", _UI.handheld_on, func(_on: bool) -> void: _toggle_handheld())
	page.pick_line("Text Size", "How big the words are in the chat box, over heads and on the task card. The rest stays the same.", func() -> String: return _UI.WORD_SIZES[_UI.word_size()], func(by: int) -> void: _UI.set_word_size(posmod(_UI.word_size() + by, _UI.WORD_SIZES.size())))
	# Only the book has the screen behind it. The title screen has nothing to move.
	if _on_switch.is_valid():
		page.press_line("Screen Items", "Drag the laff meter, chat box and the rest where you want them.", ["Move Them"], [_move_items])
	page.head("Readouts")
	page.switch_line("Speed Readout", "Frames per second, a graph of every frame, and your ping. %s does this too." % _KEYS.label("metrics"), _UI.readout_on.bind("metrics"), _show_readout.bind("metrics"))
	page.switch_line("Position Readout", "Where your toon is, with a compass. %s does this too." % _KEYS.label("position"), _UI.readout_on.bind("position"), _show_readout.bind("position"))
	page.pick_line("Readout Size", "Small keeps just the main numbers.", func() -> String: return "Large" if _UI.readout_full() else "Small", func(_by: int) -> void: _size_readouts(not _UI.readout_full()))
	page.head("Task Tracker")
	page.switch_line("Task Tracker", "Keeps your ToonTasks in view while you play.", _UI.tracker_on, _UI.set_tracker_on)
	_color_line(sheet, "In Progress Color", "Press the color to mix one of your own.", "progress")
	_color_line(sheet, "Completed Color", "Press the color to mix one of your own.", "done")
	page.head("Friends")
	page.switch_line("Discord Rich Presence", "Lets Discord friends see where you are playing.", _UI.discord_on, _UI.set_discord_on)


func _size_readouts(full: bool) -> void:
	_UI.set_readout_full(full)
	var console := get_node_or_null("/root/DevConsole")
	if console != null:
		console.call("resize_readouts")


func _show_readout(on: bool, which: String) -> void:
	var console := get_node_or_null("/root/DevConsole")
	if console != null:
		console.call("show_readout", which, on)
	else:
		_UI.set_readout_on(which, on)


## Closes the book and lets the toon drag the laff meter, the chat box and the rest.
func _move_items() -> void:
	var book := get_parent()
	while book != null and not book is ShtickerBook:
		book = book.get_parent()
	if book == null or not book.get_parent() is CanvasLayer:
		return
	var hud := book.get_parent() as CanvasLayer
	var toon: Node = hud
	while toon != null and not toon.has_method("show_street_buttons"):
		toon = toon.get_parent()
	(book as ShtickerBook).close()
	(load("res://scenes/shticker/screen_mover.gd") as GDScript).call("open", toon if toon != null else hud.get_parent(), hud)


func _toggle_handheld() -> void:
	_UI.set_handheld_on(not _UI.handheld_on())
	_paint()
	_resize_screen()


func _resize_screen() -> void:
	var host := get_parent()
	while host != null and not host.has_method("resize_screen"):
		host = host.get_parent()
	if host != null:
		host.call("resize_screen")


# ---- Reset ----

## The first press asks and the second one does it.
func _press_reset() -> void:
	if _locked:
		return
	var button := _reset_button as _FORM.Push
	if not _reset_armed:
		_reset_armed = true
		button.say("Press Again")
		button.recolor(_FORM.RED)
		_tell("This puts the whole %s tab back to how the game came." % _TAB_NAMES[_tab])
		return
	_disarm_reset()
	match _tab:
		0:
			ToonAudio.restore()
		1:
			_listen = ""
			_KEYS.restore_keys()
			_KEYS.restore_pad()
			_KEYS.set_look(1.0, 1.0, false)
			_refresh_binds()
		2:
			DisplaySettings.restore_picture()
			_COLORS.set_filter(0)
			_COLORS.set_marks(false)
		3:
			_ChatSettings.restore()
		4:
			_UI.restore_play()
		5:
			var big := _UI.handheld_on()
			_UI.restore_screen()
			_show_readout(true, "metrics")
			_show_readout(true, "position")
			_size_readouts(true)
			if big:
				_resize_screen()
	_paint()
	_tell("The %s tab is back to how the game came." % _TAB_NAMES[_tab])


func _disarm_reset() -> void:
	if not _reset_armed:
		return
	_reset_armed = false
	(_reset_button as _FORM.Push).say("Reset Tab")
	(_reset_button as _FORM.Push).recolor(_FORM.GREY)


# ---- Mixing a color ----

func _open_custom_color(which: String) -> void:
	_ensure_custom_menu()
	_swap_copy_button(_custom_picker)
	_custom_which = which
	_custom_title.text = "In Progress Color" if which == "progress" else "Completed Color"
	_ui_fill = true
	_custom_picker.color = _UI.active_color(which)
	_ui_fill = false
	_custom_menu.visible = true
	_place_custom_menu()


func _ensure_custom_menu() -> void:
	if _custom_menu != null:
		return
	_custom_menu = Control.new()
	_custom_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_custom_menu.z_index = 40
	_custom_menu.visible = false
	_custom_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_custom_menu.gui_input.connect(_on_custom_dim)
	add_child(_custom_menu)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.12, 0.28, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_custom_menu.add_child(dim)
	_custom_card = Panel.new()
	_custom_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_custom_card.add_theme_stylebox_override("panel", _BOX.make(Color.WHITE, _ART.PAPER, _TINTS[5], 5.0, 16.0, Vector2(12.0, 10.0)))
	_custom_menu.add_child(_custom_card)
	_custom_title = Label.new()
	_custom_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_custom_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_custom_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_custom_card.add_child(_custom_title)
	_custom_picker = ColorPicker.new()
	_custom_picker.edit_alpha = false
	_custom_picker.sampler_visible = false
	_custom_picker.presets_visible = false
	_custom_picker.color_mode = ColorPicker.MODE_RGB
	_custom_picker.theme = _FORM.dress(_TINTS[5], 16)
	_custom_picker.color_changed.connect(_on_custom_color)
	_custom_card.add_child(_custom_picker)
	_swap_copy_button(_custom_picker)
	_custom_confirm = _FORM.Push.new("Confirm", _FORM.GREEN)
	(_custom_confirm as BaseButton).pressed.connect(_confirm_custom)
	_custom_card.add_child(_custom_confirm)
	_custom_close = _FORM.Push.new("Close", _FORM.YELLOW)
	(_custom_close as BaseButton).pressed.connect(_close_custom)
	_custom_card.add_child(_custom_close)


func _swap_copy_button(node: Node) -> bool:
	for child in node.get_children(true):
		if child is Button:
			var button := child as Button
			var hint := (button.text + " " + button.tooltip_text).to_lower()
			if hint.contains("copy"):
				_replace_copy_button(button)
				return true
		if child is LineEdit:
			var field := child as LineEdit
			var field_hint := (field.placeholder_text + " " + field.tooltip_text).to_lower()
			if field_hint.contains("hex"):
				var copy := _button_after(field)
				if copy != null:
					_replace_copy_button(copy)
					return true
		if _swap_copy_button(child):
			return true
	return false


func _button_after(field: LineEdit) -> Button:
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


func _replace_copy_button(copy: Button) -> void:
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
	paste.pressed.connect(_paste_clipboard_color)


func _paste_clipboard_color() -> void:
	var color: Variant = _color_from_clipboard()
	if color == null:
		return
	_ui_fill = true
	_custom_picker.color = color
	_ui_fill = false


func _confirm_custom() -> void:
	if _custom_which == "" or _custom_picker == null:
		return
	_UI.set_custom(_custom_which, _custom_picker.color)
	_paint()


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


func _place_custom_menu() -> void:
	if _custom_menu == null:
		return
	var area := size
	if area.y < 2.0 and _page != null:
		area = _page.size
	_custom_menu.position = Vector2.ZERO
	_custom_menu.size = area
	var card_w := minf(maxf(area.x * 0.72, 320.0), 440.0)
	var inner_w := card_w - 24.0
	_custom_picker.custom_minimum_size = Vector2(inner_w, 0)
	var picker_h := maxf(_custom_picker.get_combined_minimum_size().y, 200.0)
	var title_h := 40.0
	var close_h := 38.0
	var card_h := title_h + picker_h + close_h + 24.0
	# The picker has a height of its own. A small book shrinks the whole card to fit.
	var shrink := minf(1.0, (area.y - 8.0) / card_h)
	_custom_card.scale = Vector2.ONE * shrink
	_custom_card.position = (area - Vector2(card_w, card_h) * shrink) * 0.5
	_custom_card.size = Vector2(card_w, card_h)
	_custom_title.position = Vector2(12, 6)
	_custom_title.size = Vector2(inner_w, title_h - 8.0)
	ToonGui.style_label(_custom_title, _TEXT, 20, Color(0, 0, 0, 0), 0)
	_custom_picker.position = Vector2(12, title_h)
	_custom_picker.size = Vector2(inner_w, picker_h)
	var button_w := minf(card_w * 0.4, 160.0)
	var row_y := title_h + picker_h + 8.0
	var pair_x := (card_w - button_w * 2.0 - 8.0) * 0.5
	(_custom_confirm as _FORM.Push).put(Rect2(pair_x, row_y, button_w, close_h), 16)
	(_custom_close as _FORM.Push).put(Rect2(pair_x + button_w + 8.0, row_y, button_w, close_h), 16)


func _close_custom() -> void:
	if _custom_menu != null:
		_custom_menu.visible = false


func _on_custom_dim(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or not event.pressed:
		return
	var click := event as InputEventMouseButton
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	if _custom_card.get_rect().has_point(click.position):
		return
	_close_custom()


func _on_custom_color(color: Color) -> void:
	if _ui_fill or _custom_which == "":
		return
	_UI.set_custom(_custom_which, color)
	_paint()


# ---- Closing and keys ----

func _guard_host() -> void:
	var host := get_parent()
	if host != null and host.has_method("_swallow_click"):
		host.call("_swallow_click")


func _request_close() -> void:
	if not _popup or _closing:
		return
	_closing = true
	_close_left = 2
	var host := get_parent()
	if host != null and host.has_method("_swallow_click"):
		host.call("_swallow_click")
	set_process(true)


func _process(_delta: float) -> void:
	if not _closing:
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_close_left = 2
		return
	_close_left -= 1
	if _close_left > 0:
		return
	queue_free()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var pad_listen := _listen.begins_with("pad:")
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index <= MOUSE_BUTTON_MIDDLE and _listen != "" and not _on_a_bind(click.position):
		# A click anywhere else means never mind.
		_listen = ""
		_pad_armed = false
		_refresh_binds()
		_tell("Nothing was changed.")
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		var escape := key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE
		if _popup and _typing():
			if key.pressed and not key.echo and escape:
				get_viewport().gui_get_focus_owner().release_focus()
				get_viewport().set_input_as_handled()
			return
		if key.pressed and not key.echo and escape:
			if _listen != "":
				_listen = ""
				_pad_armed = false
				_refresh_binds()
				_tell("Nothing was changed.")
				get_viewport().set_input_as_handled()
			elif _popup:
				_request_close()
				get_viewport().set_input_as_handled()
			return
		if _listen.begins_with("pad:") and key.pressed and not key.echo and (key.keycode == KEY_BACKSPACE or key.physical_keycode == KEY_BACKSPACE or key.keycode == KEY_DELETE or key.physical_keycode == KEY_DELETE):
			_KEYS.clear_pad(_listen.substr(4))
			_listen = ""
			_pad_armed = false
			_refresh_binds()
			get_viewport().set_input_as_handled()
			return
		if pad_listen or _listen == "" or _listen == "clear-pad":
			if _popup and _listen == "":
				get_viewport().set_input_as_handled()
			return
		if not key.pressed or key.echo:
			return
		var code := key.physical_keycode
		if code == KEY_NONE:
			code = key.keycode
		get_viewport().set_input_as_handled()
		var took := _KEYS.key_owner(code, _listen)
		_KEYS.assign(_listen, code)
		if took != "":
			_tell("%s had that key, so the two swapped." % _KEYS.LABELS[_KEYS.ACTIONS.find(took)])
		else:
			_tell("%s is now %s." % [_KEYS.LABELS[_KEYS.ACTIONS.find(_listen)], _KEYS.label(_listen)])
		_listen = ""
		_refresh_binds()
		return
	if not pad_listen:
		return
	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if not button.pressed:
			_pad_armed = true
			get_viewport().set_input_as_handled()
			return
		if not _pad_armed:
			get_viewport().set_input_as_handled()
			return
		get_viewport().set_input_as_handled()
		_KEYS.assign_pad(_listen.substr(4), int(button.button_index))
		_listen = ""
		_pad_armed = false
		_refresh_binds()
		return
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if motion.axis != JOY_AXIS_TRIGGER_LEFT and motion.axis != JOY_AXIS_TRIGGER_RIGHT:
			return
		if motion.axis_value < 0.35:
			_pad_armed = true
			return
		if motion.axis_value < 0.65 or not _pad_armed:
			return
		get_viewport().set_input_as_handled()
		_KEYS.assign_pad(_listen.substr(4), _KEYS.pad_axis(motion.axis))
		_listen = ""
		_pad_armed = false
		_refresh_binds()


## The buttons that hold a key, and the one that empties a controller button.
func _on_a_bind(at: Vector2) -> bool:
	var spots: Array = _key_faces.values() + _pad_faces.values() + [_pad_clear]
	for spot: Variant in spots:
		if is_instance_valid(spot) and (spot as Control).is_visible_in_tree() and (spot as Control).get_global_rect().has_point(at):
			return true
	return false


func _pad_busy() -> bool:
	for id in Input.get_connected_joypads():
		for index in 21:
			if Input.is_joy_button_pressed(id, index as JoyButton):
				return true
		if Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT) > 0.4:
			return true
		if Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT) > 0.4:
			return true
	return false


func _typing() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit
