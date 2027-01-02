class_name DisguisePage
extends "res://scenes/shticker/book_sheet.gd"

## DisguisePage. The cog suit, one department to a tab. Sellbot opens first. A part you
## do not have yet is an empty outline. Beside the suit is the Cog it makes you, the pay
## toward the next promotion, and what is still missing. The boss rewards are at the end.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _DIR := "res://assets/gui/shticker/disguise/"
const _SAVE := "user://cog_disguise.json"
## The file is one record per toon. Older saves kept a single suit for the
## whole account; that suit stays with the toon who is playing when it is read.
static var _book: Dictionary = {}
static var _book_loaded := false
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _BADGE := preload("res://scenes/shticker/book_sheet.gd")
const _PICKER := preload("res://scenes/shticker/reward_picker.gd")
const _PART_NAMES: PackedStringArray = [
	"lUpleg", "lLowleg", "lShoe", "rUpleg", "rLowleg", "rShoe",
	"lShoulder", "rShoulder", "chest", "waist", "hip",
	"lUparm", "lLowarm", "lHand", "rUparm", "rLowarm", "rHand",
]
# suitDepts order: Bossbot, Lawbot, Cashbot, Sellbot, then our own Protobot.
## The letter ToonTasks use for each department, in the same order.
const DEPT_LETTERS := "clmsp"
const _DEPTS: PackedStringArray = ["Bossbot", "Lawbot", "Cashbot", "Sellbot", "Protobot"]
## The tabs follow the Taskline: Sellbot, Cashbot, Lawbot, Bossbot, Protobot. Saves use
## the order of `_DEPTS`, so only the places of the tabs change.
const _TASKLINE: PackedInt32Array = [3, 2, 1, 0, 4]
const _COGS: PackedStringArray = [
	"Flunky", "Pencil Pusher", "Yesman", "Micromanager", "Downsizer", "Head Hunter", "Corporate Raider", "The Big Cheese",
	"Bottom Feeder", "Bloodsucker", "Double Talker", "Ambulance Chaser", "Back Stabber", "Spin Doctor", "Legal Eagle", "Big Wig",
	"Short Change", "Penny Pincher", "Tightwad", "Bean Counter", "Number Cruncher", "Money Bags", "Loan Shark", "Robber Baron",
	"Cold Caller", "Telemarketer", "Name Dropper", "Glad Hander", "Mover & Shaker", "Two-Face", "The Mingler", "Mr. Hollywood",
	"Rough Draft", "Test Dummy", "Lab Rat", "Beta Tester", "Trial and Error", "Test Subject", "Think Tank", "Classified",
]
const _NEED: PackedInt32Array = [17, 14, 12, 10, 12]
const _MASKS: PackedInt32Array = [131071, 130175, 56447, 56411, 56447]
# MeritsPerLevel first tier for each department's lowest suit.
const _MERIT: PackedInt32Array = [100, 60, 40, 20, 40]
## Loaded when the page is made. Battles read this script for the suits, and that one
## reads the battle scripts, so neither can wait for the other.
const _DEV_PARTS := "res://scenes/shticker/dev_parts.gd"
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _HENCHMEN := preload("res://scenes/cogs/henchmen.gd")
const _CURRENCY: PackedStringArray = [
	"You got %d Stock Options.",
	"You earned %d jury notices.",
	"You got %d Cogbucks.",
	"You got %d Sellbot merits.",
	"You got %d schematics.",
]
const _DEPT_LETTER: PackedStringArray = ["c", "l", "m", "s", "p"]
const _MONEY_NAMES: PackedStringArray = ["Stock Options", "Jury Notices", "Cogbucks", "Merits", "Schematics"]
## Where the pay for a finished suit comes from.
const _PAY_FROM: PackedStringArray = ["Bossbot Cog Golf Courses", "Lawbot D.A. Offices", "Cashbot Mints", "Sellbot Factories", "Protobot buildings"]
const _HEADS: PackedStringArray = [
	"f", "p", "ym", "mm", "ds", "hh", "cr", "tbc",
	"bf", "b", "dt", "ac", "bs", "sd", "le", "bw",
	"sc", "pp", "tw", "bc", "nc", "mb", "ls", "rb",
	"cc", "tm", "nd", "gh", "ms", "tf", "m", "mh",
	"rd", "td", "lr", "bt", "te", "ts", "tk", "cl",
]
## Where the suit is drawn in the original art, so every piece lands on the body.
const _SUIT := Rect2(-1.25, -0.84, 0.69, 1.46)

var _parts: Array[int] = [0, 0, 0, 0, 0]
var _merits: Array[int] = [0, 0, 0, 0, 0]
var _types: Array[int] = [0, 0, 0, 0, 0]
var _levels: Array[int] = [0, 0, 0, 0, 0]
## One row for each piece of the suit: its name, its place, and its two pictures.
var _pieces: Array[Dictionary] = []
var _suit: Sketch
var _facts: Sketch
var _shot: Node
var _unite: Reward
var _summon: Reward
var _picker: _PICKER
var _slips: Sketch
var _sprockets: Sketch
## Whose head the suit shows. The one in use has the gold rim.
var _own_head: FORM.Push
var _suit_head: FORM.Push


