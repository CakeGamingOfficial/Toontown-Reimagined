extends RefCounted

## Task tracker visibility and text colors from the Options UI tab.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PATH := "user://ui_settings.json"
const _Style := preload("res://scenes/chat/speed_chat_style.gd")
const _TASK_GREEN := Color(0.275, 0.65, 0.31)

static var _tracker := true
static var _discord := true
static var _gag_across := false
## The battle screens: the original full gag page, that page redrawn, the bar along the
## bottom, and the bright tray that followed it.
const LOOK_CLASSIC := 0
const LOOK_NEW_CLASSIC := 1
const LOOK_MINIMAL := 2
const LOOK_NEW := 3
const LOOK_NAMES: PackedStringArray = ["Classic", "New Classic", "Minimal", "New Minimal"]
static var _look := LOOK_NEW
static var _tips := true
static var _gag_lock := true
static var _run := false
static var _diagonal := true
static var _cog_cards := true
static var _handheld := false
static var _words := 1
## The two small readouts over the laff meter.
static var _metrics := true
static var _position := true
static var _readout_full := true
static var _progress := 0
static var _done := 1
static var _progress_hex := ""
static var _done_hex := ""
static var _loaded := false
## How far each piece of the screen was dragged from its usual place, in window sizes.
static var _spots: Dictionary = {}
## True while the pieces are being moved, so all of them stay in view.
static var moving := false
## The page of Move Screen Items that is open.
static var moving_page := 0
## Goes up each time a piece is dragged or put back.
static var spots_changed := 0


## Where a piece goes: its usual place plus how far it was dragged, kept inside the window.
static func moved(id: String, home: Vector2, size: Vector2, view: Vector2) -> Vector2:
	_ensure()
	if not _spots.has(id):
		return home
	var at := home + (_spots[id] as Vector2) * view
	return at.clamp(Vector2.ZERO, (view - size).max(Vector2.ZERO))


## How far a piece that draws itself has to be pushed from its usual place.
static func shift(id: String, area: Rect2, view: Vector2) -> Vector2:
	return moved(id, area.position, area.size, view) - area.position


static func was_moved(id: String) -> bool:
	_ensure()
	return _spots.has(id)


static func push_spot(id: String, by: Vector2) -> void:
	_ensure()
	spots_changed += 1
	_spots[id] = (_spots.get(id, Vector2.ZERO) as Vector2) + by


static func save_spots() -> void:
	_ensure()
	_write()


static func clear_spots(ids: Array) -> void:
	_ensure()
	spots_changed += 1
	for id: String in ids:
		_spots.erase(id)
	_write()


static func tracker_on() -> bool:
	_ensure()
	return _tracker


static func set_tracker_on(on: bool) -> void:
	_ensure()
	if _tracker == on:
		return
	_tracker = on
	_write()


static func readout_on(which: String) -> bool:
	_ensure()
	return _metrics if which == "metrics" else _position


static func set_readout_on(which: String, on: bool) -> void:
	_ensure()
	if readout_on(which) == on:
		return
	if which == "metrics":
		_metrics = on
	else:
		_position = on
	_write()


## Large readouts have the graph and the compass. Small ones are a line or two.
static func readout_full() -> bool:
	_ensure()
	return _readout_full


static func set_readout_full(on: bool) -> void:
	_ensure()
	if _readout_full == on:
		return
	_readout_full = on
	_write()


static func moved_any() -> bool:
	_ensure()
	return not _spots.is_empty()


static func restore_play() -> void:
	_ensure()
	_gag_lock = true
	_cog_cards = true
	_tips = true
	_look = LOOK_NEW
	_gag_across = false
	_diagonal = true
	_run = false
	_write()


## Dragged pieces have a button of their own, so they stay where they are.
static func restore_screen() -> void:
	_ensure()
	_tracker = true
	_discord = true
	_handheld = false
	_words = 1
	_metrics = true
	_position = true
	_readout_full = true
	_progress = 0
	_done = 1
	_progress_hex = ""
	_done_hex = ""
	_write()


static func discord_on() -> bool:
	_ensure()
	return _discord


static func set_discord_on(on: bool) -> void:
	_ensure()
	if _discord == on:
		return
	_discord = on
	_write()


## Battle gag menus. False stacks the levels above the track. True lays them in a row.
static func gag_rows_across() -> bool:
	_ensure()
	return _gag_across


static func set_gag_rows_across(across: bool) -> void:
	_ensure()
	if _gag_across == across:
		return
	_gag_across = across
	_write()


## The strip on the bright battle screens that lines up this round's gags.
static func gag_tips_on() -> bool:
	_ensure()
	return _tips


static func set_gag_tips_on(on: bool) -> void:
	_ensure()
	_tips = on
	_write()


static func battle_look() -> int:
	_ensure()
	return _look


