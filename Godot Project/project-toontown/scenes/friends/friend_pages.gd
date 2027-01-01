extends Control

## What is under the tabs of another Toon's Details: their gags and experience, ToonTasks,
## Cog suits, boss rewards, or their Doodle. It is drawn as one long sheet that scrolls when it has to.
## Sizes are in steps, and `k` is how many pixels a step is.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _MENU := preload("res://scenes/battle/battle_menu.gd")
const _FACTS := preload("res://scenes/friends/friend_facts.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _DECK := preload("res://scenes/shticker/sos_page.gd")
const _PARTS := preload("res://scenes/shticker/dev_parts.gd")
const _TASK_ICONS := preload("res://scenes/quests/task_icons.gd")
const _SPECIAL := preload("res://scenes/quests/special_tasks.gd")
const _BOUNTIES := preload("res://scenes/quests/bounties.gd")
const _BOUNTY_TINTS: Dictionary = preload("res://scenes/quests/bounty_slot_card.gd")._BOUNTY_TINTS
const _RIBBON := preload("res://scenes/quests/prize_ribbon.gd")
const _PORTRAIT := preload("res://scenes/pets/doodle_portrait.gd")
const _TRICKS := preload("res://scenes/pets/doodle_trainer.gd")
const ART := _LOOK.ART
const GAGS := 0
const TASKS := 1
const SUITS := 2
const REWARDS := 3
const DOODLE := 4
const WIDE := 472.0
const _GREEN := Color(0.25, 0.72, 0.32)
const _SPECIAL_TINTS := {"daily": Color(1.0, 0.55, 0.1), "weekly": Color(0.2, 0.5, 0.97), "fun": Color(0.93, 0.3, 0.66)}
const _KIND_ICONS: PackedStringArray = ["cogs", "building", "invasion"]
const _KIND_NAMES: PackedStringArray = ["One Cog", "Cog Building", "Cog Invasion"]
const _UNITE_TINTS: Array[Color] = [Color(0.76, 0.5, 0.95), Color(0.3, 0.75, 0.35), Color(0.35, 0.62, 1.0)]
const _GAG_ROW := 46.0
const _TASK := Vector2(233.0, 88.0)
const _SUIT_ROW := 64.0
const _CHIP := Vector2(153.0, 40.0)
const _SOS := Vector2(114.0, 88.0)

static var _heads := {}

var k := 1.0
var tab := GAGS
var _card: Dictionary = {}
var _deck: _DECK
var _pet: _PORTRAIT
var _prototype_art: Array[Texture2D] = []


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_PASS


func show_card(card: Dictionary, which: int) -> void:
	_card = card
	tab = which
	if tab == REWARDS and _deck == null and has("sos"):
		# The deck takes the pictures of the SOS Toons. Its own cards stay hidden.
		_deck = _DECK.new()
		_deck.visible = false
		_deck.face_ready.connect(queue_redraw)
		add_child(_deck)
		for at: int in _LAB.COUNT:
			_prototype_art.append(_LAB.icon(at))
	if tab == SUITS and has("suits"):
		_take_heads()
	if tab == DOODLE and has("doodle"):
		if _pet == null:
			_pet = _PORTRAIT.new()
			add_child(_pet)
		_pet.show_pet(_card["doodle"]["dna"])
	if _pet != null:
		_pet.visible = tab == DOODLE and has("doodle")
	queue_redraw()


func has(what: String) -> bool:
	return _card.has(what)


## How tall the open sheet is, in steps.
func tall() -> float:
	match tab:
		TASKS:
			return _walk_tasks(false) if has("tasks") else 60.0
		SUITS:
			return _SUIT_ROW * 5.0 if has("suits") else 60.0
		REWARDS:
			return _walk_rewards(false) if has("sos") else 60.0
		DOODLE:
			return 322.0
	return _GAG_ROW * ToonLoadout.TRACK_NAMES.size()


func _draw() -> void:
	if size.x < 20.0 or _card.is_empty():
		return
	var needs: String = ["exp", "tasks", "suits", "sos", "doodle"][tab]
	if not has(needs):
		_write("Their game is too old to share this.", Vector2(WIDE * 0.5, 30.0), 17.0, WIDE - 20.0, _LOOK.INK)
		return
	match tab:
		GAGS:
			for track: int in ToonLoadout.TRACK_NAMES.size():
				_draw_track(track)
		TASKS:
			_walk_tasks(true)
		SUITS:
			for spot: int in DisguisePage._TASKLINE.size():
				_draw_suit(DisguisePage._TASKLINE[spot], spot * _SUIT_ROW)
		REWARDS:
			_walk_rewards(true)
		DOODLE:
			_draw_doodle()


func _area(x: float, y: float, wide: float, high: float) -> Rect2:
	return Rect2(x * k, y * k, wide * k, high * k)


func _write(words: String, at: Vector2, letters: float, room: float, ink: Color, side := 0.5, edge := 0.0) -> void:
	ART.fit(self, words, at * k, int(letters * k), room * k, ink, side, ART.INK if edge > 0.0 else Color.TRANSPARENT, int(edge * k))


## A tube with how far along something is written on it.
func _tube(area: Rect2, have: int, need: int, words: String, tint := _GREEN) -> void:
	ART.bar(self, Rect2(area.position * k, area.size * k), clampf(float(have) / float(maxi(need, 1)), 0.0, 1.0), 0.0, tint)
	_write(words, area.get_center(), area.size.y * 0.86, area.size.x - 8.0, Color.WHITE, 0.5, 3.5)


## The picture as big as it can be in a square, with its own shape.
func _picture(art: Texture2D, hub: Vector2, side: float, faint := false) -> void:
	if art == null:
		return
	var shape := art.get_size()
	shape *= side * k / maxf(maxf(shape.x, shape.y), 1.0)
	draw_texture_rect(art, Rect2(hub * k - shape * 0.5, shape), false, Color(0.5, 0.5, 0.5, 0.5) if faint else Color.WHITE)


func _heading(words: String, y: float) -> void:
	var middle := WIDE * 0.5
	var half := ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * 0.5 + 12.0
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(middle + side * half, y) * k, Vector2(middle + side * (middle - 4.0), y) * k, Color(_LOOK.ORANGE, 0.6), 2.0 * k, true)
	_write(words, Vector2(middle, y), 17.0, WIDE - 40.0, _LOOK.INK)


