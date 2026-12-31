extends "res://scenes/playgrounds/teleport_acts.gd"

## Ten more teleports with a show of their own. See teleport_acts.gd for how a show works.

const _WHITE := Color(0.97, 0.98, 1.0)
const _RED := Color(0.93, 0.26, 0.3)
const _GOLD := Color(1.0, 0.82, 0.28)

var _loose: Array[Node3D] = []


func _dress() -> void:
	match _look:
		"hat":
			_prop = _top_hat(_tall + 0.5)
			_more = cutout("burrow", 0)
		"gift":
			_prop = _present(_tall + 0.3)
		"twister":
			_prop = _wind()
		"banana":
			_prop = _peel()
		"bubble":
			_prop = _ball(1.0, Color(0.75, 0.92, 1.0, 0.34))
			var shine := _part(_prop, _sphere(0.16), Vector3(-0.4, 0.45, 0.62), Color(1.0, 1.0, 1.0, 0.85))
			(shine.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"fish":
			_prop = _big_fish()
			_more = floor_picture("sea")
		"tv":
			for show: Array in [["bath", 0], ["pumpkin", 2], ["space", 1], ["lily", 0], ["snow", 0]]:
				var picture := cutout(String(show[0]), int(show[1]))
				add_child(picture)
				picture.scale = Vector3.ONE * _tall
				picture.visible = false
				_loose.append(picture)
		"hook":
			_prop = _fish_hook()
		"snowball":
			_prop = _snowball()
		"trapdoor":
			_prop = _trapdoor()


# A top hat drops over the Toon. What comes out from under it is not the Toon.

func _hat_away(time: float) -> void:
	var down := clampf(time / 0.5, 0.0, 1.0)
	var at := _UP * 16.0 * (1.0 - down * down)
	var lean := Basis.IDENTITY
	var size := Vector3.ONE
	if time < 0.5:
		_stand(Vector3.ZERO, Basis.IDENTITY, Vector3.ONE)
		_pose("confused", time)
	else:
		_hide()
		size = _shape(1.0 - 0.25 * exp(-7.0 * (time - 0.5)) * cos((time - 0.5) * 20.0))
		if _cue("thud", true):
			_ground_puff(18)
	if time > 0.8 and time < 1.8:
		# Something is going on in there.
		var stir := sin((time - 0.8) * PI)
		lean = Basis(Vector3.UP, sin(time * 27.0) * 0.16 * stir) * Basis(Vector3.RIGHT, cos(time * 21.0) * 0.12 * stir)
		at += _UP * absf(sin((time - 0.8) * PI * 3.0)) * 0.7 * stir
	var lift := smoothstep(1.85, 2.15, time) * (1.0 - smoothstep(2.65, 2.85, time))
	at += _UP * lift * (_tall * 0.9)
	lean *= Basis(Vector3.RIGHT, lift * 0.35)
	var small := 1.0 - smoothstep(2.88, 3.1, time)
	if _cue("tada", time > 1.95):
		_center = _UP * 1.5
		_throw("", 20)
	_more.visible = time > 1.85 and time < 2.8
	_more.scale = Vector3.ONE * 2.8 * _bounce(time, 1.85)
	if _cue("pop", time > 2.95):
		_ground_puff(14)
	_prop.visible = small > 0.03
	_prop.transform = Transform3D(lean * Basis.from_scale(size * maxf(small, 0.01)), at)


func _hat_back(time: float) -> void:
	# The hat lies on its crown this time, with the Toon coming out of the top.
	var open := _bounce(time, 0.0) * (1.0 - smoothstep(0.75, 0.95, time))
	_cue("pop", time > 0.02)
	_prop.visible = open > 0.03
	_prop.transform = Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3.ONE * maxf(open * 0.75, 0.01)), _UP * (_tall + 0.5) * open * 0.75)
	if time < 0.35:
		_hide()
		return
	if _cue("tada", true):
		_center = _UP * _tall
		_throw("", 20)
	_hop_in(time, 0.35, 1.05, 5.0)


# The Toon is wrapped, tied, and sent by air.

func _gift_away(time: float) -> void:
	var sides := _bounce(time, 0.1)
	var shut := clampf((time - 0.55) / 0.3, 0.0, 1.0)
	var small := lerpf(1.0, 0.42, smoothstep(1.15, 1.45, time))
	var fly := maxf(time - 1.75, 0.0)
	_cue("pop", time > 0.1)
	if time < 0.85:
		_stand(Vector3.ZERO, Basis.IDENTITY, Vector3.ONE * (1.0 - 0.1 * shut))
		_pose("confused", time)
	else:
		_hide()
		if _cue("thud", true):
			_ground_puff(12)
	var jolt := sin(time * 32.0) * 0.07 * smoothstep(0.85, 0.95, time) * (1.0 - smoothstep(1.45, 1.6, time))
	_wrap_up(sides, (1.0 - shut * shut) * 9.0, time > 0.55)
	_prop.visible = sides > 0.02
	_prop.transform = Transform3D(Basis(Vector3.UP, jolt + sin(fly * 4.0) * 0.22 * minf(fly * 2.0, 1.0)) * Basis.from_scale(Vector3.ONE * small), Vector3(sin(fly * 2.6) * 1.4, fly * 1.5, fly * fly * 6.0))
	_float_balloons(_bounce(time, 1.4))
	_cue("puff", time > 1.4)
	_cue("flutter", time > 1.8)


