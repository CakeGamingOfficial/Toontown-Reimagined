extends "res://scenes/gui/bright_screen.gd"

## The seven gifts of the week. Today's is opened with the button. See daily_gift.gd.

const _GIFTS := preload("res://scenes/gifts/daily_gift.gd")
const _BOOSTS := preload("res://scenes/guilds/guild_boosts.gd")
const _AUDIO := preload("res://scenes/audio/toon_audio.gd")
const _JAR := preload("res://assets/gui/quests/icons/jar.png")
const _FRIEND := preload("res://assets/gui/quests/icons/friend.png")
const _TADA := "res://assets/audio/sfx/teleport_tada.ogg"
const _TINTS: Array[Color] = [Color(0.95, 0.36, 0.4), Color(0.98, 0.6, 0.2), Color(0.95, 0.78, 0.2), Color(0.3, 0.75, 0.35), Color(0.25, 0.65, 0.9), Color(0.5, 0.42, 0.9), Color(0.9, 0.4, 0.75)]

var _take: Button
var _close: Button
var _today := 0
var _waiting := false
var _news := ""
## Seconds since the lid came off, or -1.
var _opened := -1.0
var _time := 0.0


func _build() -> void:
	wide = 780.0
	tall = 400.0
	_waiting = _GIFTS.waiting()
	_today = _GIFTS.place()
	_take = BUTTON.make(card, "", "", LOOK.GREEN, _on_take)
	_close = BUTTON.make(card, "no", "", LOOK.RED, _escape)


func _seat() -> void:
	_take.call("change", "", "Open Today's Gift" if _waiting else "See You Tomorrow!", LOOK.GREEN if _waiting else LOOK.BLUE, false)
	_take.call("seat", wide * 0.5 - 120.0, tall - 74.0, 240.0, 48.0, k)
	_close.call("seat", wide - 46.0, 12.0, 34.0, 34.0, k)


func _escape() -> void:
	queue_free()


func _on_take() -> void:
	if not _waiting:
		_escape()
		return
	_news = _GIFTS.open()
	_waiting = false
	_opened = 0.0
	var sound := _AUDIO.effect_player()
	sound.stream = _AUDIO.stream(_TADA)
	add_child(sound)
	sound.play()
	_seat()


func _process(delta: float) -> void:
	_time += delta
	if _opened >= 0.0:
		_opened += delta
	card.queue_redraw()


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Daily Gift", LOOK.PINK, k)
	var say := "Your gift for day %d is here!" % (_today + 1)
	if not _waiting:
		say = "You got %s!" % _GIFTS.words(_today) if _opened >= 0.0 else "You already opened today's gift."
	put(say, wide * 0.5, 84.0, 21.0, 720.0)
	for index: int in 7:
		_draw_day(index)
	var under := _news if _news != "" else "Come back every day. The gifts get better all week!"
	var left := _BOOSTS.own_seconds(_BOOSTS.BEANS)
	if left > 0 and _news == "":
		under = "Double Jellybeans: %s of play time left." % _BOOSTS.time_left(_BOOSTS.BEANS)
	put(under, wide * 0.5, tall - 96.0, 15.0, 720.0, LOOK.INK)


func _draw_day(index: int) -> void:
	var area := Rect2(22.0 + index * 105.5, 108.0, 100.0, 168.0)
	var now := index == _today
	var done := index < _today or (now and not _waiting)
	if now:
		var glow := 3.0 + 2.0 * sin(_time * 4.0)
		LOOK.ART.blob(card, box(area.position.x - glow, area.position.y - glow, area.size.x + glow * 2.0, area.size.y + glow * 2.0), 15.0 * k, Color(1.0, 0.82, 0.2), Color(1.0, 0.68, 0.1))
	SHEET.slot(card, box(area.position.x, area.position.y, area.size.x, area.size.y), _TINTS[index], k)
	var middle := area.position.x + 50.0
	put("Day %d" % (index + 1), middle, area.position.y + 17.0, 16.0, 90.0)
	var hub := Vector2(middle, area.position.y + 78.0)
	if done:
		_draw_prize(index, hub, 1.0 if not now or _opened < 0.0 else 1.0 + 0.5 * maxf(0.0, 1.0 - _opened * 2.0))
	else:
		_draw_box(index, hub, sin(_time * 9.0) * 0.06 if now else 0.0)
	if now and _opened >= 0.0 and _opened < 1.4:
		_draw_confetti(hub)
	SHEET.wrap(card, _short(index), box(area.position.x + 5.0, area.position.y + 122.0, 90.0, 40.0), int(14.0 * k), LOOK.INK)
	if done:
		LOOK.ART.blob(card, box(area.end.x - 25.0, area.position.y - 7.0, 30.0, 30.0), 15.0 * k, Color.WHITE, Color.WHITE)
		LOOK.ART.blob(card, box(area.end.x - 23.0, area.position.y - 5.0, 26.0, 26.0), 13.0 * k, LOOK.GREEN, LOOK.GREEN)
		LOOK.icon(card, "yes", Vector2(area.end.x - 10.0, area.position.y + 8.0) * k, 8.0 * k)


