extends "res://scenes/ending/ending_party.gd"

## The scene in Toon Hall that ends the Silly Meter's taskline, after The Wet Blanket is beaten.
## The meter goes all the way up, it rains confetti, bubbles and one fish, and the party planners
## who were blamed for it bring the punch. After it there is a silly day for this Toon.
##
## It is made like the party, and only the Toon who came to see Flippy sees it.

const _TEAM := preload("res://scenes/interiors/silly_scientists.gd")
const _DAMP := "res://assets/buildings/boss/damp_"
const _FLIPPY_SPOT := Vector3(-3.4, 0.0, 6.2)
const _HERO_SPOT := Vector3(0.4, 0.0, 6.8)
const _PUNCH_AT := Vector3(5.4, 0.0, 7.6)
const _FISH_AT := Vector3(1.2, 0.0, 9.4)
## Their shop is on Pajama Place.
const PLANNERS := 9716
const _BUBBLES := 70
## The meter fills up in these steps, and the last one is the bang.
const _STEPS: Array[int] = [12, 13]
const _BANG := 4.9

var _meter: Node
var _bubble_set: MultiMesh
var _bubble_age := -1.0
var _fish: Node3D
var _fish_age := -1.0
var _splatted := false


static func play_silly(hall: Node3D) -> void:
	var scene := (load("res://scenes/ending/silly_day.gd") as GDScript).new() as Node3D
	scene.name = "SillyDay"
	hall.add_child(scene)
	await Signal(scene, "finished")


# ---------------------------------------------------------------- the story

func _run() -> void:
	_meter = _hall.get_node_or_null("SillyMeter")
	await _fade(1.0, 0.5)
	_take_over()
	_build_set()
	_stage(_STEPS[0])
	await get_tree().process_frame
	_skip.visible = true
	await _listen()
	await _bang()
	await _fish_falls()
	await _punch()
	await _dancing()
	_skip.visible = false
	_say(null, "")
	_shout.visible = false
	await _fade(1.0, 0.7, true)
	_stage(-1)
	_put_back()
	var left := create_tween()
	left.tween_property(_cover, "color:a", 0.0, 0.5)
	await left.finished
	finished.emit()
	queue_free()


func _exit_tree() -> void:
	_stage(-1)
	super()


func _stage(phase: int) -> void:
	if is_instance_valid(_meter):
		_meter.set("staged", phase)


## Drip. Drip. Then nothing at all.
func _listen() -> void:
	_everyone(func(guest: ToonActor) -> void: _turn(guest, Vector3.ZERO))
	_turn(_flippy(), Vector3.ZERO)
	_turn(_hero(), Vector3.ZERO)
	_shot(Vector3(-9.0, 5.2, 17.0), Vector3(0.0, 6.0, 0.0), 7.0, 54.0, Vector3(-6.0, 4.8, 16.0), Vector3(0.0, 6.6, 0.0))
	var clear := create_tween()
	clear.tween_property(_cover, "color:a", 0.0, 0.5)
	await _hold(0.7)
	await _line("surlee", "It stopped dripping. For the first time in weeks!")
	_who("dimm").play_gesture("think", 1.0, false)
	await _line("dimm", "I did like the dripping. It was very easy to count.")
	if _skipped:
		return
	_shot(Vector3(5.6, 4.6, 14.6), Vector3(1.6, 3.6, 5.4), 5.0, 44.0, Vector3(4.8, 4.5, 13.8), Vector3(1.6, 3.6, 5.4))
	_turn(_who("prepostera"), Vector3(4.0, 0.0, 14.0))
	_who("prepostera").play_gesture("cringe", 1.0, false)
	await _line("prepostera", "One notch to go! Nobody breathe! Or breathe in a SILLY way!")
	_say(null, "")


