extends Control

## The round icons under a Cog's battle card, one for everything that is acting on that
## Cog right now, and the note that says what an icon means while the mouse is on it.
## It only looks at where the mouse is, so it never takes a click from the gag menu.

const _MINI := preload("res://scenes/battle/mini_boss.gd")
const _GROUND := preload("res://scenes/battle/groundwork.gd")
const _BEAT := preload("res://scenes/battle/keep_beat.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _LURE := preload("res://assets/gui/tutorial/gags/inventory_small_magnet.png")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const SIZE := 38.0
const _SPACE := 5.0
const _NOTE_WIDTH := 260.0
const _INK := Color(0.13, 0.09, 0.2)
const _WORDS := Color(0.2, 0.12, 0.05)
const _SUNNY := Color(1.0, 0.9, 0.2)
## GlobalDialogColor.
const _PAPER := Color(1.0, 1.0, 0.75)

static var _mouse := Vector2(-1000.0, -1000.0)

var _effects: Array[Dictionary] = []
var _hot := -1


## Everything on this Cog, as a name, what it does, a color, a number and a picture.
static func of(suit: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if bool(suit.get("lured", false)):
		var left := maxi(int(suit.get("lure_max", 1)) - maxi(int(suit.get("lure_round", 0)), 0), 1)
		found.append(_effect("lured", "Lured", "It can't attack. Throw and Squirt do 50%% more damage. Sound, Throw and Squirt wake it up, and Drop always misses.\nLasts up to %s. It may wake up early." % _count(left, "turn"), Color(0.86, 0.2, 0.2), left, _LURE))
	var trap: Variant = suit.get("trap", {})
	if trap is Dictionary and not (trap as Dictionary).is_empty():
		var laid: Dictionary = trap
		var level := clampi(int(laid.get("level", 0)), 0, ToonLoadout.LEVEL_COUNT - 1)
		found.append(_effect("trapped", "Trapped", "The trap is set: %s. Lure this Cog to set it off for %d damage.\nLasts until it is set off." % [String(laid.get("gag", "Trap")), int(laid.get("damage", 0))], Color(0.95, 0.78, 0.1), 0, BattleMenu._ICONS[ToonLoadout.LEVEL_COUNT + level]))
	var frozen := int(suit.get("frozen", 0))
	if frozen > 0:
		found.append(_effect("frozen", "Frozen", "It is stuck in ice and can't attack.\nLasts %s." % (_count(frozen, "more turn")), _LAB.INKS[_LAB.FREEZE], frozen, null))
	if bool(suit.get("shrunk", false)):
		found.append(_effect("shrunk", "Shrunk", "Its attacks do half damage.\nLasts for the rest of the fight.", _LAB.INKS[_LAB.SHRINK], 0, null))
	if bool(suit.get("overtime", false)):
		found.append(_effect("overtime", "Overtime", "Its attack does 50% more damage. Lure, freeze or defeat this Cog to stop it.\nLasts 1 turn.", _MINI.ALARM, 1, _MINI.CLOCK))
	var rounds := int(suit.get("upgrade", 0))
	if rounds > 0:
		found.append(_effect("upgrading", "Upgrading", "It is about to become a v2.0 with a second life. Lure, freeze or defeat this Cog to stop it.\nDone in %s." % _count(rounds, "turn"), _MINI.PLANS, rounds, null))
	var coins := int(suit.get("coins", 0))
	if coins > 0:
		var saving := maxi(int(suit.get("saving", 1)), 1)
		var when := "\nHe won't spend them while he is lured." if bool(suit.get("lured", false)) else "Then he spends what is left to heal every Cog.\nSpent in %s." % _count(saving, "turn")
		found.append(_effect("savings", "Savings", "Hits use up his %s before his health. %s" % [_count(coins, "coin"), when], _MINI.GOLD, saving, null))
	if int(suit.get("dug", 0)) == _GROUND.DUG:
		found.append(_effect("dug", "Dug In", "Gags do half damage to him. Squirt does all of its damage, washes him out and makes him miss his turn. Lure gets him out too.\nLasts until he is out.", _GROUND.DIRT, 0, null))
	if bool(suit.get("ball", false)):
		found.append(_effect("wreck", "Wrecking Ball", "It swings at every Toon while he is dug in. Wash him out with Squirt and it hits him instead.\nLasts for the rest of the fight.", _GROUND.IRON, 0, null))
	if _BEAT.is_keeper(suit):
		var track := _BEAT.heard(suit, ToonNet.peer_id())
		var last := "" if track < 0 else "\nFrom you he remembers %s." % ToonLoadout.TRACK_NAMES[track]
		found.append(_effect("jokes", "Keeps the Beat", "He remembers the last gag track each Toon used. The same track two rounds in a row does half damage to him.%s" % last, _BEAT.PLUM, 0, null))
	if bool(suit.get("double", false)):
		var until := maxi(int(suit.get("count", 1)), 1)
		var when := "This round! Do %d damage together and he misses the beat." % int(suit.get("need", 1)) if until == 1 else "In %s." % _count(until, "turn")
		found.append(_effect("loud", "Double Time", "Every third round he plays a loud note that hits every Toon. Enough damage in that round stops it, and so does Lure.\n%s" % when, _BEAT.RED, until, null))
	if bool(suit.get("mulligan", false)):
		found.append(_effect("mulligan", "Mulligan", "He brings back the first Cog you defeat with half its health. He can't do it while he is lured or frozen.\nLasts until he uses it, and it works once.", _MINI.GRASS, 0, null))
	return found


## A Cog that helps a ToonTask this toon is carrying wears a check mark.
static func task_badge(helped: Array[Dictionary]) -> Dictionary:
	var sure := helped.any(func(task: Dictionary) -> bool: return not bool(task["maybe"]))
	var names := PackedStringArray(helped.map(func(task: Dictionary) -> String: return String(task["title"])))
	var text := "Defeating this Cog helps your %s:" if sure else "This Cog might have what you need for your %s:"
	return _effect("task", "ToonTask Cog!", (text % ("ToonTasks" if names.size() > 1 else "ToonTask")) + "\n" + ", ".join(names), Color(0.2, 0.62, 1.0), 0, null)


static func _effect(kind: String, title: String, text: String, color: Color, number: int, art: Texture2D) -> Dictionary:
	return {"kind": kind, "title": title, "text": text, "color": color, "number": number, "art": art}


static func _count(amount: int, word: String) -> String:
	return "%d %s%s" % [amount, word, "" if amount == 1 else "s"]


func _init() -> void:
	name = "Effects"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position


## Centered under a card this wide.
func show_effects(effects: Array[Dictionary], card: Vector2) -> void:
	_effects = effects
	size = Vector2(effects.size() * (SIZE + _SPACE) - _SPACE, SIZE)
	position = Vector2((card.x - size.x) * 0.5, card.y + 3.0)
	visible = not effects.is_empty()
	queue_redraw()


## The effect the mouse is on, or an empty one. A button in front keeps the mouse.
func hovered() -> Dictionary:
	_hot = -1
	if not is_visible_in_tree():
		return {}
	var over := get_viewport().gui_get_hovered_control()
	if over is BaseButton:
		return {}
	var mouse := get_global_transform_with_canvas().affine_inverse() * _mouse
	for index: int in _effects.size():
		if _center(index).distance_to(mouse) <= SIZE * 0.5 + 1.0:
			_hot = index
			return _effects[index]
	return {}


## Where the hovered icon is on the screen.
func spot() -> Rect2:
	return get_global_transform_with_canvas() * Rect2(_center(maxi(_hot, 0)) - Vector2.ONE * SIZE * 0.5, Vector2.ONE * SIZE)


func _center(index: int) -> Vector2:
	return Vector2(index * (SIZE + _SPACE) + SIZE * 0.5, SIZE * 0.5)


func _draw() -> void:
	for index: int in _effects.size():
		var effect: Dictionary = _effects[index]
		var at := _center(index)
		var hot := index == _hot
		var color: Color = effect["color"]
		var half := SIZE * 0.5 * (1.16 if hot else 1.0)
		# A fat cartoon button: a shadow, a dark rim, a bright face and a shine on top.
		draw_circle(at + Vector2(0.0, 2.5), half, Color(0.0, 0.0, 0.0, 0.35), true, -1.0, true)
		draw_circle(at, half, _INK, true, -1.0, true)
		draw_circle(at, half - 2.5, Color.WHITE if hot else color.lightened(0.55), true, -1.0, true)
		draw_circle(at + Vector2(0.0, 0.8), half - 4.5, color.darkened(0.12), true, -1.0, true)
		draw_circle(at - Vector2(0.0, 0.8), half - 5.5, color, true, -1.0, true)
		draw_set_transform(at - Vector2(0.0, half * 0.45), 0.0, Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, half * 0.6, Color(1.0, 1.0, 1.0, 0.4), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
		var art: Texture2D = effect["art"]
		if art != null:
			var shape := art.get_size()
			var fit := shape * (half * 1.5 / maxf(shape.x, shape.y))
			draw_texture_rect(art, Rect2(at - fit * 0.5, fit), false)
		else:
			_picture(String(effect["kind"]), at, half / 16.0)
		var number := int(effect["number"])
		if number > 0:
			var the_spot := at + Vector2(half - 13.0, half + 3.0)
			draw_string_outline(ToonGui.font(), the_spot, str(number), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 21, 8, _INK)
			draw_string(ToonGui.font(), the_spot, str(number), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 21, _SUNNY)


func _picture(kind: String, at: Vector2, grow: float) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * grow)
	match kind:
		"savings":
			for step: int in 3:
				draw_set_transform(at + Vector2(0.0, 5.5 - step * 5.0) * grow, 0.0, Vector2(1.0, 0.6) * grow)
				draw_circle(Vector2(0.0, 2.0), 10.0, _INK, true, -1.0, true)
				draw_circle(Vector2.ZERO, 10.0, _INK, true, -1.0, true)
				draw_circle(Vector2.ZERO, 8.0, _SUNNY, true, -1.0, true)
				draw_circle(Vector2.ZERO, 4.5, _MINI.GOLD.darkened(0.15), true, -1.0, true)
		"dug", "undug":
			# A shovel stuck in a heap of dirt.
			for thick: float in [6.0, 3.0]:
				draw_line(Vector2(-3.0, 2.0), Vector2(6.0, -10.0), _INK if thick > 4.0 else _SUNNY, thick, true)
			var heap := PackedVector2Array([Vector2(-11, 9), Vector2(-7, 1), Vector2(-1, -2), Vector2(5, 1), Vector2(11, 9)])
			draw_colored_polygon(heap, _GROUND.DIRT)
			heap.append(heap[0])
			draw_polyline(heap, _INK, 2.0, true)
		"wreck":
			draw_line(Vector2(0.0, -12.0), Vector2(0.0, -4.0), _INK, 3.0, true)
			draw_circle(Vector2(0.0, 3.0), 9.0, _INK, true, -1.0, true)
			draw_circle(Vector2(0.0, 3.0), 7.4, Color(0.36, 0.38, 0.42), true, -1.0, true)
			draw_line(Vector2(-7.4, 3.0), Vector2(7.4, 3.0), _SUNNY, 3.0, true)
			draw_circle(Vector2(-2.8, -0.6), 1.6, Color.WHITE, true, -1.0, true)
		"jokes":
			# A little metronome.
			var case := PackedVector2Array([Vector2(-8, 10), Vector2(-3.5, -9), Vector2(3.5, -9), Vector2(8, 10)])
			draw_colored_polygon(case, _SUNNY)
			case.append(case[0])
			draw_polyline(case, _INK, 2.4, true)
			draw_line(Vector2(0.0, 6.0), Vector2(6.5, -10.0), _INK, 2.4, true)
			draw_circle(Vector2(4.0, -4.0), 3.0, _INK, true, -1.0, true)
			draw_circle(Vector2(4.0, -4.0), 1.6, _BEAT.RED, true, -1.0, true)
		"loud", "off_beat":
			# A speaker, with the sound coming out or crossed out.
			var horn := PackedVector2Array([Vector2(-10, -4), Vector2(-5, -4), Vector2(1, -9), Vector2(1, 9), Vector2(-5, 4), Vector2(-10, 4)])
			draw_colored_polygon(horn, _SUNNY)
			horn.append(horn[0])
			draw_polyline(horn, _INK, 2.2, true)
			if kind == "loud":
				for reach: float in [5.0, 9.0]:
					draw_arc(Vector2(1.5, 0.0), reach, -0.9, 0.9, 12, _INK, 4.6, true)
					draw_arc(Vector2(1.5, 0.0), reach, -0.85, 0.85, 12, Color.WHITE, 2.2, true)
			else:
				for thick: float in [4.8, 2.4]:
					var ink := _INK if thick > 3.0 else Color.WHITE
					draw_line(Vector2(4.0, -4.0), Vector2(11.0, 4.0), ink, thick, true)
					draw_line(Vector2(11.0, -4.0), Vector2(4.0, 4.0), ink, thick, true)
		"mulligan":
			draw_circle(Vector2.ZERO, 10.5, _INK, true, -1.0, true)
			draw_circle(Vector2.ZERO, 8.8, Color(0.82, 0.86, 0.9), true, -1.0, true)
			draw_circle(Vector2(-0.8, -0.8), 7.8, Color.WHITE, true, -1.0, true)
			for dimple: Vector2 in [Vector2(-3, -4), Vector2(2, -5), Vector2(5, -1), Vector2(0, 0), Vector2(-5, 1), Vector2(-2, 5), Vector2(3, 4)]:
				draw_circle(dimple, 1.2, Color(0.66, 0.71, 0.78), true, -1.0, true)
		"frozen":
			for thick: float in [5.5, 2.5]:
				var ink := _INK if thick > 3.0 else Color.WHITE
				for arm: int in 6:
					var way := Vector2.UP.rotated(arm * PI / 3.0)
					draw_line(Vector2.ZERO, way * 10.5, ink, thick, true)
					for side: float in [-0.8, 0.8]:
						draw_line(way * 6.0, way * 6.0 + way.rotated(side) * 4.0, ink, thick, true)
		"shrunk":
			for side: float in [-1.0, 1.0]:
				var squeeze := PackedVector2Array([Vector2(0, 1.5), Vector2(8, 7), Vector2(3, 7), Vector2(3, 12), Vector2(-3, 12), Vector2(-3, 7), Vector2(-8, 7)])
				for point: int in squeeze.size():
					squeeze[point].y *= side
				draw_colored_polygon(squeeze, _SUNNY)
				squeeze.append(squeeze[0])
				draw_polyline(squeeze, _INK, 2.0, true)
		"task":
			# A ToonTask scroll with a big check mark on it.
			for edge: float in [1.6, 0.0]:
				draw_rect(Rect2(-7.5, -10.0, 15.0, 20.0).grow(edge), _INK if edge > 0.0 else Color(1.0, 0.97, 0.82))
			for line: int in 3:
				draw_line(Vector2(-4.5, -6.0 + line * 5.0), Vector2(4.5, -6.0 + line * 5.0), Color(0.7, 0.6, 0.45), 1.4, true)
			var check := PackedVector2Array([Vector2(-6.5, 1.0), Vector2(-1.0, 7.0), Vector2(10.0, -8.0)])
			draw_polyline(check, _INK, 7.5, true)
			draw_polyline(check, Color(0.35, 0.95, 0.3), 4.2, true)
		"upgrading":
			var arrow := PackedVector2Array([Vector2(0, -11), Vector2(10, 0), Vector2(4.5, 0), Vector2(4.5, 9), Vector2(-4.5, 9), Vector2(-4.5, 0), Vector2(-10, 0)])
			draw_colored_polygon(arrow, _SUNNY)
			arrow.append(arrow[0])
			draw_polyline(arrow, _INK, 2.0, true)
	draw_set_transform(Vector2.ZERO)


## The note itself, on the cream card the rest of the game's messages use. One is
## enough, since the mouse is only ever on one icon.
static func make_note() -> PanelContainer:
	var note := PanelContainer.new()
	note.name = "EffectNote"
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.visible = false
	note.z_index = 90
	var box := _BOX.make(Color.WHITE, _PAPER, Color(0.2, 0.55, 0.95), 4.0, 16.0, Vector2(18.0, 15.0))
	note.add_theme_stylebox_override("panel", box)
	var lines := VBoxContainer.new()
	lines.name = "Lines"
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 4)
	note.add_child(lines)
	for part: String in ["Title", "Text", "Turns"]:
		var label := Label.new()
		label.name = part
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.custom_minimum_size.x = _NOTE_WIDTH
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if part != "Title":
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ToonGui.style_label(label, _WORDS, 18, Color(1.0, 1.0, 1.0, 0.0), 0)
		lines.add_child(label)
	return note


## Beside the icon, and always all the way on the screen.
static func show_note(note: PanelContainer, effect: Dictionary, icon: Rect2, big: float) -> void:
	note.visible = not effect.is_empty()
	if effect.is_empty():
		return
	var color: Color = effect["color"]
	var title := note.get_node("Lines/Title") as Label
	title.text = String(effect["title"])
	ToonGui.style_sign(title, color, 28, _INK, 6)
	var text := String(effect["text"])
	(note.get_node("Lines/Text") as Label).text = text.get_slice("\n", 0)
	var turns := note.get_node("Lines/Turns") as Label
	turns.text = text.get_slice("\n", 1) if text.contains("\n") else ""
	turns.visible = not turns.text.is_empty()
	turns.add_theme_color_override("font_color", color.darkened(0.45))
	note.scale = Vector2.ONE * big
	note.reset_size()
	var room := note.get_viewport_rect().size
	var full := note.size * big
	var at := Vector2(icon.get_center().x - full.x * 0.5, icon.end.y + 6.0)
	if at.y + full.y > room.y - 8.0:
		at.y = icon.position.y - full.y - 6.0
	note.position = Vector2(clampf(at.x, 8.0, maxf(room.x - full.x - 8.0, 8.0)), maxf(at.y, 8.0))
