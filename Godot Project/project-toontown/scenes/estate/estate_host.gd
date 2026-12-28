extends Node

## Keeps the owner's card up while they are home, in the yard or the house.
## Guests see changes within a moment of the owner making them. Leaving takes
## the card down, and the guests are sent back to the playground.

const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _LAYOUT := preload("res://scenes/interiors/house_layout.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _GARDEN := preload("res://scenes/estate/garden.gd")
const _LOOK := 0.5

var _wait := 0.0
var _sent := ""


static func open(tree: SceneTree) -> void:
	if tree == null or tree.root.get_node_or_null("EstateHost") != null:
		return
	var host: Node = load("res://scenes/estate/estate_host.gd").new()
	host.name = "EstateHost"
	tree.root.add_child.call_deferred(host)


func _ready() -> void:
	var net := ToonNet.live()
	if net != null:
		net.home_note.connect(_on_note)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _LOOK
	var scene := get_tree().current_scene
	if scene == null:
		return
	if _VISIT.visiting() or not _VISIT.is_home(scene.scene_file_path):
		ToonNet.share_home({})
		queue_free()
		return
	var card := _card()
	var text := JSON.stringify(card)
	# A lost connection drops the card on the server.
	if text == _sent and not ToonNet.latest("home:%d" % ToonNet.peer_id()).is_empty():
		return
	_sent = text
	ToonNet.share_home(card)


func _card() -> Dictionary:
	var style := ToonRoster.selected_style()
	var slot := clampi(ToonRoster.selected_index(), 0, 5)
	var tokens: Array = []
	for token in _CLOSET.catalog_tokens():
		tokens.append(token)
	return {
		"av": ToonRoster.avatar_id(),
		"name": style.display_name() if style != null else "Toon",
		"slot": slot,
		"tokens": tokens,
		"layout": _LAYOUT.shared(),
		"plots": _GARDEN.plots(slot).duplicate(true),
		"mail": _CLOSET.mail_count() > 0,
		"cannons": _CLOSET.cannon_rental_active(),
		"house": _CLOSET.house(),
	}


## A guest may water. Nothing else in the garden is theirs to touch.
func _on_note(_from: int, kind: String, state: Dictionary) -> void:
	if kind == "water":
		_GARDEN.guest_water(clampi(ToonRoster.selected_index(), 0, 5), int(state.get("plot", -1)), int(state.get("power", 1)))
