extends "res://scenes/playgrounds/teleport_portal.gd"

## Clarabelle's wackiest teleports. The first five are here ten more in teleport_acts_more.gd, and the ten rarest in teleport_acts_rare.gd. These have no hole to jump in: each one is a little show
## of its own that takes the Toon away and brings them back. A show takes as long as the usual
## teleport, so other players see it end when the Toon goes. It stands where the Toon stood, in
## the Toon's own space, with Z up and the Toon facing +Y.

## How long going away and coming back take, in seconds.
const AWAY := 3.4
const BACK := 1.9
const _SOUNDS := {
	"bang": "res://assets/audio/sfx/MG_cannon_fire_alt.ogg", "thud": "res://assets/audio/sfx/MG_cannon_hit_dirt.ogg",
	"anvil": "res://assets/audio/battle/AA_drop_anvil.ogg", "splash": "res://assets/audio/sfx/TT_splash1.ogg",
	"drain": "res://assets/audio/sfx/teleport_drain.ogg", "saucer": "res://assets/audio/sfx/teleport_saucer.ogg",
	"puff": "res://assets/audio/sfx/teleport_puff.ogg", "whee": "res://assets/audio/sfx/teleport_whee.ogg",
	"flutter": "res://assets/audio/sfx/teleport_flutter.ogg", "pop": "res://assets/audio/sfx/GUI_balloon_popup.ogg",
}
const _FIRST: PackedStringArray = ["drain", "cannon", "saucer", "anvil", "balloon"]
const _MORE := "res://scenes/playgrounds/teleport_acts_more.gd"
const _RAREST: PackedStringArray = ["paper", "rocket", "frog", "pan", "pencil", "copies", "hand", "disco", "pinball", "slingshot"]
const _RARE := "res://scenes/playgrounds/teleport_acts_rare.gd"
const _UP := Vector3(0.0, 0.0, 1.0)

var going := true
## This is somebody else's Toon.
var watched := false
var _toon: ToonActor
var _rest := Transform3D.IDENTITY
var _put := Transform3D.IDENTITY
var _tall := 3.5
var _cued: Dictionary = {}
var _clips: Dictionary = {}
var _prop: Node3D
var _more: Node3D
## The Toon turns over in the air, so the shadow is kept apart, flat on the ground under them.
var _ground: MeshInstance3D


## The show this Toon has on, ready to go, or null when theirs is a hole.
static func start(actor: ToonActor, away: bool) -> Node3D:
	var row := worn_by(actor)
	if not row.has("act") or actor.get_parent() == null:
		return null
	var act := (load(_script_of(String(row.get("look", "")))) as GDScript).new() as Node3D
	act.name = "TeleportAct"
	act.call("_begin", actor, String(row.get("look", "")), away)
	return act


static func _script_of(look: String) -> String:
	if _RAREST.has(look):
		return _RARE
	return "res://scenes/playgrounds/teleport_acts.gd" if _FIRST.has(look) else _MORE


func _begin(actor: ToonActor, look: String, away: bool) -> void:
	_toon = actor
	_look = look
	going = away
	_rest = actor.transform
	_put = _rest
	_tall = clampf(actor.clamped_height() / maxf(_rest.basis.get_scale().x, 0.1), 2.0, 8.0)
	_radius = 1.6
	actor.get_parent().add_child(self)
	transform = _rest
	_make_ground()
	_dress()
	for part: Node3D in [_prop, _more]:
		if part != null:
			add_child(part)
			part.visible = false


## Makes what the show needs.
func _dress() -> void:
	match _look:
		"drain":
			_prop = floor_picture("drain")
			_prop.position.z = 0.05
			_more = cutout("bath", 0)
		"cannon":
			_prop = _cannon()
		"saucer":
			_prop = _saucer()
		"anvil":
			_prop = _anvil()


## Shows the moment `seconds` into it.
func go(seconds: float) -> void:
	if _toon == null or not is_instance_valid(_toon):
		return
	# Other players' Toons are put back on their spot every frame, and that spot can still move.
	if not _toon.position.is_equal_approx(_put.origin):
		_rest.origin = _toon.position
		transform = _rest
	var time := clampf(seconds, 0.0, AWAY if going else BACK)
	call("_%s_%s" % [_look, "away" if going else "back"], time)
	_lay_ground()


