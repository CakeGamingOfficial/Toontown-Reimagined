extends Control

## The card of one Toon: their head, laff, where they are, and what you can do. The
## friends list and a click on another Toon both open one.

const _SharpView := preload("res://scenes/gui/sharp_view.gd")
signal acted(what: String)

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const WIDE := 270.0
const _HEAD := 136.0
const _ROW := 42.0

var _called := ""
var _true := false
var _online := false
var _away := false
var _place := ""
var _guild := ""
var _laff := Vector2i.ZERO
var _fur := _LOOK.GREY
var _choices: Array[Dictionary] = []
var _buttons: Dictionary = {}
var _close: Button
var _box: _SharpView
var _view: SubViewport
var _camera: Camera3D
var _portrait: ToonActor
var _laid := Vector3.ZERO
var _spots := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var made := _FACES.stage(Vector2i(224, 224))
	_view = made["view"]
	_camera = made["camera"]
	_box = _SharpView.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_view)
	add_child(_box)
	_close = _BUTTON.make(self, "no", "", _LOOK.RED, func() -> void: acted.emit("close"), "Close")


func _process(_delta: float) -> void:
	if visible and (_measure() != _laid or _spots != _UI.spots_changed):
		_layout()


func show_toon(called: String, style: ToonStyle, worn: Dictionary, true_friend: bool) -> void:
	_called = called
	_true = true_friend
	_fur = style.painted_color("head") if style != null else _LOOK.GREY
	_drop_head()
	visible = true
	_box.visible = style != null
	if style != null:
		_portrait = _FACES.pose(_view, style, worn)
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_aim(_portrait)
	_laid = Vector3.ZERO


func put_away() -> void:
	visible = false
	_drop_head()


func _drop_head() -> void:
	if is_instance_valid(_portrait):
		_portrait.queue_free()
	_portrait = null
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _aim(portrait: ToonActor) -> void:
	await get_tree().process_frame
	if is_instance_valid(portrait) and portrait == _portrait:
		_FACES.aim(portrait, _camera)


## `laff` is what they have and the most they can have, or nothing when it is not known.
func set_facts(online: bool, place: String, laff: Vector2i, guild := "", away := false) -> void:
	if _away == away and _online == online and _place == place and _laff == laff and _guild == guild:
		return
	_online = online
	_away = away
	_place = place
	_laff = laff
	_guild = guild
	queue_redraw()


## Each choice has "id", "kind", "words", "tint", and may have "off" or "wide".
func set_choices(choices: Array[Dictionary]) -> void:
	if choices == _choices:
		return
	_choices = choices
	for id: String in _buttons.keys():
		if not choices.any(func(choice: Dictionary) -> bool: return choice["id"] == id):
			(_buttons[id] as Button).queue_free()
			_buttons.erase(id)
	for choice: Dictionary in choices:
		var id := String(choice["id"])
		if not _buttons.has(id):
			_buttons[id] = _BUTTON.make(self, String(choice["kind"]), String(choice["words"]), choice["tint"], func() -> void: acted.emit(id))
		(_buttons[id] as Button).call("change", String(choice["kind"]), String(choice["words"]), choice["tint"], bool(choice.get("off", false)))
	_laid = Vector3.ZERO


func _tall() -> float:
	var y := _HEAD
	var column := 0
	for choice: Dictionary in _choices:
		if bool(choice.get("wide", false)) and column == 1:
			column = 0
			y += _ROW
		if bool(choice.get("wide", false)) or column == 1:
			y += _ROW
			column = 0
		else:
			column = 1
	return y + column * _ROW + 10.0


func _measure() -> Vector3:
	var view := get_viewport().get_visible_rect().size
	return Vector3(view.x, view.y, _LOOK.step(view, _tall() + 30.0))


