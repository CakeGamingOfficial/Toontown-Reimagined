extends Node3D

## The trolley drops you into one game, then opens Goofy's Gag Shop.
## The district deals from MinigamePlayerMatrix, so a solo ride stays on the one-player list.

const _BEANS := preload("res://scenes/toons/jellybeans.gd")
## Paid for a perfect game, on top of the score. The toons who rode with a perfect one get
## the smaller share. The original had no such thing.
const _PERFECT_BEANS := 5
const _PERFECT_SHARE := 2
## Paid to everyone when the whole group did its part.
const _GROUP_BEANS := 3
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _TASKS := preload("res://scenes/quests/toon_tasks.gd")
const _RULES_PANEL := preload("res://assets/gui/rules/minigame-rules-panel.png")
const _PLAY_UP := preload("res://assets/gui/rules/InventoryButtonUp.png")
const _PLAY_DN := preload("res://assets/gui/rules/InventoryButtonDown.png")
const _PLAY_OVER := preload("res://assets/gui/rules/InventoryButtonRollover.png")
const _ZONES: Array[int] = [2000, 1000, 5000, 4000, 3000, 9000, 7000]
const _GAMES: Array[Dictionary] = [
	{"id": 2, "script": "res://scenes/trolley/game_cannon.gd", "music": "res://assets/audio/bgm/MG_cannon_game.ogg", "loop": true, "volume": 0.8},
	{"id": 5, "script": "res://scenes/trolley/game_ring.gd", "music": "res://assets/audio/bgm/MG_toontag.ogg", "loop": false, "volume": 0.8},
	{"id": 6, "script": "res://scenes/trolley/game_maze.gd", "music": "res://assets/audio/bgm/MG_toontag.ogg", "loop": false, "volume": 0.8},
	{"id": 7, "script": "res://scenes/trolley/game_tug.gd", "music": "res://assets/audio/bgm/MG_tug_o_war.ogg", "loop": true, "volume": 1.0},
	{"id": 8, "script": "res://scenes/trolley/game_catch.gd", "music": "res://assets/audio/bgm/MG_toontag.ogg", "loop": false, "volume": 0.9},
	{"id": 9, "script": "res://scenes/trolley/game_diving.gd", "music": "res://assets/audio/bgm/MG_Target.ogg", "loop": true, "volume": 0.9},
	{"id": 10, "script": "res://scenes/trolley/game_target.gd", "music": "res://assets/audio/bgm/MG_Diving.ogg", "loop": true, "volume": 0.8},
	{"id": 11, "script": "res://scenes/trolley/game_pairing.gd", "music": "res://assets/audio/bgm/MG_Pairing.ogg", "loop": true, "volume": 0.9},
	{"id": 12, "script": "res://scenes/trolley/game_vine.gd", "music": "res://assets/audio/bgm/MG_Vine.ogg", "loop": true, "volume": 0.9},
	{"id": 14, "script": "res://scenes/trolley/game_thief.gd", "music": "res://assets/audio/bgm/MG_CogThief.ogg", "loop": true, "volume": 0.8},
	{"id": 15, "script": "res://scenes/trolley/game_escape.gd", "music": "res://assets/audio/bgm/MG_TwoDGame.ogg", "loop": true, "volume": 0.9},
	{"id": 1, "script": "res://scenes/trolley/game_race.gd", "music": "res://assets/audio/bgm/minigame_race.ogg", "loop": true, "volume": 0.85},
	{"id": 3, "script": "res://scenes/trolley/game_tag.gd", "music": "res://assets/audio/bgm/MG_toontag.ogg", "loop": true, "volume": 0.85},
	{"id": 4, "script": "res://scenes/trolley/game_pattern.gd", "music": "res://assets/audio/bgm/m_match_bg1.ogg", "loop": true, "volume": 0.85},
	{"id": 13, "script": "res://scenes/trolley/game_ice.gd", "music": "res://assets/audio/bgm/MG_IceGame.ogg", "loop": true, "volume": 0.85},
	{"id": 16, "script": "res://scenes/trolley/game_photo.gd", "music": "res://assets/audio/bgm/MG_cannon_game.ogg", "loop": true, "volume": 0.8},
	{"id": 100, "script": "res://scenes/trolley/game_tracks.gd", "music": "res://assets/audio/bgm/MG_Travel.ogg", "loop": true, "volume": 0.8},
]

