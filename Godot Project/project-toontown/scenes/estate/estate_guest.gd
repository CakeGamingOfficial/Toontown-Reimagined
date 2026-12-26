extends Node

## A guest's side of a visit. The house follows what the owner moves, and when
## the owner leaves, EstateHood.kickToPlayground gives five seconds' notice.

const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _FURNITURE := preload("res://scenes/interiors/house_furniture.gd")
const _SURFACES := preload("res://scenes/interiors/house_surfaces.gd")
const _LAYOUT := preload("res://scenes/interiors/house_layout.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
## HouseGlobals.BOOT_GRACE_PERIOD.
const _GRACE := 5.0
const _LOOK := 0.25

var _wait := 0.0
var _left := -1.0
var _looks := ""
var _cannons := false
var _box: CanvasLayer


func _ready() -> void:
	_looks = _look_key()
	_cannons = bool(_VISIT.card().get("cannons", false))


func _process(delta: float) -> void:
	if _left >= 0.0 and not _VISIT.owner_home():
		_left -= delta
		if _left <= 0.0:
			_send_out()
			return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _LOOK
	if not _VISIT.owner_home():
		if _left < 0.0:
			_left = _GRACE
			_box = notice(self, "Sorry, the owner of this estate left.  You'll be sent to the playground in %d seconds" % int(_GRACE))
		return
	if _left >= 0.0:
		# They came straight back, so the visit goes on.
		_left = -1.0
		if is_instance_valid(_box):
			_box.queue_free()
	_follow_house()


func _follow_house() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if not _PLACES.is_house(scene.scene_file_path):
		var renting := bool(_VISIT.card().get("cannons", false))
		if renting != _cannons:
			_cannons = renting
			preload("res://scenes/estate/estate_cannon.gd").place(scene)
		return
	var looks := _look_key()
	if looks == _looks:
		return
	_looks = looks
	_LAYOUT.fresh_guest()
	_FURNITURE.refill(scene)
	_SURFACES.apply(scene)


func _look_key() -> String:
	var card := _VISIT.card()
	return JSON.stringify([card.get("layout", {}), card.get("tokens", [])])


func _send_out() -> void:
	var toon := get_parent()
	if toon == null or not toon.has_method("teleport_to_hood"):
		return
	set_process(false)
	var tasks: Variant = toon.get("_tasks")
	var hood := 0
	if tasks is Object and is_instance_valid(tasks):
		hood = int((tasks as Object).call("return_hood"))
	hood = hood if hood > 0 else _PLACES.TTC
	if bool(toon.call("_is_sad")):
		# A sad Toon can't throw a hole, and still can't stay. They get better
		# in a playground, so Cog Headquarters won't do.
		if not _PLACES.is_playground(hood):
			hood = _PLACES.TTC
		toon.set("teleport_in", true)
		ToonLoading.change_to(_PLACES.scene_for(hood))
		return
	toon.call("teleport_to_hood", hood, false)
	# Busy hands, such as an open wardrobe, can refuse the first try.
	await get_tree().create_timer(6.0).timeout
	_left = 0.1
	set_process(true)


## One line and an OK button, over everything but the loading screen.
static func notice(parent: Node, text: String) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 80
	parent.add_child(layer)
	var frame := TextureRect.new()
	frame.texture = _DIALOG
	frame.modulate = Color(1, 1, 0.75, 1)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(frame)
	var message := Label.new()
	message.text = text
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(message)
	var button := TextureButton.new()
	button.name = "Ok"
	button.texture_normal = _OK_UP
	button.texture_pressed = _OK_DOWN
	button.texture_hover = _OK_HOVER
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	ToonGui.button_sounds(button)
	button.pressed.connect(layer.queue_free)
	layer.add_child(button)
	var view := parent.get_viewport().get_visible_rect().size
	ToonGui.place(frame, view, 0.0, 0.05, 1.5, 0.95)
	ToonGui.style_label(message, Color(0.08, 0.08, 0.08), maxi(int(round(0.06 * view.y * 0.5)), 1), Color(0, 0, 0, 0), 0)
	ToonGui.place(message, view, 0.0, 0.14, 1.2, 0.5)
	ToonGui.place(button, view, 0.0, -0.25, 0.13, 0.13)
	return layer