## Takes the show down. The Toon is back to their own size, on their own spot.
func finish() -> void:
	if _toon != null and is_instance_valid(_toon):
		_toon.transform = _rest
		_toon.set_hole_clip(false, 0.0)
		_toon.show_shadow(true)
		for clip: String in _clips:
			_toon.end_action(clip)
		_toon.release_pose()
	queue_free()


func _make_ground() -> void:
	# These stand on a hole, and nothing has a shadow over a hole.
	if _look in ["drain", "fish", "trapdoor", "pan", "disco"]:
		return
	var card := QuadMesh.new()
	card.orientation = PlaneMesh.FACE_Z
	card.size = Vector2(3.2, 3.2)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.render_priority = -1
	paint.albedo_texture = load("res://assets/neighborhoods/toontown_central/props/drop_shadow.png") as Texture2D
	_ground = MeshInstance3D.new()
	_ground.mesh = card
	_ground.material_override = paint
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ground)


## Under the middle of the Toon, smaller and fainter the higher they are.
func _lay_ground() -> void:
	_toon.show_shadow(false)
	if _ground == null:
		return
	var here := _rest.affine_inverse() * _put
	var middle := here * (_UP * _tall * 0.5)
	var size := here.basis.get_scale()
	var high := maxf(middle.z - _tall * 0.5, 0.0)
	var near := clampf(1.0 - high / 14.0, 0.0, 1.0)
	_ground.visible = _toon.visible and near > 0.02
	_ground.position = Vector3(middle.x, middle.y, 0.05)
	var wide := clampf(maxf(size.x, size.y), 0.05, 2.0) * lerpf(0.5, 1.0, near)
	_ground.scale = Vector3(wide, wide, 1.0)
	(_ground.material_override as StandardMaterial3D).albedo_color = Color(0.0, 0.0, 0.0, 0.5 * near)


func _process(_delta: float) -> void:
	if not is_instance_valid(_toon) or _toon.is_queued_for_deletion():
		queue_free()


## What the closing circle closes on.
func focus() -> Vector3:
	return to_global(_UP * _tall * 0.4)


# Bath time: round and round, and down the drain. The duck goes last.

func _drain_away(time: float) -> void:
	_whirl(time, smoothstep(0.0, 0.45, time) * (1.0 - smoothstep(2.95, 3.25, time)))
	_cue("drain", time > 0.15)
	var gone := smoothstep(0.7, 2.6, time)
	var turn := pow(maxf(time - 0.4, 0.0), 2.1) * 4.2
	_swirl(gone, turn)
	_pose("struggle" if time > 0.5 else "confused", time, true)
	if time > 2.55:
		_hide()
	var late := smoothstep(1.5, 2.95, time)
	_duck(late, turn * 0.8 + 2.0, time > 0.4 and time < 2.95)
	if _cue("splash", time > 2.93):
		_splash(24)


func _drain_back(time: float) -> void:
	_whirl(BACK - time, smoothstep(0.0, 0.3, time) * (1.0 - smoothstep(1.5, 1.8, time)))
	if _cue("splash", time > 0.3):
		_splash(24)
	var left := 1.0 - smoothstep(0.3, 1.15, time)
	_swirl(left, -left * 14.0)
	if time < 0.3:
		_hide()
	_pose("struggle" if time < 1.15 else "confused", time, true)
	_duck(1.0 - smoothstep(0.5, 1.2, time), -time * 6.0, time > 0.5 and time < 1.7)


func _whirl(time: float, open: float) -> void:
	_prop.visible = open > 0.02
	_prop.transform = Transform3D(Basis(_UP, time * 5.0).scaled(Vector3(open * 2.3, open * 2.3, 1.0)), _UP * 0.05)


## `gone` is 0 on their feet and 1 down the hole.
func _swirl(gone: float, turn: float) -> void:
	var away := sin(gone * PI) * 1.7
	var size := lerpf(1.0, 0.22, gone)
	var at := Vector3(cos(turn), sin(turn), 0.0) * away - _UP * smoothstep(0.75, 1.0, gone) * _tall * 0.45
	var lean := Basis(_UP, turn) * Basis(Vector3.RIGHT, -0.45 * sin(gone * PI))
	_toon.set_hole_clip(true, global_position.y)
	_stand(at, lean, Vector3(size, size, size * (1.0 + 0.5 * gone)))