func _draw_track(track: int) -> void:
	var the_exp: int = _card["exp"][track]
	var open: bool = _card["open"][track] != 0
	var tint: Color = ToonLoadout.TRACK_COLORS[track] if open else Color(0.75, 0.75, 0.78)
	var y := track * _GAG_ROW
	var band := _area(0.0, y, WIDE, _GAG_ROW - 4.0)
	ART.shape(self, band, 10.0 * k, tint.lightened(0.3), tint, tint.darkened(0.35), 1.5 * k)
	if not open:
		_write(ToonLoadout.TRACK_NAMES[track], Vector2(59.0, y + 21.0), 15.0, 104.0, Color.WHITE, 0.5, 4.0)
		_write("Not learned yet", Vector2(290.0, y + 21.0), 15.0, 220.0, Color(_LOOK.INK, 0.7))
		return
	_write(ToonLoadout.TRACK_NAMES[track], Vector2(59.0, y + 13.0), 15.0, 104.0, Color.WHITE, 0.5, 4.0)
	var full := the_exp >= ToonLoadout.max_skill()
	var goal := ToonLoadout.for_selected().goal_for(track, the_exp)
	_tube(Rect2(7.0, y + 24.0, 104.0, 13.0), the_exp, goal, "Max EXP" if full else "%d/%d" % [the_exp, goal])
	var each := (WIDE - 118.0) / 7.0
	for level: int in 7:
		var cell := Rect2(116.0 + level * each, y + 4.0, each - 4.0, _GAG_ROW - 12.0)
		var box := Rect2(cell.position * k, cell.size * k)
		if the_exp < ToonLoadout.skill_at(track, level):
			ART.blob(self, box, 7.0 * k, Color(0.0, 0.0, 0.0, 0.12), Color(0.0, 0.0, 0.0, 0.12))
			continue
		var many: int = _card["counts"][track * 7 + level]
		ART.shape(self, box, 7.0 * k, Color.WHITE if many > 0 else Color(0.85, 0.85, 0.88), Color(1.0, 0.98, 0.86) if many > 0 else Color(0.74, 0.74, 0.78), tint.darkened(0.45), k)
		_picture(_MENU.icon_for(track, level), cell.get_center() - Vector2(5.0, 0.0), cell.size.y * 0.9, many <= 0)
		ART.write(self, str(many), Vector2(cell.end.x - 11.0, cell.end.y - 9.0) * k, int(14.0 * k), 24.0 * k, _LOOK.INK if many > 0 else Color(_LOOK.INK, 0.45), Color(1.0, 1.0, 1.0, 0.8), int(3.0 * k))