func _short(index: int) -> String:
	var gift: Dictionary = _GIFTS.WEEK[index]
	if gift.has("boost"):
		return "2x Beans\n%s" % ("1 hour" if int(gift["boost"]) == 60 else "%d min" % int(gift["boost"]))
	return "%d Beans%s" % [gift["beans"], "\nSOS Card" if gift.has("sos") else ""]


func _draw_prize(index: int, hub: Vector2, grown: float) -> void:
	var gift: Dictionary = _GIFTS.WEEK[index]
	var side := 58.0 * grown * k
	if gift.has("boost"):
		card.draw_texture_rect(_JAR, Rect2(hub * k - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
		put("2x", hub.x + 22.0, hub.y + 20.0, 20.0, 40.0, LOOK.RED)
	elif gift.has("sos"):
		SHEET.bean(card, (hub + Vector2(-15.0, 8.0)) * k, side * 0.7)
		card.draw_texture_rect(_FRIEND, Rect2((hub + Vector2(13.0, -8.0)) * k - Vector2.ONE * side * 0.4, Vector2.ONE * side * 0.8), false)
	else:
		for bean: int in mini(1 + index, 3):
			SHEET.bean(card, (hub + [Vector2.ZERO, Vector2(-19.0, 12.0), Vector2(19.0, 13.0)][bean]) * k, side * (0.8 if bean == 0 else 0.6))


## A wrapped box with a ribbon.
func _draw_box(index: int, hub: Vector2, lean: float) -> void:
	var tint := _TINTS[index]
	var bow := Color(1.0, 0.9, 0.35) if index != 2 else Color(0.95, 0.36, 0.4)
	card.draw_set_transform((hub + Vector2(0.0, 26.0)) * k, lean, Vector2.ONE * k)
	LOOK.ART.blob(card, Rect2(-28.0, -40.0, 56.0, 42.0), 5.0, tint, tint.darkened(0.2))
	card.draw_rect(Rect2(-6.0, -40.0, 12.0, 42.0), bow)
	LOOK.ART.blob(card, Rect2(-32.0, -52.0, 64.0, 15.0), 4.0, tint.lightened(0.18), tint)
	card.draw_rect(Rect2(-6.0, -52.0, 12.0, 15.0), bow.lightened(0.15))
	for side: float in [-1.0, 1.0]:
		card.draw_colored_polygon(PackedVector2Array([Vector2(0.0, -52.0), Vector2(6.0 * side, -66.0), Vector2(19.0 * side, -68.0), Vector2(21.0 * side, -56.0), Vector2(11.0 * side, -51.0)]), bow)
	card.draw_circle(Vector2(0.0, -54.0), 5.0, bow.darkened(0.12), true, -1.0, true)
	card.draw_set_transform(Vector2.ZERO)


func _draw_confetti(hub: Vector2) -> void:
	for piece: int in 26:
		var way := Vector2.from_angle(piece * 2.399)
		var far := (60.0 + (piece * 37 % 60)) * _opened
		var spot := hub + way * far + Vector2(0.0, 90.0 * _opened * _opened)
		var tint := _TINTS[piece % 7]
		tint.a = clampf(1.4 - _opened, 0.0, 1.0)
		card.draw_set_transform(spot * k, _opened * 6.0 + piece, Vector2.ONE * k)
		card.draw_rect(Rect2(-4.0, -2.5, 8.0, 5.0), tint)
	card.draw_set_transform(Vector2.ZERO)
