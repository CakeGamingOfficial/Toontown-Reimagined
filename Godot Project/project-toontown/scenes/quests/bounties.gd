extends RefCounted

## Everything about Bounties that is the same for every Toon: which bosses there are, what
## they pay, the challenges of a Weekly Bounty, and which ones a Toon can be offered. What one
## Toon has picked is kept in ToonTasks. A boss goes by its name in the Cog Gallery, without
## the "boss_" in front.

const _SPECIAL := preload("res://scenes/quests/special_tasks.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")

const DAY := "b_day"
const WEEK := "b_week"
const MEGA := "b_mega"
const SLOTS: Array[String] = [DAY, WEEK, MEGA]
const NAMES: Dictionary = {DAY: "Daily Bounty", WEEK: "Weekly Bounty", MEGA: "Mega-Boss Bounty"}
## What the tracker follows. A Toon only ever has one Bounty of each sort.
const _FIRST := 940000
## How many there are to pick from.
const OFFERED: Dictionary = {DAY: 3, WEEK: 3, MEGA: 2}

## Jellybeans for each step of the way. A Mega-Boss Bounty starts in Donald's Dreamland.
const MEGA_STEP := 4
const _PRIZE: Dictionary = {
	DAY: [100, 135, 170, 205, 240, 275, 315, 350, 400],
	WEEK: [400, 540, 675, 815, 950, 1100, 1250, 1400, 1600],
	MEGA: [1200, 1200, 1200, 1200, 1200, 1385, 1565, 1750, 2000],
}
const _BADGES: Dictionary = {DAY: 1, WEEK: 3, MEGA: 5}
## A Weekly Bounty without its challenge pays this much of the jellybeans and one badge. The
## rest can still be won that week.
const PART := 60

## The mini-bosses. Every one in the Cog Gallery has a Bounty, and so does every mega-boss. lane is
## the end of the storyline that opens one's own building, keys is how many keys of the Broom Closet
## a Toon has to have brought back instead of finishing it, and facility is the place whose lobby
## has to advise no more Laff than the Toon has.
const MINI: Dictionary = {
	"foreman": {"facility": "factory"},
	"supervisor": {"facility": "mint"},
	"clerk": {"facility": "office"},
	"president": {"facility": "course"},
	"warden": {"facility": "hall"},
	"groundbreaker": {"lane": "dg.finale"},
	"metronome": {"lane": "mm.finale"},
	"critic": {"lane": "mm.critic"},
	"auditor": {"lane": "dl.finale"},
	"abominable": {"lane": "br.finale"},
	"branch": {"lane": "aa.finale"},
	"mastermind": {"lane": "ff.finale"},
	"blanket": {"lane": "silly.meter"},
	"pressure": {"lane": "chair.closet", "keys": 1},
	"sweep": {"lane": "chair.closet", "keys": 2},
	"lockout": {"lane": "chair.closet", "keys": 3},
}
## The mega-bosses, and the Cog suit each one asks for in the order of the Disguise page.
const MEGAS: Dictionary = {"vp": 3, "cfo": 2, "cj": 1, "ceo": 0, "crd": 4}

## The challenges of a Weekly Bounty.
const NOSAD := "nosad"
const ROUNDS := "rounds"
const TRACKS := "tracks"
const NOHELP := "nohelp"
const FINISH := "finish"
## How many different gag tracks a group has to use.
const MANY_TRACKS := 4
## The tracks that can finish a boss by themselves: Sound, Throw, Squirt and Drop.
const _FINISHERS: Array[int] = [3, 4, 5, 6]
const _TRACKS: Array[String] = ["Toon-up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop"]

## The rounds there are for the "rounds" challenge, for 1, 2, 3 and 4 Toons. They are a little
## above a normal win. A boss without a row here is never picked with that challenge.
## They were measured by playing thousands of fights on the server code, with gags that fit each
## step of the story. A Facility Boss only counts the rounds of the battle he is in himself.
const LIMITS: Dictionary = {
	"groundbreaker": [14, 14, 14, 13],
	"metronome": [15, 15, 15, 15],
	"critic": [32, 27, 24, 23],
	"auditor": [17, 17, 15, 12],
	"abominable": [18, 17, 15, 13],
	"branch": [17, 13, 13, 10],
	"mastermind": [19, 15, 14, 12],
	"blanket": [18, 15, 14, 12],
	"pressure": [18, 15, 14, 12],
	"sweep": [19, 16, 15, 13],
	"lockout": [18, 15, 14, 12],
	"foreman": [7, 7, 7, 6],
	"supervisor": [10, 10, 8, 8],
	"clerk": [9, 7, 7, 7],
	"president": [9, 7, 6, 5],
	"warden": [10, 10, 8, 8],
}


static func id_of(slot: String) -> int:
	return _FIRST + maxi(SLOTS.find(slot), 0)


