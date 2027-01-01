extends CanvasLayer

## F9 takes a screenshot, as the loading screen tip says. The pictures go in
## "Toontown Reimagined" in the player's Pictures folder. The launcher's
## Screenshots button opens the same place.

const _FOLDER := "Toontown Reimagined"
const _SHUTTER := "res://assets/audio/sfx/Photo_shutter.ogg"
const _STAY := 2.2

var _note: Label
var _busy := false
var _task := -1
var _fade: Tween


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process_input(false)
		return
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS


static func folder() -> String:
	var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if pictures == "":
		pictures = OS.get_user_data_dir()
	return pictures.path_join(_FOLDER)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_F9 or not Keybinds.spare(KEY_F9):
		return
	get_viewport().set_input_as_handled()
	take()


## Photo Mode uses this too. It is done once the picture is taken, before it is saved.
func take() -> void:
	if _busy:
		return
	_busy = true
	# The last note should not be in the next picture.
	if _note != null:
		_note.visible = false
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	if picture == null or picture.is_empty():
		_busy = false
		return
	var now := Time.get_datetime_string_from_system().replace("T", " ").replace(":", "-")
	var path := folder().path_join("Toontown %s.png" % now)
	ToonGui.play_sfx(self, _SHUTTER)
	# Saving a big picture takes a moment, so it happens beside the game.
	_task = WorkerThreadPool.add_task(_save.bind(picture, path))


func _save(picture: Image, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var saved := picture.save_png(path) == OK
	_tell.call_deferred(saved)


func _tell(saved: bool) -> void:
	_finish()
	_busy = false
	if _note == null:
		_note = Label.new()
		_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ToonGui.style_label(_note, Color(1.0, 0.95, 0.55), 24, Color(0.1, 0.06, 0.16), 8)
		add_child(_note)
		_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_note.offset_top = -120.0
		_note.offset_bottom = -80.0
	_note.text = "Screenshot saved in your Pictures folder!" if saved else "The screenshot could not be saved."
	_note.visible = true
	_note.modulate.a = 1.0
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_interval(_STAY)
	_fade.tween_property(_note, "modulate:a", 0.0, 0.5)
	_fade.tween_callback(_note.hide)


func _finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _exit_tree() -> void:
	_finish()