func _duck(gone: float, turn: float, shown: bool) -> void:
	_more.visible = shown
	var size := 1.5 * (1.0 - gone * 0.7)
	_more.scale = Vector3.ONE * size
	_more.position = Vector3(cos(turn), sin(turn), 0.0) * 2.0 * (1.0 - gone) + _UP * (0.1 + 0.1 * sin(turn * 3.0))


func _splash(count: int) -> void:
	_center = _UP * 0.2
	_puff(10)
	_throw("lily", count)


# A cannon comes up out of the ground, and the Toon is what it fires.

func _cannon_away(time: float) -> void:
	var up := _bounce(time, 0.0) * (1.0 - smoothstep(2.6, 2.95, time))
	_cue("pop", time > 0.02)
	var squat := smoothstep(1.15, 1.75, time) * (1.0 - smoothstep(1.78, 1.82, time))
	var kick := exp(-6.0 * (time - 1.8)) * cos((time - 1.8) * 22.0) if time > 1.8 else 0.0
	var shake := sin(time * 70.0) * 0.05 * squat
	_aim_cannon(up, Vector3(1.0 + 0.2 * squat - 0.14 * kick, 1.0 - 0.28 * squat + 0.22 * kick, 1.0), Vector3(shake, -1.0 * kick, 0.0))
	var mouth := _mouth()
	if time < 1.1:
		# Up, over and in, feet first.
		var hop := smoothstep(0.4, 1.05, time)
		var at := Vector3(0.0, 1.5, 0.0).lerp(mouth, hop) + _UP * sin(hop * PI) * 2.6
		_stand(at * (1.0 if time > 0.4 else smoothstep(0.0, 0.3, time)), Basis(Vector3.RIGHT, -_TILT * hop), Vector3.ONE * lerpf(1.0, 0.8, hop))
		_pose("jump" if time > 0.4 else "confused", maxf(time - 0.4, 0.0) if time > 0.4 else time)
		return
	if time < 1.8:
		# Only the head shows.
		_stand(mouth - _line() * (_tall * 0.66 + squat * 0.3), Basis(Vector3.RIGHT, -_TILT), Vector3.ONE * 0.8)
		_pose("struggle", time, true)
		return
	if _cue("bang", true):
		_center = mouth
		_puff(20)
		_throw("storm", 10)
	var flown := time - 1.8
	var spot := mouth + _line() * flown * 30.0 - _UP * flown * flown * 7.0
	_tumble(spot, Basis(Vector3.RIGHT, -_TILT - flown * 9.0), Vector3.ONE * 0.8 * (1.0 - smoothstep(0.3, 1.0, flown) * 0.9))
	_pose("swim", time, true)
	_trail(flown, 12.0, spot)
	if flown > 1.05:
		_hide()


## Down out of the sky, flat on the ground, and up again.
func _cannon_back(time: float) -> void:
	_cue("whee", time > 0.02)
	if time < 0.6:
		var high := pow(1.0 - time / 0.6, 1.3)
		_tumble(_UP * (_tall * 0.5 + high * 24.0) - Vector3(0.0, high * 9.0, 0.0), Basis(Vector3.RIGHT, -PI * 2.0 * high), Vector3.ONE)
		_pose("struggle", time, true)
		return
	if _cue("thud", true):
		_center = _UP * 0.2
		_puff(20)
		_throw("", 12)
	var since := time - 0.6
	var flat := 1.0 - 0.85 * exp(-5.5 * maxf(since - 0.12, 0.0)) * cos(maxf(since - 0.12, 0.0) * 11.0)
	_stand(Vector3.ZERO, Basis.IDENTITY, _shape(maxf(flat, 0.12)))
	_pose("confused", since, true)


const _TILT := 0.75


## Along the barrel.
static func _line() -> Vector3:
	return Vector3(0.0, sin(_TILT), cos(_TILT))


## The middle of the end of the barrel, wherever that is now.
func _mouth() -> Vector3:
	var end := _prop.find_child("Mouth", true, false) as Node3D
	return to_local(end.global_position) if end != null else _line() * 5.0


