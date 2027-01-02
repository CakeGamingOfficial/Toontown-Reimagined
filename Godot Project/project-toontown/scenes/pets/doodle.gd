extends Node3D

## One Doodle from phase_4 TT_pets-mod. Parts are the original geoms, posed
## from the neutral, walk, and run clips. A remote doodle plays the pose its
## owner published. DNA shows the same pieces Pet.setDNA shows: one head,
## ears, nose, and tail, plus the body texture and color. Three more numbers after
## the DNA are what it wears: a hat, a collar and a bow.

const _PACKED := preload("res://scenes/boot/packed_file.gd")
const _POSE_MESH := preload("res://scenes/chars/pose_mesh.gd")
const _PARTS_PATH := "res://assets/pets/doodle_parts.json"
const _CLIPS_PATH := "res://assets/pets/doodle_clips.bin"
const _CATALOG_PATH := "res://assets/pets/catalog.json"
const _MAPS := "res://assets/pets/maps/"
const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _LIFE := preload("res://scenes/pets/doodle_traits.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _COAT := preload("res://scenes/pets/doodle_coat.gdshader")
const _EYE := preload("res://scenes/pets/doodle_eye.gdshader")
const _WEAR := preload("res://scenes/pets/doodle_wear.gd")
const _CARD := preload("res://scenes/pets/doodle_card.gd")
const _MOODS := preload("res://scenes/pets/doodle_moods.gd")
const _FIND := preload("res://scenes/pets/doodle_find.gd")
const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _FPS := {"petOut": 24.0, "playDead": 8.0, "happy": 12.0, "neutral": 12.0, "walk": 24.0, "run": 24.0, "sadwalk": 24.0, "walkHappy": 24.0, "jump": 24.0, "speak": 24.0, "toBeg": 24.0, "fromBeg": 24.0, "fromPlayDead": 24.0, "swallow": 24.0, "toDig": 24.0, "dig": 24.0, "fromDig": 24.0, "disappear": 24.0, "reappear": 24.0}
const _PALETTE := "pets_palette_3cmla_1.png"
const _PUPIL := "pets_palette_2tmla_1.png"
## The eye pictures are see-through around the edges. They draw in this order.
const _EYE_ORDER := {"eyeWhites": 1, "leftPupil": 2, "rightPupil": 2, "leftHighlight": 3, "rightHighlight": 3, "leftBrow": 4, "rightBrow": 4}
const _LIDDED := ["leftPupil", "rightPupil", "leftHighlight", "rightHighlight"]
## These coats have a color of their own, so their eyelids do too.
const _LIDS := {"turtle": Color(0.36, 0.6, 0.05), "giraffe": Color(0.98, 0.9, 0.68), "leopard": Color(0.97, 0.91, 0.62)}
const _STAND := 2.2
const _TRICK_SOUNDS: Array[String] = ["jump", "beg", "play_dead", "rollover", "backflip", "heal_dance", "speak_v1"]
## These play through once and hold. Everything else goes round and round.
const _ONCE: Array[String] = ["petIn", "petOut", "jump", "toBeg", "fromBeg", "playDead", "fromPlayDead", "backflip", "swallow", "speak", "toDig", "fromDig"]
## What one treat in training teaches, by how well it was timed: missed, good, perfect.
const LESSON: Array[float] = [0.01, 0.03, 0.05]
## A trick it was only asked for teaches a little too.
const _HOME_LESSON := 0.005
## What each thing its Toons do changes. See doodle_traits.feel.
const _FED := {
	"affection": 0.35, "anger": -0.07, "boredom": -0.5, "excitement": 0.5,
	"fatigue": -0.2, "hunger": -0.5, "loneliness": -0.08, "playfulness": 0.1,
	"restlessness": -0.05, "sadness": -0.2,
}
const _PETTED := {
	"affection": 0.45, "anger": -0.1, "boredom": -0.8, "excitement": 0.5,
	"fatigue": -0.25, "loneliness": -0.2, "playfulness": 0.1,
	"restlessness": -0.2, "sadness": -0.2,
}
const _HEEDED := {
	"boredom": -0.85, "restlessness": -0.1, "playfulness": 0.2, "loneliness": -0.4,
	"sadness": -0.1, "fatigue": -0.05, "excitement": 0.05, "anger": -0.05,
}
const _CAME := {"excitement": 0.7, "loneliness": -0.4}
const _WENT := {"loneliness": 0.1}
const _BUSY_CLIPS: Array[String] = ["petIn", "petLoop", "petOut", "toBeg", "beg", "fromBeg", "eat", "swallow", "toDig", "dig", "fromDig"]
const _NEAR := 1.5
## It digs where its Toon can see it, on open and even ground, and comes running first when it
## is far away. When that does not work out it tries again a little later.
const _DIG_NEAR := 25.0
const _DIG_RETRY := 8.0
const _PAWS := 1.7
## No Toon may be standing this close to the hole.
const _DIG_ROOM := 3.0
const _DIG_TURNS: Array[float] = [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]
## PetConstants and PetGoalMgr. Every second and a half the doodle weighs
## wandering against going to see each Toon it has noticed. What it is already
## doing counts a little extra, and that wears off over a minute.
const _THINK := 1.5
const _NOTICES := 3
const _KEEP_ON := 1.3
const _KEEP_FOR := 60.0
const _HUNGRY := 1.2
const _LIKED := 1.2
const _LIKED_FOR := 7.0
## PetChase stops this far off, and only walks once it is nearly facing the way.
const _STOP := 5.0
const _TURN := TAU
const _FACING := 0.35
const _PACE := 12.0
const _SAD_PACE := 3.6
const _EARSHOT := 30.0
## Out on the town it keeps close to its Toon. It sets off once they are this far apart,
## stops this close, and pops up beside them when it is left behind.
const _SET_OFF := 6.0
const _CLOSE_BY := 3.6
const _LEFT_BEHIND := 38.0
const _LOST_FOR := 1.6
const _CATCH_UP := 24.0
const _ROUND: Array[float] = [0.0, 0.6, -0.6, 1.2, -1.2]
## Past these distances it moves in fewer, coarser steps, and then not at all.
const _FAR := 30.0
const _TOO_FAR := 110.0
## What it does about something that happens in the battle, and for how long.
const _FEELS := {
	"cheer": ["happy", 2.0], "ouch": ["sad", 2.2], "phew": ["laugh", 1.3], "win": ["dance", 600.0],
}
## SpeedChat's pet phrases, from PetObserve.
const _HEARD := {
	"here boy!": "come", "here girl!": "come", "follow me!": "come", "follow me.": "come",
	"stay.": "stay", "stay here!": "stay", "wait here.": "stay",
	"good boy!": "praise", "good girl!": "praise", "nice doodle.": "praise",
	"please don't bother me.": "away",
}

static var _parts: Array = []
static var _counts: Dictionary = {}
static var _joints: Dictionary = {}
static var _clips: PackedByteArray = PackedByteArray()
static var _catalog: Dictionary = {}
static var _textures: Dictionary = {}

var gui := false
var remote := false
## The player whose doodle this is, when it is somebody else's.
var peer := 0
var _owner_body: Node3D
var _rows: Array = []
var _mood: Dictionary = {}
var _tricks: Array = []
var _drift_left := 0.0
var _save_left := 5.0
var _acts: Array = []
var _act_left := 0.0
var _act_heal := 0
var _act_trick := -1
var _act_hop := false
var _act_floor := 0.0
var _want_trick := -1
## A count, the trick, and what it healed. Other players' games watch the count.
var trick_told: Array = [0, -1, 0]
## What it has dug up since it came here: how many things, and what the last one was.
var find_told: Array = [0, 0]
var _dig_wait := INF
var _digging := false
var _dig_yaw := 0.0
var _hole: Node3D
var _called := 0.0
var _want := ""
var _caller: Node3D
var _goal := ""
var _goal_body: Node3D
var _goal_age := 0.0
var _mode := ""
var _focus: Node3D
var _think_left := 0.0
var _liked: Dictionary = {}
## Following its Toon around Toontown, and not living in the yard.
var roaming := false
## Tricks do nothing for anybody's Laff on a street, or nobody would need a playground.
var heals := true
## It is waiting somewhere out of sight, such as outside a Cog building.
var away := false
## On its way home through a hole.
var leaving := false
var _moving := false
var _lost := 0.0
## Where it sits during a battle, and what it looks at.
var _seat := Vector3.INF
## Its name is on a card like everybody else's, drawn by nametags.gd.
var tagged := false
var _watching := Vector3.ZERO
var _worried := false
var _feeling := ""
var _feel_left := 0.0
var _skip := 0.0
var _spot := Vector3.ZERO
var _spot_left := 0.0
var _bumped := false
var _stuck := 0.0
var _home_slot := -1
var _said := ""
var _panel: CanvasLayer
var _clip := "neutral"
var _clock := 0.0
var posing := false
var _reverse := false
var _start_frame := 0
## Each part's next frame, already read. It is this frame a moment later.
var _ahead := {}
var _worn: Array[Node3D] = []
var _mark: Node3D
## Somebody else's doodle says how it feels. See doodle_moods.
var told_mood := ""
var _guests: Dictionary = {}
var _blink := 0.0
var _nodes: Dictionary = {}
var _meta: Dictionary = {}
var _dna: Array = []
var _eyes_open := ""
var _eyes_shut := ""
var _lid := Color.WHITE
var _shown: Dictionary = {}


static func _load_shared() -> void:
	if not _parts.is_empty():
		return
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_PARTS_PATH))
	_parts = saved["parts"]
	_counts = saved["clips"]
	_joints = saved["joints"]
	for part: Dictionary in _parts:
		var flat: Array = part["uv"]
		var spots := PackedVector2Array()
		spots.resize(flat.size() >> 1)
		for index: int in spots.size():
			spots[index] = Vector2(float(flat[index * 2]), float(flat[index * 2 + 1]))
		part["uv"] = spots
		part["tris"] = PackedInt32Array(part["tris"])
	_clips = _PACKED.bytes_of(_CLIPS_PATH)
	_catalog = JSON.parse_string(FileAccess.get_file_as_string(_CATALOG_PATH))


