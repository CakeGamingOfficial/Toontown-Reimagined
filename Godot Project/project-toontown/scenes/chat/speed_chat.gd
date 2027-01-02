class_name SpeedChat
extends Control

## SpeedChat++. The purple list is still TTChatInputSpeedChat.
## Once Flippy has taught it, the corner becomes the chat log from the later
## game: tabs, a history, and a line where you type. Phrases and typed lines
## both come out of the toon in a speech bubble.

signal menu_opened
signal phrase_said(text: String)
## An emotion was picked. The Toon only does it, and says nothing.
signal emoted
const _FIRST_NOTE := 25
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")

const _BOX := preload("res://scenes/chat/toon_box.gd")
const _SAFE := preload("res://scenes/net/safe_file.gd")
const _UP := preload("res://assets/gui/speedchat/ChtBx_ChtBtn_UP.png")
const _DOWN := preload("res://assets/gui/speedchat/ChtBx_ChtBtn_DN.png")
const _HOVER := preload("res://assets/gui/speedchat/ChtBx_ChtBtn_RLVR.png")
const _SPEED_UP := preload("res://assets/gui/speedchat/SpdCht_Btn_UP.png")
const _SPEED_DOWN := preload("res://assets/gui/speedchat/SpdCht_Btn_DN.png")
const _SPEED_HOVER := preload("res://assets/gui/speedchat/SpdCht_Btn_RLVR.png")
const _ARROW := preload("res://assets/gui/speedchat/chatArrow.png")
const _EMOTE := preload("res://assets/gui/speedchat/emotionIcon.png")
const _MENU := "res://assets/gui/speedchat/menu.json"
const _ChatSettings := preload("res://scenes/shticker/chat_settings.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _NEWS_OVER := preload("res://scenes/gui/news_over.gd")
const _BULLETIN := preload("res://scenes/gui/toon_bulletin.gd")
const _Style := preload("res://scenes/chat/speed_chat_style.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _PLACES := preload("res://scenes/chat/speed_chat_places.gd")
const _CLICK := "res://assets/gui/speedchat/GUI_quicktalker.mp3"
var _FRAME := Color(220.0 / 255.0, 195.0 / 255.0, 229.0 / 255.0, 0.95)
var _HOVER_ROW := Color(0.53, 0.9, 0.53, 0.95)
var _ARROW_TINT := Color(0.5, 0.5, 1.0)
var _EMOTE_TINT := Color(0.2, 0.72, 0.32)
const _POP_AT := Vector2(-0.3, -0.1)
const _HOME_SCALE := 1.179
const _POP_SCALE := 2.0
const _UI_SETTINGS := preload("res://scenes/shticker/ui_settings.gd")
const _BTN := 0.15
## SpeedChat+ (white and blue) sits in the corner. SpeedChat (green) is beside it.
const _CORNER_PAD := 12.0
const _BUTTON_GAP := 8.0
## The phrase list sits under the whole chat window, not against its bottom edge.
const _MENU_GAP := 20.0
const _REOPEN_PAD := 4.0
## The chat window, the phrase menus, the gear settings, and the alert line
## were sized on a window 974 pixels tall. Each is scaled as a whole with the
## window height, the way the SpeedChat buttons already are.
const _REF_HEIGHT := 974.0
const _SAY_LIMIT := 120
const _GUILD := preload("res://scenes/guilds/guild_book.gd")
const _HELP := "Welcome to SpeedChat++. Main shows the channels left on in the gear menu. Each other tab is one channel."
const _TAB_MAIN := 0
const _TAB_SYSTEM := 1
const _TAB_WHISPERS := 2
const _TAB_NPC := 3
const _TAB_GROUPS := 4
const _TAB_GUILD := 5
const _TAB_CONSOLE := 6
const _TAB_BATTLE := 7
const _TAB_NAMES: PackedStringArray = ["Main", "System", "Whispers", "NPC", "Groups", "Guild", "Console", "Battle"]
## A long fight does not push the talk out of the log.
const _BATTLE_LINES := 90
const _CREAM := Color(1.0, 0.97, 0.86, 0.98)
const _SKY := Color(1.0, 0.9, 0.5)
const _SKY_LOW := Color(1.0, 0.74, 0.3)
const _ORANGE := Color(0.9, 0.48, 0.1, 1.0)
const _INK := Color(0.22, 0.12, 0.06, 1.0)
const _RED := Color(0.86, 0.18, 0.14, 1.0)

var _tasks: ToonTasks
var _items: Array = []
var _speed_btn: TextureButton
var _chat_btn: TextureButton
var _reopen_btn: TextureButton
var _pin: Button
var _blocker: ColorRect
var _panel: PanelContainer
var _subs: Array[Control] = []
var _open_subs: Array[Control] = []
var phrase_is_speedchat := true
var said_trick := -1
var _click: AudioStreamPlayer
var _shown := false
var _chat_live := false
var _flying := false
var _plus_ready := false
var _pinned := false
## -2 hides the menu. -1 is the courtroom list. Zero and up adds the bonus-weight line.
var _cj_bonus := -2
var _ceo_menu := false
var _cfo_menu := false
const _CJ_LINES: PackedStringArray = [
	"You need to hit the scale.",
	"I will hit the scale.",
	"I need help with the scale!",
	"You need to stun the Cogs.",
	"I will stun the Cogs.",
	"I need help with the Cogs!",
	"I need more evidence!",
	"I'm shooting for chairs in the top row.",
	"I'm shooting for chairs in the bottom row.",
	"Move out of the way! We can't hit the pan.",
	"I'll do Toon-Ups for us.",
]
const _CEO_LINES: PackedStringArray = [
	"You feed the Cogs on the left.",
	"I'll feed the Cogs on the left.",
	"You feed the Cogs on the right.",
	"I'll feed the Cogs on the right.",
	"You feed the Cogs in the front.",
	"I'll feed the Cogs in the front.",
	"You feed the Cogs in the back.",
	"I'll feed the Cogs in the back.",
	"I'll serve this table.",
	"Can you serve this table?",
	"Feed the same cog again.",
	"Hurry, your cog is hungry!",
	"You use the seltzer bottle.",
	"I'll use the seltzer bottle.",
	"You use the golf tee.",
	"I'll use the golf tee.",
	"Please save the snacks for sadder toons.",
	"Take the snacks before they fall.",
]
## The panel is rebuilt in every area. The log lives in this file so a scene
## change cannot throw it away with the old panel.
const _LOG_PATH := "user://chat_log.json"
const _KEEP_WAIT := 1.0
## Seconds until the log is saved. 0 when nothing new was said.
var _keep_in := 0.0
## Whose log that is. Another Toon may be picked before it is saved.
var _keep_key := ""

var _tab := 0
var _entries: Array[Dictionary] = []
var _channel_boxes := {}
var _restored := false
## A new play from the toon picker bumps this. Area changes keep the same number,
## so the log survives a tunnel and starts empty the next time you load in.
static var _generation := 0
static var _loaded_generation := -1
var _whisper_name := ""
var _whisper_slot := -1
var _whisper_av := 0
var _dock: PanelContainer
var _log: RichTextLabel
var _entry: LineEdit
var _phrase_slot: Control
var _tabs: Array[Button] = []
var _header: HBoxContainer
var _gear: Button
var _settings: PanelContainer
var _settings_open := false
var _alert_box: _BULLETIN
var _alert_last := ""
var _alert_at := 0
var _alert_queue: PackedStringArray = PackedStringArray()
var _alert_left := 0.0


func setup(tasks: ToonTasks) -> void:
	_tasks = tasks
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0
	_load_menu()
	_click = ToonAudio.effect_player()
	_click.name = "SpeedChatClick"
	var sound := load(_CLICK) as AudioStream
	if sound != null:
		_click.stream = sound
		_click.volume_db = linear_to_db(0.6)
	add_child(_click)
	_blocker = ColorRect.new()
	_blocker.color = Color(0, 0, 0, 0)
	_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Visible while the phrase list is open, unless it is pinned. It must not
	# take the click: a gag button under the cursor still has to receive it.
	_blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blocker.visible = false
	add_child(_blocker)
	_speed_btn = _make_button(_SPEED_UP, _SPEED_DOWN, _SPEED_HOVER)
	_speed_btn.tooltip_text = "SpeedChat"
	_speed_btn.pressed.connect(_press_speed)
	add_child(_speed_btn)
	_chat_btn = _make_button(_UP, _DOWN, _HOVER)
	_chat_btn.pressed.connect(_press_chat)
	add_child(_chat_btn)
	_reopen_btn = _make_button(_UP, _DOWN, _HOVER)
	_reopen_btn.tooltip_text = "SpeedChat++"
	_reopen_btn.pressed.connect(_press_reopen)
	_reopen_btn.visible = false
	add_child(_reopen_btn)
	_build_dock()
	_restore_log()
	_build_settings()
	_apply_unlock()
	_pull_whispers()
	var social := ToonSocial.live()
	if social != null and not social.heard.is_connected(_hear):
		social.heard.connect(_hear)
		social.emoted.connect(_see_emote)
		social.guild_heard.connect(_hear_guild)
	var dev := get_node_or_null("/root/DevConsole")
	if dev != null and dev.has_signal("changed") and not dev.is_connected("changed", _on_console):
		dev.connect("changed", _on_console)


func _enter_tree() -> void:
	add_to_group("speedchat")


func is_open() -> bool:
	return _blocker != null and _blocker.visible


func speed_center() -> Vector2:
	return speed_rect().get_center()


func speed_rect() -> Rect2:
	if _speed_btn == null or not is_instance_valid(_speed_btn):
		return Rect2()
	return _speed_btn.get_global_rect()


func entry_rect() -> Rect2:
	if _entry == null or not _entry.is_visible_in_tree():
		return speed_rect()
	return _entry.get_global_rect()


func set_chat_live(live: bool) -> void:
	_chat_live = live
	if live:
		_plus_ready = true
		_show_dock()
		if _chat_btn != null:
			_chat_btn.visible = false


func present_speed_button() -> void:
	_shown = true
	_flying = true
	_speed_btn.visible = true
	_speed_btn.modulate.a = 0.0
	_put(_speed_btn, _POP_AT.x, _POP_AT.y, _POP_SCALE)
	var fade := create_tween()
	fade.tween_method(_fade_speed, 0.0, 1.0, 0.5)
	await fade.finished
	await get_tree().create_timer(0.5).timeout
	var fly := create_tween()
	fly.set_trans(Tween.TRANS_SINE)
	fly.set_ease(Tween.EASE_IN_OUT)
	fly.tween_method(_fly_speed, 0.0, 1.0, 0.6)
	await fly.finished
	_flying = false
	_layout_buttons()


## Flippy hands over SpeedChat++. The green phrase button sits in the dock
## beside the line where you type, instead of the old pair of corner buttons.
func present_dock() -> void:
	_shown = true
	_chat_live = true
	_plus_ready = true
	_flying = true
	if _dock != null:
		_dock.modulate.a = 0.0
	_show_dock()
	_layout_dock()
	if _dock != null:
		var fade := create_tween()
		fade.tween_property(_dock, "modulate:a", 1.0, 0.45)
		await fade.finished
	_flying = false
	_layout_buttons()


func entry_center() -> Vector2:
	if _entry == null or not _entry.is_visible_in_tree():
		return speed_center()
	return _entry.get_global_rect().get_center()


func present_chat_button() -> void:
	_flying = true
	_chat_btn.visible = true
	_chat_btn.modulate.a = 0.0
	_put(_chat_btn, _POP_AT.x, _POP_AT.y, _POP_SCALE)
	var fade := create_tween()
	fade.tween_method(_fade_chat, 0.0, 1.0, 0.5)
	await fade.finished
	await get_tree().create_timer(0.5).timeout
	var fly := create_tween()
	fly.set_trans(Tween.TRANS_SINE)
	fly.set_ease(Tween.EASE_IN_OUT)
	fly.tween_method(_fly_chat, 0.0, 1.0, 0.6)
	await fly.finished
	_flying = false
	_layout_buttons()


func _process(delta: float) -> void:
	_poll_alerts(delta)
	if _keep_in > 0.0:
		_keep_in -= delta
		if _keep_in <= 0.0:
			_keep_in = -1.0
			_keep_log()
	if _panel != null and _PLACES.place_key(self) != _place_key:
		_open_menu()
	if _flying or _speed_btn == null:
		return
	_layout_buttons()
	for sub in _open_subs:
		if is_instance_valid(sub) and sub.visible:
			_fit(sub)


func _apply_unlock() -> void:
	var unlocked := _tasks != null and _tasks.met_flippy
	_shown = unlocked
	_chat_live = unlocked
	_plus_ready = unlocked
	_speed_btn.visible = unlocked
	_chat_btn.visible = unlocked and not _plus_ready
	if _plus_ready and _pinned:
		_show_dock()
	elif _plus_ready:
		_hide_dock()
	elif _dock != null:
		_dock.visible = false
	_layout_buttons()


func _tap() -> void:
	if _click == null or not is_instance_valid(_click) or _click.stream == null:
		return
	_click.play()


func _press_speed() -> void:
	_tap()
	if _plus_ready and (_dock == null or not _dock.visible):
		_show_dock()
		return
	if is_open():
		_close_menu()
		return
	_open_menu()


func _press_chat() -> void:
	if not _chat_live:
		return
	_close_menu()
	if _plus_ready:
		_focus_entry()
		return
	var host := get_parent().get_parent()
	if host != null and host.has_method("show_notice"):
		host.call("show_notice", "SpeedChat+ is where you type to other Toons.\nYou can try that later.")


func _open_menu() -> void:
	_apply_holiday_menus()
	_apply_boarding_menu()
	_apply_place_menus()
	_apply_cog_menu()
	_place_key = _PLACES.place_key(self)
	_close_menu()
	_blocker.visible = not _pinned
	var shown := _items.duplicate()
	_panel = _column(shown)
	_panel.scale = Vector2.ONE * _ui_k()
	add_child(_panel)
	_panel.z_index = 40
	_place_phrase_menu()
	menu_opened.emit()


func _close_menu() -> void:
	_open_subs.clear()
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null
	for sub in _subs:
		if is_instance_valid(sub):
			sub.queue_free()
	_subs.clear()
	if _blocker != null:
		_blocker.visible = false


func _column(items: Array) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _menu_box())
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	panel.add_child(rows)
	for entry in items:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = entry
		if String(item.get("dynamic", "")) == "tasks":
			_add_task_rows(rows)
			continue
		if item.has("items"):
			_add_holder(rows, item)
		elif item.has("text"):
			_add_phrase(rows, item)
	return panel


## The phrase lists, in the SpeedChat color picked on the options page.
func _menu_box() -> StyleBox:
	var face := Color(_FRAME, 1.0)
	return _BOX.make(face.lightened(0.7), face, _ARROW_TINT, 4.0, 15.0, Vector2(9.0, 9.0))


func _row_box() -> StyleBox:
	var face := Color(_HOVER_ROW, 1.0)
	return _BOX.make(face.lightened(0.45), face, _ARROW_TINT.darkened(0.1), 2.0, 13.0, Vector2(12.0, 3.0), false, true)


func _add_task_rows(rows: VBoxContainer) -> void:
	var lines := PackedStringArray()
	if _tasks != null:
		lines = _tasks.task_lines()
	if lines.is_empty():
		return
	var holder := {"title": "MY TASKS", "items": []}
	var nested: Array = []
	for line in lines:
		nested.append({"text": line, "say": line})
	holder["items"] = nested
	_add_holder(rows, holder)


func _add_holder(rows: VBoxContainer, item: Dictionary) -> void:
	var nested: Array = item.get("items", [])
	var button := _row(String(item.get("title", "")), true, -1)
	var submenu := _column(nested)
	submenu.visible = false
	submenu.z_index = 50
	button.set_meta("submenu", submenu)
	submenu.set_meta("parent_menu", rows.get_parent())
	button.mouse_entered.connect(_hover_holder.bind(button))
	rows.add_child(button)
	_subs.append(submenu)
	submenu.scale = Vector2.ONE * _ui_k()
	add_child(submenu)


func _add_phrase(rows: VBoxContainer, item: Dictionary) -> void:
	var emote := int(item.get("emote", -1))
	var button := _row(String(item.get("text", "")), false, emote)
	var spoken := String(item.get("say", item.get("text", "")))
	button.pressed.connect(_choose.bind(spoken, int(item.get("trick", -1)), emote))
	button.mouse_entered.connect(_hover_line.bind(button))
	rows.add_child(button)


func _row(text: String, holder: bool, emote: int) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var font := ToonGui.font()
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(0, 0, 0))
	button.add_theme_color_override("font_hover_color", Color(0, 0, 0))
	button.add_theme_color_override("font_pressed_color", Color(0, 0, 0))
	button.add_theme_color_override("font_focus_color", Color(0, 0, 0))
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color(0, 0, 0, 0)
	plain.content_margin_left = 12
	plain.content_margin_right = 22
	plain.content_margin_top = 3
	plain.content_margin_bottom = 3
	var hot := _row_box()
	button.add_theme_stylebox_override("normal", plain)
	button.add_theme_stylebox_override("hover", hot)
	button.add_theme_stylebox_override("pressed", hot)
	button.add_theme_stylebox_override("focus", plain)
	var width := 80.0
	if font != null:
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 36.0
	button.custom_minimum_size = Vector2(maxf(width, 130.0), 27.0)
	if holder:
		var arrow := TextureRect.new()
		arrow.texture = _ARROW
		arrow.modulate = _ARROW_TINT
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		arrow.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		arrow.offset_left = -21
		arrow.offset_right = -6
		arrow.offset_top = -8
		arrow.offset_bottom = 8
		button.add_child(arrow)
	elif emote >= 0:
		var icon := TextureRect.new()
		icon.texture = _EMOTE
		icon.modulate = _EMOTE_TINT
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		icon.offset_left = -20
		icon.offset_right = -4
		icon.offset_top = -7
		icon.offset_bottom = 7
		button.add_child(icon)
	return button


