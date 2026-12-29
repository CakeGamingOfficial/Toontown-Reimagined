extends Node3D

## A facility room that was not in the original game, built from code. A room has its
## own script in new_rooms, and new_rooms.gd says which building it belongs to.
##
## Y is up. The way in is at WAY_IN and the way out at WAY_OUT, and -Z of both goes the
## way a Toon walks. The doorways are 15 feet wide and 15 tall, like the original ones.

const _PLACES := preload("res://scenes/places/hood_places.gd")
const _ARRIVAL := preload("res://scenes/playgrounds/playground_toon.gd")
const _FACTORY := preload("res://scenes/cog_hq/factory_elevator.gd")
const TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")

const DOOR := 15.0
const _WALL := 1.0
## The clock goes around once an hour, so a beat has to fit an hour evenly.
const HOUR := 3600.0

## Which way the room is set up. The floor's number picks it before the room is added.
var version := 0
## True once the helper button is pressed.
var safe := false

var _time := 0.0
var _leaving := false
## True once the Toon has been told what to do here.
var _met := false
var _sheets: Dictionary[String, SurfaceTool] = {}
var _skins: Dictionary[String, Material] = {}
var _tiles: Dictionary[String, float] = {}
var _still: StaticBody3D
## What was done here on a trip nobody else can see.
var _alone: Dictionary[String, Variant] = {}
var _hurt_until: Dictionary[String, float] = {}
var _shove := Vector3.ZERO
var _shove_left := 0.0


func _ready() -> void:
	# The building makes what it loads solid. A new room brings its own solids.
	set_meta("own_solid", true)
	_time = fposmod(ToonNet.now(), HOUR)
	_still = StaticBody3D.new()
	_still.name = "Solids"
	_still.collision_layer = 1
	_still.collision_mask = 0
	add_child(_still)
	_build()
	_commit()


func _physics_process(delta: float) -> void:
	if _leaving:
		return
	var behind := wrapf(fposmod(ToonNet.now(), HOUR) - fposmod(_time, HOUR), -HOUR * 0.5, HOUR * 0.5)
	_time += maxf(delta + behind * (1.0 if behind > 0.5 else 0.1), 0.0)
	var body := _body()
	if body != null and _shove_left > 0.0:
		_shove_left -= delta
		body.move_and_collide(_shove * delta)
	if not is_visible_in_tree():
		return
	var here := body != null and _here(body)
	if here and not _met and not _busy():
		_met = true
		var hint := String(get_script().get_script_constant_map().get("HINT", ""))
		if hint != "":
			_say(hint)
	_run(delta, body, here and not _busy())


## Lays out the room. Called once.
func _build() -> void:
	pass


## Moves what moves. The Toon may only be hurt or pushed when `free` is true.
func _run(_delta: float, _the_toon: CharacterBody3D, _free: bool) -> void:
	pass


## A helper button was pressed. Quiet is for a Toon who comes in afterward.
func shut(_quiet: bool) -> void:
	safe = true


# What a room is made of


## A look for blocks. `tile` is how many feet one picture covers.
func _skin(skin: String, picture: String, tile: float, tint := Color.WHITE) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(picture) as Texture2D
	paint.albedo_color = tint
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	paint.metallic_specular = 0.0
	_skins[skin] = paint
	_tiles[skin] = tile


static func plain(color: Color, glow := 0.0) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.9
	paint.metallic_specular = 0.1
	if glow > 0.0:
		paint.emission_enabled = true
		paint.emission = color
		paint.emission_energy_multiplier = glow
	return paint


## A block that never moves. `turn` tilts it around its middle.
func _block(skin: String, size: Vector3, at: Vector3, solid := true, turn := Basis.IDENTITY) -> void:
	var half := size * 0.5
	for face: Array in [
		[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP],
	]:
		var out: Vector3 = face[0]
		var side: Vector3 = face[1]
		var up: Vector3 = face[2]
		_quad(skin, Transform3D(turn, at) * (out * half), turn * (side * half.dot(side.abs())), turn * (up * half.dot(up.abs())), turn * out)
	if solid:
		_solid(size, at, turn)