static func catalog() -> Dictionary:
	_load_shared()
	return _catalog


func _ready() -> void:
	_load_shared()
	for part in _parts:
		var info: Dictionary = part
		var mesh_node := MeshInstance3D.new()
		mesh_node.name = String(info["name"])
		mesh_node.mesh = ArrayMesh.new()
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := ShaderMaterial.new()
		material.shader = _EYE if _EYE_ORDER.has(String(info["name"])) else _COAT
		material.render_priority = int(_EYE_ORDER.get(String(info["name"]), 0))
		if String(info["name"]).ends_with("Nose"):
			material.set_shader_parameter("gloss", 0.35)
		mesh_node.material_override = material
		add_child(mesh_node)
		var key := String(info["name"])
		_nodes[key] = mesh_node
		_meta[key] = info
		mesh_node.visible = false
	var tag := Label3D.new()
	tag.name = "Name"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0.0, 2.75, 0.0)
	tag.pixel_size = 0.005
	tag.font_size = 60
	tag.font = _GUI.font()
	tag.modulate = Color(0.45, 0.0, 0.61, 1.0)
	tag.outline_modulate = Color(1, 1, 1, 1)
	tag.outline_size = 18
	tag.visible = false
	add_child(tag)
	if not gui:
		add_to_group("doodles")
		_add_shadow()
		_mark = _MOODS.new()
		_mark.position = Vector3(0.0, 3.35, 0.0)
		add_child(_mark)
	_pose()


func _add_shadow() -> void:
	var shadow := MeshInstance3D.new()
	shadow.name = "Shadow"
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = Vector2(2.2, 2.2)
	shadow.mesh = quad
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.0, 0.0, 0.0, 0.5)
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.albedo_texture = load("res://assets/neighborhoods/toontown_central/props/drop_shadow.png") as Texture2D
	shadow.material_override = material
	shadow.position = Vector3(0.0, 0.05, 0.0)
	add_child(shadow)


func show_pet(dna: Array, pet_name: String) -> void:
	_dna = dna.duplicate()
	_apply_dna()
	_dress()
	var tag := get_node_or_null("Name") as Label3D
	if tag != null:
		tag.text = pet_name
		tag.visible = not gui and not tagged and not pet_name.is_empty()
	_pose()


func clip_name() -> String:
	return _clip


func use_remote(clip: String) -> void:
	remote = true
	_owner_body = null
	var next := clip if clip != "" else "neutral"
	if next == _clip:
		return
	_clip = next
	_clock = 0.0


func follow(body: Node3D) -> void:
	_owner_body = body
	if body == null:
		return
	var back := body.global_transform.basis.z
	back.y = 0.0
	if back.length_squared() < 0.0001:
		back = Vector3(0.0, 0.0, 1.0)
	else:
		back = back.normalized()
	_home_slot = _KENNEL.slot()
	global_position = body.global_position + back * _STAND
	global_position.y = body.global_position.y
	_caller = body
	_goal = "chase"
	_goal_body = body
	_mode = "chase"
	_focus = body
	_like(body)
	_load_life()
	if not roaming and not _VISIT.visiting():
		_dig_wait = _FIND.wait(true, _LIFE.contented(_mood, _rows), _LIFE.unhappy(_mood, _rows))
	var net := ToonNet.live()
	if net != null and not net.home_note.is_connected(_on_note):
		net.home_note.connect(_on_note)


func hold_trick(clip: String, elapsed: float, reverse := false, start_frame := 0) -> void:
	posing = true
	if _clip != clip or _reverse != reverse or _start_frame != start_frame:
		_shown.clear()
	_clip = clip
	_reverse = reverse
	_start_frame = start_frame
	_clock = elapsed
	_pose()


func release_trick() -> void:
	posing = false
	_reverse = false
	_start_frame = 0
	_clip = "neutral"
	_clock = 0.0
	_shown.clear()
	_pose()


func _process(delta: float) -> void:
	if posing:
		_blink += delta
		_pose()
		return
	if roaming and not remote and _gone():
		return
	if gui:
		_clip = "happy"
	elif remote:
		pass
	elif _act_left > 0.0:
		_act_left -= delta
		if _act_left <= 0.0:
			_advance_act()
		elif _digging:
			rotation.y = rotate_toward(rotation.y, _dig_yaw, _TURN * 0.5 * delta)
		elif _act_hop:
			global_position.y = _act_floor + hop_height(_clock + delta)
	else:
		_live(delta)
		if roaming:
			_go_along(delta)
		else:
			_follow(delta)
	_clock += delta
	_blink += delta
	_show_mood()
	_mind_hole()
	if _worth_posing(delta):
		_pose()


## A crowd of doodles far away, or one that can't be seen, need not be drawn so finely.
func _worth_posing(delta: float) -> bool:
	if gui:
		return true
	if not is_visible_in_tree():
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	var far := camera.global_position.distance_to(global_position)
	if far > _TOO_FAR or far > 8.0 and camera.is_position_behind(global_position + Vector3.UP):
		return false
	_skip -= delta
	if far > _FAR and _skip > 0.0:
		return false
	_skip = 0.12
	return true


## It stays behind when its Toon goes somewhere it can't, and is there again afterwards.
func _gone() -> bool:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	var waits := not is_instance_valid(_owner_body) or toon == null or bool(toon.call("doodle_waits"))
	if waits:
		if not away:
			away = true
			_leave_off()
			_seat = Vector3.INF
			_hide_panel()
		visible = false
		return true
	if away:
		away = false
		_pop_beside()
	visible = not has_meta("on_stage")
	return false


func _leave_off() -> void:
	_acts.clear()
	_act_left = 0.0
	_act_heal = 0
	_act_trick = -1
	_act_hop = false
	_digging = false
	_reverse = false
	_start_frame = 0
	_called = 0.0
	_want = ""
	_shown.clear()


func _go_along(delta: float) -> void:
	if _seat != Vector3.INF:
		_sit_out(delta)
		return
	if _called > 0.0 and is_instance_valid(_caller):
		_answer(delta)
	else:
		_called = 0.0
		_notice_guests()
		_trail(delta)
	_stand(delta)
	if _act_left <= 0.0 and _wet():
		_clip = "swim"


