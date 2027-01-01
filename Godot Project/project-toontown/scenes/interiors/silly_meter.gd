extends Node

## DistributedToonHallInterior plus DistributedNPCScientist. The working Silly Meter
## stands in Toon Hall all year with Doctor Dimm, Doctor Surlee, and Professor
## Prepostera. During holidays 60 and 116 each phase lasts a week, as it did in the
## original. The cardboard meter and cards only show if the model fails to load.
##
## For a Toon on the Silly Meter taskline it is stuck, and goes up one notch with every
## ToonTask. From the fifth one on, water drips on it from the attic.

const _LIGHT := preload("res://scenes/chars/painted_light.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _AUDIO := preload("res://scenes/audio/toon_audio.gd")
const _METER := "res://assets/interiors/toon_hall/silly_meter.glb"
const _READER := "res://assets/interiors/toon_hall/silly_reader.glb"
const _CLIPBOARD := "res://assets/interiors/toon_hall/clipboard.glb"
const _FPS := 24.0
const _DAY_SECONDS := 86400.0
const _TEAM := preload("res://scenes/interiors/silly_scientists.gd")
const _NPC_LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _SFX := "res://assets/interiors/toon_hall/audio/"
const _PHASE_SECONDS := 604800.0
const _FLAT := ["SillyMeterFlat", "FlatDuck", "FlatMonkey", "FlatHorse"]

const _PHASES: Array = [
	{"intro0": -1, "intro1": -1, "loop0": 1, "loop1": 30, "meter": "phase_one", "sfx": "PhaseOne", "stages": 0},
	{"intro0": 31, "intro1": 42, "loop0": 42, "loop1": 71, "meter": "phase_one", "sfx": "PhaseOne", "stages": 0},
	{"intro0": -1, "intro1": -1, "loop0": 42, "loop1": 71, "meter": "phase_one", "sfx": "PhaseOne", "stages": 1},
	{"intro0": 72, "intro1": 83, "loop0": 83, "loop1": 112, "meter": "phase_one", "sfx": "PhaseOne", "stages": 1},
	{"intro0": 113, "intro1": 124, "loop0": 124, "loop1": 153, "meter": "phase_one", "sfx": "PhaseOne", "stages": 1},
	{"intro0": 154, "intro1": 165, "loop0": 165, "loop1": 194, "meter": "phase_two", "sfx": "PhaseTwo", "stages": 1},
	{"intro0": 195, "intro1": 206, "loop0": 206, "loop1": 235, "meter": "phase_two", "sfx": "PhaseTwo", "stages": 1},
	{"intro0": 236, "intro1": 247, "loop0": 247, "loop1": 276, "meter": "phase_three", "sfx": "PhaseThree", "stages": 3},
	{"intro0": 277, "intro1": 288, "loop0": 288, "loop1": 317, "meter": "phase_three", "sfx": "PhaseThree", "stages": 3},
	{"intro0": 318, "intro1": 329, "loop0": 329, "loop1": 358, "meter": "phase_three", "sfx": "PhaseThree", "stages": 3},
	{"intro0": 359, "intro1": 370, "loop0": 370, "loop1": 399, "meter": "phase_four", "sfx": "PhaseFour", "stages": 7},
	{"intro0": 400, "intro1": 411, "loop0": 411, "loop1": 440, "meter": "phase_four", "sfx": "PhaseFour", "stages": 7},
	{"intro0": 441, "intro1": 452, "loop0": 452, "loop1": 481, "meter": "phase_four", "sfx": "PhaseFour", "stages": 7},
]

const _PRE: PackedStringArray = [
	"Gadzooks! The Silly Meter has come back to life!",
	"It's rising every day, and will reach the top soon!",
	"When it does, something silly is sure to happen!",
	"So get ready to get ridiculous!",
]
const _TOP: PackedStringArray = [
	"The Silly Meter has hit the top!",
	"Doodles are talking, Estates are bouncy!",
	"There's only one thing to say…",
	"HAPPY APRIL TOONS!",
]
const _EXT: PackedStringArray = [
	"The Silly Meter has hit the top!",
	"Doodles are talking, Estates are bouncy!",
]
const _EVERY_DAY_TOP: PackedStringArray = [
	"The Silly Meter has hit the top!",
	"So get ready to get ridiculous!",
]
const _POST: PackedStringArray = [
	"April Toons is over!",
	"It's time for us to return to our lab.",
	"But when things get REALLY crazy again…",
	"The Silly Meter will return!",
]

var _hall: Node3D
var _meter: Node3D
var _rig: Skeleton3D
var _arrow_clips: AnimationPlayer
var _meter_clips: AnimationPlayer
var _shown_clip := ""
var _fluid: BaseMaterial3D
var _fluid_bone := -1
var _arrow_on: Node3D
var _arrow_off: Node3D
var _clock_age := 0.0
var _stand: CollisionShape3D
var _phase := -2
var _age := 0.0
var _intro := true
var _sound: AudioStreamPlayer3D
var _sound_name := ""
var _bodies: Array[StaticBody3D] = []
var _clock := 0
## This Toon's notches, looked up twice a second. -1 while the meter is not stuck for them.
var _notch := -1
var _notch_left := 0.0
## The ending of the taskline moves the meter by itself. -1 when it is not playing.
var staged := -1
var _puddle: Node3D
var _drops: Array[MeshInstance3D] = []


static func attach(hall: Node3D) -> void:
	var node := load("res://scenes/interiors/silly_meter.gd").new() as Node
	node.name = "SillyMeter"
	hall.add_child(node)


func _ready() -> void:
	_hall = get_parent() as Node3D
	_notch = _TEAM.notches()
	_load_meter()
	_place_scientists()
	_apply(_current_phase(), true)


func _process(delta: float) -> void:
	_notch_left -= delta
	if _notch_left <= 0.0:
		_notch_left = 0.5
		_look_up()
	_drip()
	var phase := _current_phase()
	if phase != _phase:
		_apply(phase, true)
	if phase < 0 or _meter == null:
		_tick_scientists(delta)
		return
	_age += delta
	_clock_age += delta
	_pose(phase)
	_tick_scientists(delta)


func _current_phase() -> int:
	if staged >= 0 and _meter != null and _rig != null:
		return staged
	var holiday := 0
	if _HOLIDAYS.running(60):
		holiday = 60
	elif _HOLIDAYS.running(116):
		holiday = 116
	if _meter == null or _rig == null:
		return -1
	if holiday == 0 and _notch >= 0:
		# The last notch goes with a bang, and after that it stays at the top.
		_clock = 0
		return _notch if _notch < 13 else 14
	if holiday == 0:
		# The rest of the year it climbs one step a day, tops out, and starts again.
		_clock = 0
		return int(Time.get_unix_time_from_system() / _DAY_SECONDS) % 14
	if _clock != holiday:
		_clock = holiday
		var begun := _HOLIDAYS.begun(holiday)
		if begun <= 0.0:
			begun = Time.get_unix_time_from_system()
		set_meta("phase_at", begun)
	var elapsed := Time.get_unix_time_from_system() - float(get_meta("phase_at", 0.0))
	return clampi(int(elapsed / _PHASE_SECONDS), 0, 15)


func _apply(phase: int, restart: bool) -> void:
	if restart:
		_age = 0.0
		_intro = true
		_sound_name = ""
	_phase = phase
	var live := phase >= 0
	if _meter != null:
		_meter.visible = live
	for flat_name in _FLAT:
		var flat := _find(_hall, flat_name)
		if flat != null:
			flat.visible = not live
			for shape: CollisionShape3D in flat.find_children("*", "CollisionShape3D", true, false):
				shape.set_deferred("disabled", live)
	if _stand != null:
		_stand.set_deferred("disabled", not live)
	for body in _bodies:
		_put_in(body, live and not _TEAM.away(int(body.get_meta("npc_id"))))
	if not live:
		_stop_sound()
		return
	_show_stages(phase)
	_start_loop_sound(phase)
	_pose(phase)
	_sync_scientists(true)


func _put_in(body: StaticBody3D, here: bool) -> void:
	body.visible = here
	var solid := body.get_node_or_null("Solid") as CollisionShape3D
	if solid != null:
		solid.set_deferred("disabled", not here)


func _look_up() -> void:
	_notch = _TEAM.notches()
	if _phase >= 0:
		for body in _bodies:
			var here := not _TEAM.away(int(body.get_meta("npc_id")))
			if body.visible != here:
				_put_in(body, here)
	var wet := _notch >= 4 and _notch < 13 and _phase >= 0
	if wet and _puddle == null:
		_make_puddle()
	if _puddle != null:
		_puddle.visible = wet
		# It gets a little bigger every time.
		_puddle.scale = Vector3.ONE * (0.55 + 0.055 * _notch)


## A puddle beside the meter, and three drops that fall into it from the ceiling.
func _make_puddle() -> void:
	_puddle = Node3D.new()
	_puddle.name = "Puddle"
	_hall.add_child(_puddle)
	_puddle.position = Vector3(5.2, 0.05, 3.4)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.36, 0.62, 0.86, 0.72)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.05
	water.metallic_specular = 0.9
	for spot: Array in [[Vector3.ZERO, 1.7], [Vector3(1.4, 0.004, 0.5), 1.0], [Vector3(-1.1, 0.008, 0.9), 0.8], [Vector3(0.4, 0.012, -1.3), 0.7]]:
		var pool := CylinderMesh.new()
		pool.top_radius = float(spot[1])
		pool.bottom_radius = float(spot[1])
		pool.height = 0.02
		var piece := MeshInstance3D.new()
		piece.mesh = pool
		piece.material_override = water
		piece.position = spot[0]
		_puddle.add_child(piece)
	for index in 3:
		var ball := SphereMesh.new()
		ball.radius = 0.16
		ball.height = 0.5
		var drop := MeshInstance3D.new()
		drop.mesh = ball
		drop.material_override = water
		_puddle.add_child(drop)
		_drops.append(drop)