static var hood := 2000
static var return_scene := ""
static var previous_id := 0
## The tunnel Trolley Tracks just reached. The next round plays that game.
static var follow_id := 0
static var players := 1
static var seat := 0
## Playground file the seats belong to. Released once this ride has the party.
static var place := ""
## Seat order from the ride that just left. Each card is peer, name, style, accessories.
static var riders: Array = []
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")

var _game: Node
var _rules: Control
var _rules_panel: TextureRect
var _rules_title: Label
var _rules_body: Label
var _rules_copy := ""
var _rules_play: TextureButton
var _rules_skip: TextureButton
var _rules_wait: Label
var _shop: Node
var _clock: Label
var _rules_left := 16.0
var _choice: Dictionary = {}
var _asked_skip := false
var _asked_ready := false
var _did_skip := false
var _dealt := false
var _chat: SpeedChat


func _ready() -> void:
	_add_chat()
	_choice = _pick()
	if _choice.is_empty():
		var net := ToonNet.live()
		if net != null and not net.state_changed.is_connected(_on_net_game):
			net.state_changed.connect(_on_net_game)
		return
	_arm()


func _add_chat() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 70
	add_child(layer)
	_chat = SpeedChat.new()
	_chat.name = "SpeedChat"
	layer.add_child(_chat)
	_chat.setup(_TASKS.for_selected())
	if not _chat.phrase_said.is_connected(_on_phrase):
		_chat.phrase_said.connect(_on_phrase)


func _on_phrase(text: String) -> void:
	var actor := _speaker()
	if actor == null:
		return
	var kind := "speed"
	if _chat != null and not _chat.phrase_is_speedchat:
		kind = "plus"
	actor.set_meta("chat_line", text)
	actor.set_meta("chat_kind", kind)
	actor.set_meta("chat_until", Time.get_ticks_msec() + maxi(2800, text.length() * 45))
	ToonSpeech.speak(actor, text)


func _speaker() -> Node3D:
	if _shop != null and is_instance_valid(_shop) and _shop.has_method("speaker"):
		var shown: Variant = _shop.call("speaker")
		if shown is Node3D:
			return shown as Node3D
	if _game != null and is_instance_valid(_game):
		var rider: Variant = _game.get("_toon")
		if rider is Node3D:
			return rider as Node3D
	return null


func _on_net_game(channel: String) -> void:
	# Ready votes, scores, and a later round all republish this channel.
	# Arming again stacked a second game on everyone still playing.
	if _dealt or _rules != null or not channel.begins_with("trolley:"):
		return
	_choice = _pick()
	if _choice.is_empty():
		return
	_arm()


func _arm() -> void:
	_dealt = true
	_adopt_party()
	previous_id = int(_choice["id"])
	var posted := ToonNet.trolley_row()
	if int(posted.get("by", -1)) == ToonNet.self_peer():
		MagicWords.note_played(previous_id)
	_show_rules()
	if _rules_open():
		_play_song(false)


## The district published one party. Every client builds seats from that list.
func _adopt_party() -> void:
	var state := ToonNet.trolley_row()
	var listed: Variant = state.get("party", [])
	if not (listed is Array) or (listed as Array).is_empty():
		return
	var cards: Array = []
	var seen := {}
	for item in listed:
		var peer := int(item)
		if peer <= 0 or seen.has(peer) or cards.size() >= 4:
			continue
		seen[peer] = true
		cards.append(_card_for(peer))
	if cards.is_empty():
		return
	riders = cards
	players = cards.size()


func _card_for(peer: int) -> Dictionary:
	var state := ToonNet.latest("toon:%d" % peer)
	var style: Variant = state.get("style", {})
	var worn: Variant = state.get("accessories", {})
	var the_name := String(state.get("name", ""))
	if peer == ToonNet.peer_id():
		var mine := ToonRoster.selected_style()
		if mine != null:
			style = mine.to_dict()
			the_name = mine.display_name()
		worn = _CLOSET.accessory_ids()
	if not (style is Dictionary):
		style = {}
	if not (worn is Dictionary):
		worn = {}
	return {"peer": peer, "name": the_name, "style": style, "accessories": worn}


func _release_seats() -> void:
	if place == "":
		return
	var held := place
	place = ""
	ToonNet.release_trolley_seat(held)


func _exit_tree() -> void:
	_release_seats()
	ToonNet.leave_trolley()


