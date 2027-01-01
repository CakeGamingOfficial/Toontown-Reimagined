class_name TrackPage
extends "res://scenes/shticker/book_sheet.gd"

## TrackPage. Eighteen filmstrip frames. The first is the training title and the last is
## FIN. The sixteen between them are the tasks: a question mark until that task is done,
## then this toon posed further along the track's clip. The screen beside them plays the
## film as far as it has been shot, and a click on a frame holds that picture. Under the
## film is every gag track and how far the toon is with it.

const _FILM := preload("res://assets/gui/shticker/filmstrip.png")
const _TASKS := preload("res://scenes/quests/toon_tasks.gd")
const _MAX := 18
const _DARK := Color(0.2, 0.2, 0.2)
const _TINT := Color(0.65, 0.42, 0.9)
const _ANIMS: PackedStringArray = ["juggle", "toss", "hypnotize", "sound", "throw", "firehose", "pushbutton"]
## How long the film rests on its last picture.
const _REST := 0.8


## One picture of the film.
class Frame extends FORM.Press:
	var look: Callable
	var at := 0

	func _init(how: Callable, index: int) -> void:
		super()
		look = how
		at = index

	func _draw() -> void:
		if size.x > 8.0:
			look.call(self)


var _strip: Array[Frame] = []
var _screen: Tile
var _words: Sketch
var _gags: Array[Tile] = []
var _track := -1
var _done: Array[bool] = []
var _trained := false
var _loadout: ToonLoadout
## The toon in each finished frame, for the film named by `_shot_key`.
var _shots: Dictionary = {}
var _shot_key := ""
var _shooting := false
var _port: SubViewport
var _camera: Camera3D
var _actor: ToonActor
var _time := 0.0
## The frame held on the screen, or -1 while the film runs.
var _held := -1


func _init() -> void:
	build("GagTraining", [["", null, _TINT, "Gag Track Training"]])
	_done.resize(16)
	for index: int in _MAX:
		var frame := Frame.new(_draw_frame, index)
		frame.pressed.connect(_hold.bind(index))
		sheets[0].add_child(frame)
		_strip.append(frame)
	_screen = Tile.new(_TINT, _draw_screen)
	_screen.pressed.connect(_hold.bind(-1))
	sheets[0].add_child(_screen)
	_words = Sketch.new(_draw_words)
	sheets[0].add_child(_words)
	for track: int in ToonLoadout.TRACK_COUNT:
		var gag := Tile.new(ToonLoadout.TRACK_COLORS[track].darkened(0.12), _draw_gag, track)
		gag.mouse_default_cursor_shape = Control.CURSOR_ARROW
		sheets[0].add_child(gag)
		_gags.append(gag)


func seat() -> void:
	var left := room.size.x * 0.7
	var card := Vector2(left / 6.0, left / 6.0 * 0.729 / 0.708)
	for index: int in _strip.size():
		var spot := Vector2(float(index % 6), floorf(float(index) / 6.0))
		_strip[index].put(Rect2(room.position + spot * (card + Vector2(0.0, 6.0)), card), px)
	var deep := card.y * 3.0 + 12.0
	_screen.put(Rect2(room.position.x + left + 10.0, room.position.y, room.size.x - left - 10.0, deep), px)
	var gag_h := room.size.y * 0.235
	_words.put(Rect2(room.position.x, room.position.y + deep + 4.0, room.size.x, room.size.y - deep - gag_h - 8.0))
	var each := room.size.x / float(_gags.size())
	for track: int in _gags.size():
		_gags[track].put(Rect2(room.position.x + each * float(track) + 2.0, room.end.y - gag_h, each - 4.0, gag_h), px)


