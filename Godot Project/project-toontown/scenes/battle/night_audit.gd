extends RefCounted

## The Night Auditor's two moves. The server runs the rules on the fight's own Cog rows, the
## way keep_beat.gd does, so everyone sees the same numbers.
##
## The bill: he hands one Toon a bill at the end of a round. That Toon pays it off by landing
## any gag on him, and has two rounds to do it. If not, he comes to collect instead of using
## his own attack, and that hits much harder. While he is lured or frozen he can't collect.
##
## Lights out: at half health he turns the lights off for two rounds. Nobody can see how much
## health the Cogs have left, and one more of his clerks comes in.
##
## His row keeps "owes" (the id of the Toon with the bill), "due" (the rounds left to pay, and
## 1 is this round), "gap" (rounds until he may write the next one), "last" (who had the last
## one), "lights" (true once he has turned them off) and "dark" (the rounds of dark left).

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const ROUNDS := 2
const DARK_ROUNDS := 2
## From a bill that is settled to the next one.
const GAP := 2
## What an unpaid bill costs.
const COLLECTS := 34
## The names that come up at the top of the screen, like those of his other attacks.
const BILL_NAME := "You Owe Me!"
const PAST_DUE_NAME := "Past Due!"
const DARK_NAME := "Lights Out!"
const LIGHT_NAME := "Lights On!"
const BILL_SECONDS := 4.0
const PAST_DUE_SECONDS := 4.4
const DARK_SECONDS := 4.8
const LIGHT_SECONDS := 3.4
const STUCK_AT := 2.5
const HIT_AT := 2.3
const SWITCHED_AT := 2.6
const LIT_AT := 0.9
const KINDS: Array[String] = ["bill", "past_due", "lights_out", "lights_on"]
const MONEY := Color(0.16, 0.5, 0.3)
const RED := Color(0.9, 0.16, 0.16)
const NIGHT := Color(0.24, 0.3, 0.62)


