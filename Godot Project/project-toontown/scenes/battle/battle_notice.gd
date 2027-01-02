extends "res://scenes/battle/cog_effects.gd"

## The card that tells the Toons what a mini-boss is up to: the picture from his status icon,
## the name of his move, what to do about it, a clock with the rounds that are left, and the
## coins still in his shield. The gag page fills the middle of the two Classic screens, so
## there it is one line under the page.

## The Toon clicked the card about Cogs on their way, and does not want to see it.
signal waved_off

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
	"dust_up": ["Dust Up!", Color(0.62, 0.48, 0.34)],
	"swept_up": ["Swept Together!", Color(0.94, 0.35, 0.16)],
	"clean_sweep": ["Clean Sweep!", Color(0.94, 0.25, 0.14)],
	"spring_clean": ["Spring Cleaning!", Color(0.94, 0.25, 0.14)],
	"achoo": ["Achoo!", Color(0.3, 0.68, 0.34)],
	"lock_up": ["Lockdown!", Color(0.78, 0.54, 0.14)],
	"under_lock": ["Under Lock and Key!", Color(0.94, 0.35, 0.16)],
	"lost_keys": ["Where Are My KEYS?", Color(0.3, 0.68, 0.34)],
	"dead_bolt": ["Dead Bolt!", Color(0.94, 0.25, 0.14)],
	"heat_up": ["Under Pressure!", Color(0.86, 0.5, 0.1)],
	"let_off": ["Red Hot!", Color(0.94, 0.25, 0.14)],
	"crack_up": ["Cold Shower!", Color(0.3, 0.68, 0.34)],
	"pipe_burst": ["Burst Pipe!", Color(0.94, 0.25, 0.14)],
	"washed_up": ["All Washed Up!", Color(0.3, 0.68, 0.34)],
}
const _POP := 0.22
const _AMBER := Color(1.0, 0.6, 0.1)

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
## The way the arrow points on the screen, and the middle of the card it turns around.
var _toward := 0.0
var _hub := Vector2.INF
var _top := 0.0
var _plate := Rect2()


func _init() -> void:
	name = "BattleNotice"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _input(_event: InputEvent) -> void:
	pass


## Only the card about Cogs on their way takes a click. Everything around it is clicked through.
func _has_point(at: Vector2) -> bool:
	return is_coming() and _plate.has_point(at)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and is_coming():
		accept_event()
		text = ""
		waved_off.emit()


func _process(delta: float) -> void:
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP if is_coming() else Control.MOUSE_FILTER_IGNORE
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


## Says that Cogs are on their way, with an arrow that follows them. `spots` is where they are now,
## and `top` how far down the screen the card starts.
func say_coming(words: String, spots: PackedVector3Array, top: float) -> void:
	var fresh := not is_coming()
	tell(words, {"kind": "coming"})
	_top = top
	queue_redraw()
	var camera := get_viewport().get_camera_3d()
	if camera == null or spots.is_empty():
		return
	var middle := Vector3.ZERO
	for spot: Vector3 in spots:
		middle += spot / spots.size()
	var hub := _hub if _hub != Vector2.INF and not fresh else Vector2(size.x * 0.4, top)
	var seen := camera.to_local(middle)
	# Behind the camera the picture is turned around, so there the arrow goes down and to the side.
	var way := camera.unproject_position(middle) - hub if seen.z < -0.5 else Vector2(seen.x, maxf(seen.z, 0.0) + 1.0)
	if way.length_squared() < 1.0 and seen.z < -0.5:
		return
	var turned := way.angle() if fresh else lerp_angle(_toward, way.angle(), 1.0 - exp(-get_process_delta_time() * 10.0))
	_toward = turned


func is_coming() -> bool:
	return text != "" and String(_look.get("kind", "")) == "coming"


## The card under the Cogs' health: a dark plate with a warning stripe that runs along it, and a
## round arrow on its end that nudges the way it points.
func _draw_coming() -> void:
	var u := size.y / 720.0 * _UI.size_up()
	var beat := Time.get_ticks_msec() / 1000.0
	var font := ToonGui.suit_font()
	var px := int(20.0 * u)
	var radius := 25.0 * u
	var words := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var plate := Rect2(0.0, _top + radius - 20.0 * u, words + radius + 40.0 * u, 40.0 * u)
	plate.position.x = (size.x - plate.size.x + radius) * 0.5
	_hub = Vector2(plate.position.x, plate.get_center().y)
	_plate = plate.merge(Rect2(_hub - Vector2.ONE * radius, Vector2.ONE * radius * 2.0))
	# It drops in from above.
	var fall := pow(1.0 - clampf(_age / _POP, 0.0, 1.0), 2.0)
	draw_set_transform(Vector2(0.0, -30.0 * u * fall), 0.0, Vector2.ONE)
	_ART.shape(self, Rect2(plate.position + Vector2(0.0, 4.0 * u), plate.size), 12.0 * u, Color(0.0, 0.0, 0.0, 0.35), Color(0.0, 0.0, 0.0, 0.35))
	_ART.shape(self, plate.grow(2.5 * u), 14.0 * u, _ART.INK, _ART.INK)
	_ART.shape(self, plate, 12.0 * u, Color(0.27, 0.29, 0.38), Color(0.13, 0.14, 0.2), _AMBER, 2.5 * u)
	var strip := Rect2(plate.position.x + radius + 6.0 * u, plate.end.y - 10.0 * u, plate.size.x - radius - 20.0 * u, 4.5 * u)
	var gap := 16.0 * u
	var from := strip.position.x - gap + fposmod(beat * 26.0 * u, gap)
	while from < strip.end.x:
		var left := maxf(from, strip.position.x)
		var right := minf(from + gap * 0.5, strip.end.x)
		if right - left > 0.5:
			draw_rect(Rect2(left, strip.position.y, right - left, strip.size.y), _AMBER)
		from += gap
	_ART.write(self, text, Vector2(strip.get_center().x, plate.position.y + 16.0 * u), px, words + 4.0 * u, Color.WHITE, _ART.INK, int(4.0 * u), 0.5, font)
	draw_circle(_hub, radius + 2.5 * u, _ART.INK, true, -1.0, true)
	draw_circle(_hub, radius, _AMBER, true, -1.0, true)
	draw_circle(_hub, radius * 0.84, Color(1.0, 0.8, 0.28), true, -1.0, true)
	var tip := _hub + Vector2(sin(beat * 7.0) * radius * 0.1, 0.0).rotated(_toward)
	var arrow := PackedVector2Array()
	for point: Vector2 in [Vector2(0.72, 0.0), Vector2(0.04, 0.64), Vector2(0.04, 0.27), Vector2(-0.6, 0.27), Vector2(-0.6, -0.27), Vector2(0.04, -0.27), Vector2(0.04, -0.64)]:
		arrow.append(tip + (point * radius).rotated(_toward))
	draw_colored_polygon(arrow, Color.WHITE)
	arrow.append(arrow[0])
	arrow.append(arrow[1])
	draw_polyline(arrow, _ART.INK, 2.5 * u, true)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if text == "":
		return
	if is_coming():
		_under = 0.0
		_draw_coming()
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
