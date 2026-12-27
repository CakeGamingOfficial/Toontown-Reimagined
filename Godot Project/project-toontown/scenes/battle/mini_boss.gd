extends RefCounted

## The special move of each facility's boss. The server runs the rules on the
## fight's own Cog rows, so everyone sees the same numbers. The Mint Supervisor, the
## Factory Foreman and the Office Clerk have one so far.
##
## Savings: he puts up a shield of coins, and hits use up the coins before his
## health. After two rounds he spends what is left to heal every Cog in his row, one
## health for each coin. Then he rests for a round. While he is lured he does not
## start a shield and does not spend one.
##
## Overtime: each round the Foreman puts a clock on one of his Cogs, and its attack that
## round does half as much again. Beating, luring or freezing that Cog wastes the order,
## and so does beating the Foreman. While he is lured he gives no order.
##
## Denied: at the end of each round the Clerk stamps one Gag track, and nobody can use it
## next round. He only stamps a track someone has Gags for, never Toon-Up, never the same
## one twice in a row, and never the last attacking track a Toon has. Luring or freezing
## him during a round makes him miss that stamp.

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
## The coins, as a share of his full health, for one to four Toons.
const SHARES: Array[float] = [0.4, 0.6, 0.8, 1.0]
const ROUNDS := 2
const REST := 1
const SECONDS := 4.0
## When the coins leave him, and when they reach the others.
const SPENT_AT := 1.3
const HEALED_AT := 2.1
const GOLD := Color(1.0, 0.78, 0.12)
const CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
const OVERTIME := 1.5
const ALARM := Color(1.0, 0.36, 0.2)
const POINTING := 2.4
const _ORDERS: PackedStringArray = ["You're working overtime!", "Nobody clocks out until these Toons are gone!", "I need this done by five o'clock!", "Skip your break and get to work!"]
const DENY_SECONDS := 4.2
const STAMPED_AT := 2.0
const RED := Color(0.86, 0.1, 0.1)
## fight["denied"] is a track, or one of these.
const NO_STAMP := -1
const MISSED := -2
## Sound, Throw, Squirt and Drop. Lure does no damage, and Trap does nothing on its own.
const _ATTACKING: Array[int] = [3, 4, 5, 6]
const _DENIALS: PackedStringArray = ["Your request has been denied!", "Denied! You forgot to sign page 47.", "Rejected! Please file that again next week.", "I'm afraid that isn't office policy."]
const _RING := 9
const _RINGS := 2
const _START_LINES: PackedStringArray = ["A penny saved is a penny earned.", "I'm putting this away for a rainy day.", "My savings will cover this."]
const _LAST_LINES: PackedStringArray = ["Time to cash in my savings.", "I'm about to make a big withdrawal."]
const _SPEND_LINE := "Consider this a bonus, boys!"