## Goes down the ToonTasks sheet. Gives back how tall it is, and draws it when `ink` is on.
func _walk_tasks(ink: bool) -> float:
	var mine: Array[Dictionary] = []
	var special: Array[Dictionary] = []
	var bounties: Array[Dictionary] = []
	for task: Dictionary in _card["tasks"]:
		(bounties if _BOUNTIES.NAMES.has(task["slot"]) else (mine if task["slot"] == "" else special)).append(task)
	var y := 0.0
	var training: Vector2i = _card["training"]
	if training.x >= 0 and training.y < 16:
		if ink:
			var tint: Color = ToonLoadout.TRACK_COLORS[training.x]
			ART.shape(self, _area(0.0, y, WIDE, 30.0), 10.0 * k, tint.lightened(0.65), tint.lightened(0.3), tint.darkened(0.35), 1.5 * k)
			_write("Training %s gags" % ToonLoadout.TRACK_NAMES[training.x], Vector2(12.0, y + 15.0), 16.0, 215.0, _LOOK.INK, 0.0)
			_tube(Rect2(238.0, y + 7.0, 224.0, 16.0), training.y, 16, "%d of 16 frames" % training.y, tint)
		y += 38.0
	if ink:
		_heading("ToonTasks: %d of %d slots" % [mine.size(), maxi(int(_card["slots"]), mine.size())], y + 10.0)
	y += 24.0
	if mine.is_empty():
		if ink:
			_write("No ToonTasks right now", Vector2(WIDE * 0.5, y + 14.0), 15.0, WIDE - 20.0, Color(_LOOK.INK, 0.7))
		y += 30.0
	y = _grid_tasks(mine, y, ink)
	if not special.is_empty():
		if ink:
			_heading("Special Tasks", y + 12.0)
		y = _grid_tasks(special, y + 26.0, ink)
	if not bounties.is_empty():
		if ink:
			_heading("Bounties", y + 12.0)
		y = _grid_tasks(bounties, y + 26.0, ink)
	return y


func _grid_tasks(tasks: Array[Dictionary], y: float, ink: bool) -> float:
	if ink:
		for at: int in tasks.size():
			_draw_task(tasks[at], Vector2(float(at % 2) * (_TASK.x + 6.0), y + floorf(at / 2.0) * (_TASK.y + 6.0)))
	return y + ceilf(tasks.size() / 2.0) * (_TASK.y + 6.0)


