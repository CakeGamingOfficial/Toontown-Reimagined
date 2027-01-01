extends "res://scenes/ending/ending_party.gd"

## The scene in Toon Hall that ends the Cog HQs, after the C.R.D. is beaten. An HQ officer tries
## to tell the very first joke once more, this Toon knows the ending, and everybody laughs.
## Then one Protobot, all alone in the lab, gets the joke too. Nobody in Toon Hall sees that.
##
## It is made like the party, and only the Toon who came to see Lord Lowden Clear sees it.

const _HQ := preload("res://scenes/interiors/toon_hq.gd")
const _VOICE := "res://assets/audio/dial/COG_VO_"
## Everybody else, who, their shop, where they stand and a hat.
const _FRIENDS: Array = [
	["lima", 5830, Vector3(-10.4, 0.0, -2.6), 138],
	["nat", 9741, Vector3(-7.6, 0.0, -0.6), 118],
	["blake", 3724, Vector3(11.2, 0.0, -1.8), 170],
	["watson", 7712, Vector3(7.8, 0.0, -0.4), 128],
]
## The five leaders, by their outposts.
const _LEADERS: Array = [
	["noah", "sellbot_courtyard.tscn", Vector3(-8.2, 0.0, -5.6)],
	["loosie", "cashbot_trainyard.tscn", Vector3(-6.0, 0.0, -3.4)],
	["justin", "lawbot_courtyard.tscn", Vector3(8.6, 0.0, -5.8)],
	["birdie", "bossbot_country_club.tscn", Vector3(5.6, 0.0, -3.2)],
	["tess", "protobot_yard.tscn", Vector3(10.4, 0.0, -4.4)],
]
const _OFFICER_AT := Vector3(-1.9, 0.0, -5.2)
const _HERO_SPOT := Vector3(1.5, 0.0, -4.6)
const _LOWDEN_AT := Vector3(3.9, 0.0, -7.2)
const _FLIPPY_SPOT := Vector3(-4.8, 0.0, -7.6)
const _CASE_AT := Vector3(6.0, 0.0, -5.6)
const _LID := Vector3(0.0, 1.2, -0.75)
## The lab is far below the hall, where nobody can walk.
const _LAB_AT := Vector3(0.0, -400.0, 0.0)
const _LAB := "res://assets/buildings/proto/proto_lab.glb"
## The ending that counts comes first. The others are only wrong.
const _PUNCHLINES: Array[String] = [
	"To get to the paperwork on the other side!",
	"Because it was late for a meeting about roads!",
	"It didn't. It sent a memo!",
]

var _lid: Node3D
var _choice := -1
var _buttons: VBoxContainer
var _cog: StreetCog
var _cog_key := ""
var _cog_age := 0.0
var _from_case := false
var _dark_edge: TextureRect


static func play_laugh(hall: Node3D) -> void:
	var scene := (load("res://scenes/ending/last_laugh.gd") as GDScript).new() as Node3D
	scene.name = "LastLaugh"
	hall.add_child(scene)
	await Signal(scene, "finished")


# ---------------------------------------------------------------- the story

func _run() -> void:
	await _fade(1.0, 0.5)
	_take_over()
	_build_set()
	await get_tree().process_frame
	_skip.visible = true
	await _cheers()
	await _leaders_talk()
	await _joke()
	await _laughing()
	await _suitcase()
	await _thank_you()
	await _who_approved()
	await _still_on()
	_skip.visible = false
	_say(null, "")
	_shout.visible = false
	if _buttons != null:
		_buttons.queue_free()
	await _fade(1.0, 0.7, true)
	if _dark_edge != null:
		_dark_edge.visible = false
	_put_back()
	hang_blueprint(_hall)
	var left := create_tween()
	left.tween_property(_cover, "color:a", 0.0, 0.5)
	await left.finished
	finished.emit()
	queue_free()


