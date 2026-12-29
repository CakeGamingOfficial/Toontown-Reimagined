extends Node

## The party jukebox. A 20-song box plays the original short list. A 40-song
## box adds the longer list. A song repeats until it has played at least
## 50 seconds, then the queue waits MUSIC_GAP and plays the next one.
## The picker closes after 30 seconds. The song keeps playing.
## The party board keeps the queue, so the whole party hears the same song at
## the same moment, and a toon who arrives late joins in partway through.

signal closed

const _PARTY := preload("res://scenes/parties/toon_party.gd")
const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _PANEL := preload("res://scenes/estate/garden_panel.gd")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _INK := Color(0.1, 0.08, 0.2)
const _TIMEOUT := 30.0

const _SONGS: Array = [
	{"title": "Strolling Along", "path": "res://assets/neighborhoods/tutorial_zone/audio/TC_SZ.ogg", "length": 57, "extra": false},
	{"title": "The New Toon in Town", "path": "res://assets/toons/audio/create_a_toon.ogg", "length": 175, "extra": false},
	{"title": "The Toontown Theme", "path": "res://assets/toons/audio/tt_theme.mp3", "length": 51, "extra": false},
	{"title": "Toontown Central", "path": "res://assets/neighborhoods/toontown_central/audio/TC_nbrhood.ogg", "length": 59, "extra": false},
	{"title": "Running Toon", "path": "res://assets/audio/bgm/MG_TwoDGame.ogg", "length": 60, "extra": false},
	{"title": "The Jungle Swing", "path": "res://assets/audio/bgm/MG_Vine.ogg", "length": 32, "extra": false},
	{"title": "The Funny Farm", "path": "res://assets/audio/bgm/FF_safezone.ogg", "length": 47, "extra": false},
	{"title": "Waddling Way", "path": "res://assets/neighborhoods/donalds_dock/audio/DD_SZ.ogg", "length": 33, "extra": false},
	{"title": "Goofy Speedway", "path": "res://assets/neighborhoods/goofy_speedway/audio/GS_SZ.ogg", "length": 60, "extra": false},
	{"title": "Chip n' Dale's Acres", "path": "res://assets/neighborhoods/acorn_acres/audio/OZ_SZ.ogg", "length": 31, "extra": false},
	{"title": "The Putt-Putt Polka", "path": "res://assets/neighborhoods/chip_n_dales_minigolf/audio/GZ_SZ.ogg", "length": 59, "extra": false},
	{"title": "Dancing in the Streets", "path": "res://assets/neighborhoods/minnies_melodyland/audio/MM_SZ.ogg", "length": 76, "extra": false},
	{"title": "Waltz of the Flowers", "path": "res://assets/neighborhoods/daisy_gardens/audio/DG_SZ.ogg", "length": 48, "extra": false},
	{"title": "Sleepwalking", "path": "res://assets/neighborhoods/donalds_dreamland/audio/DL_SZ.ogg", "length": 33, "extra": false},
	{"title": "Shiver and Shimmy", "path": "res://assets/neighborhoods/the_burrrgh/audio/TB_SZ.ogg", "length": 54, "extra": false},
	{"title": "Court is in Session", "path": "res://assets/cog_hq/audio/LB_juryBG.ogg", "length": 30, "extra": false},
	{"title": "Party Time", "path": "res://assets/neighborhoods/party_grounds/audio/party_original_theme.ogg", "length": 56, "extra": false},
	{"title": "Encounter With Cogs", "path": "res://assets/audio/battle/encntr_general_bg.mp3", "length": 30, "extra": true},
	{"title": "Slow and Steady", "path": "res://assets/audio/bgm/minigame_race.ogg", "length": 77, "extra": true},
	{"title": "Catch That Cog!", "path": "res://assets/audio/bgm/MG_CogThief.ogg", "length": 61, "extra": true},
	{"title": "Slippery Situation", "path": "res://assets/audio/bgm/MG_IceGame.ogg", "length": 56, "extra": true},
	{"title": "Downtown Driving", "path": "res://assets/racing/audio/GS_Race_CC.ogg", "length": 58, "extra": true},
	{"title": "Ready, Set, Go!", "path": "res://assets/racing/audio/GS_Race_SS.ogg", "length": 61, "extra": true},
	{"title": "Route 66", "path": "res://assets/racing/audio/GS_Race_RR.ogg", "length": 60, "extra": true},
	{"title": "Donald's Dock", "path": "res://assets/neighborhoods/donalds_dock/audio/DD_nbrhood.ogg", "length": 67, "extra": true},
	{"title": "Mr. Goofywrench", "path": "res://assets/neighborhoods/goofy_speedway/audio/GS_KartShop.mp3", "length": 32, "extra": true},
	{"title": "Building Excitement", "path": "res://assets/buildings/cog/audio/encntr_general_bg_indoor.ogg", "length": 31, "extra": true},
	{"title": "Cog-tastrophe!", "path": "res://assets/buildings/cog/audio/encntr_suit_winning_indoor.ogg", "length": 36, "extra": true},
	{"title": "Donald's Dreamland", "path": "res://assets/neighborhoods/donalds_dreamland/audio/DL_nbrhood.ogg", "length": 30, "extra": true},
	{"title": "Cog Factory", "path": "res://assets/cog_hq/audio/CHQ_FACT_bg.ogg", "length": 50, "extra": true},
	{"title": "Balancing Act", "path": "res://assets/cog_hq/audio/LB_courtyard.ogg", "length": 32, "extra": true},
	{"title": "Cog Waltz", "path": "res://assets/cog_hq/audio/Bossbot_Factory_v1.ogg", "length": 30, "extra": true},
	{"title": "Bossing You Around", "path": "res://assets/cog_hq/audio/BossBot_CEO_v1.ogg", "length": 31, "extra": true},
]