func _drip() -> void:
	if _puddle == null or not _puddle.visible:
		return
	for index in _drops.size():
		var age := fposmod(Time.get_ticks_msec() * 0.001 + index * 0.83, 2.5)
		var drop := _drops[index]
		var high := 34.0 - 16.0 * age * age
		drop.visible = high > 0.0
		drop.position = Vector3([0.0, 1.1, -0.7][index], high, [0.0, 0.4, 0.5][index]) / _puddle.scale.x


func _show_stages(phase: int) -> void:
	var bits := 7
	if phase < _PHASES.size():
		bits = int((_PHASES[phase] as Dictionary).get("stages", 0))
	for index in 3:
		var stage := _find(_meter, "stage%d" % (index + 2))
		if stage != null:
			stage.visible = (bits & (1 << index)) != 0


func _pose(phase: int) -> void:
	if _rig == null:
		return
	if phase >= 13:
		if phase == 13 and _intro:
			if _age * _FPS < 119.0:
				_show_frame("", 0.0, "phase_four_to_five", 1.0 + _age * _FPS)
				return
			_intro = false
			_age = 0.0
			_start_loop_sound(phase)
		_show_frame("", 0.0, "phase_five", _loop_frame(1, 48))
		return
	var row: Dictionary = _PHASES[phase]
	var intro0 := int(row.get("intro0", -1))
	var intro1 := int(row.get("intro1", -1))
	var arrow_frame := 0.0
	if _intro and intro0 >= 0:
		if _age * _FPS < float(intro1 - intro0):
			arrow_frame = float(intro0) + _age * _FPS
		else:
			_intro = false
			_age = 0.0
			_play_ding()
	if not _intro or intro0 < 0:
		arrow_frame = _loop_frame(int(row.get("loop0", 0)), int(row.get("loop1", 0)))
	var clip := String(row.get("meter", "phase_one"))
	_show_frame("arrow_tube", arrow_frame, clip, fposmod(_clock_age * _FPS, _last_frame(clip)))