func fill() -> void:
	var tasks := _TASKS.for_selected()
	_loadout = ToonLoadout.for_selected()
	_track = -1 if tasks == null else tasks.training_track()
	if _track >= ToonLoadout.TRACK_COUNT:
		_track = -1
	_trained = _track >= 0 and tasks.training_done()
	for step: int in 16:
		_done[step] = _track >= 0 and (tasks.training_step(step) if step < 15 else _trained)
	if _held > 0 and not _shot(_held):
		_held = -1
	for frame: Frame in _strip:
		var plays := frame.at > 0 and _shot(frame.at)
		frame.mouse_filter = MOUSE_FILTER_PASS if plays else MOUSE_FILTER_IGNORE
		frame.queue_redraw()
	for gag: Tile in _gags:
		var open := _loadout != null and _loadout.track_open(gag.at)
		gag.show_as(not open and gag.at != _track, gag.at == _track and not _trained)
		gag.tooltip_text = _gag_tip(gag.at, open)
	_words.queue_redraw()
	_screen.queue_redraw()
	_shoot()


## Frames 1 to 16 are the tasks. The title and FIN never have a picture.
func _shot(index: int) -> bool:
	return index > 0 and index < _MAX - 1 and _done[index - 1]


func _finished() -> int:
	return _done.count(true)


func _hold(index: int) -> void:
	_held = index
	_time = 0.0
	_screen.queue_redraw()


func _gag_tip(track: int, open: bool) -> String:
	if track == _track and not _trained:
		return "You are training this one now."
	if not open or _loadout == null:
		return "Toon HQ can train you to use these gags."
	var best := 0
	for level: int in ToonLoadout.LEVEL_COUNT:
		if _loadout.gag_usable(track, level):
			best = level
	return "Your best %s gag is the %s." % [ToonLoadout.TRACK_NAMES[track], String(ToonLoadout.GAG_NAMES[track][best])]


func _draw_frame(frame: Frame) -> void:
	var area := Rect2(Vector2.ZERO, frame.size)
	var middle := area.get_center()
	var titled := frame.at == 0 or frame.at == _MAX - 1
	var color := Color(0.7, 0.7, 0.74) if _track < 0 else ToonLoadout.TRACK_COLORS[_track]
	if titled:
		frame.draw_texture_rect(_FILM, area, false, _DARK)
		if frame.at > 0:
			ART.write(frame, "FIN", middle, int(area.size.y * 0.27), area.size.x * 0.8, Color.WHITE)
		else:
			var words: PackedStringArray = ["Gag", "Training", "Film"] if _track < 0 else [ToonLoadout.TRACK_NAMES[_track], "Training", "Film"]
			for row: int in 3:
				ART.write(frame, words[row], middle + Vector2(0.0, float(row - 1) * area.size.y * 0.19), int(area.size.y * 0.18), area.size.x * 0.82, Color.WHITE)
		return
	var shot := _shot(frame.at)
	var face := color.lightened(0.25 if frame.lit() else 0.0) if shot else color.darkened(0.22 if _track >= 0 else 0.0)
	frame.draw_texture_rect(_FILM, area, false, face)
	if shot and _shots.has(frame.at):
		var side := area.size.y * 0.68
		frame.draw_texture_rect(_shots[frame.at] as Texture2D, Rect2(middle - Vector2(side * 0.5, side * 0.5), Vector2(side, side)), false)
	elif not shot:
		ART.write(frame, "?", middle, int(area.size.y * 0.5), area.size.x, face.darkened(0.25))
	if frame.at == _held:
		frame.draw_rect(Rect2(area.size * Vector2(0.03, 0.16), area.size * Vector2(0.94, 0.68)), FORM.YELLOW, false, 3.0)
	var spot := Vector2(area.size.x * 0.85, area.size.y * 0.75)
	ART.write(frame, str(frame.at), spot, int(area.size.y * 0.19), area.size.x * 0.3, Color.WHITE, FORM.INK, maxi(int(area.size.y * 0.05), 3))


