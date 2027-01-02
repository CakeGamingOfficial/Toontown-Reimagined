extends Control

## The round icons under a Cog's battle card, one for everything that is acting on that
## Cog right now, and the note that says what an icon means while the mouse is on it.
## It only looks at where the mouse is, so it never takes a click from the gag menu.

const _MINI := preload("res://scenes/battle/mini_boss.gd")
const _GROUND := preload("res://scenes/battle/groundwork.gd")
const _BEAT := preload("res://scenes/battle/keep_beat.gd")
const _CROWD := preload("res://scenes/battle/tough_crowd.gd")
const _NIGHT := preload("res://scenes/battle/night_audit.gd")
const _SNAP := preload("res://scenes/battle/cold_snap.gd")
const _MANAGE := preload("res://scenes/battle/middle_manager.gd")
const _THINK := preload("res://scenes/battle/think_tank.gd")
const _WET := preload("res://scenes/battle/wet_blanket.gd")
const _HEAT := preload("res://scenes/battle/under_pressure.gd")
const _DUST := preload("res://scenes/battle/dust_up.gd")
const _LOCK := preload("res://scenes/battle/lockdown.gd")
const _SPOT := preload("res://scenes/battle/spotlight.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const _FACE := preload("res://scenes/battle/effect_look.gd")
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
	var beam := _SPOT.effect(suit)
	if not beam.is_empty():
		found.append(beam)
	if bool(suit.get("lured", false)):
		var left := maxi(int(suit.get("lure_max", 1)) - maxi(int(suit.get("lure_round", 0)), 0), 1)
		found.append(_effect("lured", "Lured", "It can't attack. Throw and Squirt do 50%% more damage. Sound, Throw and Squirt wake it up, and Drop always misses.\nLasts up to %s. It may wake up early." % _count(left, "turn"), Color(0.86, 0.2, 0.2), left, null))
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
		found.append(_effect("overtime", "Overtime", "Its attack does 50% more damage. Lure, freeze or defeat this Cog to stop it.\nLasts 1 turn.", _MINI.ALARM, 1, null))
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
	if int(suit.get("owes", 0)) != 0:
		var pays := maxi(int(suit.get("due", 1)), 1)
		var whose := "You have" if int(suit["owes"]) == ToonNet.peer_id() else "One of your friends has"
		found.append(_effect("bill", "Unpaid Bill", "%s a bill. Any gag that lands on him pays it off. After that he collects, and it does %d damage. He can't collect while he is lured.\n%s left to pay." % [whose, _NIGHT.bill(suit), _count(pays, "turn")], _NIGHT.RED, pays, null))
	if int(suit.get("dark", 0)) > 0:
		found.append(_effect("dark", "Lights Out", "Nobody can see how much health the Cogs have left.\nLasts %s." % _count(int(suit["dark"]), "more turn"), _NIGHT.NIGHT, int(suit["dark"]), null))
	if bool(suit.get("iced", false)):
		var chips: Array = suit.get("chips", [])
		var next := "Hit it with two different gag tracks to crack the ice." if chips.is_empty() else "%s cracked it a little. Any other gag track breaks it!" % ToonLoadout.TRACK_NAMES[int(chips[0])]
		found.append(_effect("iced", "Freeze Order", "This Cog takes half damage. The gag that breaks the ice does all of its damage.\n%s" % next, _SNAP.ICE, 0, null))
	if bool(suit.get("snapped", false)):
		var left := maxi(int(suit.get("count", 1)), 1)
		found.append(_effect("blizzard", "Cold Snap", "Every third round he blows a blizzard that hits every Toon. It is weaker with fewer Cogs beside him, and he can't blow while he is lured.\n%s" % ("This round!" if left == 1 else "In %s." % _count(left, "turn")), _SNAP.STORM, left, null))
	if bool(suit.get("memo", false)):
		found.append(_effect("memo", "Yellow Note", "Half of the damage meant for the Branch Manager goes to this Cog.\nBeat it or lure it to take the note off.", _MANAGE.NOTE, 0, null))
	if bool(suit.get("cutting", false)):
		var until := maxi(int(suit.get("count", 1)), 1)
		found.append(_effect("timber", "Budget Cuts", "Every third round a tree falls on every Toon. Hit him hard enough in that round and he drops the saw and misses his turn. He can't cut while he is lured.\n%s" % ("This round!" if until == 1 else "In %s." % _count(until, "turn")), _MANAGE.SAW, until, null))
	if _WET.is_blanket(suit):
		var damp: Array = suit.get("damp", [])
		if not damp.is_empty():
			found.append(_effect("soak", "Damp Squib", "He soaked %s. It does half damage to every Cog until he soaks something else." % _WET.names_of(damp), _WET.WATER, 0, BattleMenu.icon_for(int(damp[0]), 0)))
		found.append(_effect("rain_check", "Rain Check", "He gets some health back at the end of a round when nobody hits a Cog with Throw or Squirt. He can't while he is lured.", _WET.STORM, 0, null))
		if bool(suit.get("leaking", false)):
			var until := maxi(int(suit.get("count", 1)), 1)
			found.append(_effect("cold_shower", "Cold Shower", "Every third round a cold bath comes down on every Toon. Hit him with Sound or Drop in that round and it tips over him. It waits while he is lured.\n%s" % ("This round!" if until == 1 else "In %s." % _count(until, "turn")), _WET.WATER, until, null))
	if _DUST.is_sweep(suit):
		found.append(_effect("dust_up", "Dust Up", "Every beaten Cog leaves a pile of dust. With %d piles he sweeps a new Cog together.\nSquirt washes one pile away. Sound blows all of it away, and %d piles or more make him sneeze and miss his turn." % [_DUST.needs(suit), _DUST.TICKLES], _DUST.DUST, 0, null))
		if bool(suit.get("spring", false)):
			found.append(_effect("spring_clean", "Spring Cleaning", "He has opened his vacuum, so %d piles of dust are enough for a new Cog." % _DUST.NEEDS_SPRING, _DUST.ALARM, 0, null))
	if _DUST.is_dusty(suit):
		found.append(_effect("swept_up", "Made of Dust", "It has half the health of other Cogs and leaves no dust.\nIt gives no gag experience and doesn't count for ToonTasks.", _DUST.DUST, 0, null))
	if _LOCK.is_lockout(suit):
		found.append(_effect("lock_up", "Lockdown", "At the end of a round he locks %s for every Toon, up to %d. Each padlock shows the track that opens it. Hit him with that one!\nWhen the last padlock comes off, he looks for his keys and misses his turn. He can't lock anything while he is lured." % ["one gag track" if _LOCK.at_once(suit) == 1 else "two gag tracks", _LOCK.MOST], _LOCK.BRASS, 0, null))
		if bool(suit.get("bolted", false)):
			found.append(_effect("dead_bolt", "Dead Bolt", "He has bolted the door, and closes two padlocks at a time.", _LOCK.ALARM, 0, null))
		if _LOCK.searches(suit):
			found.append(_effect("lost_keys", "Lost Keys", "He can't find his keys, and misses his turn.", _LOCK.FREE, 0, null))
	if _HEAT.is_boiler(suit):
		var steam := _HEAT.gauge(suit)
		found.append(_effect("heat_up", "Under Pressure", "His gauge is at %d of %d. When it is full, steam hits every Toon.\nSquirt takes %d off it, and it stays where it is while he is lured. At %d or more, Squirt cracks him and he misses his turn." % [steam, _HEAT.FULL, _HEAT.COOLS, _HEAT.HOT], _HEAT.color_of(steam), steam, null))
		if bool(suit.get("burst", false)):
			found.append(_effect("pipe_burst", "Burst Pipe", "A pipe has burst, so his gauge goes up much faster.", _HEAT.HEAT, 0, null))
	if _THINK.is_mastermind(suit):
		var knew := _THINK.called(suit, ToonNet.peer_id())
		if knew >= 0:
			found.append(_effect("called", "Called It", "He knew that you would use %s, so it does half damage to him. Your other attacks do a quarter more.\nThis round only." % _THINK.TRACK_WORDS[knew], _THINK.PINK, 1, BattleMenu.icon_for(knew, 4)))
		if bool(suit.get("storm", false)):
			var until := maxi(int(suit.get("count", 1)), 1)
			found.append(_effect("brainstorm", "Brainstorm", "Every second round he calls every Toon. Lightning hits everyone who does what he thought, or nothing. If nobody does, he blows a fuse and misses his turn.\n%s" % ("This round!" if until == 1 else "Next round."), _THINK.STORM, until, null))
	if _THINK.in_tube(suit):
		found.append(_effect("harvest", "Growing", "It can't attack until it is ripe. Any gag that hits it pops the tube and the Cog. You can't trap it or lure it.\nRipe in %s." % _count(int(suit["in_tube"]), "turn"), _THINK.GLASS, int(suit["in_tube"]), null))
	if _CROWD.judging(suit):
		found.append(_effect("score", "Tough Crowd", "Nothing hurts him while he judges your show. Every point of damage he shrugs off is still worth half a point.\nLasts until the finale.", _CROWD.GOLD, 0, null))
	elif bool(suit.get("verdict", false)):
		var until := maxi(int(suit.get("count", 1)), 1)
		var when := "This round! Do %d damage together and it is thrown out." % int(suit.get("need", 1)) if until == 1 else "In %s." % _count(until, "turn")
		found.append(_effect("verdict", "Final Verdict", "Every few rounds he pans the whole show, which hits every Toon. Enough damage in that round stops it, and so does Lure.\n%s" % when, _CROWD.RED, until, null))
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
## They are small, and hang on the lower edge of the plate.
func show_effects(effects: Array[Dictionary], card: Vector2) -> void:
	if effects != _effects:
		queue_redraw()
	_effects = effects
	size = Vector2(effects.size() * (SIZE + _SPACE) - _SPACE, SIZE)
	scale = Vector2.ONE * 0.62
	position = Vector2(card.x - size.x * 0.62 - 8.0, card.y - 4.0)
	visible = not effects.is_empty()


## The effect the mouse is on, or an empty one. A button in front keeps the mouse.
func hovered() -> Dictionary:
	var was := _hot
	var found := _find_hot()
	if _hot != was:
		queue_redraw()
	return found


func _find_hot() -> Dictionary:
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
		var half := SIZE * 0.5 * (1.16 if hot else 1.0)
		_FACE.badge(self, String(effect["kind"]), at, half, effect["art"])
		var number := int(effect["number"])
		if number > 0:
			var the_spot := at + Vector2(half - 13.0, half + 3.0)
			draw_string_outline(ToonGui.font(), the_spot, str(number), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 21, 8, _INK)
			draw_string(ToonGui.font(), the_spot, str(number), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 21, _SUNNY)


## The note itself, on the cream card the rest of the game's messages use. One is
## enough, since the mouse is only ever on one icon.
static func make_note() -> PanelContainer:
	var note := PanelContainer.new()
	note.name = "EffectNote"
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.visible = false
	note.z_index = 90
	note.draw.connect(func() -> void:
		if bool(note.get_meta("cog", false)):
			_FACE.rivets(note, Rect2(Vector2.ZERO, note.size), 1.0))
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


## A Cog's effect is typed on a steel plate, and a Toon's is on the cream card.
static func _dress_note(note: PanelContainer, cog: bool) -> void:
	if note.has_meta("cog") and bool(note.get_meta("cog")) == cog:
		return
	note.set_meta("cog", cog)
	note.add_theme_stylebox_override("panel", _FACE.panel() if cog else _BOX.make(Color.WHITE, _PAPER, Color(0.2, 0.55, 0.95), 4.0, 16.0, Vector2(18.0, 15.0)))
	for part: String in ["Title", "Text", "Turns"]:
		var label := note.get_node("Lines/" + part) as Label
		label.add_theme_font_override("font", ToonGui.suit_font() if cog else ToonGui.font())
		if part == "Title":
			label.add_theme_font_size_override("font_size", 25)
			label.add_theme_constant_override("outline_size", 0)
		elif part == "Text":
			label.add_theme_color_override("font_color", _FACE.INK if cog else _WORDS)


## Beside the icon, and always all the way on the screen.
static func show_note(note: PanelContainer, effect: Dictionary, icon: Rect2, big: float) -> void:
	note.visible = not effect.is_empty()
	if effect.is_empty():
		return
	var color: Color = effect["color"]
	var title := note.get_node("Lines/Title") as Label
	title.text = String(effect["title"])
	_dress_note(note, _FACE.is_cog(String(effect["kind"])))
	if bool(note.get_meta("cog")):
		title.add_theme_color_override("font_color", color.darkened(0.45))
	else:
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