func _layout() -> void:
	_laid = _measure()
	var k := _laid.z
	size = Vector2(WIDE, _tall()) * k
	_spots = _UI.spots_changed
	position = _UI.moved("toon_card", Vector2(_laid.x - size.x - 14.0 * k, 26.0 * k), size, Vector2(_laid.x, _laid.y))
	_close.call("seat", WIDE - 27.0, -16.0, 34.0, 34.0, k)
	_box.position = Vector2(12.0, 26.0) * k
	_box.size = Vector2.ONE * 100.0 * k
	var y := _HEAD
	var column := 0
	var half := (WIDE - 30.0) * 0.5
	for choice: Dictionary in _choices:
		var button := _buttons[choice["id"]] as Button
		if bool(choice.get("wide", false)):
			if column == 1:
				y += _ROW
			button.call("seat", 12.0, y, WIDE - 24.0, _ROW - 5.0, k)
			y += _ROW
			column = 0
			continue
		button.set("letters", 15.0)
		button.call("seat", 12.0 + column * (half + 6.0), y, half, _ROW - 5.0, k)
		if column == 1:
			y += _ROW
		column = 1 - column
	queue_redraw()


func _draw() -> void:
	var k := _laid.z
	if k <= 0.0:
		return
	_LOOK.ART.card(self, Rect2(Vector2.ZERO, size), 22.0 * k, _fur.lerp(_LOOK.BLUE, 0.25), 5.0 * k)
	var hub := Vector2(62.0, 78.0) * k
	_LOOK.ART.medal(self, hub, 47.0 * k, _fur.lerp(Color.WHITE, 0.5))
	draw_circle(hub, 35.0 * k, _fur.lerp(Color(0.8, 0.93, 1.0), 0.75), true, -1.0, true)
	if not _box.visible:
		_LOOK.icon(self, "pair", hub, 24.0 * k)
	_LOOK.banner(self, _called, Rect2(10.0 * k, -16.0 * k, size.x - 42.0 * k, 38.0 * k), _LOOK.BLUE, k)
	var left := 118.0 * k
	var room := size.x - left - 14.0 * k
	var y := 42.0
	if _laff.y > 0:
		_LOOK.ART.write(self, "Laff %d/%d" % [_laff.x, _laff.y], Vector2(left, y * k), int(16.0 * k), room, _LOOK.INK, Color.TRANSPARENT, 0, 0.0)
		var full := float(_laff.x) / _laff.y
		var tint := Color(1.0, 0.8, 0.1).lerp(Color(0.25, 0.85, 0.25), full * 2.0 - 1.0) if full > 0.5 else Color(0.95, 0.15, 0.12).lerp(Color(1.0, 0.8, 0.1), full * 2.0)
		_LOOK.ART.bar(self, Rect2(left + 2.0 * k, (y + 13.0) * k, room - 4.0 * k, 11.0 * k), full, 0.0, tint)
		y += 42.0
	draw_circle(Vector2(left + 6.0 * k, y * k), 5.0 * k, _LOOK.dot(_online, _away), true, -1.0, true)
	_LOOK.ART.write(self, ("Away" if _away else "Online") if _online else "Offline", Vector2(left + 17.0 * k, y * k), int(15.0 * k), room, _LOOK.INK, Color.TRANSPARENT, 0, 0.0)
	if _true:
		_LOOK.icon(self, "heart", Vector2(size.x - 24.0 * k, y * k), 9.0 * k, _LOOK.PINK)
	if _place != "":
		_LOOK.ART.fit(self, _place, Vector2(left, (y + 19.0) * k), int(14.0 * k), room, Color(_LOOK.INK, 0.8), 0.0)
	if _guild != "":
		_LOOK.icon(self, "guild", Vector2(left + 6.0 * k, (y + 38.0) * k), 7.0 * k, _LOOK.PURPLE)
		_LOOK.ART.fit(self, _guild, Vector2(left + 17.0 * k, (y + 38.0) * k), int(14.0 * k), room - 17.0 * k, _LOOK.PURPLE.darkened(0.25), 0.0)