## Trots after its Toon, round the corners in between.
func _trail(delta: float) -> void:
	var offset := _owner_body.global_position - global_position
	var drop := absf(offset.y)
	offset.y = 0.0
	var far := offset.length()
	if _mode == "stay":
		if far < _LEFT_BEHIND:
			_idle()
			return
		_set_mode("chase", _owner_body)
	if far > _LEFT_BEHIND:
		_pop_beside()
		return
	if far > _SET_OFF:
		_moving = true
	# It ends up at the Toon's side, where it doesn't stand in front of the camera.
	var beside := _flank() - global_position
	beside.y = 0.0
	if _moving and beside.length() < 0.5:
		_moving = false
	if not _moving:
		_lost = _lost + delta if drop > 5.0 else 0.0
		if _lost > _LOST_FOR:
			_pop_beside()
		_idle()
		return
	var pace := clampf(far * 1.9, 8.0, _CATCH_UP)
	var step := beside.normalized() * minf(pace * delta, beside.length())
	for turn: float in _ROUND:
		var way := step.rotated(Vector3.UP, turn)
		if _blocked(way):
			continue
		_lost = maxf(_lost - delta, 0.0) if turn == 0.0 else _lost + delta * 0.4
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-12.0 * delta))
		global_position += way
		_clip = "run" if pace > 13.0 else _walk_clip()
		if _lost > _LOST_FOR:
			_pop_beside()
		return
	_idle()
	if far < _CLOSE_BY + 1.0:
		# Near enough, when there is no room right beside them.
		_moving = false
		return
	_lost += delta
	if _lost > _LOST_FOR:
		_pop_beside()


func _behind() -> Vector3:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	return toon.call("doodle_side") as Vector3 if toon != null else Vector3.BACK


## Beside its Toon and a step ahead, on whichever side it is already.
func _flank() -> Vector3:
	var from := _owner_body.global_position
	var back := _behind()
	var right := back.rotated(Vector3.UP, PI * 0.5)
	var side := 1.0 if (global_position - from).dot(right) >= 0.0 else -1.0
	return from + right * side * 3.4 - back * 1.5


## It hops up out of the ground next to its Toon, on the side where there is room.
func _pop_beside() -> void:
	_lost = 0.0
	_moving = false
	var from := _owner_body.global_position
	var back := _behind()
	var space := get_world_3d().direct_space_state
	var spot := from
	for turn: float in [1.9, -1.9, 1.4, -1.4, 2.6, -2.6, 0.8, -0.8]:
		var way := back.rotated(Vector3.UP, turn)
		var chest := from + Vector3.UP * 1.2
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + way * 4.0, _walls(), _own_shape())).is_empty():
			spot = from + way * 3.0
			break
	global_position = spot
	_look_along(Vector3(from.x - spot.x, 0.0, from.z - spot.z))
	_out_of_hole()


func _out_of_hole() -> void:
	var movie := (load("res://scenes/battle/gag_movie.gd") as GDScript).new() as Node
	get_parent().add_child(movie)
	var portal := movie.call("_pet_hole", self) as Node
	var gate := {"sound": false}
	# _pet_arrive waits for a second before the hole opens.
	hold_trick("reappear", 0.0)
	await movie.call("_run", movie.call("pet_in_seconds") - 1.0, func() -> bool:
		return not leaving and not has_meta("on_stage") and not _toon_waits()
	, func(elapsed: float) -> void:
		movie.call("_pet_arrive", self, portal, elapsed + 1.0, gate)
	)
	if is_instance_valid(portal):
		portal.queue_free()
	movie.queue_free()
	if not leaving:
		release_trick()


func _toon_waits() -> bool:
	var toon := get_parent().get_node_or_null("PlaygroundToon") if is_inside_tree() else null
	return toon == null or bool(toon.call("doodle_waits"))


## It digs a hole and goes home through it. The choice to stay there is saved already.
func teleport_home() -> void:
	if leaving:
		return
	leaving = true
	_leave_off()
	_hide_panel()
	var movie := (load("res://scenes/battle/gag_movie.gd") as GDScript).new() as Node
	get_parent().add_child(movie)
	await movie.call("_pet_leave", self, func() -> bool: return is_inside_tree() and not is_queued_for_deletion())
	movie.queue_free()
	queue_free()


## street_fight.gd gives it a place behind the Toons, from where it watches the battle.
func watch_battle(seat: Vector3, looking_at: Vector3, worried: bool) -> void:
	if remote or gui:
		return
	if _seat == Vector3.INF:
		_leave_off()
		_hide_panel()
		_feeling = ""
	_seat = seat
	_watching = looking_at
	_worried = worried


func stop_watching() -> void:
	_seat = Vector3.INF
	_feeling = ""


## Something happened in the battle. Being happy about the win goes on until it is over.
func feel_battle(what: String) -> void:
	if _seat == Vector3.INF or not _FEELS.has(what) or _feeling == "win" or (_feeling == "ouch" and what == "cheer"):
		return
	if _feeling != what:
		_clock = 0.0
	_feeling = what
	_feel_left = float(_FEELS[what][1])


func _sit_out(delta: float) -> void:
	var offset := _seat - global_position
	offset.y = 0.0
	if offset.length() > 0.3:
		global_position += offset.normalized() * minf(15.0 * delta, offset.length())
		_look_along(offset)
		_clip = "run"
	else:
		var ahead := _watching - global_position
		rotation.y = lerp_angle(rotation.y, atan2(-ahead.x, -ahead.z), 1.0 - exp(-8.0 * delta))
		_feel_left -= delta
		if _feel_left <= 0.0:
			_feeling = ""
		_clip = String(_FEELS[_feeling][0]) if _feeling != "" else ("sad" if _worried else "neutral")
	_stand(delta)


func _follow(delta: float) -> void:
	if _owner_body == null or not is_instance_valid(_owner_body):
		_clip = "neutral"
		return
	if _called > 0.0 and is_instance_valid(_caller):
		_answer(delta)
	else:
		_called = 0.0
		_think(delta)
		if _mode == "chase" and is_instance_valid(_focus):
			_pursue(delta)
		elif _mode == "stay":
			_idle()
		else:
			_roam(delta)
		_dig_wait -= delta
		if _dig_wait <= 0.0:
			_start_dig()
	_stand(delta)
	if _act_left <= 0.0 and _wet():
		_clip = "swim"


## A hunch. It gets its nose down, digs, and something comes up.
func _start_dig() -> void:
	_dig_wait = _DIG_RETRY
	if _KENNEL.digs_left(_FIND.A_DAY) <= 0:
		_dig_wait = INF
		return
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon == null or bool(toon.get("_locked")) or _mode == "stay" or _panel != null:
		return
	if _away() > _DIG_NEAR:
		_come_to(_owner_body)
		_want = "dig"
		return
	if _wet():
		return
	var turns := _DIG_TURNS.filter(func(turn: float) -> bool: return _good_ground(rotation.y + turn))
	if turns.is_empty():
		return
	_digging = true
	_dig_yaw = rotation.y + float(turns[0])
	_begin([
		{"clip": "toDig", "seconds": clip_seconds("toDig")},
		{"clip": "dig", "seconds": clip_seconds("dig") * 6.0},
		{"clip": "fromDig", "seconds": clip_seconds("fromDig"), "find": true},
		{"clip": "happy", "seconds": 1.8},
	], 0)


func _good_ground(yaw: float) -> bool:
	var space := get_world_3d().direct_space_state
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	if _blocked(ahead * 0.5):
		return false
	for body: Node3D in _company():
		if body.global_position.distance_to(global_position + ahead * _PAWS) < _DIG_ROOM:
			return false
	for reach: float in [0.0, _PAWS, _PAWS + 0.9]:
		var top := global_position + ahead * reach + Vector3.UP * 2.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 4.0, _walls(), _own_shape()))
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.96 or absf((hit["position"] as Vector3).y - global_position.y) > 0.35:
			return false
		if _water_at(top) > (hit["position"] as Vector3).y:
			return false
	return true