func _hover_holder(button: Button) -> void:
	var parent_menu := button.get_parent().get_parent() as Control
	_keep_menu_chain(parent_menu)
	var submenu := button.get_meta("submenu") as Control
	if submenu == null:
		return
	submenu.visible = true
	submenu.scale = Vector2.ONE * _ui_k()
	submenu.z_index = 50 + _open_subs.size()
	submenu.global_position = button.global_position + Vector2((button.size.x - 8.0) * _ui_k(), 0.0)
	if not _open_subs.has(submenu):
		_open_subs.append(submenu)
	_fit(submenu)


func _hover_line(button: Button) -> void:
	_keep_menu_chain(button.get_parent().get_parent() as Control)


func _keep_menu_chain(menu: Control) -> void:
	var keep := {}
	var cursor := menu
	while cursor != null and is_instance_valid(cursor):
		keep[cursor.get_instance_id()] = true
		if not cursor.has_meta("parent_menu"):
			break
		cursor = cursor.get_meta("parent_menu") as Control
	var still: Array[Control] = []
	for sub in _open_subs:
		if not is_instance_valid(sub):
			continue
		if keep.has(sub.get_instance_id()):
			still.append(sub)
		else:
			sub.visible = false
	_open_subs = still


## The Toon says this line, for everyone near them. Unites are said with it.
func say_aloud(spoken: String) -> void:
	_remember(spoken)
	phrase_is_speedchat = true
	phrase_said.emit(spoken)
	_publish(spoken, true, -1)


func _choose(raw: String, trick: int = -1, emote: int = -1) -> void:
	if not _pinned:
		_close_menu()
	var spoken := _named(raw)
	said_trick = trick
	if _whisper_name != "":
		_send_whisper(spoken, true)
		return
	if _to_guild():
		_send_guild(spoken, true)
		return
	# Emotions and singing notes only move the Toon, and the log says so. "Hi!" and the like are
	# said as well.
	if emote >= 0 and (raw.begins_with("%s ") or emote >= _FIRST_NOTE):
		_play_emote(emote)
		_log_emote(_speaker_name(), emote, _speaker_color().to_html(false))
		var line := String(_CLOSET.EMOTE_LINES.get(emote, ""))
		if line != "":
			_remember(line)
			phrase_is_speedchat = true
			phrase_said.emit(line)
			_publish(line, true, emote)
		else:
			_publish(spoken, true, emote, true)
		emoted.emit()
		return
	_remember(spoken)
	phrase_is_speedchat = true
	phrase_said.emit(spoken)
	if emote >= 0:
		_play_emote(emote)
	_publish(spoken, true, emote)


func _named(raw: String) -> String:
	if not raw.contains("%s"):
		return raw
	var who := "Toon"
	var style := ToonRoster.selected_style()
	if style != null:
		who = style.display_name()
	return raw.replace("%s", who)


