extends "res://scenes/shticker/book_sheet.gd"

## The Know-How page of the Shticker Book. Each branch is a row of four round badges. A click on a
## badge tells what the skill does, and the button beside it learns it, so nobody spends points
## by accident. Without a badge chosen, the side shows where the points come from.

signal see_map
signal gags_came
signal paid

const _KNOW := preload("res://scenes/know_how/know_how.gd")
const _SHEET := preload("res://scenes/shticker/book_sheet.gd")
const _WIN := preload("res://assets/audio/sfx/MG_win.ogg")
const _TINT := Color(0.98, 0.76, 0.16)
## How much of the card the branches take. The side has the rest.
const _SHARE := 0.655
const _SLEEPY := Color(0.8, 0.8, 0.87)

var tasks: ToonTasks
var _chosen := ""
## What the side says after something was done, instead of what the skill does.
var _said := ""
var _sure := false
var _top := Sketch.new(_draw_top)
var _side := Sketch.new(_draw_side)
var _rows: Array[Sketch] = []
var _badges: Array[Badge] = []
var _learn := FORM.Push.new("Learn", FORM.GREEN)
var _points := FORM.Push.new("See All Points", FORM.YELLOW)
var _over := FORM.Push.new("Start Over", FORM.BLUE)
var _voice := AudioStreamPlayer.new()
var _clock := 0.0


static func tab_icon() -> Texture2D:
	return load("res://assets/gui/shticker/pages/know_how.png")


func _init() -> void:
	build("KnowHow", [["Know-How", tab_icon(), _TINT, "Know-How"]])
	for part: Control in [_top, _side, _learn, _points, _over]:
		sheets[0].add_child(part)
	for at: int in _KNOW.BRANCHES.size():
		var row := Sketch.new(_draw_row.bind(at))
		sheets[0].add_child(row)
		_rows.append(row)
		for skill: Dictionary in _KNOW.BRANCHES[at]["skills"]:
			var badge := Badge.new(skill, _KNOW.BRANCHES[at]["tint"] as Color)
			badge.pressed.connect(_choose.bind(String(skill["id"])))
			sheets[0].add_child(badge)
			_badges.append(badge)
	_learn.pressed.connect(_on_learn)
	_points.pressed.connect(_choose.bind(""))
	_over.pressed.connect(_on_over)
	_voice.stream = _WIN
	_voice.volume_db = -6.0
	add_child(_voice)


func seat() -> void:
	var left := room.size.x * _SHARE
	var high := px * 3.9
	_top.put(Rect2(room.position, Vector2(left, high)))
	var tall := (room.size.y - high - 4.0) / float(_rows.size())
	var heads := left * 0.225
	var cell := (left - heads - 7.0) / 4.0
	for at: int in _rows.size():
		var y := room.position.y + high + 4.0 + tall * float(at)
		_rows[at].put(Rect2(room.position.x, y, left, tall - 4.0))
		for step: int in 4:
			_badges[at * 4 + step].put(Rect2(room.position.x + heads + cell * float(step), y + 2.0, cell, tall - 8.0), int(px * 0.8))
	var edge := room.position.x + left + 8.0
	var wide := room.end.x - edge
	_side.put(Rect2(edge, room.position.y, wide, room.size.y))
	var push := Vector2(wide - 36.0, px * 2.3)
	_learn.put(Rect2(edge + 16.0, room.position.y + room.size.y * 0.63, push.x, push.y), int(px * 1.15))
	_points.put(Rect2(edge + 16.0 + push.x * 0.16, room.position.y + room.size.y * 0.63 + push.y * 1.25, push.x * 0.68, px * 1.8), int(px * 0.92))
	_over.put(Rect2(edge + 16.0 + push.x * 0.16, room.end.y - px * 2.6, push.x * 0.68, px * 1.9), int(px * 0.95))


func refresh() -> void:
	_chosen = ""
	_said = ""
	_sure = false
	fill()