func _cheers() -> void:
	_play_music()
	_burst()
	_sound(_SFX + "KART_Applause_3.ogg", -3.0)
	_everyone(func(guest: ToonActor) -> void: guest.play_gesture("applause", 1.0, true))
	_who("lowden").play_gesture("victory", 1.0, true)
	_flippy().play_gesture("happy", 1.0, true)
	_hero().play_gesture("happy", 1.0, true)
	_shot(Vector3(0.0, 6.8, 13.5), Vector3(0.0, 4.4, -8.0), 3.4, 56.0, Vector3(0.0, 6.0, 10.6), Vector3(0.0, 4.4, -8.0))
	var clear := create_tween()
	clear.tween_property(_cover, "color:a", 0.0, 0.5)
	_shout_out("YOU STOPPED THE C.R.D.!", Color(1.0, 0.86, 0.2), 0.12, 0.86)
	await _hold(3.2)
	_shout.visible = false
	if _skipped:
		return
	_who("lowden").play_gesture("salute", 1.0, false)
	_hero().clear_gesture()
	_shot(Vector3(4.6, 4.9, -0.6), Vector3(3.8, 3.9, -7.2), 6.0, 44.0, Vector3(4.4, 4.7, -1.4), Vector3(3.8, 3.8, -7.2))
	await _line("lowden", "FIVE HEADQUARTERS! FIVE BOSSES! AND ONE TOON!")


func _leaders_talk() -> void:
	if _skipped:
		return
	var left := ["noah", "loosie", "lima", "nat"]
	_names(left, true)
	_shot(Vector3(-2.4, 4.6, 7.4), Vector3(-7.6, 2.9, -4.0), 10.0, 44.0, Vector3(-3.0, 4.5, 6.6), Vector3(-7.4, 2.9, -4.0))
	_who("noah").play_gesture("happy", 1.0, true)
	await _line("noah", "I bought a hat for this. I PAID for it. That's how proud I am.")
	_who("loosie").play_gesture("wave", 1.0, true)
	await _line("loosie", "I jingled all the way here, and nobody chased me! It was lovely!")
	_names(left, false)
	if _skipped:
		return
	var right := ["justin", "birdie", "tess", "watson", "blake"]
	_names(right, true)
	_shot(Vector3(2.6, 4.6, 7.4), Vector3(8.4, 2.9, -4.0), 10.0, 46.0, Vector3(3.2, 4.5, 6.6), Vector3(8.2, 2.9, -4.0))
	_who("tess").play_gesture("happy", 1.0, true)
	await _line("tess", "Every playground has its punchlines back! And the gadget only made soup once!")
	# When she says her name, duck.
	if not _skipped:
		_who("birdie").play_gesture("wave", 1.0, false)
		_say(_who("birdie"), "Everybody, this is my friend! I'm Birdie FORE!")
		await _hold(1.4)
		_sound(_BATTLE + "incoming_whistleALT.ogg", -8.0)
		_everyone(func(guest: ToonActor) -> void:
			if guest != _who("birdie"):
				guest.play_gesture("duck", 1.3, false))
		_hero().play_gesture("duck", 1.3, false)
		await _hold(1.5)
		await _line("birdie", "Oh! Sorry. You can get up now.")
	_names(right, false)