func _place_phrase_menu() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	_panel.scale = Vector2.ONE * _ui_k()
	if _dock != null and _dock.visible:
		var below := _dock.position.y + _dock.size.y * _dock.scale.y + _MENU_GAP * _ui_k()
		_panel.reset_size()
		var tall := _panel.size.y * _panel.scale.y
		if below + tall > get_viewport().get_visible_rect().size.y - 12.0 and _dock.position.y > tall:
			# The box was moved low, so the phrases open above it.
			below = _dock.position.y - tall - _MENU_GAP * _ui_k()
		_panel.position = Vector2(_dock.position.x, below)
		_fit(_panel, below)
	else:
		_panel.position = _aspect_point(-1.02, 0.78)
		_fit(_panel)


func _fit(panel: Control, floor_y: float = -1.0) -> void:
	if panel == null:
		return
	panel.reset_size()
	var view := get_viewport().get_visible_rect().size
	# The panel draws at its scale, so keep that drawn size on the screen.
	var shown := panel.size * panel.scale
	@warning_ignore("shadowed_global_identifier")
	var floor := 8.0 if floor_y < 0.0 else floor_y
	if panel.global_position.y + shown.y > view.y - 12.0:
		panel.global_position.y = maxf(floor, view.y - 12.0 - shown.y)
	if floor_y >= 0.0 and panel.global_position.y < floor_y:
		panel.global_position.y = floor_y
	if panel.global_position.x + shown.x > view.x - 8.0:
		panel.global_position.x = maxf(8.0, view.x - 8.0 - shown.x)


func _layout_buttons() -> void:
	if _flying:
		return
	if _plus_ready:
		if _chat_btn != null:
			_chat_btn.visible = false
		var dock_open := _dock != null and _dock.visible
		if _reopen_btn != null:
			_reopen_btn.visible = not dock_open
			if not dock_open:
				_apply_rect(_reopen_btn, _reopen_rect())
		if dock_open:
			_layout_dock()
			return
		if _speed_btn != null:
			_speed_btn.visible = false
		return
	if _chat_btn != null and _chat_btn.visible:
		_apply_rect(_chat_btn, _home_rect(false))
	if _speed_btn != null and _speed_btn.visible and _speed_btn.get_parent() == self:
		_apply_rect(_speed_btn, _home_rect(true))


func _fade_speed(alpha: float) -> void:
	_speed_btn.modulate.a = alpha


func _fade_chat(alpha: float) -> void:
	_chat_btn.modulate.a = alpha


func _fly_speed(t: float) -> void:
	_glide(_speed_btn, _aspect_rect(_POP_AT.x, _POP_AT.y, _POP_SCALE), _home_rect(true), t)


func _fly_chat(t: float) -> void:
	_glide(_chat_btn, _aspect_rect(_POP_AT.x, _POP_AT.y, _POP_SCALE), _home_rect(false), t)


func _reopen_rect() -> Rect2:
	var box := _button_box()
	var view := get_viewport().get_visible_rect().size
	return Rect2(_UI_SETTINGS.moved("chat", Vector2(_REOPEN_PAD, _REOPEN_PAD), Vector2(box, box), view), Vector2(box, box))


func _press_reopen() -> void:
	_tap()
	_show_dock()


func _home_rect(speedchat: bool) -> Rect2:
	var box := _button_box()
	var x := _CORNER_PAD
	if speedchat:
		x += box + _BUTTON_GAP
	var view := get_viewport().get_visible_rect().size
	var both := Vector2(box * 2.0 + _BUTTON_GAP, box)
	var corner := _UI_SETTINGS.moved("chat", Vector2(_CORNER_PAD, _CORNER_PAD), both, view)
	return Rect2(corner + Vector2(x - _CORNER_PAD, 0.0), Vector2(box, box))


func screen_rect() -> Rect2:
	if not is_visible_in_tree():
		return Rect2()
	if _dock != null and _dock.visible:
		return Rect2(_dock.global_position, _dock.size * _dock.scale)
	if _reopen_btn != null and _reopen_btn.visible:
		return _reopen_btn.get_global_rect()
	if _chat_btn != null and _chat_btn.visible:
		return _chat_btn.get_global_rect()
	return Rect2()


## How much the chat panels are scaled for this window: 1 at 974 pixels tall.
func _ui_k() -> float:
	if not is_inside_tree():
		return 1.0
	return clampf(get_viewport().get_visible_rect().size.y / _REF_HEIGHT, 0.4, 4.0) * _UI_SETTINGS.size_up()


func _button_box() -> float:
	return _BTN * get_viewport().get_visible_rect().size.y * 0.5 * _UI_SETTINGS.size_up()


func _glide(button: TextureButton, start: Rect2, home: Rect2, weight: float) -> void:
	button.position = start.position.lerp(home.position, weight)
	button.size = start.size.lerp(home.size, weight)


func _apply_rect(button: TextureButton, rect: Rect2) -> void:
	button.position = rect.position
	button.size = rect.size


@warning_ignore("shadowed_variable_base_class")
func _put(button: TextureButton, x: float, z: float, scale: float) -> void:
	_apply_rect(button, _aspect_rect(x, z, scale))


@warning_ignore("shadowed_variable_base_class")
func _aspect_rect(x: float, z: float, scale: float) -> Rect2:
	var view := get_viewport().get_visible_rect().size
	var unit := view.y * 0.5
	var box := _BTN * (scale / _HOME_SCALE) * unit
	var center := Vector2(view.x * 0.5 + x * unit, view.y * 0.5 - z * unit)
	return Rect2(center - Vector2(box, box) * 0.5, Vector2(box, box))


func _aspect_point(x: float, z: float) -> Vector2:
	var view := get_viewport().get_visible_rect().size
	var unit := view.y * 0.5
	return Vector2(view.x * 0.5 + x * unit, view.y * 0.5 - z * unit)


func _make_button(up: Texture2D, down: Texture2D, hover: Texture2D) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = up
	button.texture_pressed = down
	button.texture_hover = hover
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.visible = false
	button.z_index = 30
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


func _unhandled_input(event: InputEvent) -> void:
	if _phrase_hotkey(event):
		return
	if not _plus_ready or _flying or _entry == null:
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	var enter := key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.physical_keycode == KEY_ENTER
	if not enter or not _KEYS.spare(KEY_ENTER) or _entry.has_focus() or _typing_blocked():
		return
	_focus_entry()
	get_viewport().set_input_as_handled()


## Controls page. T opens and closes the phrase list. A closed SpeedChat++
## window comes up with that list, so the phrases sit under the chat.
func _phrase_hotkey(event: InputEvent) -> bool:
	if _flying or not _shown:
		return false
	if not _KEYS.event_is(event, "speedchat"):
		return false
	get_viewport().set_input_as_handled()
	if _panel != null and is_instance_valid(_panel):
		_close_menu()
	else:
		if _plus_ready:
			_show_dock()
		_open_menu()
	_tap()
	return true


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		# The phrase list used to catch every click on a full-screen plate.
		# Close it and let the same click land on a gag button.
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT and is_open() and not _pinned and not _pointer_on_chat():
			_close_menu()
		if _entry == null or not _entry.has_focus():
			return
		if click.pressed and _click_leaves_chat(click):
			_entry.release_focus()
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode != KEY_ESCAPE and key.physical_keycode != KEY_ESCAPE:
		return
	if _entry != null and _entry.has_focus():
		_entry.release_focus()
		get_viewport().set_input_as_handled()
		return
	if _settings_open:
		_set_settings_open(false)
		get_viewport().set_input_as_handled()
		return
	if is_open():
		_close_menu()
		get_viewport().set_input_as_handled()


## A click on the street, the book, or the laff meter leaves the line. Clicks
## on the log and the phrase list stay in the chat.
func _click_leaves_chat(click: InputEventMouseButton) -> bool:
	if click.button_index != MOUSE_BUTTON_LEFT and click.button_index != MOUSE_BUTTON_RIGHT and click.button_index != MOUSE_BUTTON_MIDDLE:
		return false
	return not _pointer_on_chat()


func _pointer_on_chat() -> bool:
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered == null:
		return false
	if _chat_owns(hovered, _dock) or _chat_owns(hovered, _settings) or _chat_owns(hovered, _panel):
		return true
	for sub in _subs:
		if _chat_owns(hovered, sub):
			return true
	return _chat_owns(hovered, _speed_btn) or _chat_owns(hovered, _chat_btn) or _chat_owns(hovered, _reopen_btn)


func _chat_owns(control: Control, root: Control) -> bool:
	if root == null or not is_instance_valid(root) or not root.visible:
		return false
	return control == root or root.is_ancestor_of(control)


func _build_dock() -> void:
	_dock = PanelContainer.new()
	_dock.name = "SpeedChatPlusPlus"
	_dock.visible = false
	_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_dock.z_index = 20
	_dock.tooltip_text = "SpeedChat++"
	_dock.add_theme_stylebox_override("panel", _BOX.make(_SKY, _SKY_LOW, _ORANGE, 5.0, 20.0, Vector2(11.0, 11.0)))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dock.add_child(column)
	column.add_child(_tab_row())
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_active = true
	_log.scroll_following = true
	_log.selection_enabled = true
	_log.fit_content = false
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.custom_minimum_size = Vector2(0, 80)
	_log.add_theme_font_override("normal_font", ToonGui.font())
	_log.add_theme_font_size_override("normal_font_size", 16)
	_log.add_theme_color_override("default_color", _INK)
	_log.add_theme_stylebox_override("normal", _BOX.make(Color(1.0, 1.0, 0.98), _CREAM, _ORANGE.darkened(0.1), 2.5, 12.0, Vector2(11.0, 6.0), false))
	column.add_child(_log)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	column.add_child(row)
	_phrase_slot = Control.new()
	_phrase_slot.custom_minimum_size = Vector2(36, 32)
	_phrase_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_phrase_slot)
	_entry = LineEdit.new()
	_entry.placeholder_text = "Press Enter to chat"
	_entry.max_length = _SAY_LIMIT
	_entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entry.custom_minimum_size = Vector2(80, 30)
	_entry.focus_entered.connect(_release_mouse)
	_entry.focus_exited.connect(_end_whisper)
	_entry.text_submitted.connect(_send_typed)
	_style_entry(_entry)
	row.add_child(_entry)
	var send := Button.new()
	send.text = ">"
	send.focus_mode = Control.FOCUS_NONE
	send.custom_minimum_size = Vector2(36, 30)
	send.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	send.pressed.connect(_send_from_button)
	_style_send(send)
	row.add_child(send)
	add_child(_dock)
	_refresh_log()


