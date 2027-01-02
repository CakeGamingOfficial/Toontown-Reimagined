extends Node3D

## The three locks on the Broom Closet of Pipeline Pass, and the Rangers behind them. The Cogs
## put the locks on because brooms kept going missing. They don't know that anybody is inside.
## Doug Tunnels talks through the door, and gives his ToonTasks that way.

const _BITS := "res://assets/cog_nation/ranger_bits.glb"
const _LORE := preload("res://scenes/resistance/resistance_lore.gd")
const _KNOCK := "res://assets/audio/sfx/GUI_knock_3.ogg"
const LANE := "chair.closet"
const DOUG := 90006
## His lines for a Toon outside. Inside he is only Doug Tunnels.
const _THROUGH := "Doug Through the Door"
const _LATER := "Doug After One Key"
const _LATEST := "Doug After Two Keys"
## The Cog who wants a broom at just the wrong moment.
const _FETCHER := "pp"
const _TOES := Vector3(8.2, 0.0, 3.4)
const _COMES := 2.6
const _DROPS := 3.5
const _HITS := 4.15
## Where it is watched from, and what at. From behind the Toon the lock only flew into the camera.
const _SEEN_FROM := Vector3(-9.5, 6.4, 23.0)
const _SEEN := Vector3(2.6, 6.2, 0.0)
## How high each lock hangs, the Dustpan Key's at the top.
const _HIGH: Array[float] = [11.9, 8.3, 4.75]
## In front of the door, how close is close enough to knock, and how far is gone.
const _STEP := Vector3(0.0, 0.0, 5.0)
const _CLOSE := 4.6
const _GONE := 9.0
const _LEAVE := 11.0
const _PAIL := "res://assets/cog_nation/sweep_pail.glb"
const _SLIDES := "res://assets/cog_nation/sweep_slide.ogg"
## Where the bucket stops for the middle lock.
const _UNDER := Vector3(0.0, 0.0, 4.2)
## The Cog with the sore toes comes by again, with a bandage on that foot. This is about the other one.
const _AGAIN: Array[String] = ["Nice and slow. Mind the foot...", "OW! Not the GOOD foot!"]
const _FIRST: Array[String] = ["I only came for a broom...", "OW! My FOOT! I'll need a form for that!"]
const _RESCUE := preload("res://scenes/cog_nation/closet_rescue.gd")
const _SHUT := "The Broom Closet has three locks on it. That's a lot of locks for some brooms."

var _voice: Node3D
var _tasks: ToonTasks
var _told := false
var _talking := false
## The locks that are still on the door, by their place from the top.
var _locks: Dictionary[int, Node3D] = {}


## Hangs as many locks as this Toon still has keys to find. host is the door's place, at its foot.
static func hang(place: Node3D, at: Vector3, tasks: ToonTasks) -> void:
	var node := (load("res://scenes/cog_nation/closet_locks.gd") as GDScript).new() as Node3D
	node.name = "ClosetLocks"
	node.set("_tasks", tasks)
	node.position = at
	place.add_child(node)


func _ready() -> void:
	var packed := load(_BITS) as PackedScene
	if packed != null:
		var whole := packed.instantiate() as Node3D
		for index: int in range(3 - _tasks.closet_locks(), 3):
			var lock := whole.find_child("Lock%d" % (index + 1), true, false) as Node3D
			if lock == null:
				continue
			lock.owner = null
			lock.get_parent().remove_child(lock)
			lock.position = Vector3(0.0, _HIGH[index], 0.0)
			add_child(lock)
			_locks[index] = lock
		whole.free()
	# The arrow of a ToonTask looks for a body with this number on it.
	var mark := StaticBody3D.new()
	mark.name = "DougBehindTheDoor"
	mark.collision_layer = 0
	mark.collision_mask = 0
	mark.position = Vector3(0.0, 0.0, 1.2)
	mark.set_meta("npc_id", DOUG)
	add_child(mark)
	_voice = Node3D.new()
	_voice.name = "Doug Tunnels"
	_voice.set_meta("called", "Doug Tunnels")
	mark.add_child(_voice)


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	var player := scene.get_node_or_null("Player") as Node3D if scene != null else null
	var toon := scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if player == null or toon == null or _talking:
		return
	# What the Toon on this street holds now, and not what was saved when the door went up.
	var held := toon.get("_tasks") as ToonTasks
	if held != null:
		_tasks = held
	var gap := to_local(player.global_position).distance_to(_STEP)
	if gap > _GONE:
		_told = false
	elif gap < _CLOSE and not _told and bool(toon.call("can_chat")) and not bool(toon.call("battle_busy")):
		_told = true
		_knock(toon)


