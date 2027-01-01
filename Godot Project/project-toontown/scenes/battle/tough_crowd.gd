extends RefCounted

## The Critic's show. The server runs the rules on the fight's own row, so everyone in the
## group sees the same numbers. How it all looks is in theater_show.gd.
##
## The fight goes through three stages, and "show" on the fight says which one it is in:
##
## ACTS: six rounds, one act each. He sits at his desk and nothing hurts him. Cogs keep coming,
## and he gives the Toons points for what they do to them. Each act he asks for something, and
## doing it is worth extra points. Sound gags do a little more damage.
##
## BREAK: no new Cogs come. The Toons beat the ones that are left.
##
## FINALE: everyone's gags are filled up again, he comes down from his desk, and nine Cogs fly
## in out of the seats, a few at a time. Each star is 5% more gag damage. He gives a Toon a bad
## review, which halves their damage until somebody cheers them up. At half health he starts on
## his Final Verdict, which hits every Toon unless he is lured or hurt enough that round.
##
## "show" keeps "stage", "act", "points" (for one Toon), "stars", "ask" (what he wants to see),
## "track" (what a Toon alone used last), and "marks" (the rounds left of each bad review, by
## Toon). For a Bounty it also has "up", the levels that every Cog in it is raised by. His own row
## keeps "immune", "perch" (his desk, until the first act starts), "turn", "verdict" and "count".

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const _COG_LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const ACTS := 1
const BREAK := 2
const FINALE := 3
const ACT_COUNT := 6
const GUESTS := 9
const MOST_STARS := 5

const SOUND := 1.25
const PER_STAR := 0.05
const PANNED := 0.5
const BEANS_PER_STAR := 10
# The points.
const PER_DEFEAT := 25.0
const PER_TRACK := 10.0
const PER_SHRUG := 0.5
const BONUS := 15.0
## A very good act for one Toon, by how many Toons there are. Only three Cogs fit on the floor,
## so the Toons of a big group each get less to do.
const _GOOD_ACT: Array[float] = [84.0, 60.0, 52.0, 48.0]
## How much of that is worth each star.
const _STAR_AT: Array[float] = [0.0, 0.3, 0.45, 0.6, 0.75]

## How many Cogs are on the floor at once during the acts, and in the finale with him counted.
const _ON_STAGE: Array[int] = [3, 3, 3, 3]
const _IN_FINALE: Array[int] = [2, 3, 4, 4]
const _ACT_LEVELS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5)]
const _GUEST_LEVELS: Array[int] = [3, 5, 6, 7]

const REVIEW_EVERY := 3
const REVIEW_ROUNDS := 2
const VERDICT_EVERY := 4
const VERDICT_FIRST := 2
## By how many Toons there are. Nobody can heal a Toon who is alone, so it gets off easier.
const VERDICT_DAMAGE: Array[int] = [8, 14, 15, 16]
## How much of its laff a Toon alone gets back each time another Cog has left the seats.
const ENCORE := 0.3
## How much damage each Toon has to do to have the verdict thrown out.
const NEED_EACH := 16

const SCORE_NAME := "Tonight's Score!"
const REVIEW_NAME := "Bad Review!"
const WIND_NAME := "Order in the Court!"
const VERDICT_NAME := "Final Verdict!"
const OVERRULED_NAME := "Overruled!"
const SCORE_SECONDS := 3.6
const REVIEW_SECONDS := 4.4
const WIND_SECONDS := 4.0
const VERDICT_SECONDS := 4.6
const OVERRULED_SECONDS := 3.8
## When the bad review lands on the Toon, when the gavel comes down, and when the stars
## on the scoreboard light up.
const STUCK_AT := 2.7
const HIT_AT := 2.2
const STARS_AT := 2.1
const KINDS: Array[String] = ["score", "review", "wind_up", "verdict", "overruled"]
const PLUM := Color(0.56, 0.14, 0.42)
const GOLD := Color(1.0, 0.76, 0.2)
const RED := Color(0.9, 0.12, 0.14)

