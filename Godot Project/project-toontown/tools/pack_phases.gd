extends SceneTree

## Splits the exported game into phase files, the way the original game was
## split, so a player only downloads the areas that changed. Run it with
## "Build release.bat" beside the project folder.
##
## --from= is the Toontown.pck that Godot exported and --out= is where the
## finished files go. With --check it reads the finished files back instead,
## and compares every file in them with what went in.
##
## --base= makes a small update instead. It names a list of what is in the last
## full release, written by the release builder. Only two files come out:
## Toontown.pck, and update_<that release>.pck with everything that is new or
## different in the phase files. The game opens that one last, over the others.
##
## The bat runs this from tools/packer, an empty project. Inside the real one a
## run without a window would start a district server.

## Which phase each part of the game goes in. The numbers follow the original
## game's phase folders. Phase 14 is new, for Funny Farm. The longest matching
## start wins. A new folder of art goes in 3.5 until it gets a line of its own.
## Everything else, such as the scripts, stays in Toontown.pck. Every small update
## carries that one whole, so keep it small.
const _RULES := {
	"assets/": "3.5",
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
const _UPDATE := "update_%s.pck"
## Godot exports these by itself, or the export filter names them. It leaves
## out every other file under assets, such as the animations, so those are
## added here. A new kind of animation can not be forgotten.
const _EXPORTED_EXTS: Array[String] = [
	"import", "uid", "png", "jpg", "jpeg", "webp", "svg", "glb", "gltf",
	"ogg", "mp3", "wav", "ttf", "otf", "fnt", "tscn", "scn", "tres", "res", "gd", "gdshader", "gdshaderinc",
	"json", "txt", "csv", "dat", "dna", "bam", "mf", "md",
]
## These kinds of animation are squeezed to about a fifth of their size, because
## the game reads them through scenes/boot/packed_file.gd. This is how each kind
## starts. Anything else goes in as it is.
const _SQUEEZED: Array[String] = ["TWALK3", "IPROP2", "FISH200"]
## The doodles' file is read that way too, but has no name at its start.
const _SQUEEZED_FILES: Array[String] = ["assets/pets/doodle_clips.bin"]
const _OPENER := "scenes/boot/packed_file.gd"
const _TEMP := "squeezed"
## GitHub refuses a release file this big.
const _LIMIT := 2147483648
const _WARN := 1950000000

var _root := ""
var _from := ""
var _out := ""
var _base := ""

## The script that squeezes animations and opens them again.
var _opener: GDScript
## Squeezed files, as name to the fingerprint of the file before.
var _before := {}
var _gone: Array[String] = []
var _jobs: Array = []
var _saved := 0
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
		elif arg.begins_with("--base="):
			_base = arg.trim_prefix("--base=").replace("\\", "/")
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
	_opener = load(_root.path_join(_OPENER)) as GDScript
	if _opener == null:
		printerr("Could not read %s." % _OPENER)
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
	if not _squeeze_all(packs):
		return false
	if _base != "":
		return _build_small(packs)
	var names: Array[String] = []
	for pack: String in packs:
		if pack != _MAIN:
			names.append(pack)
	names.sort_custom(func(a: String, b: String) -> bool: return a.trim_prefix("phase_").to_float() < b.trim_prefix("phase_").to_float())
	var manifest := {}
	names.append(_MAIN)
	for pack in names:
		_steps += (packs[pack] as Array).size() * 2
	var lines: Array[String] = []
	for pack in names:
		if pack == _MAIN and not _list(packs, lines):
			return false
		if not _write(pack, packs[pack] as Array, manifest):
			return false
		lines.append("%s %d" % [pack, _size_of(_out.path_join(pack))])
	_sweep()
	print("  Files that are the same share one copy, which saved %.1f MB." % (float(_saved) / 1000000.0))
	if manifest.size() != exported.size() + added + 1:
		printerr("Some files were lost: %d went in, %d came out." % [exported.size() + added + 1, manifest.size()])
		return false
	return _save_plan(names, manifest)


## The last full release's phase files stay as they are on the player's computer.
## This works out what has to lie on top of them for the game to come out right.
func _build_small(packs: Dictionary) -> bool:
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(_base))
	if not plan is Dictionary or not (plan as Dictionary).has_all(["tag", "packs"]):
		printerr("Could not read %s." % _base)
		return false
	var tag := String((plan as Dictionary)["tag"])
	var update := _UPDATE % tag
	# What the old phase files give the game, as name to fingerprint.
	var old := {}
	var lines: Array[String] = []
	var phases := (plan as Dictionary)["packs"] as Dictionary
	for pack: String in phases:
		var row := phases[pack] as Dictionary
		lines.append("%s %d" % [pack, int(row["size"])])
		old.merge(row["files"] as Dictionary, true)
	if old.is_empty():
		printerr("%s has no phase files in it." % tag)
		return false
	print("Finding what changed since %s ..." % tag)
	var fresh := {_MAIN: [], update: []}
	var whole := {}
	for pack: String in packs:
		for entry: Array in packs[pack]:
			var item := String(entry[0])
			var sum := FileAccess.get_md5(String(entry[1]))
			whole[item] = sum
			# An old phase file would lie over a file in Toontown.pck too.
			if pack == _MAIN and not old.has(item):
				(fresh[_MAIN] as Array).append(entry)
			elif String(old.get(item, "")) != sum:
				(fresh[update] as Array).append(entry)
	_gone.clear()
	for item: String in old:
		if not whole.has(item):
			_gone.append(item)
	var manifest := {}
	_steps = ((fresh[update] as Array).size() + (fresh[_MAIN] as Array).size()) * 2
	if not _write(update, fresh[update] as Array, manifest, _gone):
		return false
	lines.append("%s %d" % [update, _size_of(_out.path_join(update))])
	if not _list(fresh, lines) or not _write(_MAIN, fresh[_MAIN] as Array, manifest):
		return false
	_sweep()
	# Lay the pieces over each other and see that the whole game comes out.
	var got := old.duplicate()
	for item in _gone:
		got.erase(item)
	got.merge(manifest, true)
	got.erase(_LIST)
	if got.hash() != whole.hash() and not got.recursive_equal(whole, 2):
		printerr("The small update does not add up to the whole game.")
		return false
	print("  %d files are new or different, and %d are gone." % [(fresh[update] as Array).size(), _gone.size()])
	return _save_plan([_MAIN, update], manifest)