func _draw_task(task: Dictionary, at: Vector2) -> void:
	var slot: String = task["slot"]
	var the_ready: bool = task["ready"]
	var tint: Color = _SPECIAL_TINTS.get(slot, _BOUNTY_TINTS.get(slot, Color(0.98, 0.72, 0.2)))
	if the_ready:
		tint = _GREEN
	ART.card(self, _area(at.x + 1.0, at.y + 1.0, _TASK.x - 2.0, _TASK.y - 3.0), 12.0 * k, tint, 3.0 * k)
	var hub := at + Vector2(31.0, 33.0)
	ART.medal(self, hub * k, 21.0 * k, tint.lightened(0.5), null, 0.0)
	var art: Texture2D = _TASK_ICONS.of(task)
	_picture(art if art != null else _FORM.icon("tasks"), hub, 29.0)
	var x := at.x + 58.0
	var room := _TASK.x - 68.0
	var place: String = task["place"]
	if _SPECIAL.NAMES.has(slot):
		place = String(_SPECIAL.NAMES[slot])
	_write(task["words"], Vector2(x, at.y + 17.0), 14.0, room, _LOOK.INK, 0.0)
	_write(place, Vector2(x, at.y + 33.0), 12.0, room, Color(_LOOK.INK, 0.75), 0.0)
	var goal: int = task["goal"]
	var bar := Rect2(x, at.y + 43.0, room, 13.0)
	if task["done"]:
		_write("All done!", Vector2(x, at.y + 50.0), 14.0, room, _GREEN.darkened(0.4), 0.0)
	elif the_ready:
		_tube(bar, 1, 1, "Complete!")
	else:
		_tube(bar, task["have"], goal, "%d of %d" % [mini(task["have"], goal), goal] if goal > 1 else "Not done yet")
	var prize: String = task["prize"]
	_RIBBON.draw(self, _area(at.x + 24.0, at.y + 64.0, _TASK.x - 48.0, 15.0), prize, _RIBBON.brief(prize))


func _draw_suit(dept: int, y: float) -> void:
	var letter := DisguisePage._DEPT_LETTER[dept]
	var tint: Color = _PARTS.DEPT_TINTS[letter]
	var suits: Dictionary = _card["suits"]
	var type: int = suits["types"][dept]
	var level: int = suits["levels"][dept]
	var mask := DisguisePage._MASKS[dept]
	var parts: int = suits["parts"][dept] & mask
	var need_parts := DisguisePage._NEED[dept]
	var whole := parts == mask
	ART.shape(self, _area(0.0, y, WIDE, _SUIT_ROW - 5.0), 12.0 * k, tint.lightened(0.8), tint.lightened(0.4), tint.darkened(0.35), 2.0 * k)
	var cog := dept * 8 + type
	var hub := Vector2(32.0, y + 29.0)
	ART.shape(self, _area(8.0, y + 6.0, 47.0, 47.0), 8.0 * k, tint.lightened(0.55), tint, tint.darkened(0.5), 1.5 * k)
	var face: Texture2D = _heads.get(DisguisePage._HEADS[cog])
	_picture(face if face != null else _PARTS.DEPT_ICONS[letter], hub, 41.0)
	_write(DisguisePage._DEPTS[dept], Vector2(66.0, y + 14.0), 13.0, 140.0, tint.darkened(0.5), 0.0)
	_write(DisguisePage._COGS[cog], Vector2(66.0, y + 30.0), 17.0, 150.0, _LOOK.INK, 0.0)
	_write("Level %d" % (level + 1) if whole else "Suit not finished", Vector2(66.0, y + 46.0), 13.0, 150.0, Color(_LOOK.INK, 0.8), 0.0)
	var have_parts := 0
	for bit: int in 17:
		have_parts += (parts >> bit) & 1
	var bar := Rect2(228.0, y + 9.0, 234.0, 17.0)
	_tube(bar, have_parts, need_parts, "All parts found" if whole else "%d of %d parts" % [have_parts, need_parts], _GREEN if whole else tint)
	bar.position.y += 23.0
	var money := DisguisePage._MONEY_NAMES[dept]
	var need := DisguisePage._need(dept, type, level)
	var have: int = suits["merits"][dept]
	if not whole:
		_tube(bar, 0, 1, "No %s yet" % money)
	elif type >= 7 and level >= 49:
		_tube(bar, 1, 1, "Highest suit!")
	elif have >= need:
		_tube(bar, 1, 1, "Ready for Promotion!")
	else:
		_tube(bar, have, need, "%d of %d %s" % [have, need, money], _LOOK.YELLOW.darkened(0.1))