func _init() -> void:
	var parts: GDScript = load(_DEV_PARTS)
	_shot = parts.HeadShot.new()
	var rows: Array = []
	for dept: int in _DEPTS.size():
		var letter := _DEPT_LETTER[dept]
		rows.append([_DEPTS[dept], parts.DEPT_ICONS[letter], parts.DEPT_TINTS[letter], "%s Disguise" % _DEPTS[dept]])
	tab_order = _TASKLINE
	build("CogDisguise", rows)
	_load_art()
	_suit = Sketch.new(_draw_suit)
	add_child(_suit)
	_facts = Sketch.new(_draw_facts)
	add_child(_facts)
	add_child(_shot)
	_unite = _reward("Unite", "shout", FORM.GREEN, "Help every Toon near you", "Beat the C.F.O. to win one", false)
	_summon = _reward("Summon", "summons", Color(0.98, 0.6, 0.16), "Call Cogs to your street", "Beat the Chief Justice to win one", true)
	_slips = Sketch.new(_draw_slips)
	add_child(_slips)
	_sprockets = Sketch.new(_draw_sprockets)
	add_child(_sprockets)
	_own_head = _head_button("Toon Head", false)
	_suit_head = _head_button("Cog Head", true)
	open_tab(_SELLBOT)


func _head_button(words: String, cog: bool) -> FORM.Push:
	var made := FORM.Push.new(words)
	made.pressed.connect(func() -> void:
		choose_head(cog)
		fill())
	add_child(made)
	return made


func _reward(words: String, picture: String, color: Color, does: String, none: String, summons: bool) -> Reward:
	var made := Reward.new(words, color)
	made.picture = FORM.icon(picture)
	made.does = does
	made.none = none
	made.pressed.connect(_open_picker.bind(summons))
	add_child(made)
	return made


## The window covers the whole book, so it goes on the book and not on this page.
func _open_picker(summons: bool) -> void:
	_close_picker()
	_picker = _PICKER.new(summons, _COGS, _HEADS, tab)
	_picker.spent.connect(fill)
	var book: Node = self
	while book.get_parent() is Control and not (book is ShtickerBook):
		book = book.get_parent()
	book.add_child(_picker)


func _close_picker() -> void:
	if is_instance_valid(_picker):
		_picker.queue_free()
	_picker = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_close_picker()


func seat() -> void:
	var left := room.size.x * 0.4
	var foot := px * 4.5
	var note := px * 3.3
	_suit.put(Rect2(room.position, Vector2(left, room.size.y)))
	var each := (left - 27.0) * 0.5
	var row := room.end.y - px * 5.4
	_own_head.put(Rect2(room.position.x + 10.0, row, each, px * 2.2), px)
	_suit_head.put(Rect2(room.position.x + 14.0 + each, row, each, px * 2.2), px)
	var x := room.position.x + left + 6.0
	var wide := room.size.x - left - 6.0
	_facts.put(Rect2(x, room.position.y, wide, room.size.y - foot - note - 2.0))
	var half := wide * 0.5 - 3.0
	_slips.put(Rect2(x, room.end.y - foot - note, half, note - 5.0))
	_sprockets.put(Rect2(x + half + 6.0, room.end.y - foot - note, half, note - 5.0))
	_unite.put(Rect2(x, room.end.y - foot, half, foot), px)
	_summon.put(Rect2(x + half + 6.0, room.end.y - foot, half, foot), px)


func fill() -> void:
	_load_save()
	_unite.hold(_REWARDS.unite_count())
	_summon.hold(_REWARDS.summon_count())
	for button: FORM.Push in [_own_head, _suit_head]:
		var used := (button == _suit_head) == cog_head()
		button.mark(used)
		button.recolor(FORM.YELLOW if used else FORM.GREY.lightened(0.35))
	for sketch: Sketch in [_suit, _facts, _slips, _sprockets]:
		sketch.queue_redraw()


## Every piece keeps the spot it has in the original picture of the suit.
func _load_art() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_DIR + "layout.json"))
	if not (parsed is Array):
		return
	var spots := {}
	for row: Variant in parsed:
		if row is Dictionary and String((row as Dictionary).get("parent", "")) == "robot":
			var low: Array = row["low"]
			var high: Array = row["high"]
			spots[String(row["name"])] = Rect2(float(low[0]), -float(high[2]), float(high[0]) - float(low[0]), float(high[2]) - float(low[2]))
	for part: String in ["face"] + Array(_PART_NAMES):
		if spots.has(part):
			_pieces.append({
				"name": part, "at": spots[part],
				"on": load(_DIR + "robot_%s.png" % part), "off": load(_DIR + "robot_hole_%s.png" % part),
			})


func _draw_suit(on: Sketch) -> void:
	_panel(on)
	var y := px * 1.6
	line(on, "Cog Suit", y, int(px * 1.25))
	var view := Rect2(10.0, px * 2.6, on.size.x - 23.0, on.size.y - px * 8.4)
	ART.shape(on, view, 10.0, Color(0.36, 0.4, 0.5), Color(0.2, 0.22, 0.3), FORM.INK, 2.4)
	var by := minf((view.size.x - 14.0) / _SUIT.size.x, (view.size.y - 14.0) / _SUIT.size.y)
	var from := view.get_center() - _SUIT.get_center() * by
	var owned := _parts[tab]
	for piece: Dictionary in _pieces:
		var spot: Rect2 = piece["at"]
		var area := Rect2(from + spot.position * by, spot.size * by)
		var bit := _PART_NAMES.find(String(piece["name"]))
		if bit < 0 or _shows(owned, bit):
			on.draw_texture_rect(piece["on"] as Texture2D, area, false, tint().lightened(0.5) * 1.4)
		else:
			on.draw_texture_rect(piece["off"] as Texture2D, area, false, Color(0.75, 0.8, 0.95, 0.5))
	var have := part_count(tab)
	y = on.size.y - px * 2.35
	ART.fit(on, "All parts found!" if have.x >= have.y else "%d of %d parts" % [have.x, have.y], Vector2(on.size.x * 0.5, y), int(px * 1.05), on.size.x - 24.0, FORM.INK)
	ART.bar(on, Rect2(14.0, y + px * 0.8, on.size.x - 31.0, px * 0.6), float(have.x) / float(maxi(have.y, 1)), 0.0, FORM.GREEN if have.x >= have.y else tint())


