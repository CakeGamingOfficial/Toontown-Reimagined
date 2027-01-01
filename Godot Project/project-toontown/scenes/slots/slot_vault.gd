extends Control

## What a jackpot feels like. The Toon stands over a whole vault of jellybeans, dives in and
## swims around in them while the counter races up.

signal finished
signal sound(path: String, pitch: float)
signal splash(at: Vector2)

const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _SFX := "res://assets/audio/sfx/"
const _SEA := 17.0
const _BEANS := 2600
const _FALLING := 170
const _BOARD := Vector3(0.0, 11.0, -11.0)
const _JUMP_AT := 1.9
const _DIVE := 1.15
const _UNDER := 0.9
const _COUNT := 6.5
const _ENDS := 12.0
const _LINES: PackedStringArray = ["I'm rich! I'm RICH!", "Last one in is a rotten Cog!", "So many jellybeans!"]

var won := 0
var mega := false
var _clock := 0.0
var _port: SubViewport
var _camera := Camera3D.new()
var _toon: ToonActor
var _holder := Node3D.new()
var _falling := MultiMeshInstance3D.new()
var _drops: Array[Vector4] = []
var _swimming := false
var _wet := false
var _said := -1
var _words := Control.new()
var _button: Button
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.msaa_3d = Viewport.MSAA_2X
	_port.handle_input_locally = false
	frame.add_child(_port)
	_build()
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.draw.connect(_draw_words)
	add_child(_words)
	_button = _BUTTON.make(self, "yes", "Collect!", _LOOK.GREEN, _finish)
	modulate.a = 0.0


func _build() -> void:
	var world := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0.24, 0.1, 0.06)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color(1.0, 0.93, 0.8)
	sky.ambient_light_energy = 0.85
	world.environment = sky
	_port.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.82)
	sun.light_energy = 0.9
	sun.rotation_degrees = Vector3(-52.0, 32.0, 0.0)
	_port.add_child(sun)
	_camera.fov = 52.0
	_port.add_child(_camera)
	_camera.current = true
	_build_room()
	_build_sea()
	_toon = ToonActor.new()
	_toon.set("follows_ground", false)
	_port.add_child(_holder)
	_holder.add_child(_toon)
	var style := ToonRoster.selected_style()
	if style != null:
		_CLOSET.dress(style)
		_toon.show_style(style)
		_toon.wear_accessories(_CLOSET.accessory_ids())
	# Facing the camera. A Toon's own front is away from it.
	_holder.position = _BOARD
	_holder.rotation.y = PI
	_toon.set_expression("happy")


func _paint(tint: Color, shine := 0.0) -> StandardMaterial3D:
	var coat := StandardMaterial3D.new()
	coat.albedo_color = tint
	coat.metallic = 0.0
	coat.roughness = 1.0 - shine
	return coat


func _block(size: Vector3, at: Vector3, tint: Color, shine := 0.3) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _paint(tint, shine)
	piece.mesh = mesh
	piece.position = at
	_port.add_child(piece)
	return piece


## A round vault with gold posts, and a diving board that sticks out over the beans.
func _build_room() -> void:
	var wall := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = _SEA + 1.0
	tube.bottom_radius = _SEA + 1.0
	tube.height = 44.0
	tube.cap_bottom = false
	tube.cap_top = false
	tube.radial_segments = 40
	var coat := _paint(Color(0.62, 0.3, 0.16))
	coat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tube.material = coat
	wall.mesh = tube
	wall.position.y = 14.0
	_port.add_child(wall)
	for index in 16:
		var turn := TAU * float(index) / 16.0
		var post := _block(Vector3(1.3, 44.0, 0.8), Vector3(cos(turn), 0.0, sin(turn)) * (_SEA + 0.5) + Vector3(0.0, 14.0, 0.0), Color(1.0, 0.76, 0.22), 0.6)
		post.rotation.y = -turn + PI * 0.5
	for high: float in [3.4, 15.0, 27.0]:
		var hoop := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = _SEA - 0.1
		ring.outer_radius = _SEA + 1.1
		ring.material = _paint(Color(1.0, 0.8, 0.3), 0.6)
		hoop.mesh = ring
		hoop.position.y = high
		_port.add_child(hoop)
	_block(Vector3(3.4, 0.35, 8.0), Vector3(0.0, _BOARD.y - 0.18, -14.0), Color(0.95, 0.95, 1.0))
	_block(Vector3(3.0, 0.1, 7.6), Vector3(0.0, _BOARD.y, -14.0), Color(0.2, 0.62, 0.95))
	for side: float in [-1.4, 1.4]:
		_block(Vector3(0.5, 14.0, 0.5), Vector3(side, _BOARD.y - 7.2, -15.6), Color(1.0, 0.78, 0.25), 0.6)


