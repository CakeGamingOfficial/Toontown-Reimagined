extends RefCounted

## This game's side of bug reports. bug_form.gd makes one, it waits on the disk here until the
## district has all of it, and then it is gone. A report made while playing alone goes the next
## time this player is online. bug_box.gd keeps them on the server.

const _TITLES := preload("res://scenes/places/zone_title.gd")
const _FOLDER := "user://bug_reports_waiting/"
const _MOST_WAITING := 5
const MOST_LETTERS := 1500
const _PICTURE_WIDE := 1100
const _PICTURE_MOST := 300000
## Small pieces, so a picture never holds up the rest of the game's messages.
const _PIECE := 16000
const _PATIENCE := 20000
## The first look waits until the Toon has settled in.
const _LOOK_EVERY := 8.0
const _LOG_LINES := 40
const _LOG_TAIL := 60000

static var _left := _LOOK_EVERY
static var _id := ""
static var _bytes := PackedByteArray()
static var _heard := 0
## Reports the district would not take for now. They are tried again in another session.
static var _later: Array[String] = []


## Keeps a report. True when it could be saved.
static func add(words: String, info: Dictionary, picture: Image) -> bool:
	DirAccess.make_dir_recursive_absolute(_FOLDER)
	var old := _waiting()
	while old.size() >= _MOST_WAITING:
		_drop(old.pop_front())
	# The time comes first, so the oldest one goes first.
	var id := "%08x%016x" % [int(Time.get_unix_time_from_system()), (randi() << 31) ^ randi()]
	if picture != null:
		var shot := picture.duplicate() as Image
		shot.convert(Image.FORMAT_RGB8)
		if shot.get_width() > _PICTURE_WIDE:
			shot.resize(_PICTURE_WIDE, int(shot.get_height() * float(_PICTURE_WIDE) / shot.get_width()), Image.INTERPOLATE_LANCZOS)
		var bytes := shot.save_jpg_to_buffer(0.8)
		if bytes.size() > _PICTURE_MOST:
			bytes = shot.save_jpg_to_buffer(0.45)
		if bytes.size() <= _PICTURE_MOST:
			var file := FileAccess.open(_FOLDER + id + ".jpg", FileAccess.WRITE)
			if file != null:
				file.store_buffer(bytes)
				file.close()
	var note := FileAccess.open(_FOLDER + id + ".json", FileAccess.WRITE)
	if note == null:
		return false
	note.store_string(JSON.stringify({"words": words.strip_edges().left(MOST_LETTERS), "info": info}))
	note.close()
	_left = 0.0
	return true


## toon_social.gd calls this every frame.
static func tick(delta: float) -> void:
	# A friend's game that hosts a district has nowhere to keep them.
	if not ToonNet.networked() or ToonNet.is_authority():
		_id = ""
		return
	if _id != "":
		if Time.get_ticks_msec() - _heard > _PATIENCE:
			# An older server does not know about reports.
			_later.append(_id)
			_id = ""
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = _LOOK_EVERY
	for id: String in _waiting():
		if not _later.has(id):
			_start(id)
			return


static func _start(id: String) -> void:
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FOLDER + id + ".json"))
	if not (found is Dictionary):
		_drop(id)
		return
	var picture := _FOLDER + id + ".jpg"
	_id = id
	_bytes = FileAccess.get_file_as_bytes(picture) if FileAccess.file_exists(picture) else PackedByteArray()
	_heard = Time.get_ticks_msec()
	_send({"do": "start", "id": id, "words": (found as Dictionary).get("words", ""), "info": (found as Dictionary).get("info", {}), "bytes": _bytes.size()})


static func _send(msg: Dictionary) -> void:
	var social := ToonSocial.live()
	if social != null:
		msg["kind"] = "bug"
		social._send(msg)


## An answer from the district. Gives back a line for the player, or nothing.
static func receive(msg: Dictionary) -> String:
	var id := String(msg.get("id", ""))
	if id == "" or id != _id:
		return ""
	_heard = Time.get_ticks_msec()
	match String(msg.get("do", "")):
		"more":
			var at := clampi(int(msg.get("at", 0)), 0, _bytes.size())
			_send({"do": "part", "id": id, "at": at, "data": _bytes.slice(at, at + _PIECE)})
			return ""
		"got":
			_drop(id)
			_id = ""
			return "Your bug report was sent. Thank you!"
		"later":
			_later.append(id)
			_id = ""
			return String(msg.get("text", ""))
		"no":
			_drop(id)
			_id = ""
	return ""