func _tab_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header = row
	for index in _TAB_NAMES.size():
		var tab := Button.new()
		tab.text = _TAB_NAMES[index]
		tab.focus_mode = Control.FOCUS_NONE
		tab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab.pressed.connect(_select_tab.bind(index))
		_style_tab(tab, index == _TAB_MAIN)
		_tabs.append(tab)
		row.add_child(tab)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_pin = Button.new()
	_pin.text = "Pin"
	_pin.focus_mode = Control.FOCUS_NONE
	_pin.custom_minimum_size = Vector2(36, 22)
	_pin.size_flags_horizontal = Control.SIZE_SHRINK_END
	_pin.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pin.tooltip_text = "Keep SpeedChat open while you play"
	_pin.pressed.connect(_toggle_pin)
	_style_pin()
	row.add_child(_pin)
	_gear = Button.new()
	_gear.icon = _gear_icon()
	_gear.expand_icon = true
	_gear.focus_mode = Control.FOCUS_NONE
	_gear.custom_minimum_size = Vector2(22, 22)
	_gear.size_flags_horizontal = Control.SIZE_SHRINK_END
	_gear.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_gear.tooltip_text = "SpeedChat++ settings"
	_gear.pressed.connect(_toggle_settings)
	_style_gear()
	row.add_child(_gear)
	var close := Button.new()
	close.text = "x"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(22, 22)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close.pressed.connect(_hide_dock)
	_style_close(close)
	row.add_child(close)
	return row


func _show_dock() -> void:
	if _dock == null:
		return
	_dock.visible = true
	if _reopen_btn != null:
		_reopen_btn.visible = false
	_dock_phrase_button()
	if not _flying:
		_layout_buttons()


func _hide_dock() -> void:
	_close_menu()
	_set_settings_open(false)
	if _dock != null:
		_dock.visible = false
	if _entry != null:
		_entry.release_focus()
	_undock_phrase_button()
	if _plus_ready and _speed_btn != null:
		_speed_btn.visible = false
	if _reopen_btn != null and _plus_ready:
		_reopen_btn.visible = true
	if not _flying:
		_layout_buttons()


func _toggle_pin() -> void:
	_pinned = not _pinned
	_style_pin()
	_keep_log()
	if _panel == null:
		return
	if _blocker != null:
		_blocker.visible = not _pinned


func _dock_phrase_button() -> void:
	if _phrase_slot == null or _speed_btn == null:
		return
	if _speed_btn.get_parent() != _phrase_slot:
		_speed_btn.reparent(_phrase_slot)
	_speed_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speed_btn.offset_left = 0
	_speed_btn.offset_top = 0
	_speed_btn.offset_right = 0
	_speed_btn.offset_bottom = 0
	_speed_btn.custom_minimum_size = Vector2(32, 32)
	_speed_btn.visible = true


func _undock_phrase_button() -> void:
	if _speed_btn == null or _speed_btn.get_parent() == self:
		return
	_speed_btn.reparent(self)
	_speed_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)


func _layout_dock() -> void:
	if _dock == null:
		return
	var view := get_viewport().get_visible_rect().size
	var header_w := 520.0
	if _header != null:
		header_w = maxf(_header.get_combined_minimum_size().x, header_w)
	var chrome := 16.0
	var frame := _dock.get_theme_stylebox("panel")
	if frame != null:
		chrome = frame.get_minimum_size().x
	_fit_words()
	# Wide enough for every tab, Pin, the gear, and Close, with no scroller.
	var width := header_w + chrome + 4.0
	var k := _ui_k()
	# The height rule is in drawn pixels. The dock's own size is before its scale.
	var height := clampf(view.y * 0.32 / k, 200.0, 300.0)
	if _UI_SETTINGS.handheld_on():
		# The words are bigger, so the box shows fewer lines and leaves the game in view.
		height = clampf(view.y * 0.25 / k, 140.0, 300.0)
	_dock.scale = Vector2.ONE * k
	_dock.size = Vector2(width, height)
	_dock.position = _UI_SETTINGS.moved("chat", Vector2(12, 12) * k, _dock.size * k, view)
	_dock.custom_minimum_size = _dock.size
	_place_phrase_menu()
	_place_settings()


func _select_tab(index: int) -> void:
	_tab = index
	for tab_index in _tabs.size():
		_style_tab(_tabs[tab_index], tab_index == _tab)
	_hint()
	_refresh_log()


func _focus_entry() -> void:
	if _entry == null:
		return
	_show_dock()
	_release_mouse()
	_entry.grab_focus()
	_entry.caret_column = _entry.text.length()


func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _send_from_button() -> void:
	if _entry == null:
		return
	_send_typed(_entry.text)


func _send_typed(text: String) -> void:
	var spoken := text.replace("\n", " ").replace("\r", " ").strip_edges()
	if spoken == "":
		if _entry != null:
			_entry.text = ""
		return
	if spoken.length() > _SAY_LIMIT:
		spoken = spoken.substr(0, _SAY_LIMIT)
	if _entry != null:
		_entry.text = ""
	if MagicWords.looks_like(spoken):
		var scene := get_tree().current_scene
		_log_magic(MagicWords.invoke(scene, spoken))
		_tap()
		return
	if _whisper_name != "":
		_send_whisper(spoken, false)
		return
	if _to_guild():
		_send_guild(spoken, false)
		return
	_remember(spoken)
	phrase_is_speedchat = false
	phrase_said.emit(spoken)
	_publish(spoken, false, -1)
	_tap()


func _remember(spoken: String) -> void:
	var color := _speaker_color().to_html(false)
	var line := "[color=#7a5a3a]%s[/color] [color=#%s]%s[/color]: %s" % [_clock(), color, _bb(_speaker_name()), _bb(spoken)]
	_append("player", line, _TAB_MAIN)


func _see_emote(from_name: String, emote: int) -> void:
	_log_emote(from_name, emote, "3a5f9a")


func _log_emote(who: String, emote: int, ink: String) -> void:
	var words: String = _CLOSET.emote_words(who, emote)
	_append("player", "[color=#7a5a3a]%s[/color] [color=#%s]%s[/color]" % [_clock(), ink, _bb(words)], _TAB_MAIN)


func _log_magic(reply: String) -> void:
	var line := "[color=#7a5a3a]%s[/color] [color=#6a3d8a]Magic:[/color] %s" % [_clock(), _bb(reply)]
	_append("magic", line, _TAB_MAIN)


func ready_to_type() -> bool:
	return _plus_ready and _entry != null


## ChatManager.whisperTo. The line reads "To Flippy" until the box loses focus.
func whisper_to(friend_name: String, slot: int, av: int = 0) -> void:
	_whisper_name = friend_name
	_whisper_slot = slot
	_whisper_av = av
	if not ready_to_type():
		return
	_show_dock()
	_entry.placeholder_text = "To %s" % friend_name
	_entry.grab_focus()
	_entry.caret_column = _entry.text.length()


func _end_whisper() -> void:
	if _whisper_name == "":
		return
	_whisper_name = ""
	_whisper_slot = -1
	_whisper_av = 0
	_hint()


## What the empty typing line says: who will hear it.
func _hint() -> void:
	if _entry != null and _whisper_name == "":
		_entry.placeholder_text = "To %s" % _GUILD.called() if _tab == _TAB_GUILD and _GUILD.called() != "" else "Press Enter to chat"


## Everything said while the Guild tab is open goes to the guild, wherever they are.
func _to_guild() -> bool:
	return _tab == _TAB_GUILD and _dock != null and _dock.visible and _GUILD.called() != ""


## The Guild page's Chat button.
func guild_chat() -> void:
	_show_dock()
	_select_tab(_TAB_GUILD)
	_entry.grab_focus()


func _send_guild(spoken: String, speedchat: bool) -> void:
	_GUILD.send("say", {"text": spoken, "speedchat": speedchat})
	_log_guild(_speaker_name(), spoken, _speaker_color().to_html(false))
	_tap()


## A guildmate never pulls the box onto the Guild tab. The next thing typed would go there.
func _hear_guild(from_name: String, text: String) -> void:
	_log_guild(from_name, text, "6a3fb5")


func _log_guild(who: String, text: String, ink: String) -> void:
	_append("guild", "[color=#7a5a3a]%s[/color] [color=#6a3fb5][lb]Guild[rb][/color] [color=#%s]%s[/color]: %s" % [_clock(), ink, _bb(who), _bb(text)], -1)


func _send_whisper(spoken: String, speedchat: bool) -> void:
	if _whisper_av > 0 and ToonNet.networked():
		var social := ToonSocial.live()
		if social != null:
			social.whisper(_whisper_av, spoken, speedchat)
	else:
		FriendsBook.leave_whisper(_whisper_slot, _speaker_name(), spoken)
	_log_whisper("To %s:" % _whisper_name, spoken)
	_tap()


func _publish(spoken: String, speedchat: bool, emote: int = -1, silent := false) -> void:
	(load("res://scenes/achievements/achievements.gd") as GDScript).call("note", "said")
	var social := ToonSocial.live()
	if social != null:
		social.say(spoken, speedchat, emote, silent)


func _play_emote(index: int) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var actor := _local_actor(tree.root)
	if actor != null and actor.has_method("play_emote"):
		actor.call("play_emote", index)


func _local_actor(node: Node) -> Node:
	if node is ToonActor and int(node.get_meta("av", 0)) == ToonRoster.avatar_id():
		return node
	for child in node.get_children():
		var found := _local_actor(child)
		if found != null:
			return found
	return null


func _hear(from_name: String, text: String, whisper: bool) -> void:
	if whisper:
		_log_whisper("%s whispers:" % from_name, text)
		return
	var line := "[color=#7a5a3a]%s[/color] [color=#3a5f9a]%s[/color]: %s" % [_clock(), _bb(from_name), _bb(text)]
	_append("player", line, _TAB_MAIN)


func _pull_whispers() -> void:
	var waiting := FriendsBook.take_incoming()
	if not waiting.is_empty() and ToonSocial.live() != null:
		ToonSocial.live().chime(ToonSocial.WHISPER_SOUND)
	for item in waiting:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var note: Dictionary = item
		var body := String(note.get("text", "")).strip_edges()
		if body == "":
			continue
		_log_whisper("%s whispers:" % String(note.get("from", "Toon")), body)


func _log_whisper(who: String, text: String) -> void:
	var line := "[color=#7a5a3a]%s[/color] [color=#3a5f9a]%s[/color] %s" % [_clock(), _bb(who), _bb(text)]
	_append("whisper", line, _TAB_WHISPERS)


func _log_key() -> String:
	return _ChatSettings.current_key()


## Pick a Toon calls this before Play. The next area starts with an empty log.
static func begin_session() -> void:
	_generation += 1


