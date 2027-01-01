extends Control

## One Bounty as a WANTED poster in chalk. The boards in the playgrounds and the panel that opens
## there both use this one. It is only drawn again when it shows something else.
##
## The parts that never change are pictures from tools/build_wanted_posters.py, each as big as a
## whole poster. The game writes the names and the numbers itself, through chalk.gdshader.

const _BOUNTIES := preload("res://scenes/quests/bounties.gd")
const _BANK := preload("res://scenes/interiors/bank_gui.gd")
const _CHALK := preload("res://scenes/quests/chalk.gdshader")
const _FONT := preload("res://assets/toons/fonts/LilitaOne-Regular.ttf")
const _ART := "res://assets/gui/bounty/chalk/%s_%s.png"
const _GRAIN := "res://assets/gui/bounty/chalk/grain.png"
const CREAM := Color(0.98, 0.957, 0.871)
const GREEN := Color(0.66, 1.0, 0.54)
const TINTS: Dictionary = {
	_BOUNTIES.DAY: Color(1.0, 0.722, 0.353),
	_BOUNTIES.WEEK: Color(0.549, 0.831, 1.0),
	_BOUNTIES.MEGA: Color(1.0, 0.62, 0.851),
}
## How wide a poster was drawn. The small one is for the boards, where it is seen from farther
## away, so its lines and letters are thicker.
const SMALL := Vector2(368.0, 592.0)
const BIG := Vector2(848.0, 1488.0)

## Whether this is the big drawing. Set it before the first show_look.
var big := false

var _look: Dictionary = {}
var _words: Control
var _paint: ShaderMaterial
## The pictures on the poster now. A drawing goes blank once its picture is let go.
var _held: Array[Texture2D] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_words = Control.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.draw.connect(_write)
	_paint = ShaderMaterial.new()
	_paint.shader = _CHALK
	_words.material = _paint
	add_child(_words)
	resized.connect(_again)


## What a poster shows for a ToonTasks.bounty_card.
static func of_card(card: Dictionary) -> Dictionary:
	var state := String(card["state"])
	var look := {
		"state": state, "slot": String(card["slot"]), "label": String(_BOUNTIES.NAMES[String(card["slot"])]), "boss": String(card["boss"]),
		"name": String(card["name"]), "rule": "", "beans": int(card["prize"]), "badges": int(card["badges"]), "words": String(card["words"]), "wait": "",
	}
	match state:
		"going", "rest":
			look["rule"] = _loud(String(card["rule_words"]))
		"ready":
			look["rule"] = "Turn it in!"
		"done":
			look["wait"] = wait_words(int(card["wait"]))
	return look


## What a poster shows for one of ToonTasks.bounty_choices.
static func of_choice(slot: String, row: Dictionary) -> Dictionary:
	var boss := String(row["boss"])
	return {
		"state": "going", "slot": slot, "label": "", "boss": boss, "name": _BOUNTIES.name_of(boss),
		"rule": _loud(_BOUNTIES.rule_words(String(row["rule"]), int(row["track"]), boss)),
		"beans": _BOUNTIES.prize(slot, int(row["step"])), "badges": _BOUNTIES.badges(slot), "words": "", "wait": "",
	}


static func _loud(words: String) -> String:
	return words + "!" if words != "" and not words.contains(":") else words


## "9 hours", counting the one that already started.
static func wait_words(seconds: int) -> String:
	if seconds > 172800:
		return "%d days" % floori(seconds / 86400.0)
	if seconds > 3600:
		return "%d hours" % ceili(seconds / 3600.0)
	var minutes := maxi(ceili(seconds / 60.0), 1)
	return "%d minute%s" % [minutes, "" if minutes == 1 else "s"]


static func badge_words(many: int) -> String:
	return "%d Badge%s" % [many, "" if many == 1 else "s"]


## The big drawing of a boss's face.
static func face_of(boss: String) -> String:
	return _ART % [boss, "big"]


## Every picture that these posters need, for whoever wants to read them ahead of time.
static func files(looks: Array[Dictionary], large: bool) -> Array[String]:
	var names: Array[String] = ["smudge", "frame_0", "frame_1", "frame_2", "question", "reward", "caught"]
	for look in looks:
		if String(look["boss"]) != "":
			names.append(String(look["boss"]))
	var found: Array[String] = [_GRAIN]
	for name in names:
		found.append(_ART % [name, "big" if large else "small"])
	return found


## One of the pictures, or null while it is missing.
func _part(name: String) -> Texture2D:
	var path := _ART % [name, "big" if big else "small"]
	if not ResourceLoader.exists(path):
		return null
	var picture := load(path) as Texture2D
	_held.append(picture)
	return picture


