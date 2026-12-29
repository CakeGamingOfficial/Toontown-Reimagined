extends SceneTree

## Splits the exported game into phase files, the way the original game was
## split, so a player only downloads the areas that changed. Run it with
## "Build release.bat" beside the project folder.
##
## --from= is the Toontown.pck that Godot exported and --out= is where the
## finished files go. With --check it reads the finished files back instead,
## and compares every file in them with what went in.
##
## The bat runs this from tools/packer, an empty project. Inside the real one a
## run without a window would start a district server.

## Which phase each part of the game goes in. The numbers follow the original
## game's phase folders. Phase 14 is new, for Funny Farm. The longest matching
## start wins. Anything that nothing here matches stays in Toontown.pck, so a
## new folder is never left out.
const _RULES := {
	"assets/toons/": "3",
	"assets/gui/": "3",
	"assets/audio/": "3.5",
	"assets/interiors/": "3.5",
	"assets/neighborhoods/tutorial_zone/": "3.5",
	"assets/neighborhoods/toontown_central/": "4",
	"assets/chars/": "4",
	"assets/effects/": "4",
	"assets/holidays/": "4",
	"assets/minigames/": "4",
	"assets/props/": "4",
	"assets/audio/battle/": "5",
	"assets/battle/": "5",
	"assets/cogs/": "5",
	"assets/streets/": "5",
	"assets/catalog/": "5.5",
	"assets/estate/": "5.5",
	"assets/interiors/estate/": "5.5",
	"assets/neighborhoods/toon_estate/": "5.5",
	"assets/pets/": "5.5",
	"assets/minigolf/": "6",
	"assets/neighborhoods/acorn_acres/": "6",
	"assets/neighborhoods/acorn_playground/": "6",
	"assets/neighborhoods/chip_n_dales_minigolf/": "6",
	"assets/neighborhoods/donalds_dock/": "6",
	"assets/neighborhoods/goofy_speedway/": "6",
	"assets/neighborhoods/minnies_melodyland/": "6",
	"assets/racing/": "6",
	"assets/buildings/": "7",
	"assets/neighborhoods/daisy_gardens/": "8",
	"assets/neighborhoods/donalds_dreamland/": "8",
	"assets/neighborhoods/the_burrrgh/": "8",
	"assets/cog_hq/": "9",
	"assets/cogs/bosses/": "9",
	"assets/cog_hq/cashbot": "10",
	"assets/cog_hq/mint": "10",
	"assets/cogs/bosses/cashbot": "10",
	"assets/cogs/bosses/cfo": "10",
	"assets/cog_hq/lawbot": "11",
	"assets/cog_hq/offices/": "11",
	"assets/cogs/bosses/lawbot": "11",
	"assets/cog_hq/banquet": "12",
	"assets/cog_hq/bossbot": "12",
	"assets/cog_hq/courses/": "12",
	"assets/cogs/bosses/bossbot": "12",
	"assets/cogs/bosses/ceo": "12",
	"assets/neighborhoods/party_grounds/": "13",
	"assets/parties/": "13",
	"assets/neighborhoods/funny_farm/": "14",
}
const _MAIN := "Toontown.pck"
## The game reads this from Toontown.pck to know which phase files to open.
const _LIST := "phases.txt"
const _MANIFEST := "manifest.json"
## Godot exports these by itself, or the export filter names them. It leaves
## out every other file under assets, such as the animations, so those are
## added here. A new kind of animation can not be forgotten.
const _EXPORTED_EXTS: Array[String] = [
	"import", "uid", "png", "jpg", "jpeg", "webp", "svg", "glb", "gltf",
	"ogg", "mp3", "wav", "ttf", "otf", "fnt", "tscn", "scn", "tres", "res", "gd", "gdshader", "gdshaderinc",
	"json", "txt", "csv", "dat", "dna", "bam", "mf", "md",
]
## GitHub refuses a release file this big.
const _LIMIT := 2147483648
const _WARN := 1950000000

