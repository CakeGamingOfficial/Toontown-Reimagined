extends SceneTree

## Packs the files the game export leaves out of Toontown.pck. GitHub rejects
## a release file at 2 GiB, and the character animations are the part that
## crossed it. Run it with "Build extra packs.bat" beside the project folder.
##
## The bat runs this from tools/packer, an empty project. Inside the real one a
## run without a window would start a district server.

const _OUT := "C:/Users/fukuy/Desktop/Toontown-Reimagined/release"
const _CLIPS := "Toontown-clips.pck"
const _ANIMS := "Toontown-anims.pck"
const _CLIP_EXTS: Array[String] = ["walk", "iprop", "bin"]
## Godot puts these in Toontown.pck by itself, or the export filter names them.
## Every other file under assets goes in the animation pack, so a new kind of
## animation can not be forgotten.
const _MAIN_EXTS: Array[String] = [
	"import", "uid", "png", "jpg", "jpeg", "webp", "svg", "glb", "gltf",
	"ogg", "mp3", "wav", "ttf", "otf", "fnt", "tscn", "scn", "tres", "res", "gd", "gdshader", "gdshaderinc",
	"json", "txt", "csv", "dat", "dna", "bam", "mf", "md",
]
const _LIMIT := 2147483648

var _root := ""


func _init() -> void:
	var out := _OUT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var here := (get_script() as Script).resource_path
	_root = ProjectSettings.globalize_path(here).get_base_dir().get_base_dir().replace("\\", "/")
	quit(0 if _build(out) else 1)


func _build(out: String) -> bool:
	if not FileAccess.file_exists(_root.path_join("project.godot")):
		printerr("Could not find the project at %s." % _root)
		return false
	var made := DirAccess.make_dir_recursive_absolute(out)
	if made != OK:
		printerr("Could not make the folder %s." % out)
		return false
	var clips: Array[String] = []
	var anims: Array[String] = []
	_collect("assets", clips, anims)
	if clips.is_empty() or anims.is_empty():
		printerr("No animation files were found in %s." % _root)
		return false
	return _pack(out.path_join(_CLIPS), clips) and _pack(out.path_join(_ANIMS), anims)


func _pack(path: String, files: Array[String]) -> bool:
	print("Building %s ..." % path.get_file())
	var packer := PCKPacker.new()
	if packer.pck_start(path) != OK:
		printerr("Could not start %s. Close the game if it is open." % path)
		return false
	for item in files:
		if packer.add_file("res://" + item, _root.path_join(item)) != OK:
			printerr("Could not add %s." % item)
			return false
	if packer.flush() != OK:
		printerr("Could not finish %s." % path)
		return false
	var packed := FileAccess.open(path, FileAccess.READ)
	if packed == null:
		printerr("Could not read %s." % path)
		return false
	var size := packed.get_length()
	packed.close()
	print("  %d files, %.2f GB" % [files.size(), float(size) / 1000000000.0])
	if size >= _LIMIT:
		printerr("%s is too big for a GitHub release. The limit is 2.14 GB." % path.get_file())
		return false
	return true


func _collect(folder: String, clips: Array[String], anims: Array[String]) -> void:
	var dir := DirAccess.open(_root.path_join(folder))
	if dir == null:
		return
	for file_name in dir.get_files():
		var kind := file_name.get_extension().to_lower()
		if file_name.begins_with(".") or kind == "":
			continue
		if _CLIP_EXTS.has(kind):
			clips.append(folder.path_join(file_name))
		elif not _MAIN_EXTS.has(kind):
			anims.append(folder.path_join(file_name))
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			_collect(folder.path_join(sub), clips, anims)
