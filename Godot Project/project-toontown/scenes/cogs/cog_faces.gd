extends RefCounted

## Small still pictures of Cogs and bosses, for the round icons on ToonTasks. Bosses are slow
## to photograph, so theirs are saved as files by tools/taskicons/bosses.gd. Anybody without a
## file is photographed once, the same way as in the Cog Gallery, and kept while the game is
## open. The names are "cog_f" for a Flunky's head, or a boss's name in the gallery.

const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _HEAD := "cog_"
const SAVED := "res://assets/gui/quests/icons/bosses/%s.png"

static var _faces: Dictionary[String, Texture2D] = {}
## Ones with no picture to take, so nobody waits for them.
static var _missing: Dictionary[String, bool] = {}
static var _busy := false


static func kept(who: String) -> Texture2D:
	return _faces.get(who)


static func missing(who: String) -> bool:
	return _missing.has(who)


## Takes the picture of somebody new. Only one is taken at a time, and the model is read
## in the background first, so the game never stops for it.
static func ask(who: String) -> void:
	if _busy or _faces.has(who) or _missing.has(who) or not DisplayServer.window_can_draw():
		return
	if ResourceLoader.exists(SAVED % who):
		_keep(who, (load(SAVED % who) as Texture2D).get_image())
		return
	var tree := Engine.get_main_loop() as SceneTree
	var path := _file_of(who)
	if tree == null or path.is_empty() or not ResourceLoader.exists(path):
		_missing[who] = true
		return
	_busy = true
	_AHEAD.ask(path)
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await tree.process_frame
	_AHEAD.take(path)
	var room := Node.new()
	tree.root.add_child(room)
	var shot := CogGallery.head_picture(room, who.trim_prefix(_HEAD)) if who.begins_with(_HEAD) else CogGallery.boss_picture(room, CogGallery.boss_of(who), true)
	for frame in 3:
		await tree.process_frame
	var image: Image = shot.get_image() if shot != null else null
	room.queue_free()
	if image == null or image.is_empty() or image.is_invisible():
		# A window that was just put away draws nothing. That one is tried again later.
		if DisplayServer.window_can_draw():
			_missing[who] = true
	else:
		_keep(who, image.get_region(image.get_used_rect()))
	_busy = false


static func _keep(who: String, image: Image) -> void:
	image.generate_mipmaps()
	_faces[who] = ImageTexture.create_from_image(image)


static func _file_of(who: String) -> String:
	if who.begins_with(_HEAD):
		return "res://assets/cogs/heads/%s.glb" % who.trim_prefix(_HEAD)
	var about := CogGallery.boss_of(who)
	if about.is_empty():
		return ""
	if about.has("model"):
		return "res://assets/cogs/bosses/%s.glb" % String(about["model"])
	return "res://assets/cogs/heads/%s.glb" % preload("res://scenes/cogs/cog_outfits.gd").face(String(about.get("outfit", "")), String((about["codes"] as Array)[0]))
