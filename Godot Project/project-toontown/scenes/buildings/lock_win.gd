extends RefCounted

## What the Toons see when The Lockout is beaten. Every padlock in the room pops like popcorn, and his
## seven doors open one after the other. There is a party behind each of them, and every one is smaller
## than the one before. The last key of the Broom Closet is under the doormat, where everybody puts it.
##
## props is the "win" list of boss_places.gd: the banner, the key, the mat, three wind-up musicians,
## three pies, the teddy bear, the duck and the disco ball.

const _USUAL := preload("res://scenes/buildings/night_win.gd")
const _SWEEP := preload("res://scenes/buildings/sweep_win.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _SFX := "res://assets/audio/sfx/"
const _NATION := "res://assets/cog_nation/"
const _WORDS := "OPEN HOUSE!"
const _INK := Color(0.72, 0.16, 0.34)
const _FONT := "res://assets/toons/fonts/LilitaOne-Regular.ttf"
const _LOCKS := 44
const _DROP := 26.0
## When the first door opens, and how far apart they are.
const _OPENS := 0.55
const _APART := 0.42
const _BANNER := 3.7
const _KEY := 4.6
## Where everything ends up, in front of the vault: to the side, up, and ahead.
const _ENDS: Array[Vector3] = [
	Vector3(-7.4, 0.0, 9.6), Vector3(7.4, 0.0, 9.6), Vector3(0.0, 0.0, 8.0),
	Vector3(-11.6, 0.0, 12.0), Vector3(11.8, 0.0, 12.0), Vector3(-3.9, 0.0, 12.2), Vector3(3.8, 0.0, 12.0), Vector3(-7.6, 0.0, 14.6),
]
## Which door each of them comes out of, and how big it is.
const _FROM: Array[int] = [0, 1, 2, 3, 3, 3, 4, 5]
const _SIZES: Array[float] = [1.0, 0.92, 0.84, 0.95, 0.95, 0.8, 0.9, 1.0]


## age is how long the scene has been going.
static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, delta: float) -> void:
	var turn := deg_to_rad(_PLACES.FURNACE_TURN)
	var base := Transform3D(Basis(Vector3.UP, turn), room.global_position + _PLACES.FURNACE)
	var show := room.get_node_or_null("LockShow")
	if show != null:
		_pose_doors(props[0], show, base, age, delta)
	_pop_locks(room, age)
	for index: int in _ENDS.size():
		_pose_guest(props[3 + index], base, index, age)
	_pose_disco(props[11], base, age)
	_pose_banner(props[0], base, age)
	_pose_key(props[1], props[2], base, age)
	_USUAL._once(props[0], "win", age >= _BANNER, _SFX + "MG_pairing_all_matched.ogg")
	_USUAL._once(props[0], "cheer", age >= _BANNER + 0.3, _SFX + "KART_Applause_3.ogg")
	_USUAL._once(props[0], "key", age >= _KEY, _SFX + "MG_pairing_match.ogg")
	camera.global_position = base * Vector3(3.0 - age * 0.5, 8.2, 37.0 - age * 0.35)
	camera.look_at(base * Vector3(0.0, 10.6, 4.0), Vector3.UP)
	camera.fov = 74.0


static func _door_at(index: int) -> float:
	return _OPENS + index * _APART


static func _pose_doors(owner: Node3D, show: Node, base: Transform3D, age: float, delta: float) -> void:
	show.set("held", true)
	if _USUAL._once(owner, "shut", true, ""):
		show.call("calm")
		(show.get("_open") as Array).fill(0.0)
		for index: int in 7:
			show.call("swing", index, false)
	for index: int in 7:
		if _USUAL._once(owner, "door%d" % index, age >= _door_at(index), _NATION + "lock_pop.ogg"):
			show.call("swing", index, true)
			var colors: Array = _SWEEP._PAPER
			_SWEEP._confetti(show.get_parent() as Node3D, base * Vector3(0.0, 8.0 - index, 6.0 - index * 1.3), colors[index % colors.size()])
	show.call("_step", delta)


## Every padlock he ever closed, all at once.
static func _pop_locks(room: Node3D, age: float) -> void:
	var heap := room.get_node_or_null("PoppedLocks") as MultiMeshInstance3D
	if heap == null:
		var model := (load(_NATION + "lock_padlock_open.glb") as PackedScene).instantiate()
		var piece := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = piece.mesh
		many.instance_count = _LOCKS
		heap = MultiMeshInstance3D.new()
		heap.name = "PoppedLocks"
		heap.multimesh = many
		heap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(heap)
		model.free()
	for index: int in _LOCKS:
		# The same ones every time, for everybody. They go off in rows, and never in front of the doors.
		var since := age - 0.1 - index * 0.06
		if since <= 0.0:
			heap.multimesh.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
			continue
		_USUAL._once(heap, "pop%d" % index, index % 5 == 0, _NATION + "lock_pop.ogg")
		var turn := index * 2.39996
		var speed := Vector3(cos(turn) * (3.0 + index % 4), 15.0 + 7.0 * fmod(index * 0.377, 1.0), sin(turn) * (3.0 + index % 3))
		var from := Vector3(-26.0 + 48.0 * fmod(index * 0.618, 1.0), 0.0, -26.0 + 26.0 * fmod(index * 0.381, 1.0))
		var place := _SWEEP._thrown(since, speed, 0.5)
		var still := clampf(1.6 - since, 0.0, 1.0)
		var flat := Basis(Vector3.UP, turn * 3.0) * Basis(Vector3.RIGHT, -PI * 0.5)
		var spins := Basis.from_euler(Vector3(since * 9.0 + index, since * 6.0, since * 7.0))
		heap.multimesh.set_instance_transform(index, Transform3D(Basis(flat.get_rotation_quaternion().slerp(spins.get_rotation_quaternion(), still)).scaled(Vector3.ONE * 0.34), from + place + Vector3.UP * 0.25))