## What he asks for, as [kind, what he says, what the notice says].
const _ASKS: Array = [
	["two", "Use two different tracks. I like variety.", "Use two different gag tracks!"],
	["new", "Show me something I haven't just seen.", "Use a different track than last time!"],
	["down", "Give me a big finish! Somebody go down!", "Defeat a Cog!"],
	["noise", "Louder! They can't hear you in the back!", "Make some noise with Sound!"],
	["all", "Use the whole stage! Hit everyone!", "Hit every Cog on the floor!"],
	["me", "You can't touch me. Go on. Try it.", "Hit The Critic with a gag!"],
	["cheer", "This is a tragedy. Cheer somebody up!", "Use Toon-Up on somebody!"],
]


static func is_critic(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.CRITIC


static func critic(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_critic(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


## Whether this fight is his show.
static func on(fight: Dictionary) -> bool:
	return fight.has("show")


static func show_of(fight: Dictionary) -> Dictionary:
	return fight.get("show", {})


static func stage(fight: Dictionary) -> int:
	return int(show_of(fight).get("stage", 0))


## Whether he is still at his desk, where nothing hurts him.
static func judging(cog: Dictionary) -> bool:
	return bool(cog.get("immune", false))


static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


static func standing(fight: Dictionary) -> int:
	var count := 0
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)):
			count += 1
	return count


## The row of the lists above for this many Toons.
static func _size(toons: int) -> int:
	return clampi(toons, 1, 4) - 1


## The Cogs that count for gag experience. He doesn't while nothing can hurt him.
static func counted(cogs: Array) -> Array:
	return cogs.filter(func(cog: Variant) -> bool: return not (cog is Dictionary and judging(cog as Dictionary)))


# The start

static func open(fight: Dictionary) -> void:
	if critic(fight).is_empty() or not judging(critic(fight)):
		return
	fight["show"] = {"stage": ACTS, "act": 1, "points": 0.0, "stars": 0, "ask": "", "track": -1, "marks": {}}
	if critic(fight).has("crew_up"):
		fight["show"]["up"] = int(critic(fight)["crew_up"])


## Before the Toons pick their gags. One Toon can't do some of the things he asks for.
## bags is what each Toon carries, so he never asks for a gag nobody has.
static func begin_round(fight: Dictionary, bags: Array) -> void:
	var show := show_of(fight)
	if show.is_empty() or int(show["stage"]) != ACTS:
		show.erase("ask")
		return
	var alone := standing(fight) < 2
	var hurt := (fight.get("toons", []) as Array).any(func(toon: Dictionary) -> bool: return int(toon.get("hp", 0)) < int(toon.get("max_hp", 0)))
	var asks: Array[String] = ["down", "all", "me"]
	if alone and int(show.get("track", -1)) >= 0:
		asks.append("new")
	if not alone:
		asks.append("two")
		if hurt and _carried(bags, 0):
			asks.append("cheer")
	if _carried(bags, 3):
		asks.append("noise")
	asks.erase(String(show.get("ask", "")))
	show["ask"] = asks.pick_random()


static func _carried(bags: Array, track: int) -> bool:
	return bags.any(func(bag: Array) -> bool: return track < bag.size() and (bag[track] as Array).any(func(count: Variant) -> bool: return int(count) > 0))


# The numbers

## What a Toon's gag does in this fight.
static func power(fight: Dictionary, toon_id: int, track: int, damage: int) -> int:
	var show := show_of(fight)
	if show.is_empty() or damage <= 0:
		return damage
	var much := float(damage)
	if int(show["stage"]) == FINALE:
		much *= 1.0 + PER_STAR * float(show["stars"])
	elif track == 3:
		much *= SOUND
	if marked(fight, toon_id):
		much *= PANNED
	return maxi(ceili(much), 1)


static func marked(fight: Dictionary, toon_id: int) -> bool:
	return int((show_of(fight).get("marks", {}) as Dictionary).get(str(toon_id), 0)) > 0


## Somebody used Toon-Up on them, so what he wrote doesn't sting anymore.
static func cheer(fight: Dictionary, toon_id: int) -> bool:
	return (show_of(fight).get("marks", {}) as Dictionary).erase(str(toon_id))


## 1 to 5 for this many points for one Toon in this many acts.
static func stars_for(points: float, toons: int, acts: int) -> int:
	var part := points / (_GOOD_ACT[_size(toons)] * float(maxi(acts, 1)))
	var stars := 1
	for index: int in _STAR_AT.size():
		if part >= _STAR_AT[index]:
			stars = index + 1
	return stars


# The end of a round

static func end_round(fight: Dictionary, beats: Array) -> void:
	var show := show_of(fight)
	if show.is_empty() or standing(fight) == 0:
		return
	if int(show["stage"]) == ACTS:
		_score(fight, show, beats)
	elif int(show["stage"]) == FINALE:
		_age_marks(show)
		_wind_up(fight, beats)


## Everything he saw this round, in points for one Toon.
static func _score(fight: Dictionary, show: Dictionary, beats: Array) -> void:
	var boss := critic(fight)
	if boss.is_empty():
		return
	var tracks: Dictionary = {}
	var shrugged := 0
	for beat: Dictionary in beats:
		if String(beat.get("kind", "")) in ["gag", "sos"] and bool(beat.get("hit", false)) and int(beat.get("track", -1)) in range(7):
			tracks[int(beat["track"])] = true
		shrugged += int(beat.get("shrugged", 0))
	var harm := 0
	var downs := 0
	var missed := 0
	for cog: Dictionary in fight.get("cogs", []):
		var was := int(cog.get("was", 0))
		if judging(cog) or was <= 0:
			continue
		var lost := maxi(was - int(cog.get("hp", 0)), 0)
		harm += lost
		downs += int(int(cog.get("hp", 0)) <= 0)
		missed += int(lost == 0)
	var toons := standing(fight)
	var last := int(show.get("track", -1))
	var done := false
	match String(show.get("ask", "")):
		"two": done = tracks.size() >= 2
		"new": done = not tracks.is_empty() and not tracks.has(last)
		"down": done = downs > 0
		"noise": done = tracks.has(3)
		"all": done = missed == 0 and harm > 0
		"me": done = shrugged > 0
		"cheer": done = tracks.has(0)
	if not tracks.is_empty():
		show["track"] = int(tracks.keys()[0])
	var points := ((float(harm) + float(shrugged) * PER_SHRUG) / _tougher(show, toons) + float(downs) * PER_DEFEAT + float(tracks.size()) * PER_TRACK) / float(toons)
	if done:
		points += BONUS
	show["points"] = float(show["points"]) + points
	var rating := stars_for(points, toons, 1)
	show["stars"] = stars_for(float(show["points"]), toons, ACT_COUNT) if points > 0.0 or int(show["stars"]) > 0 else 0
	var beat := _beat(boss, "score", SCORE_NAME, "%s gave that act %s." % [_who(boss), _count(rating, "star")], "rates_%d" % rating)
	beat["rating"] = rating
	beat["stars"] = int(show["stars"])
	beat["act"] = int(show["act"])
	beat["asked"] = done
	beat["banner"] = "You did what he asked! Bonus points!" if done else "Act %d of %d is over!" % [int(show["act"]), ACT_COUNT]
	beats.append(beat)


## How much more health the Cogs on the floor have than in the story. Beating one of them is worth
## as many points as it always was.
static func _tougher(show: Dictionary, toons: int) -> float:
	if not show.has("up"):
		return 1.0
	var levels := _ACT_LEVELS[_size(toons)]
	var usual := float(levels.x + levels.y) * 0.5
	var now := maxf(usual + float(show["up"]), 1.0)
	return (now + 1.0) * (now + 2.0) / ((usual + 1.0) * (usual + 2.0))


static func _age_marks(show: Dictionary) -> void:
	var marks: Dictionary = show["marks"]
	for id: String in marks.keys():
		# The round he wrote it in doesn't count.
		if String(show.get("fresh", "")) == id:
			continue
		marks[id] = int(marks[id]) - 1
		if int(marks[id]) <= 0:
			marks.erase(id)
	show.erase("fresh")


static func _wind_up(fight: Dictionary, beats: Array) -> void:
	var boss := critic(fight)
	if boss.is_empty():
		return
	boss["turn"] = int(boss.get("turn", 0)) + 1
	if not bool(boss.get("verdict", false)):
		if int(boss["hp"]) * 2 > int(boss.get("max_hp", 1)) or _held(boss):
			return
		boss["verdict"] = true
		boss["count"] = VERDICT_FIRST
	var count := int(boss["count"])
	if count <= 1:
		# He gave it, it was thrown out, or he was lured at the time.
		boss["count"] = VERDICT_EVERY
		return
	if count == 2 and _held(boss):
		return
	boss["count"] = count - 1
	if count > 2:
		return
	boss["need"] = _SCALE.need(boss, NEED_EACH * maxi(standing(fight), 1))
	var beat := _beat(boss, "wind_up", WIND_NAME, "%s is ready to give his Final Verdict!" % _who(boss), "winds")
	beat["banner"] = "His Final Verdict is coming next round!"
	beats.append(beat)


# His turn

## Whether this is the round of the Final Verdict, so he does not use his own attack.
static func rules(cog: Dictionary) -> bool:
	return is_critic(cog) and bool(cog.get("verdict", false)) and int(cog.get("count", 0)) == 1


## With only one Toon to pick on, he spends every other round just watching.
static func watches(fight: Dictionary, cog: Dictionary) -> bool:
	return is_critic(cog) and standing(fight) == 1 and int(cog.get("turn", 0)) % 2 == 1


## The Toon he writes about this round, or nobody.
static func panned(fight: Dictionary, cog: Dictionary) -> Dictionary:
	if stage(fight) != FINALE or not is_critic(cog) or int(cog.get("turn", 0)) % REVIEW_EVERY != 0:
		return {}
	var free: Array = (fight.get("toons", []) as Array).filter(func(toon: Dictionary) -> bool: return int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)) and not marked(fight, int(toon.get("id", 0))))
	return {} if free.is_empty() else free.pick_random()