## ActorInterval's constrainedLoop: the frames from first to last, over and over
## at full speed, so the arrow keeps bobbing and the fluid keeps sloshing.
func _loop_frame(first: int, last: int) -> float:
	return minf(float(first) + fposmod(_age * _FPS, float(last - first + 1)), float(last))


func _last_frame(clip: String) -> float:
	return maxf(roundf(_meter_clips.get_animation(clip).length * _FPS), 1.0)


## The arrow and fluid follow one clip while the rest of the meter follows another,
## like the original's "arrow" and "meter" subparts. The last clips move everything.
func _show_frame(arrow_clip: String, arrow_frame: float, meter_clip: String, meter_frame: float) -> void:
	if _shown_clip != meter_clip:
		_shown_clip = meter_clip
		_rig.reset_bone_poses()
		_meter_clips.assigned_animation = meter_clip
	_meter_clips.seek(meter_frame / _FPS, true)
	if not arrow_clip.is_empty():
		_arrow_clips.assigned_animation = arrow_clip
		_arrow_clips.seek(arrow_frame / _FPS, true)
	if _fluid != null and _fluid_bone >= 0:
		var slide := _rig.get_bone_pose_position(_fluid_bone)
		_fluid.uv1_offset = Vector3(slide.x, -slide.y, 0.0)
	# The arrow's bulbs swap four times a second.
	var lit := int(_clock_age * 4.0) % 2 == 0
	if _arrow_on != null and _arrow_off != null:
		_arrow_on.visible = lit
		_arrow_off.visible = not lit


