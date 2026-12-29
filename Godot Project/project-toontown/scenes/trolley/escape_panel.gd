extends Control

## What Toon Escape draws over the course: the line along the bottom that shows how far every
## toon has got, and the points that float up from a toon. The places come from ToonBlitzAssetMgr.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _BLUE := Color(0.24, 0.55, 0.9)
const _GAIN := Color(1.0, 0.9, 0.15)
const _LOSS := Color(0.95, 0.12, 0.1)
const _LEFT := -0.8
const _LINE := -0.87
const _RISE := 0.5
const _FADE := 0.25

var camera: Camera3D
var sections := 1
## One row per toon: peer, style, worn, how far along it is from 0 to 1, and whether it is yours.
var riders: Array[Dictionary] = []

var _faces := _FACES.new()
var _pops: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_faces)


func _process(delta: float) -> void:
	for seat: int in _pops.keys():
		_pops[seat]["age"] += delta
		if float(_pops[seat]["age"]) > _RISE + _FADE:
			_pops.erase(seat)
	queue_redraw()


## A new number replaces the one still floating over the same toon.
func pop(seat: int, points: int, actor: ToonActor) -> void:
	if points != 0 and actor != null:
		_pops[seat] = {"points": points, "actor": actor, "age": 0.0}


func _draw() -> void:
	if size.y < 2.0 or camera == null:
		return
	_draw_line()
	for seat: int in _pops:
		_draw_pop(_pops[seat])


func _at(x: float, z: float) -> Vector2:
	return size * 0.5 + Vector2(x, -z) * size.y * 0.5


func _draw_line() -> void:
	var unit := size.y * 0.5
	var from := _at(_LEFT, _LINE)
	var long := -_LEFT * 2.0 * unit
	var done := 0.0
	for rider in riders:
		if bool(rider["mine"]):
			done = float(rider["along"])
	var thick := 0.028 * unit
	for index: int in sections + 1:
		var mark := from + Vector2(long * float(index) / float(sections), 0.0)
		_ART.shape(self, Rect2(mark - Vector2(0.012, 0.035) * unit, Vector2(0.024, 0.07) * unit), 0.01 * unit, Color.WHITE, Color(0.85, 0.9, 1.0), _ART.INK, 0.006 * unit)
	_ART.shape(self, Rect2(from - Vector2(0.0, thick * 0.5), Vector2(long, thick)), thick * 0.5, Color.WHITE, Color(0.85, 0.9, 1.0), _ART.INK, 0.006 * unit)
	if done > 0.02:
		_ART.shape(self, Rect2(from - Vector2(0.0, thick * 0.5), Vector2(long * done, thick)), thick * 0.5, _ART.GOLD.lightened(0.35), _ART.GOLD, _ART.INK, 0.006 * unit)
	# Your own head is bigger, and on top.
	for pass_mine: bool in [false, true]:
		for rider in riders:
			if bool(rider["mine"]) != pass_mine:
				continue
			var hub := from + Vector2(long * float(rider["along"]), 0.0)
			var radius := (0.085 if pass_mine else 0.064) * unit
			draw_circle(hub, radius, _ART.INK, true, -1.0, true)
			draw_circle(hub, radius * 0.93, _ART.GOLD if pass_mine else Color.WHITE, true, -1.0, true)
			draw_circle(hub, radius * 0.8, _BLUE, true, -1.0, true)
			var face := _faces.face(int(rider["peer"]), rider["style"], rider["worn"])
			if face != null:
				draw_texture_rect(face, Rect2(hub - Vector2.ONE * radius * 0.86, Vector2.ONE * radius * 1.72), false)


## From the toon's middle to a little over its head.
func _draw_pop(row: Dictionary) -> void:
	var actor := row["actor"] as ToonActor
	if not is_instance_valid(actor):
		return
	var u := clampf(float(row["age"]) / _RISE, 0.0, 1.0)
	var tall := actor.clamped_height()
	var spot := actor.global_position + Vector3(0.0, lerpf(tall * 0.5, tall + 2.0, 1.0 - (1.0 - u) * (1.0 - u)), 0.0)
	if camera.is_position_behind(spot):
		return
	var clear := 1.0 - clampf((float(row["age"]) - _RISE) / _FADE, 0.0, 1.0)
	var points := int(row["points"])
	var ink := _GAIN if points > 0 else _LOSS
	var edge := _ART.INK
	ink.a = clear
	edge.a = clear
	var px := int(0.13 * size.y * 0.5)
	_ART.write(self, "%+d" % points, camera.unproject_position(spot), px, size.x, ink, edge, int(px * 0.3), 0.5, ToonGui.sign_font())