func _gift_back(time: float) -> void:
	var fall := clampf(time / 0.6, 0.0, 1.0)
	var since := time - 0.6
	var burst := time - 0.95
	_wrap_up(1.0 if burst < 0.0 else maxf(1.0 - burst * 6.0, 0.0), 0.0 if burst < 0.0 else burst * 26.0, true)
	(_prop.get_node("Lid") as Node3D).rotation.y = maxf(burst, 0.0) * 7.0
	_prop.visible = burst < 0.6
	var squash := _shape(1.0 - 0.3 * exp(-8.0 * since) * cos(since * 22.0)) if since > 0.0 else Vector3.ONE
	_prop.transform = Transform3D(Basis(Vector3.UP, sin(time * 9.0) * 0.15 * (1.0 - fall)) * Basis.from_scale(squash), _UP * (1.0 - fall) * 15.0)
	_float_balloons(1.0 if fall < 1.0 else 0.0)
	if _cue("thud", since > 0.0):
		_ground_puff(14)
	if burst < 0.0:
		_hide()
		return
	if _cue("tada", true):
		_center = _UP * 2.0
		_throw("party", 30)
	_stand(Vector3.ZERO, Basis.IDENTITY, pop_shape(burst))
	_pose("confused", burst)


func _wrap_up(sides: float, high: float, lid: bool) -> void:
	(_prop.get_node("Sides") as Node3D).visible = sides > 0.02
	(_prop.get_node("Sides") as Node3D).scale.z = maxf(sides, 0.02)
	var top := _prop.get_node("Lid") as Node3D
	top.visible = lid
	top.position.z = _tall + 0.3 + high


func _float_balloons(size: float) -> void:
	for balloon: Node3D in _prop.get_node("Balloons").get_children():
		balloon.visible = size > 0.03
		balloon.scale = Vector3.ONE * 3.4 * maxf(size, 0.01)


# A whirlwind picks up the Toon and a few other things.

func _twister_away(time: float) -> void:
	_cue("wind", time > 0.02)
	var come := smoothstep(0.0, 0.7, time)
	var leave := pow(clampf((time - 2.2) / 0.95, 0.0, 1.0), 2.0)
	var spot := Vector3(-13.0 * (1.0 - come) + 16.0 * leave, 14.0 * leave, 0.0)
	_blow(time, spot, smoothstep(0.0, 0.2, time) * (1.0 - smoothstep(2.8, 3.15, time) * 0.95))
	if time < 0.7:
		_stand(Vector3.ZERO, Basis(Vector3.UP, 0.25 * come), Vector3.ONE)
		_pose("cringe", time)
		return
	_ride(time, spot, smoothstep(0.7, 2.2, time), 1.0 - smoothstep(2.4, 3.1, time) * 0.9)
	if time > 3.1:
		_hide()


func _twister_back(time: float) -> void:
	_cue("wind", time > 0.02)
	var come := smoothstep(0.0, 0.45, time)
	var leave := pow(clampf((time - 1.2) / 0.6, 0.0, 1.0), 2.0)
	var spot := Vector3(14.0 * (1.0 - come) - 16.0 * leave, 8.0 * (1.0 - come), 0.0)
	_blow(time, spot, smoothstep(0.0, 0.15, time) * (1.0 - smoothstep(1.5, 1.8, time) * 0.95))
	if time < 1.2:
		_ride(time, spot, 1.0 - smoothstep(0.35, 1.2, time), 1.0)
		return
	# Round and round after it has gone.
	var since := time - 1.2
	_stand(Vector3.ZERO, Basis(_UP, 9.0 * exp(-4.0 * since) - 9.0 * exp(-2.8)) * Basis(Vector3.UP, 0.18 * sin(since * 12.0) * exp(-3.0 * since)), Vector3.ONE)
	_pose("confused", since)


func _blow(time: float, spot: Vector3, size: float) -> void:
	_prop.visible = size > 0.02
	_prop.position = spot
	_prop.scale = Vector3.ONE * maxf(size, 0.01)
	var rings := _prop.get_node("Rings").get_children()
	for index in rings.size():
		var up := float(index) / float(rings.size())
		var ring := rings[index] as Node3D
		ring.position = Vector3(sin(time * 9.0 - up * 5.0), cos(time * 9.0 - up * 5.0), 0.0) * (0.15 + up * 0.55) + _UP * (0.3 + up * 8.0)
		ring.rotation = Vector3(0.12 * sin(time * 7.0 + up * 4.0), 0.12 * cos(time * 7.0 + up * 4.0), 0.0)
	var junk := _prop.get_node("Junk").get_children()
	for index in junk.size():
		var turn := -time * (6.0 + index) + index * 2.1
		(junk[index] as Node3D).position = Vector3(cos(turn), sin(turn), 0.0) * (1.6 + index * 0.6) + _UP * (1.0 + index * 1.9 + 0.5 * sin(time * 5.0 + index))


func _ride(time: float, spot: Vector3, high: float, size: float) -> void:
	var turn := -time * 9.0
	var wide := (0.7 + 1.9 * high) * minf(high * 4.0, 1.0)
	_tumble(spot + Vector3(cos(turn), sin(turn), 0.0) * wide * size + _UP * (_tall * 0.5 + high * 4.6 * size), Basis(_UP, turn * 1.3) * Basis(Vector3.RIGHT, high * 1.1 + sin(time * 8.0) * 0.5 * high), Vector3.ONE * size)
	_pose("struggle", time, true)


# Oldest one in the book.

