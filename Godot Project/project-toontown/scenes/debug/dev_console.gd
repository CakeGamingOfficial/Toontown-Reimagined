extends CanvasLayer

## The speed and position readouts above the Laff meter, and the developer log the
## SpeedChat++ Console tab reads. F1 shows where the toon is standing.
## F2 shows and hides the performance readout. The Shticker Book can rebind both.
## A debug build also gets a Reload button: changed scripts are read back off
## disk, then the current place comes back with the toon on the same spot.

signal changed

const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _CARD := preload("res://scenes/debug/readout_card.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _KEEP_LINES := 200
const _METER_MARGIN := 9.8
## The readouts and the Reload button were sized on a window 974 pixels tall.
## Like the Laff meter under them, they grow and shrink with the window height.
const _REF_HEIGHT := 974.0

var _panel: _CARD
var _pos_panel: _CARD
var _logger: Logger
var _lines: Array[Dictionary] = []
var _dirty := false
var _view := Vector2.ZERO
var _reach := 0.0
var _spots := 0
var _grown := 1.0
var _reload_armed := false
var _reload_point := Vector3.ZERO
var _reload_heading := 0.0
var _ui_hidden := false
var _ui_layers: Array[CanvasLayer] = []
var _aside := 0.0
var _reload: Button


func _ready() -> void:
	layer = 40
	_build_panel()
	_build_reload()
	if not get_tree().scene_changed.is_connected(_on_scene_changed):
		get_tree().scene_changed.connect(_on_scene_changed)
	_logger = _Capture.new(self)
	OS.add_logger(_logger)
	_push("Console ready.", false)


func _input(event: InputEvent) -> void:
	if _KEYS.event_is(event, "position"):
		show_readout("position", not _UI.readout_on("position"))
		get_viewport().set_input_as_handled()
		return
	if _KEYS.event_is(event, "metrics"):
		show_readout("metrics", not _UI.readout_on("metrics"))
		get_viewport().set_input_as_handled()
		return
	if not _KEYS.event_is(event, "interface") or get_viewport().is_input_handled():
		return
	_toggle_interface()
	get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if _logger != null:
		OS.remove_logger(_logger)
		_logger = null


func _process(_delta: float) -> void:
	if _ui_hidden:
		_hide_interface()
	_place_panel()
	if _dirty:
		_dirty = false
		changed.emit()


## The Options page and the two keys both come here, and the choice is kept.
func show_readout(which: String, on: bool) -> void:
	_UI.set_readout_on(which, on)
	var panel := _panel if which == "metrics" else _pos_panel
	if panel != null:
		panel.visible = on
	_view = Vector2.ZERO


## The log with only the errors, or only the lines with `find` in them.
func lines(bad_only: bool, find: String) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for row in _lines:
		if bad_only and not bool(row.get("bad", false)):
			continue
		if find != "" and not String(row.get("text", "")).containsn(find):
			continue
		kept.append(row)
	return kept


func clear_lines() -> void:
	_lines.clear()
	_dirty = true


func note(text: String) -> void:
	_push(text, false)


func transcript() -> String:
	if _lines.is_empty():
		return "[color=#8a7058]No console output yet.[/color]"
	var body := ""
	for item in _lines:
		var row: Dictionary = item
		var text := _bb(str(row.get("text", "")))
		if body != "":
			body += "\n"
		if bool(row.get("bad", false)):
			body += "[color=#a32020]%s[/color]" % text
		else:
			body += text
	return body


func _push(message: String, bad: bool) -> void:
	var cleaned := message.replace("\r", "").strip_edges()
	if cleaned == "":
		return
	_lines.append({"text": cleaned, "bad": bad})
	while _lines.size() > _KEEP_LINES:
		_lines.pop_front()
	_dirty = true


## Large or small, from the Options page.
func resize_readouts() -> void:
	_view = Vector2.ZERO
	_place_panel()


## The Boarding Group list uses the same corner, so the readout moves over for it.
func step_aside(pixels: float) -> void:
	if is_equal_approx(pixels, _aside):
		return
	_aside = pixels
	_view = Vector2.ZERO


func _place_panel() -> void:
	if _panel == null or _pos_panel == null:
		return
	var view := get_viewport().get_visible_rect().size
	# The meter also grows with the Handheld size.
	var reach := LaffMeter.docked_reach(view)
	# In a battle the Toons' cards stand in this corner instead.
	var cards := BattleHud.card_area()
	if cards.has_area():
		reach = maxf(reach, view.y - cards.position.y)
	if view.distance_squared_to(_view) < 0.5 and is_equal_approx(reach, _reach) and _spots == _UI.spots_changed and is_equal_approx(_grown, _UI.size_up()):
		return
	_view = view
	_reach = reach
	_spots = _UI.spots_changed
	_grown = _UI.size_up()
	var k := clampf(view.y / _REF_HEIGHT, 0.4, 4.0)
	_scale_reload(k)
	var whole := _UI.readout_full()
	# The Laff meter sits under them on the bottom left.
	var floor_y := view.y - reach - 12.0 * k
	var left := _METER_MARGIN + _aside
	var grow := k * _UI.size_up()
	var tall := 6.0 * k
	for card: _CARD in [_pos_panel, _panel]:
		if card.visible:
			tall += _CARD.size_of(card.kind, whole).y * grow
	if cards.has_area() and floor_y - tall < view.y * 0.33:
		# Four cards leave no room under the chat box.
		floor_y = view.y - 12.0 * k
		left = cards.end.x + 8.0 * k
	for card: _CARD in [_pos_panel, _panel]:
		if not card.visible:
			continue
		var card_size := _CARD.size_of(card.kind, whole) * grow
		var home := Vector2(left, maxf(floor_y - card_size.y, 8.0 * k))
		floor_y = home.y - 6.0 * k
		if _UI.was_moved(card.kind):
			# A card that was dragged somewhere has nothing under it to dodge.
			home = Vector2(_METER_MARGIN, view.y - LaffMeter.docked_reach(view) - 12.0 * k - card_size.y)
			home = _UI.moved(card.kind, home, card_size, view)
		card.fit(Rect2(home, card_size), grow, whole)


func _scale_reload(k: float) -> void:
	if _reload == null or not is_instance_valid(_reload):
		return
	_reload.position = Vector2(10.0, 8.0) * k
	_reload.custom_minimum_size = Vector2(96.0, 30.0) * k
	_reload.size = _reload.custom_minimum_size
	_reload.add_theme_font_size_override("font_size", maxi(int(round(15.0 * k)), 8))


func _bb(text: String) -> String:
	return text.replace("[", "[lb]")


func _build_reload() -> void:
	if not OS.is_debug_build():
		return
	var button := Button.new()
	button.name = "HotReload"
	_reload = button
	button.text = "Reload"
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.position = Vector2(10, 8)
	button.custom_minimum_size = Vector2(96, 30)
	button.size = Vector2(96, 30)
	button.add_theme_font_override("font", ToonGui.font())
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color(0.75, 0.86, 0.96))
	var normal := _reload_style(Color(0.08, 0.16, 0.28, 0.84))
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", _reload_style(Color(0.16, 0.34, 0.54, 0.94)))
	button.add_theme_stylebox_override("pressed", _reload_style(Color(0.04, 0.09, 0.16, 0.96)))
	button.pressed.connect(_hot_reload)
	add_child(button)
	# The readouts were placed first, so size the button for this window now.
	_view = Vector2.ZERO
	_place_panel()


