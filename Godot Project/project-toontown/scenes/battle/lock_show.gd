extends Node3D

## The Lockout's vault: the seven doors inside each other, the big wheel, the cat flap, and the
## padlocks that hang over the battle. The rules of the fight are in lockdown.gd.
##
## It stands in the middle of the room. cog_building.gd tells it about the fight every frame, and
## street_fight.gd, gag_movie.gd and boss_farewell.gd call the rest through the "lock_show" group.

const _LOCK := preload("res://scenes/battle/lockdown.gd")
const _KIT := preload("res://scenes/cogs/lock_kit.gd")
const _CLOUDS := preload("res://scenes/cogs/boiler_gauge.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _NATION := "res://assets/cog_nation/"
const CLICK := _NATION + "lock_click.ogg"
const SLAM := _NATION + "lock_slam.ogg"
const JINGLE := _NATION + "lock_jingle.ogg"
const POP := _NATION + "lock_pop.ogg"
const CREAK := _NATION + "lock_creak.ogg"
const _SQUEEZE := "res://assets/buildings/boss/branch_creak.ogg"
const DOORS := 7
## Which side each door's hinge is on.
const _WAYS: Array[float] = [-1.0, 1.0, -1.0, 1.0, -1.0, 1.0, -1.0]
# The times of his entrance: the doors open, he gets stuck in the last one, pops out, and then
# goes back to shut all of them.
const _OPENS := 0.7
const _APART := 0.42
const _PEEKS := 3.7
const _POPS := 5.6
const _LANDS := 6.2
const _TURNS := 9.55
const _SHUTS := 9.95
const LEAVES := 14.4
## Where the padlocks hang: on both sides of the Cogs, where no name covers them.
const _HANGS: Array[Vector3] = [Vector3(11.0, 9.6, -9.0), Vector3(-11.0, 9.6, -9.0), Vector3(17.6, 9.8, -12.5)]
const _SIZE := 0.78
const _NEAR := 14.0
const _ROOF := 37.0
const SMOKE := Color(0.84, 0.82, 0.8)

## The padlocks at this moment of the movie, as [track, key].
var rows: Array = []
var bolted := false
## Somebody else is moving the doors for now: the defeat and the win.
var held := false

var _clock := 0.0
var _doors: Array[Node3D] = []
var _homes: Array[Basis] = []
var _open: Array[float] = []
var _want: Array[float] = []
var _wheel: Node3D
var _flap: Node3D
var _wheel_rel := Transform3D.IDENTITY
var _flap_rel := Transform3D.IDENTITY
var _spin := 0.0
var _flaps := 0.0
var _big: Node3D
var _big_home := Basis.IDENTITY
var _shaken := -9.0
var _vault: Node3D
var _hung: Dictionary[int, Node3D] = {}
var _heard: Dictionary[String, bool] = {}
var _seated := -9.0


func _ready() -> void:
	add_to_group("lock_show")
	var room := get_parent()
	for index: int in DOORS:
		var door := room.find_child("Door%d" % (index + 1), true, false) as Node3D
		_doors.append(door)
		_homes.append(door.basis if door != null else Basis.IDENTITY)
		_open.append(0.0)
		_want.append(0.0)
	_wheel = room.find_child("Wheel", true, false) as Node3D
	_flap = room.find_child("Flap", true, false) as Node3D
	_big = room.find_child("BigLock", true, false) as Node3D
	_vault = room.find_child("Vault", true, false) as Node3D
	if _big != null:
		_big_home = _big.basis
	if _doors[0] != null and _wheel != null and _flap != null:
		_wheel_rel = _doors[0].transform.affine_inverse() * _wheel.transform
		_flap_rel = _doors[0].transform.affine_inverse() * _flap.transform


func watch(fight: Dictionary, delta: float) -> void:
	_clock += delta
	var boss := _LOCK.keeper(fight)
	# While a movie plays, tell() changes these at the right moment.
	if String(fight.get("state", "")) != "movie" and not boss.is_empty():
		hang(fight.get("locks", []))
		bolted = bool(boss.get("bolted", false))
	# His scene is over, or somebody skipped it. He never leaves a door open.
	if not held and _clock - _seated > 0.3:
		_want.fill(0.0)
	_step(delta)


## Moves everything that moves by itself. The win scene calls this as well, when there is no fight.
func _step(delta: float) -> void:
	for index: int in DOORS:
		if _doors[index] == null:
			continue
		_open[index] = move_toward(_open[index], _want[index], delta * (4.5 if _want[index] < _open[index] else 2.6))
		var part := 1.0 - (1.0 - _open[index]) * (1.0 - _open[index])
		_doors[index].basis = Basis(Vector3.UP, _WAYS[index] * deg_to_rad(125.0 - index * 3.0) * part) * _homes[index]
	_flaps = move_toward(_flaps, 0.0, delta * 1.4)
	if _wheel != null and _doors[0] != null:
		_spin += delta * (0.25 + 7.0 * (1.0 if _want[0] != _open[0] else 0.0) + (2.2 if bolted else 0.0))
		_wheel.transform = _doors[0].transform * _wheel_rel * Transform3D(Basis(Vector3.BACK, _spin), Vector3.ZERO)
		_flap.transform = _doors[0].transform * _flap_rel * Transform3D(Basis(Vector3.RIGHT, -absf(sin(_clock * 17.0)) * _flaps * 0.9), Vector3.ZERO)
	if _big != null:
		_big.basis = Basis(Vector3.BACK, sin((_clock - _shaken) * 23.0) * exp(-(_clock - _shaken) * 3.0) * 0.05) * _big_home
	var eye := get_viewport().get_camera_3d()
	for track: int in _hung:
		var lock := _hung[track]
		if is_instance_valid(lock):
			lock.visible = eye == null or _faces(lock, eye.global_position)
			lock.rotation = Vector3(0.0, sin(_clock * 0.9 + track) * 0.14, sin(_clock * 1.4 + track * 2.0) * 0.035)


## Is this padlock turned to the camera, and far enough away not to fill the picture? The side views
## of a gag being thrown stand where the padlocks hang.
func _faces(lock: Node3D, eye: Vector3) -> bool:
	return (eye - lock.get_parent_node_3d().global_position - lock.get_parent_node_3d().global_basis * lock.position).dot(lock.get_parent_node_3d().global_basis.z.normalized()) > _NEAR


## The padlocks as they are at this moment of the movie.
func tell(beat: Dictionary) -> void:
	if String(beat.get("kind", "")) == "dead_bolt":
		bolted = true
	hang(beat.get("locks", []))


func count() -> int:
	return rows.size()


## He is beaten, and nothing is locked any more.
func calm() -> void:
	bolted = false
	hang([])


# The padlocks over the battle

func hang(now: Array) -> void:
	rows = now
	var keep: Array = now.map(func(row: Array) -> int: return int(row[0]))
	for track: int in _hung.keys():
		if not keep.has(track):
			_pop_open(track)
	for row: Array in now:
		var track := int(row[0])
		if not _hung.has(track):
			_hang_up(track, int(row[1]))
		elif int(_hung[track].get_meta("key")) != int(row[1]):
			_label(_hung[track], track, int(row[1]))


func _free_spot() -> int:
	for index: int in _HANGS.size():
		if not _hung.values().any(func(lock: Node3D) -> bool: return int(lock.get_meta("spot")) == index):
			return index
	return 0


func _hang_up(track: int, key: int) -> void:
	var spot := _free_spot()
	var lock := Node3D.new()
	lock.set_meta("spot", spot)
	add_child(lock)
	var body := _model(_NATION + "lock_padlock.glb", lock)
	body.name = "Body"
	# Its chain goes up into the dark.
	for index: int in 2:
		var chain := _model(_NATION + "lock_chain.glb", lock)
		chain.rotation.z = PI * 0.5
		chain.position = Vector3(0.0, 9.0 + index * 12.0, -0.1)
	_label(lock, track, key)
	_hung[track] = lock
	lock.position = _HANGS[spot] + Vector3.UP * 22.0
	lock.scale = Vector3.ONE * _SIZE
	var fall := lock.create_tween()
	fall.tween_property(lock, "position", _HANGS[spot] + Vector3.DOWN * 0.7, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_callback(_play.bind(CLICK, 3.0, randf_range(0.92, 1.08)))
	fall.tween_property(lock, "position", _HANGS[spot], 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	_play(JINGLE, -4.0, 1.1)


## The gag that is locked up is on the padlock. The one that opens it is on a key under it.
func _label(lock: Node3D, track: int, key: int) -> void:
	lock.set_meta("key", key)
	for old: Node in lock.find_children("Tag*", "", false, false):
		lock.remove_child(old)
		old.queue_free()
	_picture(lock, track, Vector3(0.0, -0.9, 0.95), 2.5, Color(0.42, 0.42, 0.46), "TagTrack")
	_picture(lock, key, Vector3(0.0, -4.9, 0.5), 2.3, Color.WHITE, "TagKey")
	var plate := MeshInstance3D.new()
	plate.name = "TagPlate"
	var disc := CylinderMesh.new()
	disc.top_radius = 1.5
	disc.bottom_radius = 1.5
	disc.height = 0.16
	disc.radial_segments = 24
	plate.mesh = disc
	plate.rotation.x = PI * 0.5
	plate.position = Vector3(0.0, -4.9, 0.3)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = (ToonLoadout.TRACK_COLORS[key] as Color).lightened(0.35)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plate.material_override = paint
	lock.add_child(plate)
	var words := Label3D.new()
	words.name = "TagWords"
	words.text = "%s opens it" % ToonLoadout.TRACK_NAMES[key]
	words.font = ToonGui.font()
	words.font_size = 64
	words.outline_size = 18
	words.outline_modulate = Color(0.1, 0.07, 0.07)
	words.pixel_size = 0.017
	words.position = Vector3(0.0, -7.1, 0.5)
	lock.add_child(words)


func _picture(lock: Node3D, track: int, at: Vector3, wide: float, tint: Color, called: String) -> void:
	var icon := Sprite3D.new()
	icon.name = called
	icon.texture = BattleMenu.icon_for(track, 4)
	icon.pixel_size = wide / maxf(float(icon.texture.get_width()), 1.0)
	icon.modulate = tint
	icon.position = at
	icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	lock.add_child(icon)


func _pop_open(track: int) -> void:
	var lock := _hung[track]
	_hung.erase(track)
	_play(POP, 1.0, randf_range(0.95, 1.1))
	(lock.get_node("Body") as Node3D).queue_free()
	_model(_NATION + "lock_padlock_open.glb", lock)
	for tag: Node in lock.find_children("Tag*", "", false, false):
		tag.queue_free()
	blast(lock.global_position, 6, 0.9, Vector3.UP * 0.4)
	var side := signf(lock.position.x + 0.1) * 3.0
	var fly := lock.create_tween().set_parallel(true)
	fly.tween_property(lock, "position", lock.position + Vector3(side, 3.0, 2.0), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	fly.tween_property(lock, "rotation:z", -side * 1.6, 1.0)
	fly.tween_property(lock, "position", lock.position + Vector3(side * 2.6, -14.0, 3.0), 0.7).set_delay(0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fly.tween_property(lock, "scale", Vector3.ONE * 0.01, 0.2).set_delay(0.8)
	fly.chain().tween_callback(lock.queue_free)


# The doors

## The way out of the vault, as the room has it.
func ahead() -> Vector3:
	var turn := deg_to_rad(_PLACES.FURNACE_TURN)
	return Vector3(sin(turn), 0.0, cos(turn))


## A place in front of the vault, in the world.
func mouth(far: float, high := 0.0) -> Vector3:
	return to_global(_PLACES.FURNACE + ahead() * far + Vector3.UP * high)


func swing(index: int, open: bool) -> void:
	_seated = _clock
	if index < DOORS:
		_want[index] = 1.0 if open else 0.0


func rattle_flap() -> void:
	_flaps = 1.0


func shake_lock() -> void:
	_shaken = _clock


## The whole vault gets fat. 1 is how it always is.
func swell(size: Vector3) -> void:
	for part: Node3D in [_vault] + _doors + [_wheel, _flap]:
		if part == null:
			continue
		if not part.has_meta("shape"):
			part.set_meta("shape", part.scale)
		part.scale = (part.get_meta("shape") as Vector3) * size


## Where he is at this moment of his scene: [the spot, his turn, his shape, whether he has been
## seen], or nothing once he walks.
func seat(elapsed: float, cog: Node) -> Array:
	_seated = _clock
	if elapsed >= LEAVES:
		_KIT.tell(cog, "open", 0.0)
		return []
	for index: int in DOORS:
		var at := _OPENS + index * _APART
		if elapsed >= at and elapsed < _SHUTS and _first("open%d" % index):
			_want[index] = 1.0
			_play(CREAK, -2.0 - index, 0.8 + index * 0.17)
			_play(CLICK, -4.0, 0.9 + index * 0.1)
		# The last one in is the first one shut.
		var shut := _SHUTS + (DOORS - 1 - index) * 0.25
		if elapsed >= shut:
			_want[index] = 0.0
			if elapsed >= shut + 0.2 and _first("shut%d" % index):
				_play(SLAM, 1.0 - index, 0.8 + index * 0.12)
				if index == 0:
					shake_lock()
					blast(mouth(6.0, 1.0), 12, 1.3, ahead() * 0.8)
	var out := ahead()
	var faces := deg_to_rad(_PLACES.FURNACE_FACES)
	var small := 0.22
	if elapsed < _POPS:
		var along := lerpf(-6.5, -2.2, smoothstep(_PEEKS, _PEEKS + 0.6, elapsed))
		var tug := elapsed - _PEEKS - 0.6
		var shape := Vector3.ONE * small
		if tug > 0.0:
			# The cat flap is a cat flap.
			var pull := sin(tug * 11.0)
			along += pull * 0.3 + tug * 0.35
			shape = Vector3(small * (1.25 - pull * 0.2), small * (0.9 + pull * 0.12), small)
			for index: int in 3:
				if tug > 0.1 + index * 0.4 and _first("tug%d" % index):
					_play(_SQUEEZE, -3.0, 1.5 + index * 0.15)
		_KIT.tell(cog, "open", 0.0)
		return [to_global(_PLACES.FURNACE + out * along + Vector3.UP * 0.3), faces, shape if elapsed >= _PEEKS else Vector3.ONE * 0.01, elapsed >= _PEEKS + 0.5]
	if _first("pop"):
		_play("res://assets/buildings/boss/mastermind_pop.ogg", 5.0, 0.8)
		_play(JINGLE, 2.0)
		blast(mouth(0.0, 2.0), 10, 0.9, out * 1.4)
	var hop := clampf((elapsed - _POPS) / (_LANDS - _POPS), 0.0, 1.0)
	var reach := (_PLACES.FURNACE_STANDS - _PLACES.FURNACE).length()
	var after := maxf(elapsed - _LANDS, 0.0)
	var squash := exp(-after * 5.0) * cos(after * 17.0) * 0.26 if hop >= 1.0 else -0.2 * sin(hop * PI)
	if hop >= 1.0 and _first("land"):
		_play("res://assets/audio/battle/Toon_bodyfall_synergy.ogg", 1.0, 0.9)
		blast(mouth(reach, 0.3), 9, 1.2, Vector3.UP * 0.4)
	_KIT.tell(cog, "open", 1.0 if elapsed < _LANDS + 0.5 or elapsed > 12.2 else 0.0)
	# He turns around for his doors, and back again.
	var turned := smoothstep(_TURNS, _TURNS + 0.3, elapsed) * (1.0 - smoothstep(11.6, 11.9, elapsed))
	return [
		to_global(_PLACES.FURNACE + out * lerpf(-1.4, reach, hop) + Vector3.UP * sin(hop * PI) * 3.2), faces + PI * turned,
		Vector3(1.0 + squash * 0.7, 1.0 - squash, 1.0 + squash * 0.7) * lerpf(small, 1.0, smoothstep(0.0, 0.8, hop)), true,
	]


# Smoke and sound

## A lot of clouds at the same time, all around one spot.
func blast(at: Vector3, many: int, size: float, way := Vector3.UP) -> void:
	for _index: int in many:
		var off := Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.9), randf_range(-1.0, 1.0)) * size
		_CLOUDS.puff(self, at + off, size * randf_range(0.6, 1.2), way + off * 0.5 / maxf(size, 0.1), randf_range(0.8, 1.5), 0.0, SMOKE)


func _model(path: String, under: Node3D) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	for item: Node in node.find_children("*", "MeshInstance3D", true, false):
		(item as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)
	return node


func _first(key: String) -> bool:
	if _heard.has(key):
		return false
	_heard[key] = true
	return true


func _play(path: String, volume := 0.0, pitch := 1.0) -> void:
	var player := ToonAudio.effect_player()
	player.stream = load(path) as AudioStream
	player.volume_db = volume
	player.pitch_scale = pitch
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