## One flat piece. The picture runs on from one piece to the next.
func _quad(skin: String, middle: Vector3, side: Vector3, up: Vector3, out: Vector3) -> void:
	if side.is_zero_approx() or up.is_zero_approx():
		return
	if not _sheets.has(skin):
		var sheet := SurfaceTool.new()
		sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sheets[skin] = sheet
	var tool := _sheets[skin]
	var tile := _tiles[skin]
	var corners: Array[Vector3] = [middle - side - up, middle - side + up, middle + side + up, middle + side - up]
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(out) > 0.0:
		corners.reverse()
	var across := side.normalized()
	var high := up.normalized()
	for pick: int in [0, 1, 2, 0, 2, 3]:
		var spot := corners[pick]
		# Low corners are a little darker, the way the old rooms are painted.
		var shade := 1.0 if absf(out.y) > 0.5 else clampf(0.62 + (spot.y - middle.y + up.length()) * 0.03, 0.62, 1.0)
		tool.set_color(Color(shade, shade, shade))
		tool.set_normal(out)
		tool.set_uv(Vector2(spot.dot(across), -spot.dot(high)) / tile)
		tool.add_vertex(spot)


func _solid(size: Vector3, at: Vector3, turn := Basis.IDENTITY) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	_still.add_child(shape)
	shape.transform = Transform3D(turn, at)


func _commit() -> void:
	for skin: String in _sheets:
		var mesh := MeshInstance3D.new()
		mesh.name = "Still_" + skin
		mesh.mesh = _sheets[skin].commit()
		mesh.material_override = _skins[skin]
		add_child(mesh)
	_sheets.clear()


## A wall across the room, `wide` feet along X and `tall` up from `at`, with a doorway
## in the middle whose floor is `sill` feet up.
func _door_wall(skin: String, wide: float, tall: float, at: Vector3, sill := 0.0) -> void:
	var side := (wide - DOOR) * 0.5
	for way: float in [-1.0, 1.0]:
		_block(skin, Vector3(side, tall, _WALL), at + Vector3(way * (DOOR + side) * 0.5, tall * 0.5, 0.0))
	var over := tall - sill - DOOR
	if over > 0.0:
		_block(skin, Vector3(DOOR, over, _WALL), at + Vector3(0.0, tall - over * 0.5, 0.0))
	if sill > 0.0:
		_block(skin, Vector3(DOOR, sill, _WALL), at + Vector3(0.0, sill * 0.5 - 0.02, 0.0))


## A row of lights under the ceiling, like the old rooms have.
func _lamp(at: Vector3, size := Vector3(14.0, 0.4, 2.0)) -> void:
	var frame := _piece(BoxMesh.new(), plain(Color(0.2, 0.2, 0.22)), at + Vector3.UP * 0.3)
	(frame.mesh as BoxMesh).size = size + Vector3(1.0, 0.2, 1.0)
	var bulb := _piece(BoxMesh.new(), plain(Color(1.0, 0.97, 0.85), 1.0), at)
	(bulb.mesh as BoxMesh).size = size


## Something to look at that may move.
func _piece(shape: Mesh, paint: Material, at: Vector3, onto: Node3D = null) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = paint
	(onto if onto != null else self as Node3D).add_child(mesh)
	mesh.position = at
	return mesh


## Something solid that moves. Move it and call _carry.
func _mover(size: Vector3, at: Vector3) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.position = at
	return body


func _words(text: String, at: Vector3, yaw: float, room: Vector2, ink: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = ToonGui.suit_font()
	label.font_size = 96
	label.outline_size = 0
	label.modulate = ink
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96)
	label.pixel_size = minf(room.x / maxf(size.x, 1.0), room.y / maxf(label.font.get_ascent(96), 1.0))
	add_child(label)
	label.position = at
	label.rotation.y = deg_to_rad(yaw)
	return label