## Whether this Toon has come far enough to know who is in there. The ToonTask is Doug's from
## the start, but nobody knocks before it says so.
func _knows() -> bool:
	return _tasks.lane_step(LANE) > 0 or bool(_tasks.for_npc(DOUG).get("ready", false))


## A lock whose key is here comes off, and lands on somebody.
func _unlock(toon: Node) -> void:
	for index: int in _locks.keys():
		if index >= 3 - _tasks.closet_locks() or not is_inside_tree():
			continue
		var lock := _locks[index]
		_locks.erase(index)
		if index == 1:
			await _roll_away(lock, toon)
		else:
			await _drop(lock, toon, index == 2)


func _drop(lock: Node3D, toon: Node, again := false) -> void:
	var home := lock.position
	var cog := _fetcher()
	var says := _AGAIN if again else _FIRST
	if again and cog != null:
		_bandage(cog)
	var from := Vector3(24.0, 0.0, 9.0)
	var age := 0.0
	var did: Dictionary[String, bool] = {}
	var before := get_viewport().get_camera_3d()
	var was_locked := bool(toon.get("_locked"))
	toon.set("_locked", true)
	var eye := Camera3D.new()
	eye.fov = 50.0
	add_child(eye)
	eye.look_at_from_position(to_global(_SEEN_FROM), to_global(_SEEN))
	eye.make_current()
	while age < 8.0 and is_inside_tree() and is_instance_valid(lock):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		age += get_process_delta_time()
		if cog != null and is_instance_valid(cog) and age < _HITS + 1.9:
			var along := clampf(age / _COMES, 0.0, 1.0)
			var spot := from.lerp(_TOES, along)
			var way := (_TOES - from) if along < 1.0 else Vector3(-0.35, 0.0, -1.0)
			var turn := global_rotation.y + atan2(way.x, way.z) + PI
			var hop := absf(sin((age - _HITS) * 11.0)) * 1.1 if age > _HITS else 0.0
			cog.hold_fight(true, to_global(spot + Vector3.UP * hop), turn)
			cog.march(along < 1.0)
			_follow_shoe(cog)
			if age >= _COMES and not did.has("asks"):
				did["asks"] = true
				_say(cog, says[0], 1.5)
			if age > _HITS:
				cog.begin_react("pie-small", age - _HITS)
		# It rattles, lets go, and comes down on his foot.
		if age < _DROPS:
			lock.rotation.z = sin(age * 44.0) * 0.12 * smoothstep(_DROPS - 1.0, _DROPS - 0.2, age)
			if age > _DROPS - 0.9 and not did.has("click"):
				did["click"] = true
				_sound(_KNOCK, 1.5)
		elif age < _HITS:
			var fall := (age - _DROPS) / (_HITS - _DROPS)
			# Smaller on the way down, so that nobody stands hidden behind it.
			lock.scale = Vector3.ONE * lerpf(1.0, 0.55, fall)
			lock.position = home.lerp(_TOES + Vector3(-0.6, 0.9, 1.2), fall) * Vector3(1.0, 0.0, 1.0) + Vector3.UP * lerpf(home.y, 0.9, fall * fall)
			lock.rotation.z = fall * 2.4
		else:
			if not did.has("hit"):
				did["hit"] = true
				_sound("res://assets/audio/battle/AA_drop_bigweight.ogg", 1.1)
				if cog != null and is_instance_valid(cog):
					_say(cog, says[1], 2.2)
			var since := age - _HITS
			lock.position = _TOES + Vector3(-0.6 - minf(since, 0.7) * 3.4, 0.9 + absf(sin(since * 8.0)) * 1.4 * exp(-since * 4.0), 1.2)
			lock.rotation.z = 2.4 + minf(since, 0.7) * 1.2
			if since > 1.9 and not did.has("away") and cog != null and is_instance_valid(cog):
				did["away"] = true
				cog.begin_react("", 0.0)
				cog.hold_fight(false, to_global(_TOES), global_rotation.y)
				cog.fly_away()
			if since > 2.6:
				lock.scale = Vector3.ONE * maxf(0.55 - (since - 2.6) * 1.4, 0.01)
			if since > 3.0:
				break
	eye.queue_free()
	if is_instance_valid(before):
		before.make_current()
	if is_instance_valid(toon):
		toon.set("_locked", was_locked)
	if is_instance_valid(lock):
		lock.queue_free()


