extends RefCounted

## Project Spotlight: the six laser Skelecogs that Cog Nation is working on. Each one is a
## color of light with a trick of its own. A Cog's "beam" says which one it is, and 0 is none
## of them. The light a v3.0 turns into at the end is not one of these.

const REDLINE := 1
const GREENBACK := 2
const GOLD := 3
const ULTRAVIOLET := 4
const SHORT_FUSE := 5
const QUICKSILVER := 6

const NAMES: PackedStringArray = ["", "Redline", "Greenback", "Gold Standard", "Ultraviolet", "Short Fuse", "Quicksilver"]
## What to type after ~suit for each one.
const WORDS: Dictionary = {"redline": 1, "greenback": 2, "gold": 3, "ultraviolet": 4, "uv": 4, "fuse": 5, "quicksilver": 6, "silver": 6}
const COLORS: Array[Color] = [
	Color(1.0, 0.0, 0.0), Color(1.0, 0.04, 0.06), Color(0.05, 0.95, 0.2),
	Color(1.0, 0.76, 0.1), Color(0.55, 0.16, 1.0), Color(1.0, 0.3, 0.0),
	Color(0.86, 0.93, 1.0),
]
const KINDS: PackedStringArray = ["", "redline", "greenback", "gold_standard", "ultraviolet", "short_fuse", "quicksilver"]
const ABOUT: PackedStringArray = [
	"",
	"Hits 10% harder every round, up to 50%. Take it down first!",
	"Heals itself by half of the Laff it takes from Toons. Lure it so that it can't attack!",
	"Its shield halves the first gag that hits it each round. Open with a small gag!",
	"Takes half damage from a gag track that hit it last round. Keep switching gags!",
	"Bursts when it is defeated, and every Toon loses up to 10 Laff. Finish it with Squirt to put it out!",
	"Strikes before the Toons can act. Lure it to hold it back!",
]

## The places where Cog Nation tries them out, and how many of the Cogs there are one.
const HOME: PackedInt32Array = [20100, 20200, 20400]
const CHANCE := 0.08

const HEAT := 0.1
const HOTTEST := 5
const DRAIN := 0.5
const BURST := 10
const BURST_SECONDS := 2.9
const BURST_AT := 1.15

## What happened to a gag that hit one of them.
const PLAIN := 0
const SHIELDED := 1
const FILTERED := 2


static func of(cog: Dictionary) -> int:
	return clampi(int(cog.get("beam", 0)), 0, QUICKSILVER)


static func any() -> int:
	return randi_range(REDLINE, QUICKSILVER)


## How much harder a Redline hits by now.
static func heat(suit: Dictionary) -> float:
	return 1.0 + HEAT * clampi(int(suit.get("heat", 0)), 0, HOTTEST) if of(suit) == REDLINE else 1.0


static func begin_round(suit: Dictionary) -> void:
	suit["shield"] = of(suit) == GOLD


## Ask this once for every gag that lands, and then cut its damage with the answer.
static func strike(suit: Dictionary, track: int) -> int:
	match of(suit):
		GOLD:
			if bool(suit.get("shield", false)):
				suit["shield"] = false
				return SHIELDED
		ULTRAVIOLET:
			var now: Array = suit.get("lit", [])
			if not now.has(track):
				now.append(track)
			suit["lit"] = now
			if (suit.get("seen", []) as Array).has(track):
				return FILTERED
	return PLAIN


static func cut(struck: int, damage: int) -> int:
	return damage if struck == PLAIN else ceili(damage * 0.5)


static func mark(beat: Dictionary, struck: int) -> void:
	if struck == SHIELDED:
		beat["shielded"] = true
	elif struck == FILTERED:
		beat["filtered"] = true


## A Quicksilver that can attack does it before any gag, and not again after them.
static func goes_first(suit: Dictionary) -> bool:
	return of(suit) == QUICKSILVER and int(suit.get("hp", 0)) > 0 and not bool(suit.get("lured", false)) and int(suit.get("frozen", 0)) <= 0


## After a Cog's attack: a hot Redline says so, and a Greenback drinks what it took.
static func attacked(suit: Dictionary, beat: Dictionary, taken: int) -> void:
	if of(suit) == QUICKSILVER:
		beat["banner"] = "Quicksilver strikes first!"
		beat["beamed"] = KINDS[QUICKSILVER]
	elif of(suit) == REDLINE and int(suit.get("heat", 0)) > 0:
		beat["banner"] = "Redline is running %d%% hotter!" % roundi((heat(suit) - 1.0) * 100.0)
		beat["beamed"] = KINDS[REDLINE]
	elif of(suit) == GREENBACK and taken > 0:
		var hp := int(suit.get("hp", 0))
		var full := mini(hp + ceili(taken * DRAIN), int(suit.get("max_hp", hp)))
		if full > hp:
			suit["hp"] = full
			beat["drink"] = full - hp
			beat["drink_hp"] = full
			beat["text"] = "%s It healed itself by %d." % [String(beat["text"]), full - hp]


static func end_round(fight: Dictionary) -> void:
	for suit: Dictionary in fight.get("cogs", []):
		if of(suit) == REDLINE:
			suit["heat"] = mini(int(suit.get("heat", 0)) + 1, HOTTEST)
		elif of(suit) == ULTRAVIOLET:
			suit["seen"] = (suit.get("lit", []) as Array).duplicate()
			suit["lit"] = []


## A Short Fuse that was beaten this round and has not burst yet.
static func is_lit(suit: Dictionary) -> bool:
	return of(suit) == SHORT_FUSE and int(suit.get("hp", 1)) <= 0 and not bool(suit.get("spent", false)) and not bool(suit.get("fired", false))


static func put_out(suit: Dictionary) -> bool:
	return int(suit.get("killed_track", -1)) == ToonLoadout.SQUIRT


## It never takes a Toon's last point of Laff, and one of a low level has less to burst with.
static func burst_damage(suit: Dictionary, laff: int) -> int:
	return clampi(mini(BURST, int(suit.get("level", 1))), 0, maxi(laff - 1, 0))


## Its color on a pale card, where white would not show.
static func ink(which: int) -> Color:
	return Color(0.42, 0.5, 0.64) if which == QUICKSILVER else COLORS[which]


## What the icon under its battle card says.
static func effect(suit: Dictionary) -> Dictionary:
	var which := of(suit)
	if which == 0:
		return {}
	var more := ""
	var number := 0
	if which == REDLINE:
		number = clampi(int(suit.get("heat", 0)), 0, HOTTEST)
		more = "\n+%d%% damage right now." % roundi(number * HEAT * 100.0)
	elif which == ULTRAVIOLET:
		var seen: PackedStringArray = []
		for track: Variant in suit.get("seen", []):
			seen.append(ToonLoadout.TRACK_NAMES[int(track)])
		more = "\nHalf damage this round: %s." % (", ".join(seen) if not seen.is_empty() else "none")
	return {"kind": KINDS[which], "title": NAMES[which], "text": ABOUT[which] + more, "color": ink(which), "number": number, "art": null}
