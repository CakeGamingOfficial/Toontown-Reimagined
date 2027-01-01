extends Node3D

## The party in Toon Hall that ends the main story. Flippy has everybody hide, the eight pieces
## of the blueprint go together, and a pie turns it over to show who approved it.
##
## Only the Toon who came to see Flippy sees it. The guests are here for the party alone, and
## everybody who really stands in the hall is out of sight until it is over. Its middle is the
## middle of the hall, and -z points at the stage with the red curtains.

signal finished

const _SHEET := preload("res://scenes/ending/blueprint_sheet.gd")
const _SHOP := preload("res://scenes/interiors/shop_door.gd")
const _LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _RESISTANCE := preload("res://scenes/resistance/resistance.gd")
const _RANGER := preload("res://scenes/resistance/resistance_toon.gd")
const _ART := "res://assets/ending/"
const _SFX := "res://assets/audio/sfx/"
const _BATTLE := "res://assets/audio/battle/"
const _EMOTES := "res://assets/audio/emotes/"
const _GAGS := "res://assets/battle/gags/"
const _STAGE_TURN := PI * 0.25
const _INK := Color(0.05, 0.05, 0.08)
const _AXLE := 5.4
const _BOARD := Vector3(0.0, 0.0, -10.5)
const _TABLE := Vector3(-11.0, 0.0, -8.4)
const _TABLE_TURN := 0.5
## Over the bookshelf in Flippy's office.
const _KEPT_AT := Vector3(-76.2, 11.2, -19.55)
## Everybody Flippy invited: who, their shop, where they stand, a hat, and what they throw.
const _GUESTS: Array = [
	["pete", 2516, Vector3(-11.4, 0.0, -3.0), 118, "creampie"],
	["billy", 1627, Vector3(-7.8, 0.0, 0.2), 163, "fruitpie"],
	["lima", 5830, Vector3(-7.4, 0.0, -4.0), 138, "squirting-flower"],
	["charlie", 4737, Vector3(4.2, 0.0, -6.0), 118, "bikehorn"],
	["fan1", 4803, Vector3(10.2, 0.0, -5.6), 175, "whistle"],
	["fan2", 4807, Vector3(13.2, 0.0, -4.6), 118, "megaphone"],
	["fan3", 4819, Vector3(10.6, 0.0, -1.8), 125, "bikehorn"],
	["nat", 9741, Vector3(7.0, 0.0, -5.4), 118, "creampie-slice"],
	["blake", 3724, Vector3(7.1, 0.0, -1.6), 170, "fruitpie-slice"],
	["penny", 19616, Vector3(3.8, 0.0, -1.8), 175, "flowerpot"],
	["watson", 7712, Vector3(-3.9, 0.0, -0.4), 128, "popcorn"],
]
const _BIRDIE_AT := Vector3(-2.2, 0.0, -3.4)
const _FLIPPY_AT := Vector3(-4.9, 0.0, -6.8)
const _HERO_AT := Vector3(0.6, 0.0, -4.4)
const _CONFETTI := 420
const _CONFETTI_COLORS: Array[Color] = [Color(0.94, 0.26, 0.26), Color(1.0, 0.84, 0.26), Color(0.28, 0.58, 0.96), Color(0.38, 0.8, 0.38), Color(1.0, 0.56, 0.76), Color(0.66, 0.42, 0.9)]

var _hall: Node3D
var _camera: Camera3D
var _layer: CanvasLayer
var _cover: ColorRect
var _bubble: PanelContainer
var _words: Label
var _shout: Label
var _skip: Button
var _people: Dictionary = {}
var _board: Node3D
var _sheet: _SHEET
var _banner: Node3D
var _cream: Node3D
var _music: AudioStreamPlayer
var _sting: AudioStreamPlayer
var _confetti: MultiMesh
var _confetti_age := -1.0
var _clock := 0.0
var _skipped := false
var _clicked := false
var _talker: Node3D = null
var _hidden: Array[Node] = []
var _layers: Array[CanvasLayer] = []
var _was: Camera3D = null
var _hall_music: AudioStreamPlayer = null
var _hall_db := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _look_from := Vector3.FORWARD
var _look_to := Vector3.FORWARD
var _lens := Vector2(50.0, 50.0)
var _shot_age := 0.0
var _shot_long := 1.0
var _shake := 0.0
var _sway := 0.0
var _tossed: Array[Dictionary] = []
var _beat_ceo := false
var _beat_crd := false


## Plays the whole party in the Toon Hall this Toon is standing in.
static func play(hall: Node3D) -> void:
	var party := (load("res://scenes/ending/ending_party.gd") as GDScript).new() as Node3D
	party.name = "EndingParty"
	hall.add_child(party)
	await Signal(party, "finished")


## Flippy keeps the finished blueprint over his bookshelf, for the Toons who were at the party.
static func hang_blueprint(hall: Node3D) -> void:
	var tasks := ToonTasks.live()
	if tasks == null or not tasks.ending_seen() or hall.has_node("Blueprint"):
		return
	var frame := (load(_ART + "board.glb") as PackedScene).instantiate() as Node3D
	frame.name = "Blueprint"
	hall.add_child(frame)
	_paint(frame)
	var sheet := _SHEET.new()
	sheet.position.z = 0.02
	frame.add_child(sheet)
	sheet.light_all(1.0)
	# Its back is what matters, and that is upside down until the frame is turned over.
	frame.position = _KEPT_AT
	frame.basis = Basis.from_euler(Vector3(PI, PI, 0.0)).scaled(Vector3.ONE * 0.44)


func _ready() -> void:
	_hall = get_parent() as Node3D
	rotation.y = _STAGE_TURN
	var counts := CogGallery._counts()
	_beat_ceo = int(counts.get("boss_ceo", 0)) > 0
	_beat_crd = int(counts.get("boss_crd", 0)) > 0
	_build_screen()
	_run()


func _exit_tree() -> void:
	_put_back()


# ---------------------------------------------------------------- the story