## Some suits have fewer, bigger parts. One of those brings the pieces after it along.
func _shows(owned: int, wanted: int) -> bool:
	var mask := _MASKS[tab]
	var carry := false
	for bit: int in wanted + 1:
		if (mask & (1 << bit)) != 0:
			carry = (owned & (1 << bit)) != 0
	return carry


func _panel(on: Sketch) -> void:
	panel(on, tint())


func _draw_facts(on: Sketch) -> void:
	_panel(on)
	var cog := tab * 8 + clampi(_types[tab], 0, 7)
	var side := minf(on.size.y * 0.31, on.size.x * 0.3)
	var frame := Rect2(12.0, 12.0, side, side)
	ART.shape(on, frame, 8.0, tint().lightened(0.7), tint().lightened(0.25), FORM.INK, 2.2)
	var face: Texture2D = _shot.call("of", _HEADS[cog])
	if face != null:
		on.draw_texture_rect(face, frame.grow(-4.0), false)
	else:
		mystery(on, frame.get_center(), side * 0.6, tint())
	var x := side + 24.0
	var wide := on.size.x - x - 18.0
	ART.fit(on, _COGS[cog], Vector2(x, 12.0 + side * 0.17), int(px * 1.4), wide, FORM.INK, 0.0)
	ART.fit(on, "Level %d" % (_levels[tab] + 1), Vector2(x, 12.0 + side * 0.45), int(px * 1.1), wide, tint().darkened(0.45), 0.0)
	# The eight Cogs of the department. The suit has been each of the filled ones.
	var step := wide / 8.0
	for index: int in 8:
		var hub := Vector2(x + step * (float(index) + 0.5), 12.0 + side * 0.79)
		var by := minf(step * 0.36, px * 0.62)
		on.draw_circle(hub, by, FORM.INK, true, -1.0, true)
		on.draw_circle(hub, by - 1.8, tint() if index <= _types[tab] else Color(0.86, 0.87, 0.92), true, -1.0, true)
		if index == _types[tab]:
			on.draw_circle(hub, by * 0.36, FORM.YELLOW, true, -1.0, true)
	var y := side + 12.0 + px * 1.3
	rule(on, y - px * 0.5, tint())
	y += px * 0.6
	y = _draw_pay(on, y)
	_draw_plan(on, Rect2(14.0, y, on.size.x - 31.0, on.size.y - y - 10.0))


func _draw_pay(on: Sketch, top: float) -> float:
	var need := _need(tab, _types[tab], _levels[tab])
	var have := _merits[tab]
	var complete := suit_complete(tab)
	var the_ready := need <= 0 or have >= need
	var y := pair(on, _MONEY_NAMES[tab], "Full" if the_ready else "%d of %d" % [have, need], top, int(px * 1.05))
	ART.bar(on, Rect2(14.0, y - px * 0.45, on.size.x - 31.0, px * 0.8), 1.0 if the_ready else float(have) / float(need), 0.0, FORM.GREEN if the_ready else FORM.YELLOW)
	y += px * 1.35
	if not complete:
		return line(on, "Finish the suit to earn %s." % _MONEY_NAMES[tab], y, px, Color(FORM.INK, 0.75))
	if suit_maxed(tab):
		return line(on, "No promotions left. You made it!", y, int(px * 1.15), FORM.GREEN.darkened(0.4))
	if the_ready:
		return line(on, "Ready for Promotion!", y, int(px * 1.25), FORM.GREEN.darkened(0.4))
	return line(on, "%d more until your promotion" % (need - have), y, px)


## What to do next: the parts still missing, or the suit that comes after this one.
func _draw_plan(on: Sketch, area: Rect2) -> void:
	var words := ""
	if not suit_complete(tab):
		var missing := PackedStringArray()
		for bit: int in _PART_NAMES.size():
			var flag := 1 << bit
			if (_MASKS[tab] & flag) != 0 and (_parts[tab] & flag) == 0:
				missing.append(_part_label(flag))
		var more := missing.size() - 6
		words = "Still missing: %s%s." % [", ".join(missing.slice(0, 6)), " and %d more" % more if more > 0 else ""]
	elif suit_maxed(tab):
		words = "This is the best %s suit there is!" % _DEPTS[tab]
	else:
		var next := next_suit(tab)
		words = "Next suit: %s, Level %d.\nEarn %s in %s." % [_COGS[tab * 8 + int(next["type"])], int(next["level"]) + 1, _MONEY_NAMES[tab], _PAY_FROM[tab]]
	prose(on, words, area, px)


## Pink Slips are used from the battle menu, so this is a card and not a button.
func _draw_slips(on: Sketch) -> void:
	var slips := _REWARDS.pink_slips()
	_draw_stock(on, "slip", "Pink Slip" if slips == 1 else "Pink Slips", "Fire a Cog in battle" if slips > 0 else "Beat the C.E.O. for these", slips, Color(1.0, 0.55, 0.75))


func _draw_sprockets(on: Sketch) -> void:
	var count := _REWARDS.sprockets()
	_draw_stock(on, "sprocket", "Sprocket" if count == 1 else "Sprockets", "Won at Field Offices", count, Color(0.98, 0.76, 0.36))


