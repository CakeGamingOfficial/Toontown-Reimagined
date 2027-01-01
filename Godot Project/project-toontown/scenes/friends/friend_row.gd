extends Button

## One name on the friends list: a face, where that Toon is, and quick buttons to
## whisper or go to them.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const TALL := 48.0

var record: Dictionary = {}
var online := false
var away := false
var place := ""
var face: Texture2D
var k := 1.0

var _whisper: Button
var _go: Button


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_filter = Control.MOUSE_FILTER_PASS
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	ToonGui.button_sounds(self)


func setup(friend: Dictionary, whisper: Callable, go: Callable) -> void:
	record = friend
	if FriendsBook.avatar_of(friend) <= 0 or bool(friend.get("ignored", false)) or bool(friend.get("me", false)):
		return
	_whisper = _BUTTON.make(self, "whisper", "", _LOOK.GREEN, whisper, "Whisper")
	_go = _BUTTON.make(self, "goto", "", _LOOK.ORANGE, go, "Go To")
	for button: Button in [_whisper, _go]:
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.visible = false


func fit(wide: float, by: float) -> void:
	k = by
	custom_minimum_size = Vector2(wide, TALL) * by
	if _whisper != null:
		_whisper.call("seat", wide - 66.0, 9.0, 29.0, 29.0, by)
		_go.call("seat", wide - 35.0, 9.0, 29.0, 29.0, by)
	queue_redraw()


func update(here: bool, spot: String, picture: Texture2D, dozing := false) -> void:
	if away == dozing and online == here and place == spot and face == picture:
		return
	online = here
	away = dozing
	place = spot
	face = picture
	if _whisper != null:
		_whisper.visible = here
		_go.visible = here
	queue_redraw()


func _draw() -> void:
	var tint := _LOOK.GREY
	if bool(record.get("ignored", false)):
		tint = _LOOK.RED
	elif online:
		tint = _LOOK.BLUE
	var pale := 0.62 if is_hovered() else 0.8
	var area := Rect2(Vector2.ONE * k, size - Vector2(2.0, 5.0) * k)
	_LOOK.ART.shape(self, area, 15.0 * k, Color.WHITE, tint.lerp(Color.WHITE, pale), tint.lerp(Color.WHITE, 0.2), 2.0 * k)
	var hub := Vector2(24.0 * k, area.get_center().y)
	var r := 18.0 * k
	draw_circle(hub, r, tint.darkened(0.2), true, -1.0, true)
	draw_circle(hub, r - 2.0 * k, tint.lerp(Color.WHITE, 0.55), true, -1.0, true)
	if face != null:
		draw_texture_rect(face, Rect2(hub - Vector2.ONE * r * 1.05, Vector2.ONE * r * 2.1), false, Color.WHITE if online else Color(0.78, 0.78, 0.82))
	else:
		_LOOK.icon(self, "pair", hub, r * 0.62)
	if FriendsBook.is_true_friend(record):
		var spot := hub + Vector2(0.72, 0.68) * r
		_LOOK.icon(self, "heart", spot, 9.0 * k, Color.WHITE)
		_LOOK.icon(self, "heart", spot, 6.5 * k, _LOOK.PINK)
	var left := 49.0 * k
	var room := size.x - left - (72.0 * k if _whisper != null and _whisper.visible else 10.0 * k)
	_LOOK.ART.fit(self, FriendsBook.shown_name(record), Vector2(left, 15.5 * k), int(17.0 * k), room, _LOOK.INK if online else Color(_LOOK.INK, 0.72), 0.0)
	draw_circle(Vector2(left + 5.0 * k, 32.0 * k), 4.0 * k, _LOOK.dot(online, away), true, -1.0, true)
	_LOOK.ART.fit(self, place, Vector2(left + 14.0 * k, 32.0 * k), int(13.0 * k), room - 14.0 * k, Color(_LOOK.INK, 0.75), 0.0)
