extends "res://scenes/parties/party_activity.gd"

## Party catch. The stage is 36 by 36 and the round lasts 80 seconds.
## Fruit and anvils use the three-phase party schedule. Each fruit is one
## jellybean, and a party stops paying after CatchMaxTotalReward.
## Everyone in the round sees the same things fall. The first toon to reach one
## gets it, and more fruit falls for a bigger group. Anyone can run in late.

const _KINDS: PackedStringArray = ["apple", "orange", "pear", "coconut", "watermelon", "pineapple"]
const _SCALE := {"apple": 1.0, "orange": 1.0, "pear": 0.7, "coconut": 1.0, "watermelon": 0.85, "pineapple": 0.65, "anvil": 1.3}
const _HALF := 18.0
const _SPEED := 16.0
const _LENGTH := 80.0
const _CAP := 1000
const _TOP := 30.0
const _PERIOD := 3.74
const _FALL := 3.4
const _STUN := 1.6

var _spot := Vector2.ZERO
var _time := -1.0
var _round := 0
var _got: Dictionary = {}
var _drops: Array[Dictionary] = []
var _next := 0
var _caught := 0
var _fruits := 0
var _winter := false
var _down := 0.0


func begin() -> void:
	_winter = act_id == 12
	var word := "presents" if _winter else "fruit"
	show_title("Present Catch" if _winter else "Party Catch", "Catch all the %s you can. Watch out for anvils!\nEsc leaves." % word)
	_spot = Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 8.0))
	stand(origin + Vector3(_spot.x, 0.2, _spot.y), 180.0)
	tell("join")


func leave_early() -> void:
	_pay_out()


func aim(camera: Camera3D) -> void:
	var lean := Vector3(_spot.x * 0.35, 0.0, _spot.y * 0.25)
	camera.global_position = origin + Vector3(0.0, 27.0, 33.0) + lean
	camera.look_at(origin + Vector3(0.0, 3.0, 0.0) + lean, Vector3.UP)


func _process(delta: float) -> void:
	if over or body == null:
		return
	if wants_out(delta):
		_pay_out()
		return
	_walk(delta)
	if gone_quiet(delta):
		show_score("Getting ready...")
		return
	var here := state()
	match String(here["phase"]):
		"wait":
			show_score(waiting_line())
			show_clock(_LENGTH)
		"play":
			if _round == 0:
				_open_round(here)
			_time = ToonNet.now() - float(here["start"])
			_spawn()
			_fall_all()
			var word := "Presents" if _winter else "Fruit"
			if (here["who"] as Dictionary).size() > 1:
				var total := 0
				for peer in _got:
					total += int(_got[peer])
				show_score("%s: %d     Everyone: %d" % [word, _caught, total])
			else:
				show_score("%s: %d" % [word, _caught])
			show_clock(_LENGTH - _time)
		"over":
			_pay_out()


func _open_round(here: Dictionary) -> void:
	_round = int(here["seed"])
	_schedule(_round, int(here.get("heads", 1)))
	# Whatever came down before this toon ran in is already gone.
	var taken: Dictionary = here.get("taken", {})
	var now := ToonNet.now() - float(here["start"])
	for index in _drops.size():
		if taken.has(index):
			_drops[index]["done"] = true
			_got[taken[index]] = int(_got.get(taken[index], 0)) + 1
		elif float(_drops[index]["at"]) + _FALL < now:
			_drops[index]["done"] = true


func on_heard(kind: String, data: Dictionary) -> void:
	if kind != "took":
		super.on_heard(kind, data)
		return
	var peer := int(data["peer"])
	var index := int(data["drop"])
	_got[peer] = int(_got.get(peer, 0)) + 1
	if index >= 0 and index < _drops.size() and not bool(_drops[index]["done"]):
		_remove(_drops[index])
	if peer == ToonNet.peer_id():
		_caught += 1
		sound("SZ_DD_treasure")


func _walk(delta: float) -> void:
	if _down > 0.0:
		_down -= delta
		var span := actor.action_length("slip-forward")
		var into := (1.0 - clampf(_down / _STUN, 0.0, 1.0)) * span
		actor.pose_action("slip-forward", into)
		pace(0.0, false, delta, "slip-forward")
		if _down <= 0.0:
			actor.release_pose()
		return
	var move := stick().limit_length(1.0)
	var moving := move.length() > 0.1
	if moving:
		_spot += Vector2(move.x, -move.y) * _SPEED * delta
		_spot = _spot.clamp(Vector2(-_HALF, -_HALF), Vector2(_HALF, _HALF))
		var want := heading_of(Vector3(move.x, 0.0, -move.y))
		heading = rad_to_deg(lerp_angle(deg_to_rad(heading), deg_to_rad(want), 1.0 - exp(-14.0 * delta)))
	stand(origin + Vector3(_spot.x, 0.2, _spot.y), heading)
	pace(9.0 if moving else 0.0, false, delta)


