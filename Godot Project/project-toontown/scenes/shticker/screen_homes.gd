extends RefCounted

## Where the pieces of the screen that come and go usually sit, for Move Screen Items. Each
## one is measured the same way as the script that draws it, which is named beside it.

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BINGO := preload("res://scenes/fishing/fish_bingo.gd")
const _TRAY := preload("res://scenes/battle/gag_tray.gd")

const PAGES: PackedStringArray = ["Everyday", "Messages and Cards", "Battles", "Fishing", "Racing", "MiniGolf", "Other Games"]
const TITLES: Dictionary = {
	"map": "Map Button", "achievements": "Achievements", "notice": "Game Messages", "news": "Toontown News", "friend_notes": "Friend Messages",
	"zone_title": "Area Name", "run_note": "Run On / Off", "group": "Boarding Group", "toon_card": "Toon Details",
	"toon_cards": "Toon Health Cards", "gags": "Gags", "battle_buttons": "Battle Buttons", "battle_clock": "Battle Clock",
	"battle_note": "Battle Messages", "boss_bar": "Boss Health",
	"fish_jar": "Jellybeans", "fish_bucket": "Fish Bucket", "fish_buttons": "Exit and Help", "fish_clock": "Clock", "bingo": "Fish Bingo",
	"race_road": "Race Progress", "race_map": "Track Map", "race_gag": "Race Gag", "race_speed": "Speedometer", "race_place": "Place", "race_leave": "Leave Race",
	"golf_card": "Hole and Players", "golf_clock": "Clock", "golf_button": "Score Card", "golf_power": "Power and Keys",
	"trolley_clock": "Trolley Game Clock", "ride_card": "Kart and Golf Cart Card", "cannon_score": "Cannon Score", "cannon_pad": "Cannon Aim",
}


## The usual places of everything on one page, in a window this big.
static func of(page: int, view: Vector2) -> Dictionary:
	match page:
		0:
			return {"map": _map(view)}
		1:
			return _messages(view)
		2:
			return _battle(view)
		3:
			return _fishing(view)
		4:
			return _racing(view)
		5:
			return _golf(view)
		6:
			return _others(view)
	return {}


## ToonGui.place, as a rectangle.
static func _placed(view: Vector2, x: float, z: float, wide: float, tall: float) -> Rect2:
	var half := view.y * 0.5
	var box := Vector2(wide, tall) * half
	return Rect2(Vector2(view.x * 0.5 + x * half, half - z * half) - box * 0.5, box)


## quest_map.gd and facility_map.gd.
static func _map(view: Vector2) -> Rect2:
	var book := ShtickerBook.closed_rect(view)
	var side := book.size.x * 0.205 / 0.305
	var at := Vector2(book.end.x - side, book.position.y - side - 6.0)
	if at.y < 0.0:
		at.y = book.end.y + 6.0
	return Rect2(at, Vector2(side, side))


static func _messages(view: Vector2) -> Dictionary:
	var s := view.y / 720.0
	var big := s * _UI.size_up()
	# friend_card.gd
	var k := _LOOK.step(view, 450.0)
	var card := Vector2(270.0, 400.0) * k
	# side_note.gd
	var note := Vector2(170.0, 52.0) * view.y / 974.0
	var gap := view.y * 0.012
	return {
		"notice": Rect2((view.x - 330.0 * big) * 0.5, view.y * 0.07, 330.0 * big, 44.0 * big),
		"news": Rect2((view.x - 470.0 * s) * 0.5, 12.0 * s, 470.0 * s, 88.0 * s),
		"friend_notes": Rect2(view.x - note.x - gap, view.y * 2.5 / 6.0 - note.y * 0.5, note.x, note.y),
		"zone_title": Rect2(view.x * 0.5 - view.y * 0.36, view.y * 0.75 - view.y * 0.104, view.y * 0.72, view.y * 0.208),
		"run_note": Rect2(view.x * 0.5 - view.y * 0.11, view.y * 0.8, view.y * 0.22, view.y * 0.06),
		"group": Rect2(12.0 * s, 266.0 * s, 246.0 * big, 190.0 * big),
		"toon_card": Rect2(view.x - card.x - 14.0 * k, 26.0 * k, card.x, card.y),
	}