## The prize is its Toon's as soon as it is out of the ground.
func _dig_up() -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon == null or _home_slot != _KENNEL.slot():
		return
	_KENNEL.note_dig()
	var found := _FIND.give(toon, pet_title())
	find_told = [int(find_told[0]) + 1, int(found[0])]
	show_find(int(found[0]))
	toon.call("show_notice", String(found[1]))
	_mood = _LIFE.feel(_mood, {"boredom": -0.3, "playfulness": 0.1})
	_dig_wait = _FIND.wait(false, _LIFE.contented(_mood, _rows), _LIFE.unhappy(_mood, _rows))


## Everyone at the estate sees what came up.
func show_find(kind: int) -> void:
	if not is_visible_in_tree():
		return
	if not is_instance_valid(_hole):
		_open_hole()
	_hole.call("pop", kind)


func _open_hole() -> void:
	_hole = _FIND.new()
	get_parent().add_child(_hole)
	_hole.global_position = global_position + Vector3.FORWARD.rotated(Vector3.UP, rotation.y) * _PAWS
	_hole.rotation.y = rotation.y


## The dirt flies for as long as it digs, here and in the games of the Toons who are visiting.
func _mind_hole() -> void:
	if gui:
		return
	if _clip == "dig":
		if not is_instance_valid(_hole) and is_visible_in_tree():
			_open_hole()
	elif is_instance_valid(_hole):
		_hole.call("finish")
		_hole = null


## Called over, or fetching a treat. It comes straight here, whatever is in the way.
func _answer(delta: float) -> void:
	var offset := _caller.global_position - global_position
	offset.y = 0.0
	var left := offset.length() - _NEAR
	_called -= delta
	if left < 0.05:
		_called = 0.0
		_look_along(offset)
		var want := _want
		_want = ""
		if want == "scratch":
			_scratched()
		elif want == "feed":
			feed()
		elif want == "eat":
			_eat()
		elif want == "trick":
			_try_trick(_want_trick)
		elif want == "dig":
			_start_dig()
		if _act_left <= 0.0:
			_idle()
		return
	if _called <= 0.0:
		_want = ""
	_clip = "run" if left > 6.0 else _walk_clip()
	global_position += offset.normalized() * minf(20.0 * delta, left)
	_look_along(offset)


func _idle() -> void:
	_clip = "happy" if _LIFE.contented(_mood, _rows) and _LIFE.dominant(_mood, _rows) != "neutral" else "neutral"
	if _LIFE.unhappy(_mood, _rows):
		_clip = "sad"


func _walk_clip() -> String:
	if _LIFE.unhappy(_mood, _rows):
		return "sadwalk"
	return "walkHappy" if _LIFE.dominant(_mood, _rows) == "excitement" else "walk"


## PetGoalMgr.updatePriorities.
func _think(delta: float) -> void:
	_goal_age += delta
	_think_left -= delta
	_notice_guests()
	if _goal == "chase" and not is_instance_valid(_goal_body):
		_goal = ""
		_think_left = 0.0
	if _think_left > 0.0:
		return
	_think_left = _THINK
	var best := -1.0
	var choices: Array = []
	if _goal != "":
		best = _worth(_goal, _goal_body) * lerpf(_KEEP_ON, 1.0, minf(_goal_age / _KEEP_FOR, 1.0))
		choices = [[_goal, _goal_body]]
	var goals: Array = [["wander", null]]
	for body in _company():
		goals.append(["chase", body])
	for goal: Array in goals:
		var worth := _worth(goal[0], goal[1])
		if worth > best:
			best = worth
			choices = [goal]
		elif worth == best:
			choices.append(goal)
	var chosen: Array = choices.pick_random()
	if chosen[0] == _goal and chosen[1] == _goal_body:
		return
	_goal = chosen[0]
	_goal_body = chosen[1]
	_goal_age = 0.0
	_set_mode(_goal, _goal_body)


func _set_mode(mode: String, body: Node3D) -> void:
	_mode = mode
	_focus = body
	_spot_left = 0.0
	_stuck = 0.0


func _worth(goal: String, body: Node3D) -> float:
	var worth := 1.0
	if goal != "chase" or not is_instance_valid(body):
		return worth
	if _LIFE.dominant(_mood, _rows) == "hunger":
		worth *= _HUNGRY
	if Time.get_ticks_msec() / 1000.0 - float(_liked.get(body.get_instance_id(), -100.0)) < _LIKED_FOR:
		worth *= _LIKED
	return worth


## Its own Toon always, and the nearest of the others.
func _company() -> Array[Node3D]:
	var others: Array[Node3D] = []
	for remotes in get_tree().get_nodes_in_group("remote_toons"):
		for actor in remotes.call("people"):
			others.append(actor)
	others.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	var found: Array[Node3D] = [_owner_body]
	for body in others:
		if found.size() < _NOTICES:
			found.append(body)
	return found


func _like(body: Node3D) -> void:
	if body != null:
		_liked[body.get_instance_id()] = Time.get_ticks_msec() / 1000.0


func _pursue(delta: float) -> void:
	if _steer(_focus.global_position, delta):
		_stuck = 0.0
		return
	if not _bumped:
		return
	# PetUnstick. Something is between them, so it noses about for a way round.
	_bumped = false
	_stuck += delta
	if _stuck > 1.0:
		_set_mode("wander", null)


## PetWander. A spot somewhere ahead, then a wait that depends on how far it was.
func _roam(delta: float) -> void:
	_spot_left -= delta
	if _spot_left <= 0.0:
		var far := _bell(3.0, 30.0)
		var turn := deg_to_rad(_bell(-135.0, 135.0))
		if _bumped:
			_bumped = false
			turn += PI
		_spot = global_position + Vector3.FORWARD.rotated(Vector3.UP, rotation.y + turn) * far
		_spot_left = far / _pace() * randf_range(1.2, 3.0)
	var was := _bumped
	_steer(_spot, delta)
	if _bumped and not was:
		_spot = global_position
		_spot_left *= 0.5


## normalDistrib: a bell curve that never leaves the range.
func _bell(low: float, high: float) -> float:
	for _try in 20:
		var pick := randfn((low + high) * 0.5, (high - low) / 6.0)
		if pick >= low and pick <= high:
			return pick
	return (low + high) * 0.5


func _pace() -> float:
	return _SAD_PACE if _LIFE.unhappy(_mood, _rows) else _PACE


## PetChase. Turns to face the target, and walks once it nearly does.
func _steer(target: Vector3, delta: float) -> bool:
	var offset := target - global_position
	offset.y = 0.0
	var far := offset.length()
	if far <= _STOP:
		_idle()
		return true
	var wanted := atan2(-offset.x, -offset.z)
	var off := angle_difference(rotation.y, wanted)
	rotation.y += clampf(off, -_TURN * delta, _TURN * delta)
	_clip = _walk_clip()
	if absf(off) > _FACING:
		return true
	var step := Vector3.FORWARD.rotated(Vector3.UP, rotation.y) * minf(_pace() * delta, far - _STOP)
	if _blocked(step):
		_bumped = true
		_idle()
		return false
	global_position += step
	return true


## A wall ahead, a drop it can't climb back from, or the edge of the yard.
func _blocked(step: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var ahead := step.normalized()
	var chest := global_position + Vector3.UP * 1.2
	var ray := PhysicsRayQueryParameters3D.create(chest, chest + ahead * 1.6, _walls(), _own_shape())
	var hit := space.intersect_ray(ray)
	if not hit.is_empty() and (hit["normal"] as Vector3).y < 0.5:
		return true
	var toe := global_position + ahead * 1.2 + Vector3.UP * 2.0
	ray = PhysicsRayQueryParameters3D.create(toe, toe + Vector3.DOWN * 40.0, _walls(), _own_shape())
	hit = space.intersect_ray(ray)
	if hit.is_empty():
		return true
	var ground := maxf((hit["position"] as Vector3).y, _water_at(toe))
	return absf(ground - global_position.y) > 2.0


func _walls() -> int:
	return (_owner_body as CollisionObject3D).collision_mask if _owner_body is CollisionObject3D else 1


func _own_shape() -> Array[RID]:
	var skip: Array[RID] = []
	if _owner_body is CollisionObject3D:
		skip.append((_owner_body as CollisionObject3D).get_rid())
	return skip


func _look_along(offset: Vector3) -> void:
	if offset.length_squared() > 0.0001:
		look_at(global_position + offset, Vector3.UP)


## Keeps the doodle's feet on the ground. In the pond it paddles on top.
func _stand(delta: float) -> void:
	var top := global_position + Vector3.UP * 2.0
	if _called > 0.0:
		# It cuts straight across, so it may have a bank to climb.
		top.y = maxf(global_position.y, minf(_caller.global_position.y, global_position.y + 4.0)) + 1.5
	var ray := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 40.0, _walls(), _own_shape())
	var found := get_world_3d().direct_space_state.intersect_ray(ray)
	var floor_y := global_position.y
	if not found.is_empty():
		floor_y = (found["position"] as Vector3).y
	floor_y = maxf(floor_y, _water_at(global_position))
	global_position.y = lerpf(global_position.y, floor_y, 1.0 - exp(-14.0 * delta))