static func write_review(fight: Dictionary, boss: Dictionary, toon: Dictionary) -> Dictionary:
	var show := show_of(fight)
	var id := int(toon.get("id", 0))
	# Nobody can cheer up a Toon who is alone, so it is over sooner.
	var rounds := REVIEW_ROUNDS if standing(fight) > 1 else 1
	(show["marks"] as Dictionary)[str(id)] = rounds
	show["fresh"] = str(id)
	var who := String(toon.get("name", "A toon"))
	var beat := _beat(boss, "review", REVIEW_NAME, "%s gave %s a bad review!" % [_who(boss), who], "writes")
	beat["toon"] = id
	beat["rounds"] = rounds
	beat["banner"] = "%s does half damage! Use Toon-Up to cheer them up!" % who if rounds > 1 else "%s does half damage next round!" % who
	return beat


static func thrown_out(cog: Dictionary) -> bool:
	return int(cog.get("was", 0)) - int(cog.get("hp", 0)) >= int(cog.get("need", 1))


static func verdict_damage(cog: Dictionary, toons: int) -> int:
	return _SCALE.hit(cog, VERDICT_DAMAGE[_size(toons)])


## The beat of the round he gives his verdict in. street_fights.gd adds the Toons it hits.
static func rule(boss: Dictionary) -> Dictionary:
	if thrown_out(boss):
		var off := _beat(boss, "overruled", OVERRULED_NAME, "The Toons had %s's verdict thrown out!" % _who(boss), "overruled")
		off["banner"] = "His verdict was thrown out!"
		return off
	return _beat(boss, "verdict", VERDICT_NAME, "", "rules")


