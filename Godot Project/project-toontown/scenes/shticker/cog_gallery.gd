class_name CogGallery
extends Control

## SuitPage. Five departments, eight cogs each, in suitHeadTypes order. The first tab shows
## all forty, and each department has a tab with bigger cards and facts about one cog.
## A defeat fills in the head, the name, and "n of quota". The first quota turns the card
## olive and gives it a star, and the second turns it gold with two. The radar wakes once
## every cog in that department has reached the first quota, and the building count wakes
## at the second. The leaked CogPageManagerAI.toonKilledCogs is a stub, so the unlock
## follows those gallery tiers. A click counts the street the toon is standing on.
## A summons mark sits on a cog you have already met when you hold a summons for it.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _SAVE := "user://cog_gallery.json"
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _RULES := preload("res://scenes/cogs/cog_rules.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _PARTS := preload("res://scenes/shticker/dev_parts.gd")
const _DEPTS: PackedStringArray = ["c", "l", "m", "s", "p"]
const _DEPT_NAMES: PackedStringArray = ["Bossbots", "Lawbots", "Cashbots", "Sellbots", "Protobots"]
const _DEPT_ONE: PackedStringArray = ["Bossbot", "Lawbot", "Cashbot", "Sellbot", "Protobot"]
const _ALL_TINT := Color(0.62, 0.45, 0.36)
const _OLIVE := Color(0.62, 0.72, 0.3)
const _SILVER := Color(0.82, 0.86, 0.92)
## The tab that shows all forty cogs.
const _ALL := -1
## SuitPage.RADAR_DELAY. Each cog in the row appears 0.2 seconds after the last.
const _RADAR_DELAY := 0.2

const _CODES: PackedStringArray = [
	"f", "p", "ym", "mm", "ds", "hh", "cr", "tbc",
	"bf", "b", "dt", "ac", "bs", "sd", "le", "bw",
	"sc", "pp", "tw", "bc", "nc", "mb", "ls", "rb",
	"cc", "tm", "nd", "gh", "ms", "tf", "m", "mh",
	"rd", "td", "lr", "bt", "te", "ts", "tk", "cl",
]
const _NAMES: PackedStringArray = [
	"Flunky", "Pencil Pusher", "Yesman", "Micromanager",
	"Downsizer", "Head Hunter", "Corporate Raider", "The Big Cheese",
	"Bottom Feeder", "Bloodsucker", "Double Talker", "Ambulance Chaser",
	"Back Stabber", "Spin Doctor", "Legal Eagle", "Big Wig",
	"Short Change", "Penny Pincher", "Tightwad", "Bean Counter",
	"Number Cruncher", "Money Bags", "Loan Shark", "Robber Baron",
	"Cold Caller", "Telemarketer", "Name Dropper", "Glad Hander",
	"Mover & Shaker", "Two-Face", "The Mingler", "Mr. Hollywood",
	"Rough Draft", "Test Dummy", "Lab Rat", "Beta Tester",
	"Trial and Error", "Test Subject", "Think Tank", "Classified",
]
const _QUOTA_0: PackedInt32Array = [30, 25, 20, 15, 10, 5, 2, 1]
const _QUOTA_1: PackedInt32Array = [45, 40, 35, 30, 25, 20, 15, 10]

# The page opens on the tab it was left on.
static var _tab := _ALL

var _page := Vector2.ZERO
var _px := 14
var _chosen: Array[int] = [0, 8, 16, 24, 32]
var _tabs: Array[Control] = []
var _back := Control.new()
var _cards: Array[CogCard] = []
var _facts := Facts.new()
var _foot := Foot.new()
var _radar := _FORM.Push.new("Cog Radar", _FORM.GREEN)
var _summon := _FORM.Push.new("Summon", _FORM.RED)
var _defeats: Dictionary = {}
var _heads: Dictionary = {}
var _waiting: Array[int] = []
var _summon_dialog: Control
var _summon_index := -1
var _radar_on: Array[bool] = [false, false, false, false, false]
var _scanning: Array[bool] = [false, false, false, false, false]
var _cog_ready: Array[bool] = [false, false, false, false, false]
var _bldg_ready: Array[bool] = [false, false, false, false, false]
var _scan_id: Array[int] = [0, 0, 0, 0, 0]
var _building_count: Array[int] = [-1, -1, -1, -1, -1]


static func _star(on: CanvasItem, hub: Vector2, by: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for step: int in 10:
		points.append(hub + Vector2.UP.rotated(float(step) * PI / 5.0) * (by if step % 2 == 0 else by * 0.48))
	on.draw_colored_polygon(points, tint)
	points.append(points[0])
	on.draw_polyline(points, _FORM.INK, maxf(by * 0.16, 1.0), true)


## 0 before the first quota, 1 after it, and 2 after the second.
static func _tier(index: int, count: int) -> int:
	if count >= _QUOTA_1[index % 8]:
		return 2
	return 1 if count >= _QUOTA_0[index % 8] else 0


static func _goal(index: int, count: int) -> int:
	return _QUOTA_0[index % 8] if _tier(index, count) == 0 else _QUOTA_1[index % 8]


## One cog. A small one is a picture and a count, and a big one has a bar too.
class CogCard extends _FORM.Press:
	var index := 0
	var count := 0
	var head: Texture2D
	var held := false
	var big := false
	var chosen := false
	## How many are on this street, or -1 while the radar is off.
	var present := -1

	func _draw() -> void:
		if size.y < 8.0:
			return
		var seen := count > 0
		var tier := CogGallery._tier(index, count)
		var edge := tint
		if tier == 2:
			edge = _ART.GOLD
		elif tier == 1:
			edge = _OLIVE
		elif not seen:
			edge = tint.lerp(_FORM.GREY, 0.6)
		var area := Rect2(1.5, 1.5, size.x - 3.0, size.y - 4.5)
		var bend := minf(size.y * 0.14, 12.0)
		_ART.blob(self, Rect2(area.position + Vector2(0.0, 2.5), area.size), bend, edge.darkened(0.5), edge.darkened(0.5))
		var low := edge.lightened(0.35 if seen else 0.62)
		_ART.shape(self, area, bend, low.lightened(0.6), _FORM.YELLOW.lightened(0.5) if lit() else low, edge.darkened(0.4), 1.8)
		if chosen:
			_ART.shape(self, area.grow(-2.0), bend, Color.TRANSPARENT, Color.TRANSPARENT, _FORM.YELLOW, 3.0)
		var face := ToonGui.suit_font()
		var middle := size.x * 0.5
		var room := area.size.x - 8.0
		var letters := px if big else int(px * 0.78)
		if not seen:
			_ART.write(self, "???", Vector2(middle, size.y * 0.14), letters, room, Color(_FORM.INK, 0.7), Color.TRANSPARENT, 0, 0.5, face)
			_ART.write(self, "?", Vector2(middle, size.y * 0.56), int(size.y * 0.46), room, edge.lightened(0.1), edge.darkened(0.35), int(size.y * 0.07))
			return
		var side := size.y * (0.53 if big else 0.54)
		var hub := Vector2(middle, size.y * (0.46 if big else 0.5))
		if head != null:
			draw_texture_rect(head, Rect2(hub - Vector2.ONE * side * 0.5 + Vector2(side * 0.04, side * 0.04), Vector2.ONE * side), false, Color(0.0, 0.0, 0.0, 0.3))
			draw_texture_rect(head, Rect2(hub - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
		_ART.write(self, _NAMES[index], Vector2(middle, size.y * (0.11 if big else 0.13)), letters, room, _FORM.INK, Color.TRANSPARENT, 0, 0.5, face)
		var star := size.y * (0.075 if big else 0.1)
		for at: int in tier:
			CogGallery._star(self, Vector2(area.position.x + star * 1.7, size.y * (0.3 + 0.2 * float(at))), star, _SILVER if at == 0 else _ART.GOLD)
		if held:
			var mark := Vector2(area.end.x - star * 1.9, size.y * 0.32)
			draw_circle(mark, star * 1.35, _FORM.INK, true, -1.0, true)
			draw_circle(mark, star * 1.1, _FORM.RED, true, -1.0, true)
			_ART.write(self, "!", mark, int(star * 1.9), star * 2.0, Color.WHITE)
		var words := "%d of %d" % [count, CogGallery._goal(index, count)]
		var ink := _FORM.INK
		if present >= 0:
			words = "%d present" % present
			ink = _FORM.RED.darkened(0.35)
		if big:
			var tube := Rect2(area.position.x + 9.0, size.y * 0.77, area.size.x - 18.0, size.y * 0.055)
			_ART.bar(self, tube, float(count) / float(CogGallery._goal(index, count)), 0.0, _FORM.GREEN if tier < 2 else _ART.GOLD)
		_ART.write(self, words, Vector2(middle, size.y * 0.89), letters, room, ink, Color.TRANSPARENT, 0, 0.5, face)


## What the toon knows about the chosen cog.
class Facts extends Control:
	var index := 0
	var count := 0
	var head: Texture2D
	var tint := _ALL_TINT
	var px := 14
	var foot := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if size.y < 8.0:
			return
		_ART.card(self, Rect2(Vector2.ZERO, size - Vector2(3.0, 5.0)), 14.0, tint, 4.0)
		var middle := size.x * 0.5
		var room := size.x - 22.0
		var by := size.y * 0.15
		var seen := count > 0
		@warning_ignore("integer_division")
		var dept := index / 8
		_ART.medal(self, Vector2(middle, by + 12.0), by, tint, head if seen else null, 0.1)
		if not seen:
			_ART.write(self, "?", Vector2(middle, by + 12.0), int(by * 1.2), room, Color.WHITE, _FORM.INK, int(by * 0.16))
		var y := by * 2.0 + 12.0 + px * 1.1
		_ART.fit(self, _NAMES[index] if seen else "???", Vector2(middle, y), int(px * 1.35), room, _FORM.INK)
		y += px * 1.35
		if not seen:
			_ART.fit(self, "Mystery %s" % _DEPT_ONE[dept], Vector2(middle, y), px, room, Color(_FORM.INK, 0.75))
			y += px * 2.4
			for line: String in ["Defeat this Cog once", "to find out who it is,", "how strong it is and", "how it attacks."]:
				_ART.fit(self, line, Vector2(middle, y), px, room, _FORM.INK)
				y += px * 1.4
			return
		var table := _RULES.attack_table(_CODES[index])
		var least := int(table.get("base", index % 8)) + 1
		_ART.fit(self, "%s, Levels %d to %d" % [_DEPT_ONE[dept], least, least + 4], Vector2(middle, y), px, room, _FORM.INK)
		y += px * 1.3
		_ART.fit(self, "%d to %d health" % [Cog.hp_for_level(least), Cog.hp_for_level(least + 4)], Vector2(middle, y), px, room, _FORM.INK)
		y += px * 1.35
		var tier := CogGallery._tier(index, count)
		var goal := CogGallery._goal(index, count)
		_ART.bar(self, Rect2(16.0, y - px * 0.3, size.x - 34.0, px * 0.6), float(count) / float(goal), 0.0, _FORM.GREEN if tier < 2 else _ART.GOLD)
		y += px * 1.35
		var words := "Both stars earned!"
		if tier < 2:
			words = "%d more for %s star" % [goal - count, "a" if tier == 0 else "a second"]
		_ART.fit(self, words, Vector2(middle, y), px, room, _FORM.GREEN.darkened(0.45))
		y += px * 1.7
		var attacks: Array = table.get("attacks", [])
		_ART.fit(self, "Attacks", Vector2(13.0, y), px, room * 0.6, tint.darkened(0.4), 0.0)
		_ART.fit(self, "Damage", Vector2(size.x - 15.0, y), px, room * 0.4, tint.darkened(0.4), 1.0)
		y += px * 0.75
		draw_line(Vector2(12.0, y), Vector2(size.x - 14.0, y), Color(tint, 0.6), 2.0, true)
		y += px * 0.75
		var step := minf(px * 1.3, (size.y - 10.0 - foot - y) / maxf(float(attacks.size()), 1.0))
		var letters := mini(int(px * 0.92), int(step))
		for item: Variant in attacks:
			if not (item is Dictionary):
				continue
			var hits: Array = (item as Dictionary).get("hp", [])
			var reach := ""
			if not hits.is_empty():
				reach = "%d" % int(hits.min()) if int(hits.min()) == int(hits.max()) else "%d to %d" % [int(hits.min()), int(hits.max())]
			_ART.fit(self, String((item as Dictionary).get("name", "")).trim_suffix("!"), Vector2(13.0, y), letters, room * 0.68, _FORM.INK, 0.0)
			_ART.fit(self, reach, Vector2(size.x - 15.0, y), letters, room * 0.32, _FORM.INK, 1.0)
			y += step


## The line under the cards: how the collection is going, and what the radar found.
class Foot extends Control:
	var words := ""
	var note := ""
	var full := 0.0
	var tint := _ALL_TINT
	var px := 14

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if size.y < 8.0:
			return
		_ART.fit(self, words, Vector2(4.0, size.y * 0.24), px, size.x - 8.0, _FORM.INK, 0.0)
		_ART.bar(self, Rect2(6.0, size.y * 0.49, size.x - 12.0, size.y * 0.13), full, 0.0, tint)
		_ART.fit(self, note, Vector2(4.0, size.y * 0.84), int(px * 0.92), size.x - 8.0, Color(_FORM.INK, 0.8), 0.0)


static func note(cog: String) -> void:
	var code := _resolve(cog)
	if code.is_empty():
		return
	var slot := ToonRoster.selected_index()
	if slot < 0 or slot >= ToonRoster.SLOT_COUNT:
		return
	var root := _read_file()
	var slots: Array = root.get("slots", [])
	while slots.size() < ToonRoster.SLOT_COUNT:
		slots.append({})
	var counts: Dictionary = slots[slot] if typeof(slots[slot]) == TYPE_DICTIONARY else {}
	counts[code] = int(counts.get(code, 0)) + 1
	slots[slot] = counts
	root["slots"] = slots
	_SAFE.write(_SAVE, JSON.stringify(root))


func _init() -> void:
	name = "Cogs"
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.name = "Title"
	title.text = "Cog Gallery"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(title)
	for dept in range(_ALL, _DEPTS.size()):
		var tab := _FORM.Tab.new("All Cogs" if dept == _ALL else _DEPT_NAMES[dept], _tint_of(dept))
		tab.picture = _FORM.icon("cogs") if dept == _ALL else _PARTS.DEPT_ICONS[_DEPTS[dept]]
		tab.pressed.connect(_open_tab.bind(dept))
		add_child(tab)
		_tabs.append(tab)
	_back.mouse_filter = MOUSE_FILTER_IGNORE
	_back.draw.connect(_draw_back)
	add_child(_back)
	for index in _CODES.size():
		var card := CogCard.new()
		card.index = index
		card.recolor(_tint_of(int(index / 8.0)))
		card.pressed.connect(_choose.bind(index))
		add_child(card)
		_cards.append(card)
	add_child(_facts)
	add_child(_foot)
	_radar.pressed.connect(func() -> void: _toggle_radar(_tab))
	add_child(_radar)
	_summon.tooltip_text = "Use a Cog Summons on this Cog."
	_summon.pressed.connect(func() -> void: _open_summon(_chosen[_tab]))
	add_child(_summon)


static func _tint_of(dept: int) -> Color:
	return _ALL_TINT if dept == _ALL else _PARTS.DEPT_TINTS[_DEPTS[dept]]


func layout(page_size: Vector2) -> void:
	_page = page_size
	_px = maxi(int(page_size.y * 0.029), 11)
	_place()


func _place() -> void:
	if _page.y < 2.0:
		return
	var tint := _tint_of(_tab)
	theme = _FORM.dress(tint, _px)
	var edge := _page.x * 0.018
	var wide := _page.x - edge * 2.0
	var tab_y := _page.y * 0.105
	var tab_h := _page.y * 0.118
	var gap := wide * 0.01
	var tab_w := (wide - gap * float(_tabs.size() + 1)) / float(_tabs.size())
	for at in _tabs.size():
		var tab := _tabs[at] as _FORM.Tab
		tab.put(Rect2(edge + gap + float(at) * (tab_w + gap), tab_y, tab_w, tab_h), _px)
		tab.choose(at - 1 == _tab)
	_back.position = Vector2(edge, tab_y + tab_h - 3.0)
	_back.size = Vector2(wide, _page.y * 0.985 - _back.position.y)
	_back.queue_redraw()
	var room := Rect2(_back.position + Vector2.ONE * 12.0, _back.size - Vector2.ONE * 24.0)
	var foot_h := _page.y * 0.1
	_foot.px = _px
	_foot.tint = _FORM.GREEN if _tab == _ALL else tint
	_facts.visible = _tab != _ALL
	_radar.visible = _tab != _ALL
	if _tab == _ALL:
		var cell := Vector2(room.size.x / 8.0, (room.size.y - foot_h) / 5.0)
		for index in _cards.size():
			var spot := Vector2(float(index % 8), floorf(index / 8.0))
			_seat(index, Rect2(room.position + spot * cell, cell - Vector2(4.0, 4.0)), false)
	else:
		var left := room.size.x * 0.665
		var cell := Vector2(left / 4.0, (room.size.y - foot_h) / 2.0)
		for index in _cards.size():
			_cards[index].visible = int(index / 8.0) == _tab
			if _cards[index].visible:
				var spot := Vector2(float(index % 4), floorf((index % 8) / 4.0))
				_seat(index, Rect2(room.position + spot * cell, cell - Vector2(6.0, 6.0)), true)
		var button_h := _page.y * 0.07
		_facts.position = room.position + Vector2(left + 2.0, 0.0)
		_facts.size = Vector2(room.size.x - left - 2.0, room.size.y)
		_facts.px = _px
		_summon.put(Rect2(_facts.position + Vector2(14.0, _facts.size.y - button_h - 14.0), Vector2(_facts.size.x - 30.0, button_h)), _px)
		_radar.put(Rect2(room.position.x + left * 0.7, room.end.y - foot_h * 0.84, left * 0.29, button_h), _px)
	_foot.position = Vector2(room.position.x, room.end.y - foot_h + 4.0)
	_foot.size = Vector2(room.size.x if _tab == _ALL else room.size.x * 0.665 * 0.68, foot_h - 4.0)
	_show()
	_layout_summon()


func _seat(index: int, area: Rect2, big: bool) -> void:
	_cards[index].visible = true
	_cards[index].big = big
	_cards[index].put(area, _px)


func _draw_back() -> void:
	var tint := _tint_of(_tab)
	var area := Rect2(Vector2.ZERO, _back.size)
	_ART.shape(_back, area.grow(-1.5), 14.0, tint.lightened(0.3), tint.darkened(0.05), _FORM.INK, 2.4)
	_ART.shape(_back, area.grow(-6.0), 10.0, Color.WHITE, _ART.PAPER.lerp(tint, 0.1))


func _open_tab(dept: int) -> void:
	if _tab == dept:
		return
	_tab = dept
	_place()


## A small card opens its department's tab at that cog.
func _choose(index: int) -> void:
	var dept := int(index / 8.0)
	_chosen[dept] = index
	if _tab != dept:
		_open_tab(dept)
	else:
		_show()


func refresh() -> void:
	_cancel_radar()
	_apply_counts()


func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or is_visible_in_tree():
		return
	if _cards.size() < _CODES.size():
		return
	_close_summon()
	_cancel_radar()


func _process(_delta: float) -> void:
	# One head a frame, so opening the page does not stop the game.
	if _waiting.is_empty() or not is_visible_in_tree():
		return
	var index: int = _waiting.pop_front()
	_cards[index].head = _mount_head(index)
	_cards[index].queue_redraw()
	if _tab != _ALL and _chosen[_tab] == index:
		_show()


func _apply_counts() -> void:
	_defeats = _counts()
	for dept in _DEPTS.size():
		_cog_ready[dept] = _stars(dept, 1) == 8
		_bldg_ready[dept] = _stars(dept, 2) == 8
	_waiting.clear()
	for index in _CODES.size():
		var card := _cards[index]
		card.count = int(_defeats.get(_CODES[index], 0))
		card.held = card.count > 0 and _holds(index)
		if card.count > 0 and card.head == null:
			_waiting.append(index)
	_show()


func _holds(index: int) -> bool:
	var dept := int(index / 8.0)
	for kind: String in ["single", "building", "invasion"]:
		if _REWARDS.has_summon(dept, index % 8, kind):
			return true
	return false


## How many cogs have at least this many stars. Every one counts for `_ALL`.
func _stars(dept: int, least: int) -> int:
	var total := 0
	for index in _CODES.size():
		if dept != _ALL and int(index / 8.0) != dept:
			continue
		if _tier(index, int(_defeats.get(_CODES[index], 0))) >= least:
			total += 1
	return total


func _met(dept: int) -> int:
	var total := 0
	for index in _CODES.size():
		if (dept == _ALL or int(index / 8.0) == dept) and int(_defeats.get(_CODES[index], 0)) > 0:
			total += 1
	return total


## Puts the newest numbers on the tab that is open.
func _show() -> void:
	for index in _cards.size():
		_cards[index].chosen = _tab != _ALL and _chosen[_tab] == index
		_cards[index].tooltip_text = _NAMES[index] if _tab == _ALL and _cards[index].count > 0 else ""
		_cards[index].queue_redraw()
	var many := _CODES.size() if _tab == _ALL else 8
	var stars := _stars(_tab, 1) + _stars(_tab, 2)
	_foot.words = "Met %d of %d      Stars %d of %d" % [_met(_tab), many, stars, many * 2]
	_foot.full = float(_met(_tab) + stars) / float(many * 3)
	if _tab == _ALL:
		var beaten := 0
		for code in _CODES:
			beaten += int(_defeats.get(code, 0))
		_foot.note = "%s defeated. Click a Cog to learn more about it." % ("1 Cog" if beaten == 1 else "%d Cogs" % beaten)
		_summon.visible = false
	else:
		var card := _cards[_chosen[_tab]]
		_facts.index = card.index
		_facts.count = card.count
		_facts.head = card.head
		_facts.tint = _tint_of(_tab)
		_summon.visible = card.held
		_facts.foot = _summon.size.y + 10.0 if card.held else 0.0
		_facts.queue_redraw()
		_foot.note = _radar_note(_tab)
		_radar.disabled = not _cog_ready[_tab] or _scanning[_tab]
		_radar.say("Scanning..." if _scanning[_tab] else ("Radar Off" if _radar_on[_tab] else "Cog Radar"))
		_radar.recolor(_FORM.RED if _radar_on[_tab] else _FORM.GREEN)
		_radar.tooltip_text = "Counts the %s on this street." % _DEPT_NAMES[_tab] if _cog_ready[_tab] else "Earn a star on every %s to wake the radar." % _DEPT_ONE[_tab]
		_radar.queue_redraw()
	_foot.queue_redraw()


func _radar_note(dept: int) -> String:
	if not _cog_ready[dept]:
		return "Radar wakes when all 8 have a star."
	if _building_count[dept] >= 0:
		return "%d %s on this street." % [_building_count[dept], "building" if _building_count[dept] == 1 else "buildings"]
	if not _bldg_ready[dept]:
		return "Earn every second star to count buildings."
	return "The radar counts Cogs and buildings."


func _toggle_radar(dept: int) -> void:
	if dept < 0 or dept >= _DEPTS.size() or not _cog_ready[dept] or _scanning[dept]:
		return
	if _radar_on[dept]:
		_scan_id[dept] += 1
		_radar_on[dept] = false
		_hide_dept(dept)
		_show()
		return
	_radar_on[dept] = true
	_scanning[dept] = true
	_scan_id[dept] += 1
	var token := _scan_id[dept]
	var present := _present(dept)
	var buildings := _buildings(dept)
	for col in 8:
		var index := dept * 8 + col
		get_tree().create_timer(_RADAR_DELAY * float(col), true).timeout.connect(_reveal_cog.bind(dept, index, present[index], token))
	get_tree().create_timer(_RADAR_DELAY * 8.0, true).timeout.connect(_finish_scan.bind(dept, buildings, token))
	_show()


func _reveal_cog(dept: int, index: int, count: int, token: int) -> void:
	if token != _scan_id[dept] or not _radar_on[dept]:
		return
	_cards[index].present = count
	_cards[index].queue_redraw()


func _finish_scan(dept: int, buildings: int, token: int) -> void:
	if token != _scan_id[dept] or not _radar_on[dept]:
		return
	_scanning[dept] = false
	if _bldg_ready[dept]:
		_building_count[dept] = buildings
	_show()


func _cancel_radar() -> void:
	for dept in _DEPTS.size():
		_scan_id[dept] += 1
		_radar_on[dept] = false
		_scanning[dept] = false
		_hide_dept(dept)


func _hide_dept(dept: int) -> void:
	_building_count[dept] = -1
	for col in 8:
		_cards[dept * 8 + col].present = -1
		_cards[dept * 8 + col].queue_redraw()


func _input(event: InputEvent) -> void:
	if _summon_dialog == null or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _summon_dialog.get_meta("kind", "") != "":
		_answer_summon(false)
		return
	_close_summon()


## The summons card: three choices, then "are you sure", then how it went.
func _open_summon(index: int) -> void:
	if index < 0 or index >= _CODES.size() or not _cards[index].held:
		return
	_close_summon()
	_summon_index = index
	var host := Control.new()
	host.name = "SummonDialog"
	host.mouse_filter = MOUSE_FILTER_STOP
	host.z_index = 80
	host.theme = theme
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.draw.connect(_draw_summon)
	host.resized.connect(_layout_summon)
	_summon_dialog = host
	var words := Label.new()
	words.name = "Words"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.mouse_filter = MOUSE_FILTER_IGNORE
	host.add_child(words)
	var dept := int(index / 8.0)
	for choice: Array in [["single", "Summon a Cog"], ["building", "Summon a Cog Building"], ["invasion", "Summon a Cog Invasion"]]:
		var kind := String(choice[0])
		var button := _add_push(host, kind, String(choice[1]), _FORM.YELLOW, _ask_summon.bind(kind))
		button.disabled = not _REWARDS.has_summon(dept, index % 8, kind)
	_add_push(host, "Yes", "Yes", _FORM.GREEN, _answer_summon.bind(true))
	_add_push(host, "No", "No", _FORM.RED, _answer_summon.bind(false))
	_add_push(host, "Close", "Close", _FORM.BLUE, _close_summon)
	_book().add_child(host)
	_step_summon("", "")


func _add_push(host: Control, called: String, words: String, color: Color, the_call: Callable) -> _FORM.Push:
	var button := _FORM.Push.new(words, color)
	button.name = called
	button.pressed.connect(the_call)
	host.add_child(button)
	return button


## With no words, the three choices. With a kind, the question about it. Otherwise the answer.
func _step_summon(words: String, kind: String) -> void:
	_summon_dialog.set_meta("kind", kind)
	(_summon_dialog.get_node("Words") as Label).text = words
	for choice: String in ["single", "building", "invasion"]:
		(_summon_dialog.get_node(choice) as Control).visible = words == ""
	for choice: String in ["Yes", "No"]:
		(_summon_dialog.get_node(choice) as Control).visible = kind != ""
	(_summon_dialog.get_node("Close") as Control).visible = kind == ""
	_layout_summon()


func _ask_summon(kind: String) -> void:
	if _summon_dialog == null:
		return
	var cog_name := _NAMES[_summon_index]
	var question := "Would you like to issue a summons to a %s?" % cog_name
	if kind == "building":
		question = "Would you like to summon a %s to a nearby Toon building?" % cog_name
	elif kind == "invasion":
		question = "Would you like to summon a %s invasion?" % cog_name
	_step_summon(question, kind)


func _answer_summon(yes: bool) -> void:
	if _summon_dialog == null:
		return
	var kind := String(_summon_dialog.get_meta("kind", ""))
	if kind == "":
		return
	if not yes:
		_step_summon("", "")
		return
	var code := _REWARDS.spend_summon(int(_summon_index / 8.0), _summon_index % 8, kind)
	var words := "Sorry, the Cog invasion has failed."
	if code == "success" and kind == "building":
		words = "You have successfully summoned the Cogs. A Shopkeeper has agreed to let them temporarily take over their building!"
	elif code == "success" and kind == "invasion":
		words = "You have successfully summoned the Cogs. It's an invasion!"
	elif code == "success":
		words = "You have successfully summoned the Cog."
	elif code == "busy":
		words = "A %s cannot be found now.  Try again when the Cog invasion is over." % _NAMES[_summon_index]
	elif code == "badlocation" and kind == "building":
		words = "Sorry, there are no Toon buildings nearby for the Cogs to take over."
	elif code == "badlocation":
		words = "Sorry, Cogs aren't allowed here.  Try somewhere else."
	_step_summon(words, "")
	_apply_counts()


func _summon_box() -> Rect2:
	var view := _summon_dialog.size
	var tall := view.y * 0.5
	var box := Vector2(minf(tall * 1.55, view.x * 0.94), tall)
	return Rect2((view - box) * 0.5, box)


func _draw_summon() -> void:
	if _summon_dialog == null:
		return
	var box := _summon_box()
	var tint := _tint_of(int(_summon_index / 8.0))
	_summon_dialog.draw_rect(Rect2(Vector2.ZERO, _summon_dialog.size), Color(0.0, 0.0, 0.0, 0.5))
	_ART.card(_summon_dialog, box, 22.0, tint, 6.0)
	_FORM.ribbon(_summon_dialog, "Issue a Cog Summons", Vector2(box.get_center().x, box.position.y + 4.0), int(box.size.y * 0.085), _FORM.RED)
	var by := box.size.y * 0.26
	var hub := box.position + box.size * Vector2(0.23, 0.47)
	_ART.medal(_summon_dialog, hub, by, tint, _cards[_summon_index].head, 0.1)
	_ART.fit(_summon_dialog, _NAMES[_summon_index], Vector2(hub.x, hub.y + by * 1.32), int(box.size.y * 0.065), box.size.x * 0.4, _FORM.INK)


func _layout_summon() -> void:
	if _summon_dialog == null or not _summon_dialog.has_node("Close"):
		return
	var box := _summon_box()
	var letters := int(box.size.y * 0.055)
	var left := box.position.x + box.size.x * 0.44
	var wide := box.size.x * 0.51
	var tall := box.size.y * 0.13
	var words := _summon_dialog.get_node("Words") as Label
	words.add_theme_font_size_override("font_size", int(letters * 1.1))
	words.position = Vector2(left, box.position.y + box.size.y * 0.16)
	var words_box := Vector2(wide, box.size.y * 0.52)
	words.size = words_box
	ToonGui.settle(words, words_box)
	var y := box.position.y + box.size.y * 0.2
	for choice: String in ["single", "building", "invasion"]:
		(_summon_dialog.get_node(choice) as _FORM.Push).put(Rect2(left, y, wide, tall), letters)
		y += tall * 1.32
	y = box.position.y + box.size.y * 0.78
	(_summon_dialog.get_node("Yes") as _FORM.Push).put(Rect2(left, y, wide * 0.47, tall), letters)
	(_summon_dialog.get_node("No") as _FORM.Push).put(Rect2(left + wide * 0.53, y, wide * 0.47, tall), letters)
	(_summon_dialog.get_node("Close") as _FORM.Push).put(Rect2(left + wide * 0.25, y, wide * 0.5, tall), letters)
	_summon_dialog.queue_redraw()


func _close_summon() -> void:
	_summon_index = -1
	if _summon_dialog != null and is_instance_valid(_summon_dialog):
		_summon_dialog.queue_free()
	_summon_dialog = null


func _book() -> Control:
	var node: Node = self
	while node != null:
		if node is ShtickerBook:
			return node as Control
		node = node.get_parent()
	return self


## suitListQuery for this street. An empty list is what the page shows with no planner.
func _present(dept: int) -> PackedInt32Array:
	var counts := PackedInt32Array()
	counts.resize(_CODES.size())
	var scene := get_tree().current_scene
	var suits := scene.get_node_or_null("StreetSuits") if scene != null else null
	if suits == null or not suits.has_method("roster"):
		return counts
	var listed: Variant = suits.call("roster")
	if not (listed is Array):
		return counts
	var rows: Array = listed
	for item in rows:
		if not (item is Dictionary):
			continue
		var cog: Variant = (item as Dictionary).get("cog", {})
		if not (cog is Dictionary):
			continue
		var index := _CODES.find(String((cog as Dictionary).get("code", "")))
		if index < dept * 8 or index >= dept * 8 + 8:
			continue
		counts[index] += 1
	return counts


## buildingListQuery. Suit, takeover, and clear-out count. A field office does not.
func _buildings(dept: int) -> int:
	var scene := get_tree().current_scene
	var suits := scene.get_node_or_null("StreetSuits") if scene != null else null
	if suits == null:
		return 0
	var district := int(suits.get("district_id"))
	var slug := String(suits.get("street_slug"))
	var snap := ToonNet.latest("buildings:%d:%s" % [district, slug])
	var raw: Variant = snap.get("rows", [])
	if not (raw is Array):
		return 0
	var forced := String(_HOLIDAYS.building_track(district))
	var total := 0
	for item in raw as Array:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if bool(row.get("cogdo", false)):
			continue
		var state := String(row.get("state", ""))
		if state != "suit" and state != "becoming" and state != "clearing":
			continue
		var track := forced if forced != "" else String(row.get("track", "c"))
		if _DEPTS.find(track) == dept:
			total += 1
	return total


## The head is a still picture, so it is only drawn once.
func _mount_head(index: int) -> Texture2D:
	if _heads.has(index):
		return _heads[index]
	var packed := load("res://assets/cogs/heads/%s.glb" % _CODES[index]) as PackedScene
	if packed == null:
		return null
	var port := SubViewport.new()
	port.transparent_bg = true
	port.own_world_3d = true
	port.size = Vector2i(224, 224)
	port.msaa_3d = Viewport.MSAA_4X
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(port)
	var stage := Node3D.new()
	port.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.1
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.2
	key.rotation_degrees = Vector3(-25.0, 180.0, 0.0)
	stage.add_child(key)
	var actor := packed.instantiate() as Node3D
	CogCloth.sharpen(actor)
	stage.add_child(actor)
	var holder := Node3D.new()
	stage.add_child(holder)
	_copy_head(actor, holder)
	stage.remove_child(actor)
	actor.free()
	var camera := Camera3D.new()
	camera.fov = 28.0
	camera.current = true
	camera.position = Vector3(0.0, 0.02, 2.05)
	stage.add_child(camera)
	_heads[index] = port.get_texture()
	return _heads[index]


func _copy_head(actor: Node3D, holder: Node3D) -> void:
	var merged := AABB()
	var found := false
	for node in actor.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var copy := mesh.duplicate() as MeshInstance3D
		copy.transform = _pose(mesh, actor)
		holder.add_child(copy)
		var box := copy.transform * copy.get_aabb()
		merged = box if not found else merged.merge(box)
		found = true
	if not found:
		return
	var center := merged.get_center()
	for child in holder.get_children():
		var placed := child as Node3D
		placed.position -= center
	var biggest := maxf(merged.size.x, maxf(merged.size.y, merged.size.z))
	if biggest < 0.001:
		biggest = 1.0
	holder.scale = Vector3.ONE / biggest


func _pose(mesh: Node3D, actor: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var node: Node = mesh
	while node is Node3D:
		xform = (node as Node3D).transform * xform
		if node == actor:
			break
		node = node.get_parent()
	return xform


static func _counts() -> Dictionary:
	var slot := ToonRoster.selected_index()
	if slot < 0:
		return {}
	var slots: Array = _read_file().get("slots", [])
	if slot >= slots.size() or typeof(slots[slot]) != TYPE_DICTIONARY:
		return {}
	return slots[slot]


static func _read_file() -> Dictionary:
	if not _SAFE.has(_SAVE):
		return {}
	var parsed: Variant = JSON.parse_string(_SAFE.read(_SAVE))
	if parsed is Dictionary:
		return parsed
	return {}


static func _resolve(cog: String) -> String:
	var key := cog.strip_edges().to_lower()
	if _CODES.has(key):
		return key
	var compact := key.replace(" ", "").replace(".", "").replace("-", "").replace("&", "").replace("\n", "")
	for index in _CODES.size():
		var the_name := _NAMES[index].to_lower().replace(" ", "").replace(".", "").replace("-", "").replace("&", "").replace("\n", "")
		if the_name == compact:
			return _CODES[index]
	return ""