func _reload_style(tint: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(4)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	return style


func _hot_reload() -> void:
	if _reload_armed:
		return
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path.is_empty():
		_push("No scene to reload.", true)
		return
	var body := _pos_panel.player_body()
	if body != null:
		_reload_point = body.global_position
		_reload_heading = _pos_panel.facing()
		_reload_armed = true
	var saved: Dictionary = _HOLIDAYS.snapshot()
	var traffic := get_node_or_null("/root/StreetTraffic")
	var spawns := {}
	if traffic != null and traffic.has_method("snapshot_spawns"):
		var taken: Variant = traffic.call("snapshot_spawns")
		if taken is Dictionary:
			spawns = taken
	var the_changed := _refresh_scripts()
	_HOLIDAYS.restore(saved)
	if traffic != null and traffic.has_method("restore_spawns"):
		traffic.call("restore_spawns", spawns)
	var path := scene.scene_file_path
	var packed: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
	if packed == null:
		_reload_armed = false
		if traffic != null and traffic.has_method("abort_spawns"):
			traffic.call("abort_spawns")
		_push("Could not read %s." % path.get_file(), true)
		return
	var err := get_tree().reload_current_scene()
	if err != OK:
		_reload_armed = false
		if traffic != null and traffic.has_method("abort_spawns"):
			traffic.call("abort_spawns")
		_push("Scene reload failed.", true)
		return
	_push("Reload: %d script(s), %s." % [the_changed, path.get_file()], false)


func _toggle_interface() -> void:
	if _ui_hidden:
		for the_layer in _ui_layers:
			if is_instance_valid(the_layer):
				the_layer.visible = true
		_ui_layers.clear()
		_ui_hidden = false
		return
	_ui_hidden = true
	_hide_interface()


func _hide_interface() -> void:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	_hide_layers(tree.root)


func _hide_layers(node: Node) -> void:
	if node is CanvasLayer:
		var the_layer := node as CanvasLayer
		var spare := String(the_layer.name) == "ToonLoadingScreen" or String(the_layer.name) == "DisconnectNotice"
		if not spare and the_layer.visible and not _ui_layers.has(the_layer):
			the_layer.visible = false
			_ui_layers.append(the_layer)
	for child in node.get_children():
		_hide_layers(child)


func _on_scene_changed() -> void:
	if not _reload_armed:
		return
	call_deferred("_restore_pose")


func _restore_pose() -> void:
	if not _reload_armed:
		return
	_reload_armed = false
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic != null and traffic.has_method("release_spawns"):
		traffic.call("release_spawns")
	var scene := get_tree().current_scene
	if scene == null:
		return
	var host := scene.get_node_or_null("PlaygroundToon")
	if host != null and host.has_method("plant"):
		host.call("plant", _reload_point, _reload_heading)
		return
	var body := _pos_panel.player_body()
	if body != null:
		body.global_position = _reload_point


func _refresh_scripts() -> int:
	var paths: Array[String] = []
	_script_paths("res://", paths)
	var the_changed := 0
	for path in paths:
		if path.ends_with("dev_console.gd"):
			continue
		if not ResourceLoader.has_cached(path):
			continue
		var cached: Resource = load(path)
		if not cached is GDScript:
			continue
		var script := cached as GDScript
		if script.source_code.is_empty():
			continue
		var disk := FileAccess.get_file_as_string(path).replace("\r\n", "\n")
		if disk.is_empty():
			continue
		if disk == script.source_code.replace("\r\n", "\n"):
			continue
		script.source_code = disk
		var err := script.reload(true)
		if err != OK:
			_push("Script reload failed: %s" % path.get_file(), true)
			continue
		the_changed += 1
	return the_changed


func _script_paths(dir_path: String, into: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	var listed := dir.get_files()
	for the_name in listed:
		if the_name.ends_with(".gd"):
			into.append(dir_path.path_join(the_name))
	for the_name in dir.get_directories():
		if the_name == "addons" or the_name.begins_with("."):
			continue
		_script_paths(dir_path.path_join(the_name), into)


func _build_panel() -> void:
	_panel = _CARD.new(_CARD.SPEED)
	_pos_panel = _CARD.new(_CARD.PLACE)
	add_child(_panel)
	add_child(_pos_panel)
	_panel.visible = _UI.readout_on("metrics")
	_pos_panel.visible = _UI.readout_on("position")
	_place_panel()


class _Capture extends Logger:
	var host: Node

	func _init(owner: Node) -> void:
		host = owner

	func _log_message(message: String, error: bool) -> void:
		if is_instance_valid(host):
			host.call_deferred("_push", message, error)

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var where := file.get_file()
		var text := "%s:%d %s" % [where, line, rationale]
		if function != "":
			text = "%s in %s" % [text, function]
		if code != "":
			text = "%s (%s)" % [text, code]
		if is_instance_valid(host):
			host.call_deferred("_push", text, true)