# Between the rounds

static func others(cogs: Array) -> int:
	return cogs.filter(func(cog: Dictionary) -> bool: return not is_critic(cog)).size()


## Moves on to the next act or stage. Gives back the stage that has just begun, or 0.
static func advance(fight: Dictionary, kept: Array) -> int:
	var show := show_of(fight)
	var began := 0
	if int(show["stage"]) == ACTS:
		show["act"] = int(show["act"]) + 1
		if int(show["act"]) <= ACT_COUNT:
			return 0
		show["act"] = ACT_COUNT
		show["stage"] = BREAK
		show["stars"] = clampi(int(show["stars"]), 1, MOST_STARS)
		began = BREAK
	if int(show["stage"]) == BREAK and others(kept) == 0:
		show["stage"] = FINALE
		_come_down(fight)
		began = FINALE
	return began


static func _come_down(fight: Dictionary) -> void:
	var boss := critic(fight)
	boss.erase("immune")
	boss["turn"] = 0
	boss["act_two"] = true
	fight["flying"] = true


## The Cogs that join now, taken off the list they were waiting on. acts is the Cogs of the six
## acts, and guests is the nine who sit in the seats.
static func next_cogs(fight: Dictionary, kept: Array, acts: Array, guests: Array) -> Array:
	var size := _size(standing(fight))
	var here := others(kept)
	var joining: Array = []
	var now := stage(fight)
	if now == ACTS:
		while here + joining.size() < _ON_STAGE[size] and not acts.is_empty():
			var cog: Dictionary = acts.pop_front()
			var levels := _ACT_LEVELS[size]
			_set_level(cog, randi_range(levels.x, levels.y), show_of(fight))
			joining.append(cog)
	elif now == FINALE:
		while here + joining.size() < _IN_FINALE[size] - 1 and not guests.is_empty():
			var cog: Dictionary = guests.pop_front()
			_set_level(cog, _GUEST_LEVELS[size], show_of(fight))
			joining.append(cog)
	return joining