func _start_loop_sound(phase: int) -> void:
	var clip := "PhaseFive"
	if phase == 13 and _intro:
		_play_sound("PhaseFourToFive", false)
		return
	if phase < _PHASES.size():
		clip = String((_PHASES[phase] as Dictionary).get("sfx", "PhaseOne"))
	_play_sound(clip, true)


func _play_sound(clip: String, looping: bool) -> void:
	if _sound_name == clip and _sound != null and _sound.playing:
		return
	_stop_sound()
	var stream := _AUDIO.stream(_SFX + "tt_s_prp_sillyMeter" + clip + ".ogg")
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = looping
	_sound = _AUDIO.effect_3d()
	_sound.stream = stream
	_sound.max_distance = 80.0
	_sound.unit_size = 20.0
	var host: Node = (_meter as Node) if _meter != null else (self as Node)
	host.add_child(_sound)
	_sound.play()
	_sound_name = clip


func _play_ding() -> void:
	var stream := _AUDIO.stream(_SFX + "tt_s_prp_sillyMeterArrow.ogg")
	if stream == null:
		return
	var ding := _AUDIO.effect_3d()
	ding.stream = stream
	ding.max_distance = 80.0
	ding.unit_size = 20.0
	var host: Node = (_meter as Node) if _meter != null else (self as Node)
	host.add_child(ding)
	ding.finished.connect(ding.queue_free)
	ding.play()


func _stop_sound() -> void:
	if _sound != null:
		_sound.stop()
		_sound.queue_free()
		_sound = null
	_sound_name = ""


func _load_meter() -> void:
	var packed := load(_METER) as PackedScene
	if packed == null:
		return
	_meter = packed.instantiate() as Node3D
	_meter.name = "SillyMeterLive"
	_hall.add_child(_meter)
	_meter.visible = false
	_LIGHT.use(_meter)
	var rigs := _meter.find_children("*", "Skeleton3D", true, false)
	var players := _meter.find_children("*", "AnimationPlayer", true, false)
	if rigs.is_empty() or players.is_empty():
		push_error("The Silly Meter lost its joints or its clips")
		return
	_rig = rigs[0] as Skeleton3D
	var source := players[0] as AnimationPlayer
	_arrow_clips = _split_player(source, true)
	_meter_clips = _split_player(source, false)
	source.queue_free()
	var body := StaticBody3D.new()
	body.name = "Stand"
	var round_shape := CylinderShape3D.new()
	round_shape.radius = 2.0
	round_shape.height = 6.0
	_stand = CollisionShape3D.new()
	_stand.shape = round_shape
	_stand.position = Vector3(0.0, 3.0, 0.0)
	body.add_child(_stand)
	_meter.add_child(body)
	_fluid_bone = _rig.find_bone("uvj_progressBar")
	_arrow_on = _find(_meter, "arrow") as Node3D
	_arrow_off = _find(_meter, "arrow7") as Node3D
	var tube := _find(_meter, "tube") as MeshInstance3D
	if tube != null and tube.get_active_material(0) is BaseMaterial3D:
		_fluid = tube.get_active_material(0).duplicate() as BaseMaterial3D
		tube.set_surface_override_material(0, _fluid)