static func is_saver(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.SUPERVISOR


static func is_foreman(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.FOREMAN


static func is_clerk(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.CLERK


static func _clerk(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_clerk(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


## The track nobody can use this round, or a negative number.
static func denied(fight: Dictionary) -> int:
	return NO_STAMP if _clerk(fight).is_empty() else int(fight.get("denied", NO_STAMP))


static func _holds(bag: Array, track: int) -> bool:
	if track >= bag.size() or not (bag[track] is Array):
		return false
	for count: Variant in bag[track]:
		if int(count) > 0:
			return true
	return false


## A bag is what one Toon has left, by track and then level.
static func deniable(bags: Array, last: int) -> Array[int]:
	var open: Array[int] = []
	for track: int in range(1, ToonLoadout.TRACK_COUNT):
		if track == last:
			continue
		var carried := false
		var stuck := false
		for bag: Array in bags:
			if not _holds(bag, track):
				continue
			carried = true
			if _ATTACKING.has(track) and not _ATTACKING.any(func(other: int) -> bool: return other != track and _holds(bag, other)):
				stuck = true
		if carried and not stuck:
			open.append(track)
	return open


static func _stamp(fight: Dictionary, beats: Array, bags: Array) -> void:
	var last := int(fight.get("denied", NO_STAMP))
	fight.erase("denied")
	var clerk := _clerk(fight)
	if clerk.is_empty():
		return
	if bool(clerk.get("lured", false)) or bool(clerk.get("distracted", false)):
		fight["denied"] = MISSED
		return
	var open := deniable(bags, last)
	if open.is_empty():
		return
	var track := open[randi() % open.size()]
	fight["denied"] = track
	beats.append({
		"text": "The %s denied %s." % [String(clerk.get("name", "Office Clerk")), ToonLoadout.TRACK_NAMES[track]],
		"banner": "%s is denied next round!" % ToonLoadout.TRACK_NAMES[track],
		"kind": "denied",
		"cog": int(clerk.get("id", 0)),
		"toon": 0,
		"hit": true,
		"damage": 0,
		"denied": track,
		"said": _DENIALS[randi() % _DENIALS.size()],
	})


static func _foreman(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_foreman(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


## He never picks the same Cog twice in a row unless it is the only one left. A Cog
## that could not attack anyway is not worth ordering about.
static func _give_order(fight: Dictionary) -> void:
	for cog: Dictionary in fight.get("cogs", []):
		cog.erase("overtime")
	var foreman := _foreman(fight)
	if foreman.is_empty() or bool(foreman.get("lured", false)):
		return
	var ready: Array[Dictionary] = []
	for cog: Dictionary in fight.get("cogs", []):
		if not bool(cog.get("boss", false)) and int(cog.get("hp", 0)) > 0 and not bool(cog.get("lured", false)) and int(cog.get("frozen", 0)) <= 0:
			ready.append(cog)
	if ready.is_empty():
		return
	if ready.size() > 1:
		ready = ready.filter(func(cog: Dictionary) -> bool: return int(cog.get("id", 0)) != int(foreman.get("ordered", 0)))
	var picked := ready[randi() % ready.size()]
	picked["overtime"] = true
	foreman["ordered"] = int(picked.get("id", 0))


## The Cog was lured or frozen, so the order is wasted even if it wakes up in time.
static func waste_order(cog: Dictionary) -> void:
	cog.erase("overtime")
	if is_clerk(cog):
		cog["distracted"] = true


static func on_overtime(fight: Dictionary, cog: Dictionary) -> bool:
	return bool(cog.get("overtime", false)) and not _foreman(fight).is_empty()


## Before the Toons pick their gags, so they always see it first.
static func begin_round(fight: Dictionary) -> void:
	_give_order(fight)
	var clerk := _clerk(fight)
	if not clerk.is_empty():
		clerk["distracted"] = bool(clerk.get("lured", false)) or int(clerk.get("frozen", 0)) > 0
	for cog: Dictionary in fight.get("cogs", []):
		if not is_saver(cog) or int(cog.get("hp", 0)) <= 0 or bool(cog.get("lured", false)) or int(cog.get("coins", 0)) > 0:
			continue
		if int(cog.get("resting", 0)) > 0:
			cog["resting"] = int(cog["resting"]) - 1
			continue
		var toons := clampi((fight.get("toons", []) as Array).size(), 1, SHARES.size())
		cog["coins"] = ceili(float(cog.get("max_hp", 1)) * SHARES[toons - 1])
		cog["coins_max"] = cog["coins"]
		cog["saving"] = ROUNDS


## Takes the coins out of a hit and gives back what is left of it.
static func soak(cog: Dictionary, damage: int) -> int:
	var coins := int(cog.get("coins", 0))
	var used := mini(coins, maxi(damage, 0))
	cog["soaked"] = used
	if used > 0:
		cog["coins"] = coins - used
	return damage - used


## After the Cogs have attacked, and before anyone wakes up from a lure.
static func end_round(fight: Dictionary, beats: Array, bags: Array) -> void:
	_stamp(fight, beats, bags)
	for cog: Dictionary in fight.get("cogs", []):
		if not is_saver(cog) or int(cog.get("hp", 0)) <= 0 or int(cog.get("saving", 0)) <= 0:
			continue
		var coins := int(cog.get("coins", 0))
		if coins <= 0:
			cog["saving"] = 0
			cog["resting"] = REST
			continue
		cog["saving"] = maxi(int(cog["saving"]) - 1, 1 if bool(cog.get("lured", false)) else 0)
		if int(cog["saving"]) > 0:
			continue
		var healed: Array = []
		for other: Dictionary in fight.get("cogs", []):
			var hp := int(other.get("hp", 0))
			if hp <= 0:
				continue
			var full := mini(hp + coins, int(other.get("max_hp", hp)))
			other["hp"] = full
			healed.append({"cog": int(other.get("id", 0)), "heal": full - hp, "hp": full})
		cog["coins"] = 0
		cog["resting"] = REST
		beats.append({
			"text": "The %s spent %d coins to heal the Cogs." % [String(cog.get("name", "Mint Supervisor")), coins],
			"banner": "%d coins spent on healing!" % coins,
			"kind": "savings",
			"cog": int(cog.get("id", 0)),
			"toon": 0,
			"hit": true,
			"damage": 0,
			"spent": coins,
			"healed": healed,
		})


## What the Toons are told while they pick a gag.
static func notice(fight: Dictionary) -> String:
	if order_line(fight) != "" and not _foreman(fight).is_empty():
		return "Overtime! Stop the Cog with the clock!"
	if bool(_foreman(fight).get("lured", false)):
		return "Lured! He can't give an order!"
	var clerk := _clerk(fight)
	if not clerk.is_empty():
		var track := denied(fight)
		if track >= 0:
			return "Denied! You can't use %s!" % ToonLoadout.TRACK_NAMES[track]
		if bool(clerk.get("lured", false)):
			return "Lured! He can't use his stamp!"
		return "He missed his stamp! Use any Gag!" if track == MISSED else "Lure him to stop his stamp!"
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("coins", 0)) <= 0 or int(cog.get("hp", 0)) <= 0:
			continue
		if bool(cog.get("lured", false)):
			return "Lured! He can't spend his coins!"
		if int(cog.get("saving", 0)) >= ROUNDS:
			return "Break his coin shield in 2 rounds!"
		return "Last chance! Coins left to heal: %d" % int(cog["coins"])
	return ""


## What he says out loud as the round starts. "" when he has nothing new to say.
static func line(cog: Dictionary, seq: int) -> String:
	if int(cog.get("coins", 0)) <= 0 or int(cog.get("hp", 0)) <= 0 or bool(cog.get("lured", false)):
		return ""
	var lines := _START_LINES if int(cog.get("saving", 0)) >= ROUNDS else _LAST_LINES
	return lines[seq % lines.size()]


## What the Foreman shouts when he gives an order.
static func order_line(fight: Dictionary) -> String:
	for cog: Dictionary in fight.get("cogs", []):
		if bool(cog.get("overtime", false)):
			return _ORDERS[(int(fight.get("id", 0)) + int(fight.get("round", 1))) % _ORDERS.size()]
	return ""


static func spend_line() -> String:
	return _SPEND_LINE


# How it looks


## Rings of coins going round him. There are as many as he has left to spend.
static func show_shield(cog: Node3D, coins: int, most: int) -> void:
	var shield := cog.get_node_or_null("CoinShield") as Node3D
	if coins <= 0 and shield == null:
		return
	var total := _RING * _RINGS
	var left := clampi(ceili(float(total) * float(coins) / float(maxi(most, 1))), 0, total)
	if shield == null:
		shield = _build(cog)
	var standing: Array[Node3D] = []
	for ring: Node in shield.get_children():
		for spot: Node in ring.get_children():
			if not spot.has_meta("gone"):
				standing.append(spot as Node3D)
	if standing.size() < left:
		# He started again before the last of the old coins were cleared away.
		shield.free()
		shield = _build(cog)
		standing.clear()
		for ring: Node in shield.get_children():
			for spot: Node in ring.get_children():
				standing.append(spot as Node3D)
	for index: int in range(left, standing.size()):
		_drop(standing[index])
	if left == 0:
		shield.name = "CoinShieldGone"
		var clear := shield.create_tween()
		clear.tween_interval(1.2)
		clear.tween_callback(shield.queue_free)


static func _build(cog: Node3D) -> Node3D:
	var shield := Node3D.new()
	shield.name = "CoinShield"
	cog.add_child(shield)
	var tall := clampf(float(cog.get("height")) if cog.get("height") is float else 7.0, 4.5, 9.0)
	for ring: int in _RINGS:
		var wheel := Node3D.new()
		wheel.position.y = tall * (0.3 + 0.32 * float(ring))
		shield.add_child(wheel)
		for index: int in _RING:
			var round := TAU * (float(index) + 0.5 * float(ring)) / float(_RING)
			var spot := Node3D.new()
			spot.position = Vector3(sin(round), 0.0, cos(round)) * tall * 0.29
			spot.rotation.y = round
			var piece: Node3D = _OUTFITS.coin(tall * 0.055)
			spot.add_child(piece)
			wheel.add_child(spot)
			spot.scale = Vector3.ONE * 0.01
			var pop := spot.create_tween()
			pop.tween_interval(0.05 * float(index) + 0.2 * float(ring))
			pop.tween_property(spot, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var turn := wheel.create_tween().set_loops()
		turn.tween_property(wheel, "rotation:y", TAU * (1.0 if ring % 2 == 0 else -1.0), 7.0).from(0.0)
	return shield


## A coin that is used up falls to the floor.
static func _drop(spot: Node3D) -> void:
	spot.set_meta("gone", true)
	var fall := spot.create_tween().set_parallel()
	fall.tween_property(spot, "position:y", -spot.get_parent_node_3d().position.y + 0.1, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	fall.tween_property(spot, "position:x", spot.position.x * 1.5, 0.55)
	fall.tween_property(spot, "position:z", spot.position.z * 1.5, 0.55)
	fall.tween_property(spot, "scale", Vector3.ONE * 0.01, 0.25).set_delay(0.75)


## An alarm clock floats over the Cog on overtime. "top" measures how tall it stands.
static func show_clock(cog: Node3D, on: bool, top: Callable) -> void:
	var clock := cog.get_node_or_null("OvertimeClock") as Node3D
	if on == (clock != null):
		return
	if not on:
		clock.name = "OvertimeClockGone"
		var out := clock.create_tween()
		out.tween_property(clock, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		out.tween_callback(clock.queue_free)
		return
	clock = Node3D.new()
	clock.name = "OvertimeClock"
	cog.add_child(clock)
	var tall := clampf(float(cog.get("height")) if cog.get("height") is float else 7.0, 4.5, 9.0)
	var size := tall * 0.27
	var stands: float = top.call(cog)
	clock.position = Vector3(0.0, stands / maxf(cog.scale.y, 0.05) + size * 0.55, 0.0)
	for side: float in [1.0, -1.0]:
		var face := Node3D.new()
		face.rotation.y = PI if side > 0.0 else 0.0
		clock.add_child(face)
		var card := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * size
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.albedo_texture = CLOCK
		quad.material = paint
		card.mesh = quad
		card.position.z = 0.02
		face.add_child(card)
		for hand: int in 2:
			var pivot := Node3D.new()
			pivot.position = Vector3(0.0, -size * 0.07, 0.05 + 0.02 * float(hand))
			face.add_child(pivot)
			var bar := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(size * (0.05 if hand == 0 else 0.035), size * (0.15 if hand == 0 else 0.23), 0.015)
			var ink := StandardMaterial3D.new()
			ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ink.albedo_color = Color(0.1, 0.1, 0.14)
			box.material = ink
			bar.mesh = box
			bar.position.y = box.size.y * 0.42
			pivot.add_child(bar)
			var spin := pivot.create_tween().set_loops()
			spin.tween_property(pivot, "rotation:z", -TAU, 12.0 if hand == 0 else 1.0).from(0.0)
	clock.scale = Vector3.ONE * 0.01
	var pop := clock.create_tween()
	pop.tween_property(clock, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# It rattles like an alarm every so often.
	var rattle := clock.create_tween().set_loops()
	rattle.tween_interval(0.9)
	for step: int in 6:
		rattle.tween_property(clock, "rotation:z", 0.2 if step % 2 == 0 else -0.2, 0.05)
	rattle.tween_property(clock, "rotation:z", 0.0, 0.05)


## A form with a Gag from that track on it. The red stamp lands on it at STAMPED_AT.
static func show_form(cog: Node3D, picture: Texture2D) -> Node3D:
	var form := Node3D.new()
	form.name = "DeniedForm"
	cog.add_child(form)
	var tall := clampf(float(cog.get("height")) if cog.get("height") is float else 7.0, 4.5, 9.0)
	form.position = Vector3(-tall * 0.42, tall * 0.62, -tall * 0.3)
	form.rotation.y = PI - 0.4
	_sheet(form, "Paper", Vector2(0.4, 0.48) * tall, 0.0, null, Color(1.0, 0.99, 0.93))
	for line: int in 3:
		var rule := _sheet(form, "Rule%d" % line, Vector2(0.3 if line < 2 else 0.2, 0.012) * tall, 0.02, null, Color(0.55, 0.6, 0.72))
		rule.position.y = -tall * (0.12 + 0.035 * float(line))
	_sheet(form, "Gag", Vector2(0.26, 0.26) * tall, 0.03, picture, Color.WHITE).position.y = tall * 0.06
	var mark := _sheet(form, "Mark", Vector2(0.52, 0.195) * tall, 0.08, load(_OUTFITS.DENIED) as Texture2D, Color.WHITE)
	mark.rotation.z = 0.3
	mark.visible = false
	form.scale = Vector3.ONE * 0.01
	var pop := form.create_tween()
	pop.tween_property(form, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return form


static func stamp_form(form: Node3D) -> void:
	var mark := form.get_node("Mark") as Node3D
	mark.visible = true
	mark.scale = Vector3.ONE * 2.2
	var slam := mark.create_tween()
	slam.tween_property(mark, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var shake := form.create_tween()
	shake.tween_interval(0.1)
	for step: int in 4:
		shake.tween_property(form, "rotation:z", 0.07 if step % 2 == 0 else -0.07, 0.05)
	shake.tween_property(form, "rotation:z", 0.0, 0.05)


static func _sheet(host: Node3D, named: String, size: Vector2, out: float, picture: Texture2D, tint: Color) -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	sheet.name = named
	var quad := QuadMesh.new()
	quad.size = size
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = tint
	if picture != null:
		paint.albedo_texture = picture
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.alpha_scissor_threshold = 0.4
	quad.material = paint
	sheet.mesh = quad
	sheet.position.z = out
	host.add_child(sheet)
	return sheet


## A handful of coins thrown from him to a Cog he is healing.
static func throw_coins(stage: Node, from: Vector3, to: Vector3, seconds: float) -> void:
	for index: int in 5:
		var piece: Node3D = _OUTFITS.coin(0.34)
		stage.add_child(piece)
		piece.global_position = from
		var wait := 0.06 * float(index)
		var middle := from.lerp(to, 0.5) + Vector3(0.0, 2.2, 0.0)
		var fly := piece.create_tween()
		fly.tween_interval(wait)
		fly.tween_method(func(along: float) -> void:
			piece.global_position = from.lerp(middle, along).lerp(middle.lerp(to, along), along)
			piece.rotation.y = along * TAU
		, 0.0, 1.0, maxf(seconds - wait, 0.1))
		fly.tween_callback(piece.queue_free)
