extends Node3D

## What the two Golf Course games share: where they stand in the room, the signs and the
## clock on the screen, the camera, and what the group hears of each other. The children
## of this are mole_field.gd and putting_green.gd. course_puzzles.gd owns them.

## Sent by mole_field.gd and putting_green.gd, so it looks unused in here.
@warning_ignore("unused_signal")
signal beaten(won: bool)

const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
## TTLocalizer.BattleGlobalAvPropStringsSingular, where it is not just "a".
const _ARTICLES: Dictionary[String, String] = {
	"Juggling Balls": "a set of", "Marbles": "a set of", "Quicksand": "a patch of", "Hypno-goggles": "a pair of",
	"Aoogah": "an", "Elephant Trunk": "an", "Anvil": "an", "TNT": "some", "Pixie Dust": "some",
}
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")

var piece := -1
var ent := 0
var spec: Dictionary = {}
var hazard := 20
var done := false
var playing := false
## Set by course_puzzles.gd while a battle or a panel has the toon.
var toon: Node

var _said: Dictionary = {}
var _layer: CanvasLayer
var _title: Label
var _count: Label
var _clock_face: TextureRect
var _clock_number: Label
var _title_left := 0.0
var _prize: Control
var _prize_left := 0.0
var _sounds: Dictionary = {}


## The games are laid out on the floor in the original's own axes: x across, y away from
## the entrance. This turns that spot into the world.
func setup(node: Node3D, room_piece: int, room_spec: Dictionary, hurts: int) -> void:
	piece = room_piece
	spec = room_spec
	ent = int(spec.get("id", 0))
	hazard = hurts
	var own := node.global_basis.orthonormalized()
	var across := own.x
	var away := own.y if absf(own.z.y) > 0.7 else -own.z
	across.y = 0.0
	away.y = 0.0
	global_transform = Transform3D(Basis(across.normalized(), Vector3.UP, -away.normalized()), node.global_position)


func at(x: float, y: float, up := 0.0) -> Vector3:
	return global_transform * Vector3(x, up, -y)


func key() -> String:
	return "game:%d:%d" % [piece, ent]


## One thing the whole group should know. It is also kept here, for a run with no group.
func tell(what: String, value: Variant) -> void:
	_said[what] = value
	_TRIPS.mark("%s:%s" % [key(), what], value)


func heard(what: String, fallback: Variant = null) -> Variant:
	var marks := _TRIPS.marks()
	var full := "%s:%s" % [key(), what]
	if marks.has(full):
		return marks[full]
	return _said.get(what, fallback)


func party() -> int:
	return clampi(_TRIPS.others(_place()).size() + 1, 1, 4)


## A win anyone else in the group brought in.
func win_shared() -> void:
	pass


func holds_camera() -> bool:
	return false


func aim(_camera: Camera3D) -> void:
	pass


func hurt(amount: int) -> void:
	if toon == null or not toon.has_method("battle_loadout"):
		return
	var loadout: Object = toon.call("battle_loadout")
	if loadout != null and loadout.has_method("take_damage"):
		loadout.call("take_damage", amount)
		loadout.call("save")
	ToonSpeech.speak(toon.call("battle_actor"), "Ouch!")


## DistributedGolfGreenGameAI.addGag: one gag of a random track, the biggest that fits. The
## original tried one track only, so a full one gave nothing. This goes on to the next.
func reward_gag() -> void:
	if toon == null or not toon.has_method("battle_loadout"):
		return
	var loadout: ToonLoadout = toon.call("battle_loadout")
	if loadout == null:
		return
	if loadout.pouch_full():
		_show_prize("Your gag pouch is full!", null)
		return
	var tracks: Array[int] = []
	for track: int in 7:
		if loadout.gag_usable(track, 0):
			tracks.append(track)
	tracks.shuffle()
	for track: int in tracks:
		for level: int in range(ToonLoadout.LAST_REGULAR, -1, -1):
			if loadout.purchase(track, level) > 0:
				_show_prize("You won %s %s!" % [_ARTICLES.get(loadout.gag_name(track, level), "a"), loadout.gag_name(track, level)], BattleMenu.icon_for(track, level))
				return


func sound(path: String, volume := 0.0) -> void:
	if not _sounds.has(path):
		var player := ToonAudio.effect_player()
		player.stream = ToonAudio.stream(path)
		add_child(player)
		_sounds[path] = player
	var heard_player: AudioStreamPlayer = _sounds[path]
	heard_player.volume_db = volume
	heard_player.play()