func _process(delta: float) -> void:
	if _rules == null:
		return
	var state := ToonNet.trolley_row()
	if bool(state.get("skipped", false)):
		_apply_skip()
		return
	var until := int(state.get("rules_until", 0))
	if until > 0:
		_rules_left = maxf((float(until) - ToonNet.now() * 1000.0) / 1000.0, 0.0)
	else:
		_rules_left -= delta
	_paint_skip(state)
	if _clock != null:
		var whole := maxi(int(ceil(_rules_left)), 0)
		if _clock.text != str(whole):
			_clock.text = str(whole)
			# The alarm clock turns red for the last five seconds.
			var late := whole <= 5
			ToonGui.style_label(_clock, Color(1, 0, 0) if late else Color(0, 0, 0), _rules_px(0.108 if not late else 0.136), Color(0, 0, 0, 0), 0)
	if _rules_left <= 0.0:
		_start()


func _input(event: InputEvent) -> void:
	if _rules == null or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode != KEY_ENTER and key.keycode != KEY_KP_ENTER and key.physical_keycode != KEY_ENTER:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if _chat != null and _chat.is_open():
		return
	get_viewport().set_input_as_handled()
	_ask_ready()


func _pick() -> Dictionary:
	# DistributedMinigame on the district AI picks the game. This ride plays it.
	var wanted := ToonNet.begin_trolley(previous_id)
	if wanted == 0:
		return {}
	for entry in _GAMES:
		if int(entry["id"]) == wanted:
			return entry
	return {}


func _show_rules() -> void:
	_rules_left = 16.0
	_asked_skip = false
	_asked_ready = false
	_did_skip = false
	var script := load(String(_choice["script"])) as GDScript
	_game = script.new()
	add_child(_game)
	_game.finished.connect(_reward)
	_rules = Control.new()
	_rules.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rules.mouse_filter = Control.MOUSE_FILTER_STOP
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	layer.add_child(_rules)
	# minigame-rules-panel already draws the blue board, the white page, and the clock.
	_rules_panel = TextureRect.new()
	_rules_panel.texture = _RULES_PANEL
	_rules_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rules_panel.stretch_mode = TextureRect.STRETCH_SCALE
	_rules_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rules.add_child(_rules_panel)
	_rules_title = Label.new()
	_rules_title.text = str(_game.get("title"))
	_rules_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rules_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rules_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rules.add_child(_rules_title)
	_rules_copy = str(_game.get("instructions"))
	_rules_body = Label.new()
	_rules_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rules_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_rules_body.autowrap_mode = TextServer.AUTOWRAP_OFF
	_rules_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rules_body.z_index = 5
	_rules.add_child(_rules_body)
	_clock = Label.new()
	_clock.text = "16"
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rules.add_child(_clock)
	_rules_play = TextureButton.new()
	_rules_play.texture_normal = _PLAY_UP
	_rules_play.texture_pressed = _PLAY_DN
	_rules_play.texture_hover = _PLAY_OVER
	_rules_play.ignore_texture_size = true
	_rules_play.stretch_mode = TextureButton.STRETCH_SCALE
	_rules_play.focus_mode = Control.FOCUS_NONE
	# self_modulate tints the pill and leaves the PLAY word white.
	_rules_play.self_modulate = Color(0.0, 0.9, 0.1)
	_rules_play.pressed.connect(_ask_ready)
	ToonGui.button_sounds(_rules_play)
	var caption := Label.new()
	caption.text = "PLAY"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rules_play.add_child(caption)
	_rules.add_child(_rules_play)
	_rules_skip = TextureButton.new()
	_rules_skip.texture_normal = _PLAY_UP
	_rules_skip.texture_pressed = _PLAY_DN
	_rules_skip.texture_hover = _PLAY_OVER
	_rules_skip.ignore_texture_size = true
	_rules_skip.stretch_mode = TextureButton.STRETCH_SCALE
	_rules_skip.focus_mode = Control.FOCUS_NONE
	_rules_skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_rules_skip.self_modulate = Color(0.86, 0.22, 0.18)
	_rules_skip.pressed.connect(_ask_skip)
	ToonGui.button_sounds(_rules_skip)
	var skip_caption := Label.new()
	skip_caption.text = "Skip"
	skip_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	skip_caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	skip_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rules_skip.add_child(skip_caption)
	_rules.add_child(_rules_skip)
	_rules_wait = Label.new()
	_rules_wait.text = "Waiting for other players to join..."
	_rules_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rules_wait.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rules_wait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rules_wait.visible = false
	_rules.add_child(_rules_wait)
	var view := get_viewport()
	if not view.size_changed.is_connected(_layout_rules):
		view.size_changed.connect(_layout_rules)
	_layout_rules()