func fill() -> void:
	if tasks == null:
		return
	var left := _KNOW.points_left(tasks)
	for badge: Badge in _badges:
		var id := String(badge.skill["id"])
		var state := Badge.SHUT
		if _KNOW.knows(id):
			state = Badge.KNOWN
		elif bool(badge.skill.get("later", false)):
			state = Badge.LATER
		elif _KNOW.is_next(id) and int(badge.skill["cost"]) <= left:
			state = Badge.OPEN
		badge.show_state(state, id == _chosen)
	var skill := _KNOW.skill(_chosen)
	var known := _KNOW.knows(_chosen)
	_points.visible = _chosen != ""
	_learn.visible = _chosen != "" and not bool(skill.get("later", false)) and (not known or skill.has("use"))
	if _learn.visible:
		if known:
			_learn.say(String(skill["use"]))
			_learn.recolor(FORM.BLUE)
			_learn.disabled = _chosen == "stash" and not _KNOW.stash_ready()
		else:
			_learn.say("Learn for %s" % _many(int(skill["cost"])))
			_learn.recolor(FORM.GREEN)
			_learn.disabled = not _KNOW.can_learn(_chosen, tasks)
	_over.visible = _chosen == "" and _KNOW.known_count() > 0
	_over.disabled = not _KNOW.at_officer()
	_over.say("Yes, I'm Sure!" if _sure else "Start Over")
	_over.recolor(FORM.RED if _sure else FORM.BLUE)
	for sketch: Sketch in _rows + ([_top, _side] as Array[Sketch]):
		sketch.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	for badge: Badge in _badges:
		if badge.state == Badge.OPEN:
			badge.beat = 0.5 + 0.5 * sin(_clock * 4.0)
			badge.queue_redraw()


func _choose(id: String) -> void:
	_chosen = id
	_said = ""
	_sure = false
	fill()


func _on_learn() -> void:
	if not _KNOW.knows(_chosen):
		if _KNOW.learn(_chosen, tasks):
			_said = "You learned it!"
			_voice.play()
			if _chosen == "bag":
				gags_came.emit()
	elif _chosen == "stash":
		var many := _KNOW.open_stash()
		_said = "Your pouch is already full." if many == 0 else "1 gag went into your pouch!" if many == 1 else "%d gags went into your pouch!" % many
		if many > 0:
			_voice.play()
			gags_came.emit()
	elif _chosen == "hero":
		see_map.emit()
		return
	fill()


## It takes a second click, like learning.
func _on_over() -> void:
	if not _sure:
		_sure = true
		_said = ""
		fill()
		return
	_sure = false
	if _KNOW.reset():
		_said = "All of your points are back!"
		gags_came.emit()
		paid.emit()
	else:
		_said = "You don't have enough jellybeans."
	fill()


static func _many(points: int) -> String:
	return "1 Point" if points == 1 else "%d Points" % points


func _draw_top(on: Control) -> void:
	var left := _KNOW.points_left(tasks)
	var box := Rect2(1.0, 1.0, on.size.x - 4.0, on.size.y - 5.0)
	ART.shape(on, box, 11.0, Color.WHITE, ART.PAPER.lerp(_TINT, 0.35), _TINT.darkened(0.25), 2.0)
	var side := on.size.y * 0.95
	on.draw_texture_rect(tab_icon(), Rect2(7.0, (on.size.y - side) * 0.5 - 1.0, side, side), false)
	var x := side + 15.0
	var wide := on.size.x - x - 10.0
	ART.fit(on, "%d point%s to spend" % [left, "" if left == 1 else "s"] if left > 0 else "No points to spend", Vector2(x, on.size.y * 0.31), int(px * 1.35), wide * 0.62, FORM.INK, 0.0)
	ART.fit(on, "Earned %d of %d" % [_KNOW.points_earned(tasks), _KNOW.points_most(tasks)], Vector2(on.size.x - 12.0, on.size.y * 0.31), int(px * 0.95), wide * 0.36, Color(FORM.INK, 0.75), 1.0)
	var next := _KNOW.next_point(tasks)
	var words := "You found every point there is!" if next.is_empty() else "Next point: %s, %s" % [next["title"], next["place"]]
	ART.fit(on, words, Vector2(x, on.size.y * 0.69), int(px * 1.0), wide, Color(FORM.INK, 0.8), 0.0)