## The heads of the five suits, taken one at a time and kept.
func _take_heads() -> void:
	for dept: int in 5:
		var code := DisguisePage._HEADS[dept * 8 + int(_card["suits"]["types"][dept])]
		if _heads.has(code):
			continue
		_heads[code] = null
		var shot := _PARTS.HeadShot.new()
		add_child(shot)
		var view: ViewportTexture = shot.of(code)
		if view == null:
			shot.queue_free()
			continue
		var port := shot.get_child(0) as SubViewport
		port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if not is_instance_valid(shot):
			_heads.erase(code)
			return
		var image := view.get_image()
		if image != null and not image.is_empty():
			_heads[code] = ImageTexture.create_from_image(image)
		shot.queue_free()
		queue_redraw()


func _walk_rewards(ink: bool) -> float:
	var y := 0.0
	# Pink Slips and the three Prototypes are one short row each way.
	if ink:
		var pink: int = _card["pink"]
		_chip(Vector2(0.0, y), "Pink Slips" if pink != 1 else "Pink Slip", "Fires a Cog", _FORM.icon("slip"), Color(1.0, 0.55, 0.75), pink, Vector2(112.0, 44.0))
		for at: int in _LAB.COUNT:
			_chip(Vector2(120.0 * (at + 1), y), _LAB.NAMES[at], "Prototype", _prototype_art[at] if at < _prototype_art.size() else null, _LAB.INKS[at], _card["prototypes"][at], Vector2(112.0, 44.0))
	y += 54.0
	var sos: Array[PackedInt32Array] = _card["sos"]
	y = _section("SOS Cards: %d of %d" % [sos.size(), _REWARDS.MAX_SOS], sos.is_empty(), y, ink)
	if ink:
		for at: int in sos.size():
			var card := _REWARDS.sos_by_id(sos[at][0])
			if card.is_empty():
				continue
			card["calls"] = sos[at][1]
			_DECK.draw_card(self, _area(float(at % 4) * (_SOS.x + 5.0), y + floorf(at / 4.0) * (_SOS.y + 5.0), _SOS.x, _SOS.y), card, _deck.face_of(sos[at][0]) if _deck != null else null)
	y += ceilf(sos.size() / 4.0) * (_SOS.y + 5.0)
	var unites: Array[PackedInt32Array] = _card["unites"]
	y = _section("Unites", unites.is_empty(), y, ink)
	if ink:
		for at: int in unites.size():
			var row := unites[at]
			var art := _FORM.icon("beans") if row[0] == 1 else _REWARDS.unite_picture(row[0], row[1])
			_chip(_chip_spot(at, y), _REWARDS.unite_name(row[0], row[1]), ["Toon-up", "Jellybeans", "Gags"][row[0]], art, _UNITE_TINTS[row[0]], row[2], _CHIP)
	y += ceilf(unites.size() / 3.0) * (_CHIP.y + 5.0)
	var summons: Array[PackedInt32Array] = _card["summons"]
	y = _section("Cog Summons", summons.is_empty(), y, ink)
	if ink:
		for at: int in summons.size():
			var row := summons[at]
			_chip(_chip_spot(at, y), DisguisePage._COGS[row[0] * 8 + row[1]], _KIND_NAMES[row[2]], _FORM.icon(_KIND_ICONS[row[2]]), _PARTS.DEPT_TINTS[DisguisePage._DEPT_LETTER[row[0]]], row[3], _CHIP)
	return y + ceilf(summons.size() / 3.0) * (_CHIP.y + 5.0)


func _section(words: String, none: bool, y: float, ink: bool) -> float:
	if ink:
		_heading(words, y + 10.0)
		if none:
			_write("None right now", Vector2(WIDE * 0.5, y + 32.0), 14.0, WIDE, Color(_LOOK.INK, 0.65))
	return y + (48.0 if none else 26.0)


func _chip_spot(at: int, y: float) -> Vector2:
	return Vector2(float(at % 3) * (_CHIP.x + 6.0), y + floorf(at / 3.0) * (_CHIP.y + 5.0))