static func _waiting() -> Array[String]:
	var ids: Array[String] = []
	if not DirAccess.dir_exists_absolute(_FOLDER):
		return ids
	for file: String in DirAccess.get_files_at(_FOLDER):
		if file.ends_with(".json"):
			ids.append(file.get_basename())
	ids.sort()
	return ids


static func _drop(id: String) -> void:
	for ending: String in [".json", ".jpg"]:
		if FileAccess.file_exists(_FOLDER + id + ending):
			DirAccess.remove_absolute(_FOLDER + id + ending)


# ---- What goes along with the words ----

static func gather(tree: SceneTree) -> Dictionary:
	var scene := tree.current_scene
	var path := scene.scene_file_path if scene != null else ""
	var info := {
		"Toon": "%s (%d)" % [ToonRoster.selected_style().display_name(), ToonRoster.avatar_id()],
		"Place": "%s [%s]" % [String(_TITLES.caption(path).get("text", "Unknown")).replace("\n", ", "), path.trim_prefix("res://scenes/")],
		"District": ToonNet.district_name() if ToonNet.networked() else "Playing alone",
		"Ping": "%d ms" % ToonNet.ping_ms() if ToonNet.networked() else "-",
		"Speed": "%d FPS" % int(Engine.get_frames_per_second()),
		"Game files": _stamp(),
		"Computer": "%s, %s, %s" % [OS.get_name(), OS.get_processor_name().strip_edges(), RenderingServer.get_video_adapter_name()],
		"Window": "%d x %d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"Playing for": "%d minutes" % int(Time.get_ticks_msec() / 60000.0),
		"When": Time.get_datetime_string_from_system(true, true) + " UTC",
	}
	var player := scene.get_node_or_null("Player") as Node3D if scene != null else null
	if player != null:
		info["Standing at"] = "%.1f, %.1f, %.1f facing %d" % [player.global_position.x, player.global_position.y, player.global_position.z, int(player.global_rotation_degrees.y)]
	var tasks := ToonTasks.live()
	if tasks != null:
		info["ToonTasks"] = ", ".join(Array(tasks.active_ids()).map(func(id: int) -> String: return str(id)))
	var bag := ToonLoadout.in_play()
	if bag != null:
		info["Laff"] = "%d of %d" % [bag.hp, bag.max_hp]
	info["Errors"] = _errors()
	return info


## When the newest game file was made, which tells one release from another.
static func _stamp() -> String:
	if OS.has_feature("editor"):
		return "the editor"
	var newest := FileAccess.get_modified_time(OS.get_executable_path())
	var folder := OS.get_executable_path().get_base_dir()
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == "pck":
			newest = maxi(newest, FileAccess.get_modified_time(folder.path_join(file)))
	return Time.get_datetime_string_from_unix_time(newest, true) + " UTC"


## The last errors the game wrote down. Nothing else from its log is sent.
static func _errors() -> String:
	var path := String(ProjectSettings.get_setting("debug/file_logging/log_path", "user://logs/godot.log"))
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	file.seek(maxi(0, file.get_length() - _LOG_TAIL))
	var kept: PackedStringArray = []
	var within := false
	for line: String in file.get_buffer(_LOG_TAIL).get_string_from_utf8().split("\n"):
		var starts := line.begins_with("ERROR") or line.begins_with("SCRIPT ERROR") or line.begins_with("USER ERROR") or line.begins_with("WARNING")
		within = starts or (within and line.begins_with("   "))
		if within:
			kept.append(line.strip_edges(false).left(300))
	return hide_names("\n".join(kept.slice(maxi(0, kept.size() - _LOG_LINES))))


## Takes out the name of the computer's owner and anyone's home address.
static func hide_names(text: String) -> String:
	var folders := RegEx.create_from_string("(?i)([/\\\\](?:Users|home)[/\\\\])[^/\\\\\\s\"']+")
	var clean := folders.sub(text, "$1player", true)
	clean = RegEx.create_from_string("\\b\\d{1,3}(?:\\.\\d{1,3}){3}\\b").sub(clean, "(address)", true)
	for word: String in ["USERNAME", "USER", "COMPUTERNAME"]:
		var name := OS.get_environment(word)
		if name.length() >= 3:
			clean = clean.replacen(name, "player")
	return clean