## It hops out of its door, and never stands still again.
static func _pose_guest(guest: Node3D, base: Transform3D, index: int, age: float) -> void:
	var since := age - _door_at(_FROM[index]) - 0.12
	guest.visible = since > 0.0
	if since <= 0.0:
		return
	var out := clampf(since / 0.7, 0.0, 1.0)
	var from := Vector3(0.0, 0.3, 3.0 - _FROM[index] * 1.2)
	var at := from.lerp(_ENDS[index], out) + Vector3.UP * sin(out * PI) * 5.0
	var size := _SIZES[index] * lerpf(0.25, 1.0, out)
	var turn := sin(age * 2.6 + index) * 0.25
	var shape := Vector3.ONE
	if out >= 1.0:
		# On the beat, together.
		var beat := absf(sin(age * 6.0 + (index % 2) * PI * 0.5))
		at.y += beat * (0.7 if index < 3 else 0.35)
		shape = Vector3(1.06 - beat * 0.1, 0.92 + beat * 0.14, 1.06 - beat * 0.1)
	guest.global_transform = base * Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.BACK, sin(age * 6.0 + index) * 0.07 * out)).scaled_local(shape * size), at)
	_USUAL._once(guest, "lands", out >= 1.0, _SFX + "GUI_balloon_popup.ogg")


## The smallest party is behind the cat flap. It has the only disco ball.
static func _pose_disco(ball: Node3D, base: Transform3D, age: float) -> void:
	var since := age - _door_at(6)
	ball.visible = since > 0.0
	if since <= 0.0:
		return
	ball.global_transform = base * Transform3D(Basis(Vector3.UP, age * 2.2).scaled(Vector3.ONE * 0.85), Vector3(0.0, lerpf(1.2, 13.6, smoothstep(0.2, 1.5, since)), lerpf(-3.0, 9.0, smoothstep(0.0, 0.8, since))))
	if not ball.has_node("Dots"):
		var dots := Node3D.new()
		dots.name = "Dots"
		ball.add_child(dots)
		for index: int in 4:
			var light := SpotLight3D.new()
			light.light_color = Color.from_hsv(index * 0.25, 0.6, 1.0)
			light.light_energy = 5.0
			light.spot_range = 40.0
			light.spot_angle = 11.0
			light.rotation = Vector3(-0.75, index * TAU / 4.0, 0.0)
			dots.add_child(light)


static func _pose_banner(banner: Node3D, base: Transform3D, age: float) -> void:
	if not banner.has_node("Words"):
		var words := Label3D.new()
		words.name = "Words"
		words.text = _WORDS
		words.font = load(_FONT) as Font
		words.font_size = 128
		words.outline_size = 0
		words.modulate = _INK
		words.pixel_size = 16.4 / words.font.get_string_size(_WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
		words.position = Vector3(0.0, 1.2, 0.5)
		banner.add_child(words)
	var fall := clampf((age - _BANNER) / 0.6, 0.0, 1.0)
	var into := maxf(age - _BANNER - 0.6, 0.0)
	var bob := exp(-into * 3.0) * sin(into * 13.0) * 0.7
	banner.visible = age >= _BANNER
	banner.global_transform = base * Transform3D(Basis(Vector3.BACK, 0.04 * exp(-into * 0.8) * cos(into * 4.0)).scaled(Vector3.ONE * 0.72), Vector3(0.0, lerpf(40.0, 18.6, fall * fall) + bob, 7.6))


## He looked everywhere, except there.
static func _pose_key(key: Node3D, mat: Node3D, base: Transform3D, age: float) -> void:
	var since := age - _KEY
	var at := Vector3(0.0, 0.02, 15.4)
	mat.visible = true
	# The mat folds back on its far edge.
	var fold := smoothstep(-0.3, 0.25, since)
	mat.global_transform = base * Transform3D(Basis(Vector3.RIGHT, -fold * 1.9).scaled(Vector3.ONE * 0.8), at + Vector3(0.0, 0.0, -2.0 * 0.8 * fold))
	key.visible = since > -0.1
	if not key.visible:
		return
	var up := smoothstep(0.0, 0.8, since)
	key.global_transform = base * Transform3D((Basis(Vector3.UP, since * 1.9) * Basis(Vector3.BACK, 0.16)).scaled(Vector3.ONE * lerpf(0.2, 1.15, up)), at + Vector3(0.0, lerpf(0.3, 6.6, up) + sin(since * 2.4) * 0.16 * up, 0.6))