func _aim_cannon(up: float, barrel: Vector3, off: Vector3) -> void:
	_prop.visible = up > 0.03
	_prop.scale = Vector3(1.0, 1.0, maxf(up, 0.01))
	_prop.position = off
	var tube := _prop.find_child("cannon2", true, false) as Node3D
	if tube != null:
		tube.scale = Vector3(barrel.x, barrel.y, barrel.x)


# A flying saucer with a rubber duck at the wheel borrows the Toon.

func _saucer_away(time: float) -> void:
	var over := _tall + 3.4
	var come := smoothstep(0.0, 0.75, time)
	var leave := pow(clampf((time - 2.55) / 0.5, 0.0, 1.0), 2.0)
	var gulp := exp(-6.0 * (time - 2.2)) * sin((time - 2.2) * 20.0) if time > 2.2 else 0.0
	var spot := Vector3(-14.0 * (1.0 - come), -5.0 * (1.0 - come), over + 6.0 * (1.0 - come) + 0.15 * sin(time * 6.0)) + Vector3(26.0, 10.0, 12.0) * leave
	_fly_saucer(time, spot, Basis(Vector3.BACK, 0.0) * Basis(Vector3.UP, (1.0 - come) * -0.5 + leave * 0.6), Vector3(1.0 + 0.3 * gulp + leave * 0.5, 1.0 + 0.3 * gulp, 1.0 - 0.4 * gulp), smoothstep(0.75, 0.95, time) * (1.0 - smoothstep(2.15, 2.3, time)))
	_cue("saucer", time > 0.02)
	var lift := smoothstep(1.0, 2.2, time)
	if time < 1.0:
		_stand(Vector3.ZERO, Basis.IDENTITY, Vector3.ONE)
		_pose("confused", time)
		return
	_tumble(_UP * lerpf(_tall * 0.5, over - 0.3, lift), Basis(_UP, lift * 9.0) * Basis(Vector3.RIGHT, sin(lift * 7.0) * 0.6), Vector3(1.0, 1.0, 1.0 + 0.35 * sin(lift * PI)) * lerpf(1.0, 0.25, smoothstep(0.35, 1.0, lift)))
	_pose("struggle", time, true)
	if _cue("pop", time > 2.2):
		_center = _UP * (over - 0.4)
		_throw("", 14)
	if time > 2.2:
		_hide()


func _saucer_back(time: float) -> void:
	var over := _tall + 3.4
	var come := smoothstep(0.0, 0.4, time)
	var leave := pow(clampf((time - 1.35) / 0.45, 0.0, 1.0), 2.0)
	_fly_saucer(time, Vector3(-16.0 * (1.0 - come), 0.0, over + 4.0 * (1.0 - come)) + Vector3(24.0, 8.0, 12.0) * leave, Basis(Vector3.UP, (1.0 - come) * -0.5 + leave * 0.6), Vector3.ONE, smoothstep(0.35, 0.45, time) * (1.0 - smoothstep(1.2, 1.35, time)))
	_cue("saucer", time > 0.02)
	var fall := smoothstep(0.42, 1.2, time)
	if fall < 1.0:
		_tumble(_UP * lerpf(over - 0.3, _tall * 0.5, fall), Basis(_UP, (1.0 - fall) * -7.0), Vector3.ONE * lerpf(0.25, 1.0, smoothstep(0.0, 0.6, fall)))
		_pose("struggle", time, true)
		if time < 0.45:
			_hide()
		return
	_stand(Vector3.ZERO, Basis.IDENTITY, pop_shape(time - 1.2))
	_pose("confused", time - 1.2)


func _fly_saucer(time: float, spot: Vector3, lean: Basis, size: Vector3, beam: float) -> void:
	_prop.visible = true
	_prop.transform = Transform3D(lean * Basis.from_scale(size), spot)
	var ring := _prop.get_node("Lamps") as Node3D
	ring.rotation.z = time * 4.0
	var ray := _prop.get_node("Beam") as Node3D
	ray.visible = beam > 0.02
	ray.scale = Vector3(maxf(beam, 0.01), maxf(beam, 0.01), spot.z)


# An anvil makes a paper Toon, and the wind does the rest.

