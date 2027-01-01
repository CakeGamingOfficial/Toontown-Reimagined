extends "res://scenes/playgrounds/teleport_acts_more.gd"

## The ten rarest teleports, and the wackiest. See teleport_acts.gd for how a show works.

const _WOOD := Color(0.76, 0.5, 0.28)
const _BUMPERS: Array[Vector3] = [Vector3(-3.4, 0.4, 0.0), Vector3(3.2, 1.4, 0.0), Vector3(-0.6, -3.4, 0.0), Vector3(2.4, -2.6, 0.0)]
## Where the ball goes, a bumper number each time, and when it gets there.
const _SHOTS: Array[int] = [0, 1, 2, 1, 0, 3, 1, 2]


func _dress() -> void:
	match _look:
		"paper":
			_prop = _paper_plane(_toon_color())
		"rocket":
			_prop = _firework()
			_more = _parasol()
		"frog":
			_prop = _big_frog()
		"pan":
			_prop = _frying_pan()
		"pencil":
			_prop = _pencil()
		"hand":
			_prop = _glove()
		"disco":
			_prop = _dance_floor()
			_more = _disco_ball()
		"pinball":
			_prop = _pin_table()
		"slingshot":
			_prop = _slingshot()


func _toon_color() -> Color:
	var style := _toon.get("_style") as ToonStyle
	return style.painted_color("head") if style != null else Color(0.45, 0.75, 1.0)


# Folded up into a paper airplane.

func _paper_away(time: float) -> void:
	_cue("flutter", time > 0.2)
	var flat := smoothstep(0.15, 0.4, time)
	var fold := clampf((time - 0.55) / 0.65, 0.0, 1.0)
	var fly := maxf(time - 1.5, 0.0)
	if fold < 1.0:
		# Corner over corner, a crease at a time.
		var crease := floorf(fold * 4.0) + smoothstep(0.0, 0.6, fmod(fold * 4.0, 1.0))
		_cue("fold", fold > 0.02, int(fold * 4.0))
		_tumble(_UP * _tall * 0.5, Basis(Vector3.UP, crease * PI * 0.5) * Basis(_UP, crease * PI), Vector3(1.0 - 0.17 * crease, lerpf(1.0, _PAPER, flat), 1.0 - 0.17 * crease))
		_pose("confused", minf(time, 0.3))
		return
	_hide()
	if _cue("pop", true):
		_center = _UP * _tall * 0.5
		_throw("", 14)
	var spot := _glide(fly)
	var ahead := (_glide(fly + 0.04) - spot).normalized() if fly > 0.0 else Vector3.UP
	_prop.visible = fly < 1.85
	_prop.transform = Transform3D(_nose(ahead, sin(fly * 5.0) * 0.7 * minf(fly * 2.0, 1.0)) * Basis.from_scale(Vector3.ONE * _bounce(time, 1.2) * (1.0 - smoothstep(1.2, 1.85, fly) * 0.8)), spot)
	_cue("whee", fly > 0.0)
	_trail(fly, 9.0, spot)


func _paper_back(time: float) -> void:
	_cue("flutter", time > 0.02)
	if time < 0.8:
		_hide()
		var left := (0.8 - time) * 1.5
		var spot := Vector3(-left * 16.0, sin(left * 4.0) * 2.5, 0.9 + left * 6.0 + sin(left * 7.0) * 1.2 * left)
		_prop.visible = true
		_prop.transform = Transform3D(_nose(Vector3(1.0, 0.1, -0.45).normalized(), sin(time * 8.0) * 0.5), spot)
		return
	# Nose first into the ground, and it comes unfolded.
	var since := time - 0.8
	if since < 0.25:
		_hide()
		_prop.visible = true
		_prop.transform = Transform3D(_nose(Vector3(0.35, 0.0, -1.0).normalized(), sin(since * 70.0) * 0.25), _UP * 0.9)
		if _cue("splat", true):
			_ground_puff(8)
		return
	_prop.visible = false
	if _cue("pop", true):
		_center = _UP * _tall * 0.4
		_throw("", 14)
	var open := since - 0.25
	var full := clampf(1.0 - exp(-7.0 * open) * cos(open * 18.0), _PAPER, 1.4)
	_stand(Vector3.ZERO, Basis(_UP, 5.0 * exp(-6.0 * open)), Vector3(1.0, full, clampf(open * 6.0, 0.1, 1.0)))
	_pose("confused", open)


## Up, round a loop, and away.
func _glide(flown: float) -> Vector3:
	var turn := clampf((flown - 0.35) / 0.75, 0.0, 1.0) * TAU
	return Vector3(sin(turn) * 3.0 + maxf(flown - 1.1, 0.0) * 13.0, flown * 3.0 + maxf(flown - 1.1, 0.0) * 9.0, _tall * 0.5 + flown * 1.6 + (1.0 - cos(turn)) * 2.4 + maxf(flown - 1.1, 0.0) * 7.0)


## Its nose along `way`, rolled over by `roll`.
static func _nose(way: Vector3, roll: float) -> Basis:
	var side := way.cross(_UP)
	side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
	return Basis(side, way, side.cross(way)) * Basis(Vector3.UP, roll)


# A firework, and somebody holding on to it.

func _rocket_away(time: float) -> void:
	var up := _bounce(time, 0.0)
	var fuse := clampf((time - 0.45) / 0.85, 0.0, 1.0)
	var fly := maxf(time - 1.4, 0.0)
	var high := fly * 4.0 + fly * fly * 14.0
	var burst := time - 2.3
	var shake := sin(time * 80.0) * 0.06 * smoothstep(0.8, 1.4, time)
	_cue("pop", time > 0.02)
	_cue("fuse", time > 0.45)
	_prop.visible = burst < 0.0
	_prop.transform = Transform3D(Basis(_UP, fly * 5.0) * Basis.from_scale(Vector3(up, up, up)), Vector3(shake, 0.0, high))
	var cord := _prop.get_node("Fuse") as Node3D
	cord.scale.z = maxf(1.0 - fuse, 0.02)
	cord.visible = fuse < 1.0
	var spark := _prop.get_node("Spark") as Node3D
	spark.visible = fuse > 0.0 and fuse < 1.0
	spark.position = Vector3(0.95, -0.2, 0.15 + 1.35 * (1.0 - fuse))
	spark.scale = Vector3.ONE * (0.8 + 0.5 * absf(sin(time * 40.0)))
	(_prop.get_node("Flame") as Node3D).visible = fly > 0.0
	(_prop.get_node("Flame") as Node3D).scale.z = 1.0 + 0.4 * sin(time * 50.0)
	if burst < 0.0:
		var jump := smoothstep(0.55, 0.85, time)
		var spot := Vector3(shake, lerpf(0.0, -1.5, jump), high + 1.5 * jump)
		_stand(Basis(_UP, fly * 5.0) * spot if fly > 0.0 else spot, Basis(_UP, fly * 5.0), _shape(1.0 + minf(fly * 0.6, 0.35)))
		_pose("struggle" if time > 0.55 else "confused", time, true)
		if _cue("whee", fly > 0.0):
			_ground_puff(26)
		_trail(fly, 24.0, _UP * high)
		return
	# Three big ones, one after the other.
	_hide()
	for index in 3:
		if _cue("bang", burst > 0.22 * float(index), index):
			_center = Vector3([0.0, -4.0, 4.0][index], 0.0, [13.0, 11.0, 12.0][index])
			_throw(["", "party", "space"][index], 34)
			_throw("", 14)


