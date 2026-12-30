extends Node3D

## Everything that moves in the Mastermind's root cellar: his scarecrow, the glass tubes he grows
## Cogs in, the thought over a Toon he has called, the cable he plugs himself in with, and the
## storm. The rules of the fight are in think_tank.gd.
##
## It stands in the middle of the room. cog_building.gd tells it about the fight every frame, and
## street_fight.gd, gag_movie.gd and boss_farewell.gd call the rest through the "tank_show" group.

const _THINK := preload("res://scenes/battle/think_tank.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _LIGHTS := preload("res://scenes/battle/night_lights.gdshader")
const PROPS := "res://assets/buildings/boss/mastermind_%s.glb"
const _THOUGHT := "res://assets/buildings/boss/mastermind_thought.png"
const _POP := "res://assets/audio/sfx/GUI_balloon_popup.ogg"
const _BREAK := "res://assets/audio/battle/AA_drop_flowerpot.ogg"
const _RUMBLE := "res://assets/audio/battle/AA_drop_boat_miss.ogg"
const _BUBBLES := "res://assets/audio/battle/AA_squirt_glasswater.ogg"
## His scene: when the scarecrow looks up, when it falls over, when it hits the floor, and when he
## walks to his place.
const LOOKS_AT := 1.5
const _TIPS := 3.4
const _FALLEN := 3.95
const UP := 13.4
const CROW_SIZE := 1.35
const _HEAD_AT := Vector3(0.0, 5.9, 0.05)
const _HEAD_SIZE := 0.78
## How long a tube takes to come up, and how far under the floor it starts.
const RISE := 1.7
const _STAGGER := 0.35
const _DEEP := 13.0
const _POT := 1.35
## How big a Cog is with this many rounds to go until it is ripe.
const _GROWN: Dictionary = {2: 0.6, 1: 0.8}
const _BUBBLE_UP := 6.6
const _CLOUD_UP := 9.4
const _SOCKET := Vector3(-20.6, 9.4, -20.8)

var _crow: Node3D
var _crow_head: Node3D
var _dropped := false
var _clock := 0.0
var _tubes: Dictionary = {}
## Cogs that went down with their tubes. Nobody sees them again.
var _sunk: Array[Node3D] = []
var _thoughts: Dictionary = {}
var _clouds: Dictionary = {}
var _actor_of := Callable()
var _paint: ShaderMaterial
var _sheet: MeshInstance3D
var _dark := false
var _down := 0.0
var _flash := 0.0
var _links: MultiMeshInstance3D
var _sparks: MultiMeshInstance3D
var _plug: Node3D
var _boss: Node3D
var _plugged := 0.0
var _shook := 0.0


func _ready() -> void:
	add_to_group("tank_show")
	_crow = _prop("crow")
	_crow_head = _prop("crow_head")
	_crow_head.reparent(_crow, false)
	_crow_head.position = _HEAD_AT
	_crow_head.scale = Vector3.ONE * _HEAD_SIZE
	_crow_head.visible = true
	_crow.visible = true
	_crow.position = _PLACES.CROW
	_crow.rotation.y = _crow_faces()
	_crow.scale = Vector3.ONE * CROW_SIZE
	_make_sheet()
	_make_cable()


func _prop(prop: String) -> Node3D:
	var node := (load(PROPS % prop) as PackedScene).instantiate() as Node3D
	node.visible = false
	add_child(node)
	return node


## The glass of the roof comes down in pieces.
func roof() -> void:
	_sound("res://assets/audio/battle/AA_sound_Opera_Singer_Cog_Glass.ogg")
	for one: int in 3:
		var bits := _spray(global_position + Vector3.UP * 30.5, 40, mesh_of("shard"), 9.0, Vector3(6.0, 0.4, 6.0))
		bits.direction = Vector3.DOWN
		bits.lifetime = 2.4
		bits.scale_amount_min = 1.0
		bits.scale_amount_max = 2.6


static func take(host: Node, prop: String, size: float) -> Node3D:
	var held := (load(PROPS % prop) as PackedScene).instantiate() as Node3D
	host.add_child(held)
	held.scale = Vector3.ONE * size
	held.set_meta("size", size)
	held.visible = false
	return held


static func mesh_of(prop: String) -> Mesh:
	var scene := (load(PROPS % prop) as PackedScene).instantiate()
	var found: Mesh = null
	for part: Node in scene.find_children("*", "MeshInstance3D", true, false):
		found = (part as MeshInstance3D).mesh
		break
	scene.free()
	return found


func watch(fight: Dictionary, delta: float) -> void:
	_clock += delta
	var boss := _THINK.mastermind(fight)
	# While a movie plays, tell() changes these at the right moment.
	if String(fight.get("state", "")) != "movie":
		_dark = _THINK.storms(boss)
		_plugged = 1.0 if bool(boss.get("storm", false)) else 0.0
		_set_thoughts(boss.get("called", []))
		_set_clouds(boss.get("called", []) if _dark else [])
	_pose_thoughts()
	_pose_clouds()
	_pose_cable()
	_age_tubes(delta)
	_flash = maxf(_flash - delta, 0.0)
	_down = move_toward(_down, 1.0 if _dark else 0.0, delta / (0.5 if _dark else 0.8))
	var shown := 0.0 if _flash > 0.0 and sin(_flash * 40.0) > -0.2 else _down * 0.82
	_sheet.visible = shown > 0.0
	_paint.set_shader_parameter("down", shown)
	_paint.set_shader_parameter("middle", global_position)
	if not _crow.has_meta("scene") and not _dropped:
		# It is only a scarecrow. It just happens to watch everybody.
		_look_at_toons(fight, delta)


## The part of a beat that happens in the room. It comes when the move lands.
func tell(beat: Dictionary, actor_of: Callable) -> void:
	_actor_of = actor_of
	match String(beat.get("kind", "")):
		"called":
			_set_thoughts(beat.get("called", []))
		"mind_read":
			_set_thoughts(beat.get("called", []))
			_set_clouds(beat.get("called", []))
			_dark = true
		"harvest", "plug_in":
			# The gags are over, so nobody is thinking about them now.
			_set_thoughts([])
		"lightning", "short_out":
			_set_thoughts([])
			_set_clouds([])
			_dark = false


func set_actors(actor_of: Callable) -> void:
	_actor_of = actor_of


# The scarecrow

func _crow_faces() -> float:
	return deg_to_rad(_PLACES.CROW_FACES) + PI


func _look_at_toons(fight: Dictionary, delta: float) -> void:
	var sum := Vector3.ZERO
	var count := 0
	for row: Dictionary in fight.get("toons", []):
		var slot: Array = row.get("slot", [])
		if slot.size() == 3:
			sum += Vector3(slot[0], slot[1], slot[2])
			count += 1
	if count == 0:
		return
	var way := _crow.to_local(sum / float(count))
	# Now and then it looks over the other way, as if nothing was going on.
	var turn := clampf(atan2(way.x, way.z), -1.2, 1.2) + (0.9 if fmod(_clock, 9.0) > 7.6 else 0.0)
	_crow_head.rotation.y = lerp_angle(_crow_head.rotation.y, turn, minf(delta * 3.0, 1.0))
	_crow_head.rotation.z = sin(_clock * 0.9) * 0.05


## Where he stands at this moment of his scene: [the spot, his turn], or nothing once he walks.
func seat(elapsed: float) -> Array:
	_crow.set_meta("scene", true)
	var stands := to_global(_PLACES.CROW_STANDS)
	if elapsed < _TIPS:
		var look := smoothstep(LOOKS_AT, LOOKS_AT + 0.25, elapsed)
		_crow_head.rotation = Vector3(-0.1 * look, 0.0, sin(elapsed * 31.0) * 0.09 * smoothstep(2.5, _TIPS, elapsed))
		_crow.rotation = Vector3(0.0, _crow_faces(), sin(elapsed * 23.0) * 0.03 * smoothstep(2.5, _TIPS, elapsed))
	else:
		_dropped = true
		var fall := clampf((elapsed - _TIPS) / (_FALLEN - _TIPS), 0.0, 1.0)
		var after := maxf(elapsed - _FALLEN, 0.0)
		_crow.rotation = Vector3(PI * 0.5 * fall * fall - 0.12 * absf(sin(after * 14.0)) * exp(-after * 7.0), _crow_faces(), 0.0)
		_crow.position = _PLACES.CROW + Vector3.UP * 1.1 * fall
		if fall >= 1.0 and not _crow.has_meta("thud"):
			_crow.set_meta("thud", true)
			_sound(_RUMBLE)
			burst(_crow.global_position + _crow.global_basis.y.normalized() * 6.0, 34, 2.4)
	_crow.visible = elapsed < UP - 0.5
	if elapsed >= UP - 0.5 and not _crow.has_meta("gone"):
		_crow.set_meta("gone", true)
		burst(_crow.global_position + _crow.global_basis.y.normalized() * 5.0, 40, 2.6)
		_sound(_POP)
	if elapsed >= UP:
		return []
	return [stands, deg_to_rad(_PLACES.CROW_FACES)]


# The tubes

## Called every frame for a Cog that grows in a tube, or did a moment ago. Gives back how high over
## the floor it is and how big, or nothing when it is an ordinary Cog.
func tube(cog: Node3D, row: Dictionary, elapsed: float, order: int) -> Vector2:
	var id := int(row.get("id", 0))
	var left := int(row.get("in_tube", 0))
	if not _tubes.has(id):
		if left <= 0 or int(row.get("hp", 0)) <= 0:
			return Vector2(0.0, -1.0)
		var whole := Node3D.new()
		add_child(whole)
		var pot := take(whole, "tube", 1.0)
		pot.visible = true
		# The hose of the model goes around the back.
		pot.rotation.y = PI
		var glass := take(whole, "glass", 1.0)
		glass.visible = true
		_tubes[id] = {"node": whole, "glass": glass, "age": 99.0, "how": "up", "size": 0.0, "cog": cog}
	var tube_row: Dictionary = _tubes[id]
	tube_row["cog"] = cog
	var whole: Node3D = tube_row["node"]
	if elapsed >= 0.0:
		var age := elapsed - order * _STAGGER
		if age >= 0.0 and float(tube_row["age"]) > 90.0 and not whole.has_meta("dug"):
			whole.set_meta("dug", true)
			_sound(_RUMBLE)
			_dirt(to_global(to_local(cog.global_position) * Vector3(1.0, 0.0, 1.0)), 40)
		tube_row["age"] = age
	elif String(tube_row["how"]) == "up":
		tube_row["age"] = 99.0
	var want := StreetCog.full_size(row) * float(_GROWN.get(left, 1.0))
	if float(tube_row["size"]) <= 0.0:
		tube_row["size"] = want
	var how := String(tube_row["how"])
	if how == "up" and left <= 0:
		_let_out(id)
		how = "ripe"
	tube_row["size"] = lerpf(float(tube_row["size"]), want, 0.12)
	var spot := cog.global_position
	spot.y = global_position.y
	var under := 0.0
	var lift := _POT
	if how == "up":
		var up := clampf(float(tube_row["age"]) / RISE, 0.0, 1.0)
		# It pops up a little too far, and settles.
		under = _DEEP * (1.0 - up) * (1.0 - up) - sin(up * PI) * 0.8
		lift = _POT - under
	else:
		var since := float(tube_row["since"])
		under = _DEEP * smoothstep(0.15, 0.9, since)
		if how == "sink":
			lift = _POT - under
		else:
			lift = _POT * (1.0 - smoothstep(0.0, 0.3, since))
	whole.global_position = spot + Vector3.DOWN * under
	var shiver := sin(_clock * 37.0) * 0.012 if how == "up" and left == 1 else 0.0
	whole.rotation = Vector3(shiver, atan2(-spot.x + global_position.x, 30.0), shiver)
	return Vector2(lift, float(tube_row["size"]))


func has_tube(id: int) -> bool:
	return _tubes.has(id)


func _age_tubes(delta: float) -> void:
	for cog: Variant in _sunk:
		if is_instance_valid(cog):
			(cog as Node3D).visible = false
	for id: int in _tubes.keys():
		var row: Dictionary = _tubes[id]
		if String(row["how"]) == "up" and is_instance_valid(row["cog"]):
			continue
		row["since"] = float(row.get("since", 0.0)) + delta
		if float(row["since"]) > 1.4:
			if String(row["how"]) == "sink" and is_instance_valid(row["cog"]):
				_sunk.append(row["cog"])
			(row["node"] as Node3D).queue_free()
			_tubes.erase(id)


## It is ripe. The glass goes, and the pot goes back into the ground.
func _let_out(id: int) -> void:
	var row: Dictionary = _tubes[id]
	row["how"] = "ripe"
	row["since"] = 0.0
	(row["glass"] as Node3D).visible = false
	_sound(_BUBBLES)
	_steam((row["node"] as Node3D).global_position + Vector3.UP * 4.0)


func pop(id: int) -> void:
	if not _tubes.has(id) or String((_tubes[id] as Dictionary)["how"]) != "up":
		return
	var row: Dictionary = _tubes[id]
	row["how"] = "pop"
	row["since"] = 0.0
	(row["glass"] as Node3D).visible = false
	_sound("res://assets/audio/battle/AA_sound_Opera_Singer_Cog_Glass.ogg")
	_sound(_BREAK)
	var at := (row["node"] as Node3D).global_position + Vector3.UP * 5.0
	var bits := _spray(at, 34, mesh_of("shard"), 9.0, Vector3(1.4, 3.0, 1.4))
	bits.scale_amount_min = 0.7
	bits.scale_amount_max = 1.7
	var drops := _spray(at, 40, _ball(0.16, Color(0.35, 0.95, 0.88)), 7.0, Vector3(1.2, 3.0, 1.2))
	drops.scale_amount_max = 1.6


## He is beaten, so everything that he runs goes out.
func unplug() -> void:
	_dark = false
	_plugged = 0.0
	_set_thoughts([])
	_set_clouds([])
	for id: int in _tubes:
		var row: Dictionary = _tubes[id]
		if String(row["how"]) == "up":
			row["how"] = "sink"
			row["since"] = 0.0


# What he thinks a Toon will do

func _set_thoughts(rows: Array) -> void:
	var want: Dictionary = {}
	for row: Dictionary in rows:
		want[int(row["toon"])] = int(row["track"])
	for peer: int in _thoughts.keys():
		if not want.has(peer) or int((_thoughts[peer] as Node3D).get_meta("track")) != int(want[peer]):
			var old: Node3D = _thoughts[peer]
			_thoughts.erase(peer)
			_sound(_POP)
			var away := create_tween()
			away.tween_property(old, "scale", Vector3.ONE * 0.01, 0.15)
			away.tween_callback(old.queue_free)
	for peer: int in want:
		if _thoughts.has(peer):
			continue
		var whole := Node3D.new()
		whole.name = "Thought"
		add_child(whole)
		whole.set_meta("track", want[peer])
		whole.set_meta("since", _clock)
		whole.add_child(_picture(load(_THOUGHT) as Texture2D, 3.4, 0.0, 1))
		var gag := _picture(BattleMenu.icon_for(int(want[peer]), 4), 1.5, 0.06, 2)
		gag.position += Vector3(-0.03, 0.37, 0.0)
		whole.add_child(gag)
		_thoughts[peer] = whole


func _picture(texture: Texture2D, tall: float, ahead: float, order: int) -> Sprite3D:
	var picture := Sprite3D.new()
	picture.texture = texture
	picture.pixel_size = tall / float(texture.get_height())
	picture.shaded = false
	picture.render_priority = order
	picture.position.z = ahead
	return picture


func _pose_thoughts() -> void:
	var camera := get_viewport().get_camera_3d()
	for peer: int in _thoughts:
		var whole: Node3D = _thoughts[peer]
		var actor := _toon(peer)
		whole.visible = actor != null and camera != null
		if not whole.visible:
			continue
		var age := _clock - float(whole.get_meta("since"))
		var grown := clampf(age / 0.35, 0.0, 1.0)
		var at := actor.global_position + Vector3.UP * (_BUBBLE_UP + sin(_clock * 2.1 + peer) * 0.14)
		var way := camera.global_position - at
		# It would cover everything from this near.
		whole.visible = way.length() > 5.5
		whole.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)).scaled(Vector3.ONE * maxf(grown * (1.0 + 0.35 * sin(grown * PI)), 0.01)), at)


