extends "res://scenes/shticker/book_sheet.gd"

## The SOS menu in battle: rescued Toons, friends who are online, the Doodle's tricks and
## the Prototypes, each on a tab. A click picks one and shows what it does. The big button,
## or a second click, uses it for this round.

signal called(npc_id: int)
signal friend_called(av: int)
signal trick_picked(trick: int)
signal prototype_picked(which: int)

const _DECK := preload("res://scenes/shticker/sos_page.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _PORTRAIT := preload("res://scenes/pets/doodle_portrait.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _PAGES := "res://scenes/friends/friend_pages.gd"
const _TRICKS: PackedStringArray = ["Jump", "Beg", "Play Dead", "Rollover", "Backflip", "Dance", "Speak"]
const _TOONS := 0
const _FRIENDS := 1
const _DOODLE := 2
const _PROTO := 3
const _PINK := Color(0.95, 0.45, 0.7)
const _SKY := Color(0.32, 0.68, 0.96)
const _LEAF := Color(0.45, 0.78, 0.36)
const _LILAC := Color(0.6, 0.5, 0.95)
const _SLOTS := 12
const _TWICE := 450

## The Cogs in this battle. They decide which cards and Prototypes would do anything.
var cogs: Array = []
## The players in this battle. There is no need to call them.
var partners: Array = []
## In a Cog building or a boss room, where a friend can't come.
var indoors := false

var _back: Panel
var _close: FORM.Push
var _deck := _DECK.new()
var _faces := _FACES.new()
var _view := Vector2.ZERO
var _opened := false
var _cards: Array[Tile] = []
var _held: Array = []
var _leaf := 0
var _turns: Array[FORM.Push] = []
var _names_shelf := Shelf.new()
var _online: Array = []
var _pet := _PORTRAIT.new()
var _pet_dna: Array = []
var _pet_card: Dictionary = {}
var _tricks: Array[Tile] = []
var _gadgets: Array[Tile] = []
var _art: Array[Texture2D] = []
var _leaf_note: Sketch
## What is picked on each tab, from 0.
var _picked: Array[int] = [0, 0, 0, 0]
## The drawing that tells about it, and the button that uses it.
var _facts: Array[Sketch] = []
var _use: Array[FORM.Push] = []
var _pressed_at := 0
var _wait := 0.0


var tricks_done: Array = []


func _init() -> void:
	_back = Panel.new()
	_back.mouse_filter = MOUSE_FILTER_STOP
	add_child(_back)
	build("BattleSOS", [
		["Rescued Toons", FORM.icon("cards"), _PINK, "Call for Help!"],
		["Friends", FORM.icon("toons"), _SKY, "Call for Help!"],
		["Doodle", FORM.icon("paw"), _LEAF, "Call for Help!"],
		["Prototypes", FORM.icon("ray"), _LILAC, "Call for Help!"],
	])
	for at: int in _SLOTS:
		var tile := Tile.new(_PINK, _draw_card, at)
		tile.pressed.connect(func() -> void: _pick(_TOONS, _leaf * _SLOTS + at))
		sheets[_TOONS].add_child(tile)
		_cards.append(tile)
	for by: int in [-1, 1]:
		var press := FORM.Push.new("Previous" if by < 0 else "Next", _PINK)
		press.pressed.connect(_turn.bind(by))
		sheets[_TOONS].add_child(press)
		_turns.append(press)
	_leaf_note = Sketch.new(func(on: Sketch) -> void: line(on, "Page %d of %d" % [_leaf + 1, _leaves()], on.size.y * 0.5, px))
	sheets[_TOONS].add_child(_leaf_note)
	sheets[_FRIENDS].add_child(_names_shelf)
	sheets[_DOODLE].add_child(_pet)
	for at: int in _TRICKS.size():
		var tile := Tile.new(_LEAF, _draw_trick, at)
		tile.pressed.connect(_pick.bind(_DOODLE, at))
		sheets[_DOODLE].add_child(tile)
		_tricks.append(tile)
	for at: int in _LAB.COUNT:
		_art.append(_LAB.icon(at))
		var tile := Tile.new(_LAB.INKS[at].darkened(0.1), _draw_gadget, at)
		tile.pressed.connect(_pick.bind(_PROTO, at))
		sheets[_PROTO].add_child(tile)
		_gadgets.append(tile)
	var looks: Array[Callable] = [_tell_card, _tell_friend, _tell_doodle, _tell_gadget]
	for at: int in sheets.size():
		var facts := Sketch.new(looks[at])
		sheets[at].add_child(facts)
		_facts.append(facts)
		var press := FORM.Push.new("", FORM.GREEN)
		press.pressed.connect(_go)
		sheets[at].add_child(press)
		_use.append(press)
	_close = FORM.Push.new("Close", FORM.RED)
	_close.pressed.connect(func() -> void: visible = false)
	add_child(_close)
	_deck.face_ready.connect(_redraw)
	add_child(_deck)
	add_child(_faces)
	ToonGui.style_title(title, FORM.YELLOW, 32)


func open(view: Vector2) -> void:
	_held = _REWARDS.sos_cards()
	_find_friends()
	_pet_card = _KENNEL.detail_card()
	# The first time, the tab that has something on it is in front.
	if not _opened:
		_opened = true
		var ready_tabs: Array[bool] = [not _held.is_empty(), not _online.is_empty(), not _pet_card.is_empty(), _REWARDS.prototype_count() > 0]
		open_tab(maxi(ready_tabs.find(true), 0))
	visible = true
	_view = Vector2.ZERO
	layout(view)
	fill()


func layout(view: Vector2) -> void:
	if view == _view:
		return
	_view = view
	var tall := view.y * 0.88
	var page := Vector2(minf(tall * 1.5, view.x * 0.96), tall)
	position = ((view - page) * 0.5).round()
	size = page
	_back.position = Vector2.ZERO
	_back.size = page
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.99, 0.95, 0.78)
	paper.border_color = FORM.INK
	paper.set_border_width_all(4)
	paper.set_corner_radius_all(26)
	paper.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	paper.shadow_size = 10
	_back.add_theme_stylebox_override("panel", paper)
	super(page)
	ToonGui.style_title(title, FORM.YELLOW, int(page.y * 0.062))
	title.position = Vector2(0.0, page.y * 0.012)
	title.size = Vector2(page.x, page.y * 0.085)
	_close.put(Rect2(page.x * 0.865, page.y * 0.022, page.x * 0.115, page.y * 0.062), px)


