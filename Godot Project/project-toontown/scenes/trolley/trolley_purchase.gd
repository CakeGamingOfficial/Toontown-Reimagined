extends Node3D

## Purchase.py. The jellybean count plays out on the street, then Goofy's Gag
## Shop opens on the toon interior. Between the rounds of Trolley Tracks the count
## leads straight into the next game, and after the last one the votes become beans.

signal finished(reason: String)

const _SET := "res://assets/minigames/purchase_set.glb"
const _SIGN := preload("res://assets/gui/purchase/Goofys_Sign.png")
const _JAR := preload("res://scenes/gui/bean_jar.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _TASKS := preload("res://scenes/quests/toon_tasks.gd")
const _WAIT := 1.0
const _COUNT := 0.5
const _HOLD := 1.0
const _CHEER := 2.6
const _RIDE := preload("res://scenes/trolley/trolley_ride.gd")
## Purchase.enterReward. One toon stands in the middle. Two, three, and four use the wider spots.
const _LINE: Array = [[2], [1, 3], [0, 2, 4], [0, 1, 3, 4]]
const _BENCH: Array[float] = [5.0, 1.75, -0.25, -1.75, -5.0]
const _SHOP := preload("res://scenes/interiors/gag_shop_gui.gd")
const _RIDERS := preload("res://scenes/trolley/trolley_riders.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
## TravelGameGlobals.PercentOfVotesConverted, by how many toons finished the ride.
const _VOTES_KEPT: Array[float] = [0.5, 0.5, 0.33, 0.66, 1.0]
## The original counts one vote at a time, which took over a minute with a full purse.
const _LONGEST_UP := 5.0
const _LONGEST_DOWN := 4.0

var loadout: ToonLoadout
var reward := 0
# How much of the reward is for a perfect game, and whether it was this toon's own.
var perfect_beans := 0
var perfect_mine := true
# How much is for the whole group doing its part.
var group_beans := 0
# A skipped game still walks the reward street so the score reads 0.
var preview_score := false

var _env: Environment
var _set: Node3D
var _toon: ToonActor
var _toon_home := Vector3.ZERO
var _camera: Camera3D
var _tags: Nametags
var _party: Array[ToonActor] = []
var _party_home: Array[Vector3] = []
var _party_ax: Array[float] = []
var _party_box: Array[Panel] = []
var _party_score: Array[Label] = []
var _party_jar: Array[TextureRect] = []
var _party_beans: Array[Label] = []
var _party_reward: Array[int] = []
var _party_pouch: Array[int] = []
var _party_limit: Array[int] = []
var _party_peer: Array[int] = []
var _local_slot := 0
var _gui: Control
var _sign: TextureRect
var _title: Label
var _votes_line: Label
var _double_line: Label
var _perfect_line: Label
var _curtain: ColorRect
var _curtain_left := 12.0
var _shop: Control
var _riders: Control
var _track_round := -1
var _stamp := 0
var _votes: Array[int] = []
var _kept := 0.0
var _waiting := false
var _shopping := false
var _granted := false
var _cheered := false
var _closed := false
var _age := 0.0
var _counter := 0
var _jar_shown := 0
var _next_tick := 0.0
var _chat: SpeedChat


func _ready() -> void:
	# The Toon's own boost goes in here once, so the count on the street is what gets paid.
	reward = _BEANS.boosted(reward)
	perfect_beans = _BEANS.boosted(perfect_beans)
	group_beans = _BEANS.boosted(group_beans)
	_stage()
	_build_gui()
	_build_party_cards()
	var view := get_viewport()
	if not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)
	_jar_shown = _BEANS.pouch()
	_read_votes()
	_play_music()
	_layout()
	if reward <= 0 and not preview_score and _party.size() < 2 and _track_round < 0:
		_open_shop()
	else:
		_show_street(true)


func _process(delta: float) -> void:
	if _closed:
		return
	if _tags != null:
		_tags.place()
	if _waiting and _next_game_ready():
		_close("again")
	elif _waiting and _curtain != null and is_instance_valid(_curtain):
		# Someone is stuck or slow. Nobody should be left looking at a black screen.
		_curtain_left -= delta
		if _curtain_left <= 0.0:
			_waiting = false
			_curtain.queue_free()
			_curtain = null
			_open_shop()
			_shop.call("note", "The next game did not start. Welcome to Goofy's Gag Shop.", 5.0)
	elif not _shopping and not _waiting:
		_animate(delta)


## Whether the host has dealt this toon into the game after this one.
func _next_game_ready() -> bool:
	var row := ToonNet.trolley_row()
	return bool(row.get("open", false)) and int(row.get("stamp", 0)) != _stamp


func _input(event: InputEvent) -> void:
	if _closed or not _shopping or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE):
		# Escape leaves the typed line or the SpeedChat list before it leaves the shop.
		if get_viewport().gui_get_focus_owner() is LineEdit:
			return
		if _chat != null and _chat.is_open():
			return
		get_viewport().set_input_as_handled()
		_close("home")