func _toon(peer: int) -> ToonActor:
	var actor: ToonActor = _actor_of.call(peer) if _actor_of.is_valid() else null
	return actor if actor != null and is_instance_valid(actor) and actor.is_visible_in_tree() else null


# The storm

func _make_sheet() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_paint = ShaderMaterial.new()
	_paint.shader = _LIGHTS
	_paint.render_priority = Material.RENDER_PRIORITY_MIN
	_paint.set_shader_parameter("lamp", Vector3(-22.4, 9.0, -21.0))
	_paint.set_shader_parameter("machine", Vector3(22.6, 9.0, -21.6))
	_paint.set_shader_parameter("dark", Color(0.24, 0.19, 0.46))
	_paint.set_shader_parameter("floor_light", Color(0.66, 0.6, 0.95))
	_paint.set_shader_parameter("lamp_light", Color(0.7, 0.98, 1.0))
	_paint.set_shader_parameter("machine_light", Color(0.7, 0.98, 1.0))
	quad.material = _paint
	_sheet = MeshInstance3D.new()
	_sheet.mesh = quad
	_sheet.extra_cull_margin = 16384.0
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.visible = false
	add_child(_sheet)


func _set_clouds(rows: Array) -> void:
	var want: Array[int] = []
	for row: Dictionary in rows:
		want.append(int(row["toon"]))
	for peer: int in _clouds.keys():
		if not peer in want:
			var old: Node3D = _clouds[peer]
			_clouds.erase(peer)
			var away := create_tween()
			away.tween_property(old, "scale", Vector3.ONE * 0.01, 0.4)
			away.tween_callback(old.queue_free)
	for peer: int in want:
		if not _clouds.has(peer):
			var cloud := _prop("cloud")
			cloud.set_meta("since", _clock)
			_clouds[peer] = cloud