func open_tab(at: int) -> void:
	super(at)
	fill()


## Friends come and go while the menu is open.
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.5
		_find_friends()
		if tab == _FRIENDS:
			fill()


func seat() -> void:
	var left := room.size.x * 0.64
	var row := px * 2.4
	var button := px * 3.0
	var side := Rect2(room.position.x + left + 4.0, room.position.y, room.size.x - left - 4.0, room.size.y)
	for at: int in sheets.size():
		var facts := side
		if at == _PROTO:
			facts = Rect2(room.position.x, room.end.y - button - px * 3.4, room.size.x, px * 3.4)
		else:
			facts.size.y -= button + 6.0
		# With nothing to pick, the words about how to get some have the whole page.
		if _bare(at):
			facts = room
		_use[at].visible = not _bare(at)
		_facts[at].put(facts)
		var spot := Rect2(side.position.x, room.end.y - button, side.size.x - 3.0, button - 2.0)
		if at == _PROTO:
			spot = Rect2(room.get_center().x - side.size.x * 0.5, room.end.y - button, side.size.x, button - 2.0)
		_use[at].put(spot, int(px * 1.35))
	var turning := _leaves() > 1
	var cell := Vector2(left / 4.0, (room.size.y - (row if turning else 0.0)) / 3.0)
	for tile: Tile in _cards:
		tile.put(Rect2(room.position + Vector2(float(tile.at % 4), floorf(float(tile.at) / 4.0)) * cell, cell - Vector2(5.0, 5.0)), px)
	for at: int in _turns.size():
		_turns[at].visible = turning
		_turns[at].put(Rect2(room.position.x + (0.0 if at == 0 else left - px * 8.0 - 5.0), room.end.y - row + 3.0, px * 8.0, row - 4.0), px)
	_leaf_note.visible = turning
	_leaf_note.put(Rect2(room.position.x + px * 8.0, room.end.y - row, left - px * 16.0, row))
	_names_shelf.put(Rect2(room.position, Vector2(left - 2.0, room.size.y)), 2, px * 5.0, px)
	var half := left * 0.5
	var portrait := minf(half * 1.2, room.size.y)
	_pet.position = room.position + Vector2((half - portrait) * 0.5, (room.size.y - portrait) * 0.5)
	_pet.size = Vector2.ONE * portrait
	var each := room.size.y / float(_tricks.size())
	for tile: Tile in _tricks:
		tile.put(Rect2(room.position.x + half, room.position.y + each * float(tile.at), half - 6.0, each - 4.0), px)
	var wide := room.size.x / float(_gadgets.size())
	for tile: Tile in _gadgets:
		tile.put(Rect2(room.position.x + wide * float(tile.at) + 4.0, room.position.y, wide - 10.0, room.size.y - button - px * 3.4 - 8.0), int(px * 1.1))