func _joke() -> void:
	if _skipped:
		return
	_say(null, "")
	_quiet()
	var officer := _who("officer")
	officer.play_gesture("wave", 1.0, false)
	_shot(Vector3(-0.6, 4.5, 3.0), Vector3(-0.8, 3.4, -5.2), 9.0, 42.0, Vector3(-0.6, 4.4, 2.0), Vector3(-0.8, 3.4, -5.2))
	await _line("officer", "Before we have cake, I have a joke for you! I've been practicing.")
	_turn(officer, _HERO_SPOT)
	_turn(_hero(), _OFFICER_AT)
	if _music != null and not _skipped:
		var hush := create_tween()
		hush.tween_property(_music, "volume_db", -30.0, 1.0)
	await _line("officer", "Why did the Cog cross the road?")
	officer.play_gesture("think", 1.0, false)
	await _line("officer", "To get to the... to get to the...", 2.4)
	if _skipped:
		return
	# Everybody leans in.
	_shot(Vector3(0.0, 5.4, 6.6), Vector3(0.0, 3.6, -6.0), 3.0, 52.0, Vector3(0.0, 5.0, 4.8), Vector3(0.0, 3.6, -6.0))
	officer.play_gesture("cringe", 1.0, false)
	await _line("officer", "Oh no. Not again! Does ANYBODY know how it ends?")
	_everyone(func(guest: ToonActor) -> void: _turn(guest, _HERO_SPOT))
	for id: String in ["flippy", "lowden"]:
		_turn(_who(id), _HERO_SPOT)
	# Toons come in all heights, and this one has to be in the middle.
	var face := (ToonGui.above_head(_hero()) - _hero().global_position).y * 0.7
	_shot(Vector3(0.4, face + 0.6, 0.4), Vector3(1.5, face, -4.6), 6.0, 40.0, Vector3(0.7, face + 0.5, -0.2), Vector3(1.5, face, -4.6))
	_turn(_hero(), Vector3(0.6, 0.0, 6.0))
	_say(null, "")
	await _hold(0.5)
	await _ask()
	if _skipped:
		return
	_hero().play_gesture("wave", 1.0, false)
	await _line("hero", _PUNCHLINES[maxi(_choice, 0)])
	_say(null, "")
	# One very long second.
	_everyone(func(guest: ToonActor) -> void: guest.clear_gesture())
	_shot(Vector3(0.0, 5.6, 8.4), Vector3(0.0, 3.9, -7.0), 2.0, 54.0, Vector3(0.0, 5.5, 7.8), Vector3(0.0, 3.9, -7.0))
	await _hold(1.1)


## Three endings on three buttons. There is no wrong one.
func _ask() -> void:
	if _skipped:
		return
	_choice = -1
	_buttons = VBoxContainer.new()
	_buttons.name = "Punchlines"
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var order: Array[int] = [1, 0, 2]
	for index: int in order:
		var pick := Button.new()
		pick.text = _PUNCHLINES[index]
		pick.focus_mode = Control.FOCUS_NONE
		pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pick.add_theme_font_override("font", ToonGui.font())
		for state: String in ["normal", "hover", "pressed"]:
			pick.add_theme_stylebox_override(state, _skip.get_theme_stylebox(state))
			pick.add_theme_color_override("font_%scolor" % ("" if state == "normal" else state + "_"), Color(0.3, 0.17, 0.04))
		ToonGui.button_sounds(pick)
		pick.pressed.connect(func() -> void: _choice = index)
		_buttons.add_child(pick)
	_layer.add_child(_buttons)
	_shout_out("How does the joke end?", Color(1.0, 0.95, 0.7), 0.075, 0.12)
	while _choice < 0 and not _skipped and is_inside_tree():
		var view := get_viewport().get_visible_rect().size
		_buttons.add_theme_constant_override("separation", int(view.y * 0.014))
		for pick: Node in _buttons.get_children():
			(pick as Button).add_theme_font_size_override("font_size", maxi(int(view.y * 0.036), 12))
		_buttons.reset_size()
		_buttons.position = Vector2((view.x - _buttons.size.x) * 0.5, view.y * 0.94 - _buttons.size.y)
		await get_tree().process_frame
	_buttons.queue_free()
	_buttons = null
	_shout.visible = false