func _pose_clouds() -> void:
	for peer: int in _clouds:
		var cloud: Node3D = _clouds[peer]
		var actor := _toon(peer)
		cloud.visible = actor != null
		if actor == null:
			continue
		var grown := smoothstep(0.0, 0.7, _clock - float(cloud.get_meta("since")))
		cloud.global_transform = Transform3D(Basis(Vector3.UP, sin(_clock * 0.7 + peer) * 0.3).scaled(Vector3(4.0, 3.0, 3.6) * maxf(grown + sin(_clock * 3.1 + peer) * 0.03, 0.01)), actor.global_position + Vector3.UP * (_CLOUD_UP + sin(_clock * 1.7 + peer) * 0.2))


## Lightning comes down on this Toon, or this far away from them.
func strike(actor: Node3D, off: Vector3 = Vector3.ZERO) -> void:
	_flash = 0.5
	var bolt := _prop("bolt")
	bolt.visible = true
	# Drawn after the dark, so it stays bright.
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.albedo_color = Color(1.0, 0.95, 0.35)
	for part: Node in bolt.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).material_override = glow
	# It is flat, so it turns to whoever is watching.
	var camera := get_viewport().get_camera_3d()
	var way := camera.global_position - actor.global_position if camera != null else Vector3.BACK
	bolt.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3(6.0, _CLOUD_UP - 1.0, 3.4)), actor.global_position + off + Vector3.UP * (_CLOUD_UP - 0.6))
	var gone := create_tween()
	for blink: int in 6:
		# It stays on longer than it is off, so everybody sees it.
		gone.tween_interval(0.06 if blink % 2 == 1 else 0.14)
		gone.tween_callback(func() -> void: bolt.visible = blink % 2 == 1)
	gone.tween_callback(bolt.queue_free)
	_spray(actor.global_position + off + Vector3.UP * 0.4, 26, _ball(0.1, Color(1.0, 0.95, 0.4)), 8.0, Vector3(0.5, 0.2, 0.5))