func _water_at(at: Vector3) -> float:
	for box in ToonActor._water_planes(self):
		if at.x >= box.position.x and at.x <= box.end.x and at.z >= box.position.z and at.z <= box.end.z:
			# Shoulders out of the water.
			return box.end.y - 0.9
	return -INF


func _apply_dna() -> void:
	if _dna.size() < 9:
		return
	for node in _nodes.values():
		(node as MeshInstance3D).visible = false
	var body := int(_dna[4])
	var bodies: Array = _catalog["bodies"]
	var body_name := String(bodies[clampi(body, 0, bodies.size() - 1)])
	var color := _palette_color(int(_dna[5]))
	var color_scale := float((_catalog["scales"] as Array)[clampi(int(_dna[6]), 0, 8)])
	var part_color := _amplify(color, color_scale)
	_paint("body", color, String((_catalog["body_textures"] as Dictionary)[body_name]))
	var feet := "normal"
	if body_name == "turtle" or body_name == "giraffe" or body_name == "leopard":
		feet = body_name
	var foot_tex := String((_catalog["foot_textures"] as Dictionary)[feet])
	_paint("leftFoot", color, foot_tex)
	_paint("rightFoot", color, foot_tex)
	_show_piece((_catalog["heads"] as Array), int(_dna[0]), part_color, "")
	var ear_name := _show_piece((_catalog["ears"] as Array), int(_dna[1]), part_color, "")
	if ear_name != "":
		var exotic: Dictionary = _catalog["exotic_ears"] if body_name == "giraffe" or body_name == "leopard" else _catalog["ear_textures"]
		if exotic.has(ear_name):
			_paint(ear_name, part_color, String(exotic[ear_name]))
	_show_piece((_catalog["noses"] as Array), int(_dna[2]), part_color, "")
	var tail_name := _show_piece((_catalog["tails"] as Array), int(_dna[3]), part_color, "")
	if tail_name != "":
		var tail_tex := ""
		if body_name == "giraffe":
			tail_tex = String(_catalog["giraffe_tail"])
		elif body_name == "leopard":
			tail_tex = String(_catalog["leopard_tail"])
		elif (_catalog["tail_textures"] as Dictionary).has(tail_name):
			tail_tex = String((_catalog["tail_textures"] as Dictionary)[tail_name])
		if tail_tex != "":
			_paint(tail_name, part_color, tail_tex)
	_paint("extra", color, _PALETTE)
	var boy := int(_dna[8]) == 1
	var eyes: Dictionary = _catalog["eyes"]
	_eyes_open = String(eyes["boy"] if boy else eyes["girl"])
	_eyes_shut = String(eyes["boy_blink"] if boy else eyes["girl_blink"])
	_lid = color * (_LIDS.get(body_name, Color.WHITE) as Color)
	_paint("eyeWhites", Color.WHITE, _eyes_open)
	var eye := _palette_eye(int(_dna[7]))
	_paint("leftPupil", eye, _PUPIL)
	_paint("rightPupil", eye, _PUPIL)
	_paint("leftHighlight", Color.WHITE, _PUPIL)
	_paint("rightHighlight", Color.WHITE, _PUPIL)
	_paint("leftBrow", Color.BLACK, _PUPIL)
	_paint("rightBrow", Color.BLACK, _PUPIL)


func _show_piece(choices: Array, index: int, color: Color, texture_name: String) -> String:
	if index < 0 or index >= choices.size():
		return ""
	var piece := String(choices[index])
	_paint(piece, color, texture_name if texture_name != "" else _PALETTE)
	return piece


func _paint(part: String, color: Color, texture_name: String) -> void:
	if not _nodes.has(part):
		return
	var mesh_node := _nodes[part] as MeshInstance3D
	mesh_node.visible = true
	var material := mesh_node.material_override as ShaderMaterial
	material.set_shader_parameter("tint", color)
	if texture_name != "":
		material.set_shader_parameter("picture", _texture(texture_name))


func _pose() -> void:
	var clip := _clip if _counts.has(_clip) else "neutral"
	var count := maxi(int(_counts[clip]), 1)
	var cursor := _clock * float(_FPS.get(clip, 12.0))
	var once := posing or (_act_left > 0.0 and not clip in ["petLoop", "dig"]) or (remote and _ONCE.has(_clip))
	if once:
		cursor = float(count - 1) - cursor if _reverse else cursor + float(_start_frame)
		cursor = clampf(cursor, 0.0, float(count - 1))
	else:
		cursor = fposmod(cursor, float(count))
	var frame := mini(int(cursor), count - 1)
	var following := mini(frame + 1, count - 1) if once else (frame + 1) % count
	var blend := cursor - float(frame)
	var stamp := "%s:%d:%d" % [clip, frame, following]
	for part: String in _nodes:
		var mesh_node := _nodes[part] as MeshInstance3D
		if not mesh_node.visible:
			continue
		if String(_shown.get(part, "")) == stamp:
			_POSE_MESH.slide(mesh_node, blend)
			continue
		_shown[part] = stamp
		var info: Dictionary = _meta[part]
		# Playing forward, this frame was the last mesh's next one.
		var kept: Dictionary = _ahead.get(part, {})
		var now: Dictionary = kept if String(kept.get("key", "")) == "%s:%d" % [clip, frame] else _frame_of(info, clip, frame)
		var nxt := _frame_of(info, clip, following)
		_ahead[part] = nxt
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = now["points"]
		arrays[Mesh.ARRAY_NORMAL] = now["normals"]
		arrays[Mesh.ARRAY_TEX_UV] = info["uv"]
		arrays[Mesh.ARRAY_INDEX] = info["tris"]
		var mesh := mesh_node.mesh as ArrayMesh
		mesh.clear_surfaces()
		_POSE_MESH.prepare(mesh)
		_POSE_MESH.add(mesh, arrays, nxt["points"], nxt["normals"])
		_POSE_MESH.slide(mesh_node, blend)
	for thing: Node3D in _worn:
		var bone := String(thing.get_meta("bone"))
		# The collar stretches with the chest, so the whole thing is blended as it is.
		var now := bone_at(bone, clip, frame)
		var then := bone_at(bone, clip, following)
		var mixed := Transform3D(Basis(now.basis.x.lerp(then.basis.x, blend), now.basis.y.lerp(then.basis.y, blend), now.basis.z.lerp(then.basis.z, blend)), now.origin.lerp(then.origin, blend))
		thing.transform = mixed * (thing.get_meta("rest") as Transform3D)
	if _blink > 3.4 and _eyes_shut != "":
		var shut := _blink < 3.55
		_paint("eyeWhites", _lid if shut else Color.WHITE, _eyes_shut if shut else _eyes_open)
		for part in _LIDDED:
			if _nodes.has(part):
				(_nodes[part] as MeshInstance3D).visible = _blink >= 3.55
		if _blink >= 3.55:
			_blink = 0.0


## One part at one frame. The file keeps all the points and then all the normals.
static func _frame_of(info: Dictionary, clip: String, frame: int) -> Dictionary:
	var count := int(info["count"])
	var at := (int((info["offset"] as Dictionary)[clip]) + frame * count * 6) * 4
	var middle := at + count * 12
	return {
		"key": "%s:%d" % [clip, frame],
		"points": _clips.slice(at, middle).to_vector3_array(),
		"normals": _clips.slice(middle, middle + count * 12).to_vector3_array(),
	}


