extends "res://scenes/gui/bright_screen.gd"

## CatalogScreen. Clarabelle's Cattlelog, with what is for sale sorted under tabs. An order
## waits in the mailbox until it is accepted.

signal finished

const _SPEECH_BOX := preload("res://scenes/chat/speech_box.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _ISSUE := "res://assets/catalog/issue.json"
const _CLARA := preload("res://assets/gui/catalog/clarabelle.png")
const _CLARA_COLS := 11
const _CLARA_CELL: int = 128
const _CLARA_FRAMES := 242
const _TANK := preload("res://scenes/fishing/fish_tank.gd")
const _WEEK := 604800.0
const _GARDEN := preload("res://scenes/estate/garden.gd")
const _HOUSE := preload("res://scenes/estate/estate_house.gd")
const _FURNITURE := preload("res://scenes/interiors/house_furniture.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _WEAR := preload("res://scenes/pets/doodle_wear.gd")
const _BADGES := preload("res://scenes/catalog/bound_badge.gd")
const _PICTURE := preload("res://scenes/catalog/item_picture.gd")
const _BOOTH := preload("res://scenes/interiors/house_pictures.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _GIFTS := preload("res://scenes/gifts/gift_book.gd")
const _FRIENDS := preload("res://scenes/gifts/gift_friends.gd")
const _EDITS := preload("res://scenes/catalog/catalog_edits.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const RODS: PackedStringArray = ["Twig Rod", "Bamboo Rod", "Hardwood Rod", "Steel Rod", "Gold Rod"]
const _ROD_PRICES: Array[int] = [0, 400, 800, 1200, 2000]
const _ON_PAGE := 8
## Each tab, its color, and the kinds of things under it. The first one has everything
## that changes from week to week, so of the gloves only the weekly ones are in it.
const _TABS: Array[Array] = [
	["New This Week", LOOK.RED, ["clothing", "accessory", _GLOVE_BOOK.KIND, "furniture", "window", "wallpaper", "flooring", "moulding", "wainscoting", "phrase", "emote", "nametag", "pole", "trick"]],
	["Clothes", LOOK.PINK, ["clothing"]],
	["Accessories", LOOK.PURPLE, ["accessory"]],
	["Gloves", Color(0.93, 0.68, 0.12), [_GLOVE_BOOK.KIND]],
	["Furniture", LOOK.ORANGE, ["furniture", "window"]],
	["Walls & Floors", LOOK.TEAL, ["wallpaper", "flooring", "moulding", "wainscoting"]],
	["Chat & Names", LOOK.BLUE, ["phrase", "emote", "nametag"]],
	["Fun Stuff", LOOK.GREEN, ["pole", "rental", "garden"]],
	["Doodles", Color(0.45, 0.62, 0.95), ["doodle", "trick"]],
	["Houses", Color(0.8, 0.5, 0.25), ["house"]],
]
## What a clothing ticket pays for.
const _TICKET_KINDS: Array[String] = ["clothing", _GLOVE_BOOK.KIND]
const _GREETING := "Hello! Thanks for calling Clarabelle's Cattlelog. Can I help you?"
const _BROKE := "You don't have enough jellybeans for that."
const _OWNED := "You already have that."
const _DOODLES := "Dress up your doodle! Put it on at the dog house by your home."
const _HOUSES := "Brand new houses! Order one and it moves to your estate when you open your mail."
const _GLOVES := "Custom gloves! You can change the colors of most pairs in the wardrobe in your house, but the weekly ones only come in their own."
const _MOVED := "All moved in! Step outside and see your house."

## The Toon's own ToonTasks, which count its clothing tickets. A separate copy would be
## saved over later, which gives the ticket back.
var tasks: ToonTasks
var _style: ToonStyle
var _items: Array[Dictionary] = []
var _tab := 0
var _page := 0
var _spoken := _GREETING
var _tabs: Array[Button] = []
var _cells: Array[Control] = []
var _prev: Button
var _next: Button
var _hang: Button
var _clara: TextureRect
var _clara_frame: AtlasTexture
var _clara_time := 0.0
var _gift: Button
## The friend that gifts are for. Nothing is in it when shopping for yourself.
var _friend: Dictionary = {}
## How long the district has to answer about a friend. Zero when it is not being asked.
var _asking := 0.0
## The gift whose button was pressed once. Pressing it again sends it.
var _armed := ""
## What became of each gift in this call: "sending", "sent" or "has".
var _given: Dictionary[String, String] = {}
## The gift each number sent is for.
var _numbers: Dictionary[String, Dictionary] = {}


func open(style: ToonStyle, _actor: ToonActor) -> void:
	_style = style
	_items = _issue(style)
	if tasks == null:
		tasks = ToonTasks.for_selected()


func _init() -> void:
	super()
	wide = 1180.0
	tall = 696.0
	dim = 0.45


func _build() -> void:
	var booth := _BOOTH.new()
	add_child(booth)
	for index in _TABS.size():
		_tabs.append(BUTTON.make(card, "", String(_TABS[index][0]), _TABS[index][1] as Color, _open_tab.bind(index)))
	for index in _ON_PAGE:
		var cell := Control.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.draw.connect(_draw_cell.bind(cell))
		card.add_child(cell)
		var picture := _PICTURE.new()
		picture.name = "Picture"
		picture.spin = true
		picture.booth = booth
		cell.add_child(picture)
		var buy := BUTTON.make(cell, "", "Buy", LOOK.GREEN, _pressed_buy.bind(cell))
		buy.name = "Buy"
		buy.set("letters", 19.0)
		_cells.append(cell)
	_prev = BUTTON.make(card, "", "<  Back", LOOK.ORANGE, _turn.bind(-1))
	_next = BUTTON.make(card, "", "Next  >", LOOK.ORANGE, _turn.bind(1))
	_hang = BUTTON.make(card, "no", "Hang Up", LOOK.RED, _hang_up)
	_gift = BUTTON.make(card, "", "Send a Gift", LOOK.PINK, _pressed_gift)
	_clara_frame = AtlasTexture.new()
	_clara_frame.atlas = _CLARA
	_clara_frame.region = Rect2(0, 0, _CLARA_CELL, _CLARA_CELL)
	_clara = TextureRect.new()
	_clara.texture = _clara_frame
	_clara.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clara.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_clara)
	var social := ToonSocial.live()
	if social != null:
		social.gift_told.connect(_gift_told)
	_show_page()


func _seat() -> void:
	for index in _tabs.size():
		_tabs[index].call("seat", 22.0, 72.0 + 62.0 * index, 158.0, 52.0, k)
		_tabs[index].set("letters", 20.0)
	for index in _cells.size():
		var cell := _cells[index]
		cell.position = Vector2(194.0 + (index % 4) * 175.0, 70.0 + (index / 4) * 284.0) * k
		cell.size = Vector2(168.0, 277.0) * k
		var picture := cell.get_node("Picture") as Control
		picture.position = Vector2(18.0, 24.0) * k
		picture.size = Vector2(132.0, 126.0) * k
		cell.get_node("Buy").call("seat", 14.0, 230.0, 140.0, 36.0, k)
		picture.queue_redraw()
		cell.queue_redraw()
	_prev.call("seat", 316.0, 643.0, 116.0, 36.0, k)
	_next.call("seat", 652.0, 643.0, 116.0, 36.0, k)
	_gift.call("seat", 22.0, 638.0, 158.0, 42.0, k)
	_gift.set("letters", 19.0)
	_hang.call("seat", 936.0, 628.0, 188.0, 46.0, k)
	_clara.position = Vector2(920.0, 266.0) * k
	_clara.size = Vector2(220.0, 220.0) * k


func _process(delta: float) -> void:
	if _asking > 0.0:
		_asking -= delta
		if _asking <= 0.0:
			_stop_gifts("I can't reach the post office in this district. Try sending a gift later!")
	_clara_time += delta
	var frame := int(_clara_time * 24.0) % _CLARA_FRAMES
	_clara_frame.region = Rect2(frame % _CLARA_COLS * _CLARA_CELL, frame / _CLARA_COLS * _CLARA_CELL, _CLARA_CELL, _CLARA_CELL)


## A name tag or a name font is worn like an accessory, but is sold beside the SpeedChat phrases.
static func _sort(item: Dictionary) -> String:
	return "nametag" if _MODEL.is_drawn(item) else String(item.get("kind", ""))


## The items under the open tab.
func _shown() -> Array[Dictionary]:
	var kinds := _TABS[_tab][2] as Array
	if _tab > 0:
		return _items.filter(func(item: Dictionary) -> bool: return kinds.has(_sort(item)))
	# One of each kind in turn, so the first page has a bit of everything.
	var piles: Array[Array] = []
	for kind: String in kinds:
		piles.append(_items.filter(func(item: Dictionary) -> bool:
			return _sort(item) == kind and (kind != _GLOVE_BOOK.KIND or _GLOVE_BOOK.is_weekly(int(item["id"])))))
	var mixed: Array[Dictionary] = []
	var deep := 0
	while piles.any(func(pile: Array) -> bool: return pile.size() > deep):
		for pile in piles:
			if deep < pile.size():
				mixed.append(pile[deep] as Dictionary)
		deep += 1
	return mixed


func _pages() -> int:
	return maxi(ceili(_shown().size() / float(_ON_PAGE)), 1)


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Clarabelle's Cattlelog" if _friend.is_empty() else "Gifts for %s" % _called(), LOOK.RED if _friend.is_empty() else LOOK.PINK, k)
	# Cow spots along the top.
	for spot: Vector3 in [Vector3(60, 27, 19), Vector3(86, 36, 13), Vector3(170, 22, 13), Vector3(262, 34, 17), Vector3(284, 25, 11), Vector3(336, 40, 10), Vector3(836, 24, 14), Vector3(860, 34, 18), Vector3(956, 38, 11), Vector3(1010, 24, 15), Vector3(1092, 35, 19), Vector3(1118, 25, 12)]:
		card.draw_circle(Vector2(spot.x, spot.y) * k, spot.z * k, Color(0.24, 0.15, 0.12), true, -1.0, true)
	put("Page %d of %d" % [_page + 1, _pages()], 542.0, 661.0, 19.0, 190.0)
	var bubble := _SPEECH_BOX.make(_SPEECH_BOX.NPC_RIM, 20.0 * k, Vector2.ZERO) as _SPEECH_BOX
	bubble.tip = Vector2(1016.0, 262.0) * k
	bubble.tail_at = 0.4
	var talk := box(908.0, 74.0, 244.0, 164.0)
	card.draw_style_box(bubble, talk)
	SHEET.wrap(card, _spoken, talk.grow(-14.0 * k), int(21.0 * k), LOOK.INK)
	SHEET.slot(card, box(912.0, 258.0, 236.0, 236.0), LOOK.GREEN, k)
	SHEET.slot(card, box(912.0, 506.0, 236.0, 60.0), Color(0.82, 0.68, 0.45), k)
	SHEET.bean(card, Vector2(946.0, 536.0) * k, 42.0 * k)
	put(_commas(_have()), 1056.0, 528.0, 28.0, 160.0, LOOK.INK)
	put("jellybeans", 1056.0, 551.0, 13.0, 160.0)
	var coming := _CLOSET.mail_count() + _CLOSET.mail_waiting()
	var tickets := _tickets()
	var words := "%d order%s in the mail" % [coming, "" if coming == 1 else "s"] if coming > 0 else ""
	if tickets > 0 and _friend.is_empty():
		words = "%d clothing ticket%s to use" % [tickets, "" if tickets == 1 else "s"]
	put(words, 1030.0, 594.0, 17.0, 230.0)


func _draw_cell(cell: Control) -> void:
	var item := cell.get_meta("item", {}) as Dictionary
	if item.is_empty():
		return
	var kind := String(item["kind"])
	var tint := _tint(kind)
	SHEET.slot(cell, Rect2(Vector2.ZERO, cell.size), tint, k)
	if kind in ["clothing", "accessory", _GLOVE_BOOK.KIND]:
		_BADGES.draw(cell, item, Vector2(cell.size.x - 19.0 * k, 19.0 * k), 28.0 * k)
	LOOK.ART.write(cell, _MODEL.kind_name(kind, item), Vector2(84.0, 15.0) * k, int(13.0 * k), 150.0 * k, tint.darkened(0.35))
	SHEET.wrap(cell, _MODEL.title(item), Rect2(Vector2(9.0, 153.0) * k, Vector2(150.0, 40.0) * k), int(18.0 * k), LOOK.INK)
	var price := int(item.get("price", 0))
	if price == 0:
		LOOK.ART.write(cell, "Free", Vector2(84.0, 211.0) * k, int(23.0 * k), 120.0 * k, LOOK.GREEN.darkened(0.35))
		return
	var short := price > _have() and (not _friend.is_empty() or not _CLOSET.owns(item))
	SHEET.bean(cell, Vector2(48.0, 211.0) * k, 30.0 * k)
	LOOK.ART.write(cell, _commas(price), Vector2(68.0, 211.0) * k, int(24.0 * k), 90.0 * k, LOOK.RED.darkened(0.15) if short else LOOK.INK, Color.TRANSPARENT, 0, 0.0)


func _show_page() -> void:
	var rows := _shown()
	_page = clampi(_page, 0, _pages() - 1)
	for index in _tabs.size():
		_tabs[index].set("faded", index != _tab)
		_tabs[index].call("change", "", String(_TABS[index][0]), _TABS[index][1] as Color, not _friend.is_empty() and String(_TABS[index][0]) == "Houses")
		_tabs[index].queue_redraw()
	_gift.call("change", "", "Send a Gift" if _friend.is_empty() else "Stop Gifting", LOOK.PINK if _friend.is_empty() else LOOK.ORANGE, _asking > 0.0)
	_prev.call("change", "", "<  Back", LOOK.ORANGE, _page <= 0)
	_next.call("change", "", "Next  >", LOOK.ORANGE, _page >= _pages() - 1)
	for index in _cells.size():
		var at := _page * _ON_PAGE + index
		var cell := _cells[index]
		cell.visible = at < rows.size()
		var item: Dictionary = rows[at] if cell.visible else {}
		var picture := cell.get_node("Picture")
		if cell.get_meta("item", {}) != item:
			cell.set_meta("item", item)
			picture.call("show_item", item)
		if cell.visible:
			_label_buy(cell.get_node("Buy") as Button, item)
		cell.queue_redraw()
	card.queue_redraw()


func _label_buy(buy: Button, item: Dictionary) -> void:
	var kind := String(item["kind"])
	var id := int(item.get("id", 0))
	if not _friend.is_empty():
		_label_gift(buy, item)
	elif _CLOSET._pending(item):
		buy.call("change", "", "In the Mail", LOOK.GREY, true)
	elif kind == "house" and _CLOSET.has_house(id):
		var here := _CLOSET.house() == id
		buy.call("change", "", "You Live Here" if here else "Move In", LOOK.BLUE, here)
	elif _CLOSET.owns(item):
		buy.call("change", "", "Got It!", LOOK.GREY, true)
	elif kind in _TICKET_KINDS and _tickets() > 0:
		buy.call("change", "", "Use a Ticket", LOOK.PURPLE, false)
	else:
		buy.call("change", "", "Get It" if int(item.get("price", 0)) == 0 else "Buy", LOOK.GREEN, false)


func _open_tab(index: int) -> void:
	_armed = ""
	_tab = index
	_page = 0
	_spoken = String({"Houses": _HOUSES, "Gloves": _GLOVES, "Doodles": _DOODLES}.get(String(_TABS[index][0]), _GREETING))
	if not _friend.is_empty():
		_spoken = "Pick something nice for %s!" % _called()
	if _shown().is_empty() and not _friend.is_empty():
		_spoken = "I don't have any of those to send as a gift this week."
	elif _shown().is_empty():
		_spoken = "I don't have any of those this week. Call me again soon!"
	_show_page()


# ---- Gifts for friends ----

func _pressed_gift() -> void:
	if not _friend.is_empty():
		_stop_gifts("All done with gifts! Anything for yourself?")
	elif not ToonNet.networked():
		_say("I can only send gifts while you are playing online.")
	else:
		var list := _FRIENDS.new()
		list.picked.connect(_start_gifts)
		add_child(list)


func _start_gifts(friend: Dictionary) -> void:
	_friend = friend
	_asking = 5.0
	_armed = ""
	_given.clear()
	_say("Let me see if there's room in %s's mailbox..." % _called())
	_restock()
	_GIFTS.ask(FriendsBook.avatar_of(friend))


func _stop_gifts(line: String) -> void:
	_friend = {}
	_asking = 0.0
	_armed = ""
	_say(line)
	_restock()


## Clothes are cut for the friend, and only what can be a gift is shown.
func _restock() -> void:
	if _friend.is_empty():
		_items = _issue(_style)
	else:
		var look: Variant = ToonSocial.lookup(FriendsBook.avatar_of(_friend)).get("style", _friend.get("style", {}))
		var theirs := ToonStyle.from_dict(look) if look is Dictionary and not (look as Dictionary).is_empty() else null
		_items = _issue(theirs).filter(_GIFTS.can_gift)
		if String(_TABS[_tab][0]) == "Houses":
			_tab = 0
	_page = 0
	_show_page()


func _called() -> String:
	return FriendsBook.shown_name(_friend)


static func _gift_key(item: Dictionary) -> String:
	return "%s:%d:%d" % [String(item.get("kind", "")), int(item.get("id", -1)), int(item.get("color_index", 0))]


func _label_gift(buy: Button, item: Dictionary) -> void:
	var key := _gift_key(item)
	match String(_given.get(key, "")):
		"sending":
			buy.call("change", "", "Sending...", LOOK.GREY, true)
		"sent":
			buy.call("change", "", "Sent!", LOOK.GREY, true)
		"has":
			buy.call("change", "", "Has It", LOOK.GREY, true)
		_:
			buy.call("change", "", "Yes, Send It!" if _armed == key else "Send", LOOK.GREEN if _armed == key else LOOK.PINK, _asking > 0.0)


func _give(item: Dictionary) -> void:
	var key := _gift_key(item)
	var price := int(item.get("price", 0))
	if price > _have():
		_armed = ""
		_say(_BROKE)
	elif _armed != key:
		_armed = key
		_say("Send the %s to %s for %s jellybeans? Press again and it's on its way!" % [_MODEL.title(item), _called(), _commas(price)])
	else:
		_armed = ""
		var id := _GIFTS.send(FriendsBook.avatar_of(_friend), _called(), item)
		if id == "":
			_say(_BROKE)
		else:
			_given[key] = "sending"
			_numbers[id] = item
			_say("Wrapping it up...")
	_show_page()


func _gift_told(msg: Dictionary) -> void:
	var what := String(msg.get("do", ""))
	if what == "can" and _asking > 0.0 and int(msg.get("to_av", 0)) == FriendsBook.avatar_of(_friend):
		_asking = 0.0
		if bool(msg.get("ok", false)):
			_say("Pick something nice for %s!" % _called())
			_show_page()
		else:
			_stop_gifts("%s's mailbox is full of gifts already!" % _called())
		return
	var id := String(msg.get("id", ""))
	if not _numbers.has(id):
		return
	var item := _numbers[id]
	var theirs := not _friend.is_empty() and int(msg.get("to_av", FriendsBook.avatar_of(_friend))) == FriendsBook.avatar_of(_friend)
	if what == "sent":
		if String(_given.get(_gift_key(item), "")) == "sending":
			_given[_gift_key(item)] = "sent"
			if bool(msg.get("home", false)):
				_say("Excellent! Your gift is going to %s's mailbox." % _called())
			else:
				_say("Excellent! I'll keep it safe until %s is playing again." % _called())
	elif what == "back":
		_numbers.erase(id)
		if theirs:
			var has := String(msg.get("why", "")) == "has"
			if has:
				_given[_gift_key(item)] = "has"
			else:
				_given.erase(_gift_key(item))
			_say("Oh! %s already has that one. Here are your jellybeans back!" % _called() if has else "Oh dear, that one came back. Here are your jellybeans!")
	_show_page()


static func _have() -> int:
	return _BEANS.pouch() + _BEANS.bank() + _BEANS.vault()


func _tickets() -> int:
	return tasks.clothing_tickets if tasks != null else 0


static func _commas(amount: int) -> String:
	return preload("res://scenes/interiors/bank_gui.gd").commas(amount)


## The color of the tab a kind of thing is under.
static func _tint(kind: String) -> Color:
	for index in range(1, _TABS.size()):
		if (_TABS[index][2] as Array).has(kind):
			return _TABS[index][1] as Color
	return LOOK.ORANGE


func _purchase(item: Dictionary) -> void:
	if String(item.get("kind", "")) == "house" and _CLOSET.has_house(int(item.get("id", 0))):
		_CLOSET.move_in(int(item.get("id", 0)))
		_say(_MOVED)
		_show_page()
		return
	if _CLOSET.owns(item):
		_say(_OWNED)
		return
	var price := int(item.get("price", 0))
	var ticket := false
	if String(item.get("kind", "")) in _TICKET_KINDS:
		if tasks != null and tasks.clothing_tickets > 0:
			ticket = tasks.use_clothing_ticket()
	if not ticket and not _BEANS.take_beans(price):
		_say(_BROKE)
		return
	var posted := item.duplicate(true)
	posted["name"] = _MODEL.title(posted)
	_CLOSET.order(posted)
	_say("Your order has been placed. %s" % _when(String(posted.get("kind", ""))))
	_show_page()


static func _when(kind: String) -> String:
	var seconds := _CLOSET._delivery_seconds(kind)
	if seconds <= 0:
		return "It's already in your mailbox!"
	if seconds <= 60:
		return "It will be in your mailbox in a minute!"
	if seconds <= 3600:
		return "It will be in your mailbox in an hour!"
	return "It will be in your mailbox tomorrow!"


func _pressed_buy(cell: Control) -> void:
	var item := cell.get_meta("item", {}) as Dictionary
	if item.is_empty():
		return
	if _friend.is_empty():
		_purchase(item)
	else:
		_give(item)


func _say(line: String) -> void:
	_spoken = line
	card.queue_redraw()


func _turn(step: int) -> void:
	_armed = ""
	_page += step
	_show_page()


func _escape() -> void:
	_hang_up()


func _hang_up() -> void:
	call_deferred("_finish_hang_up")


func _finish_hang_up() -> void:
	finished.emit()
	queue_free()


func _issue(style: ToonStyle) -> Array[Dictionary]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ISSUE))
	if parsed is not Dictionary:
		return []
	var data: Dictionary = parsed
	var weeks: Array = data.get("weeks", [])
	var index := int(Time.get_unix_time_from_system() / _WEEK) % maxi(weeks.size(), 1)
	var rows: Array[Dictionary] = []
	var seen := {}
	_take(rows, seen, _month(data.get("months", [])), style)
	_take(rows, seen, _holiday_phrases(data.get("months", [])), style)
	if index >= 0 and index < weeks.size() and weeks[index] is Array:
		_take(rows, seen, weeks[index], style)
	_take(rows, seen, standing(), style)
	_take(rows, seen, _EDITS.extra(_lists_now(data.get("months", []))), style, true)
	return rows


## CatalogGenerator's year-round list, the houses and the gloves.
static func standing() -> Array[Dictionary]:
	var bag: Dictionary = _GARDEN.SPECIALS[_GARDEN.FERTILIZER]
	# 2880 minutes is 48 hours. The fertilizer is one bag at a time, the way
	# getPurchaseLimit has it.
	var found: Array[Dictionary] = [
		{"kind": "rental", "id": 1, "name": "48 Hours Of Cannons!", "price": 1000, "gender": "", "minutes": 2880},
		{"kind": "garden", "id": _GARDEN.FERTILIZER, "name": String(bag["name"]), "price": int(bag["price"]), "gender": ""},
	]
	found.append((load("res://scenes/slots/slot_odds.gd") as GDScript).call("for_sale"))
	found.append_array(_WEAR.for_sale())
	for house: Dictionary in _HOUSE.SHOP:
		found.append({"kind": "house", "id": house["id"], "name": house["name"], "price": house["price"], "gender": ""})
	found.append_array(_GLOVE_BOOK.for_sale())
	return found


static func rod_item(rod: int) -> Dictionary:
	return {"kind": "pole", "id": rod, "name": RODS[rod], "price": _ROD_PRICES[rod], "gender": ""}


## The lists for today's date, and those of any holiday that is running.
func _month(months: Array) -> Array:
	var found: Array = []
	for entry in _lists_now(months):
		found.append_array(entry.get("items", []))
	return found


## CatalogGenerator draws a few phrases for each holiday out of a long list, new ones
## every week, and never one this Toon already has.
func _holiday_phrases(months: Array) -> Array:
	var found: Array = []
	var dice := RandomNumberGenerator.new()
	for entry in _lists_now(months):
		for draw: Dictionary in entry.get("draws", []):
			var pool := (draw["items"] as Array).filter(func(item: Dictionary) -> bool: return (not _friend.is_empty() or not _CLOSET.owns(item)) and not found.has(item))
			dice.seed = hash([int(Time.get_unix_time_from_system() / _WEEK), entry.get("start", []), draw["count"]])
			for _pick in mini(int(draw["count"]), pool.size()):
				found.append(pool.pop_at(dice.randi() % pool.size()))
	return found


func _lists_now(months: Array) -> Array[Dictionary]:
	var now := ToonNet.clock()
	var month := int(now.get("month", 1))
	var day := int(now.get("day", 1))
	var found: Array[Dictionary] = []
	for entry in months:
		if entry is not Dictionary:
			continue
		var start: Array = entry.get("start", [])
		var ending: Array = entry.get("end", [])
		if start.size() < 2 or ending.size() < 2:
			continue
		var holidays: Array = entry.get("holidays", [])
		var on := holidays.any(func(id: Variant) -> bool: return _HOLIDAYS.running(int(id)))
		if on or _in_season(month, day, int(start[0]), int(start[1]), int(ending[0]), int(ending[1])):
			found.append(entry)
	return found


func _in_season(month: int, day: int, start_m: int, start_d: int, end_m: int, end_d: int) -> bool:
	var here := month * 100 + day
	var start := start_m * 100 + start_d
	var ending := end_m * 100 + end_d
	if start <= ending:
		return here >= start and here <= ending
	return here >= start or here <= ending


func _offer(item: Dictionary) -> Dictionary:
	if String(item.get("kind", "")) != "pole" or int(item.get("id", -1)) >= 0:
		return item
	var rod := _TANK.rod() + 1
	return rod_item(rod) if rod < RODS.size() else {}


func _take(rows: Array[Dictionary], seen: Dictionary, source: Array, style: ToonStyle, edited := false) -> void:
	for item in source:
		if item is not Dictionary:
			continue
		var offered := _offer(item)
		# The Developer page can take things out of the catalog or sell them at other times.
		if offered.is_empty() or (not edited and _EDITS.taken_over(offered)):
			continue
		offered = _EDITS.applied(offered)
		# Something Toons have to earn is never for sale as well.
		if String(offered.get("kind", "")) in ["clothing", "accessory", _GLOVE_BOOK.KIND] and _CLOSET.toon_bound(offered):
			continue
		if String(offered.get("kind", "")) == "furniture":
			var piece := str(int(offered.get("id", -1)))
			if not _FURNITURE.known(piece) or _FURNITURE.is_trunk(piece):
				continue
		var gender := String(offered.get("gender", ""))
		if gender != "" and style != null and gender != style.gender:
			continue
		var key := String(offered.get("kind", "")) + ":" + str(int(offered.get("id", -1)))
		if seen.has(key):
			continue
		seen[key] = true
		rows.append(offered)