func flash() -> void:
	_flash = 0.5


func sparks(at: Vector3) -> void:
	_spray(at, 50, _ball(0.13, Color(1.0, 0.93, 0.35)), 12.0, Vector3(0.8, 0.8, 0.8))
	_spray(at, 30, _ball(0.11, Color(0.5, 1.0, 1.0)), 9.0, Vector3(0.8, 0.8, 0.8))


func smoke(at: Vector3) -> void:
	var puff := _spray(at, 26, _ball(0.7, Color(0.3, 0.28, 0.34)), 5.0, Vector3(0.7, 0.4, 0.7))
	puff.gravity = Vector3(0.0, 4.0, 0.0)
	puff.lifetime = 1.6
	puff.scale_amount_curve = _fade()


## Crumbs of dirt jump out of the floor beside him, a few at a time.
func shake(at: Vector3) -> void:
	if _clock < _shook:
		return
	_shook = _clock + 0.12
	var side := randf_range(-13.0, 13.0)
	_dirt(at + Vector3(side, 0.1, randf_range(-1.5, 3.0)), 7)


## The cable from the big socket to his back.
func _make_cable() -> void:
	_links = _chain(26, 0.24, Color(0.13, 0.13, 0.19))
	_sparks = _chain(5, 0.42, Color(0.55, 1.0, 1.0))
	_plug = _prop("plug")