## Shows what one of the functions above made. Nothing happens when it is the same as before.
func show_look(look: Dictionary) -> void:
	if look == _look:
		return
	_look = look
	if _paint.get_shader_parameter("grain") == null and ResourceLoader.exists(_GRAIN):
		_paint.set_shader_parameter("grain", load(_GRAIN))
	_again()


func _again() -> void:
	queue_redraw()
	_words.queue_redraw()


func _draw() -> void:
	if _look.is_empty() or size.x < 4.0:
		return
	var before := _held  # Until the end of this, so nothing is loaded twice.
	_held = []
	_pictures(String(_look["state"]))
	before.clear()


func _pictures(state: String) -> void:
	var number := maxi(_BOUNTIES.SLOTS.find(String(_look["slot"])), 0)
	var all := Rect2(Vector2.ZERO, size)
	var dim := Color(1.0, 1.0, 1.0, 0.45 if state == "locked" else 1.0)
	_stamp("smudge", all, dim)
	var edge := _part("frame_%d" % posmod(number + int(_look.get("shape", 0)), 3))
	if edge != null:
		# Without a label above it, the poster goes all the way to the top.
		var from := 0.0 if String(_look["label"]) != "" else 0.065
		draw_texture_rect_region(edge, all, Rect2(Vector2(0.0, from * edge.get_height()), Vector2(edge.get_width(), (1.0 - from) * edge.get_height())), dim * Color(CREAM, 1.0))
	if state == "locked":
		return
	if state == "empty":
		_stamp("question", all, CREAM)
		return
	var face := _part(String(_look["boss"]))
	if face != null:
		var shape := face.get_size() * (size.x / (BIG.x * 0.75 if big else SMALL.x))
		draw_texture_rect(face, Rect2(Vector2(size.x * 0.5, size.y * 0.432) - shape * 0.5, shape), false, CREAM)
	if state != "done":
		_stamp("reward", all, CREAM)
	if state in ["ready", "done"]:
		_stamp("caught", all, Color.WHITE)


func _stamp(name: String, where: Rect2, tint: Color) -> void:
	var picture := _part(name)
	if picture != null:
		draw_texture_rect(picture, where, false, tint)


func _write() -> void:
	if _look.is_empty() or size.x < 4.0:
		return
	var state := String(_look["state"])
	var tint: Color = TINTS.get(String(_look["slot"]), CREAM)
	# The specks are as fine as those in the pictures.
	_paint.set_shader_parameter("tile", 256.0 * size.x / (BIG.x if big else SMALL.x))
	_paint.set_shader_parameter("start", Vector2(float(hash(_look) % 97), float(hash(_look) % 61)) * size.x / 100.0)
	var faint := Color(1.0, 1.0, 1.0, 0.6 if state == "locked" else 1.0)
	_line(String(_look["label"]), 0.003, 0.055, 0.9, tint * faint)
	match state:
		"locked", "empty":
			_lines(String(_look["words"]), 0.68 if state == "empty" else 0.44, 0.062 if state == "empty" else 0.052, 0.78, GREEN if state == "empty" else CREAM * faint)
			return
		"done":
			_line(String(_look["name"]), 0.645, 0.062, 0.8, CREAM)
			_line("Next one in", 0.782, 0.05, 0.8, tint)
			_line(String(_look["wait"]), 0.84, 0.062, 0.8, tint)
			return
	_line(String(_look["name"]), 0.645, 0.062, 0.8, CREAM)
	_line(String(_look["rule"]), 0.722, 0.044 if state != "ready" else 0.05, 0.8, GREEN if state == "ready" else tint)
	_line("%s Jellybeans" % _BANK.commas(int(_look["beans"])), 0.828, 0.058, 0.8, CREAM)
	_line(badge_words(int(_look["badges"])), 0.893, 0.045, 0.72, CREAM)


## Writes one line in the middle. Sizes are parts of the poster, and the top is where the
## letters start.
func _line(words: String, top: float, tall: float, room: float, ink: Color) -> void:
	if words == "":
		return
	var px := maxi(int(tall * size.y), 6)
	var wide := _FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide > room * size.x:
		px = maxi(int(px * room * size.x / wide), 6)
		wide = _FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_words.draw_string(_FONT, Vector2((size.x - wide) * 0.5, top * size.y + _FONT.get_ascent(px)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _lines(words: String, top: float, tall: float, room: float, ink: Color) -> void:
	var px := maxi(int(tall * size.y), 6)
	_words.draw_multiline_string(_FONT, Vector2(size.x * (1.0 - room) * 0.5, top * size.y + _FONT.get_ascent(px)), words, HORIZONTAL_ALIGNMENT_CENTER, size.x * room, px, -1, ink)