func _spawn() -> void:
	while _next < _drops.size() and float(_drops[_next]["at"]) <= _time:
		var drop: Dictionary = _drops[_next]
		_next += 1
		if bool(drop["done"]):
			continue
		var kind := String(drop["kind"])
		var node := Node3D.new()
		add_child(node)
		var model := prop("res://assets/minigames/%s.glb" % kind) if kind != "present" else null
		if kind == "present":
			model = _present(_next)
		if model == null:
			model = bean(Color(1.0, 0.5, 0.2), 1.0)
		model.scale *= float(_SCALE.get(kind, 1.0))
		node.add_child(model)
		var shade := shadow(4.0)
		add_child(shade)
		shade.position = Vector3(float(drop["x"]), 0.12, float(drop["z"]))
		drop["node"] = node
		drop["shade"] = shade
		if kind == "anvil":
			sound("AA_sound_whistle", 0.25)


## A wrapped box with a ribbon each way.
func _present(index: int) -> Node3D:
	var root := Node3D.new()
	var parts := [
		[Vector3(1.7, 1.5, 1.7), _BEAN_COLORS[index % _BEAN_COLORS.size()]],
		[Vector3(0.4, 1.56, 1.76), Color(1, 1, 0.85)],
		[Vector3(1.76, 1.56, 0.4), Color(1, 1, 0.85)],
	]
	for part in parts:
		var side := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		side.mesh = box
		side.material_override = _paint(part[1])
		root.add_child(side)
	return root


func _fall_all() -> void:
	for index in _drops.size():
		var drop := _drops[index]
		if bool(drop["done"]) or drop["node"] == null:
			continue
		var age := (_time - float(drop["at"])) / _FALL
		if age >= 1.0:
			_remove(drop)
			if String(drop["kind"]) == "anvil":
				sound("AA_drop_anvil_miss", 0.45)
			continue
		var height := _TOP * (1.0 - age * age)
		var node := drop["node"] as Node3D
		node.position = Vector3(float(drop["x"]), height, float(drop["z"]))
		if String(drop["kind"]) != "anvil":
			node.rotation.y = _time * 1.5 + float(drop["x"])
		(drop["shade"] as Node3D).scale = Vector3.ONE * lerpf(0.25, 1.0, age)
		if _down > 0.0 or height > 4.2:
			continue
		var gap := Vector2(float(drop["x"]), float(drop["z"])).distance_to(_spot)
		if gap > (1.9 if String(drop["kind"]) == "anvil" else 2.6):
			continue
		_remove(drop)
		if String(drop["kind"]) == "anvil":
			_down = _STUN
			(load("res://scenes/achievements/achievements.gd") as GDScript).call("note", "anvil")
			sound("target_impact_only")
		else:
			# The party board says whose it was.
			if not drop.has("asked"):
				drop["asked"] = true
				tell("take", {"drop": index})


## The same number gives everyone the same fruit in the same places.
func _schedule(number: int, heads: int) -> void:
	var roll := RandomNumberGenerator.new()
	roll.seed = number
	var crowd := 1.0 + 0.6 * float(clampi(heads, 1, 8) - 1)
	var when := 0.0
	var index := 0
	var last := Vector2.ZERO
	while true:
		var delay := _PERIOD
		if when < 6.0:
			delay *= 0.7
		elif when >= 60.0:
			delay *= 1.0 / 3.0
		delay /= crowd
		when += delay
		if when >= _LENGTH:
			break
		var fruit := index % 4 != 3
		var kind := "anvil"
		if fruit:
			kind = "present" if _winter else _KINDS[roll.randi() % _KINDS.size()]
			_fruits += 1
		# Always somewhere the toon can still run to in time.
		var reach := _SPEED * minf(delay, _FALL) * 0.85
		var at := last + Vector2.from_angle(roll.randf() * TAU) * roll.randf_range(4.0, maxf(reach, 6.0))
		if heads > 1:
			at = Vector2(roll.randf_range(-_HALF, _HALF), roll.randf_range(-_HALF, _HALF))
		at = at.clamp(Vector2(-_HALF, -_HALF), Vector2(_HALF, _HALF))
		if fruit:
			last = at
		_drops.append({"at": when, "kind": kind, "x": at.x, "z": at.y, "done": false, "node": null, "shade": null})
		index += 1


func _remove(drop: Dictionary) -> void:
	drop["done"] = true
	for part in ["node", "shade"]:
		if drop[part] != null:
			(drop[part] as Node).queue_free()


func _pay_out() -> void:
	var beans := mini(_caught, maxi(_CAP - int(book.get("catch", 0)), 0))
	book["catch"] = int(book.get("catch", 0)) + beans
	stand(origin + Vector3(_spot.x * 0.5, 0.2, 31.0), 180.0)
	if _round == 0:
		done(0, "")
		return
	var word := "PERFECT GAME!" if _fruits > 0 and _caught >= _fruits else "Good Game!"
	done(beans, "%s\n%s caught: %d\n" % [word, "Presents" if _winter else "Fruit", _caught] + "Jellybeans earned: %d")
