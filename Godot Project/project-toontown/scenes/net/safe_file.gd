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
## Saves that a background job has not put on the disk yet, by path. A read finds
## the text here first, so nothing in the game can see an old save.
static var _waiting: Dictionary[String, String] = {}
static var _busy := false
static var _closing := false
static var _job := -1
## Guards the three above.
static var _list := Mutex.new()
## Held while a save is being put on the disk.
static var _disk := Mutex.new()


static func has(path: String) -> bool:
	_list.lock()
	var on_the_way := _waiting.has(path)
	_list.unlock()
	if on_the_way:
		return true
	for copy in _copies(path):
		if FileAccess.file_exists(copy):
			return true
	return false


## The save, or the newest copy that is still whole. Empty when there is none.
static func read(path: String) -> String:
	_list.lock()
	var on_the_way: Variant = _waiting.get(path)
	_list.unlock()
	if on_the_way is String:
		return on_the_way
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


## Saves right now and waits for the disk.
static func write(path: String, text: String) -> bool:
	_disk.lock()
	# This is newer than anything still on its way.
	_list.lock()
	_waiting.erase(path)
	_list.unlock()
	var done := _put(path, text)
	_disk.unlock()
	return done


## Saves in the background. The disk takes several milliseconds, and a round of a
## battle saves several things at once, which was a hitch on every gag.
static func write_soon(path: String, text: String) -> bool:
	if _closing:
		return write(path, text)
	_list.lock()
	_waiting[path] = text
	var start := not _busy
	_busy = true
	_list.unlock()
	if start:
		if _job != -1:
			WorkerThreadPool.wait_for_task_completion(_job)
		_job = WorkerThreadPool.add_task(_put_waiting, false, "Saving")
	return true


## The game is closing. Everything on its way is finished here, and any save after
## this waits for the disk.
static func finish() -> void:
	_closing = true
	if _job != -1:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1


static func _put_waiting() -> void:
	while true:
		_disk.lock()
		_list.lock()
		if _waiting.is_empty():
			_busy = false
			_list.unlock()
			_disk.unlock()
			return
		var path: String = _waiting.keys()[0]
		var text: String = _waiting[path]
		_list.unlock()
		_put(path, text)
		_list.lock()
		# A newer save may have come in while this one was written.
		if String(_waiting.get(path, "")) == text:
			_waiting.erase(path)
		_list.unlock()
		_disk.unlock()


static func _put(path: String, text: String) -> bool:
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