func _bang() -> void:
	if _skipped:
		return
	_turn(_who("prepostera"), Vector3.ZERO)
	_shot(Vector3(0.0, 4.4, 19.0), Vector3(0.0, 7.0, 0.0), _BANG, 60.0, Vector3(0.0, 3.6, 16.0), Vector3(0.0, 11.0, 0.0))
	_stage(_STEPS[1])
	_sound(_SFX + "ice_score_rise.ogg", -4.0)
	var age := 0.0
	while age < _BANG and not _skipped:
		await get_tree().process_frame
		age += get_process_delta_time()
		_shake = 0.1 + 0.5 * age / _BANG
	if _skipped:
		return
	_cover.color = Color(1.0, 1.0, 0.92, 0.9)
	var flash := create_tween()
	flash.tween_property(_cover, "color:a", 0.0, 0.4)
	_shake = 0.9
	_burst()
	_bubble_age = 0.0
	_sound("res://assets/effects/fireworks/firework_explosion_02.ogg", -2.0)
	_sound(_SFX + "KART_Applause_3.ogg", -3.0)
	_play_music()
	for guest: ToonActor in _people.values():
		_turn(guest, Vector3(0.0, 0.0, 18.0))
		guest.play_gesture("happy", 1.0, true)
		_hop(guest)
	_hero().play_gesture("victory", 1.0, true)
	_shout_out("TOTALLY SILLY!", Color(1.0, 0.86, 0.2), 0.15, 0.84)
	_shot(Vector3(0.0, 7.0, 21.0), Vector3(0.0, 8.0, 0.0), 4.0, 62.0, Vector3(0.0, 6.4, 19.0), Vector3(0.0, 7.4, 0.0))
	await _hold(3.8)
	_shout.visible = false


func _fish_falls() -> void:
	if _skipped:
		return
	_fish_age = 0.0
	_shot(Vector3(1.4, 4.4, 17.4), Vector3(1.4, 3.0, 7.6), 8.0, 46.0, Vector3(1.6, 3.9, 16.0), Vector3(1.6, 2.6, 7.6))
	_sound(_BATTLE + "incoming_whistleALT.ogg", -6.0)
	await _hold(1.6)
	for guest: ToonActor in _people.values():
		guest.clear_gesture()
		_turn(guest, _FISH_AT)
	_hero().play_gesture("confused", 1.0, false)
	if not _skipped:
		_say(_fish, "Blub?")
	await _hold(1.6)
	_flippy().play_gesture("shrug", 1.0, false)
	await _line("flippy", "I don't know either. Welcome to Toontown!")
	await _line("prepostera", "So THAT'S where that went. We hit the meter with it on Tuesday.")
	_say(null, "")


## The Wet Blanket Party Planners, who had nothing to do with it.
func _punch() -> void:
	if _skipped:
		return
	var planner := _who("planner")
	planner.visible = true
	planner.position = _PUNCH_AT + Vector3(1.6, 0.0, -1.7)
	_turn(planner, Vector3(1.0, 0.0, 16.0))
	var bowl := get_node("Punch") as Node3D
	bowl.visible = true
	(get_node("table") as Node3D).visible = true
	_shot(Vector3(4.0, 4.6, 17.0), Vector3(5.2, 2.7, 7.4), 8.0, 44.0, Vector3(4.4, 4.2, 15.8), Vector3(5.4, 2.7, 7.4))
	planner.play_gesture("wave", 1.0, false)
	await _line("planner", "Hello! Wet Blanket Party Planners! We brought the punch!")
	_turn(_hero(), _PUNCH_AT)
	planner.play_gesture("shrug", 1.0, false)
	await _line("planner", "It is a LITTLE damp.")
	if _skipped:
		return
	_who("surlee").play_gesture("bow", 1.0, false)
	await _line("surlee", "We are very sorry about the letter. And the second letter.")
	_say(null, "")


func _dancing() -> void:
	if _skipped:
		return
	_play_music(10.1)
	_burst()
	_bubble_age = 0.0
	_sound(_SFX + "KART_Applause_1.ogg", -3.0)
	for guest: ToonActor in _people.values():
		_turn(guest, Vector3(0.0, 0.0, 18.0))
		guest.play_gesture("happy-dance", 1.0, true)
	_hero().play_gesture("victory", 1.0, true)
	_shot(Vector3(-7.0, 5.4, 19.0), Vector3(0.6, 5.2, 2.0), 7.0, 56.0, Vector3(6.4, 6.6, 20.0), Vector3(0.6, 6.0, 2.0))
	await _hold(1.4)
	if not _skipped:
		_shout_out("It's a Silly Day!", Color(1.0, 0.86, 0.2), 0.13, 0.86)
	await _hold(4.4)


# ---------------------------------------------------------------- the hall

## The meter is the star, so it stays.
func _hide(node: Node3D) -> void:
	if node.name != "SillyMeterLive":
		super(node)