## What is left of Trolley Tracks: which round this was, and everyone's votes.
func _read_votes() -> void:
	var row := ToonNet.trolley_row()
	_track_round = int(row.get("track_round", -1))
	_stamp = int(row.get("stamp", 0))
	var purse: Dictionary = row.get("votes", {})
	var scale := _HOLIDAYS.bean_scale("trolley")
	for peer in _party_peer:
		var last := _track_round == ToonNet.LAST_TRACK_ROUND
		_votes.append(int(purse.get(str(peer), 0)) * scale if last else 0)
	_kept = _VOTES_KEPT[clampi(ToonNet.trolley_left(row).size(), 1, 4)]


func _stage() -> void:
	var world := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.45, 0.74, 0.95)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.72, 0.76, 0.8)
	_env.ambient_light_energy = 1.15
	world.environment = _env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 25, 0)
	add_child(sun)
	var camera := Camera3D.new()
	# Purchase.enterReward uses DefaultCameraFov, which is a horizontal 52.
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 52.0
	camera.current = true
	camera.far = 800.0
	add_child(camera)
	_camera = camera
	# Purchase.enterReward: camera (0, 16, 2) looking at (0, 0, 0.75).
	camera.position = _panda(0.0, 16.0, 2.0)
	camera.look_at(_panda(0.0, 0.0, 0.75), Vector3.UP)
	if ResourceLoader.exists(_SET):
		_set = (load(_SET) as PackedScene).instantiate()
		add_child(_set)
	_lineup()