func _banana_away(time: float) -> void:
	var slip := time - 0.85
	_prop.visible = time > 0.05 and time < 2.3
	var fall := clampf((time - 0.05) / 0.25, 0.0, 1.0)
	var flung := maxf(slip, 0.0)
	_prop.position = Vector3(flung * 3.0, 2.6 - flung * 2.0, (1.0 - fall * fall) * 7.0 + maxf(flung * 14.0 - flung * flung * 13.0, 0.0) + 0.05)
	_prop.rotation = Vector3(flung * 9.0, flung * 5.0, 0.0)
	_cue("splat", time > 0.3)
	if slip < 0.0:
		var step := clampf((time - 0.35) / 0.5, 0.0, 1.0)
		_stand(Vector3(0.0, 2.2 * step, 0.0), Basis.IDENTITY, Vector3.ONE)
		_pose("run" if step > 0.0 else "confused", maxf(time - 0.35, 0.0), true)
		return
	_cue("slip", true)
	if slip < 0.55:
		# Feet first into the air, with a moment to think about it.
		var up := sin(minf(slip / 0.55, 1.0) * PI)
		_tumble(Vector3(0.0, 2.2 + slip * 2.0, _tall * 0.5 * (1.0 - slip / 0.55) + 0.6 + up * 3.2), Basis(Vector3.RIGHT, slip / 0.55 * (TAU + PI * 0.5)), Vector3.ONE)
		_pose("struggle", time, true)
		return
	var slide := slip - 0.55
	if _cue("thud", true):
		_center = Vector3(0.0, 3.3, 0.3)
		_puff(16)
		_throw("", 8)
	_skid(Vector3(0.0, 3.3 + slide * 9.0 + slide * slide * 14.0, 0.0), slide * 15.0, 1.0 - smoothstep(0.8, 1.55, slide) * 0.93)
	_trail(slide, 12.0, Vector3(0.0, 3.0 + slide * 9.0 + slide * slide * 14.0, 0.2))
	if slide > 1.55:
		if _cue("glint", true):
			_center = Vector3(0.0, 3.3 + 48.0, 0.6)
			_throw("", 6)
		_hide()


func _banana_back(time: float) -> void:
	_cue("slip", time > 0.02)
	_prop.visible = time < 1.6
	var left := maxf(1.0 - time / 0.9, 0.0)
	_prop.position = Vector3(1.6 * smoothstep(0.7, 1.2, time), 1.2 - 26.0 * left * left, 0.05 + maxf(sin(clampf((time - 0.7) / 0.5, 0.0, 1.0) * PI), 0.0) * 2.4)
	_prop.rotation = Vector3.ZERO
	_prop.rotation.z = time * 14.0
	_prop.scale = Vector3.ONE * (1.0 - smoothstep(1.4, 1.6, time) * 0.95)
	if time < 0.95:
		_skid(Vector3(0.0, -28.0 * left * left, 0.0), -left * left * 26.0 , 1.0)
		_trail(time, 10.0, Vector3(0.0, -28.0 * left * left - 1.0, 0.2))
		return
	# Back on their feet in one bounce.
	var up := clampf((time - 0.95) / 0.45, 0.0, 1.0)
	_tumble(_UP * (lerpf(0.55, _tall * 0.5, up) + sin(up * PI) * 1.6), Basis(Vector3.RIGHT, PI * 0.5 * (1.0 - up)), Vector3.ONE)
	_pose("confused", time - 0.95)


## On their back, spinning like a top.
func _skid(at: Vector3, turn: float, size: float) -> void:
	_tumble(at + _UP * 0.55 * size, Basis(_UP, turn) * Basis(Vector3.RIGHT, PI * 0.5), Vector3.ONE * size)
	_pose("struggle", turn * 0.1 + 10.0, true)


# Blown into a bubble, and off with the breeze.

func _bubble_away(time: float) -> void:
	var grow := _bounce(time, 0.2)
	_cue("puff", time > 0.2)
	var fly := maxf(time - 0.9, 0.0)
	var small := 1.0 - smoothstep(1.4, 2.0, fly) * 0.72
	var at := Vector3(sin(fly * 2.4) * 1.8, 0.0, _tall * 0.5 + 0.1 + fly * 1.6 + fly * fly * 1.3)
	var gone := time > 2.95
	_in_bubble(time, at, grow, small)
	if fly > 0.0:
		_tumble(at, Basis(Vector3.UP, sin(fly * 2.0) * 0.5) * Basis(Vector3.RIGHT, fly * 1.6), Vector3.ONE * small * 0.9)
		_pose("swim", time, true)
	else:
		_stand(Vector3.ZERO, Basis.IDENTITY, Vector3.ONE)
		_pose("confused", time)
	if gone:
		_prop.visible = false
		_hide()
		if _cue("pop", true):
			_center = at
			_throw("sea", 14)


func _bubble_back(time: float) -> void:
	var left := 1.0 - smoothstep(0.0, 1.0, time)
	var at := Vector3(sin(left * 5.0) * 2.2 * left, 0.0, _tall * 0.5 + 1.0 + left * 9.0)
	if time < 1.05:
		_in_bubble(time, at, 1.0, 1.0)
		_tumble(at, Basis(Vector3.RIGHT, -left * 4.0), Vector3.ONE * 0.9)
		_pose("swim", time, true)
		return
	_prop.visible = false
	if _cue("pop", true):
		_center = at
		_throw("sea", 16)
	_drop_down(time - 1.05, 1.0)