## Nothing to pick on this tab.
func _bare(sheet: int) -> bool:
	return [_held.is_empty(), _online.is_empty(), _pet_card.is_empty(), false][sheet]


func fill() -> void:
	if _use[tab].visible == _bare(tab):
		seat()
	match tab:
		_TOONS:
			_picked[_TOONS] = clampi(_picked[_TOONS], 0, maxi(_held.size() - 1, 0))
			for tile: Tile in _cards:
				var at := _leaf * _SLOTS + tile.at
				var has := at < _held.size()
				tile.mouse_filter = MOUSE_FILTER_PASS if has else MOUSE_FILTER_IGNORE
				tile.visible = not _held.is_empty()
				tile.show_as(not has or why_not(_held[at]) != "", has and at == _picked[_TOONS])
		_FRIENDS:
			_show_friends()
		_DOODLE:
			var dna: Array = _pet_card.get("dna", [])
			_pet.visible = not dna.is_empty()
			if not dna.is_empty():
				if dna != _pet_dna:
					_pet_dna = dna
					_pet.show_pet(dna)
				_pet.play(_picked[_DOODLE])
			for tile: Tile in _tricks:
				tile.visible = not dna.is_empty()
				tile.show_as(false, tile.at == _picked[_DOODLE])
		_PROTO:
			for tile: Tile in _gadgets:
				tile.show_as(_gadget_no(tile.at) != "", tile.at == _picked[_PROTO])
	var labels: PackedStringArray = ["Call!", "Call for Help!", "Do the Trick!", "Use It!"]
	_use[tab].say(labels[tab])
	_use[tab].disabled = not _can_go()
	_use[tab].queue_redraw()
	_facts[tab].queue_redraw()


func _redraw() -> void:
	for tile: Tile in _cards:
		tile.queue_redraw()
	_facts[_TOONS].queue_redraw()


func _leaves() -> int:
	return maxi(ceili(float(_held.size()) / float(_SLOTS)), 1)


func _turn(by: int) -> void:
	_leaf = posmod(_leaf + by, _leaves())
	_picked[_TOONS] = _leaf * _SLOTS
	_leaf_note.queue_redraw()
	fill()


## A click picks. A second click on the same one uses it, like the big button.
func _pick(sheet: int, at: int) -> void:
	var now := Time.get_ticks_msec()
	var again := _picked[sheet] == at and now - _pressed_at < _TWICE
	_pressed_at = now
	_picked[sheet] = at
	fill()
	if again:
		_go()


func _can_go() -> bool:
	match tab:
		_TOONS:
			return _picked[_TOONS] < _held.size() and why_not(_held[_picked[_TOONS]]) == ""
		_FRIENDS:
			return _picked[_FRIENDS] < _online.size()
		_DOODLE:
			return not _pet_card.is_empty()
	return _gadget_no(_picked[_PROTO]) == ""


func _go() -> void:
	if not _can_go():
		return
	match tab:
		_TOONS:
			called.emit(int((_held[_picked[_TOONS]] as Dictionary).get("id", 0)))
		_FRIENDS:
			friend_called.emit(int((_online[_picked[_FRIENDS]] as Dictionary)["av"]))
		_DOODLE:
			trick_picked.emit(_picked[_DOODLE])
		_PROTO:
			prototype_picked.emit(_picked[_PROTO])