## "least" is the lowest level this kind of Cog can have. The highest is four more.
static func _set_level(cog: Dictionary, level: int, show: Dictionary) -> void:
	var least := int(cog.get("least", 1))
	if show.has("up"):
		cog["level"] = _COG_LEVELS.fit(least, level + int(show["up"]))
		return
	cog["level"] = clampi(level, least, least + 4)


## The levels to pick the kinds of Cogs for: [the acts, the nine guests].
static func levels(toons: int) -> Array:
	return [_ACT_LEVELS[_size(toons)], _GUEST_LEVELS[_size(toons)]]


static func on_stage(toons: int) -> int:
	return _ON_STAGE[_size(toons)]


## How much of a Toon's laff a good score gives back before the finale.
static func rest(stars: int, toons: int) -> float:
	if toons == 1:
		return 1.0 if stars >= 5 else (0.7 if stars >= 3 else 0.4)
	return 1.0 if stars >= 5 else (0.4 if stars >= 3 else 0.0)


# The words

static func _who(boss: Dictionary) -> String:
	return String(boss.get("name", "The Critic"))


static func _count(number: int, what: String) -> String:
	return "%d %s%s" % [number, what, "" if number == 1 else "s"]


static func _beat(boss: Dictionary, kind: String, move: String, text: String, said: String) -> Dictionary:
	return {
		"text": text, "attack": move, "kind": kind, "cog": int(boss.get("id", 0)), "toon": 0,
		"hit": true, "damage": 0, "said": _SCENES.any_line(boss, said),
	}


static func _asking(fight: Dictionary) -> Array:
	for ask: Array in _ASKS:
		if String(ask[0]) == String(show_of(fight).get("ask", "")):
			return ask
	return []


## me is the Toon who reads it.
static func notice(fight: Dictionary, me: int) -> String:
	var show := show_of(fight)
	if show.is_empty():
		return ""
	match int(show["stage"]):
		ACTS:
			var ask := _asking(fight)
			return "%s It's worth extra points." % ask[2] if not ask.is_empty() else "Nothing hurts him yet. Put on a good show!"
		BREAK:
			return "No more Cogs are coming. Beat the ones that are left!"
	var boss := critic(fight)
	if rules(boss):
		if _held(boss):
			return "He can't give his verdict now!"
		return "Do %d damage to him together, or lure him!" % int(boss.get("need", 1))
	if marked(fight, me):
		return "You do half damage until somebody uses Toon-Up on you!" if standing(fight) > 1 else "You do half damage this round!"
	for toon: Dictionary in fight.get("toons", []):
		if marked(fight, int(toon.get("id", 0))):
			return "Use Toon-Up on %s to cheer them up!" % String(toon.get("name", "them"))
	var left := (fight.get("reserves", []) as Array).size()
	if left == 0:
		return "Beat everyone who is left!"
	return "%s still in the seats!" % ("1 more Cog is" if left == 1 else "%d more Cogs are" % left)


static func notice_look(fight: Dictionary) -> Dictionary:
	var show := show_of(fight)
	match int(show.get("stage", 0)):
		ACTS:
			return {"kind": "score", "title": "Act %d of %d" % [int(show["act"]), ACT_COUNT]}
		BREAK:
			return {"kind": "score", "title": "Intermission"}
	if rules(critic(fight)):
		return {"kind": "verdict"}
	return {"kind": "review" if not (show.get("marks", {}) as Dictionary).is_empty() else "finale"}


## What he says as a round starts.
static func line(fight: Dictionary, cog: Dictionary) -> String:
	if int(cog.get("hp", 0)) <= 0 or _held(cog):
		return ""
	if stage(fight) == ACTS:
		var ask := _asking(fight)
		return String(ask[1]) if not ask.is_empty() else ""
	return _SCENES.any_line(cog, "ready") if rules(cog) else ""