static func is_auditor(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.AUDITOR


static func auditor(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_auditor(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


# The rules

static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


## A gag of this Toon landed on him. Says whether that paid off a bill.
static func pay(cog: Dictionary, toon_id: int) -> bool:
	if not is_auditor(cog) or int(cog.get("owes", 0)) != toon_id or toon_id == 0:
		return false
	_settle(cog)
	return true


static func bill(boss: Dictionary) -> int:
	return _SCALE.hit(boss, COLLECTS)


static func _settle(boss: Dictionary) -> void:
	boss["owes"] = 0
	boss["due"] = 0
	boss["gap"] = GAP


## Whether he comes to collect this round, so he does not use his own attack.
static func collects(cog: Dictionary) -> bool:
	return is_auditor(cog) and int(cog.get("owes", 0)) != 0 and int(cog.get("due", 0)) == 1


static func _standing(fight: Dictionary) -> Array[Dictionary]:
	var up: Array[Dictionary] = []
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)):
			up.append(toon)
	return up


## The Toon with the bill, or nothing when they are sad or gone.
static func debtor(fight: Dictionary) -> Dictionary:
	var owes := int(auditor(fight).get("owes", 0))
	for toon: Dictionary in _standing(fight):
		if owes != 0 and int(toon.get("id", 0)) == owes:
			return toon
	return {}


static func end_round(fight: Dictionary, beats: Array) -> void:
	var boss := auditor(fight)
	if boss.is_empty():
		return
	var toons := _standing(fight)
	if toons.is_empty():
		return
	if int(boss.get("owes", 0)) != 0:
		if debtor(fight).is_empty():
			_settle(boss)
		else:
			# He can't collect while he is lured, so the last round lasts a little longer.
			boss["due"] = maxi(int(boss.get("due", ROUNDS)) - 1, 1)
	boss["gap"] = maxi(int(boss.get("gap", 0)) - 1, 0)
	if int(boss.get("dark", 0)) > 0:
		boss["dark"] = int(boss["dark"]) - 1
		if int(boss["dark"]) == 0:
			var lit := _beat(boss, "lights_on", LIGHT_NAME, "The lights came back on!", "lights_on")
			lit["banner"] = "You can see their health again!"
			beats.append(lit)
	if _held(boss):
		return
	if not bool(boss.get("lights", false)) and int(boss["hp"]) * 2 <= int(boss.get("max_hp", 1)):
		boss["lights"] = true
		boss["dark"] = DARK_ROUNDS
		var out := _beat(boss, "lights_out", DARK_NAME, "%s turned off the lights!" % _name(boss), "lights_out")
		out["banner"] = "You can't see their health!"
		beats.append(out)
		return
	if int(boss.get("owes", 0)) == 0 and int(boss["gap"]) == 0:
		_write_bill(boss, toons, beats)


## With friends around, nobody gets two bills in a row.
static func _write_bill(boss: Dictionary, toons: Array[Dictionary], beats: Array) -> void:
	var open := toons.filter(func(toon: Dictionary) -> bool: return int(toon.get("id", 0)) != int(boss.get("last", 0)))
	var picked: Dictionary = (toons if open.is_empty() else open).pick_random()
	var who := int(picked.get("id", 0))
	boss["owes"] = who
	boss["last"] = who
	boss["due"] = ROUNDS
	var beat := _beat(boss, "bill", BILL_NAME, "%s gave %s a bill!" % [_name(boss), picked.get("name", "a Toon")], "bills")
	beat["toon"] = who
	beat["banner"] = "%s has 2 rounds to pay!" % picked.get("name", "That Toon")
	beats.append(beat)


static func _name(boss: Dictionary) -> String:
	return String(boss.get("name", "The Night Auditor"))


static func _beat(boss: Dictionary, kind: String, move: String, text: String, said: String) -> Dictionary:
	return {
		"text": text, "attack": move, "kind": kind, "cog": int(boss.get("id", 0)), "toon": 0,
		"hit": true, "damage": 0, "said": _SCENES.any_line(boss, said),
	}


## He collects. street_fights.gd adds the Toon it hits.
static func collect(boss: Dictionary) -> Dictionary:
	var beat := _beat(boss, "past_due", PAST_DUE_NAME, "", "collects")
	_settle(boss)
	return beat


## The clerk who waits for the dark. It comes once the lights are out and there is room, and
## stays home for good when he is beaten before that.
static func waits_for_dark(cog: Dictionary) -> bool:
	return bool(cog.get("in_dark", false))


static func dark_comes(fight: Dictionary) -> bool:
	return bool(auditor(fight).get("lights", false))


static func send_home(fight: Dictionary) -> void:
	var reserves: Array = fight.get("reserves", [])
	if not reserves.any(func(cog: Dictionary) -> bool: return waits_for_dark(cog)) or not auditor(fight).is_empty():
		return
	if reserves.any(func(cog: Dictionary) -> bool: return is_auditor(cog)):
		return
	reserves.assign(reserves.filter(func(cog: Dictionary) -> bool: return not waits_for_dark(cog)))


# The words

## me is the Toon who reads it.
static func notice(fight: Dictionary, me: int) -> String:
	var boss := auditor(fight)
	var toon := debtor(fight)
	if not toon.is_empty():
		var mine := int(toon.get("id", 0)) == me
		var who := "You have" if mine else "%s has" % toon.get("name", "A Toon")
		if collects(boss):
			if _held(boss):
				return "He can't collect while he is lured!"
			return "Last chance! Hit him with a gag!" if mine else "Last chance for %s to hit him!" % toon.get("name", "that Toon")
		return "%s a bill! Hit him to pay it!" % who
	if int(boss.get("dark", 0)) > 0:
		return "You can't see the Cogs' health!"
	return ""


static func notice_look(fight: Dictionary) -> Dictionary:
	var boss := auditor(fight)
	if not debtor(fight).is_empty():
		return {"kind": "bill", "rounds": int(boss.get("due", 1))}
	if int(boss.get("dark", 0)) > 0:
		return {"kind": "dark", "rounds": int(boss["dark"])}
	return {}


## What he says as a round starts.
static func line(cog: Dictionary, round_number: int) -> String:
	if int(cog.get("hp", 0)) <= 0 or _held(cog):
		return ""
	var what := ""
	if collects(cog):
		what = "last_call"
	elif int(cog.get("dark", 0)) == DARK_ROUNDS:
		what = "in_dark"
	if what == "":
		return ""
	var lines: Array = _SCENES.of(cog)[what]
	return String(lines[(round_number + int(cog.get("id", 0))) % lines.size()])
