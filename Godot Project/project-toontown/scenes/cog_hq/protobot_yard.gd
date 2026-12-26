extends Node3D

## Protobot HQ, zone 14000: the yard past the end of Pitchfork Place. This sits on
## the yard model. It puts up the tunnel, the names, plain solids, everything that
## moves, and the four sets of doors, which stay shut until there is something
## behind them. The model carries its own light in its vertex colors.
## Its axes are Panda's: X across, Y north, Z up. The tunnel is at the south end.

const _PLAN := "res://assets/cog_hq/protobot/proto_yard.json"
const _HEADS := "res://assets/cogs/heads/%s.glb"
const _LINK := "linktunnel_ff_7300_DNARoot"
const _MOUTH := Vector3(0.0, -175.0, 0.0)
## Panda's axes in Godot, for something that stands on a node of the model.
const _STAND := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
const _CRASH_FROM := -140.0
const _CRASH_AT := 5.2
const _INK := Color(1.0, 0.72, 0.3)

## Each set of doors: where its middle is, the way it looks, how wide the doorway
## is, the name over it, how high the name is and the room the letters have.
const _DOORS: Array[Dictionary] = [
	{"at": Vector3(0, 134, 0), "out": Vector3(0, -1, 0), "wide": 20.0, "name": "PROTOBOT HQ", "high": 27.3, "room": Vector2(30, 7.5)},
	{"at": Vector3(-134, 70, 0), "out": Vector3(1, 0, 0), "wide": 18.0, "name": "PROTOTYPE WORKS", "high": 21.2, "room": Vector2(23, 5)},
	{"at": Vector3(134, 70, 0), "out": Vector3(-1, 0, 0), "wide": 18.0, "name": "TEST CHAMBER", "high": 20.2, "room": Vector2(23, 4.4)},
	{"at": Vector3(134, -60, 0), "out": Vector3(-1, 0, 0), "wide": 18.0, "name": "BLUEPRINT HALL", "high": 20.6, "room": Vector2(23, 4.6)},
]
const _SHUT := "This part of Protobot HQ is still being built.\n\nThe Protobots say it will be ready soon. They also said that about everything else."

var _age := 0.0
var _told := -1
var _buggy: Node3D
var _head: Node3D
var _crane: Node3D
var _floaters: Array[Node3D] = []
var _gears: Array[Node3D] = []
var _lamps: Array[Node3D] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_use_painted_light()
	_block()
	_tunnel()
	for door: Dictionary in _DOORS:
		_letter(String(door["name"]), door["at"] as Vector3 + (door["out"] as Vector3) * 2.0 + Vector3(0, 0, float(door["high"])), door["out"], door["room"])
	_letter("PITCHFORK PLACE", _MOUTH + Vector3(0, 4.0, 18.2), Vector3(0, 1, 0), Vector2(24, 2.6))
	_letter("FUNNY FARM", _MOUTH + Vector3(0, 4.0, 15.4), Vector3(0, 1, 0), Vector2(20, 2.2))
	_buggy = _part("Buggy")
	_head = _part("BigHead")
	_crane = _part("Crane")
	for index: int in [1, 2]:
		_gears.append(_part("Gear%d" % index))
		_lamps.append(_part("Lamp%d" % index))
		_fill_tank(_part("Glass%d" % index), ["lr", "bt"][index - 1])
	var driver := _model_head("td", 1.52)
	if _buggy != null and driver != null:
		driver.transform = Transform3D(_STAND * Basis(Vector3.UP, PI), Vector3(0.0, -2.4, 9.28))
		_buggy.add_child(driver)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_age += delta
	for index: int in _floaters.size():
		var head := _floaters[index]
		head.position.y = 4.2 + sin(_age * 0.8 + float(index) * 1.7) * 0.9
		head.rotation.y = -PI * 0.5 + sin(_age * 0.35 + float(index)) * 0.9
	for index: int in _gears.size():
		_gears[index].rotation = Vector3(0.0, _age * (0.4 if index == 0 else -0.48), 0.0)
	for index: int in _lamps.size():
		_lamps[index].visible = fposmod(_age + float(index) * 0.6, 1.6) < 1.0
	if _crane != null:
		_crane.rotation = Vector3(0.0, 0.0, 0.5 + sin(_age * 0.11) * 0.75)
	if _head != null:
		# It looks slowly around the yard, with a jerk now and then.
		var jerk := 0.05 * sin(_age * 31.0) if fposmod(_age, 7.0) < 0.35 else 0.0
		_head.rotation = Vector3(0.08, 0.0, sin(_age * 0.4) * 0.3 + jerk)
	_run_buggy()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or get_parent() == null:
		return
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	var body := get_parent().get_node_or_null("Player") as Node3D
	if toon == null or body == null:
		return
	var here := to_local(body.global_position)
	var near := -1
	for index: int in _DOORS.size():
		var door := _DOORS[index]
		var out: Vector3 = door["out"]
		var gap := Vector3(here.x, -here.z, 0.0) - (door["at"] as Vector3)
		if gap.dot(out) < 4.0 and absf(gap.cross(out).z) < float(door["wide"]) * 0.5:
			near = index
	if near < 0:
		_told = -1
	elif _told != near and not bool(toon.call("battle_busy")) and toon.has_method("show_popup"):
		_told = near
		toon.call("show_popup", _SHUT)


