extends Node

## Puts the server's bug reports on a private GitHub page, as issues, one at a time. The page
## and its key are in ~/.config/toontown/reports.json, which "tt reports setup" writes. The key
## is only ever there: not in the game, the saves, the backups or the log.

const _BOX := "res://scenes/bugs/bug_box.gd"
const _API := "https://api.github.com"
const _AGENT := "toontown-bug-reports"
const _LOOK_EVERY := 60.0
const _SOONEST := 3.0
const _LONGEST_WAIT := 3600.0
const _TITLE := 70

var _ask := HTTPRequest.new()
var _left := 5.0
var _wait := _LOOK_EVERY
var _busy := false
var _trouble := ""


func _ready() -> void:
	name = "BugPoster"
	_ask.timeout = 40.0
	# The key must not follow a page that sends us somewhere else.
	_ask.max_redirects = 0
	add_child(_ask)


## A new report came in.
func hurry(now := false) -> void:
	if _trouble == "" or now:
		_left = minf(_left, _SOONEST)


func status() -> String:
	var setup := _setup()
	if setup.is_empty():
		return "GitHub is not set up. Run: tt reports setup"
	return "They go to https://github.com/%s/issues%s" % [setup["repo"], "" if _trouble == "" else "\nThe last try did not work: %s" % _trouble]


func _process(delta: float) -> void:
	if _busy:
		return
	_left -= delta
	if _left <= 0.0:
		_run()


func _run() -> void:
	_busy = true
	var fine := await _post_all()
	_busy = false
	_wait = _LOOK_EVERY if fine else minf(_wait * 2.0, _LONGEST_WAIT)
	_left = _wait


func _post_all() -> bool:
	var setup := _setup()
	if setup.is_empty():
		_trouble = ""
		return true
	var box := load(_BOX) as GDScript
	for id: String in box.call("all_ids"):
		var report: Dictionary = box.call("read", id)
		if report.is_empty() or int(report.get("posted", 0)) != 0:
			continue
		var trouble := await _post(id, report, setup)
		if trouble != "":
			if trouble != _trouble:
				print("A bug report could not go to GitHub: %s" % trouble)
			_trouble = trouble
			return false
		_trouble = ""
		await get_tree().create_timer(1.5).timeout
	_trouble = ""
	return true


## Puts one report up. Gives back what went wrong, or nothing.
func _post(id: String, report: Dictionary, setup: Dictionary) -> String:
	var box := load(_BOX) as GDScript
	var picture := String(box.get_script_constant_map()["FOLDER"]) + id + ".jpg"
	var link := ""
	if bool(report.get("picture", false)) and FileAccess.file_exists(picture):
		var day := Time.get_date_string_from_unix_time(int(report.get("at", 0))).left(7)
		var put_at := "pictures/%s/%s.jpg" % [day, id]
		var answer := await _call(setup, HTTPClient.METHOD_PUT, "/contents/" + put_at, {"message": "Picture for a bug report", "content": Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(picture))})
		var page := String(((answer["body"] as Dictionary).get("content", {}) as Dictionary).get("html_url", "")) if (answer["body"] as Dictionary).get("content") is Dictionary else ""
		if int(answer["code"]) == 422:
			# It went up in an earlier try that broke off after this.
			page = "https://github.com/%s/blob/HEAD/%s" % [setup["repo"], put_at]
		elif int(answer["code"]) != 201 and int(answer["code"]) != 200:
			return String(answer["trouble"])
		link = page + "?raw=true"
	var made := await _call(setup, HTTPClient.METHOD_POST, "/issues", {"title": _title_of(report), "body": _body_of(id, report, link)})
	if int(made["code"]) != 201:
		return String(made["trouble"])
	report["posted"] = int((made["body"] as Dictionary).get("number", -1))
	if not bool(box.call("put", id, report)):
		return "the server's disk could not be written to"
	print("Bug report %s is on GitHub." % id)
	return ""


## No @ in a title, or GitHub could ping a stranger with that name.
static func _title_of(report: Dictionary) -> String:
	var words := String(report.get("words", "")).replace("\n", " ").replace("@", "").strip_edges()
	return words.left(_TITLE) + ("..." if words.length() > _TITLE else "")


static func _body_of(id: String, report: Dictionary, picture: String) -> String:
	var info: Dictionary = report.get("info", {})
	var facts: PackedStringArray = []
	for fact: String in info:
		if fact != "Errors":
			facts.append("%s: %s" % [fact, String(info[fact]).replace("\n", " ")])
	var parts: PackedStringArray = ["**What the player wrote**", _plain(String(report.get("words", "")))]
	if picture != "":
		parts.append("![The player's screen](%s)" % picture)
	parts.append_array(["**Details**", _plain("\n".join(facts))])
	if String(info.get("Errors", "")).strip_edges() != "":
		parts.append_array(["**Last errors in the game**", _plain(String(info["Errors"]))])
	parts.append("Report %s. Everything in the boxes came from a player's game." % id)
	return "\n\n".join(parts)


## Inside a box of plain text, so nothing a player writes can link, ping or draw on the page.
static func _plain(words: String) -> String:
	var lines: PackedStringArray = []
	for line: String in words.replace("\r", "").split("\n"):
		lines.append("    " + line)
	return "\n".join(lines)


func _call(setup: Dictionary, method: HTTPClient.Method, path: String, body: Dictionary) -> Dictionary:
	var headers: PackedStringArray = [
		"Authorization: Bearer " + String(setup["key"]), "Accept: application/vnd.github+json",
		"X-GitHub-Api-Version: 2022-11-28", "User-Agent: " + _AGENT, "Content-Type: application/json",
	]
	var failed := {"code": 0, "body": {}, "trouble": "could not reach GitHub"}
	if _ask.request("%s/repos/%s%s" % [setup["api"], setup["repo"], path], headers, method, JSON.stringify(body)) != OK:
		return failed
	var answer: Array = await _ask.request_completed
	if int(answer[0]) != HTTPRequest.RESULT_SUCCESS:
		return failed
	var code := int(answer[1])
	var said: Variant = JSON.parse_string((answer[3] as PackedByteArray).get_string_from_utf8())
	var trouble := "GitHub answered %d" % code
	match code:
		401:
			trouble = "GitHub did not accept the key. It may have run out. Run: tt reports setup"
		403, 404:
			trouble = "the key may not write to that page, or the page is not there. Run: tt reports setup"
	return {"code": code, "body": said if said is Dictionary else {}, "trouble": trouble}


static func _setup() -> Dictionary:
	var path := OS.get_environment("TT_REPORTS_FILE")
	if path == "":
		if OS.get_environment("HOME") == "":
			return {}
		path = OS.get_environment("HOME").path_join(".config/toontown/reports.json")
	if not FileAccess.file_exists(path):
		return {}
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (found is Dictionary):
		return {}
	var setup: Dictionary = found
	if String(setup.get("repo", "")).count("/") != 1 or String(setup.get("key", "")) == "":
		return {}
	setup["api"] = String(setup.get("api", _API))
	return setup
