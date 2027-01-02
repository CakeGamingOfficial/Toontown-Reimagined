extends Control

## The news card that drops in at the top of the screen when Toon HQ has something to say.
## Each kind of news has its own color, picture and headline. It only draws and moves
## itself: speed_chat.gd decides what to show and when.

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _POP := "res://assets/audio/sfx/GUI_balloon_popup.ogg"
const _PARTY := "res://scenes/slots/slot_party.gd"
const _WIDEST := 470.0
const _TEXT := 21
const _BADGE := 41.0
## Room above the card for the headline, which hangs over its top edge.
const _HEAD := 17.0

## Headline, picture and color. The first word found in the message picks the kind.
const _KINDS: Dictionary[String, Array] = {
	"invasion": ["Cog Invasion!", "invasion", Color(0.88, 0.25, 0.24)],
	"victory": ["Toons Win!", "trophy", Color(0.27, 0.7, 0.29)],
	"fireworks": ["Fireworks!", "fireworks", Color(0.44, 0.33, 0.85)],
	"beans": ["Jellybeans!", "beans", Color(0.93, 0.4, 0.66)],
	"jackpot": ["Jackpot!", "beans", Color(0.96, 0.6, 0.1)],
	"mega": ["MEGA JACKPOT!", "beans", Color(0.62, 0.16, 0.72)],
	"fish": ["Fishing News", "bucket", Color(0.12, 0.62, 0.86)],
	"race": ["Speedway News", "flag", Color(0.95, 0.5, 0.13)],
	"party": ["Party Time!", "party", Color(0.93, 0.36, 0.55)],
	"gags": ["Gag News", "gags", Color(0.9, 0.58, 0.14)],
	"holiday": ["Toontown News", "calendar", Color(0.95, 0.5, 0.13)],
	"district": ["District News", "shout", Color(0.22, 0.6, 0.96)],
	"news": ["Toon HQ", "shout", Color(0.22, 0.6, 0.96)],
}
const _CLUES: Array[Array] = [
	["mega jackpot", "mega"], ["slot machine jackpot", "jackpot"],
	["saved the day", "victory"], ["invasion", "invasion"], ["taken over", "invasion"], ["must defeat", "invasion"], ["storm sellbot", "invasion"],
	["firework", "fireworks"], ["the show", "fireworks"], ["jellybean", "beans"], ["bean day", "beans"],
	["bingo", "fish"], ["fishing", "fish"], ["grand prix", "race"], ["gag exp", "gags"],
	["party", "party"], ["parties", "party"], ["district", "district"], ["shut", "district"], ["restart", "district"],
	["has started", "holiday"], ["has ended", "holiday"], ["have begun", "holiday"], ["holiday", "holiday"],
	["toontown", "holiday"], ["trolley", "holiday"], ["day", "holiday"], ["marathon", "holiday"], ["green", "holiday"],
]

var _kind := "news"
var _label: Label
var _tilt := 0.0
var _slide := 0.0
var _move: Tween


## What the card says: the kind of news, and the message without who sent it.
static func read(text: String) -> Dictionary:
	var said := text.replace("Toon HQ:", "").replace("\n", " ").strip_edges()
	while said.contains("  "):
		said = said.replace("  ", " ")
	var low := said.to_lower()
	for clue: Array in _CLUES:
		if low.contains(String(clue[0])):
			return {"kind": String(clue[1]), "text": said}
	return {"kind": "news", "text": said}


## Long enough to read, and a little quicker when more news is waiting.
static func seconds(text: String, waiting: bool) -> float:
	var time := clampf(2.6 + float(text.length()) * 0.055, 4.5, 9.0)
	return time * 0.8 if waiting else time


func _init() -> void:
	name = "SystemAlert"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 40
	visible = false
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ToonGui.style_label(_label, _FORM.INK, _TEXT, Color(0, 0, 0, 0), 0)
	add_child(_label)