func _anvil_away(time: float) -> void:
	_cue("anvil", time > 0.0)
	var flat := _flat_time()
	var falls := clampf((time - 0.35) / (flat - 0.35), 0.0, 1.0)
	var hit := time - flat
	var hop := maxf(hit - 0.45, 0.0)
	_prop.visible = time > 0.35 and hop < 0.45
	_prop.position = Vector3(hop * 9.0, 0.0, (1.0 - falls * falls) * 15.0 + 0.12 + maxf(hop * 11.0 - hop * hop * 22.0, 0.0))
	_prop.rotation.y = hop * 7.0
	if hit < 0.0:
		_stand(Vector3.ZERO, Basis.IDENTITY, Vector3.ONE)
		_pose("bored" if time < 0.5 else "cringe", time)
		return
	if _cue("dust", true):
		_center = _UP * 0.2
		_puff(22)
	_pose("catch-neutral", 0.0)
	if hit < 0.75:
		var ooze := 1.0 + 0.3 * exp(-6.0 * hit) * cos(hit * 24.0)
		_stand(Vector3.ZERO, Basis.IDENTITY, Vector3(1.7 * ooze, 1.7 * ooze, _PAPER))
		return
	# Peeled off the ground, standing there like a sheet of paper.
	var rise := _bounce(hit, 0.75)
	var gust := maxf(hit - 1.2, 0.0)
	_cue("flutter", gust > 0.0)
	var wobble := sin(hit * 17.0) * 0.16 * exp(-2.0 * (hit - 0.75)) + sin(gust * 8.0) * smoothstep(0.0, 0.4, gust)
	var small := 1.0 - smoothstep(0.7, 1.35, gust) * 0.6
	var spot := Vector3(gust * gust * 5.0 + sin(gust * 6.0) * 1.2, 0.0, gust * gust * 6.5)
	_tumble(spot + _UP * _tall * 0.5 * rise, Basis(_UP, gust * 5.0) * Basis(Vector3.UP, wobble * 0.7) * Basis(Vector3.RIGHT, wobble), Vector3(1.15 * small, _PAPER, maxf(rise, _PAPER) * small))


## How thick a paper Toon is. A body much thinner than this is not drawn at all.
const _PAPER := 0.09


static func _flat_time() -> float:
	return 0.95


func _anvil_back(time: float) -> void:
	_cue("flutter", time > 0.02)
	_pose("catch-neutral", 0.0)
	if time < 1.05:
		var left := 1.0 - time / 1.05
		_tumble(Vector3(sin(left * 9.0) * 2.4 * left, 0.0, _tall * 0.5 + left * 8.0), Basis(Vector3.UP, cos(left * 9.0) * 0.8 * left) * Basis(_UP, left * 3.0), Vector3(1.15, _PAPER, 1.0))
		return
	if _cue("pop", true):
		_center = _UP * _tall * 0.4
		_throw("", 16)
	var since := time - 1.05
	var full := maxf(1.0 - exp(-7.0 * since) * cos(since * 16.0), _PAPER)
	_stand(Vector3.ZERO, Basis.IDENTITY, Vector3(1.0 + 0.15 * (1.0 - full), full, 1.0))


# A deep breath, three more, and then somebody lets go.

func _balloon_away(time: float) -> void:
	var fill := 0.0
	for breath in 4:
		var since := time - 0.15 - 0.38 * float(breath)
		_cue("puff", since > 0.0, breath)
		fill += (1.0 - exp(-9.0 * since) * cos(since * 16.0)) * 0.25 if since > 0.0 else 0.0
	if time < 1.85:
		var tremble := sin(time * 60.0) * 0.03 * smoothstep(1.4, 1.8, time)
		_stand(_UP * (fill * 0.7 + 0.12 * sin(time * 5.0) * fill) + Vector3(tremble, 0.0, 0.0), Basis(Vector3.UP, sin(time * 4.0) * 0.1 * fill), _full_of_air(fill))
		_pose("cringe" if fill < 0.3 else "struggle", time, fill >= 0.3)
		return
	_cue("whee", true)
	var flown := time - 1.85
	var left := 1.0 - clampf(flown / 1.3, 0.0, 1.0)
	var spot := _loops(flown)
	var ahead := (_loops(flown + 0.03) - spot).normalized()
	_tumble(spot, _heading_along(ahead) * Basis(_UP, flown * 16.0), _full_of_air(left) * lerpf(0.12, 1.0, left))
	_pose("swim", time, true)
	_trail(flown, 14.0, spot)
	if left <= 0.0:
		_hide()


