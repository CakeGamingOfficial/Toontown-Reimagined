extends RefCounted

## The district's list of codes. The codes are only ever in this file on the server, never in
## the game or on GitHub, so nobody can look them up. A Toon's try is checked here, and who
## used which code is kept here too. Messages travel through toon_social.gd with the kind
## "code". The game's own side is code_book.gd, and `order` answers "tt code" and ~code.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PRIZES := preload("res://scenes/codes/code_prizes.gd")
const _PATH := "user://codes.json"
const _SHORTEST := 4
const _LONGEST := 24
const _MOST_PRIZES := 6
## After this many wrong ones in a row a player has to wait, so nobody can guess them all.
const _GUESSES := 5
const _WAIT := 60
const _DAY := 86400
## No 0, O, 1, I or L, which look alike.
const _LETTERS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const HELP := "tt code make NAME PRIZE, PRIZE    make a code\ntt code make random PRIZE         make one with a name nobody can guess\ntt code list                      see every code\ntt code info NAME                 see who used one\ntt code stop NAME                 turn one off (tt code start NAME turns it on)\ntt code delete NAME               take one away for good\ntt code find hat                  look for prizes\n\nPrizes: 500 beans, gags, laff, sos, sos NAME, unite, title NAME, or anything\nfrom Clarabelle by its name or number, such as Top Hat or shirt 1001.\nAdd \"uses 50\" so only the first 50 Toons get it, or \"days 7\" to end it in a week.\nFor example: tt code make TOONFEST 500 beans, Top Hat, days 7"

var _social: ToonSocial
var _codes: Dictionary = {}
var _loaded := false
## How many wrong tries each player has in a row, and when they may try again.
var _wrong: Dictionary[int, int] = {}
var _again: Dictionary[int, int] = {}


func _init(social: ToonSocial) -> void:
	_social = social


## Capitals, spaces and dashes do not matter.
static func plain(said: String) -> String:
	var kept := ""
	for letter: String in said.to_upper():
		if (letter >= "A" and letter <= "Z") or (letter >= "0" and letter <= "9"):
			kept += letter
	return kept


func handle(msg: Dictionary, peer: int) -> void:
	_open()
	var state := ToonNet.latest("toon:%d" % peer)
	var av := int(state.get("av", 0))
	# The Toon is still on the way in. Their game asks again.
	if av <= 0:
		return
	match String(msg.get("do", "")):
		"try":
			_try(av, peer, String(state.get("name", "Toon")), plain(String(msg.get("code", "")).left(60)))
		"look":
			for key: String in _codes:
				_give_waiting(key, av, peer)
		"got":
			var use := _use(plain(String(msg.get("code", "")).left(60)), av)
			if not use.is_empty() and not bool(use.get("got", false)):
				use["got"] = true
				_save()


func _try(av: int, peer: int, called: String, key: String) -> void:
	var now := _now()
	if int(_again.get(peer, 0)) > now:
		_note(peer, "That's a lot of tries! Wait %d seconds and try again." % (int(_again[peer]) - now))
		return
	if not _codes.has(key) or bool((_codes[key] as Dictionary).get("off", false)):
		_wrong[peer] = int(_wrong.get(peer, 0)) + 1
		if _wrong[peer] >= _GUESSES:
			_wrong[peer] = 0
			_again[peer] = now + _WAIT
		_note(peer, "That code doesn't work. Check the spelling and try again!")
		return
	_wrong.erase(peer)
	var code: Dictionary = _codes[key]
	if not _use(key, av).is_empty():
		if not _give_waiting(key, av, peer):
			_note(peer, "This Toon already used that code.")
		return
	if _over(code):
		_note(peer, "Sorry, that code has ended.")
		return
	if _full(code):
		_note(peer, "Sorry, that code has been used up.")
		return
	(code["by"] as Dictionary)[str(av)] = {"name": called, "at": now, "got": false}
	# The use is on the disk before the prize leaves, so a crash can't give it out twice.
	if not _save():
		(code["by"] as Dictionary).erase(str(av))
		_note(peer, "The code machine is stuck. Try again in a little while.")
		return
	print("%s used the code %s." % [called, code["said"]])
	_give_waiting(key, av, peer)


## Sends a prize that has not arrived yet. Their game says "got" once it has it.
func _give_waiting(key: String, av: int, peer: int) -> bool:
	var use := _use(key, av)
	if use.is_empty() or bool(use.get("got", false)):
		return false
	var code: Dictionary = _codes[key]
	_social._tell(peer, {"kind": "code", "do": "won", "av": av, "code": key, "said": code["said"], "made": int(code["made"]), "prizes": code["prizes"]})
	return true


func _note(peer: int, text: String) -> void:
	_social._tell(peer, {"kind": "code", "do": "note", "text": text})


func _use(key: String, av: int) -> Dictionary:
	return ((_codes.get(key, {}) as Dictionary).get("by", {}) as Dictionary).get(str(av), {})


func _over(code: Dictionary) -> bool:
	return int(code.get("until", 0)) > 0 and _now() >= int(code["until"])


func _full(code: Dictionary) -> bool:
	return int(code.get("uses", 0)) > 0 and (code["by"] as Dictionary).size() >= int(code["uses"])


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _open() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH)) if _SAFE.has(_PATH) else null
	if parsed is Dictionary:
		_codes = (parsed as Dictionary).get("codes", {})


