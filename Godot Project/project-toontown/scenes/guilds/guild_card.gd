extends Control

## One of a guild's four ToonTasks, or an empty slot. The friends list, the ToonTasks page and
## the ToonTasks hotkey all draw their guild tasks with this. An offer is a task the guild has
## not started, so it has no bar.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _ICONS := preload("res://scenes/quests/task_icons.gd")
const _TASKS := preload("res://scenes/guilds/guild_tasks.gd")
const _BOOK := preload("res://scenes/guilds/guild_book.gd")
const _PURPLE := Color(0.58, 0.4, 0.9)
const _GREEN := Color(0.25, 0.72, 0.32)
const _GREY := Color(0.55, 0.6, 0.72)

var task: Dictionary = {}
var offer := false
## What an empty slot says under "Open slot".
var hint := ""


func _init() -> void:
	mouse_filter = MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(queue_redraw)


func show_task(shown: Dictionary, as_offer := false, empty := "") -> void:
	if task == shown and offer == as_offer and hint == empty:
		return
	task = shown.duplicate()
	offer = as_offer
	hint = empty
	queue_redraw()


func _draw() -> void:
	if size.y < 20.0:
		return
	var tall := size.y
	# The words go by the narrower way, since these are wide on one page and tall on another.
	var unit := minf(tall, size.x * 0.5)
	var edge := maxf(unit * 0.03, 1.5)
	var area := Rect2(Vector2.ONE * edge, size - Vector2(2.0, 2.6) * edge)
	var center := area.get_center()
	if task.is_empty():
		var faint := Color(_PURPLE, 0.5)
		_ART.shape(self, area, unit * 0.12, Color(1.0, 1.0, 1.0, 0.75), Color(0.9, 0.86, 1.0, 0.75), faint, edge)
		_ART.write(self, "Open guild slot", center - Vector2(0.0, unit * 0.12), int(unit * 0.19), area.size.x * 0.9, _PURPLE.darkened(0.3))
		_ART.write(self, hint, center + Vector2(0.0, unit * 0.13), int(unit * 0.145), area.size.x * 0.9, _ART.INK)
		return
	var id := String(task["id"])
	var level := int(task["level"])
	var goal := maxi(int(task["goal"]), 1)
	_ART.card(self, area, unit * 0.13, _PURPLE, edge)
	var band := Rect2(area.position + Vector2.ONE * edge, Vector2(area.size.x - edge * 2.0, tall * 0.23))
	_ART.blob(self, band, minf(unit * 0.1, band.size.y * 0.5), _PURPLE.lightened(0.25), _PURPLE.darkened(0.12))
	_ART.write(self, String(_TASKS.row(id).get("title", "")), band.get_center(), int(unit * 0.17), band.size.x * (0.92 if offer else 0.78), Color.WHITE, _ART.INK, maxi(int(unit * 0.05), 3), 0.5, ToonGui.sign_font())
	var part: Dictionary = _TASKS.row(id)["part"]
	var hub := Vector2(area.position.x + unit * 0.29, tall * 0.5)
	_ART.medal(self, hub, unit * 0.2, _PURPLE.lightened(0.45), null, 0.0)
	var picture: Texture2D = _ICONS.dept(String(part["dept"])) if part.has("dept") else _ICONS.of({"kind": part["kind"]})
	if picture != null:
		var shape := picture.get_size()
		var fit := shape * (unit * 0.31 / maxf(maxf(shape.x, shape.y), 1.0))
		draw_texture_rect(picture, Rect2(hub - fit * 0.5, fit), false)
	var left := hub.x + unit * 0.28
	var room := area.end.x - left - unit * 0.1
	var middle := left + room * 0.5
	_ART.write(self, _TASKS.words(id, level, goal), Vector2(middle, tall * 0.385), int(unit * 0.165), room, _ART.INK)
	var foot := tall * 0.845
	var pay := "%d beans each, %d guild coins" % [_BOOK.task_beans(id, level), _TASKS.coins(id, level)]
	if offer:
		_ART.write(self, pay, Vector2(left, tall * 0.7), int(unit * 0.14), room - unit * 0.85, _ART.INK, Color.TRANSPARENT, 0, 0.0)
		return
	var have := int(task.get("have", 0))
	var tube := Rect2(left, tall * 0.52, room, unit * 0.15)
	_ART.bar(self, tube, float(have) / goal, 0.0, _GREEN)
	var share := int((task.get("shares", {}) as Dictionary).get(str(ToonRoster.avatar_id()), 0))
	_ART.write(self, "%d of %d" % [have, goal], tube.get_center(), int(unit * 0.125), tube.size.x * 0.9, Color.WHITE, _ART.INK, maxi(int(unit * 0.04), 3))
	_ART.write(self, "You: %d" % share, Vector2(area.position.x + unit * 0.12, foot), int(unit * 0.125), area.size.x * 0.24, _PURPLE.darkened(0.3), Color.TRANSPARENT, 0, 0.0)
	_ART.write(self, pay, Vector2(area.end.x - unit * 0.12, foot), int(unit * 0.125), area.size.x * 0.68, _ART.INK, Color.TRANSPARENT, 0, 1.0)
