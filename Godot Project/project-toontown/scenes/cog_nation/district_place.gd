extends "res://scenes/cog_nation/nation_place.gd"

## What the districts of the Cog Nation city have in common. city_place.gd sets each one down. The
## model, the things in it that move and the plan that says where they go come from
## tools/pipeline_pass/district_base.py and the district's own file next to it. Everything here is
## only for show, so nothing of it is sent to the other players.

const _SPEECH := preload("res://scenes/chat/speech_box.gd")
const _NO_SFX := "res://assets/audio/sfx/MG_neg_buzzer.ogg"

## Further off than this nothing moves, and the small things that move are not drawn.
const _AWAKE := 1000.0
const _SMALL_SIGHT := 900.0
## How long the two sets of bulbs take turns for.
const _BLINK := 0.42
## How close a Toon stands to the card reader, and how long words stay up.
const _AT_READER := 13.0
const _TALK := 5.5
const _FALL_GRAVITY := 46.0

## Set by each district: the name of its files and what its card reader says.
var slug := ""
var no_card := ""

var _bits: Node3D
var _signs: Array[Dictionary] = []
var _bulbs_a: Node3D
var _bulbs_b: Node3D
var _reader := Vector3.INF
var _was_reading := false
var _middle := Vector3.ZERO
var _bubble: PanelContainer
var _words: Label
var _talks_at := Vector3.ZERO
var _talks_left := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FOLDER + slug + ".json"))
	var model := load(_FOLDER + slug + ".glb") as PackedScene
	var moving := load(_FOLDER + slug + "_bits.glb") as PackedScene
	if not (found is Dictionary) or model == null or moving == null:
		return
	var plan: Dictionary = found
	add_child(model.instantiate())
	_bulbs_a = _part("bulbs_a")
	_bulbs_b = _part("bulbs_b")
	_walls(plan)
	for row: Array in plan.get("slope", []):
		_slope(row)
	for row: Array in plan["label"]:
		_name_plate(row)
	get_parent().call("_plant", plan.get("many", {}))
	_bits = moving.instantiate() as Node3D
	add_child(_bits)
	_put_up_signs(plan)
	_furnish(plan)
	_use_painted_light()
	remove_child(_bits)
	_bits.free()
	var home: Array = plan["home"]
	_middle = Vector3(home[0], home[1], home[2])
	if plan.has("reader"):
		var row: Array = plan["reader"]
		_reader = Vector3(row[0], row[1], row[2])
	_make_bubble()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _bubble == null:
		return
	_age += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var blink := int(_age / _BLINK) % 2 == 0
	_bulbs_a.visible = blink
	_bulbs_b.visible = not blink
	_work_talk(delta, camera)
	if camera.global_position.distance_to(to_global(_middle)) > _AWAKE:
		return
	_work_moving()
	_work_signs()
	_work_sounds(camera)
	var place := get_parent().get_parent()
	var toon := place.get_node_or_null("PlaygroundToon")
	if toon == null or bool(toon.call("battle_busy")):
		return
	var who := place.get_node_or_null("Player") as Node3D
	if who != null:
		_work_toon(who.global_position)
		_work_reader(who.global_position)


## The four things a district does in its own way: set down what moves, move it, make it heard,
## and answer a Toon who stands at this spot.
func _furnish(_plan: Dictionary) -> void:
	pass


func _work_moving() -> void:
	pass


func _work_sounds(_camera: Camera3D) -> void:
	pass


func _work_toon(_at: Vector3) -> void:
	pass


func _work_reader(at: Vector3) -> void:
	if not _reader.is_finite():
		return
	var reading := _flat_far(at, to_global(_reader)) < _AT_READER
	if reading and not _was_reading:
		_play(_NO_SFX, -9.0)
		_talk(no_card, to_global(_reader) + Vector3(0.0, 2.0, 0.0))
	_was_reading = reading


## A copy of one of the moving things, where its row says: [what, x, y, z, turn, size, ...].
func _set_down(row: Array) -> Node3D:
	var thing := (_bits.find_child(String(row[0]), true, false) as Node3D).duplicate() as Node3D
	thing.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(row[4]))).scaled(Vector3.ONE * float(row[5])), Vector3(row[1], row[2], row[3]))
	thing.set_meta("rest", thing.transform)
	if row.size() > 6:
		thing.set_meta("beat", float(row[6]))
	add_child(thing)
	return thing


func _hide_small(thing: Node3D) -> void:
	for part: Node in [thing] + thing.find_children("*", "MeshInstance3D", true, false):
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).visibility_range_end = _SMALL_SIGHT


## Steps or the side of a bridge, as a slope. The row says where the top and the foot are and how wide it is.
func _slope(row: Array) -> void:
	var top := Vector3(row[0], row[1], row[2])
	var foot := Vector3(row[3], row[4], row[5])
	var along := foot - top
	var body := StaticBody3D.new()
	body.name = "Slope"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var box := BoxShape3D.new()
	box.size = Vector3(float(row[6]), 2.0, along.length())
	var shape := CollisionShape3D.new()
	shape.shape = box
	var tilt := Basis.looking_at(along.normalized(), Vector3.UP)
	shape.transform = Transform3D(tilt, (top + foot) * 0.5 - tilt.y)
	body.add_child(shape)