## The slot a number stands for, or empty when it is no Bounty.
static func slot_of(id: int) -> String:
	return SLOTS[id - _FIRST] if id >= _FIRST and id < _FIRST + SLOTS.size() else ""


## Daily Bounties go by the day, and the others by the week.
static func stamp(slot: String) -> int:
	return _SPECIAL.stamp(_clock_of(slot))


static func time_left(slot: String) -> int:
	return _SPECIAL.time_left(_clock_of(slot))


static func _clock_of(slot: String) -> String:
	return _SPECIAL.DAILY if slot == DAY else _SPECIAL.WEEKLY


static func prize(slot: String, step: int) -> int:
	return int((_PRIZE[slot] as Array)[clampi(step, 0, _SPECIAL.BANDS - 1)]) * _HOLIDAYS.double_beans()


static func badges(slot: String) -> int:
	return int(_BADGES[slot])


## What a beaten one still has to pay, as {"beans", "badges"}. paid is how much of it, out of
## a hundred, was paid before, and met is whether the challenge was done.
static func owed(slot: String, step: int, paid: int, met: bool) -> Dictionary:
	var beans := prize(slot, step)
	var first := roundi(beans * PART / 100.0)
	if paid >= 100 or (paid > 0 and not met):
		return {"beans": 0, "badges": 0}
	if paid > 0:
		return {"beans": beans - first, "badges": badges(slot) - 1}
	return {"beans": beans, "badges": badges(slot)} if met else {"beans": first, "badges": 1}


static func is_boss(slot: String, boss: String) -> bool:
	return MEGAS.has(boss) if slot == MEGA else MINI.has(boss)


## "The Critic", or "" for a boss nobody knows.
static func name_of(boss: String) -> String:
	return String(CogGallery.boss_of("boss_" + boss).get("name", ""))


## The path of the boss's picture.
static func picture_of(boss: String) -> String:
	return "res://assets/gui/quests/icons/bosses/boss_%s.png" % boss


static func place_of(boss: String) -> String:
	return String(CogGallery.boss_of("boss_" + boss).get("place", ""))


## "Defeat the Critic", or "Defeat a Lab Warden" when there are more of them.
static func words(boss: String) -> String:
	var called := name_of(boss)
	if called.begins_with("The "):
		return "Defeat the " + called.trim_prefix("The ")
	if MEGAS.has(boss):
		return "Defeat the " + called
	return "Defeat %s %s" % ["an" if called.left(1) in "AEIOU" else "a", called]


## The challenge in a few words, for a poster or a card.
static func rule_words(rule: String, track: int = -1, boss: String = "") -> String:
	match rule:
		NOSAD:
			return "Nobody goes sad"
		ROUNDS:
			var most: Array = LIMITS.get(boss, [])
			if most.is_empty():
				return "Win in time"
			var low := int(most.min())
			var high := int(most.max())
			# The number that counts goes by how many Toons there are. See rule_sentence.
			return "Win in %d rounds or fewer" % high if low == high else "Round limit: %d to %d" % [low, high]
		TRACKS:
			return "Use %d different gag tracks" % MANY_TRACKS
		NOHELP:
			return "No SOS cards or Unites"
		FINISH:
			return "Finish with %s" % _TRACKS[clampi(track, 0, _TRACKS.size() - 1)]
	return ""


## The whole challenge in one sentence, for where there is more room.
static func rule_sentence(rule: String, track: int = -1, boss: String = "") -> String:
	match rule:
		NOSAD:
			return "Win without anybody in your group going sad."
		ROUNDS:
			return rounds_words(boss)
		TRACKS:
			return "Use at least %d different gag tracks as a group." % MANY_TRACKS
		NOHELP:
			return "Win without any SOS cards or Unites."
		FINISH:
			return "Beat the boss with a %s gag. Any Toon in your group can do it." % _TRACKS[clampi(track, 0, _TRACKS.size() - 1)]
	return ""


## "Win in 9 rounds or fewer alone, 10 with 2 Toons, 11 with 3 or 12 with 4."
static func rounds_words(boss: String) -> String:
	var most: Array = LIMITS.get(boss, [])
	if most.size() < 4:
		return "Win in time."
	if int(most.min()) == int(most.max()):
		return "Win in %d rounds or fewer." % int(most[0])
	return "Win in %d rounds or fewer alone, %d with 2 Toons, %d with 3 or %d with 4." % [int(most[0]), int(most[1]), int(most[2]), int(most[3])]


## The most rounds the "rounds" challenge allows, or 0 when there is no limit for this boss.
static func limit(boss: String, toons: int) -> int:
	var most: Array = LIMITS.get(boss, [])
	return int(most[clampi(toons, 1, most.size()) - 1]) if not most.is_empty() else 0