static func _height(x: float, z: float) -> float:
	var far := Vector2(x, z).length() / _SEA
	return 1.5 * sin(x * 0.34 + 0.6) * cos(z * 0.3) + 2.4 * smoothstep(0.55, 1.0, far)


static func _bean_mesh() -> CapsuleMesh:
	var bean := CapsuleMesh.new()
	bean.radius = 0.34
	bean.height = 1.15
	bean.radial_segments = 10
	bean.rings = 3
	var coat := StandardMaterial3D.new()
	coat.vertex_color_use_as_albedo = true
	coat.roughness = 0.25
	bean.material = coat
	return bean


static func _bean_tint() -> Color:
	return Color.from_hsv([0.0, 0.07, 0.14, 0.33, 0.55, 0.78, 0.9].pick_random(), randf_range(0.6, 0.85), 1.0)


static func _heap(many: int) -> MultiMesh:
	var heap := MultiMesh.new()
	heap.transform_format = MultiMesh.TRANSFORM_3D
	heap.use_colors = true
	heap.mesh = _bean_mesh()
	heap.instance_count = many
	for index in many:
		heap.set_instance_color(index, _bean_tint())
	return heap


func _build_sea() -> void:
	var heap := _heap(_BEANS)
	for index in _BEANS:
		var far := sqrt(randf()) * _SEA
		var turn := randf() * TAU
		var at := Vector3(cos(turn) * far, 0.0, sin(turn) * far)
		at.y = _height(at.x, at.z) + randf_range(-0.35, 0.15)
		heap.set_instance_transform(index, Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU), at))
	var sea := MultiMeshInstance3D.new()
	sea.multimesh = heap
	_port.add_child(sea)
	# What shows between the beans on top.
	var bed := MeshInstance3D.new()
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	for column in 24:
		for line in 24:
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var x := (float(column) + corner.x - 12.0) / 12.0 * (_SEA + 1.0)
				var z := (float(line) + corner.y - 12.0) / 12.0 * (_SEA + 1.0)
				skin.add_vertex(Vector3(x, _height(x, z) - 0.3, z))
	skin.generate_normals()
	bed.mesh = skin.commit()
	bed.material_override = _paint(Color(0.86, 0.42, 0.3))
	_port.add_child(bed)
	_falling.multimesh = _heap(_FALLING)
	_port.add_child(_falling)
	for index in _FALLING:
		_drops.append(_drop(randf_range(4.0, 38.0)))


## Not so far out that a bean falls right past the camera.
static func _drop(high: float) -> Vector4:
	var at := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 8.5
	return Vector4(at.x, high, at.y - 2.0, randf() * TAU)


func _process(delta: float) -> void:
	_clock += delta
	modulate.a = clampf(_clock * 2.5, 0.0, 1.0)
	var k := minf(size.y / 720.0, size.x / 900.0)
	_button.call("seat", size.x / k * 0.5 - 90.0, 648.0, 180.0, 48.0, k)
	_button.set("letters", 24.0)
	_button.visible = _clock > 3.0
	_rain(delta)
	_move_toon()
	_move_camera(delta)
	var line := int((_clock - 4.4) / 2.5) if _clock > 4.4 else -1
	if line != _said and line < _LINES.size() and line >= 0:
		_said = line
		sound.emit("res://assets/audio/emotes/laugh.ogg", 1.1)
	_words.queue_redraw()
	if _clock >= _ENDS:
		_finish()


func _rain(delta: float) -> void:
	var heap := _falling.multimesh
	for index in _drops.size():
		var drop := _drops[index]
		drop.y -= delta * (13.0 + float(index % 7))
		if drop.y < _height(drop.x, drop.z):
			drop = _drop(34.0) if _clock < 9.0 else Vector4(0.0, -60.0, 0.0, drop.w)
		_drops[index] = drop
		heap.set_instance_transform(index, Transform3D(Basis.from_euler(Vector3(drop.w + _clock * 4.0, drop.w, 0.0)), Vector3(drop.x, drop.y, drop.z)))