func _restore_log() -> void:
	var record := _stored_record()
	_pinned = bool(record.get("pinned", false))
	_ChatSettings.bind(_log_key())
	var fresh := _generation != _loaded_generation
	_loaded_generation = _generation
	_entries.clear()
	_tab = _TAB_MAIN
	if not fresh:
		_entries = _entries_from(record.get("entries", []))
		_tab = clampi(int(record.get("tab", _TAB_MAIN)), 0, _TAB_NAMES.size() - 1)
	_restored = true
	for tab_index in _tabs.size():
		_style_tab(_tabs[tab_index], tab_index == _tab)
	_style_pin()
	_refresh_log()


func _exit_tree() -> void:
	_hand_back_notices()
	if _keep_in > 0.0:
		_keep_log()


func _keep_log() -> void:
	var key := _keep_key if _keep_in != 0.0 else _log_key()
	_keep_in = 0.0
	# The dock paints once while this panel is still empty. Saving then would
	# replace the log the previous area just stored.
	if not _restored:
		return
	var saved := _ChatSettings.logs()
	saved[key] = {
		"entries": _entries_of(),
		"tab": _tab,
		"pinned": _pinned,
		"channels": _ChatSettings.channels(),
	}
	_write_logs(saved)


func _stored_record() -> Dictionary:
	var found: Variant = _ChatSettings.logs().get(_log_key(), {})
	if typeof(found) != TYPE_DICTIONARY:
		return {}
	return found


func _write_logs(saved: Dictionary) -> void:
	_SAFE.write_soon(_LOG_PATH, JSON.stringify(saved))


func _on_console() -> void:
	if _log == null:
		return
	if _tab == _TAB_CONSOLE or (_tab == _TAB_MAIN and _wants("console")):
		_refresh_log()


func _show_console() -> void:
	if _log == null:
		return
	var dev := get_node_or_null("/root/DevConsole")
	if dev == null or not dev.has_method("transcript"):
		_log.text = "[color=#8a7058]Console is not running.[/color]"
		return
	_log.text = str(dev.call("transcript"))


func _refresh_log() -> void:
	# A battle writes several lines at once. They are saved together a moment later.
	if _restored and _keep_in == 0.0:
		_keep_in = _KEEP_WAIT
		_keep_key = _log_key()
	if _tab == _TAB_CONSOLE:
		_show_console()
		return
	if _log == null:
		return
	var channel := _tab_channel(_tab)
	var body := ""
	if _tab == _TAB_MAIN:
		body = "[color=#8a7058]%s[/color]" % _bb(_HELP)
	var count := 0
	for item in _entries:
		var row: Dictionary = item
		var kind := String(row.get("channel", ""))
		if _tab == _TAB_MAIN:
			if not _wants(kind):
				continue
		elif kind != channel:
			continue
		if body != "":
			body += "\n"
		body += String(row.get("text", ""))
		count += 1
	if _tab == _TAB_MAIN and _wants("console"):
		var dev := get_node_or_null("/root/DevConsole")
		if dev != null and dev.has_method("transcript"):
			var extra := str(dev.call("transcript"))
			if extra != "":
				if body != "":
					body += "\n"
				body += extra
				count += 1
	if count == 0:
		_log.text = "[color=#8a7058]%s[/color]" % _empty_line(_tab)
		return
	_log.text = body


func _clock() -> String:
	var now: Dictionary = ToonNet.clock()
	var hour := int(now.get("hour", 0))
	var minute := int(now.get("minute", 0))
	var shown := hour % 12
	if shown == 0:
		shown = 12
	return "%d:%02d" % [shown, minute]


func _speaker_name() -> String:
	var style := ToonRoster.selected_style()
	if style == null:
		return "Toon"
	return style.display_name()


func _speaker_color() -> Color:
	var style := ToonRoster.selected_style()
	var color := Color(0.12, 0.35, 0.75)
	if style != null:
		color = style.painted_color("head")
	if color.get_luminance() > 0.72:
		color = color.darkened(0.4)
	return color


func _bb(text: String) -> String:
	return text.replace("[", "[lb]")


func _typing_blocked() -> bool:
	if is_open():
		return true
	@warning_ignore("shadowed_variable_base_class")
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null and owner != _entry:
		return true
	var layer := get_parent()
	if layer == null:
		return false
	if layer.get_node_or_null("BankGui") != null:
		return true
	return false


func _style_entry(entry: LineEdit) -> void:
	var box := _cream_box(8)
	entry.add_theme_stylebox_override("normal", box)
	entry.add_theme_stylebox_override("focus", box)
	entry.add_theme_stylebox_override("read_only", box)
	entry.add_theme_font_override("font", ToonGui.font())
	entry.add_theme_font_size_override("font_size", 16)
	entry.add_theme_color_override("font_color", _INK)
	entry.add_theme_color_override("font_placeholder_color", Color(0.55, 0.45, 0.32))
	entry.add_theme_color_override("caret_color", _INK)


## Follows the Text Size option.
func _fit_words() -> void:
	var px := roundi(16.0 * _UI_SETTINGS.words_up())
	if _log == null or _log.get_theme_font_size("normal_font_size") == px:
		return
	_log.add_theme_font_size_override("normal_font_size", px)
	_entry.add_theme_font_size_override("font_size", px)
	_entry.custom_minimum_size.y = 14.0 + px


func _style_send(button: Button) -> void:
	_BOX.dress(button, Color(0.25, 0.75, 0.25), Color.WHITE, 20, Vector2(8.0, 1.0), 15.0)


func _style_pin() -> void:
	if _pin == null:
		return
	_BOX.dress(_pin, Color(0.25, 0.75, 0.25) if _pinned else Color(1.0, 0.86, 0.3), Color.WHITE if _pinned else _INK, 13, Vector2(7.0, 2.0), 11.0)


func _style_close(button: Button) -> void:
	_BOX.dress(button, _RED, Color.WHITE, 14, Vector2(3.0, 1.0), 11.0)


func _style_tab(button: Button, selected: bool) -> void:
	_BOX.dress(button, _ORANGE if selected else Color(1.0, 0.95, 0.78), Color.WHITE if selected else _INK, 14, Vector2(5.5, 2.0), 11.0)


func _cream_box(radius: int) -> StyleBox:
	return _BOX.make(Color(0.95, 0.95, 0.9), Color.WHITE, _ORANGE.darkened(0.1), 2.5, radius + 5.0, Vector2(12.0, 2.0), false)


func _append(channel: String, text: String, tab: int) -> void:
	_entries.append({"channel": channel, "text": text})
	while _entries.size() > 200:
		_entries.pop_front()
	if channel == "battle":
		var fought := _entries.filter(func(row: Dictionary) -> bool: return String(row.get("channel", "")) == "battle")
		if fought.size() > _BATTLE_LINES:
			_entries.erase(fought[0])
	if tab >= 0 and _tab != tab:
		_select_tab(tab)
		return
	_refresh_log()


func alert(text: String) -> void:
	_queue_alert(text)


## Holiday and invasion changes. The line stays in the System tab, and a
## Toon HQ box shows it without pulling the chat onto that tab.
func _poll_alerts(delta: float) -> void:
	if not _restored:
		return
	for line in _HOLIDAYS.take_alerts():
		_queue_alert(String(line))
	for line: String in _NEWS_OVER.take_told():
		_append("system", "[color=#7a5a3a]%s[/color] %s" % [_clock(), _bb(line)], -1)
	if not ToonLoading.busy() and not _NEWS_OVER.showing():
		for line: String in ToonSocial.take_notices():
			_from_server.append(line.replace("\n", " ").strip_edges())
			_queue_alert(line, true)
	if _alert_box == null or not _alert_box.visible:
		return
	_alert_left -= delta
	_place_alert()
	if _alert_left > 0.0:
		return
	_present_alert()


## A message from the server that a loading screen cut short comes up again in the next place.
var _from_server: PackedStringArray = []


func _hand_back_notices() -> void:
	if _alert_box != null and _alert_box.visible and _from_server.has(_alert_last) and Time.get_ticks_msec() - _alert_at < 2500:
		ToonSocial.hold_notice(_alert_last)
	for line: String in _alert_queue:
		if _from_server.has(line):
			ToonSocial.hold_notice(line)


## The server may say the same thing again on purpose.
func _queue_alert(text: String, again := false) -> void:
	var clean := text.replace("\n", " ").strip_edges()
	if clean == "" or (_alert_queue.has(clean) and not again):
		return
	# A holiday and its first firework show can both say the same thing at once.
	if not again and clean == _alert_last and Time.get_ticks_msec() - _alert_at < 20000:
		return
	var line := "[color=#7a5a3a]%s[/color] %s" % [_clock(), _bb(clean)]
	_append("system", line, -1)
	_alert_queue.append(clean)
	if _alert_box == null or not _alert_box.visible:
		_present_alert()


func _present_alert() -> void:
	if _alert_queue.is_empty():
		if _alert_box != null:
			_alert_box.put_away()
			_alert_left = 1.0
		return
	_alert_last = _alert_queue[0]
	_alert_at = Time.get_ticks_msec()
	_alert_queue.remove_at(0)
	if _alert_box == null:
		_alert_box = _BULLETIN.new()
		add_child(_alert_box)
	_alert_box.show_news(_alert_last)
	_alert_left = _BULLETIN.seconds(_alert_last, not _alert_queue.is_empty())
	_place_alert()


func _place_alert() -> void:
	if _alert_box == null or not _alert_box.visible:
		return
	var view := size
	if view.x < 32.0:
		view = get_viewport_rect().size
	_alert_box.seat(view, _ui_k())


## Boarding groups, guilds, and system notices can drop a line in later.
func post(channel: String, text: String) -> void:
	var clean := text.replace("\n", " ").strip_edges()
	if clean == "":
		return
	var line := "[color=#7a5a3a]%s[/color] %s" % [_clock(), _bb(clean)]
	_append(channel, line, _tab_index(channel))


## A line the local toon spoke, in the same shape as a typed chat line.
## The log stays on whatever tab is open. The Player channel still receives it.
func log_player_line(text: String) -> void:
	var clean := text.replace("\n", " ").strip_edges()
	if clean == "":
		return
	var color := _speaker_color().to_html(false)
	var line := "[color=#7a5a3a]%s[/color] [color=#%s]%s[/color]: %s" % [_clock(), color, _bb(_speaker_name()), _bb(clean)]
	_append("player", line, -1)


