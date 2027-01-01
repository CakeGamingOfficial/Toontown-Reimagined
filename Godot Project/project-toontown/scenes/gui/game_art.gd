extends RefCounted

## Drawing shared by the screens of the trolley games, golf, and racing: key hints, big
## words that pop up, and slips of news. Call these from a _draw.

const LOOK := preload("res://scenes/friends/friend_art.gd")
const ART := LOOK.ART
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _SHADE := Color(0.05, 0.08, 0.25, 0.62)


## How many pixels one step is in a window drawn as if it were 720 tall.
static func step(on: Control) -> float:
	return LOOK.step(on.get_viewport_rect().size, 720.0)


## The key for an action, or the controller's button once a controller is plugged in.
static func key(action: String) -> String:
	if _KEYS.on_pad:
		return _KEYS.pad_label(action)
	if Input.get_connected_joypads().is_empty():
		return _KEYS.label(action)
	return "%s / %s" % [_KEYS.label(action), _KEYS.pad_label(action)]


static func wide(words: String, px: int) -> float:
	return ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## A row of hints on a dark strip, centered on a point. Each hint is [keys, what they do],
## where the keys are a PackedStringArray or an Array of words.
static func hints(on: CanvasItem, rows: Array, middle: Vector2, room: float, k: float) -> void:
	var size := k
	var span := _hints_wide(rows, size)
	if span > room:
		size *= room / span
		span = room
	var px := int(17.0 * size)
	if px < 6:
		return
	var tall := 40.0 * size
	var strip := Rect2(middle - Vector2(span, tall) * 0.5, Vector2(span, tall))
	ART.blob(on, strip, tall * 0.5, _SHADE, _SHADE)
	var x := strip.position.x + 18.0 * size
	for row: Array in rows:
		for name_on_it: String in row[0]:
			var cap := maxf(wide(name_on_it, px) + 16.0 * size, 28.0 * size)
			keycap(on, name_on_it, Rect2(x, middle.y - 14.0 * size, cap, 28.0 * size), px)
			x += cap + 5.0 * size
		x += 3.0 * size
		ART.write(on, String(row[1]), Vector2(x, middle.y), px, 9999.0, Color.WHITE, Color(0.0, 0.0, 0.0, 0.7), int(4.0 * size), 0.0)
		x += wide(String(row[1]), px) + 20.0 * size


static func _hints_wide(rows: Array, k: float) -> float:
	var px := int(17.0 * k)
	var span := 16.0 * k
	for row: Array in rows:
		for name_on_it: String in row[0]:
			span += maxf(wide(name_on_it, px) + 16.0 * k, 28.0 * k) + 5.0 * k
		span += wide(String(row[1]), px) + 23.0 * k
	return span


static func keycap(on: CanvasItem, words: String, area: Rect2, px: int) -> void:
	var bend := area.size.y * 0.28
	ART.blob(on, Rect2(area.position + Vector2(0.0, area.size.y * 0.1), area.size), bend, Color(0.42, 0.47, 0.66), Color(0.32, 0.36, 0.55))
	ART.blob(on, area.grow_individual(0.0, 0.0, 0.0, -area.size.y * 0.06), bend, Color.WHITE, Color(0.86, 0.9, 1.0))
	ART.write(on, words, area.get_center() - Vector2(0.0, area.size.y * 0.03), px, area.size.x - bend, ART.INK)


## A word that jumps out, holds, and fades. `age` is how long it has been up. False once it is over.
static func shout(on: CanvasItem, words: String, under: String, ink: Color, at: Vector2, age: float, hold: float, k: float) -> bool:
	if age < 0.0 or age > hold + 0.35:
		return false
	var grown := 1.0
	if age < 0.3:
		var part := age / 0.3
		# Past full size and back again, like a rubber stamp.
		grown = 1.0 + 2.2 * pow(part - 1.0, 3.0) + 1.2 * pow(part - 1.0, 2.0)
	var shown := clampf(1.0 - (age - hold) / 0.35, 0.0, 1.0)
	var px := int(74.0 * k * maxf(grown, 0.02))
	if px < 3:
		return true
	var room := on.get_viewport_rect().size.x * 0.92
	var edge := Color(1.0, 1.0, 1.0, shown)
	ART.write(on, words, at + Vector2(0.0, 5.0 * k), px, room, Color(0.0, 0.0, 0.0, 0.35 * shown), Color(0.0, 0.0, 0.0, 0.35 * shown), int(px * 0.24), 0.5, ToonGui.sign_font())
	ART.write(on, words, at, px, room, Color(ink, shown), edge, int(px * 0.2), 0.5, ToonGui.sign_font())
	if under != "" and age > 0.15:
		ART.write(on, under, at + Vector2(0.0, 62.0 * k), int(24.0 * k), room, Color(1.0, 0.95, 0.7, shown), Color(0.1, 0.1, 0.3, shown), int(7.0 * k))
	return true


## A slip of news on a colored pill.
static func news(on: CanvasItem, words: String, middle: Vector2, tint: Color, k: float, shown := 1.0) -> void:
	var px := int(20.0 * k)
	var room := on.get_viewport_rect().size.x * 0.9
	var area := Vector2(minf(wide(words, px) + 46.0 * k, room), 42.0 * k)
	var box := Rect2(middle - area * 0.5, area)
	var rim := Color(ART.GOLD, shown)
	ART.blob(on, Rect2(box.position + Vector2(0.0, 3.0 * k), box.size), area.y * 0.5, Color(0.0, 0.0, 0.0, 0.3 * shown), Color(0.0, 0.0, 0.0, 0.3 * shown))
	ART.blob(on, box, area.y * 0.5, rim, rim)
	ART.blob(on, box.grow(-3.0 * k), area.y * 0.5, Color(tint.lightened(0.15), shown), Color(tint.darkened(0.15), shown))
	ART.write(on, words, middle, px, area.x - 30.0 * k, Color(1.0, 1.0, 1.0, shown), Color(tint.darkened(0.65), shown), int(6.0 * k))