func _rocket_back(time: float) -> void:
	var fall := smoothstep(-0.3, 1.25, time)
	var after := maxf(time - 1.25, 0.0)
	var swing := sin(time * 5.0) * 0.35 * (1.0 - smoothstep(0.9, 1.25, time))
	var at := Vector3(sin(time * 5.0) * 1.3 * (1.0 - fall), 0.0, (1.0 - fall) * 12.0)
	_cue("flutter", time > 0.02)
	_more.visible = after < 0.55
	_more.transform = Transform3D(Basis(Vector3.UP, swing + after * 2.0), at + Basis(Vector3.UP, swing) * (_UP * (_tall * 0.72)) + Vector3(after * 9.0, 0.0, after * 14.0))
	if after <= 0.0:
		_stand(at, Basis(Vector3.UP, swing), Vector3.ONE)
		_pose("struggle", time * 0.5, true)
		return
	_drop_down(after, 0.0)


# A frog that has not had lunch.

func _frog_away(time: float) -> void:
	var here := Vector3(-6.0, 0.0, 0.0)
	var hop := clampf(time / 0.7, 0.0, 1.0)
	var leave := maxf(time - 2.35, 0.0)
	_cue("ribbit", time > 0.05)
	_cue("ribbit", time > 2.3, 1)
	var gulp := time - 1.62
	var fat := 1.0 + (0.35 * exp(-3.0 * gulp) * cos(gulp * 16.0) if gulp > 0.0 else 0.0)
	var at := here - Vector3((1.0 - hop) * 11.0, 0.0, 0.0) + _UP * absf(sin(hop * TAU)) * 2.4
	if leave > 0.0:
		at = here - Vector3(leave * 15.0, 0.0, 0.0) + _UP * absf(sin(leave * 7.0)) * 2.8
	var gape := smoothstep(0.85, 1.0, time) * (1.0 - smoothstep(1.55, 1.66, time))
	_seat_frog(at, 1.0 if leave <= 0.0 else -1.0, fat, gape, leave < 1.0)
	var out := smoothstep(0.98, 1.1, time) * (1.0 - smoothstep(1.4, 1.6, time))
	var from := here + Vector3(1.3, 0.0, 1.75)
	var chest := Vector3(0.0, 0.0, _tall * 0.55)
	var tip := from.lerp(chest, out)
	_lick(from, tip, out > 0.01)
	if _cue("boing", time > 1.1):
		_center = chest
		_throw("", 8)
	if time < 1.4:
		var pull := smoothstep(1.1, 1.38, time)
		_stand(Vector3(sin(time * 60.0) * 0.06 * pull, 0.0, 0.0), Basis(Vector3.UP, -0.4 * pull), _shape(1.0 + 0.15 * pull))
		_pose("struggle" if time > 1.1 else "confused", time, true)
		return
	var gone := smoothstep(1.4, 1.6, time)
	if gone < 1.0:
		_tumble(tip, Basis(Vector3.UP, -PI * 0.5 * gone), Vector3.ONE * lerpf(1.0, 0.35, gone))
		_pose("struggle", time, true)
		return
	_hide()
	if _cue("gulp", true):
		_center = from
		_throw("lily", 14)


func _frog_back(time: float) -> void:
	var here := Vector3(-6.0, 0.0, 0.0)
	var hop := clampf(time / 0.4, 0.0, 1.0)
	var leave := maxf(time - 1.15, 0.0)
	_cue("ribbit", time > 0.03)
	var at := here - Vector3((1.0 - hop) * 9.0 + leave * 16.0, 0.0, 0.0) + _UP * (absf(sin(hop * PI)) * 2.0 + absf(sin(leave * 7.0)) * 2.6)
	var gape := smoothstep(0.42, 0.52, time) * (1.0 - smoothstep(0.8, 0.95, time))
	_seat_frog(at, 1.0 if leave <= 0.0 else -1.0, 1.0 + 0.3 * smoothstep(0.3, 0.45, time) * (1.0 - smoothstep(0.5, 0.6, time)), gape, leave < 0.7)
	_lick(here, here, false)
	if time < 0.52:
		_hide()
		return
	if _cue("spit", true):
		_center = here + Vector3(1.3, 0.0, 2.0)
		_throw("lily", 18)
	var way := clampf((time - 0.52) / 0.5, 0.0, 1.0)
	if way < 1.0:
		_tumble(here.lerp(Vector3.ZERO, way) + _UP * (lerpf(1.9, _tall * 0.5, way) + sin(way * PI) * 2.6), Basis(Vector3.UP, (way - 1.0) * TAU), Vector3.ONE * lerpf(0.4, 1.0, smoothstep(0.0, 0.5, way)))
		_pose("swim", time, true)
		return
	_drop_down(time - 1.02, 0.0)


func _seat_frog(at: Vector3, faces: float, fat: float, gape: float, shown: bool) -> void:
	_prop.visible = shown
	_prop.transform = Transform3D(Basis(_UP, -PI * 0.5 * faces) * Basis.from_scale(Vector3(fat, fat, 1.0 / sqrt(fat))), at)
	(_prop.get_node("Head") as Node3D).rotation.x = gape * 0.75


func _lick(from: Vector3, to: Vector3, shown: bool) -> void:
	var tongue := _prop.get_node("Tongue") as Node3D
	tongue.visible = shown
	if shown:
		var turned := _prop.transform.affine_inverse()
		_stretch_to(tongue, turned * from, turned * to)