func _draw_screen(tile: Tile) -> void:
	var box := tile.inside().grow(-7.0)
	var color := Color(0.62, 0.6, 0.7) if _track < 0 else ToonLoadout.TRACK_COLORS[_track]
	var foot := float(px) * 1.7
	var view := Rect2(box.position, box.size - Vector2(0.0, foot))
	ART.shape(tile, view, 8.0, color.lightened(0.55), color.darkened(0.1), FORM.INK, 2.0)
	var middle := view.get_center()
	# A spotlight on the stage floor.
	tile.draw_set_transform(Vector2(middle.x, view.end.y - view.size.y * 0.14), 0.0, Vector2(1.0, 0.26))
	tile.draw_circle(Vector2.ZERO, view.size.x * 0.4, Color(1.0, 1.0, 1.0, 0.55), true, -1.0, true)
	tile.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var words := "No film yet"
	if _finished() == 0:
		mystery(tile, middle, view.size.y * 0.4, color)
	elif _shooting or _port == null:
		words = "Loading the film..."
	else:
		var side := minf(view.size.x, view.size.y) - 8.0
		tile.draw_texture_rect(_port.get_texture(), Rect2(middle - Vector2(side, side) * 0.5, Vector2(side, side)), false)
		words = "Now playing" if _held < 0 else "Frame %d, click to play" % _held
	ART.fit(tile, words, Vector2(box.get_center().x, box.end.y - foot * 0.42), px, box.size.x, FORM.INK)


func _draw_words(on: Sketch) -> void:
	var words := "You are not training any Gag Tracks now."
	var more := "Complete ToonTasks to learn how to use new gags!"
	if _trained:
		words = "You can now use %s gags in battle." % ToonLoadout.TRACK_NAMES[_track]
		more = "All 16 frames are finished. Bravo!"
	elif _track >= 0:
		words = "You are training to use %s gags. %d of 16 tasks are done." % [ToonLoadout.TRACK_NAMES[_track], _finished()]
		more = "Complete all 16 ToonTasks to use %s gags in battle." % ToonLoadout.TRACK_NAMES[_track]
	var middle := on.size.x * 0.5
	ART.fit(on, words, Vector2(middle, on.size.y * 0.22), int(px * 1.15), on.size.x - 16.0, FORM.INK)
	ART.fit(on, more, Vector2(middle, on.size.y * 0.5), px, on.size.x - 16.0, _TINT.darkened(0.35))
	var color := FORM.GREEN if _track < 0 else ToonLoadout.TRACK_COLORS[_track].darkened(0.1)
	ART.bar(on, Rect2(on.size.x * 0.12, on.size.y * 0.73, on.size.x * 0.76, on.size.y * 0.13), float(_finished()) / 16.0, 0.0, color)


func _draw_gag(tile: Tile) -> void:
	var box := tile.inside()
	var middle := box.get_center().x
	var open := _loadout != null and _loadout.track_open(tile.at)
	var training := tile.at == _track and not _trained
	var best := 0
	var count := 0
	if _loadout != null:
		for level: int in ToonLoadout.LEVEL_COUNT:
			if _loadout.gag_usable(tile.at, level):
				best = level
				count += 1
	var side := minf(box.size.y * 0.42, box.size.x * 0.6)
	var picture := BattleMenu.icon_for(tile.at, best)
	if picture != null:
		tile.draw_texture_rect(picture, Rect2(middle - side * 0.5, box.position.y + box.size.y * 0.25, side, side), false, Color.WHITE if open or training else Color(0.2, 0.2, 0.3, 0.35))
	ART.fit(tile, ToonLoadout.TRACK_NAMES[tile.at], Vector2(middle, box.position.y + box.size.y * 0.14), px, box.size.x - 8.0, FORM.INK)
	var words := "Not yet"
	if training:
		words = "Training"
	elif open:
		words = "%d of %d gags" % [count, ToonLoadout.LEVEL_COUNT]
	ART.fit(tile, words, Vector2(middle, box.position.y + box.size.y * 0.82), int(px * 0.9), box.size.x - 8.0, FORM.INK if open or training else Color(FORM.INK, 0.6))


