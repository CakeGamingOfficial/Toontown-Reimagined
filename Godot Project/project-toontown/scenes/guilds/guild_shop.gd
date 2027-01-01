extends "res://scenes/gui/bright_screen.gd"

## Patty Perks' shop: a card for every booster, with what it does, how much time is left of it
## and what each length costs. To change the prices or the lengths, edit guild_boosts.gd.

const _GUILD := preload("res://scenes/guilds/guild_book.gd")
const _HALL := preload("res://scenes/guilds/guild_hall.gd")
const _BOOSTS := preload("res://scenes/guilds/guild_boosts.gd")
const _MEDAL := preload("res://scenes/guilds/guild_boost_icon.gd")
const _AUDIO := preload("res://scenes/audio/toon_audio.gd")
const _TADA := "res://assets/audio/sfx/teleport_tada.ogg"
const _WIDE_CARD := 262.0
const _GAP := 13.0
const _TOP := 128.0
const _ROW := 42.0
const _ROWS_AT := 176.0
const _TINTS: Dictionary[String, Color] = {_BOOSTS.BEANS: LOOK.PINK, _BOOSTS.PROMOTION: LOOK.BLUE, _BOOSTS.GAGS: LOOK.ORANGE}
const _DOES: Dictionary[String, String] = {
	_BOOSTS.BEANS: "Everyone in the guild earns twice the jellybeans.",
	_BOOSTS.PROMOTION: "Everyone in the guild earns twice as much toward Cog promotions.",
	_BOOSTS.GAGS: "Everyone in the guild earns twice the gag experience.",
}

var _close: Button
var _yes: Button
var _no: Button
## As {button, booster, length}.
var _offers: Array[Dictionary] = []
var _medals: Array[Control] = []
var _booster := ""
var _length := -1
## What was running when the order went out, and how long the answer has been awaited.
var _before := 0
var _asked := -1.0
var _news := ""
var _shown := ""


func _build() -> void:
	wide = 3.0 * _WIDE_CARD + 2.0 * _GAP + 44.0
	tall = _TOP + _ROWS_AT + _ROW * _BOOSTS.LENGTHS.size() + 92.0
	_close = BUTTON.make(card, "no", "", LOOK.RED, _escape)
	_yes = BUTTON.make(card, "", "Buy", LOOK.GREEN, _buy)
	_no = BUTTON.make(card, "", "Not Now", LOOK.RED, _forget)
	for kind: Dictionary in _BOOSTS.KINDS:
		var booster := String(kind["id"])
		var medal := _MEDAL.new(booster) as Control
		medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(medal)
		_medals.append(medal)
		for length: int in _BOOSTS.LENGTHS.size():
			var button := BUTTON.make(card, "", "", _TINTS[booster], _pick.bind(booster, length))
			_offers.append({"button": button, "booster": booster, "length": length})


func _left_of(index: int) -> float:
	return 22.0 + index * (_WIDE_CARD + _GAP)


func _seat() -> void:
	_close.call("seat", wide - 46.0, 12.0, 34.0, 34.0, k)
	for index: int in _medals.size():
		_medals[index].position = Vector2(_left_of(index) + 12.0, _TOP + 12.0) * k
		_medals[index].size = Vector2.ONE * 70.0 * k
		_medals[index].queue_redraw()
	var lengths := _BOOSTS.LENGTHS.size()
	for index: int in _offers.size():
		_offers[index]["button"].call("seat", _left_of(index / lengths) + 12.0, _TOP + _ROWS_AT + _ROW * (index % lengths) - 6.0, _WIDE_CARD - 24.0, 37.0, k)
	_yes.call("seat", wide - 262.0, tall - 68.0, 116.0, 42.0, k)
	_no.call("seat", wide - 138.0, tall - 68.0, 116.0, 42.0, k)
	_refresh()


func _coins() -> int:
	return int(_GUILD.mine().get("coins", 0))


func _may_buy() -> bool:
	return _GUILD.my_rank() >= _HALL.OFFICER


func _refresh() -> void:
	for offer: Dictionary in _offers:
		var length := int(offer["length"])
		var cost := _GUILD.booster_cost(length)
		var chosen := String(offer["booster"]) == _booster and length == _length
		var off := not _may_buy() or _coins() < cost or _asked >= 0.0
		offer["button"].call("change", "", "%s:  %d coins" % [_BOOSTS.LENGTHS[length]["words"], cost], LOOK.GREEN if chosen else _TINTS[String(offer["booster"])], off)
	var asking := _booster != "" and _asked < 0.0
	_yes.visible = asking
	_no.visible = asking
	card.queue_redraw()


func _pick(booster: String, length: int) -> void:
	_booster = booster
	_length = length
	_news = ""
	_refresh()


func _forget() -> void:
	_booster = ""
	_length = -1
	_refresh()


func _buy() -> void:
	if _booster == "" or _asked >= 0.0:
		return
	_before = _BOOSTS.seconds(_booster)
	_asked = 0.0
	_GUILD.send("boost", {"booster": _booster, "length": _length})
	_refresh()


func _escape() -> void:
	queue_free()


