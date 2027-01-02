extends Node3D

## The board in the Hideout with notes from Toons who look for a group. A button comes up in front of
## it, and it opens the Group Finder.

const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
## Where a Toon has to stand for the button: half of how wide, and how far out.
const _FRONT := Vector2(15.0, 13.0)
const _EVERY := 0.15

var _prompt: Button
var _left := 0.0


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 101
	add_child(layer)
	_prompt = _BUTTON.make(layer, "", "Find a Group", _LOOK.GREEN, _open)
	_prompt.set("letters", 20.0)
	_prompt.visible = false
	get_viewport().size_changed.connect(_place_prompt)
	_place_prompt()


func _place_prompt() -> void:
	var view := get_viewport().get_visible_rect().size
	var k := _LOOK.step(view, 720.0)
	# In Handheld Mode the task tracker below it is taller.
	_prompt.call("seat", view.x * 0.5 / k - 125.0, view.y * (0.79 if _UI.handheld_on() else 0.83) / k - 24.0, 250.0, 48.0, k)


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = _EVERY
	var player := get_parent().get_node_or_null("Player") as Node3D
	var before := _prompt.visible
	_prompt.visible = player != null and _before_it(to_local(player.global_position)) and _free()
	if _prompt.visible and not before:
		_place_prompt()


func _before_it(spot: Vector3) -> bool:
	return absf(spot.x) < _FRONT.x and spot.z > 0.0 and spot.z < _FRONT.y and absf(spot.y) < 5.0


func _free() -> bool:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon == null or bool(toon.call("is_held")):
		return false
	var book: Variant = toon.get("_book")
	return not (book is Object and is_instance_valid(book) and bool((book as Object).call("is_open")))


func _open() -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon != null and _free():
		_prompt.visible = false
		toon.call("open_groups")