func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or not is_node_ready():
		return
	if is_visible_in_tree():
		_shoot()
	elif not _shooting and _port != null:
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if _shooting or _actor == null or _track < 0 or _finished() == 0 or not is_visible_in_tree():
		return
	var anim := _ANIMS[_track]
	var span := _actor.action_length(anim)
	if _held > 0:
		_actor.pose_action(anim, span * float(_held + 1) / float(_MAX))
		return
	# The film ends where the training has got to.
	var last := 1.0 if _trained else 0.0
	for index: int in range(1, _MAX - 1):
		if _shot(index):
			last = maxf(last, float(index + 1) / float(_MAX))
	_time = fmod(_time + delta, span * last + _REST)
	_actor.pose_action(anim, minf(_time, span * last))


## Takes the picture for each finished frame, one at a time, on the stage the film plays on.
func _shoot() -> void:
	if _shooting or not is_visible_in_tree() or _finished() == 0:
		return
	var style := ToonRoster.selected_style()
	if style == null:
		return
	_shooting = true
	_build_stage()
	# New clothes or gloves need a new film.
	var key := "%d %d %d" % [ToonRoster.selected_index(), _track, hash(style.to_dict())]
	var fresh := _shot_key != key
	if fresh:
		_shots.clear()
		_shot_key = key
	_actor.show_style(style)
	_face_front()
	var anim := _ANIMS[_track]
	var span := _actor.action_length(anim)
	for index: int in range(1, _MAX - 1):
		if not _shot(index) or _shots.has(index):
			continue
		_actor.pose_action(anim, span * float(index + 1) / float(_MAX))
		_frame_toon(style.avatar_height())
		_port.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			_shooting = false
			return
		var image := _port.get_texture().get_image()
		if image != null and not image.is_empty():
			image.resize(144, 144, Image.INTERPOLATE_LANCZOS)
			_shots[index] = ImageTexture.create_from_image(image)
			_strip[index].queue_redraw()
	var tall := style.avatar_height()
	_aim(Vector3(0.0, tall * 0.5, 0.0), tall * 1.5)
	_shooting = false
	_port.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	_screen.queue_redraw()


func _build_stage() -> void:
	if _port != null:
		return
	_port = SubViewport.new()
	_port.size = Vector2i(360, 360)
	_port.transparent_bg = true
	_port.own_world_3d = true
	_port.gui_disable_input = true
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_port)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0, 0, 0, 0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(1, 1, 1)
	var sky := WorldEnvironment.new()
	sky.environment = environment
	_port.add_child(sky)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.current = true
	_port.add_child(_camera)
	_actor = ToonActor.new()
	_actor.footsteps = false
	_port.add_child(_actor)


## TrackFrame heading 210. rotation.y would replace the standing basis, and the portrait
## would leave the film hole.
func _face_front() -> void:
	var by := _actor.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)).rotated(Vector3.UP, deg_to_rad(150.0))
	_actor.transform.basis = upright.scaled(Vector3.ONE * by)


func _frame_toon(tall: float) -> void:
	var whole := AABB()
	var found := false
	for node: Node in _actor.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		if mesh.name == "drop_shadow":
			mesh.visible = false
			continue
		var piece := mesh.global_transform * mesh.get_aabb()
		whole = whole.merge(piece) if found else piece
		found = true
	if found and whole.size.y > 0.05:
		_aim(whole.get_center(), maxf(whole.size.x, whole.size.y) * 1.2)
	else:
		_aim(Vector3(0.0, tall * 0.45, 0.0), tall * 1.15)


func _aim(focus: Vector3, span: float) -> void:
	_camera.size = span
	_camera.look_at_from_position(focus + Vector3(span * 0.12, 0.0, span * 1.6), focus, Vector3.UP)