func _in_bubble(time: float, at: Vector3, grow: float, small: float) -> void:
	var wide := _tall * 0.66 * grow * small
	var wobble := 0.06 * sin(time * 11.0)
	_prop.visible = grow > 0.02
	_prop.transform = Transform3D(Basis.from_scale(Vector3(wide * (1.0 + wobble), wide * (1.0 + wobble), wide * (1.0 - wobble))), at)


# The pond was somebody's front door.

func _fish_away(time: float) -> void:
	_pond(_bounce(time, 0.0) * (1.0 - smoothstep(2.75, 3.0, time)))
	_cue("splash", time > 0.02)
	var leap := time - 1.15
	if leap < 0.12:
		# Treading water, and not alone.
		_stand(-_UP * _tall * 0.3 * smoothstep(0.05, 0.3, time) + _UP * 0.15 * sin(time * 9.0), Basis(_UP, sin(time * 5.0) * 0.4), Vector3.ONE)
		_toon.set_hole_clip(true, global_position.y)
		_pose("struggle" if time > 0.3 else "confused", time, true)
	else:
		_hide()
	var big := 1.0
	var high := -7.0 + 18.0 * leap - 12.5 * leap * leap if leap > 0.0 else -8.0
	if _cue("gulp", leap > 0.06):
		_center = _UP * 0.3
		_throw("lily", 26)
	_swim_fish(_UP * high, PI * smoothstep(0.45, 0.95, leap), leap, big, leap > 0.0 and high > -6.0)
	if _cue("splash", leap > 1.32, 1):
		_center = _UP * 0.3
		_throw("lily", 26)
		_puff(12)


func _fish_back(time: float) -> void:
	_pond(_bounce(time, 0.0) * (1.0 - smoothstep(1.35, 1.6, time)))
	_cue("splash", time > 0.02)
	var up := smoothstep(0.1, 0.4, time) * (1.0 - smoothstep(0.75, 1.0, time))
	_swim_fish(_UP * lerpf(-7.0, 0.4, up), 0.0, time * 1.4, 1.0, up > 0.01)
	if time < 0.5:
		_hide()
		return
	# Too chewy.
	if _cue("spit", true):
		_center = _UP * 3.5
		_throw("lily", 26)
	_hop_in(time, 0.5, 1.35, 7.0)


func _pond(open: float) -> void:
	_more.visible = open > 0.02
	_more.transform = Transform3D(Basis.from_scale(Vector3(maxf(open, 0.01) * 2.7, maxf(open, 0.01) * 2.7, 1.0)), _UP * 0.05)


## `over` is 0 with its nose up and PI with its nose down.
func _swim_fish(at: Vector3, over: float, time: float, size: float, shown: bool) -> void:
	_prop.visible = shown
	_prop.transform = Transform3D(Basis(Vector3.UP, over) * Basis.from_scale(Vector3.ONE * size), at)
	(_prop.get_node("Tail") as Node3D).rotation.y = sin(time * 26.0) * 0.45


# Something is wrong with the picture. Then somebody finds the remote.

func _tv_away(time: float) -> void:
	_cue("static", time > 0.02)
	var flick := int((time - 0.75) / 0.2) if time > 0.75 and time < 1.75 else -1
	_channel(flick)
	if flick >= 0:
		_cue("click", true, flick)
		_hide()
		return
	if time < 0.75:
		var bad := smoothstep(0.1, 0.5, time)
		_stand(Vector3(signf(sin(time * 61.0)) * 0.25 * bad, 0.0, 0.0), _slant(sin(time * 23.0) * 0.5 * bad), Vector3(1.0 + 0.3 * sin(time * 47.0) * bad, 1.0, 1.0))
		_pose("confused", time)
		return
	# Off goes the set: a line, then a dot.
	_cue("tv", time > 1.95)
	var line := smoothstep(1.95, 2.15, time)
	var dot := smoothstep(2.4, 2.75, time)
	_tumble(_UP * _tall * 0.5, Basis.IDENTITY, Vector3(lerpf(1.0, 2.6, line) * (1.0 - dot * 0.96), 1.0 - 0.9 * line, lerpf(1.0, _PAPER, line)))
	_pose("confused", 0.0)
	if time > 2.75:
		_hide()
		if _cue("glint", true):
			_center = _UP * _tall * 0.5
			_throw("space", 7)


func _tv_back(time: float) -> void:
	_cue("static", time > 0.02)
	var flick := int((time - 0.6) / 0.16) if time > 0.6 and time < 1.08 else -1
	_channel(flick if flick < 0 else flick + 1)
	if flick >= 0:
		_cue("click", true, flick)
		_hide()
		return
	var line := 1.0 - smoothstep(0.35, 0.55, time)
	var dot := 1.0 - smoothstep(0.05, 0.3, time)
	var bad := 1.0 - smoothstep(1.1, 1.6, time) if time > 0.6 else 0.0
	_tumble(_UP * _tall * 0.5, _slant(sin(time * 23.0) * 0.45 * bad), Vector3(lerpf(1.0, 2.6, line) * (1.0 - dot * 0.96) * (1.0 + 0.25 * sin(time * 47.0) * bad), 1.0 - 0.9 * line, lerpf(1.0, _PAPER, line)))
	_pose("confused", maxf(time - 1.08, 0.0))


func _channel(shown: int) -> void:
	for index in _loose.size():
		_loose[index].visible = index == shown


## Leans like a picture that will not hold still, with the feet where they are.
static func _slant(much: float) -> Basis:
	return Basis(Vector3.RIGHT, Vector3.UP, Vector3(much, 0.0, 1.0))