## A small card with a picture, a name, where it is from or what it does, and how many.
func _draw_stock(on: Sketch, picture: String, called: String, words: String, count: int, color: Color) -> void:
	var some := count > 0
	var area := Rect2(1.5, 1.5, on.size.x - 3.0, on.size.y - 3.0)
	var face := color if some else Color(0.8, 0.78, 0.84)
	ART.shape(on, area, 10.0, face.lightened(0.75), face.lightened(0.3), face.darkened(0.45), 2.0)
	var middle := area.get_center().y
	var side := minf(area.size.y * 0.8, area.size.x * 0.22)
	on.draw_texture_rect(FORM.icon(picture), Rect2(area.position.x + 6.0, middle - side * 0.5, side, side), false, Color(1.0, 1.0, 1.0, 1.0 if some else 0.5))
	var ink := Color(FORM.INK, 1.0 if some else 0.65)
	var x := area.position.x + side + 11.0
	var end := area.end.x - 7.0
	var top := area.position.y + area.size.y * 0.31
	if some:
		# There is no most for Sprockets, so the sign grows with the number.
		var letters := int(px * 1.05)
		var wide := maxf(ToonGui.font().get_string_size(str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + px * 0.9, px * 1.7)
		var badge := Rect2(end - wide, top - px * 0.72, wide, px * 1.44)
		ART.shape(on, badge, px * 0.72, FORM.YELLOW.lightened(0.35), FORM.YELLOW, FORM.INK, 2.0)
		ART.fit(on, str(count), badge.get_center(), letters, wide, FORM.INK)
		ART.fit(on, called, Vector2(x, top), int(px * 1.15), badge.position.x - x - 4.0, ink, 0.0)
	else:
		ART.fit(on, called, Vector2(x, top), int(px * 1.15), end - x, ink, 0.0)
	ART.fit(on, words, Vector2(x, area.position.y + area.size.y * 0.74), int(px * 0.88), end - x, Color(ink, ink.a * 0.85), 0.0)


## A big button for a boss reward: its picture, what it does, and how many there are.
class Reward extends FORM.Press:
	var picture: Texture2D
	var does := ""
	var none := ""
	var count := 0

	func hold(have: int) -> void:
		count = have
		disabled = have <= 0
		mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
		queue_redraw()

	func _draw() -> void:
		if size.y < 8.0:
			return
		var face := tint.lerp(FORM.GREY, 0.75).lightened(0.35) if disabled else (tint.lightened(0.2) if lit() else tint)
		var drop := size.y * 0.06
		var area := Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0 - drop)
		if sunk():
			area.position.y += drop * 0.8
		else:
			ART.shape(self, Rect2(area.position + Vector2(0.0, drop), area.size), 12.0, face.darkened(0.4), face.darkened(0.4), FORM.INK, 1.5)
		ART.shape(self, area, 12.0, face.lightened(0.55), face, FORM.INK, 2.4)
		var side := minf(area.size.y * 0.74, area.size.x * 0.3)
		var hub := Vector2(area.position.x + side * 0.68, area.get_center().y)
		draw_circle(hub, side * 0.54, FORM.INK, true, -1.0, true)
		draw_circle(hub, side * 0.54 - 2.0, Color(0.93, 0.93, 0.95) if disabled else Color.WHITE, true, -1.0, true)
		draw_texture_rect(picture, Rect2(hub - Vector2(side, side) * 0.38, Vector2(side, side) * 0.76), false, Color(1.0, 1.0, 1.0, 0.45 if disabled else 1.0))
		var x := hub.x + side * 0.66
		var ink := Color(FORM.INK, 0.65 if disabled else 1.0)
		var badge := 0.0 if disabled else px * 2.3
		ART.fit(self, caption, Vector2(x, area.position.y + area.size.y * 0.26), int(px * 1.3), area.end.x - x - badge - 4.0, ink, 0.0)
		# The second line is long, so it is cut in two near its middle.
		var words := none if disabled else does
		var split := words.find(" ", int(words.length() * 0.45))
		var y := area.position.y + area.size.y * 0.57
		for part: String in [words.left(split), words.substr(split + 1)]:
			ART.fit(self, part, Vector2(x, y), int(px * 0.88), area.end.x - x - 8.0, ink, 0.0)
			y += px * 1.05
		if count > 0:
			_BADGE.count_badge(self, Vector2(area.end.x - px * 1.4, area.position.y + px * 1.4), px, count)


static func grant_notices(amount: int) -> int:
	# PromotionManagerAI pays jury notices only for a finished Lawbot suit.
	# This book stores the first promotion tier, so the meter stops at 60.
	if amount <= 0:
		return 0
	var record := _read_disk()
	var parts := _dept_row(record.get("parts", []))
	var merits := _dept_row(record.get("merits", []))
	if (int(parts[1]) & _MASKS[1]) != _MASKS[1]:
		return 0
	var have := int(merits[1])
	var filled := mini(have + amount, promotion_cap(1))
	var gained := filled - have
	if gained <= 0:
		return 0
	merits[1] = filled
	record["parts"] = parts
	record["merits"] = merits
	if not record.has("types"):
		record["types"] = [0, 0, 0, 0, 0]
	if not record.has("levels"):
		record["levels"] = [0, 0, 0, 0, 0]
	_write_disk(record)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		var page := tree.root.find_child("CogDisguise", true, false)
		if page != null and page.has_method("reload_notices"):
			page.call("reload_notices")
	return gained


func reload_notices() -> void:
	fill()


func _load_save() -> void:
	_parts = [0, 0, 0, 0, 0]
	_merits = [0, 0, 0, 0, 0]
	_types = [0, 0, 0, 0, 0]
	_levels = [0, 0, 0, 0, 0]
	var record := _read_disk()
	_read_row(_parts, record.get("parts", []))
	_read_row(_merits, record.get("merits", []))
	_read_row(_types, record.get("types", []))
	_read_row(_levels, record.get("levels", []))


func _read_row(into: Array[int], raw: Variant) -> void:
	if typeof(raw) != TYPE_ARRAY:
		return
	var values: Array = raw
	for index in mini(into.size(), values.size()):
		into[index] = int(values[index])


## CogSuitManagerAI.recoverPart for a full Sellbot suit, then merits.
## Merits count only once every required part is in. The page's first
## Sellbot promotion is 20 merits, so the dial stops there.
const _SELLBOT := 3
const _PART_GROUPS: PackedInt32Array = [7, 56, 1984, 14336, 114688]