func _ask_ready() -> void:
	if _rules == null or _asked_ready:
		return
	if players <= 1:
		_start()
		return
	_asked_ready = true
	if _rules_play != null:
		_rules_play.disabled = true
	if _rules_wait != null:
		_rules_wait.visible = true
	ToonNet.vote_trolley_ready()


func _ask_skip() -> void:
	if _rules == null or _asked_skip:
		return
	_asked_skip = true
	if _rules_skip != null:
		_rules_skip.disabled = true
	if ToonNet.vote_trolley_skip():
		_apply_skip()


func _paint_skip(state: Dictionary) -> void:
	if _rules_skip == null or _rules_skip.get_child_count() < 1:
		return
	var caption := _rules_skip.get_child(0) as Label
	if caption == null:
		return
	var group := maxi(ToonNet.trolley_left(state).size(), 1)
	var text := "Skip"
	if group > 1:
		var skips := 0
		var raw: Variant = state.get("skips", [])
		if raw is Array:
			skips = (raw as Array).size()
		text = "Skip %d/%d" % [skips, int(group / 2) + 1]
	if caption.text != text:
		caption.text = text


func _start() -> void:
	if _rules == null:
		return
	_release_seats()
	_drop_rules()
	_play_song(true)
	_game.begin()


## A skip still shows a score of 0, then Goofy's. It pays nothing and does not
## count as a trolley ride. In a group, more than half the party has to skip.
func _apply_skip() -> void:
	if _did_skip:
		return
	_did_skip = true
	if _rules == null:
		return
	_release_seats()
	_drop_rules()
	if _game != null:
		if _game.finished.is_connected(_reward):
			_game.finished.disconnect(_reward)
		_game.queue_free()
		_game = null
	_quiet(self)
	ToonNet.finish_trolley(0)
	var stage: Node = (load("res://scenes/trolley/trolley_purchase.gd") as GDScript).new()
	stage.set("loadout", ToonLoadout.for_selected())
	stage.set("reward", 0)
	stage.set("preview_score", true)
	stage.connect("finished", _after_shop)
	_shop = stage
	add_child(stage)


func _drop_rules() -> void:
	if _rules == null:
		return
	var layer := _rules.get_parent()
	_rules = null
	_rules_panel = null
	_rules_title = null
	_rules_body = null
	_rules_copy = ""
	_rules_play = null
	_rules_skip = null
	_rules_wait = null
	_clock = null
	if layer != null:
		layer.queue_free()


func _reward(raw: float) -> void:
	# getScoreMult is rounded first, then the jellybean holiday doubles it. The cap is 255.
	# Trolley Tracks reports hasScoreMult 0, so its beans skip the safezone scale.
	var zone := 1.0
	# Trolley Tracks sets flat_score. Every other game leaves it unset, and
	# bool() has no constructor for that null.
	if _game == null or _game.get("flat_score") != true:
		zone = _multiplier()
	var flawless := _game != null and bool(_game.get("perfect_run"))
	var own := flawless and bool(_game.get("perfect_mine"))
	var extra := 0
	if flawless:
		extra = _PERFECT_BEANS if own else _PERFECT_SHARE
	var together := _GROUP_BEANS if _game != null and bool(_game.get("group_run")) else 0
	var beans := int(raw * zone + 0.5) + extra + together
	var paid := clampi(beans * _HOLIDAYS.bean_scale("trolley"), 0, 255)
	ToonNet.finish_trolley(paid)
	_TASKS.for_selected().note_trolley(paid)
	_quiet(self)
	if _game != null:
		_game.visible = false
	# One toon on Trolley Tracks rides into the tunnel's game. The beans are already paid.
	if follow_id != 0 and players <= 1 and int(ToonNet.trolley_row().get("track_round", -1)) < 0:
		_after_shop("again")
		return
	var stage: Node = (load("res://scenes/trolley/trolley_purchase.gd") as GDScript).new()
	stage.set("loadout", ToonLoadout.for_selected())
	stage.set("reward", paid)
	if flawless:
		stage.set("perfect_beans", extra * _HOLIDAYS.bean_scale("trolley"))
		stage.set("perfect_mine", own)
	stage.set("group_beans", together * _HOLIDAYS.bean_scale("trolley"))
	stage.connect("finished", _after_shop)
	_shop = stage
	add_child(stage)


