extends "res://scenes/shticker/book_sheet.gd"

## The My Stats page of the Shticker Book. It adds up what this Toon has done: gags, Cogs,
## time played, games and best times. Most totals come from what the game already keeps, and
## achievements.gd counts the rest.

const _FEATS := preload("res://scenes/achievements/achievements.gd")
const _GOLF := preload("res://scenes/golf/golf_records.gd")
const _GOLF_RULES := preload("res://scenes/golf/minigolf_rules.gd")
const _TRACKS := preload("res://scenes/racing/kart_rules.gd")
const _TANK := preload("res://scenes/fishing/fish_tank.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _GAGS := preload("res://scenes/battle/battle_menu.gd")
const _CROWN := preload("res://assets/gui/quests/icons/boss.png")
const _MILE := 5280.0
const _DEPTS: PackedStringArray = ["Bossbots", "Lawbots", "Cashbots", "Sellbots", "Protobots"]
const _DEPT_TINTS: Array[Color] = [Color(0.66, 0.47, 0.32), Color(0.36, 0.48, 0.76), Color(0.33, 0.66, 0.45), Color(0.66, 0.36, 0.55), Color(0.38, 0.56, 0.78)]
const _PRIZES := preload("res://scenes/slots/slot_prizes.gd")
const _LABELS := ["Battles", "Adventures", "Best Scores", "Slot Machine"]

## What the page was opened with, so a card does not read the files for every line.
var _did := {}
var _cogs := {}
var _cards: Array[Array] = [[], [], [], []]


static func tab_icon() -> Texture2D:
	return load("res://assets/gui/shticker/pages/stats.png")


func _init() -> void:
	build("MyStats", [
		[_LABELS[0], FORM.icon("gags"), Color(0.95, 0.42, 0.36), "My Stats"],
		[_LABELS[1], FORM.icon("toons"), Color(0.25, 0.66, 0.92), "My Stats"],
		[_LABELS[2], load("res://assets/gui/quests/icons/kart.png"), Color(0.4, 0.74, 0.3), "My Stats"],
		[_LABELS[3], load("res://assets/gui/achievements/chip.svg"), Color(0.86, 0.24, 0.3), "My Stats"],
	])
	_put_cards(0, [_draw_gags, _draw_cogs])
	_put_cards(1, [_draw_toon, _draw_work, _draw_fun])
	_put_cards(2, [_draw_races, _draw_golf])
	_put_cards(3, [_draw_spins, _draw_lucky])


func _put_cards(at: int, looks: Array[Callable]) -> void:
	for look: Callable in looks:
		var card := Sketch.new(look)
		sheets[at].add_child(card)
		_cards[at].append(card)


func seat() -> void:
	var shares: Array = [[0.6, 0.4], [1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0], [0.55, 0.45], [0.5, 0.5]][tab]
	var left := room.position.x
	for at: int in _cards[tab].size():
		var wide := room.size.x * float(shares[at])
		(_cards[tab][at] as Sketch).put(Rect2(left + 2.0, room.position.y, wide - 5.0, room.size.y))
		left += wide


func fill() -> void:
	_did = _FEATS.counted()
	_cogs = CogGallery._counts()
	for card: Sketch in _cards[tab]:
		card.queue_redraw()


func _count(what: String) -> int:
	return int(_did.get(what, 0))


static func commas(amount: int) -> String:
	var digits := str(absi(amount))
	var words := ""
	while digits.length() > 3:
		words = "," + digits.right(3) + words
		digits = digits.left(-3)
	return ("-" if amount < 0 else "") + digits + words


static func played(seconds: int) -> String:
	var minutes := floori(seconds / 60.0)
	if minutes < 60:
		return "%d minute%s" % [minutes, "" if minutes == 1 else "s"]
	return "%s h %d min" % [commas(floori(minutes / 60.0)), minutes % 60]


## "1:42.35", as the race results write it.
static func clock(seconds: float) -> String:
	if seconds <= 0.0:
		return "Not yet"
	return "%d:%05.2f" % [floori(seconds / 60.0), fmod(seconds, 60.0)]


func _heading(on: Control, words: String, ink: Color) -> float:
	panel(on, ink)
	ART.fit(on, words, Vector2(on.size.x * 0.5, px * 1.35), int(px * 1.35), on.size.x - 24.0, ink.darkened(0.45))
	rule(on, px * 2.45, ink)
	return px * 3.4


## Rows of name and value that share out the rest of the card.
func _rows(on: Control, from: float, rows: Array) -> void:
	var step := minf((on.size.y - from - px * 0.6) / float(rows.size()), px * 2.6)
	for at: int in rows.size():
		var y := from + step * (float(at) + 0.3)
		if at % 2 == 1:
			ART.blob(on, Rect2(7.0, y - step * 0.5, on.size.x - 17.0, step), 6.0, Color(tint(), 0.1), Color(tint(), 0.1))
		pair(on, String(rows[at][0]), String(rows[at][1]), y, int(px * 1.05))


func _draw_gags(on: Sketch) -> void:
	var y := _heading(on, "My Gags", tint())
	var wide := on.size.x
	ART.fit(on, "Used", Vector2(wide * 0.49, y - px * 0.25), int(px * 0.9), wide * 0.15, Color(FORM.INK, 0.7), 1.0)
	ART.fit(on, "Damage, or Laff healed", Vector2(wide - 18.0, y - px * 0.25), int(px * 0.9), wide * 0.42, Color(FORM.INK, 0.7), 1.0)
	y += px * 0.7
	var most := 1
	var all_used := 0
	var hurt := 0
	for track: int in ToonLoadout.TRACK_COUNT:
		most = maxi(most, _count("power:%d" % track))
		all_used += _count("used:%d" % track)
		hurt += _count("power:%d" % track) if track > 0 else 0
	var step := (on.size.y - y - px * 2.6) / float(ToonLoadout.TRACK_COUNT)
	for track: int in ToonLoadout.TRACK_COUNT:
		var ink := ToonLoadout.TRACK_COLORS[track]
		var line_at := y + step * (float(track) + 0.5)
		var side := minf(step * 0.92, px * 2.6)
		ART.blob(on, Rect2(8.0, line_at - step * 0.46, wide - 19.0, step * 0.92), 8.0, Color(ink, 0.24), Color(ink, 0.24))
		on.draw_texture_rect(_GAGS.icon_for(track, 3), Rect2(12.0, line_at - side * 0.5, side, side), false)
		ART.fit(on, ToonLoadout.TRACK_NAMES[track], Vector2(18.0 + side, line_at), int(px * 1.05), wide * 0.34 - side - 18.0, FORM.INK, 0.0)
		ART.fit(on, commas(_count("used:%d" % track)), Vector2(wide * 0.49, line_at), int(px * 1.05), wide * 0.14, FORM.INK, 1.0)
		var power := _count("power:%d" % track)
		# Lure only holds Cogs still.
		if track == 2:
			ART.fit(on, "Holds Cogs still", Vector2(wide - 18.0, line_at), int(px * 0.92), wide * 0.44, Color(FORM.INK, 0.6), 1.0)
			continue
		ART.bar(on, Rect2(wide * 0.53, line_at - px * 0.4, wide * 0.25, px * 0.8), float(power) / float(most), 0.0, ink)
		ART.fit(on, commas(power), Vector2(wide - 18.0, line_at), int(px * 1.05), wide * 0.17, FORM.INK, 1.0)
	var foot := on.size.y - px * 1.5
	ART.fit(on, "%s gags used, %s damage to Cogs" % [commas(all_used), commas(hurt)], Vector2(wide * 0.5, foot), int(px * 1.1), wide - 24.0, FORM.INK)


func _draw_cogs(on: Sketch) -> void:
	var y := _heading(on, "My Battles", tint())
	var by_dept: Array[int] = [0, 0, 0, 0, 0]
	var total := 0
	for index: int in CogGallery._CODES.size():
		var many := int(_cogs.get(CogGallery._CODES[index], 0))
		by_dept[floori(index / 8.0)] += many
		total += many
	var bosses := 0
	for about: Dictionary in CogGallery._BOSSES:
		bosses += int(_cogs.get(String(about["id"]), 0))
	ART.fit(on, commas(total), Vector2(on.size.x * 0.5, y + px * 0.5), int(px * 2.4), on.size.x - 24.0, tint().darkened(0.25))
	ART.fit(on, "Cogs defeated", Vector2(on.size.x * 0.5, y + px * 2.1), px, on.size.x - 24.0, Color(FORM.INK, 0.8))
	y += px * 3.5
	var most := maxi(by_dept.max() as int, 1)
	for dept: int in _DEPTS.size():
		ART.fit(on, _DEPTS[dept], Vector2(13.0, y), px, on.size.x * 0.34, FORM.INK, 0.0)
		ART.bar(on, Rect2(on.size.x * 0.39, y - px * 0.38, on.size.x * 0.33, px * 0.76), float(by_dept[dept]) / float(most), 0.0, _DEPT_TINTS[dept])
		ART.fit(on, commas(by_dept[dept]), Vector2(on.size.x - 16.0, y), px, on.size.x * 0.22, FORM.INK, 1.0)
		y += px * 1.6
	rule(on, y - px * 0.4, tint())
	_rows(on, y + px * 0.5, [
		["Battles won", commas(_count("won"))], ["Bosses beaten", commas(bosses)], ["Cog buildings saved", commas(_count("building"))],
		["Cog facilities finished", commas(_count("facility"))], ["Times gone sad", commas(_count("sad"))],
	])


func _draw_toon(on: Sketch) -> void:
	var style := ToonRoster.selected_style()
	var y := _heading(on, style.display_name() if style != null else "My Toon", tint())
	_rows(on, y, [
		["Time played", played(_count("seconds"))], ["Miles run", "%.1f" % (float(_count("feet")) / _MILE)], ["Jumps", commas(_count("jump"))],
		["Teleports", commas(_count("hole"))], ["SpeedChat phrases", commas(_count("said"))], ["Friends", commas(FriendsBook.count())],
	])


func _draw_work(on: Sketch) -> void:
	var y := _heading(on, "Work and Beans", tint())
	_rows(on, y, [
		["ToonTasks finished", commas(_count("tasks"))], ["Achievements", "%d of %d" % [_FEATS.earned_count(), _FEATS.total()]],
		["Jellybeans earned", commas(_count("beans"))], ["Jellybeans spent", commas(_count("spent"))],
		["In the jar", commas(_BEANS.pouch())], ["In the bank", commas(_BEANS.bank() + _BEANS.vault())],
	])


func _draw_fun(on: Sketch) -> void:
	var y := _heading(on, "Fun and Games", tint())
	var races := KartGarage.history()
	var rounds := _GOLF.history()
	_rows(on, y, [
		["Trolley rides", commas(_count("trolley"))], ["Fish caught", commas(_count("caught"))], ["Kinds of fish", "%d of %d" % [_TANK.collected(), _TANK.TOTAL]],
		["Races won", commas(int(races[3]) + int(races[4]) + int(races[5]))], ["Golf rounds", commas(rounds[0])], ["Holes in one", commas(rounds[2])],
	])


func _draw_spins(on: Sketch) -> void:
	var y := _heading(on, "Spins and Beans", tint())
	_rows(on, y, [
		["Spins", commas(_count("slot:spins"))], ["Free games played", commas(_count("slot:free"))], ["Jellybeans spent", commas(_count("slot:spent"))],
		["Jellybeans won", commas(_count("slot:won"))], ["Biggest win", commas(_count("slot:best"))], ["Bets eaten by Cogs", commas(_count("slot:cogs"))],
	])


func _draw_lucky(on: Sketch) -> void:
	var y := _heading(on, "Lucky Moments", tint())
	_rows(on, y, [
		["Jackpots", commas(_count("slot:jackpots"))], ["Mega Jackpots", commas(_count("slot:mega"))], ["Pie throws", commas(_count("slot:pies"))],
		["Cogs splatted", commas(_count("slot:pied"))], ["Presents won", commas(_count("slot:gifts"))], ["Casino prizes", "%d of %d" % [_PRIZES.owned(), _PRIZES.LIST.size()]],
	])


func _draw_races(on: Sketch) -> void:
	var y := _heading(on, "Best Race Times", tint())
	var rows: Array = []
	for track: int in _TRACKS.TRACK_IDS:
		rows.append([_TRACKS.track_name(track), clock(KartGarage.personal_best(track))])
	_rows(on, y, rows)


func _draw_golf(on: Sketch) -> void:
	var y := _heading(on, "Best Golf Scores", tint())
	var best := _GOLF.course_best()
	var rows: Array = []
	for course: int in _GOLF_RULES.COURSE_TITLES.size():
		rows.append([_GOLF_RULES.COURSE_TITLES[course], "%d strokes" % best[course] if best[course] > 0 else "Not yet"])
	_rows(on, y, rows)
	var low := y + px * 2.6 * float(rows.size()) + px * 0.6
	if on.size.y - low > px * 4.0:
		rule(on, low, tint())
		prose(on, "Some totals, such as gags used, time played and fish caught, started counting when this page was added.", Rect2(14.0, low + 4.0, on.size.x - 31.0, minf(on.size.y - low - 12.0, px * 7.0)), int(px * 0.95), Color(FORM.INK, 0.7))