func _balloon_back(time: float) -> void:
	if time < 0.8:
		_cue("whee", true)
		var flown := (0.8 - time) * 1.4
		var spot := _loops(flown).lerp(_UP * _tall * 0.5, smoothstep(0.55, 0.8, time))
		_tumble(spot, _heading_along(_UP) * Basis(_UP, flown * 16.0), Vector3.ONE * lerpf(0.3, 0.5, time / 0.8))
		_pose("swim", time, true)
		_trail(time, 14.0, spot)
		return
	# Blown up again, a little too much.
	_cue("puff", true)
	var since := time - 0.8
	var size := 1.0 - 0.5 * exp(-6.0 * since) * cos(since * 12.0)
	_stand(Vector3.ZERO, Basis.IDENTITY, Vector3(size, size, size) * Vector3(1.0 + 0.5 * exp(-3.0 * since) * sin(since * 9.0), 1.0 + 0.5 * exp(-3.0 * since) * sin(since * 9.0), 1.0))
	_pose("confused", since)


static func _full_of_air(fill: float) -> Vector3:
	return Vector3(1.0 + 1.25 * fill, 1.0 + 1.5 * fill, 1.0 + 0.12 * fill)


## Where a balloon goes when it is let go of.
func _loops(flown: float) -> Vector3:
	var wide := 1.0 + flown * 1.6
	return Vector3(sin(flown * 9.5) * 2.0 * wide, (1.0 - cos(flown * 7.0)) * 0.9, _tall * 0.6 + 0.7 + flown * 3.6 + sin(flown * 13.0) * 1.1)


static func _heading_along(way: Vector3) -> Basis:
	var side := way.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
	return Basis(side, way.cross(side) * -1.0, way).orthonormalized()


# What they are all made with.

## Puts the Toon's feet at `at`.
func _stand(at: Vector3, turn: Basis, size: Vector3) -> void:
	_toon.visible = true
	_put = _rest * Transform3D(turn * Basis.from_scale(size), at)
	_toon.transform = _put


## Puts the Toon's middle at `at`, for turning over in the air.
func _tumble(at: Vector3, turn: Basis, size: Vector3) -> void:
	_stand(at - turn * (size * _UP * _tall * 0.5), turn, size)


func _hide() -> void:
	_toon.visible = false


func _pose(clip: String, seconds: float, around := false) -> void:
	_clips[clip] = true
	var long := _toon.action_length(clip)
	_toon.pose_action(clip, fmod(seconds, long) if around and long > 0.0 else seconds)


## True once, the first time `now` is. A name with a sound plays it.
func _cue(called: String, now: bool, turn := 0) -> bool:
	var key := called + str(turn)
	if not now or _cued.has(key):
		return false
	_cued[key] = true
	var made := "res://assets/audio/sfx/teleport_%s.ogg" % called
	if _SOUNDS.has(called) or ResourceLoader.exists(made):
		_sound(String(_SOUNDS.get(called, made)), 1.0 + 0.14 * float(turn))
	return true


func _sound(path: String, pitch: float) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var player: Node = ToonAudio.effect_3d() if watched else ToonAudio.effect_player()
	player.set("stream", stream)
	player.set("pitch_scale", pitch)
	# It plays on for a moment after the show is taken down.
	get_parent().add_child(player)
	if player is Node3D:
		(player as Node3D).global_position = global_position
	player.connect("finished", player.queue_free)
	player.call("play")


## Throws the little pictures of one of the holes in the air, or plain stars.
func _throw(look: String, count: int) -> void:
	var own := _look
	_look = look
	_stars(count)
	_look = own


## From flat on the ground to standing, with a wobble at the top.
static func _bounce(time: float, from: float) -> float:
	var since := time - from
	return 1.0 - exp(-7.0 * since) * cos(since * 15.0) if since > 0.0 else 0.0


## Little clouds left behind in the air, so many a second.
func _trail(flown: float, often: float, spot: Vector3) -> void:
	if _cue("trail", flown > 0.05, int(flown * often)):
		_center = spot
		_puff(3)


