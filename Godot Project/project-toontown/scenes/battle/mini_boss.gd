extends RefCounted

## The special move of each facility's boss. The server runs the rules on the
## fight's own Cog rows, so everyone sees the same numbers. Only the Mint Supervisor
## has one so far.
##
## Savings: he puts up a shield of coins, and hits use up the coins before his
## health. After two rounds he spends what is left to heal every Cog in his row, one
## health for each coin. Then he rests for a round. While he is lured he does not
## start a shield and does not spend one.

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
const _RING := 9
const _RINGS := 2
const _START_LINES: PackedStringArray = ["A penny saved is a penny earned.", "I'm putting this away for a rainy day.", "My savings will cover this."]
const _LAST_LINES: PackedStringArray = ["Time to cash in my savings.", "I'm about to make a big withdrawal."]
const _SPEND_LINE := "Consider this a bonus, boys!"


static func is_saver(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.SUPERVISOR


## Before the Toons pick their gags, so they always see it first.
static func begin_round(fight: Dictionary) -> void:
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
static func end_round(fight: Dictionary, beats: Array) -> void:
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