## A player that only moves the arrow's joints, or only the others.
func _split_player(source: AnimationPlayer, arrow: bool) -> AnimationPlayer:
	var library := AnimationLibrary.new()
	for clip_name: String in source.get_animation_list():
		if (clip_name == "arrow_tube") != arrow:
			continue
		var clip := source.get_animation(clip_name).duplicate(true) as Animation
		var whole := clip_name == "phase_four_to_five" or clip_name == "phase_five"
		for track in range(clip.get_track_count() - 1, -1, -1):
			var bone := _rig.find_bone(String(clip.track_get_path(track).get_concatenated_subnames()))
			if not whole and _moves_with_arrow(bone) != arrow:
				clip.remove_track(track)
		library.add_animation(clip_name, clip)
	var player := AnimationPlayer.new()
	player.name = "ArrowClips" if arrow else "MeterClips"
	source.get_parent().add_child(player)
	player.root_node = player.get_path_to(source.get_node(source.root_node))
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.add_animation_library("", library)
	return player


func _moves_with_arrow(bone: int) -> bool:
	while bone >= 0:
		if _rig.get_bone_name(bone) in ["uvj_progressBar", "def_springA"]:
			return true
		bone = _rig.get_bone_parent(bone)
	return false


func _place_scientists() -> void:
	_place_scientist(2018, 1, _READER, true)
	_place_scientist(2019, 2, _CLIPBOARD, true)
	_place_scientist(2020, 3, _CLIPBOARD, false)


func _place_scientist(npc_id: int, origin_index: int, prop_path: String, hides_prop: bool) -> void:
	var origin := _find(_hall, "npc_origin_%d" % origin_index) as Node3D
	if origin == null:
		return
	var style := _TEAM.style(npc_id)
	var body := StaticBody3D.new()
	body.name = style.first_name
	body.set_meta("npc_id", npc_id)
	body.set_meta("hides_prop", hides_prop)
	body.visible = false
	_hall.add_child(body)
	body.global_position = origin.global_position + Vector3(0.0, 0.02, 0.0)
	var actor := ToonActor.new()
	actor.name = style.first_name
	body.add_child(actor)
	_NPC_LOOKS.show(actor, style, str(npc_id))
	_face(actor, origin)
	actor.ensure_clip("scientistJealous")
	actor.ensure_clip("scientistWork")
	actor.ensure_clip("scientistGame")
	actor.ensure_clip("scientistEmcee")
	_attach_prop(actor, prop_path)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.6
	shape.height = 3.0
	var collision := CollisionShape3D.new()
	collision.name = "Solid"
	collision.shape = shape
	collision.position = Vector3(0.0, shape.height * 0.5, 0.0)
	body.add_child(collision)
	_bodies.append(body)


func _attach_prop(actor: ToonActor, prop_path: String) -> void:
	var packed := load(prop_path) as PackedScene
	var hand := actor.find_child("def_joint_right_hold", true, false) as Node3D
	if packed == null or hand == null:
		return
	var prop := packed.instantiate() as Node3D
	_LIGHT.use(prop)
	prop.name = "HandProp"
	hand.add_child(prop)
	# The hand is in the toon's own Z-up space and the prop was exported Y-up, so stand
	# it up first. Then turn it half around, the way generateToon does.
	var grip := Basis(Vector3(0.0, 0.0, 1.0), PI) * Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5)
	var held := hand.global_basis.get_scale()
	prop.transform = Transform3D(grip.scaled(Vector3.ONE / maxf(held.y, 0.001)), Vector3(0.0, 0.0, 0.1))