## Where the head, neck, tail or mouth is at one frame of a clip.
static func bone_at(bone: String, clip: String, frame: int) -> Transform3D:
	_load_shared()
	var at := (int((_joints[bone] as Dictionary)[clip]) + frame * 12) * 4
	var rows := _clips.slice(at, at + 48).to_vector3_array()
	return Transform3D(Basis(rows[0], rows[1], rows[2]), rows[3])


## Its mouth right now, in the world. A tossed jellybean goes there.
func mouth() -> Vector3:
	var clip := _clip if _counts.has(_clip) else "neutral"
	var last := maxi(int(_counts[clip]) - 1, 0)
	return to_global(bone_at("mouth", clip, clampi(int(_clock * float(_FPS.get(clip, 12.0))), 0, last)).origin)


## How long a clip takes to play through.
static func clip_seconds(clip: String) -> float:
	_load_shared()
	return float(_counts.get(clip, 12)) / float(_FPS.get(clip, 12.0))


## The hat, collar and bow. Each was made on a doodle standing still, and rides along
## with its head or neck from there.
func _dress() -> void:
	for thing: Node3D in _worn:
		thing.queue_free()
	_worn.clear()
	var hat := false
	for slot: int in 3:
		var pick := int(_dna[9 + slot]) if _dna.size() > 9 + slot else -1
		var thing := _WEAR.make(slot, pick)
		if thing == null:
			continue
		hat = hat or slot == 0
		var bone := _WEAR.bone_of(slot, pick)
		thing.set_meta("bone", bone)
		thing.set_meta("rest", bone_at(bone, "neutral", 0).affine_inverse())
		add_child(thing)
		_worn.append(thing)
	# A tuft of feathers would stick out through a hat.
	if hat and _nodes.has("feathers"):
		(_nodes["feathers"] as MeshInstance3D).visible = false


func _wet() -> bool:
	return global_position.y < _water_at(global_position) + 0.25


## The picture over its head. During the Silly holidays it says how it feels instead.
func _show_mood() -> void:
	if _mark == null:
		return
	var mood := told_mood if remote else feeling()
	if not remote and _said != "" and mood != "confusion":
		mood = "neutral"
	if _digging or remote and _clip in ["toDig", "dig"]:
		_mark.call("feel", "surprise" if _clip != "happy" else "happy")
		return
	_mark.call("feel", mood if _act_left <= 0.0 and not posing else "neutral")


## The one thing it feels the most.
func feeling() -> String:
	return told_mood if remote else _LIFE.dominant(_mood, _rows)


func mood_row() -> Dictionary:
	return _mood


func trait_rows() -> Array:
	return _rows


## Everybody who comes by cheers it up, and it misses them a little when they go.
func _notice_guests() -> void:
	var here: Dictionary = {}
	for remotes in get_tree().get_nodes_in_group("remote_toons"):
		for actor in remotes.call("people"):
			here[(actor as Node).get_instance_id()] = true
	for who: int in here:
		if not _guests.has(who):
			_mood = _LIFE.feel(_mood, _CAME)
	for who: int in _guests:
		if not here.has(who):
			_mood = _LIFE.feel(_mood, _WENT)
	_guests = here


func _palette_color(index: int) -> Color:
	var colors: Array = _catalog["colors"]
	var row: Array = colors[clampi(index, 0, colors.size() - 1)]
	return Color(float(row[0]), float(row[1]), float(row[2]), 1.0)


func _palette_eye(index: int) -> Color:
	var colors: Array = _catalog["eye_colors"]
	var row: Array = colors[clampi(index, 0, colors.size() - 1)]
	return Color(float(row[0]), float(row[1]), float(row[2]), 1.0)


func _amplify(color: Color, amount: float) -> Color:
	return Color(
		minf(color.r * amount, 1.0),
		minf(color.g * amount, 1.0),
		minf(color.b * amount, 1.0),
		1.0
	)


static func _texture(file_name: String) -> Texture2D:
	if _textures.has(file_name):
		return _textures[file_name]
	var texture := load(_MAPS + file_name) as Texture2D
	_textures[file_name] = texture
	return texture


func _load_life() -> void:
	var record := _KENNEL.current()
	_rows = record.get("traits", [])
	if _rows.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(String(record.get("name", "Doodle")))
		var rolled: Dictionary = _LIFE.roll(rng, int(record.get("zone", 2000)))
		_rows = rolled["rows"]
		record["traits"] = _rows
	var mood = record.get("mood", {})
	_mood = mood if mood is Dictionary and not (mood as Dictionary).is_empty() else _LIFE.blank_mood()
	var tricks = record.get("tricks", [])
	_tricks = []
	for index in 7:
		var known := 0.0
		if tricks is Array and index < (tricks as Array).size():
			known = float((tricks as Array)[index])
		_tricks.append(known)
	var stamp := float(record.get("mood_at", 0.0))
	if stamp > 0.0:
		var elapsed := clampf(Time.get_unix_time_from_system() - stamp, 0.0, 48.0 * 3600.0)
		_mood = _LIFE.drift(_mood, _rows, elapsed)
	_mood = _LIFE.feel(_mood, _CAME)
	_remember()
	_mood_chat()


func _live(delta: float) -> void:
	_drift_left -= delta
	_save_left -= delta
	if _drift_left > 0.0:
		return
	_drift_left = 1.0
	_mood = _LIFE.drift(_mood, _rows, 1.0)
	if _save_left <= 0.0:
		_save_left = 5.0
		_remember()
	_mood_chat()


func _remember() -> void:
	# A pick of another toon must not write this doodle over theirs.
	if remote or gui or _home_slot < 0 or _home_slot != _KENNEL.slot():
		return
	_KENNEL.update_life(_mood, _tricks)


## Pet.showMood during April Toons or the Silly Meter extension. A mood other
## than confusion is said out loud. Confusion keeps the picture over its head.
## Neutral clears the line.
const _MOOD_LINES := {
	"hunger": [
		"I'm tired of JellyBeans! How'bout giving me a slice of pie?",
		"How'bout a Red JellyBean? I'm tired of the Green ones!",
		"Oh, those JellyBeans were for planting?!! But I'm hungry!",
	],
	"boredom": [
		"I'm dying of boredom over here!",
		"You didn't think I understood you, huh?",
		"Could we, like, DO something already?",
	],
	"excitement": [
		"Wow, it's you, it's you, it's you!",
		"mmm, jellybeans, mmm!",
		"Does it GET any better than this?",
		"Happy April Toons' Week!",
	],
	"sadness": [
		"Don't go, Don't go, Don't go, Don't go, Don't go, Don't go, Don't go, Don't go, Don't go, Don't go, Don't go...",
		"I'll be good, I promise!",
		"I don't know WHY I'm sad, I just am!!!",
	],
	"restlessness": ["I'm sooo restless!!!"],
	"playfulness": [
		"Let's play, Let's play, Let's play, Let's play, Let's play, Let's play, Let's play, Let's play, Let's play...",
		"Play with me or I dig up some flowers!",
		"Lets run around and  around and around and around and around and around...",
	],
	"loneliness": [
		"Where have you been?",
		"Wanna cuddle?",
		"I want to go with you when you fight Cogs!",
	],
	"fatigue": [
		"That swim in the pond really tired me out!",
		"Being a Doodle is exhausting!",
		"I gotta get to Dreamland!",
	],
	"anger": [
		"... and you wonder why I never give you a Toon-up?!!!",
		"You always leave me behind!",
		"You love your gags more than you love me!",
	],
	"surprise": [
		"Of course Doodles can talk!",
		"Toons can talk?!!",
		"Whoa, where did you come from?",
	],
	"affection": [
		"You're the best Toon EVER!!!!!!!!!!",
		"Do you even KNOW how great you are?!?",
		"I am SO lucky to be with you!!!",
	],
}


func _mood_chat() -> void:
	if remote or gui:
		return
	var talking := _HOLIDAYS.running(29) or _HOLIDAYS.running(116) or (ToonTasks.live() != null and ToonTasks.live().silly_day())
	var mood := "neutral"
	if talking:
		mood = _LIFE.dominant(_mood, _rows)
	if not talking or mood == "neutral" or mood == "confusion":
		if _said != "":
			_said = ""
			_clear_mood_chat()
		return
	if mood == _said:
		return
	var raw: Variant = _MOOD_LINES.get(mood, [])
	if not raw is Array:
		return
	var lines := raw as Array
	if lines.is_empty():
		return
	_said = mood
	_show_mood_chat(String(lines[randi() % lines.size()]))