var _root := ""
var _from := ""
var _out := ""


var _tell := false
var _step_at := 0
var _step_told := 0
var _steps := 0


func _init() -> void:
	var check := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="):
			_from = arg.trim_prefix("--from=").replace("\\", "/")
		elif arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=").replace("\\", "/")
		elif arg == "--check":
			check = true
		elif arg == "--progress":
			_tell = true
	var here := (get_script() as Script).resource_path
	_root = ProjectSettings.globalize_path(here).get_base_dir().get_base_dir().replace("\\", "/")
	if _out == "" or (_from == "" and not check):
		printerr("This needs --from= and --out=.")
		quit(1)
		return
	quit(0 if (_check() if check else _build()) else 1)


func _build() -> bool:
	if not FileAccess.file_exists(_root.path_join("project.godot")):
		printerr("Could not find the project at %s." % _root)
		return false
	if not FileAccess.file_exists(_from) or not ProjectSettings.load_resource_pack(_from):
		printerr("Could not open the exported game at %s." % _from)
		return false
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		printerr("Could not make the folder %s." % _out)
		return false
	var exported: Array[String] = []
	_walk("res://", exported)
	if not exported.has("project.binary"):
		printerr("%s is not a finished export." % _from)
		return false
	if exported.has(_LIST):
		printerr("%s was already split. Export the game again first." % _from)
		return false
	# Pack name to a list of [name in the pack, where to read it].
	var packs := {_MAIN: []}
	var owner := _owners(exported)
	for item in exported:
		var pack := String(owner.get(item, _pack_of(item)))
		_put(packs, pack, item, "res://" + item)
	var loose: Array[String] = []
	_walk(_root.path_join("assets"), loose)
	var have := {}
	for item in exported:
		have[item] = true
	var added := 0
	for part in loose:
		var kind := part.get_extension().to_lower()
		var item := "assets/" + part
		if kind == "" or part.get_file().begins_with(".") or _EXPORTED_EXTS.has(kind) or have.has(item):
			continue
		_put(packs, _pack_of(item), item, _root.path_join(item))
		added += 1
	if added == 0:
		printerr("No animation files were found in %s." % _root)
		return false
	var names: Array[String] = []
	for pack: String in packs:
		if pack != _MAIN:
			names.append(pack)
	names.sort_custom(func(a: String, b: String) -> bool: return a.trim_prefix("phase_").to_float() < b.trim_prefix("phase_").to_float())
	var list := _out.path_join(_LIST)
	var file := FileAccess.open(list, FileAccess.WRITE)
	if file == null:
		printerr("Could not write in %s." % _out)
		return false
	file.store_string("\n".join(names) + "\n")
	file.close()
	_put(packs, _MAIN, _LIST, list)
	var manifest := {}
	names.append(_MAIN)
	for pack in names:
		_steps += (packs[pack] as Array).size() * 2
	for pack in names:
		if not _write(pack, packs[pack] as Array, manifest):
			return false
	DirAccess.remove_absolute(list)
	if manifest.size() != exported.size() + added + 1:
		printerr("Some files were lost: %d went in, %d came out." % [exported.size() + added + 1, manifest.size()])
		return false
	file = FileAccess.open(_out.path_join(_MANIFEST), FileAccess.WRITE)
	if file == null:
		printerr("Could not write in %s." % _out)
		return false
	file.store_string(JSON.stringify({"packs": names, "files": manifest}))
	file.close()
	return true


func _check() -> bool:
	print("Checking every file ...")
	var at := _out.path_join(_MANIFEST)
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(at))
	if not plan is Dictionary:
		printerr("Could not read %s." % at)
		return false
	for pack: String in (plan as Dictionary)["packs"]:
		if not ProjectSettings.load_resource_pack(_out.path_join(pack)):
			printerr("Could not open %s." % pack)
			return false
	var files := (plan as Dictionary)["files"] as Dictionary
	var found: Array[String] = []
	_walk("res://", found)
	if found.size() != files.size():
		printerr("Expected %d files and found %d." % [files.size(), found.size()])
		return false
	_steps = found.size()
	for item in found:
		_step(1)
		if String(files.get(item, "")) != FileAccess.get_md5("res://" + item):
			printerr("%s did not come out the same." % item)
			return false
	DirAccess.remove_absolute(at)
	print("  All %d files are there, each in one place." % found.size())
	return true