## What game_notice.gd puts on the screen. The log stays on the tab that is open.
func log_game_line(text: String) -> void:
	_append("system", "[color=#7a5a3a]%s[/color] [color=#1a5fc4][lb]Game[rb][/color] %s" % [_clock(), _bb(text.replace("\n", " "))], -1)


## NPC speech, including joke doors. Channel "npc" is the NPCs filter and the NPC tab.
func log_npc_line(speaker: String, text: String, ink: Color = Color(0.25, 0.28, 0.75)) -> void:
	var clean := text.replace("\n", " ").strip_edges()
	if clean == "" or speaker == "":
		return
	var line := "[color=#7a5a3a]%s[/color] [color=#%s]%s[/color]: %s" % [_clock(), ink.to_html(false), _bb(speaker), _bb(clean)]
	_append("npc", line, -1)


## street_fight.gd tells the round as it plays.
func log_battle_line(text: String, ink: Color) -> void:
	_append("battle", "[color=#7a5a3a]%s[/color] [color=#%s]%s[/color]" % [_clock(), ink.to_html(false), _bb(text)], -1)


func _tab_index(channel: String) -> int:
	match channel:
		"system":
			return _TAB_SYSTEM
		"whisper":
			return _TAB_WHISPERS
		"npc":
			return _TAB_NPC
		"group":
			return _TAB_GROUPS
		"guild":
			return _TAB_GUILD
		"battle":
			return _TAB_BATTLE
		"player", "cog", "magic":
			return _TAB_MAIN
		_:
			return -1


func _tab_channel(tab: int) -> String:
	match tab:
		_TAB_SYSTEM:
			return "system"
		_TAB_WHISPERS:
			return "whisper"
		_TAB_NPC:
			return "npc"
		_TAB_GROUPS:
			return "group"
		_TAB_GUILD:
			return "guild"
		_TAB_BATTLE:
			return "battle"
		_:
			return ""


func _empty_line(tab: int) -> String:
	match tab:
		_TAB_SYSTEM:
			return "No system alerts yet."
		_TAB_WHISPERS:
			return "No whispers yet."
		_TAB_NPC:
			return "No NPC chat yet."
		_TAB_GROUPS:
			return "No group chat yet."
		_TAB_GUILD:
			return "No guild chat yet."
		_TAB_BATTLE:
			return "No battles yet. Each round is written down here."
		_:
			return "No chat yet."


func _wants(channel: String) -> bool:
	return _ChatSettings.enabled(channel)


func _entries_of() -> Array:
	var copy: Array = []
	for item in _entries:
		copy.append(item)
	return copy


func _entries_from(value: Variant) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if value is Array:
		for item in value:
			if item is Dictionary:
				lines.append(item)
	return lines


func _toggle_settings() -> void:
	_set_settings_open(not _settings_open)


func _set_settings_open(open: bool) -> void:
	_settings_open = open
	if _settings != null:
		_settings.visible = open
	_style_gear()
	if open:
		_place_settings()


func _build_settings() -> void:
	_settings = PanelContainer.new()
	_settings.name = "SpeedChatSettings"
	_settings.visible = false
	_settings.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings.z_index = 21
	_settings.add_theme_stylebox_override("panel", _BOX.make(Color.WHITE, _CREAM, _ORANGE, 5.0, 20.0, Vector2(15.0, 12.0)))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_settings.add_child(column)
	var title := Label.new()
	title.text = "Main"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(title, _INK, 18, Color(0, 0, 0, 0), 0)
	column.add_child(title)
	var hint := Label.new()
	hint.text = "Channels shown in the Main tab."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(240, 0)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(hint, Color(0.35, 0.24, 0.14), 13, Color(0, 0, 0, 0), 0)
	column.add_child(hint)
	for row in _ChatSettings.rows():
		var id := String(row.get("id", ""))
		var box := CheckBox.new()
		box.text = String(row.get("label", id))
		box.focus_mode = Control.FOCUS_NONE
		box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		box.add_theme_font_override("font", ToonGui.font())
		box.add_theme_font_size_override("font_size", 14)
		box.add_theme_color_override("font_color", _INK)
		box.add_theme_color_override("font_hover_color", _INK)
		box.add_theme_color_override("font_pressed_color", _INK)
		box.set_pressed_no_signal(_ChatSettings.enabled(id))
		box.toggled.connect(_set_channel.bind(id))
		column.add_child(box)
		_channel_boxes[id] = box
	add_child(_settings)
	_ChatSettings.watch(_on_chat_settings)
	_apply_menu_colors()



func _apply_menu_colors() -> void:
	var fill := _Style.frame(_ChatSettings.speed_color())
	fill.a = 0.95
	_FRAME = fill
	_HOVER_ROW = _Style.rollover(_ChatSettings.speed_color())
	_ARROW_TINT = _Style.arrow(_ChatSettings.speed_color())
	_EMOTE_TINT = _Style.emote(_ChatSettings.speed_color())
	_tint_menu(_panel)
	for sub in _subs:
		_tint_menu(sub)


func _tint_menu(panel: Control) -> void:
	if panel == null or not is_instance_valid(panel):
		return
	panel.add_theme_stylebox_override("panel", _menu_box())
	if panel.get_child_count() == 0:
		return
	var rows := panel.get_child(0)
	for node in rows.get_children():
		if not (node is Button):
			continue
		var button := node as Button
		button.add_theme_stylebox_override("hover", _row_box())
		button.add_theme_stylebox_override("pressed", _row_box())
		for child in button.get_children():
			if not (child is TextureRect):
				continue
			var icon := child as TextureRect
			if icon.texture == _ARROW:
				icon.modulate = _ARROW_TINT
			elif icon.texture == _EMOTE:
				icon.modulate = _EMOTE_TINT

func _set_channel(on: bool, id: String) -> void:
	_ChatSettings.set_enabled(id, on)


func _on_chat_settings() -> void:
	for id in _channel_boxes.keys():
		var box := _channel_boxes[id] as CheckBox
		if box == null:
			continue
		box.set_pressed_no_signal(_ChatSettings.enabled(String(id)))
	if _restored and _tab == _TAB_MAIN:
		_refresh_log()
	_apply_menu_colors()


func _place_settings() -> void:
	if _settings == null or _dock == null or not _settings_open:
		return
	_settings.reset_size()
	var k := _ui_k()
	_settings.scale = Vector2.ONE * k
	var view := get_viewport().get_visible_rect().size
	var at := _dock.position + Vector2(_dock.size.x * _dock.scale.x + 8.0 * k, 0.0)
	if at.x + _settings.size.x * k > view.x - 8.0:
		at.x = maxf(8.0, view.x - 8.0 - _settings.size.x * k)
	at.y = clampf(at.y, 0.0, maxf(view.y - _settings.size.y * k, 0.0))
	_settings.position = at


func _gear_icon() -> Texture2D:
	@warning_ignore("shadowed_variable_base_class")
	var size := 22
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var center := Vector2(10.5, 10.5)
	var ink := Color(0.22, 0.12, 0.06, 1)
	for y in size:
		for x in size:
			var point := Vector2(float(x) + 0.5, float(y) + 0.5) - center
			var distance := point.length()
			var tooth := 0.62 + 0.38 * absf(sin(point.angle() * 4.0))
			if distance <= 9.0 * tooth and distance >= 3.1:
				image.set_pixel(x, y, ink)
	return ImageTexture.create_from_image(image)


func _style_gear() -> void:
	if _gear == null:
		return
	var box := _header_button(_settings_open)
	_gear.add_theme_stylebox_override("normal", box)
	_gear.add_theme_stylebox_override("hover", box)
	_gear.add_theme_stylebox_override("pressed", box)
	_gear.add_theme_stylebox_override("focus", box)
	_gear.add_theme_color_override("icon_normal_color", Color.WHITE if _settings_open else _INK)
	_gear.add_theme_color_override("icon_hover_color", Color.WHITE if _settings_open else _INK)
	_gear.add_theme_color_override("icon_pressed_color", Color.WHITE if _settings_open else _INK)


func _header_button(pressed: bool) -> StyleBox:
	return _BOX.button(_ORANGE if pressed else Color(1.0, 0.86, 0.3), Vector2(3.0, 2.0), 11.0)


func _load_menu() -> void:
	_items = []
	if not FileAccess.file_exists(_MENU):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_MENU))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var root: Dictionary = parsed
	var items: Variant = root.get("items", [])
	if typeof(items) == TYPE_ARRAY:
		_items = items as Array
	apply_catalog()


## Bought emotions and SpeedChat lines from Clarabelle.
func apply_catalog() -> void:
	var closet := load("res://scenes/catalog/catalog_closet.gd") as GDScript
	if closet == null:
		return
	var emotes: Array = closet.call("emote_rows")
	var phrases: Array = closet.call("phrase_rows")
	if not emotes.is_empty():
		var emotions: Dictionary = _items[0] if not _items.is_empty() and _items[0] is Dictionary else {}
		var lines: Array = emotions.get("items", [])
		for row in emotes:
			if row is not Dictionary or _has_emote(lines, int(row.get("emote", -1))):
				continue
			lines.append(row)
		if emotions.is_empty():
			_items.insert(0, {"title": "EMOTIONS", "items": lines})
		else:
			emotions["items"] = lines
			_items[0] = emotions
	if not phrases.is_empty():
		var placed := false
		for group in _items:
			if group is Dictionary and String(group.get("title", "")) == "MY PHRASES":
				group["items"] = phrases
				placed = true
				break
		if not placed:
			_items.append({"title": "MY PHRASES", "items": phrases})
	_apply_cj_menu()
	_apply_ceo_menu()


func set_cj_menu(bonus: int) -> void:
	if _cj_bonus == bonus:
		_apply_cj_menu()
		return
	_cj_bonus = bonus
	_apply_cj_menu()


func _apply_cj_menu() -> void:
	for index in range(_items.size() - 1, -1, -1):
		var group: Variant = _items[index]
		if group is Dictionary and String((group as Dictionary).get("title", "")) == "CHIEF JUSTICE":
			_items.remove_at(index)
	if _cj_bonus < -1:
		return
	var lines: Array = []
	for text in _CJ_LINES:
		lines.append({"text": text, "say": text})
	if _cj_bonus >= 0:
		var weight := mini(_cj_bonus, 11)
		var phrase := "I don't have any bonus weight." if weight == 0 else "I have a bonus weight of %d." % weight
		lines.append({"text": phrase, "say": phrase})
	var at := mini(2, _items.size())
	_items.insert(at, {"title": "CHIEF JUSTICE", "items": lines})


func set_ceo_menu(on: bool) -> void:
	_ceo_menu = on
	_apply_ceo_menu()


