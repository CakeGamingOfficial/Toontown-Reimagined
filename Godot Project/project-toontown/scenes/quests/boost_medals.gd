extends Control

## A row of every boost that is on, for the screens that show a Toon's gags: a medal for what is
## raised, how much in all, and when the first part of it runs out. A small number tells how many
## things add up to it. Point at one for a card with every part. boost_hud.gd is the same thing
## beside the Laff meter.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _BOOSTS := preload("res://scenes/quests/toon_boosts.gd")
const _SOURCES := preload("res://scenes/quests/boost_sources.gd")
const _CARD := preload("res://scenes/quests/boost_card.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _ICONS := preload("res://scenes/quests/task_icons.gd")
const _JAR := preload("res://assets/gui/quests/icons/jar.png")
const _PIE := preload("res://assets/gui/quests/icons/pie.png")
const _DEPT_LETTERS := "clmsp"
const _TINTS: Dictionary[String, Color] = {
	_BOOSTS.BEANS: Color(0.95, 0.42, 0.68),
	_BOOSTS.GAGS: Color(0.3, 0.6, 0.98),
	_BOOSTS.PROMOTION: Color(0.42, 0.74, 0.4),
}
const _LOOK_EVERY := 1.0
## One boost in the row, before it is scaled to the room it gets.
const _CHIP := Vector2(112.0, 38.0)
const _GAP := 6.0

## The fight this row belongs to, so what the place gives counts too.
var fight: Dictionary = {}
var _rows: Array[Dictionary] = []
## What is painted: the words of every medal. It is painted again when one changes.
var _shown: Array[Dictionary] = []
var _room := Rect2()
var _side := 0.5
var _down := false
var _across := 1
var _k := 1.0
var _wait := 0.0
var _changes := -1
## The medal the hint is for.
var _pointed := -1


func _init() -> void:
	name = "BoostMedals"
	mouse_filter = MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# The hint only opens for something that has words. _get_tooltip gives the real ones.
	tooltip_text = "Boosts"


func _ready() -> void:
	theme = _FORM.dress(_FORM.BLUE, 15)


## Where the row may go. It keeps to one line as long as it can, "side" is where it leans, and
## "down" fills the room from its lower edge.
func fit(room: Rect2, side := 0.5, down := false) -> void:
	_room = room
	_side = side
	_down = down
	_wait = 0.0
	if is_visible_in_tree():
		_look()
	_place()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_wait -= delta
	if _wait <= 0.0 or _changes != _BOOSTS.changes:
		_look()


## Once a second. It is only drawn again when a medal or the words on one changed.
func _look() -> void:
	_wait = _LOOK_EVERY
	_changes = _BOOSTS.changes
	_rows = _SOURCES.rows(fight)
	var now: Array[Dictionary] = []
	for row: Dictionary in _rows:
		now.append({"kind": row["kind"], "of": row["of"], "title": row["title"], "says": _SOURCES.percent(float(row["times"])), "time": _time_of(row), "on": row["on"], "count": _count(row)})
	if now == _shown:
		return
	var grew := now.size() != _shown.size()
	var won := now.size() > _shown.size()
	_shown = now
	if grew:
		_place()
		if won:
			_grown()
	queue_redraw()


## There is one more than before.
func _grown() -> void:
	pass


func _place() -> void:
	if _shown.is_empty() or _room.size.x < 8.0 or _room.size.y < 8.0:
		size = Vector2.ZERO
		return
	var count := _shown.size()
	# The number of lines that leaves them the largest.
	_k = 0.0
	for lines: int in range(1, count + 1):
		var wide := ceili(count / float(lines))
		var full := Vector2(_CHIP.x * wide + _GAP * (wide - 1), _CHIP.y * lines + _GAP * (lines - 1))
		var by := minf(_room.size.x / full.x, _room.size.y / full.y)
		if by > _k + 0.01:
			_k = by
			_across = wide
	_k = minf(_k, maxf(get_viewport_rect().size.y / 720.0, 0.7) if is_inside_tree() else 1.0)
	var deep := ceili(count / float(_across))
	size = Vector2(_CHIP.x * _across + _GAP * (_across - 1), _CHIP.y * deep + _GAP * (deep - 1)) * _k
	position = _room.position + (_room.size - size) * Vector2(_side, 1.0 if _down else 0.5)
	queue_redraw()


## Where a medal and its words are.
func _area(index: int) -> Rect2:
	var line := index / _across
	return Rect2(Vector2(index % _across, line) * (_CHIP + Vector2.ONE * _GAP) * _k, _CHIP * _k)


func _has_point(at: Vector2) -> bool:
	return _under(at) >= 0


func _under(at: Vector2) -> int:
	if size.x < 1.0:
		return -1
	for index: int in _shown.size():
		if _area(index).has_point(at):
			return index
	return -1


func _get_tooltip(at: Vector2) -> String:
	_pointed = _under(at)
	return _CARD.words(_rows[_pointed]) if _pointed >= 0 and _pointed < _rows.size() else ""


func _make_custom_tooltip(_for_text: String) -> Object:
	if _pointed < 0 or _pointed >= _rows.size():
		return null
	return _CARD.new(_rows[_pointed], get_viewport_rect().size.y / 720.0)


static func _count(row: Dictionary) -> int:
	var found := 0
	for part: Dictionary in row["parts"]:
		found += int(bool(part["counts"]))
	return found


static func _time_of(row: Dictionary) -> String:
	if not bool(row["on"]):
		return "waits"
	if float(row["left"]) >= 0.0:
		return brief(ceili(float(row["left"])))
	var until := String((row["parts"] as Array).back()["until"])
	return "event" if until.contains("event") else "invasion" if until.contains("invasion") else "here"


static func brief(left: int) -> String:
	if left < 60:
		return "%ds" % left
	var minutes := ceili(left / 60.0)
	if minutes < 60:
		return "%dm" % minutes
	if minutes < 1440:
		return "%dh %dm" % [minutes / 60, minutes % 60] if minutes % 60 > 0 else "%dh" % (minutes / 60)
	return "%dd %dh" % [minutes / 1440, minutes % 1440 / 60]


static func picture(kind: String, of: int) -> Texture2D:
	if kind == _BOOSTS.GAGS:
		return _ICONS.GAGS[of] if of >= 0 and of < _ICONS.GAGS.size() else _PIE
	if kind == _BOOSTS.PROMOTION:
		return _ICONS.dept(_DEPT_LETTERS[of]) if of >= 0 and of < _DEPT_LETTERS.length() else _ICONS.COG
	return _JAR


## One boost as a medal, for any card that shows one.
static func medal(on: CanvasItem, hub: Vector2, r: float, kind: String, of: int, says: String, lit := true) -> void:
	var tint := _TINTS.get(kind, Color.WHITE) as Color
	_ART.medal(on, hub, r, tint if lit else Color(0.62, 0.62, 0.66), null, 0.0)
	var art := picture(kind, of)
	var shape := art.get_size()
	var fits := shape * (r * 1.34 / maxf(maxf(shape.x, shape.y), 1.0))
	on.draw_texture_rect(art, Rect2(hub - fits * 0.5 - Vector2(0.0, r * 0.08), fits), false, Color.WHITE if lit else Color(0.75, 0.75, 0.8, 0.75))
	if says != "":
		_ART.write(on, says, hub + Vector2(0.0, r * 0.68), int(r * 0.7), r * 2.2, _ART.GOLD.lightened(0.35) if lit else Color(0.88, 0.88, 0.9), _ART.INK, maxi(int(r * 0.26), 3))


## How many parts add up to a medal, on its shoulder.
static func tally(on: CanvasItem, at: Vector2, r: float, count: int) -> void:
	if count < 2:
		return
	on.draw_circle(at, r, _ART.INK, true, -1.0, true)
	on.draw_circle(at, r * 0.8, Color(0.95, 0.35, 0.25), true, -1.0, true)
	_ART.write(on, str(count), at, int(r * 1.35), r * 1.7, Color.WHITE)


func _draw() -> void:
	# No screen has given it a place yet.
	if size.x < 1.0:
		return
	for index: int in _shown.size():
		var it := _shown[index]
		var area := _area(index)
		var lit := bool(it["on"])
		var tall := area.size.y
		var tint := _TINTS[String(it["kind"])] if lit else Color(0.62, 0.62, 0.66)
		_ART.blob(self, area, tall * 0.5, _ART.INK, _ART.INK)
		_ART.blob(self, area.grow(-2.0 * _k), tall * 0.5 - 2.0 * _k, tint.darkened(0.25), tint.darkened(0.45))
		var hub := area.position + Vector2.ONE * tall * 0.5
		medal(self, hub, tall * 0.46, String(it["kind"]), int(it["of"]), "", lit)
		tally(self, hub + Vector2(tall * 0.33, -tall * 0.3), tall * 0.19, int(it["count"]))
		var words := area.position + Vector2(tall + (area.size.x - tall) * 0.47, 0.0)
		var wide := area.size.x - tall - 12.0 * _k
		_ART.write(self, String(it["says"]), words + Vector2(0.0, tall * 0.34), int(17.0 * _k), wide, _ART.GOLD.lightened(0.35) if lit else Color(0.88, 0.88, 0.9), _ART.INK, maxi(int(4.0 * _k), 2))
		_ART.write(self, String(it["time"]), words + Vector2(0.0, tall * 0.72), int(12.0 * _k), wide, Color.WHITE)
