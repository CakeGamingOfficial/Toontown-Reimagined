extends RefCounted

## Everything a party can have, where it fits on the grounds, and what it costs. The planner,
## the party screens and the district all read it here, so they always agree.
##
## A layout is one line of text: kind:id:x:y:w:h for each piece, with commas between them.
## The kind is "a" for an activity and "d" for a decoration.

const BASE := 100
const LENGTH := 1800.0
const MOST := 20
const GUESTS := 100
## PartyRefundPercentage.
const REFUND := 0.95
## How far ahead a party can be planned.
const AHEAD := 28 * 86400
const COLS := 18
const ROWS := 15
const CLOCK := 7
const PICTURES := "res://assets/parties/pictures/%s_%d.png"
const MASK: PackedStringArray = [
	"000000111110000000",
	"000001111111000000",
	"000011111111100000",
	"011111111111110000",
	"011111111111111111",
	"111111111111111111",
	"111111111111111111",
	"111111111111111111",
	"111111111111111111",
	"011111111111111111",
	"001111111111111110",
	"000111111111111100",
	"000111111111111100",
	"000011111111111000",
	"000001111111111000",
]
const THEMES: PackedStringArray = ["Birthday", "Star", "Flower", "Racing", "ValenToons", "Victory", "Winter"]
const TINTS: Array[Color] = [
	Color(1.0, 0.55, 0.12), Color(0.16, 0.53, 0.9), Color(0.3, 0.72, 0.3), Color(0.92, 0.25, 0.2),
	Color(0.95, 0.36, 0.6), Color(0.58, 0.4, 0.9), Color(0.1, 0.66, 0.78),
]
## Two of these can't be at the same party.
const PAIRS: Array[Array] = [[0, 8], [4, 9], [15, 16], [17, 18]]
## The one a theme has in place of the everyday one.
const SWAPS: Dictionary = {
	"Winter": {2: 13, 3: 12, 10: 14},
	"ValenToons": {0: 17, 8: 18, 2: 19, 4: 15, 9: 16},
	"Victory": {2: 11},
}
## Parties that are ready to go. A theme swaps in its own pieces.
const READY: Array[Dictionary] = [
	{"name": "Empty Grounds", "words": "Start with only the Party Clock.", "layout": "a:7:8:7:1:1"},
	{"name": "Little Party", "words": "Music, a trampoline and a cannon.", "layout": "a:7:8:7:1:1,a:0:8:4:1:1,a:2:5:6:2:2,a:1:11:6:1:1,d:3:8:10:1:1,d:5:7:10:1:1,d:0:6:4:1:1,d:0:10:4:1:1"},
	{"name": "Dance Party", "words": "A big dance floor and 40 songs.", "layout": "a:7:8:7:1:1,a:8:8:4:1:1,a:9:9:11:3:3,d:1:5:8:1:1,d:1:12:8:1:1,d:8:6:4:1:1,d:8:10:4:1:1,d:6:6:11:1:1,d:6:12:11:1:1"},
	{"name": "Game Day", "words": "Catch, Cog-O-War and Tug-of-War.", "layout": "a:7:8:7:1:1,a:3:3:7:5:5,a:10:14:7:5:5,a:5:8:12:4:4,a:2:8:3:2:2,d:2:7:5:1:1,d:2:10:5:1:1"},
	{"name": "The Big Bash", "words": "A little of everything!", "layout": "a:7:8:6:1:1,a:3:3:7:5:5,a:10:14:7:5:5,a:5:5:12:4:4,a:9:11:12:3:3,a:8:8:11:1:1,a:2:8:2:2:2,a:1:6:2:1:1,a:1:11:2:1:1,a:6:8:9:4:2,d:3:9:6:1:1,d:4:6:4:1:1,d:7:10:4:1:1"},
]
## id, name, what an invitation calls it, what it is, cost, squares, how many, and what it is played as
const _ACTS: Array[Array] = [
	[10, "Cog-O-War", "Cog-O-War", "The team vs. team game of Cog splatting!", 300, 5, 5, 1, "cog"],
	[14, "Holiday Cog-O-War", "Holiday Cog-O-War", "The team vs. team game of Cog splattering!", 300, 5, 5, 1, "cog"],
	[3, "Party Catch", "Party Catch", "Catch fruit to win beans! Dodge those anvils!", 300, 5, 5, 1, "catch"],
	[12, "Present Catch", "Present Catch", "Catch presents to win beans! Dodge those anvils!", 300, 5, 5, 1, "catch"],
	[5, "Tug-of-War", "Party Tug-of-War", "Up to 4 on 4 Toon tugging craziness!", 200, 4, 4, 1, "tug"],
	[2, "Trampoline", "a Trampoline", "Collect jellybeans and bounce the highest!", 50, 2, 2, 8, "trampoline"],
	[19, "ValenToons Trampoline", "a ValenToons Trampoline", "Jump to your heart's content!", 50, 2, 2, 8, "trampoline"],
	[11, "Cog Trampoline", "a Cog Trampoline", "Jump on a Cog's face!", 50, 2, 2, 8, "trampoline"],
	[13, "Holiday Trampoline", "a Holiday Trampoline", "Jump if you love winter holidays!", 50, 2, 2, 8, "trampoline"],
	[1, "Cannon", "Party Cannons", "Fire yourself out of the cannon and into fun!", 50, 1, 1, 10, "cannon"],
	[4, "Dance Floor, 10 Moves", "a 10 move Dance Floor", "Show off all 10 of your moves, Toon style!", 100, 3, 3, 1, "dance"],
	[9, "Dance Floor, 20 Moves", "a 20 move Dance Floor", "Show off all 20 of your moves, Toon style!", 200, 3, 3, 1, "dance"],
	[15, "Valen Dance, 10 Moves", "a 10 move ValenToons Dance Floor", "Get your ValenToon groove on!", 100, 3, 3, 1, "dance"],
	[16, "Valen Dance, 20 Moves", "a 20 move ValenToons Dance Floor", "Get your ValenToon groove on!", 200, 3, 3, 1, "dance"],
	[0, "Jukebox, 20 Songs", "a 20 song Jukebox", "Listen to music with your own 20 song jukebox!", 50, 1, 1, 1, "jukebox"],
	[8, "Jukebox, 40 Songs", "a 40 song Jukebox", "Listen to music with your own 40 song jukebox!", 100, 1, 1, 1, "jukebox"],
	[17, "Valen Jukebox, 20", "a 20 song ValenToons Jukebox", "Nothing sets the mood like music!", 50, 1, 1, 1, "jukebox"],
	[18, "Valen Jukebox, 40", "a 40 song ValenToons Jukebox", "Nothing sets the mood like music!", 100, 1, 1, 1, "jukebox"],
	[6, "Fireworks", "Party Fireworks", "Launch your very own fireworks show!", 200, 4, 2, 1, "fireworks"],
	[7, "Party Clock", "a Party Clock", "Counts down the time left in your party.", 100, 1, 1, 1, "clock"],
]
## id, name, what it is, cost, squares each way
const _DECOR: Array[Array] = [
	[0, "Balloon Anvil", "Try to keep the fun from floating away!", 10, 1],
	[1, "Party Stage", "Balloons, stars, what else could you want?", 25, 1],
	[2, "Party Bow", "Wrap up the fun!", 10, 1],
	[3, "Cake", "Delicious.", 10, 1],
	[4, "Party Castle", "A Toon's home is his castle.", 25, 1],
	[5, "Gift Pile", "Gifts for every Toon!", 10, 1],
	[6, "Streamer Horn", "This horn is a hoot! Streamers!", 10, 1],
	[7, "Party Gate", "Multi-colored and crazy!", 25, 1],
	[8, "Noise Makers", "Tweeeeet!", 10, 1],
	[9, "Pinwheel", "Colorful twirling for everyone!", 10, 1],
	[10, "Gag Globe", "Gag and star globe designed by Olivea", 25, 1],
	[11, "Bean Banner", "A Jellybean banner designed by Cassidy", 25, 1],
	[12, "Gag Cake", "A topsy-turvy gag cake designed by Felicia", 25, 1],
	[13, "Cupid's Heart", "Ready... Aim... ValenToons!", 25, 1],
	[14, "Candy Hearts Banner", "Who doesn't love candy hearts?", 25, 1],
	[15, "Flying Heart", "This heart is getting carried away!", 25, 1],
	[16, "Victory Bandstand", "All our new friends are ready to dance!", 25, 2],
	[17, "Victory Banner", "Not just a normal banner!", 25, 1],
	[18, "Confetti Cannons", "BOOM! Confetti! Fun!", 25, 1],
	[19, "Cog & Doodle", "Ouch! That's gotta hurt.", 25, 1],
	[20, "Cog Flappy Man", "A Cog full of hot air, what a shock!", 25, 1],
	[21, "Cog Ice Cream", "A Cog looking his best.", 25, 1],
	[22, "CogCicle", "A Cog looking his holiday best.", 25, 1],
	[23, "Holiday Bandstand", "Everyone loves a Holiday Party!", 25, 2],
	[24, "Chilly Cog", "Ouch! That's gotta hurt.", 25, 1],
	[25, "Snowman", "So cool, he's hot!", 25, 1],
	[26, "SnowDoodle", "His only trick is being cold!", 25, 1],
	[27, "ValenToons Anvil", "We've got your heart on a string!", 10, 1],
]
const _DECOR_LIMIT := 5