static func grant_factory(levels: Array, kind: int = 0) -> String:
	var lines: PackedStringArray = []
	for label in grant_parts(11500 + 100 * kind):
		lines.append("You recovered a Sellbot %s." % label)
	var terms := factory_terms(levels, kind)
	var paid := recover_merits(terms[0], terms[1], terms[2])
	if paid != "":
		lines.append(paid)
	return "\n".join(lines)


## How many suit parts a win in each Cog facility hands over. The four in an HQ make a
## whole suit, and the harder ones give more. A finished suit is paid in Merits instead.
const PARTS_PAID: Dictionary = {
	11500: 1, 11600: 2, 11700: 3, 11800: 4,
	12500: 2, 12600: 3, 12700: 3, 12800: 4,
	13300: 3, 13400: 3, 13500: 4, 13600: 4,
	10500: 4, 10600: 4, 10800: 4, 10700: 5,
	14600: 2, 14200: 3, 14300: 3, 14400: 4,
}


## The names of the parts, in the order they came.
static func grant_parts(zone: int) -> PackedStringArray:
	var got: PackedStringArray = []
	var dept: int = {10: 0, 13: 1, 12: 2, 11: 3, 14: 4}.get(floori(zone / 1000.0), -1)
	if dept < 0:
		return got
	var record := _read_disk()
	var parts := _dept_row(record.get("parts", []))
	for _index: int in int(PARTS_PAID.get(zone, 0)):
		var bit := _next_part(int(parts[dept]), dept)
		if bit == 0:
			break
		parts[dept] = int(parts[dept]) | bit
		got.append(_part_label(bit))
		_gained_parts.append("%s %s" % [_DEPTS[dept], _part_label(bit)])
	if not got.is_empty():
		record["parts"] = parts
		_keep_suit_rows(record)
		_write_disk(record)
	return got


## PromotionManagerAI.recoverMerits for a Cashbot mint. No suit part. Cogbucks
## are paid only when the Cashbot suit is already complete. DistributedMintBattleAI
## adds MintCogBuckRewards on every battle the toons win.
const _CASHBOT := 2


static func grant_mint(levels: Array, mint_id: int) -> String:
	var terms := mint_terms(levels, mint_id)
	return recover_merits(terms[0], terms[1], terms[2])


## The Cogs that count, what each is multiplied by, and the bonus on top.
static func mint_terms(levels: Array, mint_id: int) -> Array:
	var mult := 2.0
	var bonus := 8
	if mint_id == 12600:
		mult = 2.5
		bonus = 14
	elif mint_id == 12700:
		mult = 3.0
		bonus = 20
	elif mint_id == 12800:
		mult = 3.5
		bonus = 26
	return [_dept_cogs(levels, _CASHBOT), mult, [0, 0, bonus, 0]]


## PromotionManagerAI.recoverMerits for a Bossbot country club. Stock options
## are paid only when the Bossbot suit is already complete. The first promotion
## on this page stops at 100. The course bonus is the Club President.
const _BOSSBOT := 0


static func grant_part(dept: int, bit: int) -> void:
	if dept < 0 or dept >= _DEPTS.size() or bit == 0:
		return
	var record := _read_disk()
	var parts := _dept_row(record.get("parts", []))
	parts[dept] = int(parts[dept]) | bit
	record["parts"] = parts
	if not record.has("merits"):
		record["merits"] = _dept_row(record.get("merits", []))
	if not record.has("types"):
		record["types"] = [0, 0, 0, 0, 0]
	if not record.has("levels"):
		record["levels"] = [0, 0, 0, 0, 0]
	_write_disk(record)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		var page := tree.root.find_child("CogDisguise", true, false)
		if page != null and page.has_method("reload_notices"):
			page.call("reload_notices")


static func course_terms(levels: Array, course_id: int, president: bool) -> Array:
	var mult := 2.0
	var bonus := 8
	if course_id == 10600:
		mult = 2.5
		bonus = 14
	elif course_id == 10700:
		mult = 3.0
		bonus = 20
	elif course_id == 10800:
		mult = 2.75
		bonus = 17
	var extra: Array = [0, 0, 0, 0, 0]
	if president:
		extra[_BOSSBOT] = bonus
	return [_dept_cogs(levels, _BOSSBOT), mult, extra]


## The harder Factories pay a little more for each Cog.
static func factory_terms(levels: Array, kind: int = 0) -> Array:
	return [_dept_cogs(levels, _SELLBOT), 4.0 + 0.5 * kind, []]


## PromotionManagerAI.recoverMerits. Street battles use a multiplier of 1.
## A cog building floor uses 1 + floor * 0.5. A version 2.0 cog is doubled
## before that multiplier, and an invasion doubles the multiplier. The flat
## facility bonus in extra is not multiplied.
static func recover_merits(cogs: Array, multiplier: float = 1.0, extra: Array = []) -> String:
	var record := _read_disk()
	var parts := _dept_row(record.get("parts", []))
	var merits := _dept_row(record.get("merits", []))
	var gained := count_merits(cogs, multiplier, extra, parts)
	var lines: PackedStringArray = []
	var changed := false
	for dept in _DEPTS.size():
		if gained[dept] <= 0 or not _wearing(parts, dept):
			continue
		var before := int(merits[dept])
		merits[dept] = mini(before + gained[dept], promotion_cap(dept))
		var added := int(merits[dept]) - before
		if added <= 0:
			continue
		changed = true
		trip_pay[dept] += added
		_gained_merits.append({
			"dept": dept,
			"before": before,
			"added": added,
			"after": int(merits[dept]),
			"cap": promotion_cap(dept),
		})
		lines.append(_CURRENCY[dept] % added)
	if not changed:
		return ""
	record["merits"] = merits
	record["parts"] = parts
	_keep_suit_rows(record)
	_write_disk(record)
	_reload_page()
	return "\n".join(lines)