var _wide := false
var _host := true
var _songs: Array = []
var _picked := 0
var _queue: Array = []
var _queued_pick := -1
var _current := ""
var _song := -1
var _began := 0.0
var _stop := 0.0
var _spot := ""
var _board: Node
var _note := ""
var _note_left := 0.0
var _gui_left := _TIMEOUT
var _gui := false
var _player: AudioStreamPlayer
var _hood: AudioStreamPlayer
var _layer: CanvasLayer
var _now: Label
var _song_box: VBoxContainer
var _queue_box: VBoxContainer
var _parts: Array = []
var _px := 18


## The jukebox is switched on for as long as the toon is at the party.
func plug_in(spot: String, act_id: int) -> void:
	_spot = spot
	_wide = act_id == 8 or act_id == 18
	_host = not _PARTY.visiting()
	for index in _SONGS.size():
		var song: Dictionary = _SONGS[index]
		if bool(song.get("extra", false)) and not _wide:
			continue
		var row := song.duplicate()
		row["index"] = index
		_songs.append(row)
	_hood = _find_hood()
	_player = ToonAudio.music_player()
	_player.finished.connect(_track_done)
	add_child(_player)
	_board = preload("res://scenes/parties/party_board.gd").board()
	if _board != null:
		_board.connect("changed", _changed)
		_board.connect("heard", _heard)
	_build()
	_layer.visible = false
	_changed(_spot)


func _changed(spot: String) -> void:
	if spot != _spot or _board == null:
		return
	var state: Dictionary = _board.call("seen", _spot)
	if state.is_empty():
		return
	_queue = state.get("queue", [])
	_queued_pick = mini(_queued_pick, _queue.size() - 1)
	var song := int(state.get("song", -1))
	var began := float(state.get("start", 0.0))
	if song != _song or not is_equal_approx(began, _began):
		_song = song
		_began = began
		_stop = float(state.get("stop", 0.0))
		_play_song()
	_paint()


func _heard(spot: String, kind: String, _data: Dictionary) -> void:
	if spot == _spot and kind == "enough":
		_note = "You can line up 3 songs at a time."
		_note_left = 4.0


func _play_song() -> void:
	_player.stop()
	if _song < 0 or _song >= _SONGS.size():
		_current = ""
		_resume_hood()
		return
	var song: Dictionary = _SONGS[_song]
	_current = String(song.get("title", ""))
	var stream := load(String(song.get("path", ""))) as AudioStream
	var into := ToonNet.now() - _began
	if stream == null or ToonNet.now() >= _stop:
		return
	if _hood != null and is_instance_valid(_hood):
		_hood.stream_paused = true
	_player.stream = stream
	_player.play(fposmod(into, maxf(stream.get_length(), 1.0)) if into > 1.0 else 0.0)


func open_gui() -> void:
	_gui = true
	_gui_left = _TIMEOUT
	if _layer != null:
		_layer.visible = true
	_paint()


func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 26
	add_child(_layer)
	var shade := Control.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(shade)
	var frame := TextureRect.new()
	frame.texture = _DIALOG
	frame.modulate = Color(1, 1, 0.75)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	_put(frame, 0.0, 0.0, 2.25, 1.9)
	_now = _words("", 0.0, 0.66, 1.8, 0.2)
	_words("Pick a Song:", -0.47, 0.5, 0.85, 0.1)
	_words("Playing Next:", 0.47, 0.5, 0.85, 0.1)
	_song_box = _list(-0.47)
	_queue_box = _list(0.47)
	_pill("Add Song", -0.62, _add_song)
	if _host:
		_pill("Move to Top", 0.0, _move_top)
	_pill("Done", 0.62, _leave_gui)
	get_viewport().size_changed.connect(_lay_out)
	_lay_out()
	_paint()