# Rescued Toons


## Why a card would be wasted right now, or nothing. TownBattle.checkHealTrapLure: Lure
## needs a Cog that is not lured yet, and Trap one that has no trap either.
func why_not(card: Dictionary) -> String:
	var track := int(card.get("track", 0))
	if track != 1 and track != 2:
		return ""
	var standing := cogs.filter(func(cog: Variant) -> bool: return cog is Dictionary and int((cog as Dictionary).get("hp", 0)) > 0)
	if standing.is_empty():
		return ""
	for cog: Dictionary in standing:
		var trap: Variant = cog.get("trap", {})
		var trapped := trap is Dictionary and not (trap as Dictionary).is_empty()
		if not bool(cog.get("lured", false)) and (track == 2 or not trapped):
			return ""
	return "Every Cog is lured already." if track == 2 else "Every Cog is lured or has a trap."


func _draw_card(tile: Tile) -> void:
	var at := _leaf * _SLOTS + tile.at
	if at >= _held.size():
		mystery(tile, tile.inside().get_center(), tile.size.y * 0.42, FORM.GREY)
		return
	var card: Dictionary = _held[at]
	_DECK.draw_card(tile, Rect2(Vector2.ZERO, tile.size), card, _deck.face_of(int(card.get("id", 0))))
	if why_not(card) != "":
		ART.shape(tile, tile.inside(), tile.size.y * 0.09, Color(0.35, 0.35, 0.45, 0.6), Color(0.35, 0.35, 0.45, 0.6))
		ART.fit(tile, "Unavailable", tile.inside().get_center(), int(tile.px * 1.15), tile.size.x - 12.0, Color.WHITE, 0.5, FORM.INK, 5)
	if tile.chosen or tile.lit():
		ART.shape(tile, tile.inside(), tile.size.y * 0.09, Color.TRANSPARENT, Color.TRANSPARENT, FORM.YELLOW, 4.0)


func _tell_card(on: Sketch) -> void:
	panel(on, _PINK)
	if _held.is_empty():
		_nothing(on, "cards", "You have no SOS cards.\n\nRescue a Toon from the V.P. at Sellbot HQ, and they will come when you call!")
		return
	var card: Dictionary = _held[_picked[_TOONS]]
	var wide := on.size.x - 27.0
	var tall := minf(wide / 1.37, on.size.y * 0.5)
	wide = tall * 1.37
	_DECK.draw_card(on, Rect2((on.size.x - 3.0 - wide) * 0.5, 12.0, wide, tall), card, _deck.face_of(int(card.get("id", 0))))
	var no := why_not(card)
	var left := on.size.y - tall - 24.0
	prose(on, _DECK.card_help(card), Rect2(14.0, tall + 16.0, on.size.x - 31.0, left * 0.6), int(px * 1.1))
	var calls := int(card.get("calls", 0))
	var last := no if no != "" else "You can call %s." % ("once more" if calls == 1 else "%d more times" % calls)
	prose(on, last, Rect2(14.0, tall + 14.0 + left * 0.62, on.size.x - 31.0, left * 0.34), px, FORM.RED.darkened(0.2) if no != "" else _PINK.darkened(0.5))


# Friends


func _find_friends() -> void:
	_online.clear()
	var mine := String(ToonNet.latest("toon:%d" % ToonNet.peer_id()).get("place", ""))
	for friend: Dictionary in FriendsBook.page(1):
		var av := FriendsBook.avatar_of(friend)
		var where := ToonSocial.lookup(av)
		if av <= 0 or where.is_empty() or partners.any(func(peer: int) -> bool: return int(ToonNet.latest("toon:%d" % peer).get("av", 0)) == av):
			continue
		# DistributedFactory.setFactoryToonIdList. Inside, only those who came along can help.
		if indoors and String(where.get("place", "")) != mine:
			continue
		_online.append({"av": av, "name": FriendsBook.shown_name(friend), "where": where})


