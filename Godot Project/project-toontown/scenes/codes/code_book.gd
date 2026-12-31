extends RefCounted

## This game's side of codes. It asks the district about a typed code, hands out the prize
## when it comes, and remembers what each Toon has had. The codes themselves are only on the
## server, in code_vault.gd.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PRIZES := preload("res://scenes/codes/code_prizes.gd")
const _PATH := "user://codes_used.json"
## How long to wait before saying that the district did not answer.
const _PATIENCE := 6000
## Only this many lines about the prizes fit on the page.
const _MOST_LINES := 3

static var _had := {}
static var _loaded := false
static var _asked_at := -1
## What the page shows: a line of words, whether it is good news, and the newest prize.
static var said := ""
static var happy := false
static var prize: Dictionary = {}
## Goes up whenever there is something new to show.
static var news := 0


static func waiting() -> bool:
	return _asked_at >= 0


## The codes this Toon has used, newest first.
static func used() -> Array:
	_open()
	return _had.get(str(ToonRoster.avatar_id()), [])


static func try_code(typed: String) -> void:
	if waiting():
		return
	if typed.strip_edges() == "":
		_say("Type a code first!", false)
	elif not ToonNet.networked():
		_say("Codes only work when you are playing online.", false)
	else:
		_asked_at = Time.get_ticks_msec()
		_say("Checking your code...", true)
		_send({"do": "try", "code": typed.left(60)})


## A prize that was on its way when the game closed comes when the page opens.
static func look() -> void:
	if ToonNet.networked():
		_send({"do": "look"})


## The page calls this every frame.
static func tick() -> void:
	if waiting() and Time.get_ticks_msec() - _asked_at > _PATIENCE:
		_asked_at = -1
		_say("The district didn't answer. Try again later!", false)


static func clear() -> void:
	if not waiting():
		said = ""
		prize = {}
		news += 1


static func _say(words: String, good: bool) -> void:
	said = words
	happy = good
	prize = {}
	news += 1


static func _send(msg: Dictionary) -> void:
	var social := ToonSocial.live()
	if social != null:
		msg["kind"] = "code"
		social._send(msg)


## A message from the district.
static func receive(msg: Dictionary) -> void:
	if String(msg.get("do", "")) == "note":
		_asked_at = -1
		_say(String(msg.get("text", "")), false)
		return
	var tasks := ToonTasks.live()
	# Another Toon is being played now, or this one is not in the world yet. The district keeps it.
	if String(msg.get("do", "")) != "won" or int(msg.get("av", 0)) != ToonRoster.avatar_id() or tasks == null:
		return
	_asked_at = -1
	var id := "%s %d" % [String(msg.get("code", "")), int(msg.get("made", 0))]
	var rows := used()
	if not rows.any(func(row: Dictionary) -> bool: return String(row["id"]) == id):
		var prizes: Array = msg.get("prizes", [])
		var lines: PackedStringArray = []
		var bag := ToonLoadout.in_play()
		for one: Dictionary in prizes:
			var line := _PRIZES.give(one, tasks, bag)
			# Jellybeans in place of a prize are a surprise, so that comes before where things went.
			if line.contains("so you got"):
				lines.insert(0, line)
			elif line != "":
				lines.append(line)
		rows.push_front({"id": id, "said": String(msg.get("said", "")), "words": _PRIZES.all_words(prizes), "at": int(Time.get_unix_time_from_system())})
		_had[str(ToonRoster.avatar_id())] = rows
		_SAFE.write(_PATH, JSON.stringify(_had))
		_say("\n".join(lines.slice(0, _MOST_LINES)), true)
		prize = {"said": String(msg.get("said", "")), "prizes": prizes}
	_send({"do": "got", "code": String(msg.get("code", ""))})


static func _open() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH)) if _SAFE.has(_PATH) else null
	if parsed is Dictionary:
		_had = parsed