## The Mop Key's lock lands in a mop bucket, and the bucket has wheels. A Cog just lost it.
func _roll_away(lock: Node3D, toon: Node) -> void:
	var home := lock.position
	var before := get_viewport().get_camera_3d()
	var was_locked := bool(toon.get("_locked"))
	toon.set("_locked", true)
	var eye := Camera3D.new()
	eye.fov = 52.0
	add_child(eye)
	eye.look_at_from_position(to_global(_SEEN_FROM), to_global(_SEEN))
	eye.make_current()
	var pail := (load(_PAIL) as PackedScene).instantiate() as Node3D
	add_child(pail)
	var cog := _fetcher()
	var age := 0.0
	var did: Dictionary[String, bool] = {}
	const COMES := 2.2
	const LANDS := 3.5
	const ROLLS := 4.1
	while age < 9.0 and is_inside_tree() and is_instance_valid(lock) and is_instance_valid(pail):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		age += get_process_delta_time()
		# Here comes a mop bucket, all by itself. It stops right under the lock.
		var along := clampf(age / COMES, 0.0, 1.0)
		along = 1.0 - (1.0 - along) * (1.0 - along)
		var spot := Vector3(-22.0, 0.0, 9.0).lerp(_UNDER, along)
		var rolls := maxf(age - ROLLS, 0.0)
		spot.x += rolls * rolls * 7.0
		var dip := exp(-maxf(age - LANDS, 0.0) * 6.0) * sin(maxf(age - LANDS, 0.0) * 22.0) * 0.25 if age > LANDS else 0.0
		pail.position = spot + Vector3.UP * 0.05
		pail.scale = Vector3(1.0 + dip * 0.4, 1.0 - dip, 1.0 + dip * 0.4) * 1.5
		pail.rotation = Vector3(0.0, age * 2.0 if along < 1.0 else 0.0, sin(age * 21.0) * 0.07 * (1.0 if along < 1.0 or rolls > 0.0 else 0.0))
		if not did.has("squeaks"):
			did["squeaks"] = true
			_sound(_SLIDES, 0.7)
		if age < LANDS - 0.6:
			lock.rotation.z = sin(age * 44.0) * 0.12 * smoothstep(LANDS - 1.5, LANDS - 0.7, age)
			if age > LANDS - 1.3 and not did.has("click"):
				did["click"] = true
				_sound(_KNOCK, 1.5)
		else:
			var fall := clampf((age - LANDS + 0.6) / 0.6, 0.0, 1.0)
			lock.scale = Vector3.ONE * lerpf(1.0, 0.5, fall)
			lock.position = home.lerp(spot, fall) * Vector3(1.0, 0.0, 1.0) + Vector3.UP * lerpf(home.y, 2.3 + dip, fall * fall)
			lock.rotation.z = fall * 0.5
			if fall >= 1.0 and not did.has("splash"):
				did["splash"] = true
				_sound("res://assets/audio/sfx/TT_splash2.ogg")
				_sound("res://assets/audio/battle/AA_drop_bigweight.ogg", 1.3)
			if rolls > 0.0 and not did.has("goes"):
				did["goes"] = true
				_sound(_SLIDES, 1.1)
			if rolls > 0.0:
				eye.look_at(to_global(_SEEN.lerp(Vector3(minf(spot.x, 30.0), 3.0, 4.0), smoothstep(0.0, 1.4, rolls))))
		# And here comes the Cog whose bucket it was.
		if cog != null and is_instance_valid(cog):
			var chase := age - ROLLS - 0.5
			cog.visible = chase > 0.0
			if chase > 0.0:
				cog.hold_fight(true, to_global(Vector3(-20.0 + chase * 14.0, 0.0, 8.5)), global_rotation.y - PI * 0.5)
				cog.march(true)
				if chase > 0.7 and not did.has("shouts"):
					did["shouts"] = true
					_say(cog, "Come back! That's a COMPANY bucket!", 2.6)
			if chase > 3.4:
				break
	eye.queue_free()
	if is_instance_valid(before):
		before.make_current()
	if is_instance_valid(toon):
		toon.set("_locked", was_locked)
	for gone: Variant in [lock, pail, cog]:
		if is_instance_valid(gone):
			(gone as Node).queue_free()