func _show_friends() -> void:
	_picked[_FRIENDS] = clampi(_picked[_FRIENDS], 0, maxi(_online.size() - 1, 0))
	while _names_shelf.tiles.size() < _online.size():
		var at := _names_shelf.tiles.size()
		var made := Tile.new(_SKY, _draw_friend, at)
		made.pressed.connect(_pick.bind(_FRIENDS, at))
		_names_shelf.add(made)
	for tile: Tile in _names_shelf.tiles:
		tile.visible = tile.at < _online.size()
		tile.show_as(false, tile.at == _picked[_FRIENDS])
	_names_shelf.put(Rect2(_names_shelf.position, _names_shelf.size), 2, px * 5.0, px)


func _friend_face(friend: Dictionary) -> Texture2D:
	var where: Dictionary = friend["where"]
	var style: Variant = where.get("style", {})
	var worn: Variant = where.get("accessories", {})
	return _faces.face(int(friend["av"]), style if style is Dictionary else {}, worn if worn is Dictionary else {})


func _draw_friend(tile: Tile) -> void:
	if tile.at >= _online.size():
		return
	var friend: Dictionary = _online[tile.at]
	var by := tile.size.y * 0.38
	ART.medal(tile, Vector2(by * 1.3, tile.size.y * 0.48), by, _SKY, null, 0.0)
	var face := _friend_face(friend)
	if face != null:
		tile.draw_texture_rect(face, Rect2(Vector2(by * 1.3, tile.size.y * 0.48) - Vector2.ONE * by * 0.85, Vector2.ONE * by * 1.7), false)
	var x := by * 2.6
	ART.fit(tile, String(friend["name"]), Vector2(x, tile.size.y * 0.33), int(tile.px * 1.1), tile.size.x - x - 8.0, FORM.INK, 0.0)
	ART.fit(tile, _LOOK.place_of(friend["where"]), Vector2(x, tile.size.y * 0.65), tile.px - 1, tile.size.x - x - 8.0, Color(FORM.INK, 0.75), 0.0)


func _tell_friend(on: Sketch) -> void:
	panel(on, _SKY)
	if _online.is_empty():
		_nothing(on, "toons", "Friends can't come in here.\n\nOnly the Toons who came along can help." if indoors else "No friends to call!\n\nWhen a friend is online, you can ask them to join your battle.")
		return
	var friend: Dictionary = _online[_picked[_FRIENDS]]
	var where: Dictionary = friend["where"]
	var by := minf(on.size.x * 0.26, on.size.y * 0.2)
	var hub := Vector2(on.size.x * 0.5, by + 16.0)
	ART.medal(on, hub, by, _SKY, null, 0.0)
	var face := _friend_face(friend)
	if face != null:
		on.draw_texture_rect(face, Rect2(hub - Vector2.ONE * by * 0.85, Vector2.ONE * by * 1.7), false)
	var y := by * 2.0 + 24.0 + px
	y = line(on, String(friend["name"]), y, int(px * 1.3))
	y = line(on, "%d / %d Laff" % [int(where.get("hp", 0)), int(where.get("max_hp", 0))], y, px, FORM.GREEN.darkened(0.45))
	y = line(on, _LOOK.place_of(where), y, px, Color(FORM.INK, 0.75))
	prose(on, "Calls out to them, and they can come right to you. It takes your turn this round.", Rect2(14.0, y, on.size.x - 31.0, on.size.y - y - 12.0), px)


# The Doodle


func _odds(trick: int) -> Vector2:
	var facts := _KENNEL.battle_facts()
	return _KENNEL.trick_odds(trick, facts["skill"], bool(facts["happy"]), _times(trick))


func _times(trick: int) -> int:
	return int(tricks_done[trick]) if trick < tricks_done.size() else 0


func _draw_trick(tile: Tile) -> void:
	var odds := _odds(tile.at)
	var middle := tile.size.y * 0.46
	ART.fit(tile, _TRICKS[tile.at], Vector2(12.0, middle), int(tile.px * 1.1), tile.size.x * 0.44, FORM.INK, 0.0)
	ART.fit(tile, "+%d" % int(odds.y), Vector2(tile.size.x * 0.68, middle), int(tile.px * 1.1), tile.size.x * 0.18, FORM.GREEN.darkened(0.45), 1.0)
	ART.fit(tile, "%d%%" % roundi(odds.x * 100.0), Vector2(tile.size.x - 12.0, middle), tile.px, tile.size.x * 0.24, Color(FORM.INK, 0.8), 1.0)