## The list the game reads from Toontown.pck: each phase file and how big it is.
func _list(packs: Dictionary, lines: Array[String]) -> bool:
	var file := FileAccess.open(_out.path_join(_LIST), FileAccess.WRITE)
	if file == null or not file.store_string("\n".join(lines) + "\n"):
		printerr("Could not write in %s." % _out)
		return false
	file.close()
	_put(packs, _MAIN, _LIST, _out.path_join(_LIST))
	return true


func _save_plan(names: Array[String], manifest: Dictionary) -> bool:
	var squeezed := {}
	for item: String in _before:
		if manifest.has(item):
			squeezed[item] = _before[item]
	var file := FileAccess.open(_out.path_join(_MANIFEST), FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify({"packs": names, "files": manifest, "squeezed": squeezed})):
		printerr("Could not write in %s." % _out)
		return false
	file.close()
	return true


## Throws out the working files.
func _sweep() -> void:
	DirAccess.remove_absolute(_out.path_join(_LIST))
	for job: Array in _jobs:
		DirAccess.remove_absolute(String(job[1]))
	DirAccess.remove_absolute(_out.path_join(_TEMP))


func _size_of(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_length() if file != null else 0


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
	var squeezed := (plan as Dictionary)["squeezed"] as Dictionary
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
		if squeezed.has(item) and String(squeezed[item]) != _sum_of(_opener.call("bytes_of", "res://" + item) as PackedByteArray):
			printerr("%s did not open up the same." % item)
			return false
	DirAccess.remove_absolute(at)
	print("  All %d files are there, each in one place." % found.size())
	return true


## Squeezes the animations into a folder of their own, a few at a time, and
## points the packs at those.
func _squeeze_all(packs: Dictionary) -> bool:
	print("Squeezing the animations ...")
	var folder := _out.path_join(_TEMP)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		printerr("Could not make the folder %s." % folder)
		return false
	var entries: Array = []
	for pack: String in packs:
		for entry: Array in packs[pack]:
			if _can_squeeze(String(entry[0]), String(entry[1])):
				_jobs.append([String(entry[1]), folder.path_join(str(_jobs.size())), "", 0, 0])
				entries.append(entry)
	if _jobs.is_empty():
		return true
	var group := WorkerThreadPool.add_group_task(_squeeze_one, _jobs.size(), maxi(OS.get_processor_count() - 2, 1))
	WorkerThreadPool.wait_for_group_task_completion(group)
	var was := 0
	var now := 0
	for index in _jobs.size():
		var job: Array = _jobs[index]
		if String(job[2]) == "":
			printerr("Could not squeeze %s." % String(job[0]))
			return false
		var entry: Array = entries[index]
		entry[1] = job[1]
		_before[entry[0]] = job[2]
		was += int(job[3])
		now += int(job[4])
	print("  %d animations went from %.1f MB to %.1f MB." % [_jobs.size(), float(was) / 1000000.0, float(now) / 1000000.0])
	return true


func _can_squeeze(item: String, source: String) -> bool:
	if source.begins_with("res://"):
		return _SQUEEZED_FILES.has(item)
	var file := FileAccess.open(source, FileAccess.READ)
	if file == null:
		return false
	var start := file.get_buffer(7)
	# "squeeze_anims.gd" already did this one in the project.
	if start.slice(0, 4) == "TTSQ".to_ascii_buffer():
		return false
	if _SQUEEZED_FILES.has(item):
		return true
	for kind in _SQUEEZED:
		if start.slice(0, kind.length()) == kind.to_ascii_buffer():
			return true
	return false


## This runs on several threads at once. Each one only touches its own job.
func _squeeze_one(index: int) -> void:
	var job: Array = _jobs[index]
	var bytes := FileAccess.get_file_as_bytes(String(job[0]))
	if bytes.is_empty():
		return
	var small := _opener.call("squeeze", bytes) as PackedByteArray
	var file := FileAccess.open(String(job[1]), FileAccess.WRITE)
	if file == null or not file.store_buffer(small):
		return
	file.close()
	job[3] = bytes.size()
	job[4] = small.size()
	job[2] = _sum_of(bytes)


func _sum_of(bytes: PackedByteArray) -> String:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_MD5)
	if not bytes.is_empty():
		sum.update(bytes)
	return sum.finish().hex_encode()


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
## `gone` has files from the packs under this one that the game should not see any more.
func _write(pack: String, files: Array, manifest: Dictionary, gone: Array[String] = []) -> bool:
	var path := _out.path_join(pack)
	files.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]) < String(b[0]))
	var packer := PCKPacker.new()
	if packer.pck_start(path) != OK:
		printerr("Could not start %s." % path)
		return false
	var bytes := 0
	# A file that is the same as one before it only needs its name put in.
	var first := {}
	var twins: Array = []
	for entry: Array in files:
		var item := String(entry[0])
		var source := String(entry[1])
		var sum := FileAccess.get_md5(source)
		if manifest.has(item) or sum == "":
			printerr("Could not add %s." % item)
			return false
		manifest[item] = sum
		if first.has(sum):
			twins.append([item, first[sum]])
			_step(1)
			continue
		first[sum] = item
		if packer.add_file("res://" + item, source) != OK:
			printerr("Could not add %s." % item)
			return false
		if _tell:
			var opened := FileAccess.open(source, FileAccess.READ)
			bytes += opened.get_length() if opened != null else 0
		_step(1)
	for item in gone:
		if packer.add_file_removal("res://" + item) != OK:
			printerr("Could not take out %s." % item)
			return false
	if _tell:
		print("@write %d %d %s" % [files.size(), bytes, pack])
	if packer.flush() != OK:
		printerr("Could not finish %s." % path)
		return false
	packer = null
	if not twins.is_empty() and not _add_twins(path, twins):
		printerr("Could not add the shared files to %s." % path)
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


