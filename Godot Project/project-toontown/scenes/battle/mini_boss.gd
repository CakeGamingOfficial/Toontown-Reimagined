extends RefCounted

## The special move of each facility's boss. The server runs the rules on the
## fight's own Cog rows, so everyone sees the same numbers. The Mint Supervisor, the
## Factory Foreman, the Office Clerk, the Club President and the Lab Wardens have one.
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
##
## Mulligan: once in a battle the President brings back the first of his Cogs that is
## beaten for good, at half health. It gets up before the round is over, so it is still
## only paid for once. A Cog that was fired stays gone. If he was lured or frozen that
## round he can't swing, and he keeps the ball for the next one.
##
## Upgrade: a Lab Warden picks a regular Cog and draws up plans for it. If it is still
## standing at the end of the next round, it becomes a v2.0 with the health it has left.
## Beating, luring or freezing that Cog stops the upgrade, and then he takes a round off.
## While he is lured or frozen himself, the upgrade does not move on.

## The Groundbreaker's two moves are in groundwork.gd, the Mastermind's three in think_tank.gd
## and the Wet Blanket's in wet_blanket.gd. The Pressure Point's are in under_pressure.gd,
## and The Clean Sweep's in dust_up.gd.

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _GROUND := preload("res://scenes/battle/groundwork.gd")
const _BEAT := preload("res://scenes/battle/keep_beat.gd")
const _CROWD := preload("res://scenes/battle/tough_crowd.gd")
const _NIGHT := preload("res://scenes/battle/night_audit.gd")
const _SNAP := preload("res://scenes/battle/cold_snap.gd")
const _MANAGE := preload("res://scenes/battle/middle_manager.gd")
const _THINK := preload("res://scenes/battle/think_tank.gd")
const _WET := preload("res://scenes/battle/wet_blanket.gd")
const _HEAT := preload("res://scenes/battle/under_pressure.gd")
const _DUST := preload("res://scenes/battle/dust_up.gd")
const _LOCK := preload("res://scenes/battle/lockdown.gd")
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
const SWING_SECONDS := 5.4
## Where in the golf swing he starts, and when the ball is hit and lands.
const SWING_FROM := 1.2
const SWUNG_AT := 2.9
const LANDED_AT := 3.75
## The rounds of Gags the Toons get before a Cog is upgraded.
const UPGRADE_ROUNDS := 2
const UPGRADE_SECONDS := 4.4
const UPGRADED_AT := 2.2
const PLANS := Color(0.16, 0.5, 0.86)
const _PLANS := preload("res://scenes/battle/upgrade_plans.gdshader")
const _BLUEPRINTS: PackedStringArray = ["You'd look better as a version two!", "I've drawn up some improvements for you.", "Hold still. This will only take two rounds.", "Time to install your next update!"]
const _FINISHED: PackedStringArray = ["Version two is ready to launch!", "Upgrade complete. I am a genius!", "Now with a spare life included!"]
const GRASS := Color(0.2, 0.62, 0.28)
const RED := Color(0.86, 0.1, 0.1)
## fight["denied"] is a track, or one of these.
const NO_STAMP := -1
const MISSED := -2
## Sound, Throw, Squirt and Drop. Lure does no damage, and Trap does nothing on its own.
const _ATTACKING: Array[int] = [3, 4, 5, 6]
const _DENIALS: PackedStringArray = ["Your request has been denied!", "Denied! You forgot to sign page 47.", "Rejected! Please file that again next week.", "I'm afraid that isn't office policy."]
const _SWINGS: PackedStringArray = ["Fore! That one didn't count.", "I'll take a mulligan!", "Let's call that a practice swing.", "Nobody saw that. Do it over!"]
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


