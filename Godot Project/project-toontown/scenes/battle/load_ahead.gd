extends RefCounted

## Reads files from the disk in the background before they are needed. A battle asks
## for what it will use during the walk up, so nothing stops when it comes on screen.

static var _asked: Dictionary[String, bool] = {}
## Small pictures that every battle uses again. These stay in memory.
static var _kept: Dictionary[String, Resource] = {}


static func ask(path: String) -> void:
	if _asked.has(path) or _kept.has(path) or ResourceLoader.has_cached(path):
		return
	if not ResourceLoader.exists(path):
		return
	if ResourceLoader.load_threaded_request(path) == OK:
		_asked[path] = true


static func reading(path: String) -> bool:
	return _asked.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


## The file itself. One that was never asked for is read here and now.
static func take(path: String, keep := false) -> Resource:
	if _kept.has(path):
		return _kept[path]
	var found: Resource = null
	if _asked.has(path):
		_asked.erase(path)
		found = ResourceLoader.load_threaded_get(path)
	if found == null:
		found = load(path)
	if keep and found != null:
		_kept[path] = found
	return found