## A pack ends with a list of names, each with where its file sits in the pack.
## This adds names that point at a file already there. twins has pairs of the
## new name and the name of the file it is the same as.
func _add_twins(path: String, twins: Array) -> bool:
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null or file.get_buffer(4).get_string_from_ascii() != "GDPC":
		return false
	# Newer packs may be laid out differently, so this stops at ones it does not know.
	var version := file.get_32()
	if version != 3 and version != 4:
		printerr("Godot's pack files changed (version %d). _add_twins needs an update." % version)
		return false
	file.seek(32)
	var list_at := file.get_64()
	file.seek(list_at)
	var count := file.get_32()
	var spots := {}
	for _index in count:
		var name := file.get_buffer(file.get_32()).get_string_from_utf8()
		# Where it is, how long it is, its fingerprint and its flags.
		spots[name] = file.get_buffer(36)
	if spots.size() != count or file.get_position() != file.get_length():
		return false
	for twin: Array in twins:
		if not spots.has(twin[1]):
			return false
		var name := String(twin[0]).to_utf8_buffer()
		name.resize(ceili(name.size() / 4.0) * 4)
		file.store_32(name.size())
		file.store_buffer(name)
		file.store_buffer(spots[twin[1]] as PackedByteArray)
		_saved += (spots[twin[1]] as PackedByteArray).decode_u64(8)
	file.seek(list_at)
	file.store_32(count + twins.size())
	return file.get_error() == OK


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