# A jellybean on a hook. What could go wrong?

func _hook_away(time: float) -> void:
	var hang := _tall * 0.8
	var down := _bounce(time, 0.0)
	var up := maxf(time - 1.75, 0.0)
	var tug := sin(clampf((time - 1.15) / 0.5, 0.0, 1.0) * PI * 3.0) * 0.35
	_cue("reel", time > 0.02)
	var at := Vector3(0.0, 1.3, hang + (1.0 - down) * 16.0 + tug + up * up * 34.0)
	_prop.visible = true
	_prop.position = at + Vector3(sin(time * 5.0) * 0.12, 0.0, 0.0)
	if time < 0.95:
		_stand(Vector3.ZERO, Basis.IDENTITY, Vector3.ONE)
		_pose("happy" if time > 0.45 else "confused", time - 0.45 if time > 0.45 else time)
		return
	# Got it. Or the other way round.
	if _cue("boing", time > 0.98):
		_center = at
		_throw("", 10)
	if _cue("whip", up > 0.0):
		_ground_puff(16)
	var grab := smoothstep(0.95, 1.12, time)
	var swing := sin(time * 13.0) * 0.22 * smoothstep(1.1, 1.3, time)
	_stand(Vector3.ZERO.lerp(at - Vector3(0.0, 0.55, _tall * 0.86), grab), Basis(Vector3.UP, swing) * Basis(_UP, up * 7.0), _shape(1.0 + minf(up * 1.6, 0.6)))
	_pose("struggle", time, true)
	if up > 1.0:
		_hide()


func _hook_back(time: float) -> void:
	var left := 1.0 - smoothstep(0.0, 0.85, time)
	_cue("reel", time > 0.02)
	var up := maxf(time - 1.05, 0.0)
	var at := Vector3(0.0, 0.9, _tall * 0.86 + 1.1 + left * 13.0 + up * up * 40.0)
	_prop.visible = up < 0.8
	_prop.position = at
	if time < 1.05:
		_stand(at - Vector3(0.0, 0.9, _tall * 0.86), Basis(Vector3.UP, sin(time * 9.0) * 0.2) * Basis(_UP, left * 4.0), Vector3.ONE)
		_pose("struggle", time, true)
		return
	_drop_down(up, 1.1)


# Round and round, and bigger all the time.

func _snowball_away(time: float) -> void:
	_cue("roll", time > 0.25)
	if time < 0.35:
		_stand(Vector3.ZERO, Basis.IDENTITY, Vector3.ONE)
		_pose("cringe", time)
		_prop.visible = false
		return
	var rolled := time - 0.35
	var wide := lerpf(0.5, _tall * 0.62, smoothstep(0.0, 1.3, rolled))
	var turn := minf(rolled / 1.35, 1.0) * TAU
	var spot := Vector3(sin(turn) * 2.8, (1.0 - cos(turn)) * 2.0, 0.0)
	var off := maxf(rolled - 1.35, 0.0)
	var small := 1.0 - smoothstep(0.7, 1.5, off) * 0.92
	spot += Vector3(off * 5.0, off * 4.0 + off * off * 13.0, 0.0)
	_roll(spot, wide * small, rolled * 9.0, small)
	_trail(rolled, 9.0, spot + _UP * 0.2)
	if off > 1.5:
		_prop.visible = false
		_hide()


func _snowball_back(time: float) -> void:
	_cue("roll", time > 0.02)
	var left := maxf(1.0 - time / 0.8, 0.0)
	if time < 0.8:
		_roll(Vector3(-22.0 * left, -4.0 * left, 0.0), _tall * 0.62, -left * 12.0, 1.0)
		_trail(time, 9.0, Vector3(-22.0 * left, -4.0 * left, 0.2))
		return
	_prop.visible = false
	if _cue("thud", true):
		_center = _UP * _tall * 0.4
		_puff(26)
		_throw("snow", 26)
	var shiver := sin(time * 75.0) * 0.05 * (1.0 - smoothstep(1.3, 1.7, time))
	_stand(Vector3(shiver, 0.0, 0.0), Basis.IDENTITY, pop_shape(time - 0.8))
	_pose("cringe" if time < 1.5 else "confused", time - 0.8)


## The Toon goes round with the ball, and the ends of them stick out.
func _roll(at: Vector3, wide: float, turn: float, small: float) -> void:
	var over := Basis(Vector3(-0.8, 0.0, 0.0).normalized(), turn)
	_prop.visible = true
	_prop.transform = Transform3D(over * Basis.from_scale(Vector3.ONE * wide), at + _UP * wide)
	_tumble(at + _UP * wide, over, Vector3.ONE * small * 1.05)
	_pose("struggle", turn * 0.1 + 10.0, true)


# As long as nobody looks down, nobody falls.