func _save() -> bool:
	return _SAFE.write(_PATH, JSON.stringify({"codes": _codes}, "\t"))


# ---- Making codes ----

## What "tt code" and ~code were asked to do. The answer is for the person who typed it.
func order(rest: String) -> String:
	_open()
	var verb := rest.get_slice(" ", 0).to_lower()
	var more := rest.substr(verb.length()).strip_edges()
	match verb:
		"make", "add", "new":
			return _make(more)
		"list":
			return _list()
		"find", "prizes":
			if more == "":
				return "Say what to look for too. For example: tt code find hat"
			var found := _PRIZES.find(more)
			return "Nothing matches \"%s\"." % more if found.is_empty() else _PRIZES.listing(found)
		"info", "stop", "start", "delete", "remove":
			return _one(verb, plain(more), more)
	return HELP


func _one(verb: String, key: String, said: String) -> String:
	if not _codes.has(key):
		return "There is no code called %s. See them all with: tt code list" % said
	var code: Dictionary = _codes[key]
	match verb:
		"stop", "start":
			code["off"] = verb == "stop"
			return _kept("%s is turned %s." % [code["said"], "off" if verb == "stop" else "on"])
		"delete", "remove":
			_codes.erase(key)
			return _kept("%s is gone." % code["said"])
	var rows: PackedStringArray = [_line(code)]
	for av: String in code["by"]:
		var use: Dictionary = code["by"][av]
		rows.append("  %s, %s%s" % [use["name"], Time.get_date_string_from_unix_time(int(use["at"]) + int(Time.get_time_zone_from_system()["bias"]) * 60), "" if bool(use["got"]) else " (the prize is still waiting)"])
	return "\n".join(rows)


func _kept(answer: String) -> String:
	return answer if _save() else "That could not be saved, so it may be back after a restart."


func _list() -> String:
	if _codes.is_empty():
		return "There are no codes yet. Make one like this: tt code make TOONFEST 500 beans"
	var rows: PackedStringArray = []
	for key: String in _codes:
		rows.append(_line(_codes[key]))
	return "\n".join(rows)


func _line(code: Dictionary) -> String:
	var used := (code["by"] as Dictionary).size()
	var text := "%s: %s. Used %d %s" % [code["said"], _PRIZES.all_words(code["prizes"]), used, "time" if used == 1 else "times"]
	if int(code["uses"]) > 0:
		text += " of %d" % int(code["uses"])
	if bool(code.get("off", false)):
		text += ". Turned off"
	elif _over(code):
		text += ". Ended"
	elif int(code["until"]) > 0:
		text += ". Ends in %d days" % ceili(float(int(code["until"]) - _now()) / _DAY)
	return text + "."


func _make(more: String) -> String:
	var said := more.get_slice(" ", 0).to_upper()
	var wants := more.substr(said.length()).strip_edges()
	if said == "" or wants == "":
		return "Say the code and its prize. For example: tt code make TOONFEST 500 beans"
	if said == "RANDOM":
		said = _random()
	var key := plain(said)
	if key.length() < _SHORTEST or key.length() > _LONGEST:
		return "A code needs %d to %d letters or numbers, with no spaces." % [_SHORTEST, _LONGEST]
	if _codes.has(key):
		return "There is already a code called %s. Pick another name, or take it away with: tt code delete %s" % [_codes[key]["said"], _codes[key]["said"]]
	var code := {"said": said, "prizes": [], "uses": 0, "until": 0, "off": false, "made": _now(), "by": {}}
	for part: String in wants.split(",", false):
		var words := part.strip_edges().to_lower().split(" ", false)
		if words.is_empty():
			continue
		if words.size() == 2 and words[0] in ["uses", "days"]:
			var many := int(words[1]) if words[1].is_valid_int() else 0
			if many < 1 or many > 100000:
				return "Use a number after \"%s\", such as %s 7. No code was made." % [words[0], words[0]]
			code["uses" if words[0] == "uses" else "until"] = many if words[0] == "uses" else _now() + many * _DAY
			continue
		var found := _PRIZES.read(part)
		if found.has("wrong"):
			return "%s\nNo code was made." % found["wrong"]
		(code["prizes"] as Array).append(found["prize"])
	var many_prizes := (code["prizes"] as Array).size()
	if many_prizes < 1 or many_prizes > _MOST_PRIZES:
		return "A code needs 1 to %d prizes. No code was made." % _MOST_PRIZES
	_codes[key] = code
	if not _save():
		_codes.erase(key)
		return "The code could not be saved. No code was made."
	print("New code. %s" % _line(code))
	var answer := "Made! %s" % _line(code)
	for prize: Dictionary in code["prizes"]:
		var cut := String((prize.get("item", {}) as Dictionary).get("gender", ""))
		if cut != "" and not prize.has("twin"):
			answer += "\nOnly %s Toons can wear the %s. The others get jellybeans for it." % ["boy" if cut == "m" else "girl", _PRIZES.words(prize)]
	return answer


func _random() -> String:
	var crypto := Crypto.new()
	while true:
		var bytes := crypto.generate_random_bytes(8)
		var said := "TOON-"
		for at: int in 8:
			said += _LETTERS[bytes[at] % _LETTERS.length()]
			if at == 3:
				said += "-"
		if not _codes.has(plain(said)):
			return said
	return ""