## A part one unit tall with its foot at its middle, reaching from here to there.
static func _stretch_to(part: Node3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	var far := maxf(way.length(), 0.02)
	part.transform = Transform3D(_heading_along(way / far) * Basis.from_scale(Vector3(1.0, 1.0, far)), from)


# Breakfast is served. The third flip is the high one.

func _pan_away(time: float) -> void:
	var come := smoothstep(0.0, 0.35, time)
	var leave := smoothstep(2.85, 3.2, time)
	_cue("sizzle", time > 0.3)
	var tosses: Array[Vector2] = [Vector2(0.95, 0.42), Vector2(1.45, 0.55), Vector2(2.08, 1.3)]
	var flip := -1.0
	var which := -1
	var kick := 0.0
	for index in 3:
		var since := time - tosses[index].x
		if since > -0.1:
			kick = sin(clampf((since + 0.1) / 0.24, 0.0, 1.0) * PI)
		if since > 0.0 and (since < tosses[index].y or index == 2):
			flip = since
			which = index
		_cue("flip", since > 0.0, index)
	_prop.visible = leave < 1.0
	_prop.transform = Transform3D(Basis(Vector3.UP, kick * 0.22), Vector3(-15.0 * (1.0 - come) - 16.0 * leave, 0.0, 0.15 + kick * 0.9))
	if time < 0.35:
		_stand(_UP * sin(come * PI) * 1.2 + _UP * 0.3 * come, Basis.IDENTITY, Vector3.ONE)
		_pose("jump", time)
		return
	if which < 0:
		# Too hot to stand still.
		var hot := absf(sin(time * 16.0))
		_stand(_UP * (0.35 + kick * 0.9 + (hot * 0.5 if time < 0.9 else 0.0)), Basis.IDENTITY, Vector3.ONE)
		_pose("run" if time < 0.9 else "struggle", time * 2.0, true)
		return
	if which == 2:
		var high := flip * 21.0 - flip * flip * 3.0
		_tumble(Vector3(flip * 2.0, 0.0, 1.0 + high), Basis(Vector3.RIGHT, flip * 17.0), Vector3(1.15, 0.5, 1.0) * (1.0 - smoothstep(0.4, 1.0, flip) * 0.8))
		_pose("swim", time, true)
		if flip > 1.0:
			_hide()
			if _cue("glint", true):
				_center = Vector3(2.0, 0.0, 19.0)
				_throw("", 6)
		return
	var long := tosses[which].y
	var way := flip / long
	_tumble(_UP * (0.7 + sin(way * PI) * (3.6 + 1.6 * float(which)) + _tall * 0.12), Basis(Vector3.RIGHT, PI * 0.5 + way * TAU * (1.0 if which == 0 else 1.5)), Vector3(1.15, 0.5, 1.0))
	_pose("swim", time, true)


func _pan_back(time: float) -> void:
	var come := smoothstep(0.0, 0.3, time)
	var leave := smoothstep(1.25, 1.6, time)
	var hit := time - 0.55
	var kick := sin(clampf((time - 0.75) / 0.24, 0.0, 1.0) * PI)
	var dip := exp(-9.0 * hit) * sin(hit * 24.0) * 0.5 if hit > 0.0 else 0.0
	_prop.visible = leave < 1.0
	_prop.transform = Transform3D(Basis(Vector3.UP, kick * 0.25), Vector3(-15.0 * (1.0 - come) - 16.0 * leave - 1.2 * smoothstep(0.85, 1.1, time), 0.0, 0.15 + kick * 0.9 - dip * 0.3))
	_cue("sizzle", hit > 0.0)
	if hit < 0.0:
		_tumble(_UP * (0.8 + pow(-hit / 0.55, 1.2) * 17.0), Basis(Vector3.RIGHT, PI * 0.5 - hit * 14.0), Vector3(1.15, 0.5, 1.0))
		_pose("swim", time, true)
		return
	if _cue("clang", true):
		_center = _UP
		_puff(12)
	if time < 0.85:
		_tumble(_UP * (0.8 + kick * 0.9), Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.2, 0.4, 1.05))
		_pose("swim", time, true)
		return
	_cue("flip", true)
	var way := clampf((time - 0.85) / 0.45, 0.0, 1.0)
	if way < 1.0:
		_tumble(_UP * (lerpf(1.0, _tall * 0.5, way) + sin(way * PI) * 3.8), Basis(Vector3.RIGHT, PI * 0.5 + way * PI * 1.5), Vector3(1.0, lerpf(0.5, 1.0, way), 1.0))
		_pose("swim", time, true)
		return
	_drop_down(time - 1.3, 0.0)


# Somebody up there made a mistake.

func _pencil_away(time: float) -> void:
	var rub := clampf((time - 0.55) / 2.0, 0.0, 1.0)
	var top := _tall * 1.32
	var line := rub * top
	var leave := maxf(time - 2.75, 0.0)
	var come := smoothstep(0.05, 0.5, time)
	var side := sin(time * 21.0) * 1.25 * smoothstep(0.5, 0.6, time) * (1.0 - smoothstep(2.5, 2.6, time))
	_prop.visible = leave < 0.6
	# The rubber end does the work.
	_prop.transform = Transform3D(Basis(Vector3.UP, 0.5 + side * 0.12) * Basis(Vector3.RIGHT, -0.35), Vector3(side + (1.0 - come) * 8.0, 0.9, line + (1.0 - come) * 9.0 + leave * leave * 60.0))
	for stroke in 6:
		_cue("rub", rub > float(stroke) / 6.0 and rub > 0.0, stroke)
	if rub > 0.0 and rub < 1.0 and _cue("crumbs", true, int(time * 14.0)):
		_center = Vector3(side, 0.9, line)
		_puff(3)
	_toon.set_hole_clip(rub > 0.0, global_position.y + line * _rest.basis.get_scale().z)
	_stand(Vector3.ZERO, Basis.IDENTITY, Vector3.ONE)
	_pose("struggle" if rub > 0.0 else "confused", time * 0.7, true)
	if rub >= 1.0:
		_hide()
		if _cue("puff", time > 2.65):
			_center = _UP * _tall * 0.4
			_puff(16)


func _pencil_back(time: float) -> void:
	var draw := clampf((time - 0.2) / 1.05, 0.0, 1.0)
	var top := _tall * 1.32
	var line := top * (1.0 - draw)
	var side := sin(time * 26.0) * 1.2 * (1.0 - smoothstep(1.2, 1.3, time))
	var leave := maxf(time - 1.35, 0.0)
	_prop.visible = leave < 0.5
	# Point down this time.
	_prop.transform = Transform3D(Basis(Vector3.UP, 0.5 + side * 0.12) * Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3.ONE), Vector3(side, 0.9, line + leave * leave * 60.0) + Basis(Vector3.UP, 0.5 + side * 0.12) * Basis(Vector3.RIGHT, -0.35) * (_UP * 8.0))
	_cue("scribble", time > 0.2)
	_toon.set_hole_clip(draw < 1.0, global_position.y + line * _rest.basis.get_scale().z)
	if draw <= 0.0:
		_hide()
		return
	_stand(Vector3.ZERO, Basis.IDENTITY, Vector3.ONE if draw < 1.0 else pop_shape(time - 1.25))
	_pose("confused", 0.0 if draw < 1.0 else time - 1.25)
	if draw >= 1.0 and _cue("tada", true):
		_center = _UP * 2.0
		_throw("paint", 18)


# One, two, three, four of them, and nobody agrees which way to go.

## One more copy a frame until there are four. All of them at once would hold up the game.
func _make_copy() -> void:
	if _loose.size() < 4:
		_loose.append(_copy())