func _trapdoor_away(time: float) -> void:
	var here := _bounce(time, 0.0) * (1.0 - smoothstep(3.0, 3.2, time))
	var open := smoothstep(0.45, 0.6, time) * (1.0 - smoothstep(2.6, 2.72, time))
	_doors(here, open)
	_cue("creak", time > 0.45)
	_toon.set_hole_clip(true, global_position.y)
	if _cue("thud", time > 2.7):
		_ground_puff(16)
	if time < 1.95:
		# Standing on nothing. Running on nothing.
		var jog := smoothstep(1.2, 1.3, time)
		_stand(_UP * (0.12 + 0.12 * sin(time * 24.0) * jog), Basis(Vector3.RIGHT, 0.12 * jog), Vector3.ONE)
		if time < 1.2:
			_pose("confused", time)
		else:
			_pose("run", (time - 1.2) * 2.6, true)
		return
	_cue("fall", true)
	# The feet go first and the head catches up.
	var fall := time - 1.95
	var long := 1.0 + 0.9 * sin(clampf(fall / 0.5, 0.0, 1.0) * PI)
	_stand(-_UP * (fall * fall * 26.0 + _tall * (long - 1.0) * 0.5), Basis.IDENTITY, _shape(long))
	_pose("struggle", time, true)
	if fall > 0.6:
		_hide()


func _trapdoor_back(time: float) -> void:
	var here := _bounce(time, 0.0) * (1.0 - smoothstep(1.5, 1.75, time))
	_doors(here, smoothstep(0.15, 0.25, time) * (1.0 - smoothstep(0.8, 0.9, time)))
	_cue("creak", time > 0.12)
	_toon.set_hole_clip(time < 1.0, global_position.y)
	if time < 0.3:
		_hide()
		return
	_cue("boing", true)
	if _cue("thud", time > 0.88):
		_ground_puff(12)
	_hop_in(time, 0.3, 1.2, 5.5)


func _doors(here: float, open: float) -> void:
	_prop.visible = here > 0.03
	_prop.scale = Vector3(maxf(here, 0.01), maxf(here, 0.01), 1.0)
	(_prop.get_node("Left") as Node3D).rotation.y = -open * 1.9
	(_prop.get_node("Right") as Node3D).rotation.y = open * 1.9


# Used by more than one.

func _ground_puff(count: int) -> void:
	_center = _UP * 0.2
	_puff(count)


## Up out of the ground, over the top, and down on their feet.
func _hop_in(time: float, from: float, to: float, high: float) -> void:
	var way := clampf((time - from) / (to - from), 0.0, 1.0)
	if way < 1.0:
		_stand(_UP * (sin(way * PI) * high - _tall * 0.8 * maxf(1.0 - way * 4.0, 0.0)), Basis(_UP, (1.0 - way) * TAU), _shape(1.0 + 0.25 * cos(way * PI) * cos(way * PI)))
		_pose("jump", way * 0.6)
		return
	_drop_down(time - to, 0.0)


## The end of a fall from `high` up, and the landing.
func _drop_down(since: float, high: float) -> void:
	var fall := high - since * since * 30.0
	if fall > 0.0:
		_stand(_UP * fall, Basis.IDENTITY, _shape(1.15))
		_pose("struggle", since, true)
		return
	var landed := since - sqrt(high / 30.0)
	if _cue("land", true):
		_ground_puff(10)
	_stand(Vector3.ZERO, Basis.IDENTITY, _shape(1.0 - 0.35 * exp(-7.0 * landed) * cos(landed * 18.0)))
	_pose("confused", landed)


static func _sphere(radius: float) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	return ball


static func _ball(radius: float, color: Color) -> Node3D:
	var holder := Node3D.new()
	var skin := _part(holder, _sphere(radius), Vector3.ZERO, color)
	if color.a < 1.0:
		var paint := skin.material_override as StandardMaterial3D
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return holder


static func _tube(host: Node3D, low: float, high: float, tall: float, at: Vector3, color: Color) -> MeshInstance3D:
	var tube := CylinderMesh.new()
	tube.bottom_radius = low
	tube.top_radius = high
	tube.height = tall
	return _part(host, tube, at, color)