func set_cfo_menu(on: bool) -> void:
	_cfo_menu = on
	_apply_cfo_menu()


func _apply_cfo_menu() -> void:
	for index in range(_items.size() - 1, -1, -1):
		var group: Variant = _items[index]
		if group is Dictionary and String((group as Dictionary).get("title", "")) == "C.F.O.":
			_items.remove_at(index)
	if not _cfo_menu:
		return
	var rows: Array = [
		{"title": "CRANES", "items": _lines(_CFO_CRANES)},
		{"title": "GOONS", "items": _lines(_CFO_GOONS)},
	]
	rows.append_array(_lines(_CFO_TOP))
	var at := mini(2, _items.size())
	_items.insert(at, {"title": "C.F.O.", "items": rows})


func _apply_ceo_menu() -> void:
	for index in range(_items.size() - 1, -1, -1):
		var group: Variant = _items[index]
		if group is Dictionary and String((group as Dictionary).get("title", "")) == "C.E.O.":
			_items.remove_at(index)
	if not _ceo_menu:
		return
	var lines: Array = []
	for text in _CEO_LINES:
		lines.append({"text": text, "say": text})
	var at := mini(2, _items.size())
	_items.insert(at, {"title": "C.E.O.", "items": lines})


const _HOLIDAY_TITLES: Array[String] = [
	"HALLOWEEN", "WINTER", "APRIL TOONS'", "SILLY METER", "VICTORY PARTIES",
	"STORM SELLBOT", "SELLBOT INVASION", "FIELD OFFICES", "JELLYBEAN WEEK", "GREEN",
]
## What helps in each department's minigame.
const _OFFICE_TIPS := {
	"s": [
		"Clear the map by exploring the maze.",
		"Destroy the Cogs by hitting them with water balloons!",
		"Movers & Shakers take two balloons to destroy.",
		"Look out for falling objects!",
		"Watch out for the Cogs!",
		"Collect Jokes to get a Toon-up at the end!",
		"When the room shakes, a Mover & Shaker is nearby.",
		"Defeat all four Movers & Shakers to open the exit!",
		"The exit is open!",
		"It's the Boss!",
	],
	"m": [
		"Roll the giant coins at the Money Bags!",
		"I'll get a coin.",
		"Let's fill this Money Bags together!",
		"He's full! Push him into a coin slot!",
		"Jump over the stomps!",
		"Watch out for the Short Changes!",
		"Piggy banks give Laff!",
		"Collect Jokes to get a Toon-up at the end!",
		"The exit is open!",
		"It's the Boss!",
	],
	"l": [
		"Fly to the far end!",
		"Land on the lamps to rest.",
		"Fly into propellers to refuel!",
		"Red Tape keeps you safe for a while.",
		"Watch out for the Legal Eagles!",
		"Each feather can heal you once!",
		"Wait for me!",
		"Collect Jokes to get a Toon-up at the end!",
		"The exit is open!",
		"It's the Boss!",
	],
	"c": [
		"Grab a banana from a fruit bowl!",
		"Throw the peel at his feet!",
		"Watch out for the cheese wheels!",
		"Hide behind a wall!",
		"Run up the ramp!",
		"The Big Cheese slipped! Take the lift!",
		"Let's climb the Corporate Ladder!",
		"Collect Jokes to get a Toon-up at the end!",
		"The exit is open!",
		"It's the Boss!",
	],
	"p": [
		"Press all the red buttons!",
		"I'll get this button.",
		"Let's split up!",
		"A Rough Draft saw me!",
		"Hide behind a wall!",
		"Hop up the platforms to the buttons!",
		"Careful, it's slippery!",
		"Pink bubbles give Laff!",
		"Collect Jokes to get a Toon-up at the end!",
		"The exit is open!",
		"It's the Boss!",
	],
}
const _PLACE_TITLES: Array[String] = ["RACING", "GOLF", "FACTORY", "ELECTION", "PARTIES"]
const _CFO_CRANES: Array[String] = [
	"Please operate the crane.",
	"May I operate the crane?",
	"I need practice operating the crane.",
	"Pick up a disabled goon.",
	"Throw the goon at the CFO.",
	"Throw a safe now!",
	"Don't throw a safe now!",
	"A safe will knock off his helmet.",
	"A safe will become his new helmet.",
	"I can't reach any safes.",
	"I can't reach any goons.",
]
const _CFO_GOONS: Array[String] = [
	"Please disable the goons.",
	"I would rather disable goons.",
	"I need practice disabling goons.",
	"Please stay nearby.",
	"Keep moving.",
	"I need to keep moving.",
	"Look for someone who needs help.",
]
const _CFO_TOP: Array[String] = [
	"Please save the treasures.",
	"Take the treasures.",
	"I need treasures!",
	"Look out!",
	"Help!",
]
var _place_key := ""


func _apply_boarding_menu() -> void:
	for index in range(_items.size() - 1, -1, -1):
		var group: Variant = _items[index]
		if group is Dictionary:
			var title := String((group as Dictionary).get("title", ""))
			if title == "GROUP" or title == "BOARDING" or title == "SINGING":
				_items.remove_at(index)
	var lines := BoardingParty.phrases()
	if lines.is_empty():
		return
	var rows: Array = [
		{"title": "GROUP", "items": _lines(_phrase_list(lines, "group"))},
		{"title": "Let's go to...", "items": _lines(_phrase_list(lines, "lets"))},
		{"title": "We're going to...", "items": _lines(_phrase_list(lines, "going"))},
	]
	rows.append_array(_lines(_phrase_list(lines, "ready")))
	var at := 1 if _items.size() > 1 else _items.size()
	_items.insert(at, {"title": "BOARDING", "items": rows})
	_items.insert(at, {"title": "SINGING", "items": _singing_lines()})


func _apply_place_menus() -> void:
	for index in range(_items.size() - 1, -1, -1):
		var group: Variant = _items[index]
		if group is Dictionary and _PLACE_TITLES.has(String((group as Dictionary).get("title", ""))):
			_items.remove_at(index)
	var location: Array = []
	var election: Dictionary = {}
	for menu in _PLACES.menus(self):
		var row: Dictionary = menu
		if String(row.get("title", "")) == "ELECTION":
			election = row
		else:
			location.append(row)
	var at := 1 if _items.size() > 1 else _items.size()
	for index in range(location.size() - 1, -1, -1):
		_items.insert(at, location[index])
	if not election.is_empty():
		_items.insert(0, election)
	var party := _party_menu()
	if not party.is_empty():
		var spot := 1 if _items.size() > 1 else _items.size()
		_items.insert(spot, party)


func _party_menu() -> Dictionary:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return {}
	if tree.current_scene.scene_file_path.get_file() != "party_grounds.tscn":
		return {}
	var party := load("res://scenes/parties/toon_party.gd") as GDScript
	if party == null or not party.has_method("inside_lines"):
		return {}
	var found: Variant = party.call("inside_lines")
	var texts: Array = []
	if found is PackedStringArray:
		for line in found:
			texts.append(String(line))
	elif found is Array:
		texts = found
	if texts.is_empty():
		return {}
	return {"title": "PARTIES", "items": _lines(texts)}


func _phrase_list(lines: Dictionary, key: String) -> Array:
	var found: Variant = lines.get(key, [])
	if found is Array:
		return found
	return []