## battle_hud.gd, battle_menu.gd, gag_tray.gd, battle_notice.gd and boss_bar.gd.
static func _battle(full: Vector2) -> Dictionary:
	var look := _UI.battle_look()
	var classic := look == _UI.LOOK_CLASSIC
	var big := 1.0 if classic else _UI.size_up()
	# The battle screens are laid out small and then drawn `big` times larger.
	var view := full / big
	var found := {}
	var u := _TRAY.unit(full.y)
	var card := Vector2(clampf(full.y * 0.09, 72.0, 96.0) * 2.55, clampf(full.y * 0.09, 72.0, 96.0))
	if _UI.painted_look():
		card = _TRAY.toon_card(u)
	var tall := minf(card.y * 4.0 + 18.0, view.y - 18.0)
	match look:
		_UI.LOOK_CLASSIC:
			var half := view.y * 0.5
			var one := Vector2(0.4292, 0.2708) * 0.8 * half
			found["toon_cards"] = Rect2(Vector2(view.x * 0.5 - 0.75 * half, half * 1.9) - one * 0.5, one + Vector2(1.5 * half, 0.0))
			found["gags"] = _placed(view, 0.0, 0.1, 2.925 * 0.72, 1.3958 * 0.72)
		_UI.LOOK_NEW_CLASSIC:
			var step := minf(card.x + 6.0, (view.x - 12.0) / 4.0)
			found["toon_cards"] = Rect2(view.x * 0.5 - step * 2.0, view.y - 10.0 - card.y, step * 4.0, card.y)
			u = minf(u, view.x / 790.0)
			found["gags"] = Rect2(view.x * 0.5 - 380.0 * u, view.y * 0.5 - 218.0 * u, 760.0 * u, 423.0 * u)
		_UI.LOOK_MINIMAL:
			found["toon_cards"] = Rect2(10.0, view.y - 10.0 - tall, card.x, tall)
			var well := clampf(full.y * 0.068, 46.0, 68.0)
			var command := clampf(well * 0.86, 44.0, 62.0)
			var right := view.x - 12.0 - command
			var high := command * 4.0 + 18.0
			found["battle_buttons"] = Rect2(right - command - 6.0, view.y - 12.0 - high, command * 2.0 + 6.0, high)
			var left := 26.0 + card.x
			var lane := right - 16.0 - left
			var names := minf(maxf(well, 88.0) * 7.0 + 36.0, lane)
			var strip := 58.0 + well + 92.0
			found["gags"] = Rect2(left + (lane - names) * 0.5, view.y - strip, names, strip)
		_:
			found["toon_cards"] = Rect2(10.0, view.y - 10.0 - tall, card.x, tall)
			var right := view.x - 136.0 * u
			var top := view.y - 192.0 * u
			found["battle_buttons"] = Rect2(right, top, 126.0 * u, view.y - 10.0 * u - top)
			var left := 24.0 * u + card.x
			var lane := right - 14.0 * u - left
			var names := minf(lane, 952.0 * u)
			found["gags"] = Rect2(left + (lane - names) * 0.5, _TRAY.row_top(view, u), names, 195.0 * u)
	found["battle_clock"] = _placed(view, BattleHud.clock_x(view), 0.842, 0.29668, 0.29168)
	for id: String in found:
		var area: Rect2 = found[id]
		found[id] = Rect2(area.position * big, area.size * big)
	var grown := _UI.size_up()
	var paged := classic or look == _UI.LOOK_NEW_CLASSIC
	var nu := full.y / 720.0 * (1.0 if paged else grown)
	var words := Vector2(420.0, 36.0 if paged else 68.0) * nu
	var hub := full.y * (0.8 if grown > 1.0 else 0.825)
	if not paged:
		hub = full.y * (0.68 if grown <= 1.0 else 0.58) - words.y * 0.5
	found["battle_note"] = Rect2(Vector2(full.x * 0.5, hub) - words * 0.5, words)
	var bar := _placed(full, 0.0, 0.855, minf(1.15, full.x / full.y), 0.088)
	var thick := bar.size.y
	found["boss_bar"] = Rect2(bar.position - Vector2(thick, thick * 1.05), bar.size + Vector2(thick * 2.0, thick * 1.5))
	return found