func _lineup() -> void:
	var cards: Array = _RIDE.riders
	if cards.is_empty():
		var mine := ToonRoster.selected_style()
		cards = [{
			"peer": ToonNet.peer_id(),
			"name": mine.display_name() if mine != null else "",
			"style": mine.to_dict() if mine != null else {},
			"accessories": {},
		}]
	var count := mini(cards.size(), 4)
	var layout: Array = _LINE[count - 1]
	var me := ToonNet.peer_id()
	_tags = Nametags.new()
	_tags.camera = _camera
	var tag_layer := CanvasLayer.new()
	tag_layer.layer = 40
	add_child(tag_layer)
	_tags.layer = tag_layer
	add_child(_tags)
	for index in count:
		var card: Dictionary = cards[index]
		var spot := int(layout[index])
		var across := _BENCH[spot]
		var actor := ToonActor.new()
		add_child(actor)
		var dressed = _style_of(card, int(card.get("peer", -1)) == me)
		if dressed is ToonStyle:
			var style := dressed as ToonStyle
			actor.show_style(style)
			actor.name = style.display_name()
		var worn: Variant = card.get("accessories", {})
		if worn is Dictionary:
			actor.wear_accessories(worn)
			actor.set_meta("accessories", worn)
		var local := int(card.get("peer", -1)) == me or count == 1
		var dressed_style: Dictionary = {}
		if local:
			var mine := ToonRoster.selected_style()
			if mine != null:
				dressed_style = mine.to_dict()
		elif card.get("style") is Dictionary:
			dressed_style = card.get("style")
		if not dressed_style.is_empty():
			actor.set_meta("style", dressed_style)
		var av := ToonRoster.avatar_id() if local else int(ToonNet.latest("toon:%d" % int(card.get("peer", 0))).get("av", 0))
		actor.set_meta("av", av)
		var home := _panda(across, 1.0, -2.5)
		actor.position = home
		actor.rotation_degrees.y = 0.0
		actor.set_locomotion(0.0, false, false, 0.0)
		var label := String(card.get("name", ""))
		if label == "" and dressed is ToonStyle:
			label = (dressed as ToonStyle).display_name()
		actor.set_meta("called", label)
		if label != "":
			_tags.add(actor, label, "player")
		_party.append(actor)
		_party_home.append(home)
		_party_ax.append(across * -0.17)
		_party_peer.append(int(card.get("peer", 0)))
		if local and _toon == null:
			_toon = actor
			_toon_home = home
			_local_slot = index
		_party_reward.append(reward if local and _local_slot == index else 0)
		_party_pouch.append(_BEANS.pouch() if local and _local_slot == index else 0)
		_party_limit.append(_BEANS.pouch_limit() if local and _local_slot == index else _BEANS.START_POUCH)
	if _toon == null and not _party.is_empty():
		_toon = _party[0]
		_toon_home = _party_home[0]
		_local_slot = 0
		_party_reward[0] = reward
		_party_pouch[0] = _BEANS.pouch()
		_party_limit[0] = _BEANS.pouch_limit()


func _style_of(card: Dictionary, local: bool):
	if local:
		return ToonRoster.selected_style()
	var raw: Variant = card.get("style", {})
	if raw is Dictionary and (raw as Dictionary).has("head"):
		return ToonStyle.from_dict(raw)
	return null


func _build_party_cards() -> void:
	for index in _party.size():
		var box := Panel.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cream := StyleBoxFlat.new()
		cream.bg_color = Color(1, 1, 0.75)
		cream.set_corner_radius_all(8)
		box.add_theme_stylebox_override("panel", cream)
		_gui.add_child(box)
		_party_box.append(box)
		var number := Label.new()
		number.text = "0"
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_gui.add_child(number)
		_party_score.append(number)
		var jar := _image(_JAR.art(1.0, true))
		_party_jar.append(jar)
		var beans := Label.new()
		beans.text = str(_party_pouch[index])
		beans.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		beans.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		beans.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beans.z_index = 1
		_gui.add_child(beans)
		_party_beans.append(beans)


func _build_gui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_gui = Control.new()
	_gui.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Empty parts of the shop let clicks through to SpeedChat.
	_gui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_gui)
	_bind_chat()
	_sign = _image(_SIGN)
	_title = Label.new()
	_title.text = "Goofy's Gag Shop"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gui.add_child(_title)
	_votes_line = Label.new()
	_votes_line.text = "Converting some votes to jellybeans..."
	_votes_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_votes_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_votes_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_votes_line.visible = false
	_gui.add_child(_votes_line)
	_double_line = _votes_line.duplicate() as Label
	_double_line.text = "Double Jellybeans!"
	_double_line.visible = _HOLIDAYS.bean_scale("trolley") > 1
	_gui.add_child(_double_line)
	_perfect_line = _votes_line.duplicate() as Label
	_perfect_line.text = ("Perfect game! +%d jellybeans!" if perfect_mine else "A friend had a perfect game! +%d jellybeans!") % perfect_beans
	if group_beans > 0:
		var whole := "Group bonus! +%d jellybeans!" % group_beans
		_perfect_line.text = _perfect_line.text + "\n" + whole if perfect_beans > 0 else whole
	_perfect_line.visible = perfect_beans > 0 or group_beans > 0
	_gui.add_child(_perfect_line)