static var _rows: Array[Dictionary] = []
static var _pictures: Dictionary = {}


## Every piece, activities first.
static func rows() -> Array[Dictionary]:
	if _rows.is_empty():
		for act: Array in _ACTS:
			_rows.append({"kind": "a", "id": act[0], "name": act[1], "invite": act[2], "words": act[3], "cost": act[4], "w": act[5], "h": act[6], "limit": act[7], "station": act[8]})
		for decor: Array in _DECOR:
			_rows.append({"kind": "d", "id": decor[0], "name": decor[1], "invite": "", "words": decor[2], "cost": decor[3], "w": decor[4], "h": decor[4], "limit": _DECOR_LIMIT, "station": ""})
	return _rows


static func row(kind: String, id: int) -> Dictionary:
	for found: Dictionary in rows():
		if int(found["id"]) == id and String(found["kind"]) == kind:
			return found
	return {}


static func picture(kind: String, id: int) -> Texture2D:
	var path := PICTURES % [kind, id]
	if not _pictures.has(path):
		_pictures[path] = load(path) if ResourceLoader.exists(path) else null
	return _pictures[path]


static func tint(theme: String) -> Color:
	return TINTS[maxi(THEMES.find(theme), 0)]


## Whether the planner has this for the theme. A season that is on brings its own too.
static func offered(piece: Dictionary, seasons: Array) -> bool:
	var id := int(piece["id"])
	if String(piece["kind"]) == "a":
		var own := false
		for theme: String in SWAPS:
			if (SWAPS[theme] as Dictionary).values().has(id):
				own = true
				if seasons.has(theme):
					return true
			elif seasons.has(theme) and (SWAPS[theme] as Dictionary).has(id):
				return false
		return not own
	if id >= 16 and id <= 21:
		return seasons.has("Victory")
	if id >= 22 and id <= 26:
		return seasons.has("Winter")
	if id == 13 or id == 14 or id == 15 or id == 27:
		return seasons.has("ValenToons")
	if id == 0:
		return not seasons.has("ValenToons")
	if id == 11:
		return not seasons.has("ValenToons") and not seasons.has("Victory")
	return true