func _run() -> void:
	await _fade(1.0, 0.5)
	_take_over()
	_build_set()
	await get_tree().process_frame
	await _dark()
	await _surprise()
	await _meet_guests()
	await _put_together()
	await _wires_cut()
	await _pie()
	await _signature()
	await _silence()
	await _lowden()
	await _dance()
	_skip.visible = false
	_say(null, "")
	_shout.visible = false
	await _fade(1.0, 0.7, true)
	_put_back()
	hang_blueprint(_hall)
	var left := create_tween()
	left.tween_property(_cover, "color:a", 0.0, 0.5)
	await left.finished
	finished.emit()
	queue_free()


## Everybody is hiding. All that shows is their eyes.
func _dark() -> void:
	_skip.visible = true
	var eyes := _eyes()
	_whisper("Shh! Here they come!")
	await _hold(1.5)
	_sound(_EMOTES + "laugh.ogg", -14.0)
	_whisper("Who is standing on my foot?")
	await _hold(1.5)
	_whisper("That is not a foot. That is the cake.")
	await _hold(1.7)
	eyes.queue_free()
	_shout.visible = false


func _surprise() -> void:
	if _skipped:
		return
	_shot(Vector3(0.0, 6.6, 12.5), Vector3(0.0, 4.6, -9.0), 4.6, 58.0, Vector3(0.0, 5.8, 9.4), Vector3(0.0, 4.8, -9.0))
	_everyone(func(guest: ToonActor) -> void: _turn(guest, Vector3(0.0, 0.0, 14.0)))
	_cover.color = Color(1.0, 1.0, 0.92, 1.0)
	var flash := create_tween()
	flash.tween_property(_cover, "color:a", 0.0, 0.35)
	_sound(_SFX + "Photo_shutter.ogg")
	_sound(_SFX + "KART_Applause_3.ogg", -3.0)
	_play_music()
	_burst()
	_everyone(func(guest: ToonActor) -> void: guest.play_gesture("happy", 1.0, true))
	_everyone(_hop)
	_shout_out("SURPRISE!", Color(1.0, 0.86, 0.2), 0.15, 0.36)
	await _hold(3.2)
	_shout.visible = false


func _meet_guests() -> void:
	if _skipped:
		return
	_everyone(func(guest: ToonActor) -> void: guest.play_gesture("applause", 1.0, true))
	_hero().play_gesture("happy", 1.0, true)
	_shot(Vector3(-2.6, 4.4, 11.4), Vector3(-7.6, 2.9, -2.0), 8.0, 44.0, Vector3(-3.4, 4.3, 10.4), Vector3(-7.4, 2.9, -2.0))
	_names(["pete", "billy", "lima", "watson"], true)
	_toss(["pete", "billy", "watson"])
	await _line("watson", "I brought popcorn! I have a lot of popcorn.")
	_toss(["lima"])
	await _line("lima", "I knew that it was a party. I found clues. They were balloons.")
	_names(["pete", "billy", "lima", "watson"], false)
	if _skipped:
		return
	_names(["fan1", "fan2", "fan3", "nat", "blake", "penny", "charlie"], true)
	_shot(Vector3(2.4, 4.4, 11.0), Vector3(7.8, 2.9, -3.0), 8.0, 48.0, Vector3(3.2, 4.3, 10.0), Vector3(8.0, 2.9, -3.0))
	_toss(["penny", "charlie", "fan2"])
	await _line("nat", "I stayed awake for this! I only fell in the punch once.")
	_toss(["fan1", "fan3", "blake"])
	_sound(_SFX + "KART_Applause_2.ogg", -4.0)
	await _line("blake", "It is so warm in here! I only need four coats.")
	_names(["fan1", "fan2", "fan3", "nat", "blake", "penny", "charlie"], false)


func _put_together() -> void:
	if _skipped:
		return
	_everyone(func(guest: ToonActor) -> void:
		guest.clear_gesture()
		_turn(guest, _BOARD))
	_turn(_hero(), _BOARD)
	_turn(_flippy(), _HERO_AT)
	_shot(Vector3(5.2, 5.0, 4.6), Vector3(-1.4, 4.2, -9.0), 7.4, 50.0, Vector3(3.6, 5.2, 3.2), Vector3(-0.8, 4.9, -10.0))
	_flippy().play_gesture("wave", 1.0, true)
	_pieces_fly()
	await _line("flippy", "One piece from every playground. You found them all!", 3.3)
	_shot(Vector3(0.0, 5.6, 3.4), Vector3(0.0, 5.3, -10.5), 3.4, 46.0, Vector3(0.0, 5.5, 1.6), Vector3(0.0, 5.4, -10.5))
	await _hold(3.4)


func _wires_cut() -> void:
	if _skipped:
		return
	_shot(Vector3(4.6, 4.6, 1.8), Vector3(-2.2, 4.7, -9.6), 5.0, 48.0, Vector3(3.6, 4.6, 1.2), Vector3(-2.0, 4.8, -9.6))
	_turn(_flippy(), Vector3(1.5, 0.0, 4.0))
	_flippy().play_gesture("wave", 1.0, true)
	_sound("res://assets/buildings/boss/mastermind_zap.ogg", -5.0)
	var off := create_tween()
	for level: float in [0.2, 1.0, 0.1, 0.7, 0.0]:
		off.tween_callback(func() -> void: _sheet.set_power(level)).set_delay(0.13)
	await _line("flippy", "And the wires are cut. Nobody is going to steal another joke!")
	_everyone(func(guest: ToonActor) -> void: guest.play_gesture("victory", 1.0, true))
	_everyone(_hop)
	_burst()
	_sound(_SFX + "KART_Applause_4.ogg", -3.0)
	_shot(Vector3(0.0, 6.6, 11.0), Vector3(0.0, 4.4, -8.0), 2.4, 56.0, Vector3(0.0, 6.4, 10.0), Vector3(0.0, 4.4, -8.0))
	await _hold(2.3)