func _laughing() -> void:
	if _skipped:
		return
	_shout_out("HA HA HA HA HA!", Color(1.0, 0.86, 0.2), 0.15, 0.86)
	_music.volume_db = 0.0
	_play_music(10.1)
	_sound(_SFX + "KART_Applause_4.ogg", -4.0)
	_everyone(_laugh)
	_laugh(_hero())
	_laugh(_flippy())
	_laugh(_who("lowden"))
	_shake = 0.3
	_shot(Vector3(-4.8, 5.4, 7.0), Vector3(-0.6, 3.8, -6.0), 4.4, 52.0, Vector3(3.6, 5.6, 8.2), Vector3(0.4, 3.8, -6.0))
	for volume: float in [-3.0, -6.0, -4.0]:
		_sound(_EMOTES + "laugh.ogg", volume)
		await _hold(0.55)
	await _hold(1.8)
	_shout.visible = false
	if _skipped:
		return
	_hero().clear_gesture()
	_hero().play_gesture("applause", 1.0, true)
	_turn(_who("officer"), Vector3(-0.2, 0.0, 4.0))
	_who("officer").play_gesture("happy", 1.0, false)
	_shot(Vector3(-0.2, 4.4, 1.6), Vector3(-0.6, 3.4, -5.2), 4.0, 40.0, Vector3(-0.2, 4.3, 1.0), Vector3(-0.6, 3.4, -5.2))
	if _choice == 0:
		await _line("officer", "THAT'S IT! The PAPERWORK! I'm writing it on my hand this time!")
	else:
		await _line("officer", "That's not how it ends at all! It's BETTER!")


## Bent over, holding on to somebody.
func _laugh(guest: ToonActor) -> void:
	guest.clear_gesture()
	guest.set_expression("happy")
	guest.play_gesture(["happy", "victory", "applause"][randi() % 3], 1.25, true)
	_hop(guest)
	var ground := guest.position.y
	var shakes := create_tween()
	shakes.tween_interval(0.5 + randf() * 0.2)
	for turn: int in 8:
		shakes.tween_property(guest, "position:y", ground + 0.16, 0.08)
		shakes.tween_property(guest, "position:y", ground, 0.09)