## A small card for a reward, with how many there are in its corner.
func _chip(at: Vector2, words: String, under: String, art: Texture2D, tint: Color, count: int, room: Vector2) -> void:
	var some := count > 0
	var color := tint if some else Color(0.72, 0.72, 0.77)
	ART.shape(self, _area(at.x, at.y, room.x, room.y), 9.0 * k, color.lightened(0.75), color.lightened(0.35), color.darkened(0.4), 1.5 * k)
	_picture(art, at + Vector2(20.0, room.y * 0.5), 30.0, not some)
	var ink := Color(_LOOK.INK, 1.0 if some else 0.6)
	_write(words, at + Vector2(39.0, room.y * 0.31), 13.0, room.x - 43.0, ink, 0.0)
	_write(under, at + Vector2(39.0, room.y * 0.71), 11.0, room.x - 64.0, Color(ink, ink.a * 0.8), 0.0)
	var hub := (at + room - Vector2(13.0, 13.0)) * k
	draw_circle(hub, 10.5 * k, ART.INK, true, -1.0, true)
	draw_circle(hub, 8.8 * k, _LOOK.YELLOW if some else Color(0.88, 0.88, 0.9), true, -1.0, true)
	ART.fit(self, str(count), hub, int(12.0 * k), 16.0 * k, ART.INK)


const _MOODS := {
	"neutral": "Content", "excitement": "Excited", "playfulness": "Playful", "affection": "Full of love",
	"boredom": "Bored", "restlessness": "Restless", "loneliness": "Lonely", "sadness": "Sad", "fatigue": "Tired",
	"hunger": "Hungry", "anger": "Grumpy", "confusion": "Confused", "surprise": "Surprised",
}


## Their Doodle: a live picture, its mood and traits, and how well it knows each trick.
func _draw_doodle() -> void:
	var doodle: Dictionary = _card["doodle"]
	var tint := _LOOK.PURPLE
	ART.shape(self, _area(0.0, 0.0, 190.0, 318.0), 14.0 * k, tint.lightened(0.8), tint.lightened(0.55), tint.darkened(0.2), 2.0 * k)
	ART.medal(self, Vector2(95.0, 92.0) * k, 80.0 * k, tint.lightened(0.7))
	_pet.position = Vector2(15.0, 10.0) * k
	_pet.size = Vector2.ONE * 160.0 * k
	var called: String = doodle["name"]
	_write(called if called != "" else "Doodle", Vector2(95.0, 192.0), 21.0, 176.0, _LOOK.INK)
	_write("Boy" if int(doodle["dna"][8]) == 1 else "Girl", Vector2(95.0, 212.0), 13.0, 176.0, Color(_LOOK.INK, 0.7))
	_write(String(_MOODS.get(doodle["mood"], "Content")), Vector2(95.0, 230.0), 15.0, 176.0, tint.darkened(0.3))
	var traits: Array = doodle["traits"]
	for at: int in traits.size():
		_write(String(traits[at]), Vector2(95.0, 252.0 + at * 17.0), 13.0, 176.0, Color(_LOOK.INK, 0.8))
	for trick: int in _TRICKS.NAMES.size():
		var y := trick * 45.5
		var known := int(doodle["tricks"][trick]) / 100.0
		var ink: Color = _TRICKS.TINTS[trick]
		ART.shape(self, _area(198.0, y, WIDE - 204.0, 41.0), 10.0 * k, ink.lightened(0.8), ink.lightened(0.55), ink.darkened(0.2), 1.5 * k)
		_write(_TRICKS.NAMES[trick], Vector2(210.0, y + 20.5), 17.0, 100.0, _LOOK.INK, 0.0)
		_TRICKS.stars(self, Vector2(338.0, y + 13.0) * k, 8.5 * k, known)
		_tube(Rect2(328.0, y + 23.5, 128.0, 13.0), int(doodle["tricks"][trick]), 100, "%d%%" % int(doodle["tricks"][trick]), ink)