func _show_mood_chat(text: String) -> void:
	var label := get_node_or_null("MoodChat") as Label3D
	if label == null:
		label = Label3D.new()
		label.name = "MoodChat"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(0.0, 3.3, 0.0)
		label.pixel_size = 0.008
		label.font = _GUI.font()
		label.font_size = 48
		label.modulate = Color(0, 0, 0, 1)
		label.outline_modulate = Color(1, 1, 1, 1)
		label.outline_size = 10
		label.width = 420.0
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)
	label.text = text
	label.visible = true


func _clear_mood_chat() -> void:
	var label := get_node_or_null("MoodChat") as Label3D
	if label != null:
		label.visible = false


func ask_trick(trick_id: int) -> void:
	if remote or gui or _act_left > 0.0 or trick_id < 0 or trick_id > 6:
		return
	_try_trick(trick_id)


## The owner wants to see a trick. It comes close first, so the healing reaches them.
func show_off(trick_id: int) -> void:
	if remote or gui or _act_left > 0.0:
		return
	_caller = _owner_body
	if _owner_body != null and _away() > 6.0:
		_fetch("trick")
		_want_trick = trick_id
		return
	ask_trick(trick_id)


## How well it knows a trick, with what a lesson from the Cattlelog adds.
func knows(trick_id: int) -> float:
	return minf(float(_tricks[trick_id]) + _KENNEL.boost(trick_id), 1.0) if trick_id >= 0 and trick_id < _tricks.size() else 0.0


## A round of training. Each mark is how well one treat was timed. Gives back what it
## learned. Everybody learns something, even when every treat was late.
func practice(trick_id: int, marks: Array[int]) -> float:
	if remote or gui or trick_id < 0 or trick_id >= _tricks.size():
		return 0.0
	var before := knows(trick_id)
	var learned := 0.0
	for mark: int in marks:
		learned += LESSON[clampi(mark, 0, LESSON.size() - 1)]
	_tricks[trick_id] = minf(float(_tricks[trick_id]) + learned, 1.0)
	_mood = _LIFE.feel(_mood, {
		"boredom": -0.5, "restlessness": -0.2, "playfulness": 0.2, "loneliness": -0.4,
		"sadness": -0.1, "excitement": 0.2, "affection": 0.1,
	})
	_remember()
	return knows(trick_id) - before


func _try_trick(trick_id: int) -> void:
	var accuracy := float([1.0, 0.9, 0.8, 0.7, 0.6, 0.5, 0.4][trick_id])
	var happy := _LIFE.contented(_mood, _rows)
	var low := 0.5 if happy else 0.1
	var high := 0.97 if happy else 0.6
	var aptitude := knows(trick_id)
	var cutoff := lerpf(low, high, aptitude) * accuracy
	if _LIFE.active(_mood, _rows, "fatigue"):
		cutoff *= 0.5
	if randf() >= cutoff:
		# It did not feel like it, or did not follow. A battle shows the same sad face.
		_begin([{"clip": "sad", "seconds": 1.6}], 0)
		_said = "balk"
		_show_mood_chat("Too tired..." if _LIFE.active(_mood, _rows, "fatigue") else "Huh?")
		return
	_mood = _LIFE.nudge(_mood, {"fatigue": lerpf(0.65, 0.1, aptitude)})
	var heals: Array = [[5, 10], [6, 12], [7, 14], [8, 16], [9, 18], [10, 20], [11, 22]]
	var pair: Array = heals[trick_id]
	var amount := int(round(lerpf(float(pair[0]), float(pair[1]), aptitude)))
	_tricks[trick_id] = minf(float(_tricks[trick_id]) + _HOME_LESSON, 1.0)
	_act_trick = trick_id
	_tell_trick(trick_id, 0)
	trick_sound(trick_id)
	_begin(trick_steps(trick_id), amount)
	_remember()
	ToonTasks.live().note_play("trick")


func feed() -> void:
	if remote or gui or _act_left > 0.0:
		return
	_caller = _owner_body
	if _owner_body != null and _away() > 4.0:
		_fetch("feed")
		return
	if not _BEANS.take_beans(1, true):
		return
	_eat()


## PetMovies' FEED. The Toon holds up a jellybean, the doodle begs for it, and it is tossed.
func _eat() -> void:
	_mood = _LIFE.feel(_mood, _FED)
	_begin([
		{"clip": "toBeg", "seconds": clip_seconds("toBeg")},
		{"clip": "beg", "seconds": clip_seconds("beg")},
		{"clip": "fromBeg", "seconds": clip_seconds("fromBeg")},
		{"clip": "eat", "seconds": clip_seconds("eat")},
		{"clip": "swallow", "seconds": clip_seconds("swallow")},
	], 0)
	_after_care("feed")


func scratch() -> void:
	if remote or gui or _act_left > 0.0:
		return
	_caller = _owner_body
	if _owner_body != null and _away() > 2.4:
		_fetch("scratch")
		return
	_scratched()


func _scratched() -> void:
	(load("res://scenes/achievements/achievements.gd") as GDScript).call("note", "scratch")
	_mood = _LIFE.feel(_mood, _PETTED)
	# PetMovies' SCRATCH lasts just over eight seconds, as long as the Toon is bent down.
	var ends := clip_seconds("petIn") + clip_seconds("petOut")
	_begin([
		{"clip": "petIn", "seconds": clip_seconds("petIn")},
		{"clip": "petLoop", "seconds": maxf(8.042 - ends, 0.5)},
		{"clip": "petOut", "seconds": clip_seconds("petOut")},
	], 0)
	_after_care("scratch")


func _after_care(what: String) -> void:
	_remember()
	ToonTasks.live().note_play("doodle")
	if _caller == _owner_body:
		_with_toon(what)


## The player's own Toon acts their half of it.
func _with_toon(what: String) -> void:
	_hide_panel()
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon != null and toon.has_method("doodle_time"):
		toon.call("doodle_time", self, what)


func _away() -> float:
	var offset := _caller.global_position - global_position
	offset.y = 0.0
	return offset.length()


## Too far away to reach. The doodle comes over first, then gets its treat.
func _fetch(what: String) -> void:
	_come_to(_caller)
	_want = what


func call_over() -> void:
	if not remote and not gui and _act_left <= 0.0:
		_come_to(_owner_body)
		_with_toon("call")


## The same without the whistle, for its Toon at the dog house.
func call_over_quietly() -> void:
	if not remote and not gui and _act_left <= 0.0:
		_come_to(_owner_body)


func _come_to(body: Node3D) -> void:
	_caller = body
	_like(body)
	_set_mode("chase", body)
	_want = ""
	# Long enough to get here from the far side of the yard, or a guest's treat is lost.
	_called = maxf(6.0, _away() / 15.0 + 2.0)
	_acts.clear()
	_act_left = 0.0
	_hide_panel()


## Its Toon is busy with the garden.
func let_be() -> void:
	if _mode == "chase" and _focus == _owner_body:
		_set_mode("wander", null)


## What a Toon says from the SpeedChat menu reaches every doodle nearby. A trick
## is for the closest one.
static func hear(host: Node, body: Node3D, text: String, trick: int) -> void:
	var what := "trick" if trick >= 0 else String(_HEARD.get(text.strip_edges().to_lower(), ""))
	if what == "" or host == null:
		return
	var toon := host.get_node_or_null("PlaygroundToon")
	if what == "come" and toon != null and host.get_node_or_null("Doodle") == null and bool(toon.call("doodle_can_come")):
		# It was sent home, and comes back when it is called.
		DisplaySettings.set_doodle_along(true)
		return
	var near: Array[Node3D] = []
	for node in host.get_tree().get_nodes_in_group("doodles"):
		var pet := node as Node3D
		if pet.visible and (pet.get("_owner_body") != null or int(pet.get("peer")) > 0) and pet.global_position.distance_to(body.global_position) <= _EARSHOT:
			near.append(pet)
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(body.global_position) < b.global_position.distance_squared_to(body.global_position))
	if what == "trick":
		near = near.slice(0, 1)
	for pet in near:
		if int(pet.get("peer")) > 0:
			ToonNet.home_act(int(pet.get("peer")), "pet", {"what": what, "trick": trick})
		else:
			pet.call("listen", what, body, trick)