## It is as big as a pillow. A Cog has no bones, only a new mesh for every pose, so it stays with the
## points that make up his left shoe.
func _bandage(cog: StreetCog) -> void:
	var legs := cog.find_child("legs", true, false) as MeshInstance3D
	if legs == null or legs.mesh == null:
		return
	var points: PackedVector3Array = legs.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var shoe := PackedInt32Array()
	for index: int in points.size():
		if points[index].x < -0.05 and points[index].z < 0.42:
			shoe.append(index)
	if shoe.is_empty():
		return
	var wrap := MeshInstance3D.new()
	wrap.name = "Bandage"
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 10
	ball.rings = 5
	wrap.mesh = ball
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(1.0, 0.98, 0.93)
	cloth.roughness = 1.0
	wrap.material_override = cloth
	wrap.scale = Vector3(0.95, 1.5, 0.85)
	wrap.set_meta("shoe", shoe)
	legs.add_child(wrap)
	# A red cross on top of it.
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.84, 0.16, 0.18)
	for size: Vector3 in [Vector3(0.5, 0.13, 0.08), Vector3(0.19, 0.34, 0.08)]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		bar.mesh = box
		bar.material_override = paint
		bar.position = Vector3(0.0, 0.0, 0.49)
		wrap.add_child(bar)
	_follow_shoe(cog)


func _follow_shoe(cog: StreetCog) -> void:
	var wrap := cog.find_child("Bandage", true, false) as MeshInstance3D
	if wrap == null:
		return
	var mesh := (wrap.get_parent() as MeshInstance3D).mesh
	if mesh == null:
		return
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var middle := Vector3.ZERO
	var many := 0
	for index: int in wrap.get_meta("shoe") as PackedInt32Array:
		if index < points.size():
			middle += points[index]
			many += 1
	if many > 0:
		wrap.position = middle / many + Vector3(0.0, 0.0, 0.1)


func _say(cog: StreetCog, words: String, seconds: float) -> void:
	cog.set_meta("chat_line", words)
	cog.set_meta("chat_until", Time.get_ticks_msec() + int(seconds * 1000.0))


## He isn't one of the street's own Cogs. Only this Toon sees him.
func _fetcher() -> StreetCog:
	var row: Dictionary = StreetSuits.match_cog(CogCatalog.cog_rows(), _FETCHER)
	if row.is_empty():
		return null
	row = row.duplicate()
	row["level"] = 9
	var cog := StreetCog.new()
	# A Cog gets his name and his words from the board next to him, and this is where there is one.
	var host := get_tree().current_scene.find_child("TaskEvents", true, false)
	(host if host != null else get_tree().current_scene).add_child(cog)
	cog.present(row, CogCatalog.data().get("timing", {}))
	cog.departed.connect(cog.queue_free)
	return cog


func _sound(path: String, pitch := 1.0) -> void:
	var sound := ToonAudio.effect_player()
	sound.stream = load(path) as AudioStream
	sound.pitch_scale = pitch
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


## The locks are gone, and Doug has asked for the door to be opened.
func _let_them_out(toon: Node) -> void:
	var place := get_parent() as Node3D
	await _RESCUE.play(place, position, toon, _tasks)
	if is_instance_valid(place) and is_inside_tree():
		place.call("free_closet")


func _knock(toon: Node) -> void:
	if not _knows():
		toon.call("show_notice", _SHUT)
		return
	_talking = true
	_sound(_KNOCK)
	await get_tree().create_timer(0.7).timeout
	var said := false
	# He goes straight on to the next ToonTask. Nobody has to walk away from the door and come back.
	while is_inside_tree() and is_instance_valid(toon):
		var ready_now := bool(_tasks.for_npc(DOUG).get("ready", false))
		if not await toon.call("leader_talk", DOUG, _voice, _LEAVE):
			break
		said = true
		await _unlock(toon)
		if not ready_now or not is_inside_tree() or _tasks.offers_for(DOUG).is_empty():
			break
	if is_inside_tree() and is_instance_valid(toon) and not _tasks.open_parts(["open"]).is_empty():
		await _let_them_out(toon)
		return
	if is_inside_tree() and is_instance_valid(toon) and not said:
		for line: String in _LORE.next_talk([_THROUGH, _LATER, _LATEST][mini(_tasks.closet_keys(), 2)]):
			if not await toon.call("chat_line", _voice, line, _LEAVE) or not is_inside_tree():
				break
		if is_inside_tree() and is_instance_valid(toon):
			toon.call("end_chat", _voice)
	_talking = false