## Off it goes, into the wall, a moment to think about it, and back again.
func _run_buggy() -> void:
	if _buggy == null:
		return
	var clock := fposmod(_age, 15.0)
	var along := _CRASH_FROM
	var squash := 0.0
	if clock > 2.0 and clock <= 4.6:
		along = lerpf(_CRASH_FROM, _CRASH_AT, pow((clock - 2.0) / 2.6, 2.0))
	elif clock > 4.6 and clock <= 7.0:
		var since := clock - 4.6
		squash = exp(-since * 4.0) * cos(since * 22.0)
		along = _CRASH_AT - absf(squash) * 1.4
	elif clock > 7.0 and clock <= 14.4:
		along = lerpf(_CRASH_AT, _CRASH_FROM, smoothstep(7.0, 14.4, clock))
	_buggy.position.y = along
	_buggy.scale = Vector3(1.0 + squash * 0.12, 1.0 - squash * 0.2, 1.0 + squash * 0.14)


func _part(wanted: String) -> Node3D:
	return find_child(wanted, true, false) as Node3D


func _fill_tank(tank: Node3D, code: String) -> void:
	var head := _model_head(code, 2.5)
	if tank == null or head == null:
		return
	var stand := Node3D.new()
	stand.basis = _STAND
	tank.add_child(stand)
	stand.add_child(head)
	_floaters.append(head)


func _model_head(code: String, size: float) -> Node3D:
	var packed := load(_HEADS % code) as PackedScene
	if packed == null:
		return null
	var holder := Node3D.new()
	var head := packed.instantiate() as Node3D
	head.scale = Vector3.ONE * size
	holder.add_child(head)
	return holder


func _use_painted_light() -> void:
	for item: Node in find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if part.mesh == null:
			continue
		for index: int in part.mesh.get_surface_count():
			var paint := part.mesh.surface_get_material(index) as BaseMaterial3D
			if paint == null:
				continue
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true
			paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## Plain boxes, as [width, height, depth, x, y, z] in Godot's axes.
func _block() -> void:
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PLAN))
	if not (plan is Dictionary):
		return
	var body := StaticBody3D.new()
	body.name = "YardSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	for row: Array in (plan as Dictionary).get("solid", []):
		var box := BoxShape3D.new()
		box.size = Vector3(row[0], row[1], row[2])
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(row[3], row[4], row[5])
		body.add_child(shape)
	add_child(body)


## The shaft is part of the model. tunnel_links.gd looks for this name, and the toon
## runs along tunnel_origin, whose +Y points out into the yard.
func _tunnel() -> void:
	var link := Node3D.new()
	link.name = _LINK
	link.set_meta("link_from_zone", 14000)
	var origin := Node3D.new()
	origin.name = "tunnel_origin"
	origin.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(_MOUTH.x, 0.0, -_MOUTH.y))
	link.add_child(origin)
	add_child(link)


## Flat letters as large as the board allows, in Panda axes.
func _letter(text: String, at: Vector3, out: Vector3, room: Vector2) -> void:
	var label := Label3D.new()
	label.name = "YardSign"
	label.text = text
	label.font = ToonGui.suit_font()
	label.font_size = 96
	label.outline_size = 0
	label.modulate = _INK
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96)
	label.pixel_size = minf(room.x / maxf(size.x, 1.0), room.y / maxf(label.font.get_ascent(96), 1.0))
	label.position = Vector3(at.x, at.z, -at.y)
	label.rotation.y = atan2(out.x, -out.y)
	add_child(label)
