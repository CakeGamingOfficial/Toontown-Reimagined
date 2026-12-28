extends Control

## The gag page of another Toon: where they are, and what they carry on each track.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _MENU := preload("res://scenes/battle/battle_menu.gd")
const _WIDE := 500.0
const _FACTS := 78.0
const _ROW := 38.0
const _LABEL := 92.0

signal closed

var _called := ""
var _note := ""
var _district := ""
var _place := ""
var _laff := Vector2i.ZERO
var _card: Dictionary = {}
var _close: Button
var _laid := Vector4.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_close = _BUTTON.make(self, "no", "", _LOOK.RED, func() -> void: closed.emit(), "Close")


func _process(_delta: float) -> void:
	if visible and _measure() != _laid:
		_layout()


## `note` stands in for the gags while they are being looked up, or when they can't be.
func show_page(called: String, district: String, place: String, laff: Vector2i, note: String, card: Dictionary) -> void:
	_called = called
	_district = district
	_place = place
	_note = note
	_card = card
	_laff = laff if laff.y > 0 else Vector2i(int(card.get("hp", 0)), int(card.get("max", 0)))
	visible = true
	_layout()


func _measure() -> Vector4:
	var view := get_viewport().get_visible_rect().size
	return Vector4(view.x, view.y, _LOOK.step(view, _tall() + 30.0), 1.0 if _card.is_empty() else 2.0)


func _tall() -> float:
	return _FACTS + (54.0 if _card.is_empty() else _ROW * ToonLoadout.TRACK_NAMES.size() + 12.0)


## It sits to the left of the Toon card.
func _layout() -> void:
	_laid = _measure()
	var k := minf(_laid.z, (_laid.x - 20.0) / (_WIDE + 300.0))
	_laid.z = k
	size = Vector2(_WIDE, _tall()) * k
	position = Vector2(_laid.x - (_WIDE + 296.0) * k, 26.0 * k)
	_close.call("seat", _WIDE - 27.0, -16.0, 34.0, 34.0, k)
	_laid = _measure()
	queue_redraw()


func _draw() -> void:
	var k := size.x / _WIDE
	_LOOK.ART.card(self, Rect2(Vector2.ZERO, size), 22.0 * k, _LOOK.ORANGE, 5.0 * k)
	_LOOK.banner(self, _called, Rect2(80.0 * k, -16.0 * k, size.x - 160.0 * k, 38.0 * k), _LOOK.BLUE, k)
	var facts: Array[PackedStringArray] = [["District", _district], ["Place", _place], ["Laff", "%d/%d" % [_laff.x, _laff.y] if _laff.y > 0 else "?"]]
	var wide: Array[float] = [120.0, 230.0, 100.0]
	var x := 15.0
	for index: int in facts.size():
		var area := Rect2(x * k, 30.0 * k, wide[index] * k, 40.0 * k)
		_LOOK.ART.shape(self, area, 10.0 * k, Color.WHITE, Color(1.0, 0.97, 0.82), Color(_LOOK.ORANGE, 0.6), 1.5 * k)
		_LOOK.ART.write(self, facts[index][0], area.get_center() - Vector2(0.0, 10.0 * k), int(12.0 * k), area.size.x - 10.0 * k, Color(_LOOK.INK, 0.65))
		_LOOK.ART.write(self, facts[index][1], area.get_center() + Vector2(0.0, 7.0 * k), int(16.0 * k), area.size.x - 12.0 * k, _LOOK.INK)
		x += wide[index] + 10.0
	if _card.is_empty():
		_LOOK.ART.write(self, _note, Vector2(size.x * 0.5, (_FACTS + 22.0) * k), int(17.0 * k), size.x - 40.0 * k, _LOOK.INK)
		return
	for track: int in ToonLoadout.TRACK_NAMES.size():
		_draw_track(track, k)


func _draw_track(track: int, k: float) -> void:
	var open := _number("open", track) != 0
	var tint: Color = ToonLoadout.TRACK_COLORS[track] if open else Color(0.75, 0.75, 0.78)
	var y := (_FACTS + track * _ROW) * k
	var band := Rect2(12.0 * k, y, size.x - 24.0 * k, (_ROW - 4.0) * k)
	_LOOK.ART.shape(self, band, 10.0 * k, tint.lightened(0.3), tint, tint.darkened(0.35), 1.5 * k)
	_LOOK.ART.write(self, ToonLoadout.TRACK_NAMES[track], Vector2(band.position.x + _LABEL * 0.5 * k, band.get_center().y), int(15.0 * k), (_LABEL - 14.0) * k, Color.WHITE, _LOOK.ART.INK, int(4.0 * k))
	if not open:
		_LOOK.ART.write(self, "Not learned yet", Vector2(band.position.x + (band.size.x + _LABEL * k) * 0.5, band.get_center().y), int(14.0 * k), 200.0 * k, Color(_LOOK.INK, 0.7))
		return
	var each := (band.size.x / k - _LABEL - 6.0) / 7.0
	for level: int in 7:
		var cell := Rect2(band.position + Vector2(_LABEL + level * each, 3.0) * k, Vector2(each - 4.0, _ROW - 10.0) * k)
		if _number("exp", track) < ToonLoadout.skill_at(track, level):
			_LOOK.ART.blob(self, cell, 7.0 * k, Color(0.0, 0.0, 0.0, 0.12), Color(0.0, 0.0, 0.0, 0.12))
			continue
		var many := _number("counts", track * 7 + level)
		_LOOK.ART.shape(self, cell, 7.0 * k, Color.WHITE if many > 0 else Color(0.85, 0.85, 0.88), Color(1.0, 0.98, 0.86) if many > 0 else Color(0.74, 0.74, 0.78), tint.darkened(0.45), 1.0 * k)
		var side := cell.size.y * 0.96
		draw_texture_rect(_MENU.icon_for(track, level), Rect2(cell.position + Vector2(3.0 * k, (cell.size.y - side) * 0.5), Vector2.ONE * side), false, Color.WHITE if many > 0 else Color(0.5, 0.5, 0.5, 0.5))
		_LOOK.ART.write(self, str(many), Vector2(cell.end.x - 11.0 * k, cell.end.y - 10.0 * k), int(14.0 * k), 20.0 * k, _LOOK.INK if many > 0 else Color(_LOOK.INK, 0.45), Color(1.0, 1.0, 1.0, 0.8), int(3.0 * k))


func _number(what: String, at: int) -> int:
	var row: Variant = _card.get(what, [])
	return int((row as Array)[at]) if row is Array and at < (row as Array).size() else 0