## The two bright screens paint their own cards.
static func painted_look() -> bool:
	return battle_look() == LOOK_NEW or battle_look() == LOOK_NEW_CLASSIC


static func set_battle_look(look: int) -> void:
	_ensure()
	_look = posmod(look, LOOK_NAMES.size())
	_write()


## Held gag choices. True waits for Lock In. False sends the gag on the first click.
static func gag_lock_on() -> bool:
	_ensure()
	return _gag_lock


static func set_gag_lock_on(on: bool) -> void:
	_ensure()
	if _gag_lock == on:
		return
	_gag_lock = on
	_write()


## The "45/90" on the card over each cog in a battle. The level and the light always show.
static func cog_cards_on() -> bool:
	_ensure()
	return _cog_cards


static func set_cog_cards_on(on: bool) -> void:
	_ensure()
	if _cog_cards == on:
		return
	_cog_cards = on
	_write()


## Bigger gags, buttons and words for a small screen, such as a handheld PC.
const _HANDHELD_SIZE := 1.35
## Over the chat box and friends list, and under the screen fade.
const _HANDHELD_Z := 70


static func handheld_on() -> bool:
	_ensure()
	return _handheld


static func set_handheld_on(on: bool) -> void:
	_ensure()
	if _handheld == on:
		return
	_handheld = on
	_write()


## What the on-screen pieces multiply their size by.
static func size_up() -> float:
	return _HANDHELD_SIZE if handheld_on() else 1.0


## How big the words in the chat, over heads and on tasks are. The rest stays as it is.
const WORD_SIZES: PackedStringArray = ["Small", "Normal", "Large", "Extra Large"]
const _WORD_STEPS: Array[float] = [0.85, 1.0, 1.25, 1.5]


static func word_size() -> int:
	_ensure()
	return _words


static func set_word_size(size: int) -> void:
	_ensure()
	var next := clampi(size, 0, WORD_SIZES.size() - 1)
	if _words == next:
		return
	_words = next
	_write()


static func words_up() -> float:
	return _WORD_STEPS[word_size()]


## Handheld Mode for a whole screen, such as a shop. The part of it in `area`
## (pixels, before growing) is drawn larger, as far as the window has room, and
## stays inside the window. It is also drawn over the chat box and the corner
## buttons. Does nothing while the mode is off.
static func grow_screen(root: Control, view: Vector2, area: Rect2) -> void:
	var big := size_up()
	if big <= 1.0 or area.size.x < 1.0 or area.size.y < 1.0:
		root.scale = Vector2.ONE
		root.pivot_offset = Vector2.ZERO
		return
	root.z_index = maxi(root.z_index, _HANDHELD_Z)
	var room := view * 0.98
	big = maxf(minf(big, minf(room.x / area.size.x, room.y / area.size.y)), 1.0)
	root.scale = Vector2(big, big)
	if big <= 1.0:
		root.pivot_offset = Vector2.ZERO
		return
	var edge := view * 0.01
	var middle := area.get_center()
	var half := area.size * big * 0.5
	var seat := Vector2(
		clampf(middle.x, edge.x + half.x, view.x - edge.x - half.x),
		clampf(middle.y, edge.y + half.y, view.y - edge.y - half.y)
	)
	# The point that stays still. Kept in the window, so the grown screen still
	# covers all of it and clicks do not reach what is behind.
	var still := (seat - middle * big) / (1.0 - big)
	root.pivot_offset = still.clamp(Vector2.ZERO, view)


## The space the pictures and buttons of a page take up. Words are inside them.
static func used_area(parts: Array) -> Rect2:
	var area := Rect2()
	for part in parts:
		var control := part as Control
		if control == null or control is Label or control is ColorRect or not control.visible:
			continue
		var box := Rect2(control.position, control.size)
		area = box if area.size == Vector2.ZERO else area.merge(box)
	return area


## A box in aspect units, as ToonGui.place takes them, in pixels.
static func aspect_area(view: Vector2, left: float, bottom: float, right: float, top: float) -> Rect2:
	var unit := view.y * 0.5
	return Rect2(view * 0.5 + Vector2(left, -top) * unit, Vector2(right - left, top - bottom) * unit)


## The run key. It stays the way the player left it.
static func run_on() -> bool:
	_ensure()
	return _run


static func set_run_on(on: bool) -> void:
	_ensure()
	if _run == on:
		return
	_run = on
	_write()


## Forward or back with a side key. True walks on the slant. False steers the
## toon around while it runs, the way the original game does.
static func diagonal_on() -> bool:
	_ensure()
	return _diagonal


static func set_diagonal_on(on: bool) -> void:
	_ensure()
	if _diagonal == on:
		return
	_diagonal = on
	_write()


static func color_index(which: String) -> int:
	_ensure()
	return _done if which == "done" else _progress