func _suitcase() -> void:
	if _skipped:
		return
	_say(null, "")
	var justin := _who("justin")
	_quiet()
	_who("birdie").position = Vector3(9.4, 0.0, -2.2)
	_turn(_who("birdie"), _CASE_AT)
	_turn(justin, Vector3(4.0, 0.0, -1.0))
	_shot(Vector3(2.6, 4.7, -0.2), Vector3(7.3, 3.2, -5.7), 8.0, 46.0, Vector3(3.2, 4.5, -1.0), Vector3(7.3, 3.1, -5.7))
	await _line("justin", "I packed for rain. I packed for snow. I even packed for snow on a train.")
	await _line("justin", "I only packed ONE case for this. I never thought that I'd open it!")
	if _skipped:
		return
	_say(null, "")
	_turn(justin, _CASE_AT)
	justin.play_gesture("pushbutton", 1.4, false)
	await _hold(0.7)
	_sound(_SFX + "MG_cannon_adjust.ogg", -4.0)
	var open := create_tween()
	open.tween_property(_lid, "rotation:x", -2.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _hold(0.16)
	_from_case = true
	_burst()
	_shake = 0.35
	_everyone(_hop)
	justin.play_gesture("victory", 1.0, true)
	_shot(Vector3(0.0, 6.4, 11.6), Vector3(1.2, 5.0, -7.0), 4.0, 56.0, Vector3(0.0, 6.2, 10.4), Vector3(0.8, 5.0, -7.0))
	await _hold(3.4)


func _thank_you() -> void:
	if _skipped:
		return
	var lord := _who("lowden")
	_turn(lord, _HERO_SPOT)
	_turn(_hero(), _LOWDEN_AT)
	_quiet()
	_shot(Vector3(1.0, 4.4, 1.0), Vector3(3.1, 3.6, -6.4), 9.0, 42.0, Vector3(1.5, 4.2, -0.2), Vector3(3.3, 3.6, -6.6))
	if _music != null:
		var hush := create_tween()
		hush.tween_property(_music, "volume_db", -30.0, 0.8)
	lord.play_gesture("think", 1.0, false)
	await _line("lowden", "AHEM! I... WE... YOU...", 1.6)
	await _line("lowden", "...", 1.5)
	_everyone(func(guest: ToonActor) -> void:
		guest.set_expression("surprised")
		_turn(guest, _LOWDEN_AT))
	if _skipped:
		return
	lord.play_gesture("bow", 1.0, false)
	_say(lord, "thank you")
	await _hold(1.0)
	# Even that shakes the windows.
	_sound(_SFX + "MG_cannon_hit_tower.ogg", -2.0)
	_sound(_BATTLE + "AA_sound_Opera_Singer_Cog_Glass.ogg", -8.0)
	_shake = 1.1
	_shot(Vector3(0.0, 6.6, 12.0), Vector3(0.0, 5.2, -8.0), 2.0, 58.0)
	_everyone(func(guest: ToonActor) -> void: guest.play_gesture("cringe", 1.0, false))
	await _hold(1.9)
	_everyone(func(guest: ToonActor) -> void: guest.set_expression("normal"))


func _who_approved() -> void:
	if _skipped:
		return
	_say(null, "")
	_flippy().position = Vector3(-2.6, 0.0, -6.0)
	_who("officer").position = Vector3(-6.4, 0.0, -6.6)
	_turn(_who("lowden"), _BOARD)
	_turn(_flippy(), _BOARD)
	_everyone(func(guest: ToonActor) -> void:
		guest.clear_gesture()
		_turn(guest, _BOARD))
	_turn(_hero(), _BOARD)
	_shot(Vector3(-1.4, 5.0, 0.6), Vector3(-3.0, 4.6, -9.0), 5.0, 48.0, Vector3(-1.2, 5.0, -0.4), Vector3(-2.4, 4.8, -9.4))
	_flippy().play_gesture("think", 1.0, false)
	await _line("flippy", "That's the Director taken care of.")
	_say(null, "")
	_shot(Vector3(0.0, 5.4, 0.6), Vector3(0.0, 5.3, -10.5), 5.0, 46.0, Vector3(0.0, 5.2, -2.2), Vector3(0.0, 4.9, -10.5))
	await _hold(1.4)
	await _line("flippy", "Now, who approved him?", 2.6)


## Back in the empty lab, one Protobot was never switched off.
func _still_on() -> void:
	if _skipped:
		return
	_say(null, "")
	await _fade(1.0, 0.8, true)
	if _skipped:
		return
	if _music != null:
		_music.stop()
	_build_lab()
	_sound("res://assets/buildings/boss/mastermind_zap.ogg", -16.0)
	_shot(_LAB_AT + Vector3(7.0, 5.6, 21.0), _LAB_AT + Vector3(0.0, 4.6, 0.0), 6.0, 42.0, _LAB_AT + Vector3(3.6, 5.2, 14.6), _LAB_AT + Vector3(0.0, 4.6, 0.0))
	await _fade(0.0, 1.2)
	await _hold(1.2)
	await _cog_line("Why did the Cog cross the road?", "question", "speak", 3.2)
	await _hold(0.8)
	_shot(_LAB_AT + Vector3(2.2, 5.6, 10.6), _LAB_AT + Vector3(0.0, 5.2, 0.0), 9.0, 40.0, _LAB_AT + Vector3(1.0, 5.8, 8.2), _LAB_AT + Vector3(0.0, 5.4, 0.0))
	await _cog_line("To get to the paperwork... on the other side.", "statement", "finger-wag", 3.4)
	await _hold(1.3)
	await _cog_line("Ha.", "grunt", "", 1.3)
	await _hold(0.7)
	await _cog_line("Ha ha!", "grunt", "smile", 1.4)
	if _skipped:
		return
	_cog_bounce()
	_shot(_LAB_AT + Vector3(0.8, 6.0, 7.4), _LAB_AT + Vector3(0.0, 5.6, 0.0), 4.0, 38.0, _LAB_AT + Vector3(4.0, 7.4, 24.0), _LAB_AT + Vector3(0.0, 4.2, 0.0))
	await _cog_line("HA HA HA HA HA!", "murmur", "song-and-dance", 3.6)
	# Out go the lights, and the laughing goes on.
	_say(null, "")
	if not _skipped:
		_cover.color = Color.BLACK
		_sound(_VOICE + "murmur.mp3", -10.0)
	await _hold(1.3)


# ---------------------------------------------------------------- the set

func _build_set() -> void:
	_model("frame", _BOARD)
	_board = _model("board", _BOARD + Vector3.UP * _AXLE)
	_sheet = _SHEET.new()
	_sheet.position.z = 0.02
	_board.add_child(_sheet)
	_sheet.light_all(1.0)
	# Its back is in front, with the name on it.
	_board.rotation.x = PI
	_model("cake", Vector3(-11.6, 0.0, -8.6))
	_model("gifts", Vector3(12.4, 0.0, -9.6), -0.5)
	_model("case", _CASE_AT, 0.25)
	_lid = _model("case_lid", Vector3.ZERO)
	_lid.reparent(get_node("case"), false)
	_lid.position = _LID
	var label := Label3D.new()
	label.text = "IN CASE\nWE WIN"
	label.font = ToonGui.font()
	label.font_size = 72
	label.outline_size = 0
	label.modulate = Color(0.24, 0.14, 0.08)
	label.pixel_size = 0.0046
	label.double_sided = false
	label.position = Vector3(0.0, 0.42, 0.75)
	label.rotation.x = -PI * 0.5
	_lid.add_child(label)
	for row: Array in [[Vector3(-7.6, 0.0, -11.4), 0.2], [Vector3(7.6, 0.0, -11.4), 2.9], [Vector3(-14.4, 0.0, -4.8), 1.2], [Vector3(14.8, 0.0, -5.4), 4.4]]:
		_model("weight", row[0] as Vector3, float(row[1]))
		var bunch := _model("balloons", (row[0] as Vector3) + Vector3.UP, float(row[1]))
		bunch.set_meta("sways", float(row[1]))
	_banner = _model("banner", Vector3(0.0, 12.4, -11.8))
	var words := Label3D.new()
	words.text = "THANK YOU, %s!" % _hero_name().to_upper()
	words.font = ToonGui.sign_font()
	words.font_size = 96
	words.outline_size = 0
	words.modulate = Color(1.0, 0.93, 0.5)
	words.double_sided = false
	var wide := words.font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	words.pixel_size = minf(12.6 / maxf(wide, 1.0), 0.0165)
	words.position = Vector3(0.0, -0.42, 0.34)
	_banner.add_child(words)
	for row: Array in [["pink", -9.6, -9.0], ["blue", 9.8, -9.4], ["yellow", 7.0, -13.0], ["pink", -6.6, -13.4]]:
		_model("streamer_" + String(row[0]), Vector3(float(row[1]), 17.5, float(row[2])), float(row[1]))
	for row: Array in _FRIENDS:
		_add(String(row[0]), _from_shop(int(row[1])), row[2] as Vector3, {"hat": int(row[3])}, "", _shop_key(int(row[1])))
	for row: Array in _LEADERS:
		_ranger(String(row[0]), _RESISTANCE.crew(String(row[1]))[0] as Array, row[2] as Vector3)
	_ranger("lowden", _RESISTANCE.crew("toon_hall.tscn")[0] as Array, _LOWDEN_AT)
	_add("officer", _officer_style(), _OFFICER_AT, {}, "", _LOOKS.officer_key(2520, 0))
	_add("flippy", _hall_style("_FLIPPY"), _FLIPPY_SPOT, {}, "", "2001")
	var me := ToonRoster.selected_style()
	if me == null:
		me = ToonStyle.new()
	_add("hero", me, _HERO_SPOT, CatalogCloset.accessory_ids(), "")
	_make_confetti()


## The one from Toontown Central, who has been trying to tell this joke since the first day.
func _officer_style() -> ToonStyle:
	var rows: Dictionary = (_HQ as GDScript).get_script_constant_map()["_OFFICERS"]
	var style: ToonStyle = _hall.call("_style", rows[2520][0])
	style.first_name = "HQ Officer"
	return style


func _quiet() -> void:
	_everyone(func(guest: ToonActor) -> void:
		guest.clear_gesture()
		guest.set_expression("normal"))
	for id: String in ["flippy", "hero", "lowden"]:
		_who(id).clear_gesture()


func _build_lab() -> void:
	var lab := (load(_LAB) as PackedScene).instantiate() as Node3D
	lab.name = "Lab"
	add_child(lab)
	lab.position = _LAB_AT
	var row: Dictionary = {}
	for made: Dictionary in CogCatalog.cog_rows():
		if String(made["code"]) == "te":
			row = made.duplicate()
	row["level"] = 5
	_cog = StreetCog.new()
	add_child(_cog)
	_cog.present(row, CogCatalog.data().get("timing", {}) as Dictionary)
	_cog.call("_release_nametag")
	_cog.set_process(false)
	_cog.set("_detail", 2)
	_cog.position = _LAB_AT
	_cog.rotation.y = PI
	# There is nothing behind the door.
	var wall := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(120.0, 60.0)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.01, 0.01, 0.03)
	sheet.material = black
	wall.mesh = sheet
	var low := 0.0
	for item: Node in lab.find_children("*", "MeshInstance3D", true, false):
		var box := (item as MeshInstance3D).global_transform * (item as MeshInstance3D).get_aabb()
		low = minf(low, to_local(box.position).z)
		low = minf(low, to_local(box.end).z)
	add_child(wall)
	wall.position = _LAB_AT + Vector3(0.0, 10.0, low - 1.0)
	# Everything else is switched off.
	var fade := Gradient.new()
	fade.set_color(0, Color(0.02, 0.03, 0.12, 0.12))
	fade.set_color(1, Color(0.0, 0.0, 0.05, 0.94))
	fade.add_point(0.34, Color(0.01, 0.02, 0.1, 0.42))
	var glow := GradientTexture2D.new()
	glow.gradient = fade
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.75)
	_dark_edge = TextureRect.new()
	_dark_edge.texture = glow
	_dark_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dark_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_dark_edge)
	_layer.move_child(_dark_edge, _cover.get_index())


