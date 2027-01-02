class_name CogGallery
extends Control

## SuitPage. Five departments, eight cogs each, in suitHeadTypes order. The first tab shows
## all forty, and each department has a tab with bigger cards and facts about one cog.
## A defeat fills in the head, the name, and "n of quota". The first quota turns the card
## olive and gives it a star, and the second turns it gold with two. The radar wakes once
## every cog in that department has reached the first quota, and the building count wakes
## at the second. The leaked CogPageManagerAI.toonKilledCogs is a stub, so the unlock
## follows those gallery tiers. A click counts the street the toon is standing on.
## A summons mark sits on a cog you have already met when you hold a summons for it.
## The last tab is for the Chairman's Henchmen: all forty in black suits, with counts, goals and
## Laff points of their own.
## Under its eight cogs, each department has a row for its mini-bosses and the big boss they work for.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _SAVE := "user://cog_gallery.json"
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _RULES := preload("res://scenes/cogs/cog_rules.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _PARTS := preload("res://scenes/shticker/dev_parts.gd")
const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _COG_LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const _HENCHMEN := preload("res://scenes/cogs/henchmen.gd")
const _DEPTS: PackedStringArray = ["c", "l", "m", "s", "p"]
const _DEPT_NAMES: PackedStringArray = ["Bossbots", "Lawbots", "Cashbots", "Sellbots", "Protobots"]
const _DEPT_ONE: PackedStringArray = ["Bossbot", "Lawbot", "Cashbot", "Sellbot", "Protobot"]
const _ALL_TINT := Color(0.62, 0.45, 0.36)
const _OLIVE := Color(0.62, 0.72, 0.3)
const _SILVER := Color(0.82, 0.86, 0.92)
## The tab that shows all forty cogs.
const _ALL := -1
## The tab of the Chairman's Henchmen, after the departments.
const _HENCH := 5
const _HENCH_TINT := Color(0.46, 0.4, 0.3)
## Goes before a Cog's code to count it as a Henchman.
const _HENCH_KEY := "hm_"
const _HENCH_ICON := preload("res://assets/gui/achievements/tophat.svg")
## SuitPage.RADAR_DELAY. Each cog in the row appears 0.2 seconds after the last.
const _RADAR_DELAY := 0.2

const _CODES: PackedStringArray = [
	"f", "p", "ym", "mm", "ds", "hh", "cr", "tbc",
	"bf", "b", "dt", "ac", "bs", "sd", "le", "bw",
	"sc", "pp", "tw", "bc", "nc", "mb", "ls", "rb",
	"cc", "tm", "nd", "gh", "ms", "tf", "m", "mh",
	"rd", "td", "lr", "bt", "te", "ts", "tk", "cl",
]
const _NAMES: PackedStringArray = [
	"Flunky", "Pencil Pusher", "Yesman", "Micromanager",
	"Downsizer", "Head Hunter", "Corporate Raider", "The Big Cheese",
	"Bottom Feeder", "Bloodsucker", "Double Talker", "Ambulance Chaser",
	"Back Stabber", "Spin Doctor", "Legal Eagle", "Big Wig",
	"Short Change", "Penny Pincher", "Tightwad", "Bean Counter",
	"Number Cruncher", "Money Bags", "Loan Shark", "Robber Baron",
	"Cold Caller", "Telemarketer", "Name Dropper", "Glad Hander",
	"Mover & Shaker", "Two-Face", "The Mingler", "Mr. Hollywood",
	"Rough Draft", "Test Dummy", "Lab Rat", "Beta Tester",
	"Trial and Error", "Test Subject", "Think Tank", "Classified",
]
const _QUOTA_0: PackedInt32Array = [30, 25, 20, 15, 10, 5, 2, 1]
const _QUOTA_1: PackedInt32Array = [45, 40, 35, 30, 25, 20, 15, 10]
## For a Henchman, who turns up in fewer places: the four small Cogs, then the four big ones.
const _HENCH_QUOTAS: Array[Vector2i] = [Vector2i(3, 5), Vector2i(5, 10)]
## Saved beside the counts: the departments whose Laff point was given.
const _LAFF_KEY := "laff_given"
const _HENCH_LAFF_KEY := "hm_laff_given"

## Every boss, the big one of each department first. "id" is its count in the save file, and never the code of a Cog. "levels"
## is from the lowest one Toon can meet to the highest four can, as the boards in cog_hq roll
## them. "codes" are the Cogs it can be, and the first one poses for the picture. A big boss
## has a "model" of its own and no levels, and "code" is its room's name in dept_boss.gd.
## Cogs with the same job in different places share one entry, and "places" lists them all.
const _BOSSES: Array[Dictionary] = [
	{
		"id": "boss_ceo", "dept": "c", "name": "The C.E.O.", "full": "Chief Executive Officer", "place": "Bossbot HQ", "code": "ceo",
		"model": "bossbot_ceo_body", "about": "Serve his Cogs their dinner, then stop him with seltzer and golf balls.", "tip": "He leaves behind Pink Slips.",
	},
	{
		"id": "boss_cj", "dept": "l", "name": "Chief Justice", "full": "Chief Justice", "place": "Lawbot HQ", "code": "cj",
		"model": "lawbot_cj", "about": "Throw evidence at the scales until they tip in the Toons' favor.", "tip": "He leaves behind Cog Summons.",
	},
	{
		"id": "boss_cfo", "dept": "m", "name": "The C.F.O.", "full": "Chief Financial Officer", "place": "Cashbot HQ", "code": "cfo",
		"model": "cashbot_boss", "about": "Pick up safes and stunned Goons with the cranes, and drop them on him.", "tip": "He leaves behind a Unite.",
	},
	{
		"id": "boss_vp", "dept": "s", "name": "The V.P.", "full": "Senior V.P.", "place": "Sellbot HQ", "code": "vp",
		"model": "sellbot_vp", "about": "Get pies from the caged Toon, stun him, and push him off the roof.", "tip": "The rescued Toon gives you an SOS card.",
	},
	{
		"id": "boss_crd", "dept": "p", "name": "The C.R.D.", "full": "Chief Research Director", "place": "Protobot HQ", "code": "crd",
		"model": "protobot_crd", "about": "Break the machines, then throw paint that matches the color of the shield.", "tip": "You take home a Prototype.",
	},
	{
		"id": "boss_president", "dept": "c", "name": "Club President", "place": "Cog Golf Courses", "outfit": _OUTFITS.PRESIDENT,
		"codes": ["tbc", "hh", "cr", "ds"], "levels": Vector2i(8, 19), "move": "Mulligan",
		"about": "Once a battle, he brings back the first Cog you beat with half its health.", "tip": "Lure him and he can't swing.",
	},
	{
		"id": "boss_clerk", "dept": "l", "name": "Office Clerk", "place": "D.A. Offices", "outfit": _OUTFITS.CLERK,
		"codes": ["bw", "le", "sd", "bs"], "levels": Vector2i(8, 18), "move": "Denied!",
		"about": "He stamps one Gag track each round, and nobody can use it in the next one.", "tip": "Lure him and he misses his stamp.",
	},
	{
		"id": "boss_supervisor", "dept": "m", "name": "Mint Supervisor", "place": "Cashbot Mints", "outfit": _OUTFITS.SUPERVISOR,
		"codes": ["rb", "mb", "nc", "ls", "bc", "tw", "pp", "sc"], "levels": Vector2i(7, 17), "move": "Coin Shield",
		"about": "Coins soak up your hits. After two rounds, any left over heal all of his Cogs.", "tip": "Knock out the coins before he spends them.",
	},
	{
		"id": "boss_foreman", "dept": "s", "name": "Factory Foreman", "place": "Sellbot Factories", "outfit": _OUTFITS.FOREMAN,
		"codes": ["mh", "ms", "tf", "m", "gh", "nd", "tm", "cc"], "levels": Vector2i(6, 16), "move": "Overtime!",
		"about": "Each round he picks one of his Cogs to hit half as hard again.", "tip": "Lure or beat the Cog with the clock.",
	},
	{
		"id": "boss_groundbreaker", "dept": "s", "name": "The Groundbreaker", "place": "Oak Street", "outfit": _OUTFITS.GROUNDBREAKER,
		"codes": ["gh"], "levels": Vector2i(7, 7), "move": "Dig In!",
		"about": "In his trench he takes half damage. At half health he calls in a wrecking ball.", "tip": "Squirt washes him out.",
	},
	{
		"id": "boss_warden", "dept": "p", "name": "Lab Warden", "place": "Protobot Labs", "outfit": _OUTFITS.WARDEN,
		"places": ["Concept Lab, Blueprint Hall,", "Prototype Works and Test Chamber"],
		"codes": ["tk", "te", "ts", "cl"], "levels": Vector2i(9, 20), "move": "v2.0 Upgrade", "about": _UPGRADE, "tip": _UPGRADE_TIP,
	},
	{
		"id": "boss_auditor", "dept": "m", "name": "The Night Auditor", "place": "Sleep Street", "outfit": _OUTFITS.AUDITOR,
		"codes": ["ls"], "levels": Vector2i(10, 10), "move": "Past Due!",
		"about": "He hands out bills, and collects if they aren't paid. At half health he turns off the lights.", "tip": "If you get a bill, hit him to pay it off.",
	},
	{
		"id": "boss_abominable", "dept": "l", "name": "The Abominable Lawbot", "place": "Sleet Street", "outfit": _OUTFITS.LAWBOT,
		"codes": ["bw"], "levels": Vector2i(11, 11), "move": "Freeze Order!",
		"about": "He covers Cogs in ice, and they take half damage. At half health he starts to blow blizzards.", "tip": "Two different gag tracks crack the ice.",
	},
	{
		"id": "boss_branch", "dept": "c", "name": "The Branch Manager", "place": "Pancake Pass", "outfit": _OUTFITS.MANAGER,
		"codes": ["cr"], "levels": Vector2i(11, 11), "move": "You Do It!",
		"about": "A helper with his yellow note takes half of his damage. At half health he starts to cut down trees.", "tip": "Hit him hard to make him drop the saw.",
	},
	{
		"id": "boss_blanket", "dept": "c", "name": "The Wet Blanket", "place": "Toon Hall", "outfit": _OUTFITS.BLANKET,
		"codes": ["cr"], "levels": Vector2i(12, 12), "move": "Damp Squib!",
		"about": "He soaks your gag tracks, and they do half damage. At half health he pours cold baths on everyone.", "tip": "Hit him with Sound or Drop to tip the bath on him.",
	},
	{
		"id": "boss_pressure", "dept": "m", "name": "The Pressure Point", "place": "Pipeline Pass", "outfit": _OUTFITS.PRESSURE,
		"codes": ["rb"], "levels": Vector2i(13, 13), "move": "Under Pressure!",
		"about": "His gauge goes up every round. When it is full, steam hits everyone. At half health a pipe bursts.", "tip": "Squirt cools him down. Squirt him when he is red hot and he cracks!",
	},
	{
		"id": "boss_sweep", "dept": "c", "name": "The Clean Sweep", "place": "Pipeline Pass", "outfit": _OUTFITS.SWEEP,
		"codes": ["hh"], "levels": Vector2i(14, 14), "move": "Swept Together!",
		"about": "Beaten Cogs leave dust, and he sweeps the dust into new Cogs. At half health he empties his vacuum.", "tip": "Squirt washes dust away. Sound blows it up his mustache, and he sneezes!",
	},
	{
		"id": "boss_lockout", "dept": "l", "name": "The Lockout", "place": "Pipeline Pass", "outfit": _OUTFITS.LOCKOUT,
		"codes": ["bw"], "levels": Vector2i(15, 15), "move": "Under Lock and Key!",
		"about": "He padlocks your gag tracks, and they stay locked. At half health he closes two at a time.", "tip": "Every padlock shows the gag that opens it. Open all of them, and he loses his keys!",
	},
	{
		"id": "boss_critic", "dept": "l", "name": "The Critic", "place": "Tenor Terrace", "outfit": _OUTFITS.CRITIC,
		"codes": ["bw"], "levels": Vector2i(9, 9), "move": "Final Verdict!",
		"about": "He judges six acts, then joins in. A bad review halves a Toon's damage.", "tip": "Put on a good show. Toon-Up cures a bad review.",
	},
	{
		"id": "boss_metronome", "dept": "p", "name": "The Metronome", "place": "Alto Avenue", "outfit": _OUTFITS.METRONOME,
		"codes": ["cl"], "levels": Vector2i(8, 8), "move": "Keep the Beat",
		"about": "The same gag track twice in a row does half damage. At half health he plays loud notes.", "tip": "Swap tracks, and lure him to stop the note.",
	},
	{
		"id": "boss_mastermind", "dept": "p", "name": "The Mastermind", "place": "Pitchfork Place", "outfit": _OUTFITS.MASTERMIND,
		"codes": ["mt"], "levels": Vector2i(12, 12), "move": "Called It!",
		"about": "He calls the gag track a Toon will use, and it does half damage. He grows Cogs in tubes and makes storms.", "tip": "Do what he does not expect! Any hit pops a tube.",
	},
]
const _UPGRADE := "Draws up plans for a regular Cog. Two rounds later, it turns into a v2.0."
const _UPGRADE_TIP := "Lure or beat that Cog to stop it."

# The page opens on the tab it was left on.
static var _tab := _ALL

var _page := Vector2.ZERO
var _px := 14
var _chosen: Array[int] = [0, 8, 16, 24, 32, 0]
var _tabs: Array[Control] = []
var _back := Control.new()
var _cards: Array[CogCard] = []
var _hench_cards: Array[CogCard] = []
var _hench_waiting: Array[int] = []
var _posing := false
var _facts := Facts.new()
var _foot := Foot.new()
var _radar := _FORM.Push.new("Cog Radar", _FORM.GREEN)
var _summon := _FORM.Push.new("Summon", _FORM.RED)
var _defeats: Dictionary = {}
var _heads: Dictionary = {}
var _waiting: Array[int] = []
var _boss_cards: Array[BossCard] = []
## Which of _BOSSES the facts are about on each tab, or -1 for a regular cog.
var _boss_chosen: Array[int] = [-1, -1, -1, -1, -1, -1]
var _boss_title := Control.new()
var _boss_waiting: Array[int] = []
var _summon_dialog: Control
var _summon_index := -1
var _radar_on: Array[bool] = [false, false, false, false, false]
var _scanning: Array[bool] = [false, false, false, false, false]
var _cog_ready: Array[bool] = [false, false, false, false, false]
var _bldg_ready: Array[bool] = [false, false, false, false, false]
var _scan_id: Array[int] = [0, 0, 0, 0, 0]
var _building_count: Array[int] = [-1, -1, -1, -1, -1]


static func _star(on: CanvasItem, hub: Vector2, by: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for step: int in 10:
		points.append(hub + Vector2.UP.rotated(float(step) * PI / 5.0) * (by if step % 2 == 0 else by * 0.48))
	on.draw_colored_polygon(points, tint)
	points.append(points[0])
	on.draw_polyline(points, _FORM.INK, maxf(by * 0.16, 1.0), true)


## A picture cut to a circle, so the shoulders end at the rim.
static func _round(on: CanvasItem, picture: Texture2D, hub: Vector2, by: float, tint: Color) -> void:
	var points := PackedVector2Array()
	var spots := PackedVector2Array()
	for step: int in 48:
		var way := Vector2.UP.rotated(float(step) * TAU / 48.0)
		points.append(hub + way * by)
		spots.append(Vector2(0.5, 0.5) + way * 0.5)
	on.draw_colored_polygon(points, tint, spots, picture)


## 0 before the first quota, 1 after it, and 2 after the second.
static func _tier(index: int, count: int, henchman := false) -> int:
	var goals := _goals(index, henchman)
	if count >= goals.y:
		return 2
	return 1 if count >= goals.x else 0


static func _goal(index: int, count: int, henchman := false) -> int:
	var goals := _goals(index, henchman)
	return goals.x if _tier(index, count, henchman) == 0 else goals.y


static func _goals(index: int, henchman: bool) -> Vector2i:
	if henchman:
		return _HENCH_QUOTAS[0 if index % 8 < _COG_LEVELS.LOW_TIERS else 1]
	return Vector2i(_QUOTA_0[index % 8], _QUOTA_1[index % 8])


## One cog. A small one is a picture and a count, and a big one has a bar too.
class CogCard extends _FORM.Press:
	var index := 0
	var count := 0
	var head: Texture2D
	var held := false
	var big := false
	var chosen := false
	## How many are on this street, or -1 while the radar is off.
	var present := -1
	var henchman := false

	func _draw() -> void:
		if size.y < 8.0:
			return
		var seen := count > 0
		var tier := CogGallery._tier(index, count, henchman)
		var edge := tint
		if tier == 2:
			edge = _ART.GOLD
		elif tier == 1:
			edge = _OLIVE
		elif not seen:
			edge = tint.lerp(_FORM.GREY, 0.6)
		var area := Rect2(1.5, 1.5, size.x - 3.0, size.y - 4.5)
		var bend := minf(size.y * 0.14, 12.0)
		_ART.blob(self, Rect2(area.position + Vector2(0.0, 2.5), area.size), bend, edge.darkened(0.5), edge.darkened(0.5))
		var low := edge.lightened(0.35 if seen else 0.62)
		_ART.shape(self, area, bend, low.lightened(0.6), _FORM.YELLOW.lightened(0.5) if lit() else low, edge.darkened(0.4), 1.8)
		if chosen:
			_ART.shape(self, area.grow(-2.0), bend, Color.TRANSPARENT, Color.TRANSPARENT, _FORM.YELLOW, 3.0)
		var face := ToonGui.suit_font()
		var middle := size.x * 0.5
		var room := area.size.x - 8.0
		var letters := px if big else int(px * 0.78)
		if not seen:
			_ART.write(self, "???", Vector2(middle, size.y * 0.14), letters, room, Color(_FORM.INK, 0.7), Color.TRANSPARENT, 0, 0.5, face)
			_ART.write(self, "?", Vector2(middle, size.y * 0.56), int(size.y * 0.46), room, edge.lightened(0.1), edge.darkened(0.35), int(size.y * 0.07))
			return
		var side := size.y * (0.53 if big else 0.54)
		var hub := Vector2(middle, size.y * (0.46 if big else 0.5))
		if head != null:
			draw_texture_rect(head, Rect2(hub - Vector2.ONE * side * 0.5 + Vector2(side * 0.04, side * 0.04), Vector2.ONE * side), false, Color(0.0, 0.0, 0.0, 0.3))
			draw_texture_rect(head, Rect2(hub - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
		_ART.write(self, _NAMES[index], Vector2(middle, size.y * (0.11 if big else 0.13)), letters, room, _FORM.INK, Color.TRANSPARENT, 0, 0.5, face)
		var star := size.y * (0.075 if big else 0.1)
		for at: int in tier:
			CogGallery._star(self, Vector2(area.position.x + star * 1.7, size.y * (0.3 + 0.2 * float(at))), star, _SILVER if at == 0 else _ART.GOLD)
		if held:
			var mark := Vector2(area.end.x - star * 1.9, size.y * 0.32)
			draw_circle(mark, star * 1.35, _FORM.INK, true, -1.0, true)
			draw_circle(mark, star * 1.1, _FORM.RED, true, -1.0, true)
			_ART.write(self, "!", mark, int(star * 1.9), star * 2.0, Color.WHITE)
		var goal := CogGallery._goal(index, count, henchman)
		var words := "%d of %d" % [count, goal]
		var ink := _FORM.INK
		if present >= 0:
			words = "%d present" % present
			ink = _FORM.RED.darkened(0.35)
		if big:
			var tube := Rect2(area.position.x + 9.0, size.y * 0.77, area.size.x - 18.0, size.y * 0.055)
			_ART.bar(self, tube, float(count) / float(goal), 0.0, _FORM.GREEN if tier < 2 else _ART.GOLD)
		_ART.write(self, words, Vector2(middle, size.y * 0.89), letters, room, ink, Color.TRANSPARENT, 0, 0.5, face)


## One boss or mini-boss. Its name is always there, but its picture stays dark until it is beaten.
class BossCard extends _FORM.Press:
	var boss := 0
	var count := 0
	var head: Texture2D
	var chosen := false

	func _draw() -> void:
		if size.y < 8.0:
			return
		var about := _BOSSES[boss]
		var seen := count > 0
		var edge := tint if seen else tint.lerp(_FORM.GREY, 0.6)
		var area := Rect2(1.5, 1.5, size.x - 3.0, size.y - 4.5)
		var bend := minf(size.y * 0.14, 12.0)
		_ART.blob(self, Rect2(area.position + Vector2(0.0, 2.5), area.size), bend, edge.darkened(0.5), edge.darkened(0.5))
		var low := edge.lightened(0.25 if seen else 0.55)
		_ART.shape(self, area, bend, low.lightened(0.6), _FORM.YELLOW.lightened(0.5) if lit() else low, _ART.GOLD.darkened(0.15) if seen else edge.darkened(0.4), 2.4)
		if chosen:
			_ART.shape(self, area.grow(-2.0), bend, Color.TRANSPARENT, Color.TRANSPARENT, _FORM.YELLOW, 3.0)
		var face := ToonGui.suit_font()
		var beaten := CogGallery._beaten(count)
		# With several in a row there is no room for words beside the picture.
		var wide := size.x > size.y * 2.5
		var side := size.y * (0.8 if wide else 0.54)
		var hub := Vector2(area.position.x + side * 0.62, size.y * 0.49) if wide else size * Vector2(0.5, 0.49)
		_ART.medal(self, hub, side * 0.5, edge, null, 0.1)
		if head != null:
			CogGallery._round(self, head, hub, side * 0.41, Color.WHITE if seen else Color(0.0, 0.0, 0.0, 0.62))
		if wide:
			var left := area.position.x + side * 1.2
			var room := area.end.x - left - 8.0
			_ART.write(self, String(about["name"]), Vector2(left, size.y * 0.27), int(px * 1.15), room, _FORM.INK, Color.TRANSPARENT, 0, 0.0, face)
			_ART.fit(self, String(about["place"]), Vector2(left, size.y * 0.51), px, room, _FORM.INK, 0.0)
			_ART.fit(self, beaten, Vector2(left, size.y * 0.73), px, room, _FORM.GREEN.darkened(0.45) if seen else Color(_FORM.INK, 0.65), 0.0)
			return
		var narrow := area.size.x - 8.0
		_ART.write(self, String(about["name"]), Vector2(size.x * 0.5, size.y * 0.14), int(px * 0.88), narrow, _FORM.INK, Color.TRANSPARENT, 0, 0.5, face)
		var place := String(about["place"])
		var letters := int(px * 0.88)
		var across := ToonGui.font().get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		_ART.write(self, place, Vector2(size.x * 0.5, size.y * 0.85), int(letters * minf(narrow / maxf(across, 1.0), 1.0)), narrow, _FORM.INK)


## What the toon knows about the chosen cog.
class Facts extends Control:
	var index := 0
	var count := 0
	var head: Texture2D
	var tint := _ALL_TINT
	var px := 14
	var foot := 0.0
	## Which of _BOSSES this is about, or -1 for a regular cog.
	var boss := -1
	var henchman := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Draws each of these paragraphs, smaller if the card has no room for them.
	func _tell(parts: Array[Array], y: float, room: float) -> void:
		var letters := px
		var rows: Array[Array] = []
		while true:
			rows.clear()
			for part: Array in parts:
				for line: String in ToonGui.wrap_words(ToonGui.font(), String(part[0]), letters, room).split("\n"):
					rows.append([line, part[1]])
			if letters <= 7 or y + float(rows.size()) * letters * 1.3 < size.y - 8.0:
				break
			letters -= 1
		for row: Array in rows:
			_ART.fit(self, String(row[0]), Vector2(size.x * 0.5, y), letters, room, row[1])
			y += letters * 1.3

	func _draw_boss() -> void:
		var about := _BOSSES[boss]
		var middle := size.x * 0.5
		var room := size.x - 26.0
		var by := size.y * 0.15
		var seen := count > 0
		_ART.medal(self, Vector2(middle, by + 12.0), by, tint, null, 0.1)
		if head != null:
			CogGallery._round(self, head, Vector2(middle, by + 11.0), by * 0.81, Color.WHITE if seen else Color(0.0, 0.0, 0.0, 0.62))
		var y := by * 2.0 + 12.0 + px * 1.1
		var big := about.has("model")
		_ART.fit(self, String(about.get("full", about["name"])), Vector2(middle, y), int(px * 1.35), room, _FORM.INK)
		y += px * 1.35
		_ART.fit(self, "%s %s" % [_DEPT_ONE[_DEPTS.find(String(about["dept"]))], "Boss" if big else "Mini-Boss"], Vector2(middle, y), px, room, tint.darkened(0.45))
		y += px * 1.3
		var places: Array = about.get("places", ["Found at: %s" % String(about["place"])])
		for line: String in places:
			_ART.fit(self, line, Vector2(middle, y), px, room, _FORM.INK)
			y += px * 1.3
		var levels: Vector2i = about.get("levels", Vector2i.ZERO)
		var one := levels.x == levels.y
		if not big:
			_ART.fit(self, "Level %d" % levels.x if one else "Levels %d to %d" % [levels.x, levels.y], Vector2(middle, y), px, room, _FORM.INK)
			y += px * 1.3
		if seen and not big:
			var least := Cog.hp_for_level(levels.x)
			_ART.fit(self, "%d health" % least if one else "%d to %d health" % [least, Cog.hp_for_level(levels.y)], Vector2(middle, y), px, room, _FORM.INK)
			y += px * 1.3
		_ART.fit(self, CogGallery._beaten(count), Vector2(middle, y), px, room, _FORM.GREEN.darkened(0.45) if seen else Color(_FORM.INK, 0.65))
		y += px * 1.7
		draw_line(Vector2(12.0, y - px * 0.75), Vector2(size.x - 14.0, y - px * 0.75), Color(tint, 0.6), 2.0, true)
		y += px * 0.3
		if not seen:
			_tell([["Beat this boss once to learn how the battle goes and what you win." if big else "Beat this mini-boss once to learn its special move.", _FORM.INK]], y, room)
			return
		_tell([
			["The Battle" if big else "Special Move: %s" % String(about["move"]), tint.darkened(0.45)],
			[about["about"], _FORM.INK],
			[about["tip"], _FORM.GREEN.darkened(0.45)],
		], y, room)

	func _draw() -> void:
		if size.y < 8.0:
			return
		_ART.card(self, Rect2(Vector2.ZERO, size - Vector2(3.0, 5.0)), 14.0, tint, 4.0)
		if boss >= 0:
			_draw_boss()
			return
		var middle := size.x * 0.5
		var room := size.x - 22.0
		var by := size.y * 0.15
		var seen := count > 0
		@warning_ignore("integer_division")
		var dept := index / 8
		_ART.medal(self, Vector2(middle, by + 12.0), by, tint, head if seen and not henchman else null, 0.1)
		if seen and henchman and head != null:
			CogGallery._round(self, head, Vector2(middle, by + 11.0), by * 0.81, Color.WHITE)
		if not seen:
			_ART.write(self, "?", Vector2(middle, by + 12.0), int(by * 1.2), room, Color.WHITE, _FORM.INK, int(by * 0.16))
		var y := by * 2.0 + 12.0 + px * 1.1
		_ART.fit(self, _NAMES[index] if seen else "???", Vector2(middle, y), int(px * 1.35), room, _FORM.INK)
		y += px * 1.35
		if not seen:
			_ART.fit(self, "Mystery %s" % _DEPT_ONE[dept], Vector2(middle, y), px, room, Color(_FORM.INK, 0.75))
			y += px * 2.4
			if henchman:
				_ART.fit(self, _HENCHMEN.TITLE, Vector2(middle, y - px * 1.1), px, room, tint.darkened(0.45))
				y += px * 0.5
			for line: String in ["Defeat this Cog once", "to find out who it is,", "how strong it is and", "how it attacks."]:
				_ART.fit(self, line, Vector2(middle, y), px, room, _FORM.INK)
				y += px * 1.4
			return
		if henchman:
			_ART.fit(self, _HENCHMEN.TITLE, Vector2(middle, y), px, room, tint.darkened(0.45))
			y += px * 1.3
		var table := _RULES.attack_table(_CODES[index])
		var least := int(table.get("base", index % 8)) + 1
		var most := _COG_LEVELS.top_level(index % 8 + 1)
		_ART.fit(self, "%s, Levels %d to %d" % [_DEPT_ONE[dept], least, most], Vector2(middle, y), px, room, _FORM.INK)
		y += px * 1.3
		var health := Vector2i(Cog.hp_for_level(least), Cog.hp_for_level(most))
		if henchman:
			health = Vector2i(_HENCHMEN.health(health.x), _HENCHMEN.health(health.y))
		_ART.fit(self, "%d to %d health" % [health.x, health.y], Vector2(middle, y), px, room, _FORM.INK)
		y += px * 1.35
		var tier := CogGallery._tier(index, count, henchman)
		var goal := CogGallery._goal(index, count, henchman)
		_ART.bar(self, Rect2(16.0, y - px * 0.3, size.x - 34.0, px * 0.6), float(count) / float(goal), 0.0, _FORM.GREEN if tier < 2 else _ART.GOLD)
		y += px * 1.35
		var words := "Both stars earned!"
		if tier < 2:
			words = "%d more for %s star" % [goal - count, "a" if tier == 0 else "a second"]
		_ART.fit(self, words, Vector2(middle, y), px, room, _FORM.GREEN.darkened(0.45))
		y += px * 1.7
		var attacks: Array = table.get("attacks", [])
		_ART.fit(self, "Attacks", Vector2(13.0, y), px, room * 0.6, tint.darkened(0.4), 0.0)
		_ART.fit(self, "Damage", Vector2(size.x - 15.0, y), px, room * 0.4, tint.darkened(0.4), 1.0)
		y += px * 0.75
		draw_line(Vector2(12.0, y), Vector2(size.x - 14.0, y), Color(tint, 0.6), 2.0, true)
		y += px * 0.75
		var step := minf(px * 1.3, (size.y - 10.0 - foot - y) / maxf(float(attacks.size()), 1.0))
		var letters := mini(int(px * 0.92), int(step))
		for item: Variant in attacks:
			if not (item is Dictionary):
				continue
			var hits: Array = (item as Dictionary).get("hp", [])
			var reach := ""
			if not hits.is_empty():
				var low := int(hits.min())
				var high := maxi(int(hits.max()), _COG_LEVELS.hit(hits, most - least))
				reach = "%d" % low if low == high else "%d to %d" % [low, high]
			_ART.fit(self, String((item as Dictionary).get("name", "")).trim_suffix("!"), Vector2(13.0, y), letters, room * 0.68, _FORM.INK, 0.0)
			_ART.fit(self, reach, Vector2(size.x - 15.0, y), letters, room * 0.32, _FORM.INK, 1.0)
			y += step


## The line under the cards: how the collection is going, and what the radar found.
class Foot extends Control:
	var words := ""
	var note := ""
	## The Laff point for finishing, on the right.
	var prize := ""
	var won := false
	var full := 0.0
	var tint := _ALL_TINT
	var px := 14

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if size.y < 8.0:
			return
		_ART.fit(self, words, Vector2(4.0, size.y * 0.24), px, size.x * 0.52, _FORM.INK, 0.0)
		_ART.fit(self, prize, Vector2(size.x - 6.0, size.y * 0.24), px, size.x * 0.44, _FORM.GREEN.darkened(0.45) if won else _FORM.RED.darkened(0.25), 1.0)
		_ART.bar(self, Rect2(6.0, size.y * 0.49, size.x - 12.0, size.y * 0.13), full, 0.0, tint)
		_ART.fit(self, note, Vector2(4.0, size.y * 0.84), int(px * 0.92), size.x - 8.0, Color(_FORM.INK, 0.8), 0.0)


## A Henchman counts here as the Cog it is, and on the Henchmen's own tab.
static func note(cog: String, henchman := false) -> void:
	var code := _resolve(cog)
	if henchman and code != "":
		_raise([_HENCH_KEY + code], 1, ToonRoster.selected_index())
	_add_one(code)


## Counts a beaten mini-boss, from the outfit it wears and the Cog under it. The regular Cog
## it is made from is counted by `note` as always.
## Which one it was, such as "foreman", or empty for a Cog that is no boss.
static func note_mini_boss(outfit: String, code: String) -> String:
	for about: Dictionary in _BOSSES:
		if String(about.get("outfit", "")) == outfit:
			# No two bosses share an outfit, so a Cog left out of the list still counts.
			if not (about.get("codes", []) as Array).has(code):
				push_warning("The gallery's %s has no Cog %s." % [String(about["id"]), code])
			_add_one(String(about["id"]))
			return String(about["id"]).trim_prefix("boss_")
	return ""


## What the gallery says about the mini-boss "foreman", or empty when there is none.
static func mini_boss(id: String) -> Dictionary:
	for about: Dictionary in _BOSSES:
		if String(about["id"]) == "boss_" + id and about.has("outfit"):
			return about
	return {}


## The boss with this "id", or empty when there is none.
static func boss_of(id: String) -> Dictionary:
	for about: Dictionary in _BOSSES:
		if String(about["id"]) == id:
			return about
	return {}


## The ids of the bosses this Toon has met, either the big ones or the mini-bosses.
static func met_bosses(big: bool) -> Array:
	var counts := _counts()
	var found: Array = []
	for about: Dictionary in _BOSSES:
		if about.has("model") == big and counts.has(String(about["id"])):
			found.append(String(about["id"]))
	return found


## Counts a beaten big boss: vp, cfo, cj, ceo or crd.
static func note_boss(kind: String) -> void:
	for about: Dictionary in _BOSSES:
		if String(about.get("code", "")) == kind:
			_add_one(String(about["id"]))
			return


## For ~max: every Cog, mini-boss and boss is met. Anything beaten already keeps its count.
static func discover_all(slot: int = ToonRoster.selected_index()) -> void:
	var ids := Array(_CODES)
	for code: String in _CODES:
		ids.append(_HENCH_KEY + code)
	for about: Dictionary in _BOSSES:
		ids.append(String(about["id"]))
	_raise(ids, 0, slot)


static func _beaten(count: int) -> String:
	if count < 1:
		return "Not beaten yet"
	return "Beaten once" if count == 1 else "Beaten %d times" % count


static func _add_one(code: String) -> void:
	if not code.is_empty():
		_raise([code], 1, ToonRoster.selected_index())
		_pay_laff()


## True when all eight regular Cogs of a department have both stars. The big boss and the
## mini-bosses do not matter.
static func _finished(dept: int, counts: Dictionary, henchman := false) -> bool:
	for index: int in range(dept * 8, dept * 8 + 8):
		if _tier(index, int(counts.get((_HENCH_KEY if henchman else "") + _CODES[index], 0)), henchman) < 2:
			return false
	return true


## The departments that already gave their Laff point.
static func _paid(counts: Dictionary, henchman := false) -> Array:
	return counts.get(_HENCH_LAFF_KEY if henchman else _LAFF_KEY, [])


## Finishing a department is worth one Laff point, once. So is finishing its Henchmen.
static func _pay_laff() -> void:
	_pay_for(false)
	_pay_for(true)


static func _pay_for(henchman: bool) -> void:
	var slot := ToonRoster.selected_index()
	var counts := _counts()
	for dept: int in _DEPTS.size():
		if _paid(counts, henchman).has(_DEPTS[dept]) or not _finished(dept, counts, henchman):
			continue
		var paid := _paid(counts, henchman).duplicate()
		paid.append(_DEPTS[dept])
		counts[_HENCH_LAFF_KEY if henchman else _LAFF_KEY] = paid
		_keep(slot, counts)
		var loadout := ToonLoadout.in_play()
		var words := "You finished the %s in your Cog Gallery!" % (_DEPT_ONE[dept] + " Henchmen" if henchman else _DEPT_NAMES[dept])
		if loadout.max_hp < loadout.most_laff():
			_REWARDS.give_laff(loadout, 1, 1)
			words += " You earned a Laff point."
		var tree := Engine.get_main_loop() as SceneTree
		var chat := tree.root.find_child("SpeedChat", true, false)
		if chat != null:
			chat.call("alert", words)


## Adds `more` to the count of each of these, and leaves none of them under 1.
static func _raise(ids: Array, more: int, slot: int) -> void:
	var counts := _counts(slot)
	for id: String in ids:
		counts[id] = maxi(int(counts.get(id, 0)) + more, 1)
	_keep(slot, counts)


static func _keep(slot: int, counts: Dictionary) -> void:
	var who := _toon_in(slot)
	if who.is_empty():
		return
	var toons := _all_toons()
	toons[who] = counts
	_store(toons)


## The gallery belongs to the Toon, so it is saved under the Toon's own number and not the seat's.
static func _toon_in(slot: int) -> String:
	var style := ToonRoster.get_slot(slot) if slot >= 0 and slot < ToonRoster.SLOT_COUNT else null
	return str(style.av_id) if style != null and style.av_id > 0 else ""


static func _store(toons: Dictionary) -> void:
	_SAFE.write_soon(_SAVE, JSON.stringify({"toons": toons}))


## Older saves went by seat. Whoever sits there now keeps what is in it, and an empty seat's is dropped.
static func _all_toons() -> Dictionary:
	var root := _read_file()
	if root.get("toons") is Dictionary:
		return root["toons"]
	var toons := {}
	var slots: Variant = root.get("slots", [])
	if slots is Array:
		for index: int in (slots as Array).size():
			var who := _toon_in(index)
			if not who.is_empty() and slots[index] is Dictionary and not (slots[index] as Dictionary).is_empty():
				toons[who] = slots[index]
	return toons


## Called before a Toon is made or deleted here. It also moves an older save over in time,
## so the next Toon in this seat starts with an empty gallery.
static func reset_slot(index: int) -> void:
	var toons := _all_toons()
	var who := _toon_in(index)
	if not who.is_empty():
		toons.erase(who)
	_store(toons)


func _init() -> void:
	name = "Cogs"
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.name = "Title"
	title.text = "Cog Gallery"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(title)
	for dept in range(_ALL, _HENCH + 1):
		var tab := _FORM.Tab.new("All Cogs" if dept == _ALL else "Chairman's Henchmen" if dept == _HENCH else _DEPT_NAMES[dept], _tint_of(dept))
		tab.picture = _FORM.icon("cogs") if dept == _ALL else _HENCH_ICON if dept == _HENCH else _PARTS.DEPT_ICONS[_DEPTS[dept]]
		tab.pressed.connect(_open_tab.bind(dept))
		add_child(tab)
		_tabs.append(tab)
	_back.mouse_filter = MOUSE_FILTER_IGNORE
	_back.draw.connect(_draw_back)
	add_child(_back)
	for index in _CODES.size():
		var card := CogCard.new()
		card.index = index
		card.recolor(_tint_of(int(index / 8.0)))
		card.pressed.connect(_choose.bind(index))
		add_child(card)
		_cards.append(card)
	for index in _CODES.size():
		var card := CogCard.new()
		card.index = index
		card.henchman = true
		card.recolor(_tint_of(int(index / 8.0)))
		card.pressed.connect(_choose_henchman.bind(index))
		add_child(card)
		_hench_cards.append(card)
	_boss_title.mouse_filter = MOUSE_FILTER_IGNORE
	_boss_title.draw.connect(_draw_boss_title)
	add_child(_boss_title)
	for at in _BOSSES.size():
		var card := BossCard.new()
		card.boss = at
		card.recolor(_tint_of(_boss_dept(at)))
		card.pressed.connect(_choose_boss.bind(at))
		add_child(card)
		_boss_cards.append(card)
	add_child(_facts)
	add_child(_foot)
	_radar.pressed.connect(func() -> void: _toggle_radar(_tab))
	add_child(_radar)
	_summon.tooltip_text = "Use a Cog Summons on this Cog."
	_summon.pressed.connect(func() -> void: _open_summon(_chosen[_tab]))
	add_child(_summon)


static func _boss_dept(at: int) -> int:
	return _DEPTS.find(String(_BOSSES[at]["dept"]))


static func _tint_of(dept: int) -> Color:
	return _ALL_TINT if dept == _ALL else _HENCH_TINT if dept == _HENCH else _PARTS.DEPT_TINTS[_DEPTS[dept]]


func layout(page_size: Vector2) -> void:
	_page = page_size
	_px = maxi(int(page_size.y * 0.029), 11)
	_place()


func _place() -> void:
	if _page.y < 2.0:
		return
	var tint := _tint_of(_tab)
	theme = _FORM.dress(tint, _px)
	var edge := _page.x * 0.018
	var wide := _page.x - edge * 2.0
	var tab_y := _page.y * 0.105
	var tab_h := _page.y * 0.118
	var gap := wide * 0.01
	var tab_w := (wide - gap * float(_tabs.size() + 1)) / float(_tabs.size())
	for at in _tabs.size():
		var tab := _tabs[at] as _FORM.Tab
		tab.put(Rect2(edge + gap + float(at) * (tab_w + gap), tab_y, tab_w, tab_h), _px)
		tab.choose(at - 1 == _tab)
	_back.position = Vector2(edge, tab_y + tab_h - 3.0)
	_back.size = Vector2(wide, _page.y * 0.985 - _back.position.y)
	_back.queue_redraw()
	var room := Rect2(_back.position + Vector2.ONE * 12.0, _back.size - Vector2.ONE * 24.0)
	var foot_h := _page.y * 0.1
	_foot.px = _px
	_foot.tint = _FORM.GREEN if _tab == _ALL else tint
	_facts.visible = _tab != _ALL
	_radar.visible = _tab != _ALL and _tab != _HENCH
	_boss_title.visible = _radar.visible
	for card: BossCard in _boss_cards:
		card.visible = _tab != _ALL and _boss_dept(card.boss) == _tab
	for card: CogCard in _hench_cards:
		card.visible = _tab == _HENCH
	if _tab == _HENCH:
		for card: CogCard in _cards:
			card.visible = false
		# A department on every row, and the facts about one of them beside it.
		var left := room.size.x * 0.74
		var cell := Vector2(left / 8.0, (room.size.y - foot_h) / 5.0)
		for index in _hench_cards.size():
			var spot := Vector2(float(index % 8), floorf(index / 8.0))
			_hench_cards[index].put(Rect2(room.position + spot * cell, cell - Vector2(4.0, 4.0)), _px)
		_facts.position = room.position + Vector2(left + 2.0, 0.0)
		_facts.size = Vector2(room.size.x - left - 2.0, room.size.y)
		_facts.px = _px
	elif _tab == _ALL:
		var cell := Vector2(room.size.x / 8.0, (room.size.y - foot_h) / 5.0)
		for index in _cards.size():
			var spot := Vector2(float(index % 8), floorf(index / 8.0))
			_seat(index, Rect2(room.position + spot * cell, cell - Vector2(4.0, 4.0)), false)
	else:
		var left := room.size.x * 0.665
		var title_h := _px * 1.7
		var tall := room.size.y - foot_h - title_h
		var cell := Vector2(left / 4.0, tall * 0.365)
		for index in _cards.size():
			_cards[index].visible = int(index / 8.0) == _tab
			if _cards[index].visible:
				var spot := Vector2(float(index % 4), floorf((index % 8) / 4.0))
				_seat(index, Rect2(room.position + spot * cell, cell - Vector2(6.0, 6.0)), true)
		_boss_title.position = room.position + Vector2(0.0, cell.y * 2.0)
		_boss_title.size = Vector2(left - 6.0, title_h)
		_boss_title.queue_redraw()
		var row := _boss_cards.filter(func(card: BossCard) -> bool: return card.visible)
		# The big boss is first in the list and stands at the right end.
		row.push_back(row.pop_front())
		var each := Vector2(left / float(row.size()), tall * 0.27)
		for at in row.size():
			(row[at] as BossCard).put(Rect2(_boss_title.position + Vector2(each.x * float(at), title_h), each - Vector2(6.0, 4.0)), _px)
		var button_h := _page.y * 0.07
		_facts.position = room.position + Vector2(left + 2.0, 0.0)
		_facts.size = Vector2(room.size.x - left - 2.0, room.size.y)
		_facts.px = _px
		_summon.put(Rect2(_facts.position + Vector2(14.0, _facts.size.y - button_h - 14.0), Vector2(_facts.size.x - 30.0, button_h)), _px)
		_radar.put(Rect2(room.position.x + left * 0.7, room.end.y - foot_h * 0.84, left * 0.29, button_h), _px)
	_foot.position = Vector2(room.position.x, room.end.y - foot_h + 4.0)
	_foot.size = Vector2(room.size.x if _tab == _ALL else room.size.x * (0.73 if _tab == _HENCH else 0.665 * 0.68), foot_h - 4.0)
	_show()
	_layout_summon()


func _seat(index: int, area: Rect2, big: bool) -> void:
	_cards[index].visible = true
	_cards[index].big = big
	_cards[index].put(area, _px)


func _draw_back() -> void:
	var tint := _tint_of(_tab)
	var area := Rect2(Vector2.ZERO, _back.size)
	_ART.shape(_back, area.grow(-1.5), 14.0, tint.lightened(0.3), tint.darkened(0.05), _FORM.INK, 2.4)
	_ART.shape(_back, area.grow(-6.0), 10.0, Color.WHITE, _ART.PAPER.lerp(tint, 0.1))


## "Boss" over the last card, and "Mini-Bosses" over the rest.
func _draw_boss_title() -> void:
	var tint := _tint_of(_tab)
	var many := _boss_cards.filter(func(card: BossCard) -> bool: return card.visible).size()
	var each := (_boss_title.size.x + 6.0) / float(many)
	var split := each * float(many - 1)
	_draw_heading("Mini-Boss" if many == 2 else "Mini-Bosses", 0.0, split - 6.0, tint)
	_draw_heading("Boss", split, _boss_title.size.x, tint)


func _draw_heading(words: String, from: float, to: float, tint: Color) -> void:
	var middle := Vector2((from + to) * 0.5, _boss_title.size.y * 0.5)
	var letters := int(_px * 1.15)
	var half := ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x * 0.5 + _px * 0.6
	for end: float in [from + 4.0, to - 4.0]:
		var start := middle.x + half * signf(end - middle.x)
		if absf(end - middle.x) > half:
			_boss_title.draw_line(Vector2(start, middle.y), Vector2(end, middle.y), Color(tint, 0.7), 2.0, true)
	_ART.fit(_boss_title, words, middle, letters, to - from, tint.darkened(0.45))


func _choose_boss(at: int) -> void:
	_boss_chosen[_tab] = at
	_show()


func _open_tab(dept: int) -> void:
	if _tab == dept:
		return
	_tab = dept
	_place()


## A small card opens its department's tab at that cog.
func _choose(index: int) -> void:
	var dept := int(index / 8.0)
	_chosen[dept] = index
	_boss_chosen[dept] = -1
	if _tab != dept:
		_open_tab(dept)
	else:
		_show()


func _choose_henchman(index: int) -> void:
	_chosen[_HENCH] = index
	_show()


func refresh() -> void:
	_cancel_radar()
	# For a Toon who finished a department before it was worth a Laff point.
	_pay_laff()
	_apply_counts()


func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or is_visible_in_tree():
		return
	if _cards.size() < _CODES.size():
		return
	_close_summon()
	_cancel_radar()


func _process(_delta: float) -> void:
	# One head a frame, so opening the page does not stop the game.
	if not is_visible_in_tree():
		return
	if _waiting.is_empty():
		if _tab == _HENCH:
			_pose_next_henchman()
		else:
			_pose_next_boss()
		return
	var index: int = _waiting.pop_front()
	_cards[index].head = _mount_head(index)
	_cards[index].queue_redraw()
	if _tab != _ALL and _chosen[_tab] == index:
		_show()


func _apply_counts() -> void:
	_defeats = _counts()
	for dept in _DEPTS.size():
		_cog_ready[dept] = _stars(dept, 1) == 8
		_bldg_ready[dept] = _stars(dept, 2) == 8
	_waiting.clear()
	_boss_waiting.clear()
	_hench_waiting.clear()
	for index in _CODES.size():
		_hench_cards[index].count = int(_defeats.get(_HENCH_KEY + _CODES[index], 0))
		if _hench_cards[index].count > 0 and _hench_cards[index].head == null:
			_hench_waiting.append(index)
	for card: BossCard in _boss_cards:
		card.count = int(_defeats.get(String(_BOSSES[card.boss]["id"]), 0))
		if card.head == null:
			_boss_waiting.append(card.boss)
	for index in _CODES.size():
		var card := _cards[index]
		card.count = int(_defeats.get(_CODES[index], 0))
		card.held = card.count > 0 and _holds(index)
		if card.count > 0 and card.head == null:
			_waiting.append(index)
	_show()


func _holds(index: int) -> bool:
	var dept := int(index / 8.0)
	for kind: String in ["single", "building", "invasion"]:
		if _REWARDS.has_summon(dept, index % 8, kind):
			return true
	return false


## How many cogs have at least this many stars. Every one counts for `_ALL`.
func _stars(dept: int, least: int) -> int:
	var total := 0
	for index in _CODES.size():
		if dept != _ALL and int(index / 8.0) != dept:
			continue
		if _tier(index, int(_defeats.get(_CODES[index], 0))) >= least:
			total += 1
	return total


func _met(dept: int) -> int:
	var total := 0
	for index in _CODES.size():
		if (dept == _ALL or int(index / 8.0) == dept) and int(_defeats.get(_CODES[index], 0)) > 0:
			total += 1
	return total


## Puts the newest numbers on the tab that is open.
func _show() -> void:
	_facts.henchman = _tab == _HENCH
	if _tab == _HENCH:
		_show_henchmen()
		return
	for index in _cards.size():
		_cards[index].chosen = _tab != _ALL and _boss_chosen[_tab] < 0 and _chosen[_tab] == index
		_cards[index].tooltip_text = _NAMES[index] if _tab == _ALL and _cards[index].count > 0 else ""
		_cards[index].queue_redraw()
	for card: BossCard in _boss_cards:
		card.chosen = _tab != _ALL and _boss_chosen[_tab] == card.boss
		card.queue_redraw()
	var many := _CODES.size() if _tab == _ALL else 8
	var stars := _stars(_tab, 1) + _stars(_tab, 2)
	_foot.words = "Met %d of %d      Stars %d of %d" % [_met(_tab), many, stars, many * 2]
	_foot.full = float(_met(_tab) + stars) / float(many * 3)
	var given := _paid(_defeats).size()
	_foot.won = given == _DEPTS.size() if _tab == _ALL else _paid(_defeats).has(_DEPTS[_tab])
	if _tab == _ALL:
		_foot.prize = "Laff points %d of %d" % [given, _DEPTS.size()]
	else:
		_foot.prize = "Laff point earned!" if _foot.won else "All 16 stars: +1 Laff"
	if _tab == _ALL:
		var beaten := 0
		for code in _CODES:
			beaten += int(_defeats.get(code, 0))
		_foot.note = "%s defeated. Click a Cog to learn more about it." % ("1 Cog" if beaten == 1 else "%d Cogs" % beaten)
		_summon.visible = false
	else:
		var card := _cards[_chosen[_tab]]
		_facts.index = card.index
		_facts.count = card.count
		_facts.head = card.head
		_facts.tint = _tint_of(_tab)
		_facts.boss = _boss_chosen[_tab]
		if _facts.boss >= 0:
			_facts.count = _boss_cards[_facts.boss].count
			_facts.head = _boss_cards[_facts.boss].head
		# Nobody can summon a mini-boss.
		_summon.visible = card.held and _facts.boss < 0
		_facts.foot = _summon.size.y + 10.0 if card.held else 0.0
		_facts.queue_redraw()
		_foot.note = _radar_note(_tab)
		_radar.disabled = not _cog_ready[_tab] or _scanning[_tab]
		_radar.say("Scanning..." if _scanning[_tab] else ("Radar Off" if _radar_on[_tab] else "Cog Radar"))
		_radar.recolor(_FORM.RED if _radar_on[_tab] else _FORM.GREEN)
		_radar.tooltip_text = "Counts the %s on this street." % _DEPT_NAMES[_tab] if _cog_ready[_tab] else "Earn a star on every %s to wake the radar." % _DEPT_ONE[_tab]
		_radar.queue_redraw()
	_foot.queue_redraw()


func _show_henchmen() -> void:
	var met := 0
	var stars := 0
	var beaten := 0
	for card: CogCard in _hench_cards:
		card.chosen = card.index == _chosen[_HENCH]
		card.tooltip_text = _NAMES[card.index] if card.count > 0 else ""
		card.queue_redraw()
		met += int(card.count > 0)
		stars += _tier(card.index, card.count, true)
		beaten += card.count
	var many := _CODES.size()
	_foot.words = "Met %d of %d      Stars %d of %d" % [met, many, stars, many * 2]
	_foot.full = float(met + stars) / float(many * 3)
	var given := _paid(_defeats, true).size()
	_foot.won = given == _DEPTS.size()
	_foot.prize = "Laff points %d of %d" % [given, _DEPTS.size()]
	_foot.note = "%s defeated. All 16 stars in a row: +1 Laff" % ("1 Henchman" if beaten == 1 else "%d Henchmen" % beaten)
	var card := _hench_cards[_chosen[_HENCH]]
	_facts.index = card.index
	_facts.count = card.count
	_facts.head = card.head
	_facts.tint = _tint_of(int(card.index / 8.0))
	_facts.boss = -1
	_facts.foot = 0.0
	_facts.queue_redraw()
	_summon.visible = false
	_foot.queue_redraw()


func _radar_note(dept: int) -> String:
	if not _cog_ready[dept]:
		return "Radar wakes when all 8 have a star."
	if _building_count[dept] >= 0:
		return "%d %s on this street." % [_building_count[dept], "building" if _building_count[dept] == 1 else "buildings"]
	if not _bldg_ready[dept]:
		return "Earn every second star to count buildings."
	return "The radar counts Cogs and buildings."


func _toggle_radar(dept: int) -> void:
	if dept < 0 or dept >= _DEPTS.size() or not _cog_ready[dept] or _scanning[dept]:
		return
	if _radar_on[dept]:
		_scan_id[dept] += 1
		_radar_on[dept] = false
		_hide_dept(dept)
		_show()
		return
	_radar_on[dept] = true
	_scanning[dept] = true
	_scan_id[dept] += 1
	var token := _scan_id[dept]
	var present := _present(dept)
	var buildings := _buildings(dept)
	for col in 8:
		var index := dept * 8 + col
		get_tree().create_timer(_RADAR_DELAY * float(col), true).timeout.connect(_reveal_cog.bind(dept, index, present[index], token))
	get_tree().create_timer(_RADAR_DELAY * 8.0, true).timeout.connect(_finish_scan.bind(dept, buildings, token))
	_show()


func _reveal_cog(dept: int, index: int, count: int, token: int) -> void:
	if token != _scan_id[dept] or not _radar_on[dept]:
		return
	_cards[index].present = count
	_cards[index].queue_redraw()


func _finish_scan(dept: int, buildings: int, token: int) -> void:
	if token != _scan_id[dept] or not _radar_on[dept]:
		return
	_scanning[dept] = false
	if _bldg_ready[dept]:
		_building_count[dept] = buildings
	_show()


func _cancel_radar() -> void:
	for dept in _DEPTS.size():
		_scan_id[dept] += 1
		_radar_on[dept] = false
		_scanning[dept] = false
		_hide_dept(dept)


func _hide_dept(dept: int) -> void:
	_building_count[dept] = -1
	for col in 8:
		_cards[dept * 8 + col].present = -1
		_cards[dept * 8 + col].queue_redraw()


func _input(event: InputEvent) -> void:
	if _summon_dialog == null or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _summon_dialog.get_meta("kind", "") != "":
		_answer_summon(false)
		return
	_close_summon()


## The summons card: three choices, then "are you sure", then how it went.
func _open_summon(index: int) -> void:
	if index < 0 or index >= _CODES.size() or not _cards[index].held:
		return
	_close_summon()
	_summon_index = index
	var host := Control.new()
	host.name = "SummonDialog"
	host.mouse_filter = MOUSE_FILTER_STOP
	host.z_index = 80
	host.theme = theme
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.draw.connect(_draw_summon)
	host.resized.connect(_layout_summon)
	_summon_dialog = host
	var words := Label.new()
	words.name = "Words"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.mouse_filter = MOUSE_FILTER_IGNORE
	host.add_child(words)
	var dept := int(index / 8.0)
	for choice: Array in [["single", "Summon a Cog"], ["building", "Summon a Cog Building"], ["invasion", "Summon a Cog Invasion"]]:
		var kind := String(choice[0])
		var button := _add_push(host, kind, String(choice[1]), _FORM.YELLOW, _ask_summon.bind(kind))
		button.disabled = not _REWARDS.has_summon(dept, index % 8, kind)
	_add_push(host, "Yes", "Yes", _FORM.GREEN, _answer_summon.bind(true))
	_add_push(host, "No", "No", _FORM.RED, _answer_summon.bind(false))
	_add_push(host, "Close", "Close", _FORM.BLUE, _close_summon)
	_book().add_child(host)
	_step_summon("", "")


func _add_push(host: Control, called: String, words: String, color: Color, the_call: Callable) -> _FORM.Push:
	var button := _FORM.Push.new(words, color)
	button.name = called
	button.pressed.connect(the_call)
	host.add_child(button)
	return button


## With no words, the three choices. With a kind, the question about it. Otherwise the answer.
func _step_summon(words: String, kind: String) -> void:
	_summon_dialog.set_meta("kind", kind)
	(_summon_dialog.get_node("Words") as Label).text = words
	for choice: String in ["single", "building", "invasion"]:
		(_summon_dialog.get_node(choice) as Control).visible = words == ""
	for choice: String in ["Yes", "No"]:
		(_summon_dialog.get_node(choice) as Control).visible = kind != ""
	(_summon_dialog.get_node("Close") as Control).visible = kind == ""
	_layout_summon()


func _ask_summon(kind: String) -> void:
	if _summon_dialog == null:
		return
	var cog_name := _NAMES[_summon_index]
	var question := "Would you like to issue a summons to a %s?" % cog_name
	if kind == "building":
		question = "Would you like to summon a %s to a nearby Toon building?" % cog_name
	elif kind == "invasion":
		question = "Would you like to summon a %s invasion?" % cog_name
	_step_summon(question, kind)


func _answer_summon(yes: bool) -> void:
	if _summon_dialog == null:
		return
	var kind := String(_summon_dialog.get_meta("kind", ""))
	if kind == "":
		return
	if not yes:
		_step_summon("", "")
		return
	var code := _REWARDS.spend_summon(int(_summon_index / 8.0), _summon_index % 8, kind)
	var words := "Sorry, the Cog invasion has failed."
	if code == "success" and kind == "building":
		words = "You have successfully summoned the Cogs. A Shopkeeper has agreed to let them temporarily take over their building!"
	elif code == "success" and kind == "invasion":
		words = "You have successfully summoned the Cogs. It's an invasion!"
	elif code == "success":
		words = "You have successfully summoned the Cog."
	elif code == "busy":
		words = "A %s cannot be found now.  Try again when the Cog invasion is over." % _NAMES[_summon_index]
	elif code == "badlocation" and kind == "building":
		words = "Sorry, there are no Toon buildings nearby for the Cogs to take over."
	elif code == "badlocation":
		words = "Sorry, Cogs aren't allowed here.  Try somewhere else."
	_step_summon(words, "")
	_apply_counts()


func _summon_box() -> Rect2:
	var view := _summon_dialog.size
	var tall := view.y * 0.5
	var box := Vector2(minf(tall * 1.55, view.x * 0.94), tall)
	return Rect2((view - box) * 0.5, box)


func _draw_summon() -> void:
	if _summon_dialog == null:
		return
	var box := _summon_box()
	var tint := _tint_of(int(_summon_index / 8.0))
	_summon_dialog.draw_rect(Rect2(Vector2.ZERO, _summon_dialog.size), Color(0.0, 0.0, 0.0, 0.5))
	_ART.card(_summon_dialog, box, 22.0, tint, 6.0)
	_FORM.ribbon(_summon_dialog, "Issue a Cog Summons", Vector2(box.get_center().x, box.position.y + 4.0), int(box.size.y * 0.085), _FORM.RED)
	var by := box.size.y * 0.26
	var hub := box.position + box.size * Vector2(0.23, 0.47)
	_ART.medal(_summon_dialog, hub, by, tint, _cards[_summon_index].head, 0.1)
	_ART.fit(_summon_dialog, _NAMES[_summon_index], Vector2(hub.x, hub.y + by * 1.32), int(box.size.y * 0.065), box.size.x * 0.4, _FORM.INK)


func _layout_summon() -> void:
	if _summon_dialog == null or not _summon_dialog.has_node("Close"):
		return
	var box := _summon_box()
	var letters := int(box.size.y * 0.055)
	var left := box.position.x + box.size.x * 0.44
	var wide := box.size.x * 0.51
	var tall := box.size.y * 0.13
	var words := _summon_dialog.get_node("Words") as Label
	words.add_theme_font_size_override("font_size", int(letters * 1.1))
	words.position = Vector2(left, box.position.y + box.size.y * 0.16)
	var words_box := Vector2(wide, box.size.y * 0.52)
	words.size = words_box
	ToonGui.settle(words, words_box)
	var y := box.position.y + box.size.y * 0.2
	for choice: String in ["single", "building", "invasion"]:
		(_summon_dialog.get_node(choice) as _FORM.Push).put(Rect2(left, y, wide, tall), letters)
		y += tall * 1.32
	y = box.position.y + box.size.y * 0.78
	(_summon_dialog.get_node("Yes") as _FORM.Push).put(Rect2(left, y, wide * 0.47, tall), letters)
	(_summon_dialog.get_node("No") as _FORM.Push).put(Rect2(left + wide * 0.53, y, wide * 0.47, tall), letters)
	(_summon_dialog.get_node("Close") as _FORM.Push).put(Rect2(left + wide * 0.25, y, wide * 0.5, tall), letters)
	_summon_dialog.queue_redraw()


func _close_summon() -> void:
	_summon_index = -1
	if _summon_dialog != null and is_instance_valid(_summon_dialog):
		_summon_dialog.queue_free()
	_summon_dialog = null


func _book() -> Control:
	var node: Node = self
	while node != null:
		if node is ShtickerBook or node.has_meta("summons_here"):
			return node as Control
		node = node.get_parent()
	return self


## suitListQuery for this street. An empty list is what the page shows with no planner.
func _present(dept: int) -> PackedInt32Array:
	var counts := PackedInt32Array()
	counts.resize(_CODES.size())
	var scene := get_tree().current_scene
	var suits := scene.get_node_or_null("StreetSuits") if scene != null else null
	if suits == null or not suits.has_method("roster"):
		return counts
	var listed: Variant = suits.call("roster")
	if not (listed is Array):
		return counts
	var rows: Array = listed
	for item in rows:
		if not (item is Dictionary):
			continue
		var cog: Variant = (item as Dictionary).get("cog", {})
		if not (cog is Dictionary):
			continue
		var index := _CODES.find(String((cog as Dictionary).get("code", "")))
		if index < dept * 8 or index >= dept * 8 + 8:
			continue
		counts[index] += 1
	return counts


## buildingListQuery. Suit, takeover, and clear-out count. A field office does not.
func _buildings(dept: int) -> int:
	var scene := get_tree().current_scene
	var suits := scene.get_node_or_null("StreetSuits") if scene != null else null
	if suits == null:
		return 0
	var district := int(suits.get("district_id"))
	var slug := String(suits.get("street_slug"))
	var snap := ToonNet.latest("buildings:%d:%s" % [district, slug])
	var raw: Variant = snap.get("rows", [])
	if not (raw is Array):
		return 0
	var total := 0
	for item in raw as Array:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if bool(row.get("cogdo", false)):
			continue
		var state := String(row.get("state", ""))
		if state != "suit" and state != "becoming" and state != "clearing":
			continue
		var track := String(row.get("track", "c"))
		if _DEPTS.find(track) == dept:
			total += 1
	return total


## An empty, lit room with a camera, for one still picture.
static func _stage(host: Node) -> Dictionary:
	var port := SubViewport.new()
	port.transparent_bg = true
	port.own_world_3d = true
	port.size = Vector2i(224, 224)
	port.msaa_3d = Viewport.MSAA_4X
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	host.add_child(port)
	var stage := Node3D.new()
	port.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.1
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.2
	key.rotation_degrees = Vector3(-25.0, 180.0, 0.0)
	key.name = "Key"
	stage.add_child(key)
	var camera := Camera3D.new()
	camera.fov = 28.0
	camera.current = true
	camera.position = Vector3(0.0, 0.02, 2.05)
	stage.add_child(camera)
	return {"view": port, "stage": stage, "camera": camera}


## The head is a still picture, so it is only drawn once.
func _mount_head(index: int) -> Texture2D:
	if _heads.has(index):
		return _heads[index]
	var picture := head_picture(self, _CODES[index])
	if picture != null:
		_heads[index] = picture
	return picture


## host holds the little room the picture is taken in.
static func head_picture(host: Node, code: String) -> Texture2D:
	var packed := load("res://assets/cogs/heads/%s.glb" % code) as PackedScene
	if packed == null:
		return null
	var made := _stage(host)
	var stage: Node3D = made["stage"]
	var actor := packed.instantiate() as Node3D
	CogCloth.sharpen(actor)
	stage.add_child(actor)
	var holder := Node3D.new()
	stage.add_child(holder)
	_copy_head(actor, holder)
	stage.remove_child(actor)
	actor.free()
	return (made["view"] as SubViewport).get_texture()


## Takes the picture of the next boss on the open tab, one a frame.
func _pose_next_boss() -> void:
	for at: int in _boss_waiting:
		if _boss_dept(at) != _tab:
			continue
		_boss_waiting.erase(at)
		_boss_cards[at].head = boss_picture(self, _BOSSES[at])
		_show()
		return


## One Henchman at a time in its black suit. The picture is kept and its little room is not,
## because forty rooms with a whole Cog in each would be a lot.
func _pose_next_henchman() -> void:
	if _posing or _hench_waiting.is_empty():
		return
	_posing = true
	var index: int = _hench_waiting.pop_front()
	var about := {"codes": [_CODES[index]], "name": _NAMES[index], "dept": _DEPTS[int(index / 8.0)], "outfit": "", "henchman": true}
	var picture := boss_picture(self, about)
	var port := get_child(-1) as SubViewport
	await RenderingServer.frame_post_draw
	if picture != null and port != null:
		var still := picture.get_image()
		if still != null and not still.is_empty():
			_hench_cards[index].head = ImageTexture.create_from_image(still)
	if port != null:
		port.queue_free()
	_posing = false
	if _tab == _HENCH:
		_hench_cards[index].queue_redraw()
		if _chosen[_HENCH] == index:
			_show()


## The head and shoulders of a boss, in what it wears to a battle.
## close leaves out the body, for icons too small to show one.
static func boss_picture(host: Node, about: Dictionary, close := false) -> Texture2D:
	var made := _stage(host)
	var stage: Node3D = made["stage"]
	var face: Node3D = null
	if about.has("model"):
		var packed := load("res://assets/cogs/bosses/%s.glb" % String(about["model"])) as PackedScene
		if packed == null:
			return null
		var boss := packed.instantiate() as Node3D
		CogCloth.sharpen(boss)
		stage.add_child(boss)
		if String(about["code"]) != "crd":
			# The original bosses are saved lying down, with their heads along +Z.
			boss.rotation.x = -PI * 0.5
		face = boss.find_child("bossCog-head", true, false) as Node3D
		if face == null:
			face = boss.find_child("Head", true, false) as Node3D
	else:
		var row := _boss_row(about)
		if row.is_empty():
			return null
		var cog := StreetCog.new()
		stage.add_child(cog)
		cog.present(row, {})
		cog.set_process(false)
		face = cog.find_child("joint_head", true, false) as Node3D
	if face == null:
		return null
	var whole := AABB()
	for node: Node in face.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.is_visible_in_tree() and mesh.mesh != null:
			var box := mesh.global_transform * mesh.get_aabb()
			whole = box if whole.size == Vector3.ZERO else whole.merge(box)
	var tall := maxf(whole.size.x, whole.size.y) * 1.45
	var middle := whole.get_center() - Vector3(0.0, tall * 0.13, 0.0)
	if close:
		tall /= 1.4
		middle = whole.get_center()
		for node: Node in stage.find_children("*", "GeometryInstance3D", true, false):
			if node != face and not face.is_ancestor_of(node) and not node.is_ancestor_of(face):
				(node as Node3D).visible = false
	var camera: Camera3D = made["camera"]
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = tall
	camera.far = 200.0
	# Everyone but the C.R.D. faces away from +Z.
	var way := 60.0 if String(about.get("code", "")) == "crd" else -60.0
	camera.position = middle + Vector3(0.0, 0.0, way)
	camera.rotation.y = 0.0 if way > 0.0 else PI
	if way < 0.0:
		# The light comes from behind the camera.
		(stage.get_node("Key") as Node3D).rotation_degrees.y = 180.0
	else:
		(stage.get_node("Key") as Node3D).rotation_degrees.y = 0.0
	return (made["view"] as SubViewport).get_texture()


## The regular Cog a mini-boss is made from, dressed for the part.
static func _boss_row(about: Dictionary) -> Dictionary:
	var code := String((about["codes"] as Array)[0])
	# The Mastermind is in no Cog list, but it has the tall body.
	var row := {"code": code, "body": "a", "height": 8.95, "head_tall": 2.4}
	for item: Dictionary in CogCatalog.cog_rows():
		if String(item.get("code", "")) == code:
			row = item.duplicate()
	row["name"] = String(about["name"])
	row["dept"] = String(about["dept"])
	row["outfit"] = String(about["outfit"])
	row["henchman"] = bool(about.get("henchman", false))
	return row


static func _copy_head(actor: Node3D, holder: Node3D) -> void:
	var merged := AABB()
	var found := false
	for node in actor.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var copy := mesh.duplicate() as MeshInstance3D
		copy.transform = _pose(mesh, actor)
		holder.add_child(copy)
		var box := copy.transform * copy.get_aabb()
		merged = box if not found else merged.merge(box)
		found = true
	if not found:
		return
	var center := merged.get_center()
	for child in holder.get_children():
		var placed := child as Node3D
		placed.position -= center
	var biggest := maxf(merged.size.x, maxf(merged.size.y, merged.size.z))
	if biggest < 0.001:
		biggest = 1.0
	holder.scale = Vector3.ONE / biggest


static func _pose(mesh: Node3D, actor: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var node: Node = mesh
	while node is Node3D:
		xform = (node as Node3D).transform * xform
		if node == actor:
			break
		node = node.get_parent()
	return xform


static func _counts(slot: int = ToonRoster.selected_index()) -> Dictionary:
	var kept: Variant = _all_toons().get(_toon_in(slot), {})
	return kept if kept is Dictionary else {}


static func _read_file() -> Dictionary:
	if not _SAFE.has(_SAVE):
		return {}
	var parsed: Variant = JSON.parse_string(_SAFE.read(_SAVE))
	if parsed is Dictionary:
		return parsed
	return {}


static func _resolve(cog: String) -> String:
	var key := cog.strip_edges().to_lower()
	if _CODES.has(key):
		return key
	var compact := key.replace(" ", "").replace(".", "").replace("-", "").replace("&", "").replace("\n", "")
	for index in _CODES.size():
		var the_name := _NAMES[index].to_lower().replace(" ", "").replace(".", "").replace("-", "").replace("&", "").replace("\n", "")
		if the_name == compact:
			return _CODES[index]
	return ""