func _sound(stream: AudioStream, at: Vector3, loud := 0.0, pitch := 1.0) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = stream
	voice.max_distance = 110.0
	voice.unit_size = 14.0
	voice.volume_db = loud
	voice.pitch_scale = pitch
	add_child(voice)
	voice.position = at
	voice.finished.connect(voice.queue_free)
	voice.play()


# The Toon


## Everyone in the group reads the same clock.
func clock() -> float:
	return _time


func _body() -> CharacterBody3D:
	var scene := get_tree().current_scene
	return scene.get_node_or_null("Player") as CharacterBody3D if scene != null else null


func _toon() -> Node:
	var scene := get_tree().current_scene
	return scene.get_node_or_null("PlaygroundToon") if scene != null else null


func _busy() -> bool:
	var toon := _toon()
	return toon == null or not toon.has_method("battle_busy") or bool(toon.call("battle_busy"))


func _here(body: Node3D) -> bool:
	var spot := to_local(body.global_position)
	for row: Array in get_script().get_script_constant_map()["SPACE"]:
		if spot.x > row[0] and spot.x < row[3] and spot.z > row[2] and spot.z < row[5]:
			return true
	return false


## Moves a Toon along with what they stand on.
func _carry(body: CharacterBody3D, by: Vector3) -> void:
	if body != null and by.length_squared() < 100.0:
		body.global_position += global_basis * by


## Carries a Toon along a belt. Walls still stop them.
func _drift(body: CharacterBody3D, by: Vector3) -> void:
	if body != null:
		body.move_and_collide(global_basis * by)


## What the group has done in this room. The server keeps it for the whole trip.
func _read(key: String, otherwise: Variant) -> Variant:
	var full := "room:%s:%s" % [name, key]
	if _in_factory():
		var shared: Dictionary = ToonNet.latest("factory:%d" % int(_FACTORY.trip_id)).get("marks", {})
		return shared.get(full, _alone.get(full, otherwise))
	return TRIPS.marks().get(full, otherwise)


func _write(key: String, value: Variant) -> void:
	var full := "room:%s:%s" % [name, key]
	if not _in_factory():
		TRIPS.mark(full, value)
	elif int(_FACTORY.trip_id) > 0:
		ToonNet.factory_act("mark", {"key": full, "value": value})
	else:
		_alone[full] = value


func _in_factory() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path.get_file() == "sellbot_factory.tscn"


## The blue message at the top of the screen.
func _say(text: String) -> void:
	var toon := _toon()
	if toon != null and toon.has_method("show_notice"):
		toon.call("show_notice", text)


## Knocks a Toon `far` feet along `way`, which is in the room's own directions.
func _knock(way: Vector3, far: float, seconds := 0.35) -> void:
	_shove = global_basis * way.normalized() * far / seconds
	_shove_left = seconds


## Takes Laff, but not again for `wait` seconds from the same thing. True if it did.
func _hurt(amount: int, key: String, wait := 1.5) -> bool:
	if amount <= 0 or _leaving or safe:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(_hurt_until.get(key, 0.0)):
		return false
	_hurt_until[key] = now + wait
	var toon := _toon()
	if toon == null or not toon.has_method("battle_loadout"):
		return false
	var loadout := toon.call("battle_loadout") as ToonLoadout
	if loadout == null or loadout.hp <= 0:
		return false
	var left := maxi(loadout.hp - amount, 0)
	loadout.set_hp(left, loadout.max_hp)
	loadout.save()
	if left == 0:
		_go_sad()
	return true


func _go_sad() -> void:
	_leaving = true
	var tasks := ToonTasks.for_selected()
	var place := get_tree().current_scene
	var hood := 0 if place == null else _PLACES.sad_home(place.scene_file_path, 0)
	if hood == 0 and tasks != null:
		hood = tasks.playground_hood()
	if hood == 0:
		hood = _PLACES.TTC
	_ARRIVAL.went_sad = true
	_ARRIVAL.teleport_in = true
	_ARRIVAL.portal_in = true
	ToonLoading.change_to(_PLACES.scene_for(hood))