func _tell_doodle(on: Sketch) -> void:
	panel(on, _LEAF)
	if _pet_card.is_empty():
		_nothing(on, "paw", "You don't have a Doodle yet.\n\nAdopt one at a Pet Shop, and its tricks can heal your whole group!")
		return
	var called_it := String(_pet_card.get("name", ""))
	var y := px * 1.9
	y = line(on, called_it if called_it != "" else "Your Doodle", y, int(px * 1.35))
	var moods: Dictionary = load(_PAGES)._MOODS
	y = line(on, "Feeling %s" % String(moods.get(_pet_card.get("mood", ""), "Content")), y, px, _LEAF.darkened(0.5))
	rule(on, y, _LEAF)
	y += px * 1.2
	var trick := _picked[_DOODLE]
	var odds := _odds(trick)
	y = line(on, _TRICKS[trick], y, int(px * 1.2))
	y = pair(on, "Heals everyone", "%d Laff" % int(odds.y), y, px)
	y = pair(on, "Chance to work", "%d%%" % roundi(odds.x * 100.0), y, px)
	ART.bar(on, Rect2(16.0, y - px * 0.4, on.size.x - 35.0, px * 0.6), odds.x, 0.0, _LEAF)
	y += px * 1.0
	prose(on, _KENNEL.EFFECTS[trick], Rect2(14.0, y, on.size.x - 31.0, px * 2.8), px, _LEAF.darkened(0.55))
	y += px * 3.0
	var tip := "A trick that works makes your Doodle better at it."
	if _times(trick) > 0 and trick != _KENNEL.JUMP:
		tip = "Your Doodle is getting tired of this trick. Try another one."
	if not bool(_KENNEL.battle_facts()["happy"]):
		tip = "An unhappy Doodle often won't listen. Feed it and play with it."
	prose(on, tip, Rect2(14.0, y, on.size.x - 31.0, on.size.y - y - 12.0), px, Color(FORM.INK, 0.75))


# Prototypes


func _gadget_no(which: int) -> String:
	if _REWARDS.prototypes()[which] <= 0:
		return "You have none. Beat the C.R.D. at Protobot HQ to win some."
	if not _LAB.can_use(which, cogs):
		return "None of these Cogs can be %s." % ("shrunk" if which == _LAB.SHRINK else "frozen")
	return ""


func _draw_gadget(tile: Tile) -> void:
	var box := tile.inside()
	var stock := _REWARDS.prototypes()[tile.at]
	var side := minf(box.size.x * 0.8, box.size.y * 0.52)
	tile.draw_texture_rect(_art[tile.at], Rect2(box.get_center().x - side * 0.5, box.size.y * 0.05, side, side), false, Color(0.25, 0.25, 0.35, 0.4) if tile.dull else Color.WHITE)
	var middle := box.get_center().x
	ART.fit(tile, _LAB.NAMES[tile.at], Vector2(middle, box.size.y * 0.64), int(tile.px * 1.15), box.size.x - 12.0, FORM.INK)
	prose(tile, _LAB.WHAT[tile.at], Rect2(10.0, box.size.y * 0.69, box.size.x - 20.0, box.size.y * 0.18), tile.px - 1, Color(FORM.INK, 0.85))
	ART.fit(tile, "You have %d" % stock if stock > 0 else "None yet", Vector2(middle, box.size.y * 0.93), tile.px, box.size.x - 12.0, FORM.INK)


func _tell_gadget(on: Sketch) -> void:
	var no := _gadget_no(_picked[_PROTO])
	prose(on, no if no != "" else "Each Prototype works once.", Rect2(8.0, 0.0, on.size.x - 16.0, on.size.y), int(px * 1.1), FORM.RED.darkened(0.2) if no != "" else FORM.INK)


## A tab with nothing on it says how to get some.
func _nothing(on: Sketch, picture: String, words: String) -> void:
	var side := minf(on.size.x * 0.55, on.size.y * 0.34)
	on.draw_texture_rect(FORM.icon(picture), Rect2((on.size.x - side) * 0.5, on.size.y * 0.06, side, side), false)
	prose(on, words, Rect2(14.0, side + on.size.y * 0.1, on.size.x - 32.0, on.size.y - side - on.size.y * 0.14), px)