func _chain(count: int, wide: float, tint: Color) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _ball(wide, tint)
	many.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 60.0
	node.visible = false
	add_child(node)
	return node


func set_boss(cog: Node3D) -> void:
	_boss = cog


## how is 0 for a plug that he holds up, and 1 for one in his back.
func plug_in(how: float) -> void:
	_plugged = how


func _pose_cable() -> void:
	var on := _plugged > 0.0 and is_instance_valid(_boss) and _boss.is_visible_in_tree()
	_links.visible = on
	_sparks.visible = on
	_plug.visible = on
	if not on:
		return
	var size := _boss.global_basis.get_scale().y
	var back := _boss.global_basis.z.normalized()
	var chest := _boss.global_position + Vector3.UP * 5.6 * size + back * 1.15 * size
	var start := to_global(_SOCKET)
	var end := start.lerp(chest + back * 1.2, smoothstep(0.0, 1.0, _plugged))
	_plug.global_transform = Transform3D(Basis(Vector3.UP.cross(back).normalized(), back, Vector3.UP.cross(back).normalized().cross(back)).scaled(Vector3.ONE * 0.8), end)
	end += back * 1.3
	var sag := Vector3.DOWN * minf(start.distance_to(end) * 0.42, 9.0)
	var bend := func(at: float) -> Vector3: return start.lerp(end, at) + sag * 4.0 * at * (1.0 - at) + Vector3.UP * sin(_clock * 5.0 + at * 12.0) * 0.12
	var count := _links.multimesh.instance_count
	for index: int in count:
		var here: Vector3 = bend.call(float(index) / float(count))
		var next: Vector3 = bend.call(float(index + 1) / float(count))
		var way := next - here
		var turn := Basis.looking_at(way.normalized(), Vector3.RIGHT)
		turn.z *= way.length() / 0.36
		_links.multimesh.set_instance_transform(index, _links.global_transform.affine_inverse() * Transform3D(turn, (here + next) * 0.5))
	for index: int in _sparks.multimesh.instance_count:
		var at := fmod(_clock * 0.7 + index * 0.2, 1.0)
		_sparks.multimesh.set_instance_transform(index, _sparks.global_transform.affine_inverse() * Transform3D(Basis.from_scale(Vector3.ONE * (0.8 + 0.3 * sin(_clock * 20.0 + index))), bend.call(at)))


