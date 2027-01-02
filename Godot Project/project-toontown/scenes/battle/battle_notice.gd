extends "res://scenes/battle/cog_effects.gd"

## The card that tells the Toons what a mini-boss is up to: the picture from his status icon,
## the name of his move, what to do about it, a clock with the rounds that are left, and the
## coins still in his shield. The gag page fills the middle of the two Classic screens, so
## there it is one line under the page.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
const _TITLES := {
	"savings": ["Coin Shield", Color(1.0, 0.72, 0.1)],
	"denied": ["Denied!", Color(0.9, 0.2, 0.22)],
	"mulligan": ["Mulligan", Color(0.25, 0.7, 0.32)],
	"upgrading": ["v2.0 Upgrade", Color(0.2, 0.55, 0.92)],
	"overtime": ["Overtime!", Color(1.0, 0.42, 0.2)],
	"dug": ["Dug In!", Color(0.72, 0.46, 0.22)],
	"undug": ["Out in the Open!", Color(0.3, 0.68, 0.34)],
	"wreck": ["Wrecking Ball!", Color(0.95, 0.6, 0.1)],
	"jokes": ["Keeping the Beat", Color(0.62, 0.3, 0.72)],
	"loud": ["Loud Note!", Color(0.95, 0.25, 0.2)],
	"score": ["Tonight's Score", Color(1.0, 0.7, 0.15)],
	"finale": ["The Grand Finale", Color(0.62, 0.16, 0.46)],
	"review": ["Bad Review!", Color(0.9, 0.14, 0.16)],
	"verdict": ["Final Verdict!", Color(0.9, 0.14, 0.16)],
	"overruled": ["Overruled!", Color(0.3, 0.68, 0.34)],
	"off_beat": ["Off the Beat!", Color(0.3, 0.68, 0.34)],
	"bill": ["Bill Due!", Color(0.9, 0.16, 0.16)],
	"dark": ["Lights Out!", Color(0.3, 0.38, 0.75)],
	"paid": ["Paid in Full!", Color(0.3, 0.68, 0.34)],
	"lights_on": ["Lights On!", Color(1.0, 0.72, 0.1)],
	"iced": ["Iced Over!", Color(0.12, 0.52, 0.86)],
	"blizzard": ["Blizzard!", Color(0.28, 0.36, 0.72)],
	"cracked": ["Cracked It!", Color(0.3, 0.68, 0.34)],
	"memo": ["You Do It!", Color(0.8, 0.52, 0.06)],
	"timber": ["Timber!", Color(0.62, 0.32, 0.12)],
	"no_help": ["No More Help!", Color(0.3, 0.68, 0.34)],
	"trial_cut": ["Dropped It!", Color(0.3, 0.68, 0.34)],
	"called": ["Called It!", Color(0.86, 0.3, 0.5)],
	"harvest": ["Harvest Time!", Color(0.05, 0.6, 0.56)],
	"brainstorm": ["Brainstorm!", Color(0.42, 0.34, 0.86)],
	"short_out": ["Short Circuit!", Color(0.3, 0.68, 0.34)],
	"soak": ["Damp Squib!", Color(0.2, 0.52, 0.86)],
	"rain_check": ["Rain Check!", Color(0.27, 0.36, 0.58)],
	"leak": ["It's Leaking!", Color(0.2, 0.52, 0.86)],
	"cold_shower": ["Cold Shower!", Color(0.14, 0.44, 0.8)],
	"redline": ["Redline!", Color(0.95, 0.2, 0.18)],
	"quicksilver": ["Quicksilver!", Color(0.42, 0.54, 0.7)],
	"short_fuse": ["Short Fuse!", Color(0.95, 0.45, 0.08)],
	"washed_up": ["All Washed Up!", Color(0.3, 0.68, 0.34)],
}
const _POP := 0.22

var text := "":
	set(words):
		if text == words:
			return
		if text == "":
			_age = 0.0
		text = words
		if words == "":
			_look = {}
		queue_redraw()

var _look := {}
var _low := false
## What stands under the card. It moves up when a card about a gag opens there.
var roof := INF
var _lift := 0.0
var _under := INF
var _age := 0.0


func _init() -> void:
	name = "BattleNotice"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _input(_event: InputEvent) -> void:
	pass


func _process(delta: float) -> void:
	size = get_viewport_rect().size
	var lift := maxf(_under + 10.0 * size.y / 720.0 - roof, 0.0) if text != "" and not _low else 0.0
	if lift != _lift:
		_lift = lerpf(_lift, lift, 1.0 - exp(-delta * 14.0)) if absf(lift - _lift) > 0.5 and _age >= _POP else lift
		queue_redraw()
	if text != "" and _age < _POP:
		_age += delta
		queue_redraw()


## While the gags play it stands low, out of the way of the Cogs' names and words.
## `look` holds "kind", and "rounds", "coins", "coins_max", "title" or "art" when there are any.
func tell(words: String, look: Dictionary, playing := false) -> void:
	_low = playing
	text = words
	if words != "" and look != _look:
		_look = look.duplicate()
		queue_redraw()


