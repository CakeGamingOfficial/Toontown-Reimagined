extends "res://scenes/parties/party_activity.gd"

## Jellybean trampoline. Hold Control at the bottom of a bounce to go higher.
## Twelve beans sit from 20 to 90 feet up. The top one adds 10 more.
## The round lasts TrampolineDuration, 60 seconds. One toon bounces at a time,
## and the party remembers who went highest.

const _SURFACE := 3.6
const _SPRING := 400.0
const _DAMP := 2.5
const _GRAVITY := -32.0
const _JUMP := 430.0
const _FIRST := 500.0
const _BEANS := 12
const _BONUS := 10
const _LENGTH := 60.0

var _height := _SURFACE
var _vel := 0.0
var _jumped := false
var _peak := 0.0
var _top := 0.0
var _left := _LENGTH
var _beans: Array[Node3D] = []
var _heights: Array[float] = []
var _count := 0
var _big := false
var _was_down := false
var _look := 0.0
var _mine := false
var _asked := 0.0


func begin() -> void:
	tell("claim")


func holds_camera() -> bool:
	return _mine and not over


func on_heard(kind: String, _data: Dictionary) -> void:
	if kind == "busy":
		done(0, "Somebody is bouncing right now. Wait for your turn!")
	elif kind == "yours" and not _mine:
		_mine = true
		_hop_on()


func _hop_on() -> void:
	show_title("Jellybean Trampoline", "Hold Control or Space as you land to bounce higher.\nLeft and right turn you. Esc hops off.")
	for index in _BEANS:
		var height := 20.0 + (90.0 - 20.0) / float(_BEANS - 1) * float(index)
		var last := index == _BEANS - 1
		var node := bean(_BEAN_COLORS[index % _BEAN_COLORS.size()], 2.6 if last else 1.2)
		add_child(node)
		node.position = Vector3(0.0, height + 2.0, 0.0)
		_heights.append(height)
		_beans.append(node)
	stand(origin + Vector3(0.0, _SURFACE, 0.0), 180.0)


func leave_early() -> void:
	_pay_out()


func aim(camera: Camera3D) -> void:
	_look = lerpf(_look, _height, 0.25)
	camera.global_position = origin + Vector3(0.0, _look + 8.0, 27.0)
	camera.look_at(origin + Vector3(0.0, _look + 5.0, 0.0), Vector3.UP)


func _process(delta: float) -> void:
	if over or body == null:
		return
	if not _mine:
		_asked += delta
		if _asked > 6.0:
			done(0, "Nobody answered. Please try again in a moment.")
		return
	_left -= delta
	if pressing() and _height <= _SURFACE + 0.4:
		_jumped = true
	heading -= stick().x * 160.0 * delta
	var remain := minf(delta, 0.1)
	while remain > 0.0:
		var step := minf(remain, 0.002)
		_step(step)
		remain -= step
	stand(origin + Vector3(0.0, _height, 0.0), heading)
	pace(0.0, _height > _SURFACE + 0.8, delta)
	var down := _height < _SURFACE - 0.3
	if down and not _was_down and _vel < -8.0:
		sound("target_trampoline_2", 0.6)
	_was_down = down
	_collect(delta)
	var line := "%d feet high     Beans: %d" % [int(maxf(_height - _SURFACE, 0.0)), _count]
	var best := int(state().get("best", 0))
	if best > 0:
		line += "     Record: %d by %s" % [best, String(state().get("name", ""))]
	show_score(line)
	show_clock(_left)
	if _left <= 0.0 or wants_out(delta):
		_pay_out()


func _step(step: float) -> void:
	var accel := _GRAVITY
	if _height < _SURFACE:
		accel = _GRAVITY + _SPRING * (_SURFACE - _height) - _DAMP * _vel
		if _jumped:
			accel += _JUMP
			if _peak < _SURFACE + 1.5:
				accel += _FIRST
	else:
		_jumped = false
	var before := _vel
	_vel += accel * step
	if before > 0.0 and _vel <= 0.0:
		_peak = _height
	_height += _vel * step
	_top = maxf(_top, _height)
	if _height < 0.2:
		_height = 0.2
		_vel = absf(_vel) * 0.2


func _collect(delta: float) -> void:
	for index in _BEANS:
		if _beans[index] == null:
			continue
		_beans[index].rotate_y(delta * 2.0)
		if _height < _heights[index]:
			continue
		_beans[index].queue_free()
		_beans[index] = null
		_count += 1
		if index == _BEANS - 1:
			_big = true
			sound("ring_perfect")
		else:
			sound("SZ_DD_treasure")


func _pay_out() -> void:
	var feet := int(maxf(_top - _SURFACE, 0.0))
	var record := feet > int(state().get("best", 0)) and int(state().get("best", 0)) > 0
	tell("height", {"feet": feet})
	stand(origin + Vector3(0.0, 0.2, 10.5), 180.0)
	var beans := _count + (_BONUS if _big else 0)
	if beans == 0:
		done(0, "Highest bounce: %d feet\nNo jellybeans this time." % int(maxf(_top - _SURFACE, 0.0)))
		return
	var line := "Highest bounce: %d feet\n" % feet
	if record:
		line += "A new party record!\n"
	if _big:
		line += "You got the Big Bean!\n"
	done(beans, line + "Jellybeans earned: %d")