func _copies_away(time: float) -> void:
	_make_copy()
	if time < 0.95:
		var shake := smoothstep(0.2, 0.9, time)
		_show_copies(false)
		_cue("boing", time > 0.25)
		_stand(Vector3(sin(time * 55.0) * 0.28 * shake, 0.0, 0.0), Basis.IDENTITY, Vector3(1.0 + 0.45 * shake * absf(sin(time * 21.0)), 1.0, 1.0 - 0.2 * shake))
		_pose("struggle", time, true)
		return
	_hide()
	if _cue("pop", true):
		_center = _UP * 1.6
		_puff(22)
		_throw("", 16)
	var since := time - 0.95
	_show_copies(true)
	for index in _loose.size():
		var little := _loose[index] as ToonActor
		var turn := TAU * (float(index) + 0.5) / 4.0
		var out := Vector3(cos(turn), sin(turn), 0.0)
		var spread := smoothstep(0.0, 0.3, since) * 1.9
		var looks := since > 0.3 and since < 1.0
		var run := maxf(since - 1.0 - 0.07 * float(index), 0.0)
		_cue("step", run > 0.0, index)
		var at := out * (spread + run * 5.0 + run * run * 7.0) + _UP * sin(clampf(since / 0.3, 0.0, 1.0) * PI) * 1.6
		var faces := turn - PI * 0.5 if run > 0.0 else turn + PI * 0.5
		little.transform = Transform3D(Basis(_UP, faces) * Basis.from_scale(Vector3.ONE * 0.5 * (1.0 - smoothstep(0.75, 1.3, run) * 0.95)), at)
		if looks:
			little.pose_action("confused", since + float(index) * 0.2)
		else:
			_loop(little, "run", since * 2.0 + float(index) * 0.1)
		little.visible = run < 1.3


func _copies_back(time: float) -> void:
	_make_copy()
	var left := 1.0 - clampf(time / 0.95, 0.0, 1.0)
	if left > 0.0:
		_hide()
		_show_copies(true)
		for index in _loose.size():
			var little := _loose[index] as ToonActor
			var turn := TAU * (float(index) + 0.5) / 4.0 + left * 1.2
			_cue("step", time > 0.1 * float(index), index)
			little.transform = Transform3D(Basis(_UP, turn + PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.5), Vector3(cos(turn), sin(turn), 0.0) * left * 12.0)
			_loop(little, "run", time * 2.0 + float(index) * 0.1)
		return
	_show_copies(false)
	if _cue("pop", true):
		_center = _UP * 1.6
		_puff(22)
		_throw("", 18)
	var since := time - 0.95
	_stand(Vector3.ZERO, Basis.IDENTITY, Vector3.ONE * (1.0 - 0.5 * exp(-7.0 * since) * cos(since * 17.0)))
	_pose("confused", since)


func _show_copies(shown: bool) -> void:
	for little: Node3D in _loose:
		little.visible = shown


static func _loop(actor: ToonActor, clip: String, seconds: float) -> void:
	var long := actor.action_length(clip)
	actor.pose_action(clip, fmod(seconds, long) if long > 0.0 else 0.0)


## The Toon again, dressed the same.
func _copy() -> ToonActor:
	var little := ToonActor.new()
	little.load_extra_clips = false
	add_child(little)
	little.show_style(_toon.get("_style") as ToonStyle)
	var worn: Variant = _toon.get_meta("accessories", {})
	if worn is Dictionary:
		var same := (worn as Dictionary).duplicate()
		same.erase("teleport")
		little.wear_accessories(same)
	little.visible = false
	return little


# A hand from above. It is always the animators.

func _hand_away(time: float) -> void:
	var reach := _tall + 0.4
	var down := smoothstep(0.0, 0.5, time)
	var tap := absf(sin(clampf((time - 0.55) / 0.6, 0.0, 1.0) * TAU))
	var grab := smoothstep(1.35, 1.6, time)
	var lift := maxf(time - 1.75, 0.0)
	var high := lift * lift * 13.0
	var hover := 2.4 * (1.0 - smoothstep(1.15, 1.35, time)) - tap * 2.3 * (1.0 if time < 1.15 else 0.0)
	_hold_glove(Vector3(sin(lift * 6.0) * 0.5, 0.0, reach + (1.0 - down) * 18.0 + hover + high), 1.0 - grab, time > 0.5 and time < 1.2)
	for index in 2:
		_cue("knock", time > 0.7 + 0.3 * float(index), index)
	var press := tap if time > 0.55 and time < 1.15 else 0.0
	_cue("whip", lift > 0.0)
	if lift > 1.25:
		_hide()
		return
	_stand(_UP * high + Vector3(sin(lift * 6.0) * 0.5, 0.0, 0.0), Basis(Vector3.UP, sin(time * 11.0) * 0.18 * smoothstep(0.0, 0.2, lift)), _shape(1.0 - 0.22 * press + minf(lift, 0.3)))
	_pose("confused" if time < 1.4 else "struggle", time, true)


func _hand_back(time: float) -> void:
	var left := 1.0 - smoothstep(0.0, 0.8, time)
	var open := smoothstep(0.85, 0.95, time)
	var pat := absf(sin(clampf((time - 1.05) / 0.4, 0.0, 1.0) * TAU))
	var leave := maxf(time - 1.5, 0.0)
	_hold_glove(_UP * (_tall + 0.4 + left * 18.0 + open * 1.6 - pat * 1.5 + leave * leave * 130.0), open, time > 0.95)
	_cue("knock", time > 1.15, 1)
	if left > 0.0:
		_stand(_UP * left * 18.0, Basis(Vector3.UP, sin(time * 11.0) * 0.18 * minf(left * 4.0, 1.0)), Vector3.ONE)
		_pose("struggle", time, true)
		return
	if _cue("land", true):
		_ground_puff(8)
	_stand(Vector3.ZERO, Basis.IDENTITY, _shape(1.0 - 0.2 * (pat if time > 1.05 else 0.0)))
	_pose("confused", time - 0.8)


## `open` is 0 with the fingers shut. Pointing, only the first finger is out.
func _hold_glove(at: Vector3, open: float, pointing: bool) -> void:
	_prop.visible = true
	_prop.position = at
	for index in 4:
		var finger := _prop.get_node("Finger%d" % index) as Node3D
		var side := -1.0 if index == 3 else 1.0
		var curl := 0.15 + 0.45 * open
		if pointing and index != 1:
			curl = -1.9
		elif pointing:
			curl = -0.05
		finger.rotation.y = side * -curl if index == 3 else -curl * -1.0


# Everybody dances.

func _disco_away(time: float) -> void:
	_cue("disco", time > 0.1)
	var here := _bounce(time, 0.1) * (1.0 - smoothstep(3.0, 3.2, time))
	var drop := _bounce(time, 0.2)
	var up := smoothstep(2.35, 2.85, time)
	var leave := maxf(time - 2.95, 0.0)
	var ball := _tall + 3.0
	_party_floor(time, here)
	_hang_ball(time, _UP * (ball + (1.0 - drop) * 14.0 + leave * leave * 90.0), smoothstep(0.5, 0.7, time) * (1.0 - smoothstep(2.85, 3.0, time)))
	if up >= 1.0:
		_hide()
		if _cue("tada", true):
			_center = _UP * ball
			_throw("party", 30)
			_throw("", 12)
		return
	# On the beat, eight to the bar, and faster round at the end.
	var beat := absf(sin(time * PI * 2.2))
	var spin := smoothstep(1.55, 2.6, time)
	_stand(_UP * (0.2 + up * (ball - _tall * 0.2)) + Vector3(sin(time * PI * 2.2) * 0.8 * (1.0 - spin), 0.0, 0.0), Basis(_UP, spin * spin * 26.0) * Basis(Vector3.UP, sin(time * PI * 2.2) * 0.16 * (1.0 - spin)), _shape(1.0 - 0.13 * beat * (1.0 - spin) + 0.25 * spin) * (1.0 - 0.85 * up))
	_pose("victory", 0.6 + time, true)