func _draw() -> void:
	if text == "":
		return
	var view := size
	var page := not _low and _UI.battle_look() in [_UI.LOOK_CLASSIC, _UI.LOOK_NEW_CLASSIC]
	var big := _UI.size_up()
	# A grown gag page leaves only a thin gap above the Toons' cards.
	var u := view.y / 720.0 * (1.0 if page else big)
	var kind := String(_look.get("kind", ""))
	var known: Array = _TITLES.get(kind, ["", Color(0.2, 0.55, 0.95)])
	var title := String(_look.get("title", known[0]))
	var tint: Color = known[1]
	var rounds := int(_look.get("rounds", 0))
	var most := int(_look.get("coins_max", 0))
	# What a Cog is up to is typed on a steel plate. Good news from a gag is on a paper card.
	var cog := _FACE.is_cog(kind)
	var font := ToonGui.suit_font() if cog else ToonGui.font()
	var line := text if not page or title == "" else "%s %s" % [title if title.ends_with("!") else title + ":", text]
	var left := 0.0 if kind == "" and not _look.has("art") else (26.0 if page else 46.0) * u
	var right := (34.0 if page else 58.0) * u if rounds > 0 else 0.0
	var px := int((19.0 if page else 21.0) * u)
	var words := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if not page:
		words = maxf(words, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(25.0 * u)).x)
		if most > 0:
			words = maxf(words, 230.0 * u)
	var tall := (36.0 if page else (44.0 if title == "" else (92.0 if most > 0 else 68.0))) * u
	var wide := minf(words + left + right + 40.0 * u, view.x * 0.9)
	var hub := Vector2(view.x * 0.5, view.y * (0.8 if big > 1.0 else 0.825))
	if not page:
		# Just above the gag page. The Cogs have the upper half, with their cards and icons.
		hub.y = view.y * (0.96 if _low and not _UI.was_moved("battle_note") else (0.68 if big <= 1.0 else 0.58)) - tall * 0.5
		_under = hub.y + tall * 0.5
		if not _UI.was_moved("battle_note"):
			hub.y -= _lift
	else:
		_under = 0.0
	hub += _UI.shift("battle_note", Rect2(hub - Vector2(wide, tall) * 0.5, Vector2(wide, tall)), view)
	var grow := 1.0 - 0.25 * pow(1.0 - clampf(_age / _POP, 0.0, 1.0), 2.0)
	draw_set_transform(hub * (1.0 - grow), 0.0, Vector2.ONE * grow)
	var card := Rect2(hub - Vector2(wide, tall) * 0.5, Vector2(wide, tall))
	if cog:
		_FACE.plate(self, card, tint, u * (0.7 if page else 1.0))
	else:
		_ART.card(self, card, minf(tall * 0.42, 24.0 * u), tint, 4.0 * u)
	var from := card.position.x + left + 20.0 * u
	var room := wide - left - right - 36.0 * u
	var middle := from + room * 0.5
	if page or title == "":
		_ART.write(self, line, Vector2(middle, hub.y), px, room, _ART.INK, Color.TRANSPARENT, 0, 0.5, font)
	else:
		if cog:
			_ART.write(self, title, Vector2(middle, card.position.y + 22.0 * u), int(25.0 * u), room, tint.darkened(0.45), Color.TRANSPARENT, 0, 0.5, font)
		else:
			_ART.write(self, title, Vector2(middle, card.position.y + 21.0 * u), int(25.0 * u), room, tint.lightened(0.12), _ART.INK, int(6.0 * u))
		_ART.write(self, text, Vector2(middle, card.position.y + 47.0 * u), px, room, _ART.INK, Color.TRANSPARENT, 0, 0.5, font)
	if most > 0 and not page:
		var coins := int(_look.get("coins", 0))
		var tube := Rect2(from + 6.0 * u, card.position.y + 65.0 * u, room - 12.0 * u, 15.0 * u)
		_ART.bar(self, tube, float(coins) / most, 0.0, _ART.GOLD)
		_ART.write(self, "%d of %d coins" % [coins, most], tube.get_center(), int(14.0 * u), tube.size.x, Color.WHITE, _ART.INK, int(4.0 * u))
	if rounds > 0:
		var side := (44.0 if page else 66.0) * u
		var corner := Vector2(card.end.x - side * 0.78, hub.y - side * 0.52)
		draw_texture_rect(_CLOCK, Rect2(corner, Vector2.ONE * side), false)
		_ART.write(self, str(rounds), corner + Vector2(28.5, 33.5) / 61.0 * side, int(side * 0.4), side, Color(0.85, 0.05, 0.05) if rounds == 1 else _ART.INK)
	if left > 0.0:
		_FACE.badge(self, kind, Vector2(card.position.x + (18.0 if page else 28.0) * u, hub.y), (22.0 if page else 34.0) * u, _look.get("art"))
	draw_set_transform(Vector2.ZERO)