func _cog_line(text: String, voice: String, move: String, seconds: float) -> void:
	if _skipped:
		return
	_cog_key = move
	_cog_age = 0.0
	_talker = _cog
	_bubble.visible = true
	ToonGui.show_speech(_words, text, 22)
	_sound(_VOICE + voice + ".mp3", -4.0)
	await _hold(seconds)
	_say(null, "")


func _cog_bounce() -> void:
	var ground := _cog.position.y
	var shakes := create_tween()
	for turn: int in 15:
		shakes.tween_property(_cog, "position:y", ground + 0.3, 0.1).set_ease(Tween.EASE_OUT)
		shakes.tween_property(_cog, "position:y", ground, 0.11).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	super(delta)
	if _cog != null:
		_cog_age += delta
		if _cog_key != "":
			_cog.play_attack(_cog_key, _cog_age)
		else:
			_cog.call("_idle", delta)


## Justin's confetti comes out of the case. Everybody else's comes from the sides.
func _move_confetti(delta: float) -> void:
	super(delta)
	if not _from_case or _confetti_age < 0.0:
		return
	for index: int in _CONFETTI:
		var luck := fmod(index * 0.61803, 1.0)
		var other := fmod(index * 0.7548, 1.0)
		var third := fmod(index * 0.5698, 1.0)
		var push := 1.0 - exp(-_confetti_age * 2.2)
		var out := Vector3((luck - 0.62) * 30.0, 8.0 + other * 9.0, (third - 0.3) * 16.0)
		var at := _CASE_AT + Vector3.UP * 0.8 + out * push
		at.y -= maxf(_confetti_age - 0.5, 0.0) * (1.9 + luck * 1.4)
		at.x += sin(_confetti_age * 2.6 + index) * 0.5 * push
		at.y = maxf(at.y, 0.12 + 0.002 * (index % 9))
		var spin := Basis.from_euler(Vector3(_confetti_age * (3.0 + luck * 5.0) + index, index, _confetti_age * 2.0)) if at.y > 0.2 else Basis.from_euler(Vector3(PI * 0.5, index, 0.0))
		_confetti.set_instance_transform(index, Transform3D(spin, at))