func _put_up_signs(plan: Dictionary) -> void:
	for row: Array in plan.get("flash", []):
		var lines: Array = row[0]
		var made: Array[Label3D] = []
		for line: Variant in lines:
			made.append(_plate_of(String(line), row, String(row[7])))
		_signs.append({"lines": made, "beat": float(row[8])})
	for row: Array in plan.get("lean", []):
		_plate_of(String(row[0]), row, String(row[7])).rotate_object_local(Vector3.RIGHT, deg_to_rad(float(row[8])))
	for row: Array in plan.get("flat", []):
		_plate_of(String(row[0]), row, String(row[7])).rotate_object_local(Vector3.RIGHT, -PI * 0.5)


## The same as everywhere in Cog Nation, but words on more than one line fill their board too.
func _name_plate(row: Array) -> void:
	super(row)
	var label := get_child(get_child_count() - 1) as Label3D
	var lines := String(row[0]).split("\n")
	if lines.size() < 2:
		return
	var wide := label.font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, label.font_size).x
	var tall := (label.font.get_height(label.font_size) + label.line_spacing) * float(lines.size())
	label.pixel_size = minf(float(row[5]) / maxf(wide, 1.0), float(row[6]) / maxf(tall, 1.0))


## The words of a row, [words, x, y, z, turn, width, height, color, ...], and the sign they make.
func _plate_of(words: String, row: Array, ink: String) -> Label3D:
	_name_plate([words, row[1], row[2], row[3], row[4], row[5], row[6], ink])
	return get_child(get_child_count() - 1) as Label3D


func _piece(title: String, on: Node3D, at: Vector3) -> Node3D:
	var thing := (_bits.find_child(title, true, false) as Node3D).duplicate() as Node3D
	thing.position = at
	on.add_child(thing)
	return thing


func _work_signs() -> void:
	for board: Dictionary in _signs:
		var lines: Array[Label3D] = board["lines"]
		var beat := float(board["beat"])
		var turn := int(_age / beat)
		# The words go out for a blink before the next ones come on.
		var lit := fposmod(_age, beat) > 0.12
		for index: int in lines.size():
			lines[index].visible = lit and index == turn % lines.size()


func _play(path: String, loud: float) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var speaker := ToonAudio.effect_player()
	speaker.stream = stream
	speaker.volume_db = loud
	add_child(speaker)
	speaker.play()
	speaker.finished.connect(speaker.queue_free)


func _flat_far(from: Vector3, to: Vector3) -> float:
	return Vector2(from.x - to.x, from.z - to.z).length()


func _talk(words: String, at: Vector3) -> void:
	ToonGui.show_speech(_words, words, 20)
	_talks_at = at
	_talks_left = _TALK


func _work_talk(delta: float, camera: Camera3D) -> void:
	_talks_left = maxf(_talks_left - delta, 0.0)
	_bubble.visible = _talks_left > 0.0 and not camera.is_position_behind(_talks_at)
	if _bubble.visible:
		_bubble.reset_size()
		var view := get_viewport().get_visible_rect()
		var spot := camera.unproject_position(_talks_at)
		ToonGui.seat_bubble(_bubble, spot, view)
		ToonGui.clear_of_chat(_bubble, spot, view)


## The voice on the line speaks in a Cog's box, which it gets for its lettering.
func _make_bubble() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PhoneTalk"
	add_child(layer)
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	_words = Label.new()
	ToonGui.style_label(_words, Color(0.05, 0.05, 0.08), 20, Color(0, 0, 0, 0), 0)
	_words.add_theme_font_override("font", ToonGui.suit_font())
	_bubble.add_child(_words)
	layer.add_child(_bubble)


## Coins or sand that drop all the time. The row says what, where, how big and how far they fall.
func _pour(row: Array) -> void:
	var part := _bits.find_child(String(row[0]), true, false) as MeshInstance3D
	if part == null:
		return
	var deep := float(row[6])
	var big := float(row[5])
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(3.4, 0.4, 2.6) * big
	way.direction = Vector3.DOWN
	way.spread = 8.0
	way.initial_velocity_min = 3.0
	way.initial_velocity_max = 7.0
	way.gravity = Vector3(0.0, -_FALL_GRAVITY, 0.0)
	way.particle_flag_rotate_y = true
	way.angle_min = -180.0
	way.angle_max = 180.0
	way.angular_velocity_min = -220.0
	way.angular_velocity_max = 220.0
	var life := sqrt(2.0 * deep / _FALL_GRAVITY)
	var coins := GPUParticles3D.new()
	coins.name = "CoinFall"
	coins.amount = maxi(int(90.0 * life), 12)
	coins.lifetime = life
	coins.preprocess = life
	coins.process_material = way
	coins.draw_pass_1 = part.mesh
	coins.position = Vector3(row[1], row[2], row[3])
	coins.visibility_aabb = AABB(Vector3(-12.0, -deep - 6.0, -12.0), Vector3(24.0, deep + 12.0, 24.0))
	coins.visibility_range_end = _SMALL_SIGHT
	add_child(coins)