func _image(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gui.add_child(rect)
	return rect


func _layout() -> void:
	if _gui == null:
		return
	_place(_sign, 0.0, 0.83, 1.2917 * 1.2, 0.275 * 1.2)
	_title.position = _sign.position
	_title.size = _sign.size
	ToonGui.style_title(_title, Color(0.6, 0.2, 0.0), _px_of(0.09 * 1.2))
	_place(_votes_line, 0.0, -0.58, 2.4, 0.12)
	ToonGui.style_label(_votes_line, Color.WHITE, _px_of(0.075), Color(0.05, 0.12, 0.28), _px_of(0.018))
	_place(_perfect_line, 0.0, -0.54, 2.4, 0.12)
	ToonGui.style_label(_perfect_line, Color(1.0, 0.92, 0.25), _px_of(0.085), Color(0.05, 0.12, 0.28), _px_of(0.02))
	_place(_double_line, 0.0, -0.67, 1.6, 0.11)
	ToonGui.style_label(_double_line, Color(1.0, 0.125, 0.125), _px_of(0.08), Color.BLACK, _px_of(0.012))
	for index in _party_box.size():
		var across := _party_ax[index]
		_place(_party_box[index], across, 0.6, 0.165, 0.165)
		_party_score[index].position = _party_box[index].position
		_party_score[index].size = _party_box[index].size
		ToonGui.style_title(_party_score[index], Color(0.95, 0.95, 0.0), _px_of(0.1))
		_place(_party_jar[index], across, -0.825, 0.29, 0.29)
		_paint_one(index, int(_party_beans[index].text), _party_limit[index])


func _animate(delta: float) -> void:
	_age += delta
	_read_scores()
	if _local_slot >= 0 and _local_slot < _party_reward.size():
		_party_reward[_local_slot] = reward
	var hold_end := _WAIT + _COUNT + _HOLD
	var down_end := hold_end + _COUNT
	var cheer_end := down_end + _CHEER
	var cheering := _age >= down_end
	var best := 0
	for beans in _party_reward:
		best = maxi(best, beans)
	if _age >= cheer_end and (_votes.is_empty() or _votes.max() <= 0 or _animate_votes(_age - cheer_end)):
		_count_done()
		return
	for index in _party.size():
		var actor := _party[index]
		actor.position = _party_home[index]
		if cheering and _party_reward[index] == best and not _cheered:
			actor.play_gesture("leap", 1.0, false)
		actor.set_locomotion(0.0, false, false, delta)
		if _age < cheer_end:
			var counter := _counter_at(_age, _party_reward[index])
			_show_count(index, counter, _jar_at(_age, index, counter), not cheering)
	if cheering and not _cheered:
		_cheered = true
		_effect("MG_win")


func _show_count(index: int, counter: int, jar: int, boxed: bool) -> void:
	_party_box[index].visible = boxed
	_party_score[index].visible = boxed
	_party_score[index].text = str(counter)
	_party_beans[index].text = str(jar)
	_paint_one(index, jar, _party_limit[index])
	if index != _local_slot:
		return
	if (counter != _counter or jar != _jar_shown) and _age >= _WAIT:
		_tick(_age >= _WAIT + _COUNT + _HOLD and jar >= _party_limit[index])
	_counter = counter
	_jar_shown = jar


## Purchase.countVotesUp and countVotesDown: the votes left after the last round count up,
## then pour into the jars. True once the toons have cheered about it too.
func _animate_votes(age: float) -> bool:
	var most: int = _votes.max()
	var up := minf(most * 0.15, _LONGEST_UP)
	var down := minf(most * 0.075, _LONGEST_DOWN)
	var pour := up + _HOLD
	_votes_line.visible = age < pour + down
	for index in _party.size():
		var full := mini(_party_pouch[index] + _party_reward[index], _party_limit[index])
		var shown := roundi(minf(age / up, 1.0) * most) if age < pour else roundi((1.0 - minf((age - pour) / down, 1.0)) * most)
		shown = mini(shown, _votes[index])
		var poured := _votes_worth(index, _votes[index] - shown) if age >= pour else 0
		_show_count(index, shown, mini(full + poured, _party_limit[index]), _votes_line.visible)
	return age >= pour + down + _CHEER


## The jellybeans that votes turn into. Only this Toon's own boost is known here.
func _votes_worth(index: int, votes: int) -> int:
	var beans := int(votes * _kept)
	return _BEANS.boosted(beans) if index == _local_slot else beans


## Trolley Tracks plays its next round by itself while there are at least two toons.
func _count_done() -> void:
	# A group that skips has had enough of Trolley Tracks for now.
	if preview_score:
		_open_shop()
		return
	if _track_round < 0 or _track_round >= ToonNet.LAST_TRACK_ROUND:
		_open_shop()
		return
	if ToonNet.trolley_left(ToonNet.trolley_row()).size() < 2:
		_open_shop()
		_shop.call("note", "Only 1 player left. Going to Goofy's Gag Shop.", 5.0)
		return
	_grant()
	_curtain = ColorRect.new()
	_curtain.color = Color.BLACK
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gui.add_child(_curtain)
	_wait_for_next()


func _wait_for_next() -> void:
	_waiting = true
	ToonNet.again_trolley()


func _counter_at(age: float, beans: int) -> int:
	var up_end := _WAIT + _COUNT
	var hold_end := up_end + _HOLD
	var down_end := hold_end + _COUNT
	if age < _WAIT:
		return 0
	if age < up_end:
		return int(round(_ease((age - _WAIT) / _COUNT) * float(beans)))
	if age < hold_end:
		return beans
	if age < down_end:
		return int(round((1.0 - _ease((age - hold_end) / _COUNT)) * float(beans)))
	return 0


func _jar_at(age: float, index: int, counter: int) -> int:
	var hold_end := _WAIT + _COUNT + _HOLD
	var start := _party_pouch[index]
	var cap := _party_limit[index]
	if cap < 1:
		cap = 1
	# Purchase._changeCounterDown. The score that leaves the card is the same
	# number that lands in the jar, and a full jar stops at its limit.
	if age < hold_end:
		return mini(start, cap)
	var earned := _party_reward[index] - counter
	if earned < 0:
		earned = 0
	return mini(start + earned, cap)


func _read_scores() -> void:
	var state := ToonNet.trolley_row()
	var raw: Variant = state.get("results", {})
	if not (raw is Dictionary):
		return
	var results: Dictionary = raw
	for index in _party_peer.size():
		if index == _local_slot:
			continue
		var row: Variant = results.get(str(_party_peer[index]), {})
		if not (row is Dictionary):
			continue
		var info: Dictionary = row
		if not info.has("beans"):
			continue
		var pouring := _age >= _WAIT + _COUNT + _HOLD
		if not pouring:
			_party_reward[index] = int(info["beans"])
			_party_pouch[index] = int(info.get("pouch", _party_pouch[index]))
		_party_limit[index] = maxi(int(info.get("limit", _party_limit[index])), 1)


func _hide_party_cards() -> void:
	for box in _party_box:
		box.visible = false
	for number in _party_score:
		number.visible = false
	for jar in _party_jar:
		jar.visible = false
	for beans in _party_beans:
		beans.visible = false


func _paint_one(index: int, shown: int, limit: int) -> void:
	_JAR.show(_party_jar[index], _party_beans[index], shown, limit, "", _JAR.FULL if shown >= limit else _JAR.NUMBER)


func _open_shop() -> void:
	_shopping = true
	_grant()
	_show_street(false)
	for actor in _party:
		actor.visible = false
	for part: CanvasItem in [_sign, _title, _votes_line, _double_line, _perfect_line]:
		part.visible = false
	_hide_party_cards()
	_env.background_color = Color(0.05, 0.14, 0.4)
	var cards: Array[Dictionary] = []
	for index in _party.size():
		cards.append({
			"peer": _party_peer[index],
			"name": String(_party[index].get_meta("called", "")),
			"style": _party[index].get_meta("style", {}),
			"worn": _party[index].get_meta("accessories", {}),
			"actor": _party[index],
		})
	_riders = _RIDERS.new(cards)
	_riders.connect("chosen", _choose)
	_shop = _SHOP.new()
	_shop.set("loadout", loadout)
	_shop.set("riders", _riders)
	_shop.connect("finished", _close)
	_gui.add_child(_shop)


## Play Again keeps the shop open until the others have chosen. Going home does not wait.
func _choose(reason: String) -> void:
	if reason != "again":
		_close(reason)
		return
	_shop.set("hold_open", true)
	_riders.call("wait_for_others")
	_wait_for_next()


func _show_street(street: bool) -> void:
	if _set == null:
		return
	for part in ["Foreground", "BackgroundL", "BackgroundR", "Sidewalk", "Door"]:
		var node := _set.find_child(part, true, false)
		if node != null:
			node.visible = street
	var interior := _set.find_child("Interior", true, false)
	if interior != null:
		interior.visible = not street


func _grant() -> void:
	if _granted:
		return
	_granted = true
	# The ride already stacked the playground multiplier and the holiday, and _ready the boost.
	var extra := _votes_worth(_local_slot, _votes[_local_slot]) if _local_slot < _votes.size() else 0
	_BEANS.add_beans(reward + extra)


func _close(reason: String) -> void:
	if _closed:
		return
	_closed = true
	_grant()
	finished.emit(reason)
	queue_free()


func speaker() -> Node3D:
	return _toon


func _bind_chat() -> void:
	var host := get_parent()
	if host != null:
		_chat = host.find_child("SpeedChat", true, false) as SpeedChat
	if _chat != null:
		return
	var chat_layer := CanvasLayer.new()
	chat_layer.layer = 70
	add_child(chat_layer)
	_chat = SpeedChat.new()
	_chat.name = "SpeedChat"
	chat_layer.add_child(_chat)
	_chat.setup(_TASKS.for_selected())
	if not _chat.phrase_said.is_connected(_on_phrase):
		_chat.phrase_said.connect(_on_phrase)


func _on_phrase(text: String) -> void:
	if _toon == null:
		return
	var kind := "speed"
	if _chat != null and not _chat.phrase_is_speedchat:
		kind = "plus"
	_toon.set_meta("chat_line", text)
	_toon.set_meta("chat_kind", kind)
	_toon.set_meta("chat_until", Time.get_ticks_msec() + maxi(2800, text.length() * 45))
	ToonSpeech.speak(_toon, text)


func _point(ax: float, az: float) -> Vector2:
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	return Vector2((ax / aspect + 1.0) * 0.5 * view.x, (1.0 - az) * 0.5 * view.y)


func _size(aw: float, ah: float) -> Vector2:
	var unit := get_viewport().get_visible_rect().size.y * 0.5
	return Vector2(aw * unit, ah * unit)


func _place(control: Control, ax: float, az: float, aw: float, ah: float) -> void:
	var rect := _size(aw, ah)
	control.position = _point(ax, az) - rect * 0.5
	control.size = rect


func _px_of(aspect_height: float) -> int:
	return maxi(int(round(aspect_height * get_viewport().get_visible_rect().size.y * 0.5)), 8)


func _panda(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y)


func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _tick(over_max: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _next_tick:
		return
	_next_tick = now + (0.067 if over_max else 0.034)
	_effect("AV_collision" if over_max else "tick_counter")


func _play_music() -> void:
	var path := "res://assets/audio/bgm/FF_safezone.ogg"
	var stream := ToonAudio.stream(path) as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	var player := ToonAudio.music_player()
	player.stream = stream
	player.volume_db = linear_to_db(0.8)
	add_child(player)
	player.play()


func _effect(the_name: String) -> void:
	var path := "res://assets/audio/sfx/%s.ogg" % the_name
	var stream := ToonAudio.stream(path) as AudioStreamOggVorbis
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