func _move_toon() -> void:
	var jump := _clock - _JUMP_AT
	if jump < 0.0:
		_toon.pose_action("happy", fmod(_clock, maxf(_toon.action_length("happy"), 0.1)))
		return
	if jump < _DIVE:
		# Up off the board, then over and down head first.
		var part := jump / _DIVE
		_toon.pose_action("jump", minf(jump, _toon.action_length("jump") * 0.5))
		_holder.position = Vector3(0.0, lerpf(_BOARD.y, -2.0, part * part) + 3.4 * sin(part * PI), lerpf(_BOARD.z, 1.0, part))
		_holder.rotation = Vector3(0.0, PI, 0.0)
		_holder.rotate_x(lerpf(0.0, PI * 0.95, smoothstep(0.15, 0.95, part)))
		return
	if not _wet:
		_wet = true
		sound.emit(_SFX + "MG_pairing_all_matched.ogg", 0.8)
		splash.emit(_camera.unproject_position(Vector3(0.0, 1.5, 1.0)))
	var under := jump - _DIVE
	_toon.visible = under > _UNDER * 0.75
	if not _toon.visible:
		return
	if not _swimming:
		_swimming = true
		_toon.release_pose()
		_toon.pose_swimming(false)
		splash.emit(_camera.unproject_position(Vector3(0.0, 1.5, 1.0)))
	var around := (under - _UNDER) * 0.8
	var at := Vector3(sin(around) * 6.0, 0.0, 1.0 + cos(around) * 5.0 - 5.0)
	var ahead := Vector3(sin(around + 0.05) * 6.0, 0.0, 1.0 + cos(around + 0.05) * 5.0 - 5.0) - at
	# Over and under the beans like a dolphin.
	at.y = _height(at.x, at.z) + 1.3 + 0.9 * sin(under * 3.4) - 2.2 * clampf(1.0 - (under - _UNDER * 0.75) * 3.0, 0.0, 1.0)
	_holder.position = at
	_holder.rotation = Vector3(0.0, atan2(-ahead.x, -ahead.z), 0.0)


func _move_camera(delta: float) -> void:
	var at := Vector3(5.0, 15.0, 8.5)
	var look := _BOARD + Vector3(0.0, 1.6, 0.0)
	if _clock > _JUMP_AT + 0.35:
		var turn := (_clock - _JUMP_AT) * 0.16 + 0.4
		at = Vector3(sin(turn) * 13.0, 8.6, cos(turn) * 13.0)
		look = Vector3(0.0, 1.4, -2.0)
		if _clock < _JUMP_AT + _DIVE:
			look = _holder.position + Vector3(0.0, 2.5, 0.0)
	var ease_in := 1.0 if _clock < 0.1 else 1.0 - exp(-3.2 * delta)
	_camera.position = _camera.position.lerp(at, ease_in)
	_aim = _aim.lerp(look, 1.0 if _clock < 0.1 else 1.0 - exp(-(9.0 if _clock < _JUMP_AT + _DIVE else 4.5) * delta))
	_camera.look_at(_aim)

var _aim := Vector3.ZERO


func _draw_words() -> void:
	var k := minf(size.y / 720.0, size.x / 900.0)
	var middle := size.x * 0.5
	var beat := 1.0 + 0.05 * sin(_clock * 7.0)
	_ART.write(_words, "MEGA JACKPOT!" if mega else "JACKPOT!", Vector2(middle, 74.0 * k), int(88.0 * beat * k), size.x * 0.96, Color(1.0, 0.86, 0.25), Color(0.6, 0.04, 0.16), int(20.0 * k))
	var shown := roundi(float(won) * smoothstep(0.0, 1.0, clampf(_clock / _COUNT, 0.0, 1.0)))
	_ART.write(_words, "%s jellybeans" % _commas(shown), Vector2(middle, 146.0 * k), int(46.0 * k), size.x * 0.9, Color.WHITE, Color(0.35, 0.1, 0.05), int(13.0 * k))
	if _said < 0 or _done:
		return
	var head := _camera.unproject_position(_holder.position + Vector3(0.0, 3.0, 0.0))
	var wide := 300.0 * k
	var bubble := Rect2(Vector2(clampf(head.x - wide * 0.5, 10.0, size.x - wide - 10.0), clampf(head.y - 84.0 * k, 190.0 * k, size.y - 150.0 * k)), Vector2(wide, 52.0 * k))
	_words.draw_colored_polygon(PackedVector2Array([Vector2(head.x - 10.0 * k, bubble.end.y - 3.0), Vector2(head.x + 12.0 * k, bubble.end.y - 3.0), Vector2(head.x, bubble.end.y + 20.0 * k)]), Color.WHITE)
	_ART.blob(_words, bubble, 24.0 * k, Color.WHITE, Color(0.96, 0.96, 1.0))
	_ART.write(_words, _LINES[mini(_said, _LINES.size() - 1)], bubble.get_center(), int(22.0 * k), wide - 24.0 * k, Color(0.15, 0.1, 0.2))


static func _commas(amount: int) -> String:
	var words := str(amount)
	for at in range(words.length() - 3, 0, -3):
		words = words.insert(at, ",")
	return words


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