func _draw_row(on: Control, at: int) -> void:
	var branch := _KNOW.BRANCHES[at]
	var color: Color = branch["tint"]
	ART.shape(on, Rect2(1.0, 0.0, on.size.x - 4.0, on.size.y), 11.0, color.lightened(0.78), color.lightened(0.6), color, 1.8)
	var heads := on.size.x * 0.225
	var side := minf(on.size.y * 0.56, heads * 0.5)
	on.draw_texture_rect(_KNOW.picture(String(branch["art"])), Rect2(heads * 0.5 - side * 0.5, on.size.y * 0.03, side, side), false)
	ART.fit(on, String(branch["name"]), Vector2(heads * 0.5, on.size.y * 0.69), int(px * 1.06), heads - 12.0, color.darkened(0.55))
	ART.fit(on, String(branch["words"]), Vector2(heads * 0.5, on.size.y * 0.87), int(px * 0.78), heads - 12.0, Color(FORM.INK, 0.75))
	# The path from one badge to the next.
	var cell := (on.size.x - heads - 7.0) / 4.0
	var y := Badge.hub(Vector2(cell, on.size.y - 4.0)).y + 2.0
	on.draw_line(Vector2(heads + cell * 0.5, y), Vector2(heads + cell * 3.5, y), color.darkened(0.15), 5.0, true)


func _draw_side(on: Control) -> void:
	if tasks == null:
		return
	if _chosen == "":
		_draw_points(on)
		return
	var skill := _KNOW.skill(_chosen)
	var color := _TINT
	for branch: Dictionary in _KNOW.BRANCHES:
		if (branch["skills"] as Array).has(skill):
			color = branch["tint"]
	panel(on, color)
	var tall := on.size.y
	var middle := on.size.x * 0.5 - 1.0
	var known := _KNOW.knows(_chosen)
	var r := minf(tall * 0.105, on.size.x * 0.24)
	ART.medal(on, Vector2(middle, tall * 0.145), r, color.lightened(0.3), null, 0.0)
	var side := r * 1.5
	on.draw_texture_rect(_KNOW.picture(String(skill["art"])), Rect2(middle - side * 0.5, tall * 0.145 - side * 0.5, side, side), false)
	ART.fit(on, String(skill["name"]), Vector2(middle, tall * 0.295), int(px * 1.45), on.size.x - 26.0, FORM.INK)
	var later := bool(skill.get("later", false))
	var state := "Coming soon" if later else "You know this" if known else _many(int(skill["cost"]))
	ART.fit(on, state, Vector2(middle, tall * 0.348), int(px * 1.0), on.size.x - 26.0, FORM.GREEN.darkened(0.4) if known else color.darkened(0.45))
	rule(on, tall * 0.382, color)
	prose(on, String(skill["words"]), Rect2(14.0, tall * 0.39, on.size.x - 31.0, tall * 0.155), int(px * 1.05), Color(FORM.INK, 0.9))
	var note := _said
	if note == "" and later:
		note = "This skill isn't ready yet. Your points will wait for you!"
	elif note == "" and not known:
		var first := _KNOW.needs(_chosen)
		if first != "":
			note = "Learn %s first." % _KNOW.skill(first)["name"]
		elif _KNOW.points_left(tasks) < int(skill["cost"]):
			note = "You need more points for this one."
	elif note == "" and _chosen == "stash" and not _KNOW.stash_ready():
		note = "The stash is full again tomorrow."
	if note != "":
		prose(on, note, Rect2(14.0, tall * 0.55, on.size.x - 31.0, tall * 0.075), int(px * 1.0), FORM.GREEN.darkened(0.45) if _said != "" else Color(0.75, 0.3, 0.1))