## Billy Budd aims at Charlie Carp, who has seen this one before.
func _pie() -> void:
	if _skipped:
		return
	var billy := _who("billy")
	var charlie := _who("charlie")
	charlie.position = Vector3(1.4, 0.0, -7.6)
	_hero().position = Vector3(4.6, 0.0, -4.6)
	_who("flippy").clear_gesture()
	_everyone(func(guest: ToonActor) -> void: guest.play_gesture("applause", 1.0, true))
	_turn(billy, charlie.position)
	_turn(charlie, billy.position)
	_shot(Vector3(-11.4, 4.7, 7.0), Vector3(-1.4, 3.6, -7.0), 3.0, 46.0, Vector3(-10.8, 4.7, 6.4), Vector3(-1.4, 3.7, -7.0))
	_say(billy, "Pie for you, Charlie!")
	billy.play_gesture("throw", 1.9, false)
	var pie := _gag("creampie")
	var hand := billy.find_child("def_joint_right_hold", true, false) as Node3D
	var held := 0.0
	while held < 1.42 and not _skipped:
		await get_tree().process_frame
		held += get_process_delta_time()
		if hand != null:
			pie.global_transform = Transform3D(hand.global_basis.orthonormalized().scaled(Vector3.ONE * clampf(held * 2.4, 0.01, 1.0)), hand.global_position)
	if _skipped:
		pie.queue_free()
		return
	_sound(_BATTLE + "AA_pie_throw_only.ogg")
	charlie.play_gesture("duck", 1.5, false)
	_say(null, "")
	var start := pie.position
	var target := _BOARD + Vector3(0.6, _AXLE + 1.9, 0.35)
	var flown := 0.0
	while flown < 1.0:
		await get_tree().process_frame
		flown = minf(flown + get_process_delta_time() / 0.55, 1.0)
		pie.position = start.lerp(target, flown) + Vector3.UP * sin(flown * PI) * 1.1
		pie.rotation += Vector3(6.0, 2.0, 0.0) * get_process_delta_time()
	pie.queue_free()
	_splat(Vector3(0.6, 1.9, 0.22))
	_sound(_BATTLE + "AA_wholepie_only.ogg")
	_music.stop()
	_sound(_SFX + "MG_cannon_hit_tower.ogg", -4.0)
	_shake = 0.5
	_shot(Vector3(2.0, 5.2, 5.6), Vector3(0.0, 5.2, -10.5), 4.0, 50.0, Vector3(1.0, 5.2, 4.0), Vector3(0.0, 5.3, -10.5))
	_everyone(func(guest: ToonActor) -> void:
		guest.play_gesture("cringe", 1.0, false)
		_turn(guest, _BOARD))
	_who("flippy").play_gesture("cringe", 1.0, false)
	_turn(_who("flippy"), _BOARD)
	# Seven half turns, so it stops with its back to them.
	_sound(_SFX + "MG_sfx_travel_game_turntble_rotate_2.ogg", -3.0)
	var spin := create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	spin.tween_property(_board, "rotation:x", PI * 7.0, 3.0)
	spin.tween_property(_board, "rotation:x", PI * 7.0 + 0.09, 0.22).set_trans(Tween.TRANS_SINE)
	spin.tween_property(_board, "rotation:x", PI * 7.0, 0.3).set_trans(Tween.TRANS_SINE)
	await _hold(3.4)


func _signature() -> void:
	if _skipped:
		return
	_everyone(func(guest: ToonActor) -> void: guest.play_gesture("confused", 1.0, true))
	_shot(Vector3(-0.6, 4.6, 0.6), Vector3(-3.2, 4.6, -8.6), 3.4, 46.0, Vector3(-1.0, 4.6, 0.0), Vector3(-3.0, 4.6, -8.8))
	await _line("flippy", "Wait. There is something on the back.")
	_say(null, "")
	if _skipped:
		return
	_sting = _sound(_ART + "signature.ogg", 1.0)
	_shot(Vector3(0.0, 5.4, 1.4), Vector3(0.0, 5.4, -10.5), 8.4, 46.0, Vector3(0.0, 5.4, -0.9), Vector3(0.0, 5.4, -10.5))
	_who("flippy").position.x = -6.8
	_who("charlie").position = Vector3(6.6, 0.0, -7.4)
	await _hold(0.4)
	for step: int in 8:
		var index := _SHEET.from_back(step % 4, floori(step / 4.0))
		var glow := create_tween()
		glow.tween_method(func(amount: float) -> void: _sheet.light(index, amount), 0.0, 1.0, 0.5)
		await _hold(0.42)
	await _hold(4.0)


func _silence() -> void:
	if _skipped:
		return
	_everyone(func(guest: ToonActor) -> void:
		guest.clear_gesture()
		guest.set_expression("surprised")
		_turn(guest, _BOARD + Vector3(0.0, 0.0, 6.0)))
	_hero().clear_gesture()
	_turn(_hero(), _FLIPPY_AT)
	_who("flippy").position = Vector3(-1.6, 0.0, -7.0)
	_who("flippy").clear_gesture()
	_turn(_who("flippy"), Vector3(1.0, 0.0, 4.0))
	# Nobody moves, except for one balloon.
	_shot(Vector3(0.0, 5.6, 9.6), Vector3(0.0, 4.0, -8.0), 3.4, 54.0, Vector3(0.0, 5.4, 9.0), Vector3(0.0, 4.0, -8.0))
	var balloon := _model("balloon", Vector3(5.6, 5.0, -4.6))
	var rise := create_tween()
	rise.tween_property(balloon, "position:y", 9.4, 1.9)
	await _hold(1.9)
	balloon.queue_free()
	if _skipped:
		return
	_sound("res://assets/buildings/boss/mastermind_pop.ogg", 4.0)
	_everyone(_hop)
	_hop(_hero())
	await _hold(1.1)
	_shot(Vector3(2.0, 4.4, 0.4), Vector3(-1.6, 3.9, -8.0), 9.0, 44.0, Vector3(1.4, 4.3, -0.2), Vector3(-1.5, 3.9, -8.0))
	_who("flippy").play_gesture("think", 1.0, false)
	await _line("flippy", "The Grand Chairman? I have never heard of a Grand Chairman.")
	if _people.has("birdie") and not _skipped:
		_shot(Vector3(0.8, 4.0, 3.0), Vector3(-2.0, 3.4, -3.4), 5.0, 44.0, Vector3(0.5, 4.0, 2.6), Vector3(-2.0, 3.4, -3.4))
		_turn(_who("birdie"), Vector3(-1.0, 0.0, 4.0))
		_who("birdie").play_gesture("shrug", 1.0, true)
		await _line("birdie", "Chairman? The C.E.O. was yelling about a Chairman! I thought that he wanted a chair.")
		_shot(Vector3(2.0, 4.4, 0.4), Vector3(-1.6, 3.9, -8.0), 5.0, 44.0, Vector3(1.4, 4.3, -0.2), Vector3(-1.5, 3.9, -8.0))
	_who("flippy").clear_gesture()
	await _line("flippy", "Save some of the cake, everyone. I do not think we are finished.")
	_say(null, "")