func _after_shop(reason: String) -> void:
	if _shop != null:
		_shop.queue_free()
		_shop = null
	if reason != "again":
		follow_id = 0
		_home()
		return
	var leaving := _game
	_game = null
	if leaving != null and is_instance_valid(leaving):
		if leaving.finished.is_connected(_reward):
			leaving.finished.disconnect(_reward)
		# Build the next round after this game has left the tree. Freeing the
		# tracks board in the same call as the new game's camera crashed.
		leaving.tree_exited.connect(func() -> void:
			call_deferred("_start_again")
		, CONNECT_ONE_SHOT)
		leaving.queue_free()
		return
	call_deferred("_start_again")


func _start_again() -> void:
	if not is_inside_tree():
		return
	# One toon alone on Trolley Tracks rides on into the tunnel's game.
	if follow_id != 0 and players <= 1:
		ToonNet.reserve_trolley(follow_id)
		ToonNet.again_trolley()
	follow_id = 0
	_choice = _pick()
	if _choice.is_empty():
		# A client asked the district. The publish arrives on the trolley channel.
		_dealt = false
		return
	# Toons who went home are not in this round.
	_adopt_party()
	previous_id = int(_choice["id"])
	_show_rules()
	if _rules_open():
		_play_song(false)


## Play Again has to deal a new game. A round left open answered with the one that just ended.
func _quiet(node: Node) -> void:
	for child in node.get_children():
		# The shop stays on this ride. SpeedChat's click lives here, and freeing
		# it makes the next button press read a dead stream.
		if str(child.name) == "SpeedChat":
			continue
		_quiet(child)
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.queue_free()


func _home() -> void:
	var arrival := load("res://scenes/playgrounds/playground_toon.gd") as GDScript
	arrival.teleport_in = true
	if return_scene.is_empty():
		return_scene = "res://scenes/playgrounds/toontown_central.tscn"
	ToonLoading.change_to(return_scene)


func ride_home() -> String:
	return return_scene


func _multiplier() -> float:
	return lerpf(1.0, 1.5, difficulty())


## MinigameGlobals.getDifficulty: 0 in Toontown Central up to 1 in Donald's Dreamland.
## The original had no trolley in the Funny Farm, so it plays like Dreamland.
static func difficulty() -> float:
	return clampf(_ZONES.find(hood) / 5.0, 0.0, 1.0)


## MinigameRulesPanel sits at this aspect2d point. The card is centered on it.
const _RULES_ORIGIN := Vector2(0.1375, -0.6667)


