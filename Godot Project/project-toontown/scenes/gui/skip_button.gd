extends Button

## The Skip Cutscene button. In a group it is a vote: whoever pressed it sees that the
## others are being waited for, and everyone else sees how many want to skip.

const _TOON_BOX := preload("res://scenes/chat/toon_box.gd")
const _UI_SIZE := preload("res://scenes/shticker/ui_settings.gd")
const _BLUE := Color(0.13, 0.42, 0.86)
const _GRAY := Color(0.36, 0.42, 0.54)
const _GOLD := Color(1.0, 0.78, 0.2)

var _votes := 0
var _needed := 1
var _voted := false
var _age := 0.0
var _look := ""


func _ready() -> void:
	name = "SkipCutscene"
	focus_mode = Control.FOCUS_NONE
	ToonGui.button_sounds(self)
	_paint()


func show_votes(votes: int, needed: int, voted: bool) -> void:
	_votes = votes
	_needed = needed
	_voted = voted
	disabled = voted


func _process(delta: float) -> void:
	_age += delta
	_paint()
	queue_redraw()


func _title() -> String:
	return "Waiting for other players..." if _voted else "Skip Cutscene"


func _note() -> String:
	return "%d of %d votes to skip" % [_votes, _needed] if _votes > 0 and _needed > 1 else ""


func _paint() -> void:
	var view := get_viewport().get_visible_rect().size
	var big := view.y / 720.0 * _UI_SIZE.size_up()
	var look := "%s %s %s" % [_title(), _note(), big]
	if look != _look:
		_look = look
		var font := ToonGui.font()
		var wide := font.get_string_size(_title(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(19.0 * big)).x
		wide = maxf(wide, font.get_string_size(_note(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.0 * big)).x)
		size = Vector2(wide + (66.0 if not _voted else 62.0) * big, (40.0 if _note() == "" else 54.0) * big)
		var ink := _GRAY if _voted else _BLUE
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var face := ink.lightened(0.14) if state == "hover" else (ink.darkened(0.2) if state == "pressed" else ink)
			add_theme_stylebox_override(state, _TOON_BOX.make(face.lightened(0.22), face, _GOLD, 3.0 * big, 12.0 * big, Vector2.ZERO))
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# To the left of the Shticker Book, and level with it.
	position = Vector2(view.x - 118.0 * big - size.x, view.y - 66.0 * big - size.y * 0.5)


func _draw() -> void:
	var big := get_viewport().get_visible_rect().size.y / 720.0 * _UI_SIZE.size_up()
	var note := _note()
	var middle := size.y * 0.5
	_write(_title(), Vector2(20.0 * big, middle + (7.0 if note == "" else -1.0) * big), int(19.0 * big), Color.WHITE, big)
	if note != "":
		_write(note, Vector2(20.0 * big, middle + 17.0 * big), int(13.0 * big), Color(1.0, 0.92, 0.6), big)
	var at := Vector2(size.x - 27.0 * big, middle)
	if _voted:
		# Three dots that hop while the others make up their minds.
		for index: int in 3:
			var hop := maxf(sin(_age * 5.0 - float(index) * 0.9), 0.0) * 5.0 * big
			draw_circle(at + Vector2((float(index) - 1.0) * 8.0 * big, 2.0 * big - hop), 2.7 * big, _GOLD, true, -1.0, true)
		return
	var push := (sin(_age * 5.0) * 0.5 + 0.5) * 3.0 * big if is_hovered() else 0.0
	for index: int in 2:
		var tip := at + Vector2((float(index) * 11.0 - 10.0) * big + push, 0.0)
		var arrow := PackedVector2Array([tip + Vector2(0, -8) * big, tip + Vector2(11, 0) * big, tip + Vector2(0, 8) * big])
		draw_colored_polygon(arrow, _GOLD)
		arrow.append(arrow[0])
		draw_polyline(arrow, _BLUE.darkened(0.55), 1.6 * big, true)


func _write(words: String, at: Vector2, px: int, ink: Color, big: float) -> void:
	draw_string_outline(ToonGui.font(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(int(5.0 * big), 2), _BLUE.darkened(0.6))
	draw_string(ToonGui.font(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