func _disco_back(time: float) -> void:
	_cue("disco_in", time > 0.05)
	var here := _bounce(time, 0.0) * (1.0 - smoothstep(1.55, 1.8, time))
	var ball := _tall + 3.0
	var leave := maxf(time - 1.35, 0.0)
	_party_floor(time, here)
	_hang_ball(time, _UP * (ball + (1.0 - _bounce(time, 0.0)) * 12.0 + leave * leave * 90.0), smoothstep(0.15, 0.3, time) * (1.0 - smoothstep(1.2, 1.35, time)))
	if time < 0.3:
		_hide()
		return
	var down := smoothstep(0.3, 0.95, time)
	var turn := pow(1.0 - down, 2.0) * -18.0
	_stand(_UP * (0.2 * here + (1.0 - down) * (ball - _tall * 0.2)), Basis(_UP, turn), Vector3.ONE * lerpf(0.15, 1.0, down))
	_pose("victory" if time < 1.5 else "confused", time, true)
	if _cue("tada", down >= 1.0):
		_center = _UP * 2.0
		_throw("party", 22)


func _party_floor(time: float, here: float) -> void:
	_prop.visible = here > 0.03
	_prop.scale = Vector3(maxf(here, 0.01), maxf(here, 0.01), 1.0)
	var step := int(time * 4.4)
	var tiles := _prop.get_children()
	for index in tiles.size():
		var paint := (tiles[index] as MeshInstance3D).material_override as StandardMaterial3D
		paint.albedo_color = _CANDY[(index * 7 + index / 4 * 3 + step * 2) % _CANDY.size()]


func _hang_ball(time: float, at: Vector3, lit: float) -> void:
	_more.visible = true
	_more.position = at
	(_more.get_node("Mirror") as Node3D).rotation.z = time * 2.5
	for ray: Node3D in _more.get_node("Rays").get_children():
		ray.visible = lit > 0.02
	var rays := _more.get_node("Rays") as Node3D
	rays.rotation.z = time * -1.6
	rays.scale = Vector3(maxf(lit, 0.01), maxf(lit, 0.01), 1.0)


# The Toon is the ball.

func _pinball_away(time: float) -> void:
	_set_table(time, _bounce(time, 0.0) * (1.0 - smoothstep(2.95, 3.2, time)))
	_cue("pop", time > 0.02)
	var going_at := time - 0.6
	if going_at < 0.0:
		_stand(Vector3.ZERO, Basis.IDENTITY, _shape(1.0 - 0.35 * smoothstep(0.35, 0.6, time)))
		_pose("cringe", time)
		return
	# Quicker with every bumper.
	var from := Vector3.ZERO
	var clock := 0.0
	for index in _SHOTS.size():
		var long := 0.36 - 0.026 * float(index)
		var edge := _BUMPERS[_SHOTS[index]]
		var to := edge - edge.normalized() * 1.25
		if going_at < clock + long:
			var way := (going_at - clock) / long
			_roll_ball(from.lerp(to, way) + _UP * (0.9 + sin(way * PI) * 1.1), time)
			return
		clock += long
		from = to
		_light_bumper(_SHOTS[index], going_at - clock)
		if _cue("ding", true, index):
			_center = to + _UP * 1.2
			_throw("", 6)
	var off := going_at - clock
	var aim := Vector3(0.55, 0.65, 0.52).normalized()
	_cue("whee", true)
	_roll_ball(from + _UP * 0.9 + aim * off * 34.0, time, 1.0 - smoothstep(0.2, 0.75, off) * 0.9)
	_trail(off, 14.0, from + _UP * 0.9 + aim * off * 34.0)
	if off > 0.75:
		_hide()


func _pinball_back(time: float) -> void:
	_set_table(time, _bounce(time, 0.0) * (1.0 - smoothstep(1.5, 1.8, time)))
	var stops: Array[Vector3] = [Vector3(-20.0, -6.0, 5.0), _BUMPERS[1] * 0.68, _BUMPERS[2] * 0.68, _BUMPERS[0] * 0.68, Vector3.ZERO]
	var ends: Array[float] = [0.4, 0.62, 0.82, 1.08]
	var start_at := 0.1
	if time < start_at:
		_hide()
		return
	for index in 4:
		if time < ends[index]:
			var way := (time - start_at) / (ends[index] - start_at)
			_roll_ball(stops[index].lerp(stops[index + 1], way) + _UP * (0.9 + sin(way * PI) * 1.2), time)
			return
		start_at = ends[index]
		if index < 3:
			_light_bumper([1, 2, 0][index], time - ends[index])
			if _cue("ding", true, index * 2):
				_center = stops[index + 1] + _UP * 1.2
				_throw("", 6)
	var since := time - 1.08
	_cue("land", true)
	_stand(Vector3.ZERO, Basis(_UP, 8.0 * exp(-5.0 * since)), _shape(1.0 - 0.4 * exp(-7.0 * since) * cos(since * 18.0)))
	_pose("confused", since)


func _roll_ball(at: Vector3, time: float, size := 1.0) -> void:
	_tumble(at + _UP * 0.3, Basis(_UP, time * 3.0) * Basis(Vector3.RIGHT, time * 19.0), Vector3(1.05, 1.05, 0.62) * size * 0.85)
	_pose("cringe", 0.6)