func _process(delta: float) -> void:
	if _asked >= 0.0:
		_asked += delta
		# More time than before means that the district has taken the order.
		if _BOOSTS.seconds(_booster) > _before + 60:
			_news = "Your guild has %s for %s!" % [_BOOSTS.title(_booster), _BOOSTS.LENGTHS[_length]["words"]]
			_asked = -1.0
			_forget()
			var sound := _AUDIO.effect_player()
			sound.stream = _AUDIO.stream(_TADA)
			add_child(sound)
			sound.play()
		elif _asked > 6.0:
			_news = "That didn't work. Please try again in a moment."
			_asked = -1.0
			_forget()
	# Someone else in the guild can buy, give or earn while this is open.
	var now := "%d|%d|%s" % [_coins(), _GUILD.my_rank(), _GUILD.called()]
	for kind: Dictionary in _BOOSTS.KINDS:
		now += "|" + _BOOSTS.time_left(String(kind["id"]))
	if now != _shown:
		_shown = now
		if _GUILD.called() == "":
			_escape()
			return
		_refresh()


func _cheaper() -> int:
	var full := int(_BOOSTS.LENGTHS[-1]["coins"])
	return roundi(100.0 * (1.0 - float(_GUILD.booster_cost(_BOOSTS.LENGTHS.size() - 1)) / float(maxi(full, 1))))


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Guild Boosters", LOOK.PURPLE, k)
	put(_GUILD.called(), 26.0, 84.0, 23.0, 400.0, LOOK.PURPLE.darkened(0.2), 0.0)
	var under := "Guild level %d" % _GUILD.level()
	if _cheaper() > 0:
		under += ". Your boosters cost %d%% less!" % _cheaper()
	put(under, 26.0, 108.0, 15.0, 460.0, LOOK.INK, 0.0)
	var purse := box(wide - 232.0, 74.0, 210.0, 42.0)
	LOOK.ART.blob(card, purse, 21.0 * k, LOOK.YELLOW.darkened(0.3), LOOK.YELLOW.darkened(0.3))
	LOOK.ART.blob(card, purse.grow(-2.5 * k), 18.5 * k, Color.WHITE, Color(1.0, 0.95, 0.75))
	_coin(Vector2(wide - 209.0, 95.0), 15.0)
	put("%d guild coins" % _coins(), wide - 116.0, 95.0, 19.0, 160.0, LOOK.INK)
	for index: int in _BOOSTS.KINDS.size():
		_paint_card(index)
	_paint_foot()


func _coin(hub: Vector2, r: float) -> void:
	card.draw_circle(hub * k, r * k, Color(0.72, 0.45, 0.05), true, -1.0, true)
	card.draw_circle(hub * k, (r - 2.0) * k, Color(1.0, 0.8, 0.22), true, -1.0, true)
	card.draw_circle(hub * k, (r - 5.0) * k, Color(1.0, 0.9, 0.5), true, -1.0, true)
	put("G", hub.x, hub.y, r, 30.0, Color(0.72, 0.45, 0.05))


func _paint_card(index: int) -> void:
	var booster := String(_BOOSTS.KINDS[index]["id"])
	var left := _left_of(index)
	SHEET.slot(card, box(left, _TOP, _WIDE_CARD, _ROWS_AT + _ROW * _BOOSTS.LENGTHS.size()), _TINTS[booster], k)
	SHEET.wrap(card, _BOOSTS.title(booster), box(left + 90.0, _TOP + 12.0, _WIDE_CARD - 102.0, 70.0), int(21.0 * k), _TINTS[booster].darkened(0.35))
	SHEET.wrap(card, _DOES[booster], box(left + 14.0, _TOP + 88.0, _WIDE_CARD - 28.0, 40.0), int(15.0 * k), LOOK.INK)
	var on := _BOOSTS.seconds(booster) > 0
	var strip := box(left + 12.0, _TOP + 134.0, _WIDE_CARD - 24.0, 26.0)
	var tint := LOOK.GREEN if on else Color(0.86, 0.84, 0.8)
	LOOK.ART.blob(card, strip, 13.0 * k, tint.lightened(0.15), tint)
	put("%s left" % _BOOSTS.time_left(booster) if on else "Not running", left + _WIDE_CARD * 0.5, _TOP + 147.0, 15.0, _WIDE_CARD - 44.0, Color.WHITE if on else LOOK.INK)


func _paint_foot() -> void:
	var middle := tall - 47.0
	if _asked >= 0.0:
		put("Asking Patty Perks. . .", wide * 0.5, middle, 19.0, wide - 60.0, LOOK.INK)
	elif _booster != "":
		put("Spend %d guild coins on %s of %s?" % [_GUILD.booster_cost(_length), _BOOSTS.LENGTHS[_length]["words"], _BOOSTS.title(_booster)], 26.0, middle, 18.0, wide - 300.0, LOOK.INK, 0.0)
	elif _news != "":
		put(_news, wide * 0.5, middle, 19.0, wide - 60.0, LOOK.GREEN.darkened(0.35))
	elif not _may_buy():
		put("Only the leader and officers can buy boosters.", wide * 0.5, middle, 17.0, wide - 60.0, LOOK.INK)
	elif _coins() < _GUILD.booster_cost(0):
		put("Finish guild ToonTasks to earn more guild coins!", wide * 0.5, middle, 17.0, wide - 60.0, LOOK.INK)
	else:
		put("Time only counts down while you play. Buying the same one again adds more!", wide * 0.5, middle, 17.0, wide - 60.0, LOOK.INK)