func _apply_holiday_menus() -> void:
	for index in range(_items.size() - 1, -1, -1):
		var group: Variant = _items[index]
		if group is Dictionary and _HOLIDAY_TITLES.has(String((group as Dictionary).get("title", ""))):
			_items.remove_at(index)
	var on := _HOLIDAYS._on()
	var menus: Array = []
	if on.has(26) or on.has(13):
		var spooky := ["Boo!", "Happy Halloween!", "Spooky!"]
		if on.has(13):
			spooky.push_front("Trick or Treat!")
		menus.append({"title": "HALLOWEEN", "items": _lines(spooky)})
	if on.has(4) or on.has(57):
		var winter: Array = []
		if on.has(57):
			winter.append({"title": "CAROLING", "items": [
				_said("Deck the halls... ", "Deck the halls with seltzer spray! Happy Winter Holiday!"),
				_said("Load some pies...", "Load some pies into your sleigh! Happy Winter Holiday!"),
				_said("Joyful toons...", "Joyful toons bring Cogs dismay! Happy Winter Holiday!"),
				_said("Snowman heads...", "Snowman heads are hot today! Happy Winter Holiday!"),
				_said("Toontown's merry...", "Toontown's merry, come what may! Happy Winter Holiday!"),
				_said("Lure good cheer...", "Lure good cheer the Toontown way! Happy Winter Holiday!"),
			]})
		winter.append_array(_lines(["Happy holidays!", "Season's greetings!", "Have a Wonderful Winter!"]))
		menus.append({"title": "WINTER", "items": winter})
	if on.has(67):
		menus.append(_silly_menu([
			"Things sure are getting silly around here!", "I saw a fire hydrant moving!",
			"Toontown is coming to life!", "Have you been to Flippy's new office?",
		], [
			"I caused a Silly Surge in battle!", "Let's defeat some Cogs to make Toontown sillier!",
		], [
			"Have you seen the Silly Meter?", "The Silly Meter is in Toon Hall.",
		]))
	if on.has(68):
		menus.append(_silly_menu([
			"Lots of hydrants have come alive!", "I saw a mail box moving!",
			"I watched a trash can wake up!", "How silly can it get?",
			"What's going to happen next?", "Something silly, I bet!",
		], [
			"Have you caused a Silly Surge yet?", "Let's defeat some Cogs to make Toontown sillier!",
		], [
			"The Silly Meter is bigger and crazier than ever!",
		]))
	if on.has(69):
		menus.append(_silly_menu([
			"Toontown is sillier than ever now!", "Have you seen something come alive?",
			"My favorites are the fire hydrants!", "My favorites are the mailboxes!",
			"My favorites are the trash cans!",
		], [
			"Cog Invasion!", "Incoming!", "Let's stop those Cogs!",
			"I miss the Silly Surges!", "Let's go stop an Invasion!",
		], []))
	if on.has(70):
		menus.append(_silly_menu([
			"My favorites are the fire hydrants!", "My favorites are the mailboxes!",
			"My favorites are the trash cans!",
		], [
			"A hydrant helped me in battle!", "A hydrant boosted my Squirt Gags!",
			"A trash can boosted my Toon-Up Gags!", "A mailbox helped my Throw Gags!",
		], []))
	if on.has(94):
		menus.append(_silly_menu([
			"My favorites are the fire hydrants!", "My favorites are the mailboxes!",
			"My favorites are the trash cans!",
		], [
			"Hooray! We stopped the Cog invasions!", "A hydrant helped me in battle!",
			"A hydrant boosted my Squirt Gags!", "A trash can boosted my Toon-Up Gags!",
			"A mailbox helped my Throw Gags!",
		], []))
	if on.has(29):
		menus.append({"title": "APRIL TOONS'", "items": [
			{"title": "GREETINGS", "items": _lines(["Happy April Toons' Week!", "The Silly Meter is back in Toon Hall!"])},
			{"title": "PLAYGROUNDS", "items": _lines([
				"Mickey is in Daisy Gardens.", "Daisy is in Toontown Central.", "Minnie is in The Brrrgh.",
				"Pluto is in Melodyland.", "Donald is sleepwalking at the Speedway.", "Goofy is in Dreamland.",
			])},
			{"title": "CHARACTERS", "items": _lines([
				"Mickey is acting like Daisy!", "Daisy is acting like Mickey!", "Minnie is acting like Pluto!",
				"Pluto is acting like Minnie!", "Pluto is talking!", "Goofy is acting like Donald!",
				"Donald is dreaming he is Goofy!",
			])},
			{"title": "ESTATES", "items": _lines([
				"Watch how far I can jump.", "Wow, you jumped really far!", "Hey, Doodles can talk!", "Did your Doodle just talk?",
			])},
			_said("Things sure are silly around here!", "Things sure are silly around here!"),
			_said("How sillier could things get?", "How sillier could things get?"),
		]})
	if on.has(95):
		menus.append({"title": "VICTORY PARTIES", "items": [
			{"title": "PARTY", "items": _lines([
				"Welcome to my Victory Party!", "This is a great Victory Party!", "We showed those Cogs who's boss!",
				"Good job helping end the Cog invasions!", "I bet this is driving the Cogs crazy!",
			])},
			{"title": "ITEMS", "items": _lines([
				"Let's play Cog-O-War!", "My team won at Cog-O-War!",
				"It's nice to have fire hydrants, trash cans, and mailboxes here!",
				"I like the balloon of the Doodle biting the Cog!",
				"I like the balloon of the Cog covered in ice cream!",
				"I like the wavy Cog that flaps his arms!", "I jumped on a Cog's face!",
			])},
		]})
	if on.has(96):
		menus.append({"title": "STORM SELLBOT", "items": [
			_said("Operation: Storm Sellbot is here!", "Operation: Storm Sellbot is here!"),
			_said("Sellbot Towers had its power drained by Doodles!", "Sellbot Towers had its power drained by Doodles!"),
			_said("The VP had his power drained by Doodles!", "The VP had his power drained by Doodles!"),
			_said("Everyone can fight the VP right now!", "Everyone can fight the VP right now!"),
			_said("You don't need a Sellbot Disguise to fight the VP!", "You don't need a Sellbot Disguise to fight the VP!"),
			_said("You get a Rental Suit when you go into Sellbot Towers.", "You get a Rental Suit when you go into Sellbot Towers."),
			_said("Do you like my Rental Suit? Sorry about the safety pins!", "Do you like my Rental Suit? Sorry about the safety pins!"),
			{"title": "GROUPING", "items": _lines([
				"It's best to have eight Toons to fight the VP.", "Will you help me fight the VP?",
				"Do you want to fight the VP with me?", "Would you like to join my Sellbot VP group?",
				"I am looking for a Toon with a Rental Suit to fight the VP.",
				"I have a Rental Suit, and am looking to fight the VP.",
				"Just walk through the doors to get your Rental Suit.", "Save your gags for the Cogs inside!",
			])},
			{"title": "SELLBOT TOWERS/VP", "items": _lines([
				"We have to defeat these Cogs first!", "Bump the barrels to gag up.", "Bump the barrel to get a Toon-up.",
				"Now we have to fight some Skelecogs!", "Jump up and touch the Toon's cage for pies!",
				"Now we fight the VP!", "Aim your pies by pressing the Delete button.",
				"Two Toons should throw pies through the VP's open doors!",
				"I'll stun the VP from the front.", "I'll stun the VP from the back.", "Jump when the VP jumps!",
			])},
		]})
	if on.has(102):
		menus.append({"title": "SELLBOT INVASION", "items": _lines([
			"The Sellbots are invading!",
			"The V.P. was hopping mad about Operation: Storm Sellbot ...",
			"He's sending the Sellbots in to invade Toontown!",
			"Let's go fight some Sellbots!",
		])})
	var office_dept := _field_office_dept()
	if on.has(103) or office_dept != "":
		var office: Array = _lines([
			"There's a new kind of building in Toontown!",
			"Have you seen the Mover & Shaker Field Offices?",
			"The V.P. created them as a reward for the Movers & Shakers.",
			"Let's go defeat a Field Office!",
			"I got an SOS Card for defeating a Field Office!",
		])
		# STRATEGY is the inside-only page. The holiday shows the five lines outside.
		if office_dept != "":
			office.append({"title": "STRATEGY", "items": _lines(_OFFICE_TIPS.get(office_dept, _OFFICE_TIPS["s"]))})
		menus.append({"title": "FIELD OFFICES", "items": office})
	if on.has(49) or on.has(97) or on.has(98) or on.has(99):
		menus.append({"title": "JELLYBEAN WEEK", "items": [
			{"title": "GET JELLYBEANS", "items": _lines([
				"I got double jellybeans on the Trolley!", "I got double jellybeans from fishing!",
				"I got double jellybeans at a party!", "Jellybeans jellybeans jellybeans!",
				"I'm really keen to earn a bean!", "Don't be smelly, get beans of jelly!",
			])},
			{"title": "SPEND JELLYBEANS", "items": _lines([
				"I'm gonna adopt a Doodle with all these jellybeans!",
				"What am I gonna spend all these jellybeans on?", "I'm gonna throw a huge party!",
				"I'm gonna decorate my whole Estate!", "I'm gonna buy a whole new wardrobe!",
			])},
		]})
	if on.has(105):
		menus.append({"title": "GREEN", "items": _lines([
			"It's easy to be green!", "Visit Green Bean Jeans and you can be green too!",
			"It's on Oak Street in Daisy Gardens.",
		])})
	var at := mini(2, _items.size())
	for index in range(menus.size() - 1, -1, -1):
		_items.insert(at, menus[index])


## The department of the Field Office this Toon is in, or nothing outside of one.
func _field_office_dept() -> String:
	var states := PackedStringArray([
		"maze", "mazeend", "suite", "rescue", "battle", "resting", "riding",
		"floorboard", "exit", "liberating", "closing",
	])
	var host: Node = self
	while host != null:
		var office := host.get_node_or_null("CogBuilding")
		if office != null and office.has_method("_mine"):
			var run: Variant = office.call("_mine")
			if run is Dictionary:
				var row: Dictionary = run
				if row.get("cogdo", false) == true and states.has(String(row.get("state", ""))):
					return String(row.get("track", "s"))
		host = host.get_parent()
	return ""


## TTSCSingingMenu links 9000-9007 to emotes 25-32. SpeedChatStaticText never
## wrote those ids. EmoteFuncDict names the eight notes. Phrase 9008 has no note.
func _singing_lines() -> Array:
	var notes: Array[String] = [
		"Sing Note G1", "Sing Note A", "Sing Note B", "Sing Note C",
		"Sing Note D", "Sing Note E", "Sing Note F", "Sing Note G2",
	]
	var rows: Array = []
	for index in notes.size():
		var note := notes[index]
		rows.append({"text": note, "say": note, "emote": _FIRST_NOTE + index})
	return rows


## putOnSuit.addCogMenu. Five shared brush-offs, then that suit's faceoff lines.
const _COG_COMMON: Array[String] = [
	"It's my day off.",
	"I believe you're in the wrong office.",
	"Have your people call my people.",
	"You're in no position to meet with me.",
	"Talk to my assistant.",
]
const _COG_COUNT := {
	"bf": 10, "nc": 10, "ym": 11, "ms": 11, "bc": 11, "cc": 13, "nd": 10, "ac": 12,
	"tf": 11, "hh": 11, "le": 10, "bs": 11, "cr": 10, "tbc": 11, "ds": 8, "gh": 13,
	"pp": 10, "b": 12, "f": 11, "mm": 14, "tw": 11, "mb": 10, "m": 9, "mh": 12,
	"dt": 10, "p": 11, "tm": 11, "bw": 10, "ls": 11, "rb": 10, "sc": 2, "sd": 10,
}
const _TAUNTS := "res://assets/battle/faceoff_taunts.json"
var _taunt_book: Dictionary = {}


func _apply_cog_menu() -> void:
	for index in range(_items.size() - 1, -1, -1):
		var group: Variant = _items[index]
		if group is Dictionary and String((group as Dictionary).get("title", "")) == "COG SPEAK":
			_items.remove_at(index)
	var code := _worn_suit()
	if code == "":
		return
	var at := mini(2, _items.size())
	_items.insert(at, {"title": "COG SPEAK", "items": _lines(_cog_lines(code))})


func _worn_suit() -> String:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return ""
	var toon := tree.current_scene.find_child("PlaygroundToon", true, false)
	if toon == null:
		return ""
	var suit := toon.find_child("CogSuit", true, false)
	if suit == null:
		return ""
	return String(suit.get("cog_code"))


func _cog_lines(code: String) -> Array:
	if _taunt_book.is_empty() and FileAccess.file_exists(_TAUNTS):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_TAUNTS))
		if parsed is Dictionary:
			_taunt_book = parsed
	var lines: Array = []
	lines.append_array(_COG_COMMON)
	var found: Variant = _taunt_book.get(code, [])
	if found is Array:
		var count := mini(int(_COG_COUNT.get(code, 0)), (found as Array).size())
		for index in count:
			lines.append(String((found as Array)[index]))
	return lines


func _silly_menu(world: Array, battle: Array, top: Array) -> Dictionary:
	var items: Array = [
		{"title": "WORLD", "items": _lines(world)},
		{"title": "BATTLE", "items": _lines(battle)},
	]
	items.append_array(_lines(top))
	return {"title": "SILLY METER", "items": items}


func _lines(texts: Array) -> Array:
	var rows: Array = []
	for text in texts:
		rows.append(_said(String(text), String(text)))
	return rows


func _said(text: String, spoken: String) -> Dictionary:
	return {"text": text, "say": spoken}


func _has_emote(lines: Array, emote: int) -> bool:
	for row in lines:
		if row is Dictionary and int(row.get("emote", -2)) == emote:
			return true
	return false