## What each department has paid since this trip into a facility began.
static var trip_pay: Array[int] = [0, 0, 0, 0, 0]


## How many parts of a suit are found, and how many it takes.
static func part_count(dept: int) -> Vector2i:
	var parts := _dept_row(_read_disk().get("parts", []))
	var have := int(parts[dept]) & int(_MASKS[dept])
	var found := 0
	while have != 0:
		found += have & 1
		have = have >> 1
	return Vector2i(found, _NEED[dept])


## The sum behind recover_merits. Nothing is saved here.
static func count_merits(cogs: Array, multiplier: float, extra: Array, parts: Array) -> Array[int]:
	var gained: Array[int] = [0, 0, 0, 0, 0]
	var the_scale := multiplier
	if _HOLIDAYS.invading():
		the_scale *= 2.0
	for item in cogs:
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		if bool(cog.get("virtual", false)):
			continue
		var dept := _dept_of(cog.get("dept", ""))
		if dept < 0 or not _wearing(parts, dept):
			continue
		var points := _py_round(float(cog.get("level", 1)) * 0.5)
		if bool(cog.get("henchman", false)):
			points = _HENCHMEN.merits(points)
		if _was_v2(cog):
			points *= 2
		gained[dept] += _py_round(float(points) * the_scale)
	for dept in mini(extra.size(), _DEPTS.size()):
		var bonus := int(extra[dept])
		if bonus > 0 and _wearing(parts, dept):
			gained[dept] += bonus
	# A guild's booster doubles all of it, the bonus too, and the Toon's own boost adds to that.
	for dept in gained.size():
		gained[dept] = roundi(gained[dept] * preload("res://scenes/guilds/guild_boosts.gd").times("promotion") * preload("res://scenes/quests/toon_boosts.gd").promotion(dept))
	return gained


static func _dept_cogs(levels: Array, dept: int) -> Array:
	var cogs: Array = []
	for level in levels:
		if level is Dictionary:
			var row := (level as Dictionary).duplicate()
			row["dept"] = _DEPT_LETTER[clampi(dept, 0, _DEPTS.size() - 1)]
			cogs.append(row)
		else:
			cogs.append({"dept": _DEPT_LETTER[clampi(dept, 0, _DEPTS.size() - 1)], "level": int(level)})
	return cogs


static func _dept_of(raw: Variant) -> int:
	if raw is int or raw is float:
		var index := int(raw)
		return index if index >= 0 and index < _DEPTS.size() else -1
	var text := String(raw)
	match text:
		"c", "boss", "bossbot":
			return 0
		"l", "law", "lawbot":
			return 1
		"m", "cash", "cashbot":
			return 2
		"s", "sell", "sellbot":
			return 3
		"p", "proto", "protobot":
			return 4
	return -1


static func _wearing(parts: Array, dept: int) -> bool:
	if dept < 0 or dept >= _MASKS.size():
		return false
	var mask := int(_MASKS[dept])
	return (int(parts[dept]) & mask) == mask


static func _was_v2(cog: Dictionary) -> bool:
	return bool(cog.get("v2", false)) or bool(cog.get("had_revives", false)) or int(cog.get("revives", 0)) > 0


static func _keep_suit_rows(record: Dictionary) -> void:
	if not record.has("merits"):
		record["merits"] = [0, 0, 0, 0, 0]
	if not record.has("types"):
		record["types"] = [0, 0, 0, 0, 0]
	if not record.has("levels"):
		record["levels"] = [0, 0, 0, 0, 0]


static func _reload_page() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var page := tree.root.find_child("CogDisguise", true, false)
	if page != null and page.has_method("reload_notices"):
		page.call("reload_notices")


static func _next_part(have: int, dept: int = _SELLBOT) -> int:
	var mask := int(_MASKS[dept])
	for group in _PART_GROUPS:
		var missing := (mask & int(group)) & ~have
		if missing == 0:
			continue
		return missing & -missing
	return 0


## CogDisguiseGlobals.isSuitComplete. Every part bit in that department's
## mask has to be set. The Chief Justice lobby door checks the Lawbot suit.
## cogTypes and cogLevels for one department. The elevator uses these when the suit is finished.
static func suit_progress(dept: int) -> Dictionary:
	if dept < 0 or dept >= _DEPTS.size():
		return {"type": 0, "level": 0}
	var record := _read_disk()
	var types := _dept_row(record.get("types", []))
	var levels := _dept_row(record.get("levels", []))
	return {"type": int(types[dept]), "level": int(levels[dept])}


static func take_reward() -> Dictionary:
	var result := {"parts": _gained_parts.duplicate(), "merits": _gained_merits.duplicate()}
	_gained_parts = []
	_gained_merits = []
	return result


static func meter(dept: int) -> Dictionary:
	if dept < 0 or dept >= _DEPTS.size():
		return {"have": 0, "cap": 0, "complete": false}
	var record := _read_disk()
	var merits := _dept_row(record.get("merits", []))
	return {
		"have": int(merits[dept]),
		"cap": promotion_cap(dept),
		"complete": suit_complete(dept),
	}


static func suit_complete(dept: int) -> bool:
	if dept < 0 or dept >= _MASKS.size():
		return false
	var parts := _dept_row(_read_disk().get("parts", []))
	var have := int(parts[dept])
	var mask := int(_MASKS[dept])
	return (have & mask) == mask


## Every part, and the last Cog in the department at level 50.
static func suit_maxed(dept: int) -> bool:
	var suit := suit_progress(dept)
	return suit_complete(dept) and int(suit["type"]) >= 7 and int(suit["level"]) >= 49