func _place() -> Node:
	return toon.get_parent() if toon != null else null


func _open_signs() -> void:
	if _layer != null:
		return
	_layer = CanvasLayer.new()
	_layer.layer = 28
	add_child(_layer)
	_title = _sign(0.16)
	_count = _sign(0.03)
	_clock_face = TextureRect.new()
	_clock_face.texture = _CLOCK
	_clock_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clock_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_clock_face)
	_clock_number = Label.new()
	_clock_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_clock_number)


func _close_signs() -> void:
	if _layer != null:
		_layer.queue_free()
	_layer = null
	_prize = null


func _sign(top: float) -> Label:
	var label := Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = _tall() * top
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(label)
	return label


func _tall() -> float:
	return get_viewport().get_visible_rect().size.y


func _show_title(text: String, seconds: float, color := Color(1.0, 0.85, 0.2)) -> void:
	if _layer == null:
		return
	ToonGui.style_title(_title, color, int(_tall() * 0.075))
	_title.text = text
	_title.visible = true
	_title_left = seconds


## The prize, for four seconds as in the original. It is beside the board, off the balls.
func _show_prize(text: String, icon: Texture2D) -> void:
	if _layer == null:
		return
	if _prize != null:
		_prize.queue_free()
	var side := _tall() * 0.13
	_prize = Control.new()
	_prize.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_prize)
	_prize.position = Vector2(_tall() * 0.02, _tall() * 0.3)
	_prize.size = Vector2(get_viewport().get_visible_rect().size.x * 0.24, _tall() * 0.3)
	if icon != null:
		var face := TextureRect.new()
		face.texture = icon
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		face.offset_left = -side * 0.5
		face.offset_right = side * 0.5
		face.offset_bottom = side
		_prize.add_child(face)
	var words := Label.new()
	words.text = text
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_title(words, Color.WHITE, int(_tall() * 0.045))
	words.autowrap_mode = TextServer.AUTOWRAP_WORD
	words.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	words.offset_top = side if icon != null else 0.0
	_prize.add_child(words)
	_prize_left = 4.0


func _show_count(text: String) -> void:
	if _layer == null or _count.text == text:
		return
	ToonGui.style_title(_count, Color(1.0, 1.0, 1.0), int(_tall() * 0.055))
	_count.text = text


func _show_clock(seconds: float) -> void:
	if _layer == null:
		return
	var view := get_viewport().get_visible_rect().size
	var side := view.y * 0.165
	_clock_face.position = Vector2(view.x - side * 1.25, side * 0.1)
	_clock_face.size = Vector2(side, side)
	var whole := maxi(ceili(seconds), 0)
	ToonGui.style_label(_clock_number, Color(1, 0, 0) if whole <= 5 else Color.BLACK, int(side * (0.3 if whole > 99 else 0.38)), Color.TRANSPARENT, 0)
	_clock_number.text = str(whole)
	ToonGui.clock_number(_clock_number, _clock_face.get_rect())


func _run_signs(delta: float) -> void:
	if _layer == null:
		return
	if _prize != null:
		_prize_left -= delta
		if _prize_left <= 0.0:
			_prize.queue_free()
			_prize = null
	if _title_left <= 0.0:
		return
	_title_left -= delta
	if _title_left <= 0.0:
		_title.visible = false


static func paint(color: Color, rough := 0.8) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	return mat


static func shape(parent: Node3D, mesh: Mesh, mat: Material, spot: Vector3, size := Vector3.ONE, turn := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	item.position = spot
	item.scale = size
	item.rotation_degrees = turn
	parent.add_child(item)
	return item


static func ball(radius := 1.0) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	return mesh


static func block(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func drum(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 20
	return mesh


## A gear lying flat, the mark of a Cog.
static func gear(parent: Node3D, radius: float, mat: Material, spot: Vector3) -> Node3D:
	var wheel := Node3D.new()
	wheel.position = spot
	parent.add_child(wheel)
	var ring := TorusMesh.new()
	ring.inner_radius = radius * 0.38
	ring.outer_radius = radius * 0.8
	ring.rings = 16
	ring.ring_segments = 8
	shape(wheel, ring, mat, Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	var tooth := block(Vector3(radius * 0.28, radius * 0.22, radius * 0.32))
	for index: int in 8:
		var way := index * TAU / 8.0
		shape(wheel, tooth, mat, Vector3(sin(way), 0.0, cos(way)) * radius * 0.85, Vector3.ONE, Vector3(0.0, rad_to_deg(way), 0.0))
	return wheel