func show_news(text: String) -> void:
	var news := read(text)
	_kind = String(news["kind"])
	var said := String(news["text"])
	var font := ToonGui.font()
	_label.text = ToonGui.wrap_words(font, said, _TEXT, _WIDEST)
	var room := font.get_multiline_string_size(_label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, _TEXT)
	var headline := font.get_string_size(String(_KINDS[_kind][0]), HORIZONTAL_ALIGNMENT_CENTER, -1, 21).x
	var wide := maxf(maxf(room.x, headline + 70.0), 210.0)
	size = Vector2(wide + _BADGE * 2.0 + 44.0, _HEAD + maxf(room.y + 40.0, 70.0))
	_label.position = Vector2(_BADGE * 2.0 + 18.0, _HEAD + 19.0)
	_label.size = Vector2(wide + 4.0, size.y - _HEAD - 27.0)
	visible = true
	if _move != null:
		_move.kill()
	_slide = -size.y - 40.0
	_tilt = -0.5
	modulate.a = 1.0
	_move = create_tween().set_parallel()
	_move.tween_property(self, "_slide", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_move.tween_property(self, "_tilt", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).set_delay(0.15)
	ToonGui.play_sfx(self, _POP)
	if _kind == "mega":
		_celebrate()
	queue_redraw()


## Confetti and jellybeans over the whole screen. Nobody misses a Mega Jackpot.
func _celebrate() -> void:
	ToonGui.play_sfx(self, "res://assets/audio/sfx/MG_win.ogg")
	var party := (load(_PARTY) as GDScript).new() as Control
	party.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	party.z_index = z_index - 1
	get_parent().add_child(party)
	party.call("jackpot")
	get_tree().create_timer(13.0).timeout.connect(party.queue_free)


func put_away() -> void:
	if _move != null:
		_move.kill()
	_move = create_tween().set_parallel()
	_move.tween_property(self, "_slide", -size.y - 40.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_move.tween_property(self, "modulate:a", 0.0, 0.28)
	_move.chain().tween_callback(func() -> void: visible = false)


## Centered along the top. `k` is how big the rest of the chat is drawn.
func seat(view: Vector2, k: float) -> void:
	k = minf(k, (view.x - 16.0) / maxf(size.x, 1.0))
	scale = Vector2.ONE * k
	position = _UI.moved("news", Vector2((view.x - size.x * k) * 0.5, 12.0 * k), size * k, view)
	# It drops in from over the top edge, unless it was moved away from there.
	if not _UI.was_moved("news"):
		position.y += _slide * k
	queue_redraw()


func _draw() -> void:
	var look: Array = _KINDS[_kind]
	var tint: Color = look[2]
	var card := Rect2(_BADGE * 0.7, _HEAD, size.x - _BADGE * 0.7 - 6.0, size.y - _HEAD - 6.0)
	_slab(Rect2(card.position + Vector2(0.0, 5.0), card.size), Color(0.05, 0.03, 0.15, 0.3), 24)
	_slab(card, tint.darkened(0.42), 24)
	_slab(card.grow(-3.0), tint, 21)
	_slab(card.grow(-8.0), Color(1.0, 0.985, 0.92), 16)
	if _kind == "mega":
		_draw_bulbs(card.grow(-4.0))
	# A soft shine along the top of the paper.
	_slab(Rect2(card.position + Vector2(14.0, 11.0), Vector2(card.size.x - 28.0, 9.0)), Color(1, 1, 1, 0.7), 5)
	_FORM.ribbon(self, String(look[0]), Vector2(card.get_center().x + _BADGE * 0.6, _HEAD + 2.0), 21, tint)
	var middle := Vector2(_BADGE + 3.0, card.get_center().y)
	draw_circle(middle + Vector2(0.0, 4.0), _BADGE, Color(0.05, 0.03, 0.15, 0.3), true, -1.0, true)
	draw_circle(middle, _BADGE, tint.darkened(0.42), true, -1.0, true)
	draw_circle(middle, _BADGE - 3.0, Color(1.0, 0.8, 0.2), true, -1.0, true)
	draw_circle(middle, _BADGE - 8.0, tint.lightened(0.62), true, -1.0, true)
	draw_set_transform(middle, _tilt)
	draw_texture_rect(_FORM.icon(String(look[1])), Rect2(-25.0, -25.0, 50.0, 50.0), false)
	draw_set_transform(Vector2.ZERO)


## Lights that run around the card.
func _draw_bulbs(edge: Rect2) -> void:
	var step := int(Time.get_ticks_msec() * 0.008)
	var wide := int(edge.size.x / 22.0)
	var high := int(edge.size.y / 22.0)
	var index := 0
	for side in 4:
		var many := wide if side % 2 == 0 else high
		var from: Vector2 = [edge.position, Vector2(edge.end.x, edge.position.y), edge.end, Vector2(edge.position.x, edge.end.y)][side]
		var to: Vector2 = [Vector2(edge.end.x, edge.position.y), edge.end, Vector2(edge.position.x, edge.end.y), edge.position][side]
		for bulb in many:
			if bulb > 0:
				draw_circle(from.lerp(to, float(bulb) / float(many)), 3.6, Color(1.0, 0.97, 0.7) if (index + step) % 3 == 0 else Color(0.85, 0.45, 0.1), true, -1.0, true)
			index += 1


func _slab(area: Rect2, color: Color, corner: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(corner)
	draw_style_box(box, area)