static func _suit_complete(have: int) -> bool:
	var mask := int(_MASKS[_SELLBOT])
	return (have & mask) == mask


static func _part_label(bit: int) -> String:
	var names: PackedStringArray = [
		"upper left leg", "lower left leg", "left foot",
		"upper right leg", "lower right leg", "right foot",
		"left shoulder", "right shoulder", "chest", "health meter", "pelvis",
		"upper left arm", "lower left arm", "left hand",
		"upper right arm", "lower right arm", "right hand",
	]
	var flag := 1
	for label in names:
		if bit == flag:
			return label
		flag = flag << 1
	return "suit part"


static func _py_round(value: float) -> int:
	var base := int(value)
	var frac := value - float(base)
	if frac < 0.0:
		frac = -frac
	if frac > 0.5:
		return base + (1 if value > 0.0 else -1)
	if frac < 0.5:
		return base
	if base % 2 == 0:
		return base
	return base + (1 if value > 0.0 else -1)


## One number for each department. A save from before Protobots is short by one.
static func _dept_row(raw: Variant) -> Array:
	var out: Array = [0, 0, 0, 0, 0]
	if raw is Array:
		var values: Array = raw
		for index in mini(out.size(), values.size()):
			out[index] = int(values[index])
	return out


static func _read_disk(av_id: int = 0) -> Dictionary:
	_ensure_book()
	var the_owner := av_id if av_id > 0 else ToonRoster.avatar_id()
	if the_owner <= 0:
		return {}
	var row: Variant = _book.get(str(the_owner), {})
	if row is Dictionary:
		return (row as Dictionary).duplicate(true)
	return {}


## Whether this Toon wears the Cog's head on a Cog suit, in place of their own.
static func cog_head() -> bool:
	_ensure_book()
	var row: Variant = _book.get(str(ToonRoster.avatar_id()))
	return row is Dictionary and bool((row as Dictionary).get("cog_head", false))


static func choose_head(cog: bool) -> void:
	if cog == cog_head():
		return
	var record := _read_disk()
	record["cog_head"] = cog
	_write_disk(record)


static func _write_disk(record: Dictionary, av_id: int = 0) -> void:
	_ensure_book()
	var the_owner := av_id if av_id > 0 else ToonRoster.avatar_id()
	if the_owner <= 0:
		return
	_book[str(the_owner)] = record.duplicate(true)
	_write_book()


static func _ensure_book() -> void:
	if not _book_loaded:
		_book_loaded = true
		if _SAFE.has(_SAVE):
			var parsed: Variant = JSON.parse_string(_SAFE.read(_SAVE))
			if parsed is Dictionary:
				_book = parsed
	_claim_legacy()


## The old file was one suit for every toon. Keep it with whoever is playing.
static func _claim_legacy() -> void:
	if not (_book.get("parts", null) is Array):
		return
	var the_owner := ToonRoster.avatar_id()
	if the_owner <= 0:
		return
	var key := str(the_owner)
	if not _book.has(key):
		_book[key] = {
			"parts": _dept_row(_book.get("parts", [])),
			"merits": _dept_row(_book.get("merits", [])),
			"types": _dept_row(_book.get("types", [])),
			"levels": _dept_row(_book.get("levels", [])),
		}
	_book.erase("parts")
	_book.erase("merits")
	_book.erase("types")
	_book.erase("levels")
	_write_book()


static func _write_book() -> void:
	_SAFE.write_soon(_SAVE, JSON.stringify(_book))


## A deleted or replaced toon takes their cog suit with them.
static func reset_slot(index: int) -> void:
	_ensure_book()
	if index < 0 or index >= ToonRoster.SLOT_COUNT:
		return
	var style := ToonRoster.get_slot(index)
	if style == null or style.av_id <= 0:
		return
	var key := str(style.av_id)
	if not _book.has(key):
		return
	_book.erase(key)
	_write_book()


## ~max. PartsPerSuitBitmasks, the last suit in each department, and MaxCogSuitLevel.
## Without an avatar id it is the Toon being played.
static func max_suits(av_id: int = 0) -> void:
	var record := _read_disk(av_id)
	var parts: Array = []
	for mask in _MASKS:
		parts.append(int(mask))
	record["parts"] = parts
	record["types"] = [7, 7, 7, 7, 7]
	record["levels"] = [49, 49, 49, 49, 49]
	if not record.has("merits"):
		record["merits"] = [0, 0, 0, 0, 0]
	_write_disk(record, av_id)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		var page := tree.root.find_child("CogDisguise", true, false)
		if page != null and page.has_method("reload_notices"):
			page.call("reload_notices")


const _MERIT_FILE := "res://scenes/shticker/cog_merits.json"
const _HP_LEVELS: PackedInt32Array = [14, 19, 29, 39, 49]
static var _merit_rows: Array = []
## What the last battles paid, until the reward card reads it.
static var _gained_parts: Array = []
static var _gained_merits: Array = []


## CogDisguiseGlobals.getTotalMerits. The row is the suit you are wearing.
## The column is how far that suit has climbed above its lowest level.
static func promotion_cap(dept: int) -> int:
	if dept < 0 or dept >= _DEPTS.size():
		return 0
	var record := _read_disk()
	var types := _dept_row(record.get("types", []))
	var levels := _dept_row(record.get("levels", []))
	return _need(dept, int(types[dept]), int(levels[dept]))