static func _cannon() -> Node3D:
	var stand := Node3D.new()
	var gun := (load("res://assets/parties/cannon.glb") as PackedScene).instantiate() as Node3D
	stand.add_child(gun)
	gun.rotation.x = PI / 2.0
	var shadow := gun.find_child("square_drop_shadow", true, false) as Node3D
	if shadow != null:
		shadow.visible = false
	var barrel := gun.find_child("cannon2", true, false) as Node3D
	if barrel != null:
		barrel.rotation.x = PI / 2.0 - _TILT
		var end := Marker3D.new()
		end.name = "Mouth"
		end.position = Vector3(0.0, 5.6, 0.0)
		barrel.add_child(end)
	return stand


static func _anvil() -> Node3D:
	var holder := Node3D.new()
	var anvil := (load("res://assets/battle/gags/anvil.glb") as PackedScene).instantiate() as Node3D
	holder.add_child(anvil)
	anvil.scale = Vector3.ONE * 2.2
	return holder


static func _saucer() -> Node3D:
	var ship := Node3D.new()
	var hull := SphereMesh.new()
	hull.radius = 2.4
	hull.height = 1.3
	_part(ship, hull, Vector3.ZERO, Color(0.55, 0.42, 0.9))
	var brim := CylinderMesh.new()
	brim.top_radius = 2.75
	brim.bottom_radius = 2.55
	brim.height = 0.22
	_part(ship, brim, Vector3.ZERO, Color(0.36, 0.84, 0.8))
	var belly := CylinderMesh.new()
	belly.top_radius = 1.25
	belly.bottom_radius = 0.9
	belly.height = 0.3
	_part(ship, belly, Vector3(0.0, 0.0, -0.68), Color(1.0, 0.84, 0.3))
	var duck := cutout("bath", 0)
	duck.position = Vector3(0.0, 0.0, 0.42)
	duck.scale = Vector3.ONE * 1.25
	ship.add_child(duck)
	var glass := SphereMesh.new()
	glass.radius = 1.2
	glass.height = 2.4
	var dome := _part(ship, glass, Vector3(0.0, 0.0, 0.45), Color(0.7, 0.95, 1.0, 0.32))
	(dome.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var lamps := Node3D.new()
	lamps.name = "Lamps"
	ship.add_child(lamps)
	for index in 10:
		var bulb := SphereMesh.new()
		bulb.radius = 0.24
		bulb.height = 0.48
		var turn := TAU * float(index) / 10.0
		var lamp := _part(lamps, bulb, Vector3(cos(turn) * 2.65, sin(turn) * 2.65, 0.0), _CANDY[index % _CANDY.size()])
		(lamp.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cone := CylinderMesh.new()
	cone.top_radius = 0.9
	cone.bottom_radius = 2.2
	cone.height = 1.0
	cone.cap_top = false
	cone.cap_bottom = false
	var beam := Node3D.new()
	beam.name = "Beam"
	ship.add_child(beam)
	var ray := _part(beam, cone, Vector3(0.0, 0.0, -0.5), Color(1.0, 0.95, 0.5, 0.38))
	var glow := ray.material_override as StandardMaterial3D
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	return ship


static func _part(host: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.rotation.x = PI / 2.0
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.55
	part.material_override = paint
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(part)
	return part


## Something to know each one by, for its picture. It has Z up.
static func model(look: String) -> Node3D:
	if not _FIRST.has(look):
		return (load(_script_of(look)) as GDScript).call("sample", look) as Node3D
	var shown := Node3D.new()
	match look:
		"drain":
			var water := floor_picture("drain")
			water.scale = Vector3(2.0, 2.0, 1.0)
			shown.add_child(water)
			var duck := cutout("bath", 0)
			duck.scale = Vector3.ONE * 1.7
			duck.position = Vector3(1.5, -1.0, 0.1)
			shown.add_child(duck)
		"cannon":
			shown.add_child(_cannon())
			shown.rotation.z = -1.0
		"saucer":
			var ship := _saucer()
			ship.position.z = 3.6
			(ship.get_node("Beam") as Node3D).scale.z = 3.6
			shown.add_child(ship)
		"anvil":
			shown.add_child(_anvil())
			shown.rotation.z = 0.4
		"balloon":
			for index in 3:
				var balloon := cutout("party", 0 if index != 1 else 2)
				balloon.position = Vector3(float(index) - 1.0, 0.1 * float(index % 2), 0.5 * float(index % 2))
				balloon.scale = Vector3.ONE * 1.9
				shown.add_child(balloon)
	return shown