static func _block(host: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var block := BoxMesh.new()
	# The parts are turned to stand up, so its height is its Y.
	block.size = Vector3(size.x, size.z, size.y)
	return _part(host, block, at, color)


static func _top_hat(tall: float) -> Node3D:
	var hat := Node3D.new()
	var felt := Color(0.24, 0.2, 0.34)
	_tube(hat, 3.0, 3.0, 0.22, _UP * 0.11, felt)
	_tube(hat, 1.95, 2.2, tall, _UP * tall * 0.5, felt)
	_tube(hat, 2.02, 2.08, 0.9, _UP * 0.65, _RED)
	_tube(hat, 2.21, 2.21, 0.12, _UP * tall, felt.lightened(0.12))
	return hat


static func _present(tall: float) -> Node3D:
	var gift := Node3D.new()
	var paper := Color(0.32, 0.62, 0.98)
	var sides := Node3D.new()
	sides.name = "Sides"
	gift.add_child(sides)
	_block(sides, Vector3(3.4, 3.4, tall), _UP * tall * 0.5, paper)
	_block(sides, Vector3(0.7, 3.46, tall), _UP * tall * 0.5, _GOLD)
	_block(sides, Vector3(3.46, 0.7, tall), _UP * tall * 0.5, _GOLD)
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position.z = tall
	gift.add_child(lid)
	_block(lid, Vector3(3.9, 3.9, 0.7), _UP * 0.1, paper.lightened(0.2))
	_block(lid, Vector3(0.7, 3.96, 0.74), _UP * 0.1, _GOLD)
	_block(lid, Vector3(3.96, 0.7, 0.74), _UP * 0.1, _GOLD)
	for side: float in [-1.0, 1.0]:
		var loop := _part(lid, _sphere(0.62), Vector3(side * 0.7, 0.0, 0.85), _GOLD)
		loop.scale = Vector3(1.25, 0.8, 0.6)
		loop.rotation.y = side * 0.4
	_part(lid, _sphere(0.34), _UP * 0.72, _GOLD.darkened(0.1))
	var balloons := Node3D.new()
	balloons.name = "Balloons"
	gift.add_child(balloons)
	for index in 3:
		var balloon := cutout("party", 0 if index != 1 else 2)
		balloon.position = Vector3((float(index) - 1.0) * 1.3, 0.0, tall + 0.6 + (0.6 if index == 1 else 0.0))
		balloon.visible = false
		balloons.add_child(balloon)
	return gift


static func _wind() -> Node3D:
	var storm := Node3D.new()
	var rings := Node3D.new()
	rings.name = "Rings"
	storm.add_child(rings)
	for index in 11:
		var wide := 0.45 + 0.26 * float(index)
		var ring := Node3D.new()
		rings.add_child(ring)
		var hoop := TorusMesh.new()
		hoop.inner_radius = wide * 0.72
		hoop.outer_radius = wide * 1.12
		hoop.ring_segments = 10
		hoop.rings = 28
		var band := _part(ring, hoop, _UP * 0.75 * float(index), Color(0.72, 0.76, 0.86).lerp(Color(0.9, 0.93, 1.0), float(index % 2)) * Color(1.0, 1.0, 1.0, 0.72))
		(band.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		(band.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		band.position = Vector3.ZERO
		ring.position = _UP * (0.3 + 8.0 * float(index) / 11.0)
	var junk := Node3D.new()
	junk.name = "Junk"
	storm.add_child(junk)
	for bit: Array in [["bath", 0], ["burrow", 1], ["party", 1], ["donut", 0]]:
		var thing := cutout(String(bit[0]), int(bit[1]))
		thing.scale = Vector3.ONE * 1.3
		junk.add_child(thing)
	return storm


static func _peel() -> Node3D:
	var holder := Node3D.new()
	var skin := Color(1.0, 0.86, 0.24)
	_tube(holder, 0.34, 0.16, 0.8, _UP * 0.95, skin)
	_tube(holder, 0.15, 0.12, 0.3, _UP * 1.45, Color(0.5, 0.36, 0.16))
	for side in 4:
		var turn := PI * 0.5 * float(side) + 0.4
		# Each strip hangs over in a curve: up, out and down.
		for step in 9:
			var way := float(step) / 8.0
			var out := 0.15 + way * 1.5
			var strip := _part(holder, _sphere(0.34 - 0.18 * way * way), Vector3(cos(turn) * out, sin(turn) * out, 0.62 + 0.32 * sin(way * PI * 0.9) - way * 0.5), skin if step < 8 else Color(0.6, 0.42, 0.16))
			strip.scale = Vector3(1.0, 1.0, 1.0)
	return holder


static func _big_fish() -> Node3D:
	# Its nose is up.
	var fish := Node3D.new()
	var skin := Color(1.0, 0.58, 0.18)
	var body := _part(fish, _sphere(1.0), Vector3.ZERO, skin)
	body.scale = Vector3(2.1, 3.4, 2.1)
	for band: Array in [[0.9, 0.5], [-1.1, 0.5]]:
		var wide := 2.13 * sqrt(1.0 - pow(float(band[0]) / 3.4, 2.0))
		_tube(fish, wide, wide * 0.98, float(band[1]), _UP * float(band[0]), _WHITE)
	# A mouth big enough for a Toon.
	var lips := TorusMesh.new()
	lips.inner_radius = 0.95
	lips.outer_radius = 1.6
	_part(fish, lips, _UP * 2.75, Color(1.0, 0.45, 0.45))
	_tube(fish, 1.15, 1.15, 0.2, _UP * 2.85, Color(0.35, 0.08, 0.16))
	for side: float in [-1.0, 1.0]:
		_part(fish, _sphere(0.62), Vector3(side * 1.55, -0.6, 1.75), Color.WHITE)
		_part(fish, _sphere(0.3), Vector3(side * 1.95, -0.85, 2.0), Color(0.08, 0.08, 0.14))
		var fin := _part(fish, _sphere(1.0), Vector3(side * 2.2, 0.0, -0.4), skin.darkened(0.12))
		fin.scale = Vector3(1.0, 0.8, 0.22)
		fin.rotation.y = side * 0.7
	var tail := Node3D.new()
	tail.name = "Tail"
	tail.position = -_UP * 3.0
	fish.add_child(tail)
	for side: float in [-1.0, 1.0]:
		var half := _part(tail, _sphere(1.0), Vector3(side * 0.85, 0.0, -0.9), skin.darkened(0.12))
		half.scale = Vector3(0.75, 1.5, 0.25)
		half.rotation.y = side * 0.65
	return fish


static func _fish_hook() -> Node3D:
	var hook := Node3D.new()
	var steel := Color(0.72, 0.77, 0.86)
	_tube(hook, 0.04, 0.04, 40.0, _UP * 21.4, _WHITE)
	_tube(hook, 0.13, 0.13, 1.5, _UP * 0.75, steel)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.12
	ring.outer_radius = 0.3
	_part(hook, ring, _UP * 1.6, steel).rotation = Vector3.ZERO
	for index in 13:
		var turn := PI * float(index) / 12.0 * 1.15
		_part(hook, _sphere(0.14), Vector3(0.6 - 0.6 * cos(turn), 0.0, -0.6 * sin(turn)), steel)
	var bean := _part(hook, _sphere(0.42), Vector3(0.6, 0.0, -0.62), Color(1.0, 0.36, 0.62))
	bean.scale = Vector3(1.5, 0.9, 0.9)
	var bob := _part(hook, _sphere(0.5), _UP * 3.2, _RED)
	bob.scale = Vector3(1.0, 1.0, 1.0)
	_tube(hook, 0.52, 0.52, 0.22, _UP * 3.2, _WHITE)
	return hook


static func _snowball() -> Node3D:
	var ball := _ball(1.0, _WHITE)
	# Lumps, so that it can be seen to roll.
	for index in 14:
		var up := 1.0 - 2.0 * (float(index) + 0.5) / 14.0
		var turn := float(index) * 2.4
		var flat := sqrt(1.0 - up * up)
		var lump := _part(ball, _sphere(0.24 + 0.05 * float(index % 3)), Vector3(cos(turn) * flat, sin(turn) * flat, up) * 0.84, Color(0.8, 0.9, 1.0) if index % 2 else _WHITE)
		lump.scale = Vector3.ONE
	return ball


static func _trapdoor() -> Node3D:
	var frame := Node3D.new()
	var wood := Color(0.72, 0.46, 0.26)
	_block(frame, Vector3(4.6, 4.6, 0.04), _UP * 0.03, wood.darkened(0.35))
	var pit := _block(frame, Vector3(4.0, 4.0, 0.04), _UP * 0.05, Color(0.05, 0.03, 0.09))
	(pit.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side: float in [-1.0, 1.0]:
		var door := Node3D.new()
		door.name = "Left" if side < 0.0 else "Right"
		door.position = Vector3(side * 2.0, 0.0, 0.1)
		frame.add_child(door)
		for plank in 4:
			_block(door, Vector3(0.47, 3.96, 0.1), Vector3(-side * (0.26 + 0.49 * float(plank)), 0.0, 0.0), wood.lightened(0.1 * float(plank % 2)))
		_block(door, Vector3(1.8, 0.3, 0.16), Vector3(-side * 1.0, 1.3, 0.0), wood.darkened(0.2))
		_block(door, Vector3(1.8, 0.3, 0.16), Vector3(-side * 1.0, -1.3, 0.0), wood.darkened(0.2))
		_part(door, _sphere(0.16), Vector3(-side * 1.75, 0.0, 0.1), _GOLD)
	return frame


## The picture of each one in the catalog and the wardrobe. It has Z up.
static func sample(look: String) -> Node3D:
	var shown := Node3D.new()
	match look:
		"hat":
			var hat := _top_hat(3.4)
			hat.position.z = 2.0
			hat.rotation.x = 0.3
			shown.add_child(hat)
			var bunny := cutout("burrow", 0)
			bunny.scale = Vector3.ONE * 3.4
			bunny.position = Vector3(0.0, -2.6, 0.0)
			shown.add_child(bunny)
		"gift":
			var gift := _present(3.0)
			gift.rotation.z = 0.5
			shown.add_child(gift)
		"twister":
			var storm := _wind()
			var spots: Array[Vector3] = [Vector3(-2.4, -1.5, 1.0), Vector3(2.4, -1.5, 2.6), Vector3(-3.0, -2.5, 5.0), Vector3(3.2, -2.5, 6.0)]
			for index in spots.size():
				var thing := storm.get_node("Junk").get_child(index) as Node3D
				thing.position = spots[index]
				thing.scale = Vector3.ONE * 2.2
			shown.add_child(storm)
		"banana":
			shown.add_child(_peel())
		"bubble":
			var bubble := cutout("bath", 3)
			bubble.scale = Vector3.ONE * 3.0
			shown.add_child(bubble)
			var duck := cutout("bath", 0)
			duck.scale = Vector3.ONE * 1.5
			duck.position = Vector3(0.0, -0.4, 0.75)
			shown.add_child(duck)
		"fish":
			var pool := floor_picture("sea")
			pool.scale = Vector3(2.7, 2.7, 1.0)
			shown.add_child(pool)
			var fish := _big_fish()
			fish.position.z = 2.4
			fish.rotation.y = 0.25
			shown.add_child(fish)
		"tv":
			_block(shown, Vector3(4.4, 1.6, 3.4), _UP * 2.2, Color(0.95, 0.5, 0.3))
			_block(shown, Vector3(3.3, 0.1, 2.6), Vector3(-0.35, -0.82, 2.2), Color(0.16, 0.2, 0.4))
			for index in 2:
				_part(shown, _sphere(0.22), Vector3(1.75, -0.85, 2.9 - 0.8 * float(index)), _GOLD)
				_tube(shown, 0.05, 0.05, 2.0, Vector3(-0.6 + 1.2 * float(index), 0.0, 4.7), Color(0.6, 0.64, 0.74)).rotation.y = -0.5 + float(index)
			var ghost := cutout("pumpkin", 2)
			ghost.scale = Vector3.ONE * 2.3
			ghost.position = Vector3(-0.35, -0.95, 1.05)
			shown.add_child(ghost)
		"hook":
			var hook := _fish_hook()
			hook.get_child(0).free()
			_tube(hook, 0.05, 0.05, 1.4, _UP * 4.3, Color(0.7, 0.74, 0.8))
			shown.add_child(hook)
		"snowball":
			shown.add_child(_snowball())
		"trapdoor":
			var doors := _trapdoor()
			(doors.get_node("Left") as Node3D).rotation.y = -1.9
			(doors.get_node("Right") as Node3D).rotation.y = 1.9
			shown.add_child(doors)
	return shown