func _layout_rules() -> void:
	if _rules == null or _rules_panel == null:
		return
	var origin := _RULES_ORIGIN
	_place(_rules_panel, origin.x, origin.y, 2.3208, 0.6417)
	ToonGui.style_sign(_rules_title, Color(1.0, 0.33, 0.33), _rules_px(0.11), Color(0, 0, 0, 0), 0)
	# The title stops short of Skip, which sits in the white page's top-right corner.
	_place(_rules_title, origin.x - 0.20, origin.y + 0.092, 1.28, 0.16)
	# The first line starts at the frame center, the same place as the original
	# instructions label. The white page on the 256x128 card is x 10..218, y 26..112.
	var panel := _rules_rect(origin.x, origin.y, 2.3208, 0.6417)
	var white := Rect2(
		panel.position.x + panel.size.x * (10.0 / 256.0),
		panel.position.y + panel.size.y * (26.0 / 128.0),
		panel.size.x * (208.0 / 256.0),
		panel.size.y * (86.0 / 128.0)
	)
	var top := panel.position.y + panel.size.y * 0.5
	var bottom := white.position.y + white.size.y - 4.0
	var left := white.position.x + panel.size.x * (8.0 / 256.0)
	var width := white.size.x - panel.size.x * (16.0 / 256.0)
	var face := ToonGui.font()
	var px := _rules_px(0.07)
	var wrapped := _rules_copy
	# The line budget is the white page. That is the original 26.5-font-height
	# word wrap at the full instruction size. A longer game shrinks until the
	# lines stay above the bottom of the page.
	while px > 10:
		wrapped = ToonGui.wrap_words(face, _rules_copy, px, width)
		var lines := maxi(wrapped.split("\n").size(), 1)
		if float(face.get_height(px)) * float(lines) <= bottom - top:
			break
		px -= 1
	# The letters are sized first. A label never gets narrower than the words it holds.
	_rules_body.clip_text = true
	ToonGui.style_label(_rules_body, Color(0, 0, 0, 1), px, Color(0, 0, 0, 0), 0)
	_rules_body.add_theme_constant_override("line_spacing", 0)
	_rules_body.text = wrapped
	_rules_body.position = Vector2(left, top)
	_rules_body.size = Vector2(width, maxf(bottom - top, 1.0))
	ToonGui.style_label(_clock, Color(0, 0, 0), _rules_px(0.108), Color(0, 0, 0, 0), 0)
	# The digits sit in the clock face that is already painted on the panel.
	_place(_clock, origin.x + 0.997, origin.y + 0.05, 0.26, 0.2)
	_place(_rules_play, origin.x + 1.0025, origin.y - 0.203, 0.1804 * 1.05, 0.1137 * 1.05)
	var caption := _rules_play.get_child(0) as Label
	if caption != null:
		ToonGui.style_label(caption, Color(1, 1, 1), _rules_px(0.055), Color(0, 0, 0, 0), 0)
	if _rules_wait != null:
		_place(_rules_wait, origin.x, origin.y + 0.4, 2.0, 0.12)
		ToonGui.style_label(_rules_wait, Color.WHITE, _rules_px(0.075), Color(0.05, 0.12, 0.28), _rules_px(0.018))
	# White page on the 256x128 card runs to x 217 and starts at y 26.
	# Skip is inset from that corner so it stays on the page.
	if _rules_skip != null:
		_place(_rules_skip, origin.x + 0.66, origin.y + 0.115, 0.22, 0.09)
		var skip_caption := _rules_skip.get_child(0) as Label
		if skip_caption != null:
			ToonGui.style_label(skip_caption, Color(1, 1, 1), _rules_px(0.05), Color(0, 0, 0, 0), 0)


func _place(control: Control, ax: float, az: float, aw: float, ah: float) -> void:
	var rect := _rules_rect(ax, az, aw, ah)
	control.position = rect.position
	control.size = rect.size


func _rules_rect(ax: float, az: float, aw: float, ah: float) -> Rect2:
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	var unit := view.y * 0.5
	var rect := Vector2(aw * unit, ah * unit)
	var center := Vector2((ax / aspect + 1.0) * 0.5 * view.x, (1.0 - az) * 0.5 * view.y)
	return Rect2(center - rect * 0.5, rect)


func _rules_px(aspect_height: float) -> int:
	return maxi(int(round(aspect_height * get_viewport().get_visible_rect().size.y * 0.5)), 8)


func _rules_open() -> bool:
	var until := int(ToonNet.trolley_row().get("rules_until", 0))
	if until <= 0:
		return true
	return ToonNet.now() * 1000.0 < float(until)


func _play_song(at_play: bool) -> void:
	var path := String(_choice.get("music", ""))
	if path.is_empty():
		return
	var stream := ToonAudio.stream(path) as AudioStreamOggVorbis
	if stream == null:
		return
	var looping := bool(_choice.get("loop", true))
	stream.loop = looping
	var from := _music_from(stream.get_length(), looping, at_play)
	if from < 0.0:
		return
	var playing := get_node_or_null("MinigameMusic") as AudioStreamPlayer
	if playing != null:
		playing.stop()
		playing.queue_free()
	var player := ToonAudio.music_player()
	player.name = "MinigameMusic"
	player.stream = stream
	player.volume_db = linear_to_db(float(_choice.get("volume", 0.8)))
	add_child(player)
	player.play(from)


## Rules follow the round stamp. Play follows rules_until, so the song starts over together.
func _music_from(length: float, looping: bool, at_play: bool) -> float:
	var state := ToonNet.trolley_row()
	var origin := int(state.get("rules_until" if at_play else "stamp", 0))
	var from := 0.0
	if origin > 0:
		from = (ToonNet.now() * 1000.0 - float(origin)) / 1000.0
	if from <= 0.0 or length <= 0.05:
		return 0.0
	if looping:
		return fmod(from, length)
	if from >= length:
		return -1.0
	return from