## Somebody visiting, or being visited, wants this doodle.
func _on_note(from: int, kind: String, state: Dictionary) -> void:
	if kind != "pet" or remote or gui:
		return
	for remotes in get_tree().get_nodes_in_group("remote_toons"):
		var body := remotes.call("actor_for", from) as Node3D
		if body != null:
			listen(String(state.get("what", "")), body, int(state.get("trick", -1)))
			return


func listen(what: String, who: Node3D, trick: int = -1) -> void:
	if _act_left > 0.0 or away or _seat != Vector3.INF:
		return
	if what in ["feed", "scratch", "call"]:
		_come_to(who)
		if what == "feed":
			# The guest has already paid the jellybean.
			_want = "eat"
		elif what == "scratch":
			_want = "scratch"
		return
	if what in ["come", "stay", "praise", "trick"]:
		_like(who)
		_mood = _LIFE.feel(_mood, _HEEDED)
	if what == "come":
		_set_mode("chase", who)
	elif what == "stay":
		_set_mode("stay", who)
	elif what == "away" and _focus == who:
		_set_mode("wander", null)
	elif what == "trick":
		ask_trick(trick)


func _begin(steps: Array, heal: int) -> void:
	_acts = steps
	_act_heal = heal
	_act_left = 0.0
	_advance_act()


func _advance_act() -> void:
	_clock = 0.0
	if _act_hop:
		global_position.y = _act_floor
	_act_hop = false
	_reverse = false
	_start_frame = 0
	if _acts.is_empty():
		if _act_heal > 0 and heals:
			_heal_near(_act_heal)
			_tell_trick(_act_trick, _act_heal)
		_act_heal = 0
		_act_trick = -1
		_digging = false
		_clip = "neutral"
		return
	var step: Dictionary = _acts.pop_front()
	_clip = String(step.get("clip", "neutral"))
	_act_left = float(step.get("seconds", 1.0))
	_reverse = bool(step.get("reverse", false))
	_start_frame = int(step.get("start", 0))
	_act_hop = bool(step.get("hop", false))
	_act_floor = global_position.y
	_shown.clear()
	if step.has("find"):
		_dig_up()


## The clips of a trick, each as long as its own frames last. A battle uses the same ones.
static func trick_steps(trick_id: int) -> Array:
	match trick_id:
		0:
			return [{"clip": "jump", "seconds": 2.0, "hop": true}]
		1:
			return [
				{"clip": "toBeg", "seconds": 26.0 / 24.0},
				{"clip": "beg", "seconds": 28.0 / 12.0},
				{"clip": "fromBeg", "seconds": 42.0 / 24.0},
			]
		2:
			return [{"clip": "playDead", "seconds": 168.0 / 12.0}, {"clip": "fromPlayDead", "seconds": 30.0 / 24.0}]
		3:
			return [{"clip": "rollover", "seconds": 48.0 / 12.0}, {"clip": "rollover", "seconds": 48.0 / 12.0, "reverse": true}]
		4:
			return [{"clip": "backflip", "seconds": 59.0 / 12.0}]
		5:
			return [{"clip": "dance", "seconds": 89.0 / 12.0}]
	return [{"clip": "speak", "seconds": 18.0 / 24.0, "start": 10}]


## How far off the ground a jump is.
static func hop_height(elapsed: float) -> float:
	return sin((elapsed - 0.36) * PI) * 2.0 if elapsed >= 0.36 and elapsed <= 1.36 else 0.0


func trick_sound(trick_id: int) -> void:
	if trick_id < 0 or trick_id >= _TRICK_SOUNDS.size() or not is_inside_tree():
		return
	var stream := ToonAudio.stream("res://assets/pets/sfx/%s.ogg" % _TRICK_SOUNDS[trick_id])
	if stream == null:
		return
	var player := ToonAudio.effect_3d()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## Tells the other Toons here that a trick began, or how much it healed at the end.
func _tell_trick(trick_id: int, heal: int) -> void:
	trick_told = [int(trick_told[0]) + 1, trick_id, heal]


## Heals its own Toon. Other players' games heal theirs when they are told of the trick.
func _heal_near(amount: int) -> void:
	var host := get_parent()
	if host == null or amount <= 0 or not heals or not is_instance_valid(_owner_body):
		return
	if global_position.distance_to(_owner_body.global_position) > 15.0:
		return
	var toon := host.get_node_or_null("PlaygroundToon")
	if toon != null and toon.has_method("heal"):
		toon.call("heal", amount)


func _unhandled_input(event: InputEvent) -> void:
	if gui or (remote and peer <= 0) or not visible or _seat != Vector3.INF or not (event is InputEventMouseButton):
		return
	var click := event as InputEventMouseButton
	if not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if not _clicked(click.position):
		_hide_panel()
		return
	_toggle_panel()
	get_viewport().set_input_as_handled()


## nametags.gd took over the name.
func carry_tag() -> void:
	tagged = true
	var tag := get_node_or_null("Name") as Label3D
	if tag != null:
		tag.visible = false


## Its name was clicked, over its head or at the edge of the screen.
func name_clicked() -> void:
	if not gui and not (remote and peer <= 0) and visible and _seat == Vector3.INF:
		_toggle_panel()


func _clicked(screen: Vector2) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	var offset := global_position + Vector3(0.0, 0.8, 0.0) - origin
	var along := offset.dot(direction)
	if along < 0.0:
		return false
	var closest := origin + direction * along
	return closest.distance_to(global_position + Vector3(0.0, 0.8, 0.0)) < 1.35 * maxf(global_basis.get_scale().y, 0.1)


func _toggle_panel() -> void:
	if _panel != null and is_instance_valid(_panel):
		_hide_panel()
		return
	_panel = CanvasLayer.new()
	_panel.layer = 30
	add_child(_panel)
	var card := _CARD.new() as Control
	card.name = "DoodleCard"
	card.set("pet", self)
	_panel.add_child(card)
	if remote:
		card.connect("asked", _ask_owner)
	else:
		card.connect("asked", _own_ask)


func _own_ask(what: String) -> void:
	match what:
		"feed":
			feed()
		"scratch":
			scratch()
		"call":
			call_over()
		"tricks":
			_open_tricks()
		"home":
			DisplaySettings.set_doodle_along(false)
			get_parent().get_node("PlaygroundToon").call("show_notice", "%s is going home. Say \"%s\" in SpeedChat to call it back." % [pet_title(), come_word()])
		_:
			_hide_panel()


func busy() -> bool:
	return _act_left > 0.0 or _called > 0.0 or (remote and _BUSY_CLIPS.has(_clip))


## What to say to call it back.
func come_word() -> String:
	var dna: Array = _KENNEL.current().get("dna", [])
	return "Here boy!" if dna.size() > 8 and int(dna[8]) == 1 else "Here girl!"


func pet_title() -> String:
	var tag := get_node_or_null("Name") as Label3D
	return tag.text if tag != null else ""


func looks() -> Array:
	return _dna


## New clothes go on right away, and the picture of it everywhere else follows.
func change_clothes(wear: Array) -> void:
	_dna = _dna.slice(0, 9) + wear
	_apply_dna()
	_dress()
	_shown.clear()
	_pose()


## Training and asking for a trick. The Toon stands still and holds the screen.
func _open_tricks() -> void:
	_hide_panel()
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon != null and toon.has_method("train_doodle"):
		_come_to(_owner_body)
		toon.call("train_doodle", self)


## Somebody else's doodle lives in their game, so that is where it is asked.
func _ask_owner(what: String) -> void:
	_hide_panel()
	if what == "close" or not _clip in ["neutral", "happy", "sad", "walk", "walkHappy", "sadwalk", "run", "swim"]:
		return
	if what == "feed" and not _BEANS.take_beans(1, true):
		return
	ToonNet.home_act(peer, "pet", {"what": what})
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon != null and toon.has_method("doodle_time"):
		toon.call("doodle_time", self, what)


func _hide_panel() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null


func _exit_tree() -> void:
	if is_instance_valid(_hole):
		_hole.call("finish")
	_remember()