## fishing_dock.gd and fish_bingo.gd.
static func _fishing(view: Vector2) -> Dictionary:
	var big := _BINGO.dock_size(view)
	var lift := 0.42 if view.x / view.y < 1.55 else 0.0
	var face := Vector2(0.36, 0.34) * maxf(_UI.size_up(), 1.0)
	return {
		"fish_jar": _dock(view, big, -0.745, -0.785, 0.42, 0.42),
		"fish_bucket": _dock(view, big, 0.769, -0.785, 0.42, 0.42),
		"fish_buttons": _dock(view, big, 1.1725, -0.895 + lift, 0.17, 0.19).merge(_dock(view, big, 1.1725, -0.69 + lift, 0.17, 0.19)),
		"fish_clock": _placed(view, minf(1.16, view.x / view.y - 0.38 - face.x * 0.5), 0.99 - face.y * 0.5, face.x, face.y),
		"bingo": _BINGO.home(view, _BINGO.PLAY_TALL),
	}


static func _dock(view: Vector2, big: float, x: float, z: float, wide: float, tall: float) -> Rect2:
	return _placed(view, x * big, -1.0 + (z + 1.0) * big, wide * big, tall * big)


## race_hud.gd.
static func _racing(view: Vector2) -> Dictionary:
	var k := _LOOK.step(view, 720.0)
	return {
		"race_road": Rect2(view.x * 0.5 - 314.0 * k, 10.0 * k, 628.0 * k, 80.0 * k),
		"race_map": Rect2(view.x - 172.0 * k, 14.0 * k, 158.0 * k, 166.0 * k),
		"race_gag": Rect2(18.0 * k, view.y * 0.5 - 10.0 * k, 104.0 * k, 130.0 * k),
		"race_speed": Rect2(view.x - 189.0 * k, view.y - 177.0 * k, 170.0 * k, 170.0 * k),
		"race_place": Rect2(12.0 * k, view.y - 140.0 * k, 160.0 * k, 130.0 * k),
		"race_leave": Rect2(14.0 * k, 64.0 * k, 118.0 * k, 34.0 * k),
	}


## golf_hud.gd, with a full group of four.
static func _golf(view: Vector2) -> Dictionary:
	var k := _LOOK.step(view, 720.0)
	return {
		"golf_card": Rect2(14.0 * k, 14.0 * k, 272.0 * k, 244.0 * k),
		"golf_clock": Rect2(view.x - 123.0 * k, 15.0 * k, 114.0 * k, 114.0 * k),
		"golf_button": Rect2(view.x - 150.0 * k, view.y - 54.0 * k, 136.0 * k, 40.0 * k),
		"golf_power": Rect2(view.x * 0.5 - 240.0 * k, view.y - 130.0 * k, 480.0 * k, 118.0 * k),
	}


## trolley_minigame.gd, boarding_card.gd and cannon_board.gd.
static func _others(view: Vector2) -> Dictionary:
	var k := _LOOK.step(view, 720.0)
	return {
		"trolley_clock": _placed(view, 1.16, 0.83, 0.325, 0.325),
		"ride_card": Rect2(view.x * 0.5 - 300.0 * k, view.y - 128.0 * k, 600.0 * k, 112.0 * k),
		"cannon_score": Rect2(view.x * 0.5 - 215.0 * k, 10.0 * k, 430.0 * k, 118.0 * k),
		"cannon_pad": Rect2(view.x * 0.5 - 95.0 * k, view.y - 204.0 * k, 190.0 * k, 190.0 * k),
	}