## Lord Lowden Clear comes in by air.
func _lowden() -> void:
	if _skipped:
		return
	var lord := _who("lowden")
	var turned := Basis(Vector3.UP, _TABLE_TURN)
	var land := _TABLE + turned * Vector3(1.9, 2.32, 0.1)
	_shot(Vector3(-3.4, 5.6, 5.4), Vector3(-10.0, 5.0, -8.2), 2.4, 50.0, Vector3(-4.0, 5.5, 4.6), Vector3(-10.0, 5.0, -8.2))
	_sound(_BATTLE + "incoming_whistleALT.ogg", -4.0)
	lord.visible = true
	_who("lima").position = Vector3(-4.4, 0.0, -5.4)
	_turn(lord, Vector3(2.0, 0.0, 8.0))
	lord.play_gesture("jump", 1.0, true)
	var from := Vector3(-22.0, 15.0, 4.0)
	var fallen := 0.0
	while fallen < 1.0 and not _skipped:
		await get_tree().process_frame
		fallen = minf(fallen + get_process_delta_time() / 0.95, 1.0)
		lord.position = from.lerp(land, fallen) + Vector3.UP * sin(fallen * PI) * 2.0
	lord.position = land
	_sound(_BATTLE + "Toon_bodyfall_synergy.ogg")
	_shake = 0.6
	var cake := get_node("cake") as Node3D
	var bounce := create_tween()
	bounce.tween_property(cake, "position:y", cake.position.y + 1.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	bounce.tween_property(cake, "position:y", cake.position.y, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_everyone(func(guest: ToonActor) -> void:
		guest.set_expression("normal")
		_turn(guest, _TABLE))
	_everyone(_hop)
	_turn(_hero(), _TABLE)
	lord.play_gesture("salute", 1.0, false)
	await _hold(0.6)
	_shot(Vector3(-3.0, 6.4, 1.0), Vector3(-9.6, 5.8, -8.4), 9.0, 46.0, Vector3(-3.6, 6.4, 0.4), Vector3(-9.6, 5.8, -8.4))
	await _line("lowden", "GOOD PARTY! GOOD POPCORN! ONE COG AT A TIME!")
	lord.play_gesture("victory", 1.0, true)
	if _beat_crd:
		await _line("lowden", "NOW GO AND ASK THE DIRECTOR WHO THIS CHAIRMAN IS! ASK LOUDLY!")
	else:
		await _line("lowden", "THERE IS STILL A DIRECTOR OUT THERE! GET YOUR PROTOBOT SUIT READY!")
	_say(null, "")


func _dance() -> void:
	if _skipped:
		return
	_who("flippy").position = _FLIPPY_AT + Vector3(1.4, 0.0, 2.0)
	_hero().position = Vector3(0.6, 0.0, -2.6)
	_turn(_hero(), Vector3(0.0, 0.0, 14.0))
	_turn(_who("flippy"), Vector3(0.0, 0.0, 14.0))
	_who("charlie").position = Vector3(3.6, 0.0, -5.2)
	_play_music(10.1)
	_everyone(func(guest: ToonActor) -> void:
		_turn(guest, Vector3(0.0, 0.0, 14.0))
		guest.play_gesture("happy-dance", 1.0, true))
	_who("flippy").play_gesture("happy-dance", 1.0, true)
	_hero().play_gesture("victory", 1.0, true)
	_burst()
	_sound(_SFX + "KART_Applause_1.ogg", -3.0)
	_shot(Vector3(-5.0, 5.6, 9.6), Vector3(0.0, 4.6, -7.0), 7.0, 54.0, Vector3(4.4, 6.8, 11.6), Vector3(0.0, 5.2, -7.0))
	await _hold(1.6)
	if not _skipped:
		_shout_out("The End... for now!", Color(1.0, 0.86, 0.2), 0.12, 0.88)
	await _hold(2.6)
	_burst()
	await _hold(2.4)


# ---------------------------------------------------------------- the hall

## The real hall goes quiet, and everybody in it steps out of the picture.
func _take_over() -> void:
	_was = get_viewport().get_camera_3d()
	for layer: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if layer != _layer and (layer as CanvasLayer).visible:
			_layers.append(layer as CanvasLayer)
			(layer as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.near = 0.1
	_camera.far = 600.0
	add_child(_camera)
	_camera.make_current()
	_hall_music = _hall.get_node_or_null("NeighborhoodMusic") as AudioStreamPlayer
	if _hall_music != null:
		_hall_db = _hall_music.volume_db
		_hall_music.volume_db = -80.0
	_clear_hall()
	# The Silly Meter's sign is part of the building.
	var sign_post := _hall.find_child("sillyOMeterSign", true, false) as Node3D
	if sign_post != null:
		_hide(sign_post)


func _clear_hall() -> void:
	for node: Node in _hall.get_children():
		if node == self or not node is Node3D or node is Camera3D or node.name == "Geometry":
			continue
		if node.name == "ToonResistance":
			for crew: Node in node.get_children():
				if crew is StaticBody3D:
					_hide(crew as Node3D)
			continue
		if node.name == "GuildDesk":
			continue
		_hide(node as Node3D)
	var walker := _hall.get_node_or_null("PlaygroundToon")
	if walker != null and walker.get("_remotes") != null:
		for other: Node3D in (walker.get("_remotes") as RemoteToons).shown_toons():
			_hide(other)


func _hide(node: Node3D) -> void:
	if node.visible:
		node.visible = false
		if not _hidden.has(node):
			_hidden.append(node)


func _put_back() -> void:
	for layer: CanvasLayer in _layers:
		if is_instance_valid(layer):
			layer.visible = true
	_layers.clear()
	for node: Node in _hidden:
		if is_instance_valid(node):
			(node as Node3D).visible = true
	_hidden.clear()
	if is_instance_valid(_hall_music):
		_hall_music.volume_db = _hall_db
	_hall_music = null
	if is_instance_valid(_was) and _was.is_inside_tree():
		_was.make_current()
	_was = null
	if is_instance_valid(_music):
		_music.stop()
	if is_instance_valid(_sting):
		_sting.stop()


func _build_set() -> void:
	var table := _model("table", _TABLE, _TABLE_TURN)
	var turned := Basis(Vector3.UP, _TABLE_TURN)
	_model("cake", _TABLE + turned * Vector3(-2.2, 2.3, 0.0), _TABLE_TURN)
	table.name = "table"
	_model("gifts", Vector3(11.6, 0.0, -10.2), -0.5)
	_model("frame", _BOARD)
	_board = _model("board", _BOARD + Vector3.UP * _AXLE)
	_sheet = _SHEET.new()
	_sheet.position.z = 0.02
	_board.add_child(_sheet)
	_sheet.set_power(1.0)
	for piece: MeshInstance3D in _sheet.pieces():
		piece.visible = false
	for row: Array in [[Vector3(-7.4, 0.0, -11.6), 0.2, 1.0], [Vector3(7.4, 0.0, -11.6), 2.9, 1.0], [Vector3(-14.6, 0.0, -4.6), 1.2, 0.9], [Vector3(14.8, 0.0, -5.4), 4.4, 0.9]]:
		_model("weight", row[0] as Vector3, float(row[1]))
		var bunch := _model("balloons", (row[0] as Vector3) + Vector3.UP * 1.0, float(row[1]))
		bunch.scale = Vector3.ONE * float(row[2])
		bunch.set_meta("sways", float(row[1]))
	_banner = _model("banner", Vector3(0.0, 12.4, -11.8))
	var words := Label3D.new()
	words.text = "HOORAY FOR %s!" % _hero_name().to_upper()
	words.font = ToonGui.sign_font()
	words.font_size = 96
	words.outline_size = 0
	words.modulate = Color(1.0, 0.93, 0.5)
	words.double_sided = false
	var wide := words.font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	words.pixel_size = minf(12.6 / maxf(wide, 1.0), 0.0165)
	words.position = Vector3(0.0, -0.42, 0.34)
	_banner.add_child(words)
	for row: Array in [["pink", -9.6, -9.0], ["yellow", -13.4, -7.4], ["blue", 9.8, -9.4], ["pink", 13.6, -7.0], ["yellow", 7.0, -13.0], ["blue", -6.6, -13.4]]:
		_model("streamer_" + String(row[0]), Vector3(float(row[1]), 17.5, float(row[2])), float(row[1]))
	_model("bunting", Vector3(-13.6, 13.4, -8.6), 0.62)
	_model("bunting", Vector3(13.6, 13.4, -8.6), -0.62)
	for row: Array in _GUESTS:
		_add(String(row[0]), _from_shop(int(row[1])), row[2] as Vector3, {"hat": int(row[3])}, String(row[4]), _shop_key(int(row[1])))
	var flippy := _hall_style("_FLIPPY")
	_add("flippy", flippy, _FLIPPY_AT, {}, "", "2001")
	var me := ToonRoster.selected_style()
	if me == null:
		me = ToonStyle.new()
	_add("hero", me, _HERO_AT, CatalogCloset.accessory_ids(), "")
	_ranger("lowden", _RESISTANCE.crew("toon_hall.tscn")[0] as Array, Vector3(-22.0, 15.0, 4.0))
	_who("lowden").visible = false
	if _beat_ceo:
		_ranger("birdie", _RESISTANCE.crew("bossbot_country_club.tscn")[0] as Array, _BIRDIE_AT)
	_make_confetti()


func _hall_style(row: String) -> ToonStyle:
	var style: ToonStyle = _hall.call("_style", (_hall.get_script() as GDScript).get_script_constant_map()[row])
	style.dress_as_flippy()
	return style


func _from_shop(zone: int) -> ToonStyle:
	var style := ToonStyle.new()
	var people: Array = _SHOP.record(zone).get("npcs", [])
	if people.is_empty() or (people[0]["dna"] as Array).size() < 14:
		return style
	var dna: Array = people[0]["dna"]
	style.first_name = String(people[0].get("name", ""))
	style.head = String(dna[0])
	style.torso = String(dna[1])
	style.legs = String(dna[2])
	style.gender = String(dna[3])
	style.arm_color = int(dna[4])
	style.glove_color = int(dna[5])
	style.leg_color = int(dna[6])
	style.head_color = int(dna[7])
	style.top_tex = int(dna[8])
	style.top_color = int(dna[9])
	style.bot_tex = int(dna[12])
	style.bot_color = int(dna[13])
	return style


## Who keeps this shop, on the list of what everybody wears.
func _shop_key(zone: int) -> String:
	var people: Array = _SHOP.record(zone).get("npcs", [])
	return "" if people.is_empty() else str(int(people[0].get("id", 0)))


## key is who this is on the list of what everybody wears, or empty for the hero. A party hat goes on
## instead of their own hat, and the rest of the outfit stays.
func _add(id: String, style: ToonStyle, at: Vector3, worn: Dictionary, gag: String, key := "") -> void:
	var guest := ToonActor.new()
	guest.name = id
	add_child(guest)
	_LOOKS.dress(style, key)
	guest.show_style(style)
	var outfit := _LOOKS.worn(key)
	outfit.merge(worn, true)
	guest.wear_accessories(outfit)
	guest.set_meta("called", style.first_name)
	_place(id, guest, at, gag)


func _ranger(id: String, row: Array, at: Vector3) -> void:
	var guest := _RANGER.make_actor(row.slice(2))
	add_child(guest)
	_place(id, guest, at, "")


func _place(id: String, guest: ToonActor, at: Vector3, gag: String) -> void:
	guest.position = at
	guest.set_meta("hush", true)
	guest.set_meta("gag", gag)
	guest.set_meta("size", guest.basis.get_scale().x)
	_people[id] = guest
	_turn(guest, Vector3(0.0, 0.0, 14.0))


func _who(id: String) -> ToonActor:
	return _people[id] as ToonActor


func _hero() -> ToonActor:
	return _who("hero")


func _flippy() -> ToonActor:
	return _who("flippy")


func _hero_name() -> String:
	var style := ToonRoster.selected_style()
	var called := style.display_name() if style != null else ""
	return called if called != "" else "you"


## Everybody who was invited. Flippy, the hero and Lord Lowden Clear are told apart.
func _everyone(what: Callable) -> void:
	for id: String in _people:
		if not id in ["flippy", "hero", "lowden"]:
			what.call(_people[id])


func _turn(guest: ToonActor, toward: Vector3) -> void:
	var ahead := toward - guest.position
	if Vector2(ahead.x, ahead.z).length() < 0.05:
		return
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	guest.basis = upright.rotated(Vector3.UP, atan2(-ahead.x, -ahead.z)).scaled(Vector3.ONE * float(guest.get_meta("size", 1.0)))


func _hop(guest: ToonActor) -> void:
	var ground := guest.position.y
	var hop := create_tween()
	hop.tween_interval(randf() * 0.12)
	hop.tween_property(guest, "position:y", ground + randf_range(0.7, 1.2), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(guest, "position:y", ground, 0.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _model(title: String, at: Vector3, turn := 0.0) -> Node3D:
	var made := (load(_ART + title + ".glb") as PackedScene).instantiate() as Node3D
	made.name = title
	add_child(made)
	made.position = at
	made.rotation.y = turn
	_paint(made)
	return made


## The shading is in the corners of the model.
static func _paint(made: Node3D) -> void:
	for item: Node in made.find_children("*", "MeshInstance3D", true, false):
		var mesh := (item as MeshInstance3D).mesh
		(item as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index: int in mesh.get_surface_count():
			var paint := mesh.surface_get_material(index) as BaseMaterial3D
			if paint != null:
				paint.vertex_color_use_as_albedo = true
				paint.vertex_color_is_srgb = true


func _gag(title: String) -> Node3D:
	var path := _GAGS + title + ".glb"
	if title == "popcorn":
		path = "res://assets/buildings/boss/mastermind_bucket.glb"
	var made: Node3D = (load(path) as PackedScene).instantiate() if ResourceLoader.exists(path) else Node3D.new()
	add_child(made)
	return made


## Up go the gags. Nobody has thought about where they will land.
func _toss(who: Array) -> void:
	for id: String in who:
		var guest := _who(id)
		var gag := _gag(String(guest.get_meta("gag")))
		var size := _span(gag)
		gag.scale = Vector3.ONE * (1.3 / maxf(size, 0.2))
		gag.visible = false
		guest.play_gesture("victory", 1.0, true)
		_tossed.append({"node": gag, "size": gag.scale.x, "from": guest.position + Vector3(0.0, 4.4, 0.6), "age": -randf() * 0.6, "side": randf_range(-0.8, 0.8)})


static func _span(node: Node3D) -> float:
	var far := 0.0
	for item: Node in node.find_children("*", "MeshInstance3D", true, false):
		far = maxf(far, (item as MeshInstance3D).get_aabb().size.length() * (item as MeshInstance3D).global_basis.get_scale().x)
	return far


func _splat(at: Vector3) -> void:
	var splat := (load(_GAGS + "splat.glb") as PackedScene).instantiate() as Node3D
	_cream = splat
	_board.add_child(splat)
	splat.position = at
	splat.rotation.x = PI * 0.5
	splat.scale = Vector3.ONE * 1.5


## The pieces come out of the book this Toon kept them in.
func _pieces_fly() -> void:
	var book := to_global(_HERO_AT + Vector3(0.0, 2.6, -0.8))
	_hero().play_gesture("victory", 1.0, true)
	for index: int in _sheet.pieces().size():
		var piece := _sheet.pieces()[index]
		var home := piece.get_meta("home") as Vector3
		var start := _sheet.to_local(book)
		var ring := Vector3(cos(index * TAU / 8.0) * 5.0, sin(index * TAU / 8.0) * 2.6 + 0.8, 4.2)
		piece.position = start
		piece.scale = Vector3.ONE * 0.05
		var fly := create_tween()
		fly.tween_interval(0.3 + index * 0.12)
		fly.tween_callback(func() -> void:
			piece.visible = true
			_sound(_SFX + "MG_pairing_card_flip_face_up.ogg", -6.0))
		fly.tween_property(piece, "position", ring, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fly.parallel().tween_property(piece, "scale", Vector3.ONE * 0.6, 0.7)
		fly.parallel().tween_property(piece, "rotation", Vector3(0.4, TAU, 0.5 * (1.0 if index % 2 else -1.0)), 0.7)
		fly.tween_interval(0.5 + index * 0.24)
		fly.tween_property(piece, "position", home, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fly.parallel().tween_property(piece, "scale", Vector3.ONE, 0.36)
		fly.parallel().tween_property(piece, "rotation", Vector3(0.0, TAU, 0.0), 0.36)
		fly.tween_callback(func() -> void:
			piece.rotation = Vector3.ZERO
			_shake = maxf(_shake, 0.12)
			_sound(_SFX + ("MG_pairing_all_matched.ogg" if index == 7 else "MG_pairing_match.ogg"), -3.0))


# ---------------------------------------------------------------- the screen

func _build_screen() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	var shield := Control.new()
	shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(shield)
	_cover = ColorRect.new()
	_cover.color = Color(0.0, 0.0, 0.0, 0.0)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_cover)
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.98)
	box.border_color = _INK
	box.set_border_width_all(3)
	box.set_corner_radius_all(16)
	box.content_margin_left = 12
	box.content_margin_right = 16
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	_bubble.add_theme_stylebox_override("panel", box)
	_words = Label.new()
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ToonGui.style_label(_words, _INK, 22, Color(0, 0, 0, 0), 0)
	_bubble.add_child(_words)
	_layer.add_child(_bubble)
	_shout = Label.new()
	_shout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shout.visible = false
	_layer.add_child(_shout)
	_skip = Button.new()
	_skip.text = "Skip"
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip.add_theme_font_override("font", ToonGui.font())
	for state: String in ["normal", "hover", "pressed"]:
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color(0.98, 0.82, 0.3) if state == "normal" else Color(1.0, 0.9, 0.5)
		pill.border_color = Color(0.45, 0.28, 0.08)
		pill.set_border_width_all(3)
		pill.set_corner_radius_all(20)
		pill.content_margin_left = 22
		pill.content_margin_right = 22
		pill.content_margin_top = 6
		pill.content_margin_bottom = 6
		_skip.add_theme_stylebox_override(state, pill)
		_skip.add_theme_color_override("font_%scolor" % ("" if state == "normal" else state + "_"), Color(0.3, 0.17, 0.04))
	_skip.visible = false
	ToonGui.button_sounds(_skip)
	_skip.pressed.connect(func() -> void:
		_skipped = true
		_skip.visible = false)
	_layer.add_child(_skip)


## Eyes in the dark. A pair for each guest who can hold still.
func _eyes() -> Control:
	var dark := Control.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.draw.connect(func() -> void:
		var view := dark.size
		var unit := view.y / 720.0
		for index: int in 11:
			var at := Vector2(view.x * (0.09 + index * 0.082), view.y * (0.58 + 0.07 * sin(index * 2.3)))
			var beat := fmod(_clock + index * 0.61, 2.3)
			var open := 0.08 if beat < 0.12 else 1.0
			var peek := sin(_clock * 1.7 + index) * 4.0 * unit
			for side: float in [-1.0, 1.0]:
				var middle := at + Vector2(side * 12.0 * unit, 0.0)
				dark.draw_set_transform(middle, 0.0, Vector2(1.0, 1.55 * open))
				dark.draw_circle(Vector2.ZERO, 10.0 * unit, Color.WHITE)
				dark.draw_circle(Vector2(peek, 1.0), 4.6 * unit, Color.BLACK)
		dark.draw_set_transform(Vector2.ZERO))
	_layer.add_child(dark)
	_layer.move_child(dark, _cover.get_index() + 1)
	return dark


func _whisper(text: String) -> void:
	if not _skipped:
		_shout_out(text, Color(0.86, 0.9, 1.0), 0.05, 0.3)


func _shout_out(text: String, tint: Color, tall := 0.13, high := 0.17) -> void:
	var view := get_viewport().get_visible_rect().size
	_shout.text = text
	var face := ToonGui.font() if tall < 0.1 else ToonGui.sign_font()
	var px := maxi(int(view.y * tall), 12)
	var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide > view.x * 0.86:
		px = int(px * view.x * 0.86 / wide)
	_shout.add_theme_font_override("font", face)
	_shout.add_theme_font_size_override("font_size", px)
	_shout.add_theme_color_override("font_color", tint)
	_shout.add_theme_color_override("font_outline_color", Color(0.5, 0.1, 0.1) if tall >= 0.1 else Color.BLACK)
	_shout.add_theme_constant_override("outline_size", int(px * 0.2))
	_shout.reset_size()
	_shout.size = Vector2(view.x, px * 1.5)
	_shout.position = Vector2(0.0, view.y * high - px * 0.75)
	_shout.pivot_offset = _shout.size * 0.5
	_shout.visible = true
	_shout.scale = Vector2.ONE * 0.4
	var pop := create_tween()
	pop.tween_property(_shout, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _names(who: Array, on: bool) -> void:
	for id: String in who:
		var guest := _who(id)
		var card := get_node_or_null("name_" + id) as Label3D
		if card == null:
			card = Label3D.new()
			card.name = "name_" + id
			card.text = String(guest.get_meta("called"))
			card.font = ToonGui.font()
			card.font_size = 64
			card.outline_size = 20
			card.modulate = Color(1.0, 0.72, 0.3)
			card.outline_modulate = Color(0.25, 0.12, 0.02)
			card.pixel_size = 0.0085
			card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			card.no_depth_test = true
			add_child(card)
		card.visible = on and not _skipped
		card.position = guest.position + Vector3.UP * 0.45 + Vector3.BACK * 1.2


func _line(id: String, text: String, least := 0.0) -> void:
	if _skipped:
		return
	_say(_who(id), text)
	_clicked = false
	var left := maxf(1.3 + text.length() * 0.052, least)
	var age := 0.0
	while age < left and not _skipped and not (_clicked and age > 0.4 and age > least):
		await get_tree().process_frame
		age += get_process_delta_time()
	_clicked = false


func _say(who: Node3D, text: String) -> void:
	_talker = who
	_bubble.visible = who != null and text != ""
	if _bubble.visible:
		ToonGui.show_speech(_words, text, 22)
		ToonSpeech.npc(who, text)


func _hold(seconds: float) -> void:
	var age := 0.0
	while age < seconds and not _skipped:
		await get_tree().process_frame
		age += get_process_delta_time()


func _fade(to: float, seconds: float, always := false) -> void:
	if always:
		_cover.color = Color(0.0, 0.0, 0.0, _cover.color.a)
	var fade := create_tween()
	fade.tween_property(_cover, "color:a", to, seconds)
	await fade.finished


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_clicked = true
	elif event is InputEventKey:
		if event.is_action_pressed("ui_accept"):
			_clicked = true
		# Nothing in the hall opens or walks off while the party is on.
		get_viewport().set_input_as_handled()


func _sound(path: String, louder := 0.0) -> AudioStreamPlayer:
	if _skipped or not ResourceLoader.exists(path):
		return null
	var player := ToonAudio.effect_player()
	player.stream = load(path)
	player.volume_db = louder
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player


func _play_music(from := 0.0) -> void:
	if _music == null:
		_music = ToonAudio.music_player()
		var song := (load(_ART + "party.ogg") as AudioStream).duplicate() as AudioStream
		song.set("loop", true)
		_music.stream = song
		add_child(_music)
	_music.play(from)


func _make_confetti() -> void:
	_confetti = MultiMesh.new()
	_confetti.transform_format = MultiMesh.TRANSFORM_3D
	_confetti.use_colors = true
	var card := QuadMesh.new()
	card.size = Vector2(0.24, 0.15)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	card.material = paint
	_confetti.mesh = card
	_confetti.instance_count = _CONFETTI
	for index: int in _CONFETTI:
		_confetti.set_instance_color(index, _CONFETTI_COLORS[index % _CONFETTI_COLORS.size()])
	var node := MultiMeshInstance3D.new()
	node.name = "confetti"
	node.multimesh = _confetti
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 40, 60))
	node.visible = false
	add_child(node)


func _burst() -> void:
	if _skipped:
		return
	_confetti_age = 0.0
	(get_node("confetti") as Node3D).visible = true
	_sound(_SFX + "MG_cannon_fire_alt.ogg", -10.0)


func _shot(from: Vector3, look: Vector3, seconds: float, lens: float, to := Vector3.INF, look_to := Vector3.INF) -> void:
	_from = from
	_look_from = look
	_to = from if to == Vector3.INF else to
	_look_to = look if look_to == Vector3.INF else look_to
	_lens = Vector2(lens, lens)
	_shot_age = 0.0
	_shot_long = maxf(seconds, 0.01)


func _process(delta: float) -> void:
	_clock += delta
	var view := get_viewport().get_visible_rect().size
	var px := maxi(int(view.y * 0.034), 12)
	_skip.add_theme_font_size_override("font_size", px)
	_skip.reset_size()
	_skip.position = view - _skip.size - Vector2.ONE * view.y * 0.03
	for child: Node in _layer.get_children():
		if child is Control and child != _skip and child != _shout and child != _bubble:
			(child as Control).queue_redraw()
	if _camera == null:
		return
	# Somebody may walk into the hall in the middle of the party.
	_clear_hall()
	_shot_age += delta
	var along := smoothstep(0.0, 1.0, clampf(_shot_age / _shot_long, 0.0, 1.0))
	_shake = maxf(_shake - delta * 0.9, 0.0)
	var jolt := Vector3(sin(_clock * 71.0), sin(_clock * 57.0), 0.0) * _shake * 0.35
	_camera.fov = _lens.x
	_camera.look_at_from_position(to_global(_from.lerp(_to, along) + jolt), to_global(_look_from.lerp(_look_to, along) + jolt), Vector3.UP)
	if _bubble.visible and is_instance_valid(_talker):
		ToonGui.seat_over(_bubble, _talker, _camera)
	if _cream != null:
		# It is flat, and only made to be seen from the front.
		_cream.visible = cos(_board.rotation.x) > 0.0
	if _banner != null:
		_banner.position.y = 12.4 + sin(_clock * 1.1) * 0.12
		_banner.rotation.z = sin(_clock * 0.8) * 0.012
	for bunch: Node in get_children():
		if bunch.has_meta("sways"):
			var lean := _clock * 0.9 + float(bunch.get_meta("sways"))
			(bunch as Node3D).rotation = Vector3(sin(lean) * 0.035, float(bunch.get_meta("sways")), cos(lean * 0.8) * 0.045)
	_move_tossed(delta)
	_move_confetti(delta)


func _move_tossed(delta: float) -> void:
	for index: int in range(_tossed.size() - 1, -1, -1):
		var toss := _tossed[index]
		toss["age"] = float(toss["age"]) + delta
		var age := float(toss["age"])
		var node := toss["node"] as Node3D
		node.visible = age > 0.0
		if age > 1.5:
			node.queue_free()
			_tossed.remove_at(index)
			continue
		node.position = (toss["from"] as Vector3) + Vector3(float(toss["side"]) * maxf(age, 0.0), 8.6 * age - 6.4 * age * age, 0.0)
		node.basis = Basis.from_euler(Vector3(age * 5.0, age * 6.0, age * 3.0)).scaled(Vector3.ONE * float(toss["size"]) * clampf((1.5 - age) * 4.0, 0.01, 1.0))


func _move_confetti(delta: float) -> void:
	if _confetti_age < 0.0:
		return
	_confetti_age += delta
	if _confetti_age > 7.0:
		_confetti_age = -1.0
		(get_node("confetti") as Node3D).visible = false
		return
	for index: int in _CONFETTI:
		var side := -1.0 if index % 2 == 0 else 1.0
		var luck := fmod(index * 0.61803, 1.0)
		var other := fmod(index * 0.7548, 1.0)
		var third := fmod(index * 0.5698, 1.0)
		# It shoots up from both sides, slows down in the air, and flutters to the floor.
		var push := 1.0 - exp(-_confetti_age * 2.4)
		var at := Vector3(side * 15.0, 2.0, -6.0) + Vector3(-side * luck * 26.0, 9.0 + other * 9.0, (third - 0.35) * 20.0) * push
		at.y -= maxf(_confetti_age - 0.5, 0.0) * (1.9 + luck * 1.4)
		at.x += sin(_confetti_age * 2.6 + index) * 0.5
		at.y = maxf(at.y, 0.12 + 0.002 * (index % 9))
		var spin := Basis.from_euler(Vector3(_confetti_age * (3.0 + luck * 5.0) + index, index, _confetti_age * 2.0)) if at.y > 0.2 else Basis.from_euler(Vector3(PI * 0.5, index, 0.0))
		_confetti.set_instance_transform(index, Transform3D(spin, at))