func _set_table(_time: float, here: float) -> void:
	_prop.visible = here > 0.03
	for index in _BUMPERS.size():
		var bumper := _prop.get_child(index) as Node3D
		bumper.scale = Vector3(1.0, 1.0, maxf(here, 0.01))
		((bumper.get_node("Cap") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = _CANDY[index]


func _light_bumper(index: int, since: float) -> void:
	var glow := exp(-7.0 * since)
	var bumper := _prop.get_child(index) as Node3D
	bumper.scale *= Vector3(1.0 + 0.3 * glow, 1.0 + 0.3 * glow, 1.0 - 0.2 * glow)
	((bumper.get_node("Cap") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = _CANDY[index].lerp(Color.WHITE, glow)


# Pull it back. A little more. A little more.

func _slingshot_away(time: float) -> void:
	var up := _bounce(time, 0.0) * (1.0 - smoothstep(2.7, 2.95, time))
	_cue("pop", time > 0.02)
	_cue("stretch", time > 0.6)
	var pull := smoothstep(0.55, 1.0, time) * 0.6 + smoothstep(1.2, 1.7, time) * 0.4
	var off := time - 1.95
	var twang := exp(-5.0 * off) * cos(off * 30.0) if off > 0.0 else 0.0
	var back := Vector3(0.0, -6.2 * pull, 1.0 * pull)
	var tense := sin(time * 70.0) * 0.07 * smoothstep(1.2, 1.9, time)
	if off < 0.0:
		_stand(back + Vector3(tense, 0.0, 0.0), Basis(Vector3.RIGHT, -0.75 * pull), Vector3(1.0, 1.0 + 0.2 * pull, 1.0 - 0.12 * pull))
		_pose("struggle" if pull > 0.0 else "confused", time, true)
		_string_up(up, back + Vector3(tense, -0.5, _tall * 0.42), Vector3(0.0, -0.05 * pull, 0.0))
		return
	if _cue("boing", true):
		_center = _UP * 2.0
		_puff(14)
	_string_up(up, Vector3(0.0, 1.6 + 1.6 * twang, 3.6), Vector3(0.0, 0.18 * twang, 0.0))
	_cue("whee", true)
	var spot := back + _UP * _tall * 0.45 + Vector3(0.0, 1.0, 0.42).normalized() * off * 44.0
	_tumble(spot, Basis(Vector3.RIGHT, -1.15 - off * 3.0) * Basis(_UP, off * 9.0), Vector3(0.8, 0.8, 1.35) * (1.0 - smoothstep(0.25, 0.9, off) * 0.9))
	_pose("swim", time, true)
	_trail(off, 16.0, spot)
	if off > 0.9:
		_hide()
		if _cue("glint", true):
			_center = spot
			_throw("", 6)


## Caught on the way back in.
func _slingshot_back(time: float) -> void:
	var up := _bounce(time, 0.0) * (1.0 - smoothstep(1.55, 1.8, time))
	var hit := time - 0.45
	if hit < 0.0:
		var left := -hit / 0.45
		_tumble(Vector3(0.0, 1.0 + left * 26.0, _tall * 0.5 + left * 11.0), Basis(Vector3.RIGHT, 1.2 + left * 7.0), Vector3.ONE)
		_pose("swim", time, true)
		_string_up(up, Vector3(0.0, 1.6, 3.6), Vector3.ZERO)
		return
	_cue("boing", true)
	var give := exp(-4.0 * hit) * sin(hit * 13.0)
	var at := Vector3(0.0, -5.0 * give, maxf(1.3 * give, 0.0))
	_stand(at, Basis(Vector3.RIGHT, -0.6 * give), _shape(1.0 - 0.2 * give))
	_pose("struggle" if hit < 0.5 else "confused", hit, hit < 0.5)
	_string_up(up, at + Vector3(0.0, -0.5, _tall * 0.42) if give > 0.02 else Vector3(0.0, 1.6, 3.6), Vector3.ZERO)


func _string_up(up: float, pocket: Vector3, lean: Vector3) -> void:
	_prop.visible = up > 0.03
	var frame := _prop.get_node("Frame") as Node3D
	frame.scale.z = maxf(up, 0.01)
	frame.rotation.x = lean.y
	for side in 2:
		var tip := Vector3(-1.75 if side == 0 else 1.75, 1.6, 3.6 * up)
		_stretch_to(_prop.get_node("Band%d" % side) as Node3D, tip, pocket + Vector3(-0.75 if side == 0 else 0.75, 0.0, 0.0))
	_stretch_to(_prop.get_node("Pocket") as Node3D, pocket + Vector3(-0.8, 0.0, 0.0), pocket + Vector3(0.8, 0.0, 0.0))


# What they are made of.

static func _paper_plane(color: Color) -> Node3D:
	var plane := Node3D.new()
	var nose := Vector3(0.0, 2.3, 0.1)
	var keel := Vector3(0.0, -1.5, -0.85)
	var spine := Vector3(0.0, -1.5, 0.12)
	for side: float in [-1.0, 1.0]:
		_sheet(plane, [nose, Vector3(side * 1.75, -1.5, 0.45), Vector3(side * 0.16, -1.5, 0.16)], color.lerp(Color.WHITE, 0.55 if side < 0.0 else 0.72))
		_sheet(plane, [nose, Vector3(side * 0.16, -1.5, 0.16), keel], color.lerp(Color.WHITE, 0.3))
	_sheet(plane, [nose, spine, keel], color.lerp(Color.WHITE, 0.2))
	return plane


static func _sheet(host: Node3D, corners: Array[Vector3], color: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector3 in corners:
		tool.add_vertex(corner)
	var card := MeshInstance3D.new()
	card.mesh = tool.commit()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = color
	card.material_override = paint
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(card)


static func _firework() -> Node3D:
	var rocket := Node3D.new()
	_tube(rocket, 0.8, 0.8, 3.4, _UP * 2.5, _RED)
	for band in 3:
		_tube(rocket, 0.82, 0.82, 0.35, _UP * (1.3 + 1.15 * float(band)), _WHITE if band != 1 else _GOLD)
	_tube(rocket, 1.0, 0.02, 1.5, _UP * 4.95, Color(0.25, 0.5, 0.95))
	_part(rocket, _sphere(0.2), _UP * 5.75, _GOLD)
	_tube(rocket, 0.12, 0.12, 3.4, Vector3(0.0, 0.95, 1.6), _WOOD)
	for index in 3:
		var turn := TAU * float(index) / 3.0 + 0.5
		var fin := _block(rocket, Vector3(0.9, 0.12, 1.1), Vector3(cos(turn), sin(turn), 0.0) * 1.05 + _UP * 1.2, Color(0.25, 0.5, 0.95))
		fin.rotation.z = turn
	var cord := Node3D.new()
	cord.name = "Fuse"
	cord.position = Vector3(0.95, -0.2, 0.1)
	rocket.add_child(cord)
	_tube(cord, 0.06, 0.06, 1.4, _UP * 0.7, _WHITE)
	var spark := cutout("space", 2)
	spark.name = "Spark"
	rocket.add_child(spark)
	var flame := Node3D.new()
	flame.name = "Flame"
	flame.position.z = 0.8
	rocket.add_child(flame)
	_glow(_tube(flame, 0.05, 0.7, 2.2, _UP * -1.1, Color(1.0, 0.6, 0.15)))
	_glow(_tube(flame, 0.03, 0.4, 1.4, _UP * -0.7, Color(1.0, 0.95, 0.5)))
	return rocket


static func _glow(part: MeshInstance3D) -> MeshInstance3D:
	(part.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return part


static func _parasol() -> Node3D:
	var shade := Node3D.new()
	# Eight gores, red and white.
	for index in 8:
		var from := TAU * float(index) / 8.0
		var to := TAU * float(index + 1) / 8.0
		for ring in 3:
			var low := [2.5, 2.05, 1.2, 0.0]
			var high := [2.0, 2.65, 3.1, 3.3]
			var a := Vector3(cos(from) * low[ring], sin(from) * low[ring], high[ring])
			var b := Vector3(cos(to) * low[ring], sin(to) * low[ring], high[ring])
			var c := Vector3(cos(to) * low[ring + 1], sin(to) * low[ring + 1], high[ring + 1])
			var d := Vector3(cos(from) * low[ring + 1], sin(from) * low[ring + 1], high[ring + 1])
			var tint := (_RED if index % 2 == 0 else _WHITE).darkened(0.06 * float(2 - ring))
			_sheet(shade, [a, b, c], tint)
			_sheet(shade, [a, c, d], tint)
	_tube(shade, 0.07, 0.07, 3.6, _UP * 1.6, _WOOD)
	_part(shade, _sphere(0.18), _UP * 3.45, _GOLD)
	return shade


static func _big_frog() -> Node3D:
	# It looks along +Y.
	var frog := Node3D.new()
	var skin := Color(0.4, 0.78, 0.32)
	var belly := _part(frog, _sphere(1.0), Vector3(0.0, 0.0, 1.0), skin)
	belly.scale = Vector3(1.75, 1.05, 1.6)
	var front := _part(frog, _sphere(1.0), Vector3(0.0, 0.35, 0.92), Color(0.93, 0.96, 0.66))
	front.scale = Vector3(1.4, 0.9, 1.35)
	var inside := _part(frog, _sphere(1.0), Vector3(0.0, 0.35, 1.62), Color(0.62, 0.12, 0.22))
	inside.scale = Vector3(1.45, 0.24, 1.3)
	for side: float in [-1.0, 1.0]:
		var thigh := _part(frog, _sphere(0.8), Vector3(side * 1.6, -0.5, 0.65), skin.darkened(0.1))
		thigh.scale = Vector3(0.75, 0.85, 1.25)
		for toe in 3:
			_part(frog, _sphere(0.26), Vector3(side * (1.2 + 0.36 * float(toe)), 1.1 - 0.12 * float(toe), 0.16), skin.lightened(0.12))
		var arm := _tube(frog, 0.24, 0.3, 1.1, Vector3(side * 1.15, 0.85, 0.55), skin.darkened(0.05))
		arm.rotate_object_local(Vector3.FORWARD, side * 0.2)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, -0.9, 1.7)
	frog.add_child(head)
	var top := _part(head, _sphere(1.0), Vector3(0.0, 1.15, 0.25), skin)
	top.scale = Vector3(1.8, 0.72, 1.5)
	for side: float in [-1.0, 1.0]:
		_part(head, _sphere(0.6), Vector3(side * 0.95, 1.05, 0.95), skin)
		_part(head, _sphere(0.5), Vector3(side * 0.97, 1.32, 1.08), Color.WHITE)
		_part(head, _sphere(0.26), Vector3(side * 0.95, 1.67, 1.12), Color(0.08, 0.08, 0.14))
		_part(head, _sphere(0.08), Vector3(side * 0.25, 2.58, 0.42), skin.darkened(0.4))
	var tongue := Node3D.new()
	tongue.name = "Tongue"
	frog.add_child(tongue)
	_tube(tongue, 0.24, 0.3, 1.0, _UP * 0.5, Color(1.0, 0.45, 0.6))
	return frog


static func _frying_pan() -> Node3D:
	var pan := Node3D.new()
	var iron := Color(0.27, 0.29, 0.36)
	_tube(pan, 2.7, 2.9, 0.16, _UP * 0.08, iron)
	for index in 26:
		var turn := TAU * float(index) / 26.0
		var wall := _block(pan, Vector3(0.14, 0.76, 0.6), Vector3(cos(turn), sin(turn), 0.0) * 2.95 + _UP * 0.34, iron.lightened(0.1))
		wall.rotation = Vector3.ZERO
		wall.transform.basis = Basis(_UP, turn) * Basis(Vector3.RIGHT, PI * 0.5)
	var butter := _tube(pan, 1.5, 1.4, 0.06, Vector3(0.4, -0.3, 0.2), Color(1.0, 0.88, 0.42))
	butter.scale = Vector3(1.2, 1.0, 1.0)
	var handle := _block(pan, Vector3(4.6, 0.62, 0.34), Vector3(-5.2, 0.0, 0.55), Color(0.86, 0.3, 0.24))
	handle.scale = Vector3.ONE
	_part(pan, _sphere(0.36), Vector3(-7.5, 0.0, 0.55), Color(0.86, 0.3, 0.24))
	return pan


static func _pencil() -> Node3D:
	# Eight long, with the rubber at the foot of it.
	var pencil := Node3D.new()
	_tube(pencil, 0.5, 0.55, 0.8, _UP * 0.4, Color(1.0, 0.56, 0.66))
	_tube(pencil, 0.58, 0.58, 0.6, _UP * 1.05, Color(0.76, 0.8, 0.86))
	for ridge in 2:
		_tube(pencil, 0.62, 0.62, 0.1, _UP * (0.95 + 0.22 * float(ridge)), Color(0.6, 0.66, 0.74))
	var wood := CylinderMesh.new()
	wood.radial_segments = 6
	wood.bottom_radius = 0.56
	wood.top_radius = 0.56
	wood.height = 5.2
	_part(pencil, wood, _UP * 3.95, Color(1.0, 0.78, 0.2))
	_tube(pencil, 0.55, 0.16, 1.05, _UP * 7.05, Color(0.98, 0.84, 0.62))
	_tube(pencil, 0.17, 0.02, 0.45, _UP * 7.78, Color(0.2, 0.2, 0.26))
	return pencil


static func _glove() -> Node3D:
	# The fingertips meet at its middle, and the arm goes up.
	var hand := Node3D.new()
	var palm := _part(hand, _sphere(1.0), _UP * 2.9, _WHITE)
	palm.scale = Vector3(1.6, 1.35, 1.05)
	for index in 4:
		var finger := Node3D.new()
		finger.name = "Finger%d" % index
		var thumb := index == 3
		finger.position = Vector3(-1.15, 0.0, 2.5) if thumb else Vector3(1.0, (float(index) - 1.0) * 0.72, 2.3)
		hand.add_child(finger)
		var lean := 0.42 if thumb else -0.36
		var bone := Node3D.new()
		bone.rotation.y = -lean
		finger.add_child(bone)
		_tube(bone, 0.36, 0.42, 1.5, _UP * -0.8, _WHITE)
		_part(bone, _sphere(0.4), _UP * -1.6, _WHITE)
		_part(bone, _sphere(0.43), Vector3.ZERO, _WHITE)
	for line in 3:
		var seam := _part(hand, _sphere(0.09), Vector3((float(line) - 1.0) * 0.5, -1.02, 3.05), Color(0.2, 0.2, 0.28))
		seam.scale = Vector3(1.0, 5.0, 1.0)
	var cuff := TorusMesh.new()
	cuff.inner_radius = 0.7
	cuff.outer_radius = 1.45
	_part(hand, cuff, _UP * 4.45, _WHITE)
	_tube(hand, 0.95, 1.05, 24.0, _UP * 16.6, Color(0.3, 0.52, 0.95))
	return hand


static func _dance_floor() -> Node3D:
	var floor := Node3D.new()
	for index in 16:
		var spot := Vector3((float(index % 4) - 1.5) * 1.75, (float(index / 4) - 1.5) * 1.75, 0.1)
		_glow(_block(floor, Vector3(1.62, 1.62, 0.16), spot, _CANDY[index % 5]))
	return floor


static func _disco_ball() -> Node3D:
	var hung := Node3D.new()
	_tube(hung, 0.04, 0.04, 24.0, _UP * 13.0, Color(0.7, 0.74, 0.8))
	var ball := Node3D.new()
	ball.name = "Mirror"
	hung.add_child(ball)
	_part(ball, _sphere(1.12), Vector3.ZERO, Color(0.5, 0.55, 0.68))
	for ring in 7:
		var up := -1.2 + 0.4 * float(ring)
		var count := int(round(cos(up) * 14.0))
		for index in count:
			var turn := TAU * float(index) / float(count)
			var out := Vector3(cos(turn) * cos(up), sin(turn) * cos(up), sin(up))
			var bit := _block(ball, Vector3(0.36, 0.36, 0.06), out * 1.13, [Color(0.95, 0.98, 1.0), Color(0.72, 0.82, 0.95), Color(0.86, 0.78, 1.0)][(index * 2 + ring) % 3] as Color)
			_glow(bit)
			bit.transform.basis = _heading_along(out) * Basis(Vector3.RIGHT, PI * 0.5)
	var rays := Node3D.new()
	rays.name = "Rays"
	hung.add_child(rays)
	for index in 5:
		var turn := TAU * float(index) / 5.0
		var ray := Node3D.new()
		rays.add_child(ray)
		var beam := _glow(_tube(ray, 0.95, 0.08, 7.4, Vector3.ZERO, _CANDY[index] * Color(1.0, 1.0, 1.0, 0.34)))
		(beam.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var way := Vector3(cos(turn) * 0.62, sin(turn) * 0.62, -1.0).normalized()
		ray.transform = Transform3D(_heading_along(way * -1.0), way * 3.9)
	return hung


static func _pin_table() -> Node3D:
	var table := Node3D.new()
	for index in _BUMPERS.size():
		var bumper := Node3D.new()
		bumper.position = _BUMPERS[index]
		table.add_child(bumper)
		_tube(bumper, 0.95, 0.8, 1.5, _UP * 0.75, _WHITE)
		_tube(bumper, 1.15, 1.15, 0.24, _UP * 0.7, _RED)
		var cap := _part(bumper, _sphere(1.0), _UP * 1.6, _CANDY[index])
		cap.name = "Cap"
		cap.scale = Vector3(1.35, 0.55, 1.35)
		_glow(cap)
		var star := cutout("space", 2)
		star.position = _UP * 2.0
		star.scale = Vector3.ONE * 1.1
		bumper.add_child(star)
	return table


static func _slingshot() -> Node3D:
	var sling := Node3D.new()
	var frame := Node3D.new()
	frame.name = "Frame"
	sling.add_child(frame)
	_tube(frame, 0.4, 0.34, 1.9, Vector3(0.0, 1.6, 0.95), _WOOD)
	_part(frame, _sphere(0.44), Vector3(0.0, 1.6, 1.85), _WOOD)
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		frame.add_child(arm)
		_tube(arm, 0.34, 0.27, 1.0, _UP * 0.5, _WOOD)
		_stretch_to(arm, Vector3(0.0, 1.6, 1.8), Vector3(side * 1.75, 1.6, 3.4))
		_part(frame, _sphere(0.34), Vector3(side * 1.75, 1.6, 3.6), _WOOD.lightened(0.15))
	for index in 2:
		var band := Node3D.new()
		band.name = "Band%d" % index
		sling.add_child(band)
		_tube(band, 0.13, 0.13, 1.0, _UP * 0.5, _RED)
	var pocket := Node3D.new()
	pocket.name = "Pocket"
	sling.add_child(pocket)
	_tube(pocket, 0.34, 0.34, 1.0, _UP * 0.5, Color(0.5, 0.3, 0.2))
	return sling


## The picture of each one in the catalog and the wardrobe. It has Z up.
static func sample(look: String) -> Node3D:
	var shown := Node3D.new()
	match look:
		"paper":
			var plane := _paper_plane(Color(0.3, 0.62, 1.0))
			plane.transform.basis = _nose(Vector3(0.8, -0.5, 0.45).normalized(), -0.5)
			shown.add_child(plane)
		"rocket":
			var rocket := _firework()
			rocket.rotation.y = 0.5
			shown.add_child(rocket)
		"frog":
			var frog := _big_frog()
			frog.rotation.z = PI + 0.5
			(frog.get_node("Head") as Node3D).rotation.x = 0.5
			_stretch_to(frog.get_node("Tongue") as Node3D, Vector3(0.0, 1.0, 1.8), Vector3(0.6, 3.6, 2.6))
			shown.add_child(frog)
		"pan":
			var pan := _frying_pan()
			pan.rotation.z = 0.7
			shown.add_child(pan)
		"pencil":
			var pencil := _pencil()
			pencil.rotation.y = PI + 0.6
			shown.add_child(pencil)
		"copies":
			var colors: Array[Color] = [Color(0.95, 0.45, 0.4), Color(0.35, 0.7, 1.0), Color(1.0, 0.8, 0.28), Color(0.5, 0.85, 0.4)]
			for index in 4:
				var doll := Node3D.new()
				doll.position = Vector3((float(index) - 1.5) * 1.5, -0.4 * float(index % 2), 0.0)
				shown.add_child(doll)
				_tube(doll, 0.62, 0.34, 1.3, _UP * 0.75, colors[index])
				_part(doll, _sphere(0.62), _UP * 1.95, colors[index].lightened(0.2))
				for side: float in [-1.0, 1.0]:
					_part(doll, _sphere(0.3), Vector3(side * 0.5, 0.0, 2.5), colors[index].lightened(0.2))
					_part(doll, _sphere(0.17), Vector3(side * 0.2, -0.52, 2.05), Color.WHITE)
					_part(doll, _sphere(0.08), Vector3(side * 0.19, -0.67, 2.05), Color(0.08, 0.08, 0.14))
		"hand":
			var hand := _glove()
			hand.get_child(hand.get_child_count() - 1).free()
			_tube(hand, 0.95, 1.05, 1.6, _UP * 5.4, Color(0.3, 0.52, 0.95))
			shown.add_child(hand)
		"disco":
			var ball := _disco_ball()
			ball.get_child(0).free()
			ball.position.z = 5.6
			shown.add_child(ball)
			shown.add_child(_dance_floor())
		"pinball":
			shown.add_child(_pin_table())
		"slingshot":
			var sling := _slingshot()
			var pocket := Vector3(0.0, -1.2, 2.5)
			for side in 2:
				_stretch_to(sling.get_node("Band%d" % side) as Node3D, Vector3(-1.75 if side == 0 else 1.75, 1.6, 3.6), pocket + Vector3(-0.75 if side == 0 else 0.75, 0.0, 0.0))
			_stretch_to(sling.get_node("Pocket") as Node3D, pocket - Vector3(0.8, 0.0, 0.0), pocket + Vector3(0.8, 0.0, 0.0))
			sling.rotation.z = 0.45
			shown.add_child(sling)
	return shown
