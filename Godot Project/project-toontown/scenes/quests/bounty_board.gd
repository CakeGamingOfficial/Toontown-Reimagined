extends Node3D

## The Bounty Board beside Toon HQ in each playground. It shows this Toon's Daily, Weekly and
## Mega-Boss Bounty as WANTED posters in chalk. A button comes up in front of it, for the panel
## where Bounties are picked and turned in. The boards are the owner's models, one for each
## playground.

const _MODELS := "res://assets/bounty_boards/"
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _POSTER := preload("res://scenes/quests/wanted_poster.gd")
const _BOUNTIES := preload("res://scenes/quests/bounties.gd")
const _PANEL := preload("res://scenes/quests/bounty_panel.gd")
const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _WARMUP := preload("res://scenes/boot/shader_warmup.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _NAME := "BountyBoard"
## How wide the board stands.
const _SIZE := 9.0
## The part of the model with the posters on it, under the BOUNTY BOARD heading, and the picture
## that goes there.
const _SLATE := Vector2(0.625, 0.3233)
const _MIDDLE := -0.061
const _PICTURE := Vector2i(1160, 600)
## The posters are only drawn once somebody is this close.
const _NEAR := 90.0
## The panel gets ready once somebody is this close.
const _WALKING_UP := 22.0
## Where a Toon has to stand for the button.
const _FRONT := Vector2(5.0, 6.5)

## By scene file: the model, where its feet stand, and the way it faces. 0 is toward +Z.
const _SPOTS: Dictionary = {
	"toontown_central.tscn": ["toontown_central", Vector3(43.0, 4.0, -18.0), 0.0],
	"donalds_dock.tscn": ["donalds_dock", Vector3(10.0, 3.5, -96.0), 60.0],
	"daisy_gardens.tscn": ["daisy_gardens", Vector3(-22.0, 0.0, -46.0), 90.0],
	"minnies_melodyland.tscn": ["minnies_melodyland", Vector3(57.0, -14.55, 8.0), -135.0],
	"the_burrrgh.tscn": ["the_burrrgh", Vector3(-90.0, 6.2, -46.0), 50.0],
	"donalds_dreamland.tscn": ["donalds_dreamland", Vector3(-27.0, -14.95, -11.0), 100.0],
	"funny_farm.tscn": ["funny_farm", Vector3(-19.0, 4.1, -98.0), 15.0],
	"acorn_oaks.tscn": ["acorn_acres", Vector3(23.0, 0.1, -97.0), -20.0],
}

var _sheet: MeshInstance3D
var _shown: Array[Dictionary] = []
var _window: SubViewport
var _frames := 0
## The pictures of the posters, while they are read in the background.
var _coming: Array[String] = []
var _waiting := 0
var _art: Array[Resource] = []
## The posters as they came back from the graphics card, until the board shows them.
var _taken: Image
var _wait := 0
var _prompt: Button
var _panel: CanvasLayer
## The files of the panel. They are read in the background once a Toon walks up, and let go when
## the Toon walks away.
var _asked: Array[String] = []
var _next := 0
var _panel_art: Array[Resource] = []
## Files that were still being read when the Toon walked away.
var _unwanted: Array[String] = []


static func place(host: Node) -> void:
	if host == null or Engine.is_editor_hint() or host.get_node_or_null(_NAME) != null:
		return
	var file := host.scene_file_path.get_file()
	if not _SPOTS.has(file):
		return
	var spot: Array = _SPOTS[file]
	var board := (load("res://scenes/quests/bounty_board.gd") as GDScript).new() as Node3D
	board.name = _NAME
	host.add_child(board)
	board.global_position = spot[1] as Vector3
	board.rotation_degrees.y = float(spot[2])
	board.call("_build", String(spot[0]))


func _build(model: String) -> void:
	set_process(false)
	var packed := load(_MODELS + model + ".glb") as PackedScene
	if packed == null:
		push_error("The bounty board %s is missing" % model)
		return
	var hold := Node3D.new()
	hold.scale = Vector3.ONE * _SIZE
	add_child(hold)
	var look := packed.instantiate() as Node3D
	hold.add_child(look)
	# The feet and the chalk sit at a different depth on each model.
	var feet := 0.46
	var face := 0.07
	for item: Node in look.find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(part.name).begins_with("BountyBoardTitle"):
			face = part.get_aabb().end.z + 0.002
		else:
			feet = -part.get_aabb().position.y
	hold.position.y = feet * _SIZE
	_solid()
	_sheet = MeshInstance3D.new()
	_sheet.name = "Chalk"
	var flat := QuadMesh.new()
	flat.size = _SLATE
	_sheet.mesh = flat
	_sheet.position = Vector3(0.0, _MIDDLE, face)
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.visible = false
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# The picture is taken over nothing, so its colors are already faded by how see-through it is.
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_PREMULT_ALPHA
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_sheet.material_override = paint
	hold.add_child(_sheet)
	var layer := CanvasLayer.new()
	layer.layer = 101
	add_child(layer)
	_prompt = _BUTTON.make(layer, "", "Bounty Board", _LOOK.GREEN, _open)
	_prompt.set("letters", 20.0)
	_prompt.visible = false
	get_viewport().size_changed.connect(_place_prompt)
	_place_prompt()
	var tick := Timer.new()
	tick.wait_time = 0.15
	tick.autostart = true
	tick.timeout.connect(_look_around)
	add_child(tick)


func _solid() -> void:
	var body := StaticBody3D.new()
	body.name = "BoardSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9 * _SIZE, 0.92 * _SIZE, 0.16 * _SIZE)
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	body.add_child(shape)
	add_child(body)


func _place_prompt() -> void:
	var view := get_viewport().get_visible_rect().size
	var k := _LOOK.step(view, 720.0)
	# In Handheld Mode the task tracker below it is taller.
	_prompt.call("seat", view.x * 0.5 / k - 125.0, view.y * (0.79 if _UI.handheld_on() else 0.83) / k - 24.0, 250.0, 48.0, k)


## Finds out how close the Toon being played is.
func _look_around() -> void:
	var player := get_parent().get_node_or_null("Player") as Node3D
	if player == null or not is_instance_valid(ToonTasks._live):
		return
	if not _unwanted.is_empty():
		_let_go()
	var spot := global_transform.affine_inverse() * player.global_position
	if spot.length() > _NEAR:
		return
	if spot.length() < _WALKING_UP:
		if _asked.is_empty() and not _shown.is_empty():
			_asked = _PANEL.files(_shown)
			_next = 0
			_PANEL.read_ahead()
		for path: String in _asked.slice(_next, _next + 2):
			_AHEAD.ask(path)
		_next = mini(_next + 2, _asked.size())
	elif not _asked.is_empty():
		_unwanted.append_array(_asked.slice(0, _next))
		_asked = []
		_panel_art = []
	var before := _prompt.visible
	_prompt.visible = _panel == null and absf(spot.x) < _FRONT.x and spot.z > 0.0 and spot.z < _FRONT.y and absf(spot.y) < 5.0 and _free()
	if _prompt.visible and not before:
		_place_prompt()
	_wait -= 1
	if _wait <= 0:
		_wait = 13  # About every two seconds.
		_write()


func _free() -> bool:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon == null or bool(toon.call("is_held")) or not ToonTasks._live.in_playground:
		return false
	var book: Variant = toon.get("_book")
	return not (book is Object and is_instance_valid(book) and bool((book as Object).call("is_open")))


## Draws the posters again when one of them has changed.
func _write() -> void:
	if is_processing():
		return
	var now: Array[Dictionary] = []
	for slot: String in _BOUNTIES.SLOTS:
		now.append(_POSTER.of_card(ToonTasks._live.bounty_card(slot)))
	if now == _shown:
		return
	_shown = now
	_coming = _POSTER.files(now, false).filter(ResourceLoader.exists)
	_waiting = 0
	set_process(true)


func _draw_posters() -> void:
	# One picture of all three, taken once. After that the board is a flat sheet with a picture.
	_window = SubViewport.new()
	_window.size = _PICTURE
	_window.disable_3d = true
	_window.transparent_bg = true
	add_child(_window)
	_frames = 0


## One poster in each frame, so that no single frame has to do all of the work.
func _add_poster(index: int) -> void:
	var poster := _POSTER.new()
	poster.position = Vector2(16.0 + index * (_POSTER.SMALL.x + 12.0), 4.0)
	poster.size = _POSTER.SMALL
	_window.add_child(poster)
	poster.show_look(_shown[index])
	_window.render_target_update_mode = SubViewport.UPDATE_ONCE


## Keeps the picture once it has been drawn. It gets smaller copies too, so the lines do not
## sparkle from far away. Each of these steps takes a while, so they all have their own frame.
func _process(_delta: float) -> void:
	if _taken != null:
		if not _taken.has_mipmaps():
			_taken.generate_mipmaps()
			return
		(_sheet.material_override as StandardMaterial3D).albedo_texture = ImageTexture.create_from_image(_taken)
		_sheet.visible = true
		_taken = null
		set_process(false)
		return
	if _window == null:
		if _waiting < _coming.size():
			_AHEAD.ask(_coming[_waiting])
			_waiting += 1
			return
		if not _WARMUP.letters_ready() or _coming.any(func(path: String) -> bool: return ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			return
		for path in _coming:
			_art.append(_AHEAD.take(path))
		_coming = []
		_draw_posters()
		return
	_frames += 1
	if _frames <= _shown.size():
		_add_poster(_frames - 1)
		return
	if _frames < _shown.size() + 3:
		return
	_taken = _window.get_texture().get_image()
	_window.queue_free()
	_window = null
	_art = []
	if _taken == null or _taken.is_empty():
		_taken = null
		_shown = []
		set_process(false)


## Lets go of files that nobody needs anymore, once they have been read. all does not wait for
## that, for when the board goes away.
func _let_go(all := false) -> void:
	var still: Array[String] = []
	for path in _unwanted:
		# Somebody may have taken it already, or the Toon is back and needs it after all.
		if not _AHEAD._asked.has(path) or _asked.has(path) or _coming.has(path):
			continue
		if not all and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			still.append(path)
		else:
			_AHEAD.take(path)
	_unwanted = still


func _exit_tree() -> void:
	_unwanted.append_array(_asked.slice(0, _next))
	_unwanted.append_array(_coming.slice(0, _waiting))
	if _panel != null:
		_unwanted.append_array(_panel.call("unread"))
	_asked = []
	_coming = []
	_let_go(true)


func _take_art() -> void:
	if not _panel_art.is_empty():
		return
	# Whatever is left is read at the same time instead of one after the other.
	for path in _asked.slice(_next):
		_AHEAD.ask(path)
	_next = _asked.size()
	for path in _asked:
		if ResourceLoader.exists(path):
			_panel_art.append(_AHEAD.take(path))


func _open() -> void:
	if _panel != null or not _free():
		return
	_take_art()
	_prompt.visible = false
	_hold(true)
	_panel = _PANEL.new()
	_panel.name = "BountyPanel"
	_panel.connect("closed", _shut)
	add_child(_panel)


func _shut() -> void:
	_unwanted.append_array(_panel.call("unread"))
	_panel = null
	_hold(false)
	_wait = 0


func _hold(holding: bool) -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon != null:
		toon.call("hold_for_race", holding)
	var player := get_parent().get_node_or_null("Player")
	if holding and player != null and player.has_method("set_locomotion"):
		player.call("set_locomotion", 0.0, false, false, 0.016)