static func set_color_index(which: String, index: int) -> void:
	_ensure()
	var next := clampi(index, 0, count() - 1)
	var had_custom := has_custom(which)
	_store_hex(which, "")
	if which == "done":
		if next == _done and not had_custom:
			return
		_done = next
	else:
		if next == _progress and not had_custom:
			return
		_progress = next
	_write()


static func has_custom(which: String) -> bool:
	_ensure()
	return _hex_of(which) != ""


static func custom_hex(which: String) -> String:
	_ensure()
	return _hex_of(which)


static func set_custom(which: String, next: Color) -> void:
	_ensure()
	var hex := next.to_html(false)
	if _hex_of(which) == hex:
		return
	_store_hex(which, hex)
	_write()


static func active_color(which: String) -> Color:
	_ensure()
	var hex := _hex_of(which)
	if hex != "":
		return Color.html(hex)
	return color(color_index(which))


static func progress_color() -> Color:
	return active_color("progress")


static func done_color() -> Color:
	return active_color("done")


static func count() -> int:
	return 2 + _Style.count()


static func color_name(index: int) -> String:
	var names := PackedStringArray(["White", "Task Green"])
	names.append_array(_Style.NAMES)
	return names[clampi(index, 0, names.size() - 1)]


static func color(index: int) -> Color:
	var at := clampi(index, 0, count() - 1)
	if at == 0:
		return Color(1, 1, 1)
	if at == 1:
		return _TASK_GREEN
	return _Style.arrow(at - 2)


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_read()


static func _read() -> void:
	_tracker = true
	_discord = true
	_gag_across = false
	_look = LOOK_NEW
	_tips = true
	_gag_lock = true
	_run = false
	_diagonal = true
	_cog_cards = true
	_handheld = false
	_words = 1
	_metrics = true
	_position = true
	_readout_full = true
	_progress = 0
	_done = 1
	_progress_hex = ""
	_done_hex = ""
	_spots.clear()
	if not _SAFE.has(_PATH):
		return
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var page: Dictionary = parsed
	_tracker = bool(page.get("tracker", true))
	_discord = bool(page.get("discord", true))
	_gag_across = bool(page.get("gag_across", false))
	_look = clampi(int(page.get("battle_look", LOOK_NEW)), 0, LOOK_NAMES.size() - 1)
	_tips = bool(page.get("gag_tips", true))
	_gag_lock = bool(page.get("gag_lock", true))
	_run = bool(page.get("run", false))
	_diagonal = bool(page.get("diagonal", true))
	_cog_cards = bool(page.get("cog_cards", true))
	_handheld = bool(page.get("handheld", false))
	_words = clampi(int(page.get("words", 1)), 0, WORD_SIZES.size() - 1)
	_metrics = bool(page.get("metrics", true))
	_position = bool(page.get("position", true))
	_readout_full = bool(page.get("readout_full", true))
	_progress = clampi(int(page.get("progress", 0)), 0, count() - 1)
	_done = clampi(int(page.get("done", 1)), 0, count() - 1)
	_progress_hex = _clean_hex(String(page.get("progress_hex", "")))
	_done_hex = _clean_hex(String(page.get("done_hex", "")))
	var spots: Variant = page.get("spots", {})
	if typeof(spots) == TYPE_DICTIONARY:
		for id: String in spots:
			var pair: Variant = spots[id]
			if typeof(pair) == TYPE_ARRAY and (pair as Array).size() == 2:
				_spots[id] = Vector2(float(pair[0]), float(pair[1])).clampf(-1.0, 1.0)


static func _hex_of(which: String) -> String:
	return _done_hex if which == "done" else _progress_hex


static func _store_hex(which: String, hex: String) -> void:
	if which == "done":
		_done_hex = hex
	else:
		_progress_hex = hex


static func _clean_hex(text: String) -> String:
	var raw := text.strip_edges().trim_prefix("#")
	if raw.length() != 6 or not raw.is_valid_hex_number():
		return ""
	return raw.to_lower()


static func _write() -> void:
	var spots := {}
	for id: String in _spots:
		var spot: Vector2 = _spots[id]
		spots[id] = [spot.x, spot.y]
	var page := {
		"tracker": _tracker,
		"discord": _discord,
		"gag_across": _gag_across,
		"battle_look": _look,
		"gag_tips": _tips,
		"gag_lock": _gag_lock,
		"run": _run,
		"diagonal": _diagonal,
		"cog_cards": _cog_cards,
		"handheld": _handheld,
		"words": _words,
		"metrics": _metrics,
		"position": _position,
		"readout_full": _readout_full,
		"progress": _progress,
		"done": _done,
		"progress_hex": _progress_hex,
		"done_hex": _done_hex,
		"spots": spots,
	}
	_SAFE.write(_PATH, JSON.stringify(page))