## With --progress the release builder app is reading along. It gets a line like
## "@ 1200 58000" now and then, and "@write files bytes name" before a pack is
## written, so it can watch that file grow.
func _step(count: int) -> void:
	_step_at += count
	if _tell and (_step_at - _step_told >= 100 or _step_at >= _steps):
		_step_told = _step_at
		print("@ %d %d" % [_step_at, _steps])


func _pack_of(item: String) -> String:
	var best := ""
	for start: String in _RULES:
		if item.begins_with(start) and start.length() > best.length():
			best = start
	return _MAIN if best == "" else "phase_%s.pck" % String(_RULES[best])


## Godot keeps a picture or model under .godot with a scrambled name. The
## .import or .remap file next to the original says which one is whose.
func _owners(exported: Array[String]) -> Dictionary:
	var owner := {}
	for item in exported:
		var kind := item.get_extension()
		if kind != "import" and kind != "remap":
			continue
		for line in FileAccess.get_file_as_string("res://" + item).split("\n"):
			if line.begins_with("path") and line.contains("\"res://"):
				owner[line.get_slice("\"", 1).trim_prefix("res://")] = _pack_of(item)
	return owner


func _put(packs: Dictionary, pack: String, item: String, source: String) -> void:
	if not packs.has(pack):
		packs[pack] = []
	(packs[pack] as Array).append([item, source])


## The files go in by name, so a pack with nothing new in it comes out exactly
## the same as last time and nobody has to download it again.
func _write(pack: String, files: Array, manifest: Dictionary) -> bool:
	var path := _out.path_join(pack)
	files.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]) < String(b[0]))
	var packer := PCKPacker.new()
	if packer.pck_start(path) != OK:
		printerr("Could not start %s." % path)
		return false
	var bytes := 0
	for entry: Array in files:
		var item := String(entry[0])
		var source := String(entry[1])
		var sum := FileAccess.get_md5(source)
		if manifest.has(item) or sum == "" or packer.add_file("res://" + item, source) != OK:
			printerr("Could not add %s." % item)
			return false
		manifest[item] = sum
		if _tell:
			var opened := FileAccess.open(source, FileAccess.READ)
			bytes += opened.get_length() if opened != null else 0
		_step(1)
	if _tell:
		print("@write %d %d %s" % [files.size(), bytes, pack])
	if packer.flush() != OK:
		printerr("Could not finish %s." % path)
		return false
	var done := FileAccess.open(path, FileAccess.READ)
	if done == null:
		printerr("Could not read %s." % path)
		return false
	var size := done.get_length()
	done.close()
	_step(files.size())
	print("  %-15s %6d files %8.1f MB" % [pack, files.size(), float(size) / 1000000.0])
	if size >= _LIMIT:
		printerr("%s is too big for GitHub. The limit is 2147 MB." % pack)
		return false
	if size >= _WARN:
		print("  NOTE: %s is getting close to GitHub's limit of 2147 MB." % pack)
	return true


## Every file under a folder, named from that folder.
func _walk(top: String, into: Array[String]) -> void:
	var todo: Array[String] = [""]
	while not todo.is_empty():
		var at := String(todo.pop_back())
		var dir := DirAccess.open(top.path_join(at) if at != "" else top)
		if dir == null:
			continue
		dir.include_hidden = true
		for name in dir.get_files():
			into.append(at.path_join(name) if at != "" else name)
		for name in dir.get_directories():
			todo.append(at.path_join(name) if at != "" else name)