static func is_president(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.PRESIDENT


static func _president(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_president(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


static func is_warden(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.WARDEN


static func _warden(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_warden(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


## The five that run a facility. "boss" alone is not enough: a helper from a tube can have it.
static func is_facility_boss(cog: Dictionary) -> bool:
	return is_saver(cog) or is_foreman(cog) or is_clerk(cog) or is_president(cog) or is_warden(cog)


## The Cog he is working on, if that is still going.
static func _on_the_bench(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("upgrade", 0)) > 0 and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


static func _draw_plans(fight: Dictionary) -> void:
	fight.erase("plans")
	var warden := _warden(fight)
	if warden.is_empty():
		for cog: Dictionary in fight.get("cogs", []):
			cog.erase("upgrade")
		return
	if not _on_the_bench(fight).is_empty():
		return
	if int(warden.get("building", 0)) != 0:
		# The Toons got to it first.
		warden["building"] = 0
		fight["plans"] = "stopped"
		return
	if bool(warden.get("lured", false)) or int(warden.get("frozen", 0)) > 0:
		return
	var ready: Array[Dictionary] = []
	for cog: Dictionary in fight.get("cogs", []):
		if bool(cog.get("boss", false)) or bool(cog.get("skeleton", false)) or int(cog.get("version", 0)) >= 3 or int(cog.get("revives", 0)) > 0:
			continue
		if int(cog.get("hp", 0)) > 0 and not bool(cog.get("lured", false)) and int(cog.get("frozen", 0)) <= 0:
			ready.append(cog)
	if ready.is_empty():
		return
	var picked := ready[randi() % ready.size()]
	picked["upgrade"] = UPGRADE_ROUNDS
	warden["building"] = int(picked.get("id", 0))
	fight["plans"] = "drawn"


static func _build_plans(fight: Dictionary, beats: Array) -> void:
	var warden := _warden(fight)
	var cog := _on_the_bench(fight)
	if warden.is_empty() or cog.is_empty() or bool(warden.get("lured", false)) or bool(warden.get("distracted", false)):
		return
	cog["upgrade"] = int(cog["upgrade"]) - 1
	if int(cog["upgrade"]) > 0:
		return
	cog.erase("upgrade")
	cog["revives"] = 1
	warden["building"] = 0
	beats.append({
		"text": ("The %s upgraded the %s to v2.0." % [String(warden.get("name", "Lab Warden")), String(cog.get("name", "Cog"))]).replace("The The ", "The "),
		"banner": "That Cog has a second life now!",
		"kind": "upgraded",
		"cog": int(warden.get("id", 0)),
		"toon": 0,
		"hit": true,
		"damage": 0,
		"made": int(cog.get("id", 0)),
		"said": _FINISHED[randi() % _FINISHED.size()],
	})


## The first Cog beaten this round, in the order everyone sees it happen.
static func _first_down(fight: Dictionary, beats: Array) -> Dictionary:
	var down: Array[Dictionary] = []
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("hp", 0)) <= 0 and not bool(cog.get("boss", false)) and not bool(cog.get("fired", false)):
			down.append(cog)
	for beat: Dictionary in beats:
		if int(beat.get("cog_hp", 1)) > 0 or bool(beat.get("revived", false)):
			continue
		for cog: Dictionary in down:
			if int(cog.get("id", 0)) == int(beat.get("cog", 0)):
				return cog
	return {} if down.is_empty() else down[0]


static func _swing(fight: Dictionary, beats: Array) -> void:
	fight.erase("swing")
	var president := _president(fight)
	if president.is_empty() or not bool(president.get("mulligan", false)):
		return
	var saved := _first_down(fight, beats)
	if saved.is_empty():
		return
	if bool(president.get("lured", false)) or bool(president.get("distracted", false)):
		fight["swing"] = "missed"
		return
	fight["swing"] = "used"
	president["mulligan"] = false
	saved["hp"] = ceili(float(saved.get("max_hp", 1)) * 0.5)
	saved["lured"] = false
	saved["trap"] = {}
	for old: String in ["killed_track", "frozen", "overtime", "lure_round", "lure_max", "lure_wake"]:
		saved.erase(old)
	beats.append({
		"text": "The %s used his Mulligan to bring back the %s." % [String(president.get("name", "Club President")), String(saved.get("name", "Cog"))],
		"banner": "A Cog gets another try!",
		"kind": "mulligan",
		"cog": int(president.get("id", 0)),
		"toon": 0,
		"hit": true,
		"damage": 0,
		"back": int(saved.get("id", 0)),
		"back_hp": int(saved["hp"]),
		"back_max": int(saved.get("max_hp", 1)),
		"spot": saved.get("slot", []),
		"said": _SWINGS[randi() % _SWINGS.size()],
	})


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
		"banner": "No %s next round!" % ToonLoadout.TRACK_NAMES[track],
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
	cog.erase("upgrade")
	_GROUND.pull_out(cog)
	if is_clerk(cog) or is_president(cog) or is_warden(cog):
		cog["distracted"] = true


static func on_overtime(fight: Dictionary, cog: Dictionary) -> bool:
	return bool(cog.get("overtime", false)) and not _foreman(fight).is_empty()


## Before the Toons pick their gags, so they always see it first.
static func begin_round(fight: Dictionary) -> void:
	_give_order(fight)
	_draw_plans(fight)
	_GROUND.begin_round(fight)
	for boss: Dictionary in [_clerk(fight), _president(fight), _warden(fight)]:
		if not boss.is_empty():
			boss["distracted"] = bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0
			if is_president(boss) and not boss.has("mulligan"):
				boss["mulligan"] = true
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
	_swing(fight, beats)
	_build_plans(fight, beats)
	_GROUND.end_round(fight, beats)
	_BEAT.end_round(fight, beats)
	_CROWD.end_round(fight, beats)
	_NIGHT.end_round(fight, beats)
	_SNAP.end_round(fight, beats)
	_MANAGE.end_round(fight, beats)
	_THINK.end_round(fight, beats, bags)
	_WET.end_round(fight, beats)
	_HEAT.end_round(fight, beats)
	_DUST.end_round(fight, beats)
	_LOCK.end_round(fight, beats, bags)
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
			"banner": "He spent %d coins on healing!" % coins,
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
	if not _GROUND.digger(fight).is_empty():
		return _GROUND.notice(fight)
	if not _BEAT.keeper(fight).is_empty():
		return _BEAT.notice(fight, ToonNet.peer_id())
	if _CROWD.on(fight):
		return _CROWD.notice(fight, ToonNet.peer_id())
	if not _NIGHT.auditor(fight).is_empty():
		return _NIGHT.notice(fight, ToonNet.peer_id())
	if not _SNAP.judge(fight).is_empty():
		return _SNAP.notice(fight)
	if not _MANAGE.manager(fight).is_empty():
		return _MANAGE.notice(fight)
	if not _THINK.mastermind(fight).is_empty():
		return _THINK.notice(fight, ToonNet.peer_id())
	if not _WET.blanket(fight).is_empty():
		return _WET.notice(fight)
	if not _HEAT.boiler(fight).is_empty():
		return _HEAT.notice(fight)
	if not _DUST.sweeper(fight).is_empty():
		return _DUST.notice(fight)
	if not _LOCK.keeper(fight).is_empty():
		return _LOCK.notice(fight)
	if order_line(fight) != "" and not _foreman(fight).is_empty():
		return "Stop the Cog with the clock!"
	if bool(_foreman(fight).get("lured", false)):
		return "Lured! He can't give an order!"
	var clerk := _clerk(fight)
	if not clerk.is_empty():
		var track := denied(fight)
		if track >= 0:
			return "You can't use %s this round!" % ToonLoadout.TRACK_NAMES[track]
		if bool(clerk.get("lured", false)):
			return "Lured! He can't use his stamp!"
		return "He missed his stamp! Use any Gag!" if track == MISSED else "Lure him to stop his stamp!"
	var president := _president(fight)
	if not president.is_empty():
		if String(fight.get("swing", "")) == "used":
			return "He used it! Beat that Cog again!"
		if bool(president.get("mulligan", false)):
			if bool(president.get("lured", false)):
				return "Lured! He can't use his Mulligan!"
			return "He'll save the first Cog you beat!"
		return ""
	var warden := _warden(fight)
	if not warden.is_empty():
		var bench := _on_the_bench(fight)
		if bench.is_empty():
			return "You stopped the upgrade!" if String(fight.get("plans", "")) == "stopped" else ""
		if bool(warden.get("lured", false)):
			return "Lured! His upgrade has to wait!"
		if int(bench["upgrade"]) >= UPGRADE_ROUNDS:
			return "Lure, freeze or beat that Cog!"
		return "Last chance to stop that Cog!"
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("coins", 0)) <= 0 or int(cog.get("hp", 0)) <= 0:
			continue
		if bool(cog.get("lured", false)):
			return "Lured! He can't spend his coins!"
		if int(cog.get("saving", 0)) >= ROUNDS:
			return "Break it before he heals his Cogs!"
		return "Last chance to break it!"
	return ""


## How battle_notice.gd draws that: whose move it is, the rounds left and his coins.
static func notice_look(fight: Dictionary) -> Dictionary:
	if not _GROUND.digger(fight).is_empty():
		return _GROUND.notice_look(fight)
	if not _BEAT.keeper(fight).is_empty():
		return _BEAT.notice_look(fight)
	if _CROWD.on(fight):
		return _CROWD.notice_look(fight)
	if not _NIGHT.auditor(fight).is_empty():
		return _NIGHT.notice_look(fight)
	if not _SNAP.judge(fight).is_empty():
		return _SNAP.notice_look(fight)
	if not _MANAGE.manager(fight).is_empty():
		return _MANAGE.notice_look(fight)
	if not _THINK.mastermind(fight).is_empty():
		return _THINK.notice_look(fight)
	if not _WET.blanket(fight).is_empty():
		return _WET.notice_look(fight)
	if not _HEAT.boiler(fight).is_empty():
		return _HEAT.notice_look(fight)
	if not _DUST.sweeper(fight).is_empty():
		return _DUST.notice_look(fight)
	if not _LOCK.keeper(fight).is_empty():
		return _LOCK.notice_look(fight)
	if not _foreman(fight).is_empty():
		return {"kind": "overtime"}
	if not _clerk(fight).is_empty():
		return {"kind": "denied"}
	if not _president(fight).is_empty():
		return {"kind": "mulligan"}
	if not _warden(fight).is_empty():
		var bench := _on_the_bench(fight)
		return {"kind": "upgrading", "rounds": int(bench.get("upgrade", 0))}
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("coins", 0)) > 0 and int(cog.get("hp", 0)) > 0:
			return {"kind": "savings", "rounds": int(cog.get("saving", 0)), "coins": int(cog["coins"]), "coins_max": int(cog.get("coins_max", cog["coins"]))}
	return {}


## How the message of one beat in the movie is drawn.
static func beat_look(beat: Dictionary) -> Dictionary:
	if beat.has("beamed"):
		return {"kind": String(beat["beamed"])}
	match String(beat.get("kind", "")):
		"savings", "denied", "mulligan":
			return {"kind": String(beat["kind"])}
		"upgraded":
			return {"kind": "upgrading"}
		"dig":
			return {"kind": "dug"}
		"ball_in", "wreck":
			return {"kind": "wreck"}
		"score", "review":
			return {"kind": String(beat["kind"])}
		"wind_up", "verdict":
			return {"kind": "verdict"}
		"overruled":
			return {"kind": "overruled"}
		"double", "count_in", "loud":
			return {"kind": "loud"}
		"off_beat":
			return {"kind": "off_beat"}
		"bill", "past_due":
			return {"kind": "bill"}
		"lights_out":
			return {"kind": "dark"}
		"lights_on":
			return {"kind": "lights_on"}
		"ice_over":
			return {"kind": "iced"}
		"cold_snap", "breath", "blizzard":
			return {"kind": "blizzard"}
		"memo":
			return {"kind": "memo"}
		"cuts", "saw", "timber":
			return {"kind": "timber"}
		"trial_cut":
			return {"kind": "trial_cut"}
		"called":
			return {"kind": "called"}
		"harvest", "ripe":
			return {"kind": "harvest"}
		"plug_in", "mind_read", "lightning":
			return {"kind": "brainstorm"}
		"short_out":
			return {"kind": "short_out"}
		"soak", "rain_check", "leak", "washed_up", "heat_up", "let_off", "crack_up", "pipe_burst", "dust_up", "swept_up", "clean_sweep", "spring_clean", "achoo", "lock_up", "under_lock", "lost_keys", "dead_bolt":
			return {"kind": String(beat["kind"])}
		"run_bath", "cold_shower":
			return {"kind": "cold_shower"}
		"gag":
			if bool(beat.get("cracked", false)):
				return {"kind": "cracked"}
			if beat.has("memo_off"):
				return {"kind": "no_help"}
			return {"kind": "paid" if bool(beat.get("paid", false)) else "undug"}
		"cog":
			return {"kind": "overtime"}
		"prototype":
			var lab := preload("res://scenes/battle/prototypes.gd")
			var which := int(beat.get("level", 0))
			return {"title": lab.NAMES[which], "art": lab.icon(which)}
	return {}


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


## What a Lab Warden says when he starts on a Cog.
static func plans_line(fight: Dictionary) -> String:
	if String(fight.get("plans", "")) != "drawn":
		return ""
	return _BLUEPRINTS[(int(fight.get("id", 0)) + int(fight.get("round", 1))) % _BLUEPRINTS.size()]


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
			var the_round := TAU * (float(index) + 0.5 * float(ring)) / float(_RING)
			var spot := Node3D.new()
			spot.position = Vector3(sin(the_round), 0.0, cos(the_round)) * tall * 0.29
			spot.rotation.y = the_round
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


## Blueprint lines climb up the Cog he is upgrading, half way in the first round and all
## the way in the second. "left" is how many rounds the Toons still have.
static func show_plans(cog: Node3D, left: int, top: Callable) -> void:
	var plans := cog.get_node_or_null("UpgradePlans") as MeshInstance3D
	if left <= 0:
		if plans != null:
			plans.name = "UpgradePlansGone"
			var out := plans.create_tween()
			out.tween_method(_climb.bind(plans), float(plans.get_meta("reach", 1.0)), 0.0, 0.35)
			out.tween_callback(plans.queue_free)
		return
	if plans == null:
		plans = MeshInstance3D.new()
		plans.name = "UpgradePlans"
		var stands: float = top.call(cog) / maxf(cog.scale.y, 0.05) + 0.3
		var tube := CylinderMesh.new()
		tube.top_radius = stands * 0.25
		tube.bottom_radius = stands * 0.25
		tube.height = stands
		tube.radial_segments = 40
		tube.rings = 1
		tube.cap_top = false
		tube.cap_bottom = false
		var paint := ShaderMaterial.new()
		paint.shader = _PLANS
		paint.set_shader_parameter("tall", stands)
		tube.material = paint
		plans.mesh = tube
		plans.position.y = stands * 0.5
		plans.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cog.add_child(plans)
	if int(plans.get_meta("left", 0)) == left:
		return
	plans.set_meta("left", left)
	var climb := plans.create_tween()
	climb.tween_method(_climb.bind(plans), float(plans.get_meta("reach", 0.0)), 0.5 if left >= UPGRADE_ROUNDS else 1.0, 1.4).set_trans(Tween.TRANS_SINE)


static func _climb(reach: float, plans: MeshInstance3D) -> void:
	plans.set_meta("reach", reach)
	((plans.mesh as CylinderMesh).material as ShaderMaterial).set_shader_parameter("reach", reach)


## The finished plans light up and sink into the Cog.
static func finish_plans(cog: Node3D) -> void:
	var plans := cog.get_node_or_null("UpgradePlans") as MeshInstance3D
	if plans == null:
		return
	plans.name = "UpgradePlansGone"
	var paint := (plans.mesh as CylinderMesh).material as ShaderMaterial
	paint.set_shader_parameter("reach", 1.0)
	var out := plans.create_tween()
	out.tween_method(func(bright: float) -> void: paint.set_shader_parameter("flash", bright), 0.0, 1.0, 0.12)
	out.tween_property(plans, "scale", Vector3(0.05, 1.0, 0.05), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	out.tween_callback(plans.queue_free)


## The golf ball that floats beside him for as long as he has his Mulligan.
static func show_ball(cog: Node3D, on: bool) -> void:
	var ball := cog.get_node_or_null("MulliganBall") as Node3D
	if on == (ball != null):
		return
	if not on:
		ball.name = "MulliganBallGone"
		var out := ball.create_tween()
		out.tween_property(ball, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		out.tween_callback(ball.queue_free)
		return
	ball = Node3D.new()
	ball.name = "MulliganBall"
	cog.add_child(ball)
	var tall := clampf(float(cog.get("height")) if cog.get("height") is float else 7.0, 4.5, 9.0)
	var home := Vector3(tall * 0.27, tall * 0.84, -tall * 0.06)
	ball.position = home
	var turning := Node3D.new()
	ball.add_child(turning)
	var model := (load("res://assets/battle/props/golf-ball.glb") as PackedScene).instantiate() as Node3D
	turning.add_child(model)
	var box := AABB()
	for item: Node in model.find_children("*", "MeshInstance3D", true, false):
		var piece := item as MeshInstance3D
		if piece.mesh != null:
			var held := model.global_transform.affine_inverse() * piece.global_transform * piece.get_aabb()
			box = held if box.size == Vector3.ZERO else box.merge(held)
	var size := tall * 0.12 / maxf(box.get_longest_axis_size(), 0.001)
	model.scale *= size
	model.position = -box.get_center() * size
	ball.scale = Vector3.ONE * 0.01
	var pop := ball.create_tween()
	pop.tween_property(ball, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var turn := turning.create_tween().set_loops()
	turn.tween_property(turning, "rotation:y", TAU, 3.0).from(0.0)
	var bob := ball.create_tween().set_loops()
	bob.tween_property(ball, "position:y", home.y + tall * 0.035, 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(ball, "position:y", home.y - tall * 0.035, 0.9).set_trans(Tween.TRANS_SINE)


## A form with a Gag from that track on it. The red stamp lands on it at STAMPED_AT.
static func show_form(cog: Node3D, picture: Texture2D) -> Node3D:
	var form := Node3D.new()
	form.name = "DeniedForm"
	cog.add_child(form)
	var tall := clampf(float(cog.get("height")) if cog.get("height") is float else 7.0, 4.5, 9.0)
	form.position = Vector3(-tall * 0.42, tall * 0.62, -tall * 0.3)
	form.rotation.y = PI - 0.4
	_sheet(form, "Paper", Vector2(0.4, 0.48) * tall, 0.0, null, Color(1.0, 0.99, 0.93))
	for the_line: int in 3:
		var rule := _sheet(form, "Rule%d" % the_line, Vector2(0.3 if the_line < 2 else 0.2, 0.012) * tall, 0.02, null, Color(0.55, 0.6, 0.72))
		rule.position.y = -tall * (0.12 + 0.035 * float(the_line))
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