## They wander while they work. The name and the solid part go where the feet are.
func _follow_feet(body: StaticBody3D, actor: ToonActor) -> void:
	var feet := actor.find_child("joint_shadow", true, false) as Node3D
	var solid := body.get_node_or_null("Solid") as CollisionShape3D
	if feet == null or solid == null:
		return
	actor.set_meta("tag_over", feet)
	var spot := body.to_local(feet.global_position)
	solid.position = Vector3(spot.x, solid.position.y, spot.z)


func _tick_scientists(delta: float) -> void:
	if _phase < 0:
		return
	for body in _bodies:
		if not body.visible:
			continue
		var actor := body.get_node_or_null(String(body.name)) as ToonActor
		if actor == null:
			continue
		var npc_id := int(body.get_meta("npc_id", 0))
		var clip := _scientist_clip(npc_id, _phase)
		if clip == "scientistWork:less":
			var span := (619.0 - 319.0) / 24.0
			var into := fposmod(_age, span)
			actor.pose_action("scientistWork", 319.0 / 24.0 + into)
		elif String(body.get_meta("clip", "")) != clip:
			actor.release_pose()
			actor.play_gesture(clip, 1.0, true)
			body.set_meta("clip", clip)
		_follow_feet(body, actor)
		var prop := actor.find_child("HandProp", true, false) as Node3D
		if prop != null:
			var hide := bool(body.get_meta("hides_prop", false)) and _phase >= 13
			prop.visible = not hide
		if npc_id == 2020:
			_say(body, delta)


func _sync_scientists(restart: bool) -> void:
	if not restart:
		return
	for body in _bodies:
		body.set_meta("clip", "")
		body.set_meta("line", -1)
		body.set_meta("line_left", 0.0)


func _scientist_clip(npc_id: int, phase: int) -> String:
	if npc_id == 2020:
		return "scientistEmcee"
	if phase <= 6:
		return "scientistJealous"
	if phase <= 11:
		return "scientistWork"
	if phase <= 12:
		return "scientistWork:less"
	return "scientistGame"


## The professor's lines go in the same speech bubbles every other character uses.
func _say(body: StaticBody3D, delta: float) -> void:
	var lines := _professor_lines()
	var left := float(body.get_meta("line_left", 0.0)) - delta
	var index := int(body.get_meta("line", -1))
	# Somebody is talking to the Professor. The show goes on afterwards.
	var talk := body.get_node_or_null(String(body.name))
	if talk != null and int(talk.get_meta("chat_until", 0)) > Time.get_ticks_msec() and String(talk.get_meta("chat_line", "")) != String(body.get_meta("called", "")):
		body.set_meta("line_left", 6.0)
		body.set_meta("line", -1)
		return
	if left <= 0.0:
		index += 1
		if index < lines.size():
			left = 4.5
			body.set_meta("called", lines[index])
			var actor := body.get_node_or_null(String(body.name))
			for speaker: Node in [body, actor]:
				if speaker != null:
					speaker.set_meta("chat_line", lines[index])
					speaker.set_meta("chat_kind", "")
					speaker.set_meta("chat_until", Time.get_ticks_msec() + int(left * 1000.0))
		else:
			index = -1
			left = 30.0
	body.set_meta("line", index)
	body.set_meta("line_left", left)


func _professor_lines() -> PackedStringArray:
	if _notch >= 0 and _clock == 0:
		return _TEAM.calls(_notch)
	if _phase <= 11:
		return _PRE
	if _HOLIDAYS.running(116):
		return _EXT
	if not _HOLIDAYS.running(60):
		return _EVERY_DAY_TOP
	if _phase == 12:
		return _TOP
	return _POST


func _face(actor: Node3D, origin: Node3D) -> void:
	var ahead := origin.to_global(Vector3(0.0, -1.0, 0.0)) - origin.global_position
	ahead.y = 0.0
	var heading := 0.0
	if ahead.length_squared() > 0.0001:
		heading = rad_to_deg(atan2(-ahead.x, -ahead.z))
	var body_scale := actor.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	actor.transform.basis = upright.scaled(Vector3.ONE * body_scale)


func _find(node: Node, wanted: String) -> Node:
	if node == null:
		return null
	if String(node.name) == wanted:
		return node
	for child in node.get_children():
		var found := _find(child, wanted)
		if found != null:
			return found
	return null