## Every place that gives points, with a check for each one this Toon has.
func _draw_points(on: Control) -> void:
	panel(on, _TINT)
	var tall := on.size.y
	var wide := on.size.x
	ART.fit(on, "Where Points Come From", Vector2(wide * 0.5, tall * 0.045), int(px * 1.15), wide - 24.0, FORM.INK)
	rule(on, tall * 0.078, _TINT)
	var places: Array[String] = []
	for row: Dictionary in _KNOW.POINTS:
		if _KNOW.for_toon(row, tasks) and not places.has(String(row["place"])):
			places.append(String(row["place"]))
	var next := _KNOW.next_point(tasks)
	var step := tall * 0.69 / float(places.size())
	var y := tall * 0.085 + step * 0.5
	var by := minf(step * 0.34, px * 0.6)
	for place: String in places:
		var x := wide - 16.0 - by
		for at: int in range(_KNOW.POINTS.size() - 1, -1, -1):
			var row := _KNOW.POINTS[at]
			if String(row["place"]) != place or not _KNOW.for_toon(row, tasks):
				continue
			if _KNOW.earned(row, tasks):
				check(on, Vector2(x, y), by)
			else:
				on.draw_circle(Vector2(x, y), by, Color(FORM.INK, 0.35), false, 1.5, true)
			x -= by * 2.5
		ART.fit(on, place, Vector2(15.0, y), int(px * 0.98), wide - 30.0 - by * 5.5, FORM.INK if String(next.get("place", "")) == place else Color(FORM.INK, 0.72), 0.0)
		y += step
	rule(on, tall * 0.785, _TINT)
	var words := "Click a badge to see what the skill does."
	if _said != "":
		words = _said
	elif _sure:
		var cost := _KNOW.reset_cost()
		words = "Give back every skill? You get all of your points back. %s" % ("The first time is free!" if cost == 0 else "It costs %d jellybeans." % cost)
	elif _KNOW.known_count() > 0:
		words = "Want to pick other skills?" if _KNOW.at_officer() else "Want to pick other skills? Open this page inside a Toon HQ."
	prose(on, words, Rect2(14.0, tall * 0.79, wide - 31.0, tall * (0.12 if _over.visible else 0.18)), int(px * 0.95), Color(FORM.INK, 0.85))


## One skill, as a round badge with its name and its price.
class Badge extends FORM.Press:
	enum {SHUT, OPEN, KNOWN, LATER}

	var skill := {}
	var state := SHUT
	var chosen := false
	## Goes up and down while the skill can be learned.
	var beat := 0.0

	func _init(what: Dictionary, color: Color) -> void:
		super("", color)
		skill = what

	static func hub(room: Vector2) -> Vector2:
		return Vector2(room.x * 0.5, room.y * 0.41)

	func show_state(to: int, is_chosen: bool) -> void:
		state = to
		chosen = is_chosen
		queue_redraw()

	func _draw() -> void:
		if size.y < 12.0:
			return
		var at := hub(size)
		var r := minf(size.y * 0.36, size.x * 0.36)
		if lit():
			r *= 1.06
		if state == OPEN:
			draw_circle(at, r * (1.14 + 0.12 * beat), Color(1.0, 0.83, 0.15, 0.55 + 0.35 * beat), true, -1.0, true)
		if chosen:
			draw_circle(at, r * 1.17, FORM.BLUE, true, -1.0, true)
		var awake := state == KNOWN or state == OPEN
		ART.medal(self, at, r, tint.lightened(0.3) if state == KNOWN else Color.WHITE if state == OPEN else _SLEEPY, null, 0.0)
		var side := r * 1.45
		var art := _KNOW.picture(String(skill["art"]))
		draw_texture_rect(art, Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color.WHITE if awake else Color(0.62, 0.62, 0.72, 0.5))
		var corner := at + Vector2(r * 0.82, r * 0.68)
		if state == KNOWN:
			_SHEET.check(self, corner, r * 0.34)
		elif state == LATER:
			var tag := Rect2(at.x - r * 0.95, at.y + r * 0.42, r * 1.9, r * 0.56)
			ART.shape(self, tag, tag.size.y * 0.5, Color.WHITE, Color(0.9, 0.9, 0.96), FORM.INK, 1.5)
			ART.fit(self, "Soon", tag.get_center(), int(r * 0.42), tag.size.x * 0.84, FORM.INK)
		else:
			_SHEET.count_badge(self, corner, int(r * 0.34), int(skill["cost"]), FORM.YELLOW if state == OPEN else Color.WHITE)
		var words := String(skill["name"])
		# A long name may run a little way under the badge on its left.
		var more := size.x * 0.24 if words.length() > 13 else 0.0
		ART.fit(self, words, Vector2((size.x - more) * 0.5, size.y * 0.89), px, size.x - 7.0 + more, FORM.INK if awake else Color(FORM.INK, 0.62))
