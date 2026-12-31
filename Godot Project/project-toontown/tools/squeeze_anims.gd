extends SceneTree

## Squeezes the animation files in the project itself, the way "pack_phases.gd"
## does for a release. The game opens them through scenes/boot/packed_file.gd,
## so they work the same. Run it after an exporter in tools/ makes new ones:
##
##   godot --headless --path . -s tools/squeeze_anims.gd
##
## Files that are already squeezed are skipped. A file is only replaced after
## the small one was opened again and came out exactly the same.

const _PACKER := preload("res://tools/pack_phases.gd")
const _OPENER := preload("res://scenes/boot/packed_file.gd")

var _jobs: Array[String] = []
var _was := PackedInt64Array()
var _now := PackedInt64Array()


func _initialize() -> void:
	_look("res://assets")
	_was.resize(_jobs.size())
	_now.resize(_jobs.size())
	if not _jobs.is_empty():
		var group := WorkerThreadPool.add_group_task(_squeeze, _jobs.size(), 6)
		WorkerThreadPool.wait_for_group_task_completion(group)
	var was := 0
	var now := 0
	var bad := 0
	for index in _jobs.size():
		was += _was[index]
		now += _now[index]
		if _now[index] == 0:
			bad += 1
			printerr("Left as it was: %s" % _jobs[index])
	print("%d animations went from %.1f MB to %.1f MB. %d left as they were." % [_jobs.size(), was / 1000000.0, now / 1000000.0, bad])
	quit(1 if bad > 0 else 0)


func _look(folder: String) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["png", "jpg", "glb", "import", "ogg", "gd", "uid"]:
			continue
		var path := folder.path_join(file)
		if _wanted(path):
			_jobs.append(path)
	for next in DirAccess.get_directories_at(folder):
		_look(folder.path_join(next))


func _wanted(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var start := file.get_buffer(7)
	if start.slice(0, 4) == _OPENER.MARK.to_ascii_buffer():
		return false
	if _PACKER._SQUEEZED_FILES.has(path.trim_prefix("res://")):
		return true
	for kind: String in _PACKER._SQUEEZED:
		if start.slice(0, kind.length()) == kind.to_ascii_buffer():
			return true
	return false


## This runs on several threads at once. Each one only touches its own file.
func _squeeze(index: int) -> void:
	var path := _jobs[index]
	var bytes := FileAccess.get_file_as_bytes(path)
	_was[index] = bytes.size()
	var small: PackedByteArray = _OPENER.squeeze(bytes)
	var fresh := path + ".tmp"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null or not file.store_buffer(small):
		return
	file.close()
	if _OPENER.bytes_of(fresh) != bytes:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(fresh))
		return
	for go in 60:
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(fresh), ProjectSettings.globalize_path(path)) == OK:
			_now[index] = small.size()
			return
		OS.delay_msec(500)