func _put(control: Control, x: float, z: float, width: float, height: float) -> void:
	_layer.add_child(control)
	_parts.append([control, x, z, width, height])


func _words(text: String, x: float, z: float, width: float, height: float) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(label, x, z, width, height)
	return label


func _list(x: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.55)
	back.set_corner_radius_all(8)
	back.set_content_margin_all(6)
	scroll.add_theme_stylebox_override("panel", back)
	_put(scroll, x, -0.05, 0.88, 0.98)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return box


func _pill(caption: String, x: float, the_call: Callable) -> void:
	var button := _PANEL.pill(caption)
	button.pressed.connect(the_call)
	_put(button, x, -0.67, 0.54, 0.12)


func _row(caption: String, picked: bool, the_call: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_NONE
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.clip_text = true
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color(1.0, 0.82, 0.25) if picked else Color(0, 0, 0, 0)
	plain.set_corner_radius_all(6)
	plain.content_margin_left = 8
	var lit := plain.duplicate() as StyleBoxFlat
	if not picked:
		lit.bg_color = Color(1.0, 0.95, 0.6)
	button.add_theme_stylebox_override("normal", plain)
	button.add_theme_stylebox_override("hover", lit)
	button.add_theme_stylebox_override("pressed", lit)
	for shade in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(shade, _INK)
	button.add_theme_font_override("font", _GUI.font())
	button.add_theme_font_size_override("font_size", _px)
	button.pressed.connect(the_call)
	return button


func _lay_out() -> void:
	if not is_inside_tree():
		return
	var view := get_viewport().get_visible_rect().size
	_px = maxi(int(view.y * 0.026), 11)
	for part: Array in _parts:
		var control := part[0] as Control
		_GUI.place(control, view, float(part[1]), float(part[2]), float(part[3]), float(part[4]))
		if control is Label:
			_GUI.style_label(control as Label, _INK, _px, Color(0, 0, 0, 0), 0)
		elif control is TextureButton:
			_GUI.style_label(control.get_node("Caption") as Label, _INK, _px, Color(0, 0, 0, 0), 0)
			_GUI.pill_fit(control)
	_paint()


func _process(delta: float) -> void:
	if _player.playing and ToonNet.now() >= _stop:
		_player.stop()
	_note_left = maxf(_note_left - delta, 0.0)
	if not _gui:
		return
	_gui_left -= delta
	if _gui_left <= 0.0:
		_leave_gui()
		return
	if _note_left > 0.0:
		_now.text = _note
	elif _current != "":
		_now.text = "Currently Playing:\n%s" % _current
	else:
		_now.text = "Add a song to the playlist!"


func _paint() -> void:
	if _now == null:
		return
	for box: VBoxContainer in [_song_box, _queue_box]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	for index in _songs.size():
		var song: Dictionary = _songs[index]
		_song_box.add_child(_row(String(song.get("title", "")), index == _picked, _pick_song.bind(index)))
	for index in _queue.size():
		var song: Dictionary = _queue[index]
		var known: Dictionary = _SONGS[clampi(int(song.get("song", 0)), 0, _SONGS.size() - 1)]
		_queue_box.add_child(_row(String(known.get("title", "")), index == _queued_pick, _pick_queue.bind(index)))


func _pick_song(index: int) -> void:
	_gui_left = _TIMEOUT
	_picked = index
	_paint()


func _pick_queue(index: int) -> void:
	_gui_left = _TIMEOUT
	_queued_pick = index
	_paint()


func _add_song() -> void:
	if _picked < 0 or _picked >= _songs.size():
		return
	_gui_left = _TIMEOUT
	var song: Dictionary = _songs[_picked]
	_board.call("tell", _spot, "song", {"song": int(song["index"]), "length": float(song.get("length", 60))})


func _move_top() -> void:
	if not _host or _queued_pick <= 0 or _queued_pick >= _queue.size():
		return
	_gui_left = _TIMEOUT
	_board.call("tell", _spot, "top", {"at": _queued_pick})
	_queued_pick = 0


func _track_done() -> void:
	if ToonNet.now() < _stop - 1.0:
		_player.play()


func _leave_gui() -> void:
	if not _gui:
		return
	_gui = false
	if _layer != null:
		_layer.visible = false
	closed.emit()


func _find_hood() -> AudioStreamPlayer:
	var party := get_parent()
	if party == null:
		return null
	var hood := party.get_parent()
	if hood == null:
		return null
	return hood.get_node_or_null("NeighborhoodMusic") as AudioStreamPlayer


func _resume_hood() -> void:
	if _hood != null and is_instance_valid(_hood):
		_hood.stream_paused = false


func _exit_tree() -> void:
	_resume_hood()