# Bits and pieces

static func _ball(radius: float, tint: Color) -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 10
	ball.rings = 5
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = tint
	ball.material = paint
	return ball


func _spray(at: Vector3, count: int, bit: Mesh, speed: float, wide: Vector3) -> CPUParticles3D:
	var bits := CPUParticles3D.new()
	bits.emitting = false
	bits.one_shot = true
	bits.amount = count
	bits.mesh = bit
	bits.lifetime = 1.3
	bits.explosiveness = 0.97
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = wide
	bits.direction = Vector3.UP
	bits.spread = 75.0
	bits.initial_velocity_min = speed * 0.4
	bits.initial_velocity_max = speed
	bits.gravity = Vector3(0.0, -16.0, 0.0)
	bits.angular_velocity_min = -300.0
	bits.angular_velocity_max = 300.0
	bits.particle_flag_rotate_y = true
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bits)
	bits.global_position = at
	bits.emitting = true
	bits.finished.connect(bits.queue_free)
	return bits


func _dirt(at: Vector3, count: int) -> void:
	_spray(at, count, _ball(0.3, Color(0.42, 0.27, 0.17)), 11.0, Vector3(2.4, 0.2, 2.4)).scale_amount_max = 1.7


func _steam(at: Vector3) -> void:
	var puff := _spray(at, 30, _ball(0.55, Color(0.88, 1.0, 0.98)), 6.0, Vector3(1.4, 3.0, 1.4))
	puff.gravity = Vector3(0.0, 2.0, 0.0)
	puff.lifetime = 0.8
	puff.scale_amount_curve = _fade()


static func _fade() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.4))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	return curve


## Straw flies up from this spot.
func burst(at: Vector3, count: int = 40, wide: float = 1.0) -> void:
	var straw := BoxMesh.new()
	straw.size = Vector3(0.07, 0.07, 0.95)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(0.95, 0.77, 0.3)
	straw.material = paint
	_spray(at, count, straw, 9.0, Vector3(wide, 0.4, wide))


func _sound(path: String) -> void:
	var stream := load(path) as AudioStream if ResourceLoader.exists(path) else null
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