## The caged Toon's goodbye. Papers when a promotion is waiting, the level-50
## line on the last step, a laff point at 15, 20, 30, 40, and 50, or the maxed line.
static func vp_thanks(dept: int) -> String:
	if dept < 0 or dept >= _DEPTS.size():
		return ""
	var record := _read_disk()
	var types := _dept_row(record.get("types", []))
	var levels := _dept_row(record.get("levels", []))
	var cog_type := int(types[dept])
	var cog_level := int(levels[dept])
	var last := cog_type >= 7
	if last and cog_level >= 49:
		return "I see that you have a level 50 Cog suit. Very impressive!\nOn behalf of the Toon Council, thank you for coming back to rescue more Toons!"
	# __shouldPromoteToon. A rental suit does not take the promotion.
	if not ready_for_promotion(dept) or not suit_complete(dept):
		return ""
	var lines: PackedStringArray = ["Say--that V.P. Cog left behind your promotion papers.\nI'll file them for you on the way out, so you'll get your promotion!"]
	var new_level := cog_level + 1
	var max_level := 49 if last else cog_type + 4
	if last and new_level == 49:
		lines.append("Wow, you've reached level 50 on your Cog suit!\nCogs don't get promoted higher than that.\nYou can't upgrade your Cog suit anymore, but you can certainly keep rescuing Toons!")
	if last and _HP_LEVELS.has(new_level):
		lines.append("You've rescued a lot of Toons from this HQ.\nThe Toon Council has decided to give you another Laff point. Congratulations!")
	if new_level > max_level and not last:
		return "\n".join(lines)
	return "\n".join(lines)


static func ready_for_promotion(dept: int) -> bool:
	if dept < 0 or dept >= _DEPTS.size():
		return false
	var record := _read_disk()
	var merits := _dept_row(record.get("merits", []))
	# A finished level 50 suit has a 0 cap. 0 merits still counts as ready,
	# which is what lets that suit board the department boss elevator.
	return int(merits[dept]) >= promotion_cap(dept)


static func merits(dept: int) -> int:
	return int(_dept_row(_read_disk().get("merits", []))[dept])


static func promotions(dept: int) -> int:
	if dept < 0 or dept >= _DEPTS.size():
		return 0
	var record := _read_disk()
	var types := _dept_row(record.get("types", []))
	var levels := _dept_row(record.get("levels", []))
	var cog_type := clampi(int(types[dept]), 0, 7)
	return 5 * cog_type + int(levels[dept]) - cog_type


## The suit b_promote would write, before the file changes. Level 50 stays put.
static func next_suit(dept: int) -> Dictionary:
	if dept < 0 or dept >= _DEPTS.size():
		return {"type": 0, "level": 0, "laff": false, "changed": false}
	var record := _read_disk()
	var types := _dept_row(record.get("types", []))
	var levels := _dept_row(record.get("levels", []))
	var started_type := int(types[dept])
	var started_level := int(levels[dept])
	var last := started_type >= 7
	var new_level := started_level + 1
	var max_level := 49 if last else started_type + 4
	var cog_type := started_type
	var cog_level := started_level
	var laff := false
	if new_level > max_level:
		if not last:
			cog_type = started_type + 1
			cog_level = cog_type
	else:
		cog_level = new_level
		if last and _HP_LEVELS.has(new_level):
			laff = true
	return {
		"type": cog_type,
		"level": cog_level,
		"laff": laff,
		"changed": cog_type != started_type or cog_level != started_level,
	}


## DistributedToonAI.b_promote. Merits clear, then the suit climbs. The last
## cog in the department grants a laff point at levels 14, 19, 29, 39, and 49.
static func promote(dept: int) -> String:
	if dept < 0 or dept >= _DEPTS.size():
		return ""
	var record := _read_disk()
	var types := _dept_row(record.get("types", []))
	var levels := _dept_row(record.get("levels", []))
	var merits := _dept_row(record.get("merits", []))
	var started_type := int(types[dept])
	var started_level := int(levels[dept])
	if started_level < 49:
		merits[dept] = 0
	var last := started_type >= 7
	var base := started_type
	var new_level := started_level + 1
	var max_level := 49 if last else base + 4
	var laff := false
	if new_level > max_level:
		if not last:
			types[dept] = started_type + 1
			levels[dept] = int(types[dept])
	else:
		levels[dept] = new_level
		if last:
			for mark in _HP_LEVELS:
				if new_level == mark:
					laff = true
	record["types"] = types
	record["levels"] = levels
	record["merits"] = merits
	_write_disk(record)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		var page := tree.root.find_child("CogDisguise", true, false)
		if page != null and page.has_method("reload_notices"):
			page.call("reload_notices")
	if int(types[dept]) == started_type and int(levels[dept]) == started_level:
		return "You can't upgrade your Cog suit anymore, but you can keep fighting this boss."
	if laff:
		var loadout := ToonLoadout.in_play()
		if loadout != null and loadout.max_hp < loadout.most_laff():
			var maximum := mini(loadout.max_hp + 1, loadout.most_laff())
			loadout.set_hp(maximum, maximum)
			loadout.save()
	var cog := dept * 8 + clampi(int(types[dept]), 0, 7)
	return "You have been promoted to a Level %d %s." % [int(levels[dept]) + 1, _COGS[cog]]


static func _need(dept: int, cog_type: int, cog_level: int) -> int:
	_load_merits()
	var index := dept * 8 + clampi(cog_type, 0, 7)
	if index < 0 or index >= _merit_rows.size() or not (_merit_rows[index] is Array):
		return int(_MERIT[clampi(dept, 0, _DEPTS.size() - 1)])
	var row: Array = _merit_rows[index]
	if row.is_empty():
		return int(_MERIT[clampi(dept, 0, _DEPTS.size() - 1)])
	var slot := clampi(cog_level - (index % 8), 0, row.size() - 1)
	return int(row[slot])


static func _load_merits() -> void:
	if not _merit_rows.is_empty():
		return
	if not FileAccess.file_exists(_MERIT_FILE):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_MERIT_FILE))
	if parsed is Dictionary:
		var rows: Variant = (parsed as Dictionary).get("merits", [])
		if rows is Array:
			_merit_rows = rows