## The squares a piece is on. Even sizes sit to the right of and above their own square.
static func covers(x: int, y: int, w: int, h: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for down: int in h:
		for right: int in w:
			cells.append(Vector2i(x - floori((w - 1) / 2.0) + right, y - floori(h / 2.0) + down))
	return cells


static func open(cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < ROWS and cell.x >= 0 and cell.x < COLS and MASK[cell.y][cell.x] == "1"


static func fits(pieces: Array, piece: Dictionary, x: int, y: int) -> bool:
	var taken: Dictionary = {}
	for other: Dictionary in pieces:
		if not is_same(other, piece):
			for cell: Vector2i in covers(other["x"], other["y"], other["w"], other["h"]):
				taken[cell] = true
	for cell: Vector2i in covers(x, y, piece["w"], piece["h"]):
		if not open(cell) or taken.has(cell):
			return false
	return true


static func pack(pieces: Array) -> String:
	var lines := PackedStringArray()
	for piece: Dictionary in pieces:
		lines.append("%s:%d:%d:%d:%d:%d" % [piece["kind"], piece["id"], piece["x"], piece["y"], piece["w"], piece["h"]])
	return ",".join(lines)


## The pieces of a layout, or nothing at all if any of it is wrong.
static func unpack(layout: String) -> Array[Dictionary]:
	var pieces: Array[Dictionary] = []
	for line: String in layout.split(",", false):
		var bits := line.split(":")
		var found := row(bits[0], bits[1].to_int()) if bits.size() == 6 else {}
		if found.is_empty() or pieces.size() > 210:
			return []
		var piece := found.duplicate()
		piece["x"] = bits[2].to_int()
		piece["y"] = bits[3].to_int()
		if not fits(pieces, piece, piece["x"], piece["y"]) or count(pieces, piece) >= int(piece["limit"]):
			return []
		for pair: Array in PAIRS:
			if String(piece["kind"]) == "a" and pair.has(int(piece["id"])):
				for other: Dictionary in pieces:
					if String(other["kind"]) == "a" and pair.has(int(other["id"])):
						return []
		pieces.append(piece)
	if not pieces.any(func(piece: Dictionary) -> bool: return String(piece["kind"]) == "a" and int(piece["id"]) == CLOCK):
		return []
	return pieces


static func count(pieces: Array, piece: Dictionary) -> int:
	return pieces.filter(func(other: Dictionary) -> bool: return other["id"] == piece["id"] and other["kind"] == piece["kind"]).size()


static func cost(pieces: Array) -> int:
	var sum := 0
	for piece: Dictionary in pieces:
		sum += int(piece["cost"])
	return sum


## A layout with the theme's own pieces in place of the everyday ones.
static func themed(layout: String, theme: String) -> Array[Dictionary]:
	var swap: Dictionary = SWAPS.get(theme, {})
	var pieces := unpack(layout)
	for index: int in pieces.size():
		var piece := pieces[index]
		if String(piece["kind"]) == "a" and swap.has(int(piece["id"])):
			var other := row("a", int(swap[int(piece["id"])])).duplicate()
			other["x"] = piece["x"]
			other["y"] = piece["y"]
			pieces[index] = other
	return pieces


## The activities of a party, each one once, for its pictures and invitation.
static func highlights(layout: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for piece: Dictionary in unpack(layout):
		if String(piece["kind"]) == "a" and int(piece["id"]) != CLOCK and count(found, piece) == 0:
			found.append(piece)
	return found


static func summary(layout: String) -> String:
	var names := PackedStringArray()
	for piece: Dictionary in highlights(layout):
		names.append(String(piece["name"]).get_slice(",", 0))
	return "A Party Clock" if names.is_empty() else ", ".join(names)


static func key_of(party: Dictionary) -> String:
	return "%d-%d" % [int(party.get("av", 0)), int(float(party.get("start", 0.0)))] if not party.is_empty() else ""