func _build_set() -> void:
	_add("surlee", _TEAM.style(2019), Vector3(-8.0, 0.0, 4.6), {}, "", "2019")
	_add("dimm", _TEAM.style(2018), Vector3(-6.0, 0.0, 6.4), {}, "", "2018")
	_add("prepostera", _TEAM.style(2020), Vector3(3.6, 0.0, 5.4), {}, "", "2020")
	_add("planner", _from_shop(PLANNERS), _PUNCH_AT, {}, "", _shop_key(PLANNERS))
	_who("planner").visible = false
	_add("flippy", _hall_style("_FLIPPY"), _FLIPPY_SPOT, {}, "", "2001")
	var me := ToonRoster.selected_style()
	if me == null:
		me = ToonStyle.new()
	_add("hero", me, _HERO_SPOT, CatalogCloset.accessory_ids(), "")
	var bowl := (load(_DAMP + "punch.glb") as PackedScene).instantiate() as Node3D
	bowl.name = "Punch"
	add_child(bowl)
	bowl.scale = Vector3.ONE * 0.5
	bowl.position = _PUNCH_AT + Vector3.UP * 1.62
	bowl.visible = false
	var table := _model("table", _PUNCH_AT)
	table.scale = Vector3.ONE * 0.7
	table.visible = false
	_fish = (load(_DAMP + "fish.glb") as PackedScene).instantiate() as Node3D
	add_child(_fish)
	_fish.scale = Vector3.ONE * 0.6
	_fish.visible = false
	_make_confetti()
	_make_bubbles()


func _make_bubbles() -> void:
	_bubble_set = MultiMesh.new()
	_bubble_set.transform_format = MultiMesh.TRANSFORM_3D
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 16
	ball.rings = 8
	var film := StandardMaterial3D.new()
	film.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	film.albedo_color = Color(0.8, 0.94, 1.0, 0.34)
	film.rim_enabled = true
	ball.material = film
	_bubble_set.mesh = ball
	_bubble_set.instance_count = _BUBBLES
	var node := MultiMeshInstance3D.new()
	node.name = "bubbles"
	node.multimesh = _bubble_set
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 50, 60))
	node.visible = false
	add_child(node)


func _process(delta: float) -> void:
	super(delta)
	_move_bubbles(delta)
	_move_fish(delta)


## They come out of the top of the meter and float everywhere.
func _move_bubbles(delta: float) -> void:
	if _bubble_age < 0.0 or _bubble_set == null:
		return
	_bubble_age += delta
	(get_node("bubbles") as Node3D).visible = true
	for index: int in _BUBBLES:
		var luck := fmod(index * 0.61803, 1.0)
		var other := fmod(index * 0.7548, 1.0)
		var age := maxf(_bubble_age - other * 2.5, 0.0)
		var push := 1.0 - exp(-age * 0.9)
		var way := index * 2.39996
		var at := Vector3(cos(way), 0.0, sin(way)) * push * (4.0 + luck * 13.0)
		at.y = 11.0 - push * (4.0 + other * 6.0) + sin(_bubble_age * 1.4 + index) * 0.5 + age * 0.35
		var size := (0.35 + luck * 0.75) * clampf(age * 3.0, 0.001, 1.0)
		# Each one pops in the end.
		if age > 6.0 + luck * 5.0:
			size = 0.001
		_bubble_set.set_instance_transform(index, Transform3D(Basis().scaled(Vector3.ONE * size), at))


## Down from the top of the meter, two bounces, and then it looks around.
func _move_fish(delta: float) -> void:
	if _fish_age < 0.0 or _fish == null:
		return
	_fish_age += delta
	_fish.visible = true
	var fall := clampf(_fish_age / 1.15, 0.0, 1.0)
	_fish.position = Vector3(0.0, 20.0, 1.0).lerp(_FISH_AT, fall)
	_fish.position.y = lerpf(20.0, 0.45, fall * fall)
	if fall < 1.0:
		_fish.rotation = Vector3(0.0, _fish_age * 5.0, _fish_age * 7.0)
		return
	if not _splatted:
		_splatted = true
		_shake = 0.25
		_sound(_SFX + "TT_splash1.ogg", -4.0)
	var since := _fish_age - 1.15
	var flop := absf(sin(since * 5.2)) * maxf(1.0 - since * 0.35, 0.22)
	_fish.position.y = 0.45 + flop
	_fish.rotation = Vector3(0.0, sin(since * 1.3) * 0.7, sin(since * 10.4) * 0.22)
