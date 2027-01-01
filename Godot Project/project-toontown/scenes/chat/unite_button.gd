extends Control

## The Unites button, under the Friends button. It is there while the Toon holds any Unites,
## and says how many. A click opens the cards to pick one from, and saying it closes them.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _PICKER := preload("res://scenes/shticker/reward_picker.gd")
const _SIZE := 68.0
const _TINT := Color(0.98, 0.5, 0.2)

var _button: Button
var _cards: CanvasLayer
var _count := 0
var _wait := 0.0
var _laid := Vector3.ZERO


func _ready() -> void:
	name = "UniteButton"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_button = Button.new()
	_button.focus_mode = Control.FOCUS_NONE
	_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_button.visible = false
	for state: String in ["normal", "hover", "pressed", "focus"]:
		_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_button.pressed.connect(open)
	_button.draw.connect(_draw_button)
	ToonGui.button_sounds(_button)
	add_child(_button)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.5
		var held := _REWARDS.unite_count()
		if held != _count:
			_count = held
			_button.queue_redraw()
	var host := get_parent().get_parent()
	var filming := host != null and host.has_method("in_cutscene") and bool(host.call("in_cutscene"))
	var friends := get_parent().get_node_or_null("FriendsList")
	var crowded := friends != null and bool(friends.call("showing"))
	_button.visible = _count > 0 and not filming and not crowded and not _LOOK.reading(self)
	if filming or _LOOK.reading(self):
		_shut()
	if _laid != _measure():
		_layout()


func _measure() -> Vector3:
	var view := get_viewport().get_visible_rect().size
	return Vector3(view.x, view.y, _LOOK.step(view, 600.0))


func _layout() -> void:
	_laid = _measure()
	var k := _laid.z
	var view := Vector2(_laid.x, _laid.y)
	_button.size = Vector2.ONE * _SIZE * k
	_button.position = _UI.moved("unites", Vector2(view.x - (_SIZE + 15.0) * k, 92.0 * k), _button.size, view)
	_button.queue_redraw()


## For screen_mover.gd, and for the names at the edge of the screen.
func screen_rect() -> Rect2:
	return _button.get_global_rect() if _button.is_visible_in_tree() else Rect2()


func open() -> void:
	if _count < 1 or is_instance_valid(_cards):
		return
	_cards = CanvasLayer.new()
	_cards.name = "UniteCards"
	# Over the battle's own buttons, which are on a layer of theirs.
	_cards.layer = 60
	add_child(_cards)
	var picker := _PICKER.new(false, PackedStringArray(), PackedStringArray())
	picker.spent.connect(_on_spent)
	picker.tree_exited.connect(_shut)
	_cards.add_child(picker)


## Out of the way, so the Toon can be seen saying it.
func _on_spent() -> void:
	_wait = 0.0
	_shut()


func _shut() -> void:
	if is_instance_valid(_cards) and not _cards.is_queued_for_deletion():
		_cards.queue_free()
	_cards = null


func _draw_button() -> void:
	var r := _button.size.x * 0.46
	var hub := _button.size * 0.5
	_LOOK.ART.medal(_button, hub, r, _TINT)
	_button.draw_circle(hub, r * 0.73, _TINT.lightened(0.35 if _button.is_hovered() else 0.15), true, -1.0, true)
	var side := r * 1.15
	_button.draw_texture_rect(_FORM.icon("shout"), Rect2(hub - Vector2(side, side * 1.1) * 0.5, Vector2.ONE * side), false)
	var spot := hub + Vector2(r * 0.66, -r * 0.64)
	_button.draw_circle(spot, r * 0.36, _LOOK.ART.INK, true, -1.0, true)
	_button.draw_circle(spot, r * 0.3, _LOOK.RED, true, -1.0, true)
	_LOOK.ART.write(_button, str(_count) if _count < 100 else "99+", spot, int(r * 0.42), r * 0.52, Color.WHITE)
	_LOOK.ART.write(_button, "Unites", Vector2(hub.x, _button.size.y - r * 0.08), int(r * 0.52), _button.size.x * 1.2, Color.WHITE, _LOOK.ART.INK, int(r * 0.17))
