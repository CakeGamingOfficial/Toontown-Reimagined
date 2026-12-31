extends Node

## The game is split into phase files that sit beside the exe, the way the
## original game was, so an update only has to download the areas that changed.
## Godot opens Toontown.pck on its own. A list inside it names the phase files
## that belong with it, and this opens them before any toon or cog asks for
## something. The editor still reads everything from the project folder.
##
## After a small update the last one in the list is update_<release>.pck. It holds
## what changed since that release and lies over the others. Each line has the
## file's name and its size, so files from two different versions never get mixed.

const _LIST := "res://phases.txt"
## The phase files replaced these two. An old copy is about 2.6 GB of nothing.
const _OLD: Array[String] = ["Toontown-clips.pck", "Toontown-anims.pck"]

var _mixed := ""

func _init() -> void:
	if OS.has_feature("editor"):
		return
	var dir := OS.get_executable_path().get_base_dir()
	if not FileAccess.file_exists(_LIST):
		push_error("This Toontown.pck was not built with \"Build release.bat\", so its phase files are unknown.")
		return
	var all_open := true
	for line in FileAccess.get_file_as_string(_LIST).split("\n", false):
		var bits := line.strip_edges().split(" ")
		var path := dir.path_join(bits[0])
		if not FileAccess.file_exists(path):
			push_error("Missing %s beside the game." % path.get_file())
			_mixed = path.get_file()
			all_open = false
		elif bits.size() > 1 and _size_of(path) != int(bits[1]):
			push_error("%s is from another version of the game." % path.get_file())
			_mixed = path.get_file()
			all_open = false
		elif not ProjectSettings.load_resource_pack(path):
			push_error("Could not open %s." % path.get_file())
			all_open = false
	if not all_open:
		return
	for old in _OLD:
		if FileAccess.file_exists(dir.path_join(old)):
			DirAccess.remove_absolute(dir.path_join(old))


func _ready() -> void:
	if _mixed == "":
		return
	if DisplayServer.get_name() != "headless":
		OS.alert("Some of the game's files don't belong together (%s).\n\nOpen the Toontown Launcher and press Repair Game." % _mixed, "Toontown Reimagined")
	get_tree().quit(1)


func _size_of(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_length() if file != null else 0