## Whether a won fight did what the challenge asks. facts is what the server saw: "rounds",
## "toons", "sad", "tracks", "sos", "unites" and "finish".
static func rule_met(rule: String, track: int, boss: String, facts: Dictionary) -> bool:
	if rule == "":
		return true
	# Without facts nobody can say, and a challenge is never given away.
	if facts.is_empty():
		return false
	match rule:
		NOSAD:
			return not bool(facts.get("sad", false))
		ROUNDS:
			var rounds := int(facts.get("rounds", 0))
			return rounds > 0 and rounds <= limit(boss, int(facts.get("toons", 1)))
		TRACKS:
			var used: Dictionary = {}
			for one: Variant in facts.get("tracks", []):
				if int(one) >= 0:
					used[int(one)] = true
			return used.size() >= MANY_TRACKS
		NOHELP:
			return int(facts.get("sos", 0)) == 0 and int(facts.get("unites", 0)) == 0
		FINISH:
			return track >= 0 and int(facts.get("finish", -1)) == track
	return false


## Every challenge that makes sense for this boss and a Toon with these gag tracks. Each is
## [rule, track].
static func rules_for(boss: String, tracks: Array) -> Array[Array]:
	var found: Array[Array] = [[NOSAD, -1], [NOHELP, -1]]
	if LIMITS.has(boss):
		found.append([ROUNDS, -1])
	if tracks.size() >= MANY_TRACKS:
		found.append([TRACKS, -1])
	var finishers := _FINISHERS.filter(func(one: int) -> bool: return tracks.has(one))
	if not finishers.is_empty():
		found.append([FINISH, int(finishers.pick_random())])
	return found


## The bosses this Toon can pick for a slot, whoever they had last. This reads the Cog
## Gallery's file and the Disguise page, so keep the answer.
static func open_to(slot: String, tasks: ToonTasks, laff: int) -> Array[String]:
	var found: Array[String] = []
	if slot == MEGA:
		if tasks.step() < MEGA_STEP:
			return found
		var waiting: Array[String] = []
		for boss: String in MEGAS:
			if not DisguisePage.suit_complete(int(MEGAS[boss])) or (boss == "crd" and tasks.crd_waits()):
				continue
			if DisguisePage.ready_for_promotion(int(MEGAS[boss])):
				found.append(boss)
			else:
				waiting.append(boss)
		# The ones with a promotion to give come first.
		found.shuffle()
		waiting.shuffle()
		found.append_array(waiting)
		return found
	var counts := CogGallery._counts()
	for boss: String in MINI:
		if int(counts.get("boss_" + boss, 0)) > 0 and _lets_in(boss, tasks, laff):
			found.append(boss)
	found.shuffle()
	return found


static func _lets_in(boss: String, tasks: ToonTasks, laff: int) -> bool:
	var about: Dictionary = MINI[boss]
	if about.has("lane"):
		# His building has to be there too, and it only is while this Toon can see his storyline.
		var home := _PLACES.of(_PLACES.place_of(boss))
		if not bool(home.get("home", false)) and not tasks.knows_line(int(home.get("hood_tier", 0))):
			return false
		# The ladder in Toon Hall is only up while the Silly Meter's storyline is on.
		if String(home.get("slug", "")) == _PLACES.HALL and tasks.lane_step(String(about["lane"])) < 0:
			return false
		return tasks.closet_keys() >= int(about["keys"]) if about.has("keys") else tasks.lane_done(String(about["lane"]))
	return laff >= _SPECIAL.advised_laff(String(about["facility"]))


## Bounties to pick from, each as {"boss", "step", "rule", "track"}. Nobody gets the same boss
## twice in a row, unless there is only one.
static func roll(slot: String, open: Array[String], last: String, step: int, tracks: Array) -> Array[Dictionary]:
	var bosses := open.duplicate()
	if bosses.size() > 1:
		bosses.erase(last)
	var found: Array[Dictionary] = []
	var had: Dictionary = {}
	for boss: String in bosses.slice(0, int(OFFERED[slot])):
		var row := {"boss": boss, "step": step, "rule": "", "track": -1}
		if slot == WEEK:
			var rules := rules_for(boss, tracks)
			var fresh := rules.filter(func(one: Array) -> bool: return not had.has(one[0]))
			var rule: Array = (fresh if not fresh.is_empty() else rules).pick_random()
			had[rule[0]] = true
			row["rule"] = String(rule[0])
			row["track"] = int(rule[1])
		found.append(row)
	return found


## Why there is nothing to pick, in words for the Toon.
static func locked_words(slot: String, step: int) -> String:
	if slot != MEGA:
		return "Beat a mini-boss first, then come back for a rematch!"
	if step < MEGA_STEP:
		return "Mega-Bosses are for Toons who made it to Donald's Dreamland."
	return "Finish a whole Cog suit to go after a Mega-Boss!"
