extends RefCounted

## Every save goes through here. Opening a file to write empties it first, so a
## crash at that moment used to leave a blank save, and the next save then kept
## the blank. The text now goes to its own file and is read back before it takes
## the old one's place. An earlier copy stays as .bak.


## Saves already known to be whole, so a busy autosave does not check them again.
static var _good := {}
## When each save last left a .bak. Doing it every time would double the work.
static var _spared := {}
const _SPARE_EVERY := 30000


static func has(path: String) -> bool:
	for copy in _copies(path):
		if FileAccess.file_exists(copy):
			return true
	return false


## The save, or the newest copy that is still whole. Empty when there is none.
static func read(path: String) -> String:
	for copy in _copies(path):
		if not FileAccess.file_exists(copy):
			continue
		var text := FileAccess.get_file_as_string(copy)
		if _whole(text):
			if copy == path:
				_good[path] = true
			else:
				push_warning("%s was damaged or missing. Using %s." % [path, copy.get_file()])
			return text
	return ""


static func write(path: String, text: String) -> bool:
	var fresh := path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	var failed := file.get_error() != OK
	file.close()
	if failed or FileAccess.get_file_as_string(fresh) != text:
		push_warning("%s could not be saved. The last save was kept." % path)
		return false
	# A damaged save must not replace the good copy.
	var now := Time.get_ticks_msec()
	if now - int(_spared.get(path, -_SPARE_EVERY)) >= _SPARE_EVERY and FileAccess.file_exists(path):
		if _good.has(path) or _whole(FileAccess.get_file_as_string(path)):
			DirAccess.rename_absolute(path, path + ".bak")
			_spared[path] = now
	var done := DirAccess.rename_absolute(fresh, path) == OK
	if done:
		_good[path] = true
	return done


## A crash between the two renames leaves the finished save in .new.
static func _copies(path: String) -> Array[String]:
	return [path, path + ".new", path + ".bak"]


static func _whole(text: String) -> bool:
	if text.strip_edges().is_empty():
		return false
	return JSON.new().parse(text) == OK
