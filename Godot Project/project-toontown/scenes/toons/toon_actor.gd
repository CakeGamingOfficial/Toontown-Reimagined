class_name ToonActor
extends Node3D

signal shticker_opened
## A cheesy effect made this Toon taller or shorter. The camera follows it.
signal effect_grew

## Legs, torso, and head posed in neutral and assembled the way
## Toon.parentToonParts does: torso on joint_hips, head on def_head.
## Toon.setLODs keeps three copies. 1000 shows inside 20 feet, 500 until 80,
## and 250 until 280. Farther than that, the body is not drawn.
## The parts are still Z-up, so this node stands them up.

const _PACKED := preload("res://scenes/boot/packed_file.gd")
const _PARTS := "res://assets/toons/parts/"
const _HEADS := "res://assets/toons/heads/"
const _ANIMS := "res://assets/toons/anims/"
const _SHIRT := [
	preload("res://assets/toons/clothes/desat_shirt_1.png"),
	preload("res://assets/toons/clothes/desat_shirt_2.png"),
	preload("res://assets/toons/clothes/desat_shirt_3.png"),
]
const _SLEEVE := [
	preload("res://assets/toons/clothes/desat_sleeve_1.png"),
	preload("res://assets/toons/clothes/desat_sleeve_2.png"),
	preload("res://assets/toons/clothes/desat_sleeve_3.png"),
]
const _SHORTS := [
	preload("res://assets/toons/clothes/desat_shorts_1.png"),
	preload("res://assets/toons/clothes/desat_shorts_2.png"),
	preload("res://assets/toons/clothes/desat_shorts_4.png"),
]
const _SKIRT := preload("res://assets/toons/clothes/desat_skirt_1.png")
const _BODY_SHADER := preload("res://scenes/toons/toon_body.gdshader")
const _PUPIL_PULL := 0.06
const _FACE_SHADER := preload("res://scenes/toons/toon_face.gdshader")
const _BODY_GHOST := preload("res://scenes/toons/toon_body_ghost.gdshader")
const _FACE_GHOST := preload("res://scenes/toons/toon_face_ghost.gdshader")
const _BODY_VIRTUAL := preload("res://scenes/toons/toon_body_virtual.gdshader")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _LOAD_AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _CHEESY_LOOK := preload("res://scenes/toons/cheesy_look.gd")
const _SHOE_RIG := preload("res://scenes/toons/shoe_rig.gd")
const _BOARD_ITEMS := preload("res://scenes/catalog/board_items.gd")
## Layer 20. The player's camera still sees it. A remote camera, once
## multiplayer adds one, leaves this bit out of its cull mask.
const LOCAL_GHOST_LAYER := 1 << 19
const _GHOST_ALPHA := 0.4

## World NPCs fall onto collision the way the player does. The player's own
## toon stays off, because his CharacterBody already carries him.
var follows_ground := false
## True while ~ghost is on. Other clients hide this toon. The local one fades.
var ghost_mode := false
## putOnSuit hides the toon geom. The walk pose must not turn that body back on.
var disguised := false
## The last setSpeed the disguise reads. Position jitter must not change the clip.
var gait_speed := 0.0
var gait_turning := false
## LocalToon.soundWalk and soundRun. Only the toon you are playing hears them.
var footsteps := false
## The feet keep pace with forward_speed. Only a toon whose speed is its real
## ground speed sets this. Movies pass a round number just to pick the clip.
var paced := false
var _step_mode := ""
var _walk_steps: AudioStreamPlayer
var _run_steps: AudioStreamPlayer
var _ghost_local := false
## The cheesy effect. Null until this Toon gets its first one, and it outlasts a new body.
var _cheesy: _CHEESY_LOOK
var _saved_layers: Dictionary = {}
## Make a Toon only plays neutral. The run, jump, and gag clips are large, and
## reading them again on every option change freezes that idle.
var load_extra_clips := true
## A 60Hz tick moves the 24fps clip by 0.4 of a frame. Five cached poses land
## on those ticks, so the cycle does not pop and the mesh is not rebuilt to draw.
const _POSE_STEPS := 5
## Every clip change eases over this long. The clips are baked corner by corner,
## so without it the body jumps straight from one pose to the next.
const _FADE_SECONDS := 0.14
## toon_body.gdshader reads the old pose this many corners to a row.
const _FADE_ROW := 64
## An ordinary jump plays the whole landing, down and back up, this much faster
## than a hard one.
const _SOFT_LAND_RATE := 1.2
## Where the standing landing has its feet on the floor. A running jump that
## stops dead comes in here, past the part where the arms are still in the air.
const _LAND_TOUCHDOWN := 5.0
## runland is ours, from tools/export_run_landing.py. Its last frame is this
## frame of the run loop, so the run carries on from there.
const _RUN_LAND_EXIT := 8.0
## Letting go this early in it still crouches. Later the toon is back upright.
const _RUN_LAND_STOP := 8.0
## Running out of a landing is allowed once it has shown this long.
const _LAND_SHOWN := 0.12
var _ground := Grounded.new()

var _style: ToonStyle
var _walk_clips: Array = []
var _walk_joints: Array = []
var _walk_loaded := false
var _walk_missing := false
var _idle_clips: Array = []
var _idle_joints: Array = []
var _idle_loaded := false
var _idle_missing := false
var _posing := false
var _pose_lock := false
var _locked_clip := ""
var _shown_pose := 0.0
# The clip on screen, where its corners are, and what is still fading out of it.
var _rests := {}
var _drawn_clip := ""
var _drawn_frame := -1
var _drawn := {}
var _fade_left := 0.0
var _fade_parts: Array = []
var _fade_joints: Array = []
var _head_settling := false
var _sad := false
var _clip := ""
var _jump_kind := ""
var _land_kind := ""
var _land_left := 0.0
var _land_shown := 0.0
var _land_rate := 1.0
var _cycle_time := {"walk": 0.0, "run": 0.0, "jump": 0.0, "rjump": 0.0, "land": 0.0, "rland": 0.0}
var _extra := {}
var _accessory_ids := {}
var _shoe_mesh := ""
## What the feet show right now: "feet", or one of the three kinds of shoes.
var _shoe_shown := ""
## The standing shoes of the far bodies, which came without any. Shared by every Toon.
static var _far_shoes: Dictionary[String, ArrayMesh] = {}
static var _accessory_book: Dictionary = {}
var _idle_time := 0.0
var _frame_count := 0
var _idle_frames := 0
var _look: Node3D
var _pupils: Array = []
var _eyes: Array = []
var _lashes: Array[MeshInstance3D] = []
var _eyes_closed: Texture2D
var _eyes_shut := false
var _blink_left := 0.0
var _blink_started_msec := 0
var _blink_wait := 1.0
var _look_wait := 2.0
var _look_enabled := true
var _gesture := ""
var _gesture_rate := 1.0
var _gesture_loop := true
var _emote := -1
var _emote_left := 0.0
var _stun_flash := 0.0
var _squash_age := -1.0
var _squash_size := Vector3.ONE
var _stun_faded := false
var _emote_hold := false
var _emote_phase := 0
var _emote_sound := ""
var _emote_sound_wait := 0.0
var _idle_rate := 1.0
var _dozing := false
const _ZZZ := ". . . ZZZ . . ."
var _blink_hold := false
var _head_emote := ""
var _head_clock := 0.0
var _emote_voice: AudioStreamPlayer3D
## Place.enterStickerBook plays openBook, then readBook, then closeBook.
const _BOOK_MODEL := "res://assets/props/shticker_book.glb"
## How long the X side of a cover is once the original book is all the way out.
const _BOOK_FULL := 0.3625
const _BOOK_CLIP := "res://assets/toons/anims/shticker_book.book"
const _EMOTE_AUDIO := "res://assets/audio/emotes/"
const _YES_NOD := [0.1, -30.0, 0.15, 20.0, 0.15, -20.0, 0.15, 20.0, 0.15, -20.0, 0.15, 20.0, 0.1, 0.0]
const _NO_SHAKE := [0.1, 40.0, 0.15, -40.0, 0.15, 40.0, 0.15, -40.0, 0.15, 20.0, 0.15, -20.0, 0.1, 0.0]
var _book_phase := ""
## The body that is showing, to tell shorts from a skirt.
var _built_torso := ""
var _book_clock := 0.0
var _book_hold := 0.0
var _book_frame := 0.0
var _book_prop: Node3D
## What a watched player last said their page was at, and what is being shown.
var _book_told := 0.0
var _book_shown := 0.0
var _book_back := false
var _book_joints: Array = []
var _parcel: MeshInstance3D
var _swimming := false
var _swim_nose := 0.0
var _swim_height := 0.0
var _swim_tick := 0
var _swim_depth := 0.0
var _mood := "normal"
var _mood_open: Texture2D
var _mood_closed: Texture2D
var _looking := false
var _look_time := 0.0
var _heading := 0.0
var _pitch := 0.0
var _heading_from := 0.0
var _pitch_from := 0.0
var _heading_to := 0.0
var _pitch_to := 0.0
var _left_target := Vector3.ZERO
var _right_target := Vector3.ZERO
var _locomotion_msec := -10000
var _head_idle_clips: Array = []
var _head_idle_frames := 0
var _head_idle_time := 0.0
var _head_idle_missing := false
var _head_idle_started := false
## Toon.setLODs defaults: lod1-in 20, lod2-in 80, lod3-in 280.
const _LOD_500 := 20.0
const _LOD_250 := 80.0
const _LOD_OUT := 280.0
## Measured in this node's local space, the same space as the scaled geom
## the original LODNode sits under.
var _shown := 1000
var _lod_roots := {}
## Far models that are built but do not move yet.
var _half_lods := {}
const _FAR_CLIPS: Array[String] = ["walk", "idle", "run", "sad-neutral", "sad-walk", "jump", "rjump", "land", "rland", "runland"]
## Far models that have been read, shared by every Toon.
static var _far_parts: Dictionary = {}
## Clips being read on another thread, as path to [task, where it puts it].
static var _clip_jobs: Dictionary = {}
## The same for every movement of one body part: its task and what the task found. True once they are in _clip_cache.
static var _part_jobs: Dictionary[String, Variant] = {}
var _far_clips := {}
var _looks: Array[Node3D] = []
const _LEFT_A := Vector3(0.06, 0.0, 0.14)
const _LEFT_B := Vector3(-0.13, 0.0, 0.1)
const _LEFT_C := Vector3(-0.05, 0.0, 0.0)
const _LEFT_D := Vector3(0.06, 0.0, 0.0)
const _LEFT_AD := Vector3(0.06, 0.0, 0.0)
const _LEFT_BC := Vector3(-0.05, 0.0, 0.0)
const _RIGHT_A := Vector3(0.13, 0.0, 0.1)
const _RIGHT_B := Vector3(-0.06, 0.0, 0.14)
const _RIGHT_C := Vector3(-0.06, 0.0, 0.0)
const _RIGHT_D := Vector3(0.05, 0.0, 0.0)
const _RIGHT_AD := Vector3(0.05, 0.0, 0.0)
const _RIGHT_BC := Vector3(-0.06, 0.0, 0.0)


## The name to show for a Toon. A node name cannot hold a period, a colon, a slash,
## a quote or an at sign, so "Dr. Floss" would read "Dr_ Floss" from there.
static func name_of(node: Node) -> String:
	if node == null:
		return "Toon"
	if node.has_meta("called"):
		return String(node.get_meta("called"))
	var actor := node as ToonActor
	if actor != null and actor._style != null and not (actor._style.first_name + actor._style.last_name).strip_edges().is_empty():
		return actor._style.display_name()
	return String(node.name)


func show_style(style: ToonStyle) -> void:
	_style = style
	_built_torso = style.torso if style != null else ""
	_walk_clips.clear()
	_walk_joints.clear()
	_walk_loaded = false
	_walk_missing = false
	_idle_clips.clear()
	_idle_joints.clear()
	_idle_loaded = false
	_idle_missing = false
	_posing = false
	_pose_lock = false
	_locked_clip = ""
	_clip = ""
	_rests.clear()
	_drawn_clip = ""
	_drawn = {}
	_fade_left = 0.0
	_fade_parts.clear()
	_fade_joints.clear()
	_head_settling = false
	_jump_kind = ""
	_land_kind = ""
	_land_left = 0.0
	_cycle_time = {"walk": 0.0, "run": 0.0, "jump": 0.0, "rjump": 0.0, "land": 0.0, "rland": 0.0}
	_extra = {}
	_gesture = ""
	_emote = -1
	_emote_left = 0.0
	_emote_hold = false
	_emote_phase = 0
	_emote_sound = ""
	_emote_sound_wait = 0.0
	_idle_rate = 1.0
	_blink_hold = false
	_head_emote = ""
	_head_clock = 0.0
	_book_phase = ""
	_book_prop = null
	_book_joints.clear()
	_swimming = false
	_mood = "normal"
	_mood_open = null
	_mood_closed = null
	_look_enabled = true
	_idle_time = 0.0
	_frame_count = 0
	_idle_frames = 0
	_look = null
	_looks.clear()
	_shown = 1000
	_lod_roots.clear()
	_half_lods.clear()
	_far_clips.clear()
	_pupils.clear()
	_eyes.clear()
	_lashes.clear()
	_eyes_shut = false
	_blink_left = 0.0
	_looking = false
	_look_time = 0.0
	_heading = 0.0
	_pitch = 0.0
	_left_target = Vector3.ZERO
	_right_target = Vector3.ZERO
	_head_idle_clips.clear()
	_head_idle_frames = 0
	_head_idle_time = 0.0
	_head_idle_missing = false
	_head_idle_started = false
	for child in get_children():
		child.free()
	if style == null:
		return
	# Panda is Z-up. This basis makes a local (x, y, z) into Godot (x, z, -y),
	# then turns the toon around to face the Make a Toon camera.
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, PI)
	transform.basis = upright.scaled(Vector3.ONE * style.body_scale())
	var body := _build_lod(1000)
	if body == null:
		return
	add_child(body)
	_lod_roots[1000] = body
	_paint(body, style)
	_unify_forehead(body)
	_prepare_face()
	_add_shadow(body)
	_dress_all()


## One LOD, parented the same way as the 1000 body. Missing parts mean this
## distance keeps the 1000 model.
func _build_lod(lod: int) -> Node3D:
	var leg_file := "legs_%s" % _style.legs
	var torso_file := "torso_%s" % _style.torso
	var head_file := _style.head
	if lod != 1000:
		leg_file = "%s_%d" % [leg_file, lod]
		torso_file = "%s_%d" % [torso_file, lod]
		head_file = "%s_%d" % [head_file, lod]
	var legs := _instance(_PARTS + leg_file + ".glb")
	if legs == null:
		return null
	var hips := _find(legs, "joint_hips")
	var torso := _instance(_PARTS + torso_file + ".glb")
	var neck: Node3D = _find(torso, "def_head") if torso else null
	var head := _instance(_HEADS + head_file + ".glb")
	if hips == null or torso == null or neck == null or head == null:
		legs.free()
		if torso:
			torso.free()
		if head:
			head.free()
		return null
	var root := Node3D.new()
	root.name = str(lod)
	root.add_child(legs)
	hips.add_child(torso)
	var look := Node3D.new()
	look.name = "head_look"
	neck.add_child(look)
	look.add_child(head)
	if _look == null:
		_look = look
	elif _look:
		look.basis = _look.basis
	_looks.append(look)
	return root


func _wanted_lod() -> int:
	# Make a Toon and the portrait force the 1000 model, the way useLOD(1000) does.
	if not load_extra_clips or not is_inside_tree():
		return 1000
	var viewport := get_viewport()
	if viewport == null:
		return 1000
	var camera := viewport.get_camera_3d()
	if camera == null:
		return 1000
	var dist := (global_transform.affine_inverse() * camera.global_position).length()
	if dist >= _LOD_OUT:
		return 0
	if dist >= _LOD_250:
		return 250
	if dist >= _LOD_500:
		return 500
	return 1000


## The models of a Toon's body up close, for whoever wants to read them ahead of time.
static func near_files(style: ToonStyle) -> PackedStringArray:
	return PackedStringArray([
		"%slegs_%s.glb" % [_PARTS, style.legs],
		"%storso_%s.glb" % [_PARTS, style.torso],
		"%s%s.glb" % [_HEADS, style.head],
	])


## The model files of one distance, or none if this Toon has no such model.
func _far_files(lod: int) -> Array[String]:
	var files: Array[String] = [
		"%slegs_%s_%d.glb" % [_PARTS, _style.legs, lod],
		"%storso_%s_%d.glb" % [_PARTS, _style.torso, lod],
		"%s%s_%d.glb" % [_HEADS, _style.head, lod],
	]
	for path in files:
		if not _far_parts.has(path) and not ResourceLoader.exists(path):
			return []
	return files


## Reads everything a far model needs on another thread. Doing it all at once
## froze the game when the camera pulled back. True once it is here.
func _far_ready(lod: int) -> bool:
	var ready := true
	for path in _far_files(lod):
		if not _far_parts.has(path):
			_far_parts[path] = null
			ResourceLoader.load_threaded_request(path)
			ready = false
		elif _far_parts[path] == null:
			var state := ResourceLoader.load_threaded_get_status(path)
			if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				ready = false
			elif state == ResourceLoader.THREAD_LOAD_LOADED:
				_far_parts[path] = ResourceLoader.load_threaded_get(path)
	var clips: Array[String] = []
	for suffix in _FAR_CLIPS:
		clips.append("%slegs_%s_%d.%s" % [_ANIMS, _style.legs, lod, suffix])
		clips.append("%storso_%s_%d.%s" % [_ANIMS, _style.torso, lod, suffix])
		clips.append("%s%s_%d.%s" % [_ANIMS, _style.head, lod, suffix])
	for path in clips:
		if _clip_cache.has(path):
			continue
		if not _clip_jobs.has(path):
			var found: Array = [null]
			_clip_jobs[path] = [WorkerThreadPool.add_task(_read_quietly.bind(path, found)), found]
			ready = false
			continue
		var job: Array = _clip_jobs[path]
		if not WorkerThreadPool.is_task_completed(int(job[0])):
			ready = false
			continue
		WorkerThreadPool.wait_for_task_completion(int(job[0]))
		_clip_cache[path] = (job[1] as Array)[0]
		_clip_jobs.erase(path)
	return ready


static func _read_quietly(path: String, found: Array) -> void:
	found[0] = _parse_walk(path)


## Reads every movement of a Toon who is about to appear, on other threads. Reading them when the Toon
## shows up stops the game for a fifth of a second. Call this each frame until it says true.
static func read_moves(style: ToonStyle) -> bool:
	var ready := true
	for part: String in ["legs_%s" % style.legs, "torso_%s" % style.torso, style.head]:
		var job: Variant = _part_jobs.get(part)
		if job is bool:
			continue
		if job == null:
			var paths: Array[String] = []
			for suffix: String in ["walk", "idle"] + _MOVES:
				var path := "%s%s.%s" % [_ANIMS, part, suffix]
				if not _clip_cache.has(path):
					paths.append(path)
			var found := {}
			_part_jobs[part] = [WorkerThreadPool.add_task(_read_part.bind(paths, found)), found]
			ready = false
		elif not WorkerThreadPool.is_task_completed(int(job[0])):
			ready = false
		else:
			WorkerThreadPool.wait_for_task_completion(int(job[0]))
			# A Toon already on screen may be using the ones that were read since.
			_clip_cache.merge(job[1])
			_part_jobs[part] = true
	return ready


static func _read_part(paths: Array[String], found: Dictionary) -> void:
	for path: String in paths:
		found[path] = _parse_walk(path)


## The near model stays up until the far one is ready. That is a few frames.
func _ensure_lod(lod: int) -> bool:
	if _lod_roots.has(lod):
		return _lod_roots[lod] is Node3D
	if not is_inside_tree():
		return false
	var body := _half_lods.get(lod) as Node3D
	if body == null:
		if not _far_ready(lod):
			return false
		body = _build_lod(lod)
		if body == null:
			_lod_roots[lod] = null
			return false
		add_child(body)
		body.visible = false
		_paint(body, _style)
		# The rest of it waits for the next frame.
		_half_lods[lod] = body
		return false
	_half_lods.erase(lod)
	_unify_forehead(body)
	_collect_face(body)
	_add_shadow(body)
	_dress_body(body)
	for suffix in _FAR_CLIPS:
		var clips: Array = []
		var joints: Array = []
		var frames := _load_clip(suffix, clips, joints, body, lod)
		_far_clips["%d:%s" % [lod, suffix]] = {"clips": clips, "joints": joints, "frames": frames}
	if _style.species() == "d":
		var ear_clips: Array = []
		var ear_frames := _ingest(_read_walk(_ANIMS + "%s_%d.idle" % [_style.head, lod]), ear_clips, [], body)
		_far_clips["%d:head-idle" % lod] = {"clips": ear_clips, "joints": [], "frames": ear_frames}
	if _ghost_local:
		_ghost_visuals(body, true)
	_lod_roots[lod] = body
	if _cheesy != null:
		_cheesy.again()
	return true


func wear_disguise() -> void:
	disguised = true
	# putOnSuit parents the head on joint_head. Look pitch would stare at the floor.
	_look_enabled = false
	_looking = false
	_pitch = 0.0
	_show_body(_wanted_lod())


func refresh_disguise() -> void:
	if not disguised:
		return
	_show_body(_wanted_lod())


func drop_disguise() -> void:
	disguised = false
	_shown = -1
	_look_enabled = true
	_show_body(_wanted_lod())


func _show_body(lod: int) -> void:
	if disguised:
		for key in _lod_roots.keys():
			var hidden := _lod_roots[key] as Node3D
			if hidden:
				hidden.visible = false
		return
	if lod == _shown:
		return
	_shown = lod
	for key in _lod_roots.keys():
		var node := _lod_roots[key] as Node3D
		if node:
			node.visible = int(key) == lod


## The clip that should be drawn right now. An empty result means the body is
## past 280 feet and nothing is posed.
func _pose_target(suffix: String, clips: Array, joints: Array) -> Dictionary:
	var want := _wanted_lod()
	if want == 0:
		_show_body(0)
		return {}
	if want != 1000 and _ensure_lod(want):
		var bank: Dictionary = _far_clips.get("%d:%s" % [want, suffix], {})
		var far_clips: Array = bank.get("clips", [])
		if int(bank.get("frames", 0)) > 0 and not far_clips.is_empty():
			_show_body(want)
			return bank
	_show_body(1000)
	return {"clips": clips, "joints": joints}


## How long its legs are: s, m or l.
func leg_kind() -> String:
	return _style.legs if _style != null else "m"


func species() -> String:
	if _style == null:
		return ""
	return _style.species()


func head_color() -> Color:
	if _style == null:
		return Color.WHITE
	return _style.painted_color("head")


## DeliverItemQuest puts the package in the right hand until it is handed over.
func hold_parcel(carry: bool) -> void:
	if not carry:
		if _parcel != null and is_instance_valid(_parcel):
			_parcel.visible = false
		return
	if _parcel != null and is_instance_valid(_parcel) and _parcel.visible and _parcel.get_parent() != null:
		return
	var hand := find_child("def_joint_right_hold", true, false) as Node3D
	if hand == null:
		return
	if _parcel == null or not is_instance_valid(_parcel):
		var mesh := MeshInstance3D.new()
		mesh.name = "Parcel"
		var box := BoxMesh.new()
		box.size = Vector3(0.42, 0.32, 0.36)
		mesh.mesh = box
		var mat := StandardMaterial3D.new()
		var picture := load("res://assets/gui/tutorial/book/package.png") as Texture2D
		if picture != null:
			mat.albedo_texture = picture
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = mat
		_parcel = mesh
	if _parcel.get_parent() != hand:
		hand.add_child(_parcel)
	_parcel.position = Vector3(0.0, 0.12, 0.08)
	_parcel.visible = true


func carrying_parcel() -> bool:
	return _parcel != null and is_instance_valid(_parcel) and _parcel.visible


## LocalAvatar.getClampedAvatarHeight. Toons shorter than 3 share that camera.
func clamped_height() -> float:
	if _style == null:
		return 3.0
	return maxf(_style.avatar_height() * effect_height(), 3.0)


# ---- Cheesy effects ----

## Puts on one of the effects in cheesy.gd, or takes it off with 0. The same one again costs
## nothing, so this can be called with every packet about a Toon.
func set_effect(id: int, animate := false) -> void:
	if _cheesy == null:
		if id == 0:
			return
		_cheesy = _CHEESY_LOOK.new(self)
	_cheesy.change(id, animate)


## A puff of dust around the Toon, like the one a pumpkin head comes in.
func puff() -> void:
	if _cheesy == null:
		_cheesy = _CHEESY_LOOK.new(self)
	_cheesy._puff(true)


func effect() -> int:
	return _cheesy.id if _cheesy != null else 0


## How many times its own height a Big or Small Toon is.
func effect_height() -> float:
	return _cheesy.height() if _cheesy != null else 1.0


func effect_over_head() -> float:
	return _cheesy.over_head() if _cheesy != null else 0.0


## How big and how flat the body stands right now. An effect can change while a gag has the
## body bent, so the gag asks for this instead of keeping what it was.
func effect_body() -> Basis:
	return _cheesy.body_basis() if _cheesy != null else Basis.IDENTITY


## Where a name goes, from where it would go over a plain Toon.
func effect_lift(lift: float) -> float:
	return lift * _cheesy.height() + _cheesy.top_rise() if _cheesy != null else lift


## The other way: what a neck that high would be on a plain Toon.
func effect_unlift(neck: float) -> float:
	return (neck - _cheesy.neck_rise()) / _cheesy.height() if _cheesy != null else neck


## A battle that stretched the head or painted the Toon puts things back the way they were
## when it began. The effect may have changed since.
func wear_effect_again() -> void:
	if _cheesy != null:
		_cheesy.again()


## LocalAvatar.handlePlayerAnim, for a flat Toon that is turning. Above 0 is to the left.
func lean_flat(turn: float, speed: float) -> void:
	if _cheesy != null:
		_cheesy.lean(turn, speed)


## The body of every distance that has been built.
func lod_bodies() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for body: Variant in _lod_roots.values() + _half_lods.values():
		if is_instance_valid(body):
			found.append(body as Node3D)
	return found


## The head models. In a Cog suit they are not under this Toon.
func head_roots() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for look: Variant in _looks:
		if is_instance_valid(look) and (look as Node3D).get_child_count() > 0:
			found.append((look as Node3D).get_child(0) as Node3D)
	return found


func painted_meshes() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for part in lod_bodies() + head_roots().filter(func(head: Node3D) -> bool: return not is_ancestor_of(head)):
		for mesh in part.find_children("*", "MeshInstance3D", true, false):
			found.append(mesh as MeshInstance3D)
	return found


func part_of(mesh: MeshInstance3D) -> String:
	return _part_name(mesh)


func long_headed() -> bool:
	return _style != null and _style.head.length() > 1 and _style.head[1] == "l"


func leg_height() -> float:
	return float(ToonStyle._LEG_HEIGHT.get(_style.legs, 2.0)) * global_basis.get_scale().y if _style != null else 0.0


func ghosting_locally() -> bool:
	return _ghost_local


func ghost_too(prop: Node) -> void:
	_ghost_visuals(prop, true)


func paint_like_toon(prop: Node) -> void:
	_retint_accessory(prop, null)


## A new head, torso, or legs. The idle clock keeps going, so the toon does not
## snap back to the first frame of neutral while the new parts come in.
func swap_style(style: ToonStyle) -> void:
	var clock := _idle_time
	var playing := _clip == "idle" and _idle_frames > 0
	show_style(style)
	if playing:
		_clip = "idle"
		_idle_time = clock
	set_locomotion(0.0, false, false, 0.0)


## Standing still loops neutral. Moving forward loops run. Backing up loops the
## walk cycle backward. Turning in place keeps that walk playing forward.
## A jump from a stand loops jump-idle. A jump while running loops running-jump-idle.
## Landing faster than 30 plays jump-land, or running-jump-land after the running hop.
## Clips load the first time this toon is asked to animate, so Pick a Toon never
## has to instance a blend-shape mesh.
const _WALK_SPEED := 0.5
## Toon.setSpeed: forward at RunCutOff plays the run loop. Walking, backing
## up, and turning in place play the walk loop.
const _RUN_CUTOFF := 8.0
## The normal forward speed, which the run clip was made for.
const _RUN_SPEED := 20.0
const _WALK_PACE := 10.0
const _WALK_STEPS := "res://assets/audio/sfx/AV_footstep_walkloop.mp3"
const _RUN_STEPS := "res://assets/audio/sfx/AV_footstep_runloop.mp3"


## DistributedBank walks the last few steps with the walk cycle, not the run.
func play_walk(delta: float) -> void:
	if _style == null:
		return
	_locomotion_msec = Time.get_ticks_msec()
	_ensure_clips()
	_play_cycle("walk", _walk_clips, _walk_joints, _frame_count, 1.0, delta)


## DistributedBattle.__faceOff loops run while the toon moves onto the battle cell.
func play_run(delta: float) -> void:
	if _style == null:
		return
	_locomotion_msec = Time.get_ticks_msec()
	_ensure_clips()
	if _play_bank("run", 1.0, delta):
		return
	_play_cycle("walk", _walk_clips, _walk_joints, _frame_count, 1.0, delta)


func set_sad(sad: bool) -> void:
	_sad = sad
	set_expression("sad" if sad else "normal")


func is_sad() -> bool:
	return _sad


func set_locomotion(forward_speed: float, turning: bool, jumping: bool, delta: float) -> void:
	if _style == null:
		return
	gait_speed = forward_speed
	gait_turning = turning
	# The face tick plays dog ears on its own unless locomotion just posed them.
	_locomotion_msec = Time.get_ticks_msec()
	# The suit plays walk. Posing the hidden toon rewrites the head on that suit.
	if disguised:
		_footsteps(forward_speed, turning)
		return
	if _pose_lock:
		return
	_ensure_clips()
	# The shticker book owns the pose until the close clip finishes.
	# The clip itself advances in _process, so a cutscene that skips
	# locomotion still lets the book open.
	if _book_phase != "":
		_look_enabled = false
		_footsteps(0.0, false)
		return
	# enterSwim loops swim and pitches the geom. Walking and jumping stay off
	# until the toon is back above the water.
	if _swimming:
		_look_enabled = false
		if _gesture != "swim":
			play_gesture("swim", 1.0, true)
		# Treading water is a lazy kick. Swimming off is a quick one.
		_play_bank("swim", lerpf(0.65, 1.35, clampf(absf(forward_speed) / 20.0, 0.0, 1.0)), delta, true)
		_footsteps(0.0, false)
		return
	if _head_emote == "yes" or _head_emote == "no":
		if absf(forward_speed) > _WALK_SPEED or turning:
			_clear_emote()
	_tick_emote(delta)
	if _sad and _emote < 0:
		set_expression("sad")
	if _sad and _gesture == "":
		_footsteps(forward_speed, turning)
		var moving := absf(forward_speed) > _WALK_SPEED or turning
		if moving and _play_bank("sad-walk", 1.2 if forward_speed >= 0.0 else -1.0, delta):
			return
		if not moving and _play_bank("sad-neutral", 1.0, delta):
			return
		jumping = false
	elif _sad:
		_footsteps(0.0, false)
	_look_enabled = _gesture == "" and _head_emote == ""
	if _gesture != "":
		_play_bank(_gesture, _gesture_rate, delta, _gesture_loop)
		_footsteps(0.0, false)
		return
	_footsteps(forward_speed, turning)
	if not jumping and _run_out_of_landing(forward_speed, delta):
		return
	if jumping:
		_land_left = 0.0
		if _jump_kind == "":
			# Standing still uses the standing hop. Moving forward uses the running hop.
			var running := forward_speed > _WALK_SPEED or _clip == "run"
			_jump_kind = "rjump" if running else "jump"
		if _play_bank(_jump_kind, 1.0, delta):
			return
	elif _land_left > 0.0:
		if _land_kind == "rland" and absf(forward_speed) <= _WALK_SPEED:
			_land_on_the_spot()
		_land_left = maxf(_land_left - delta, 0.0)
		_land_shown += delta
		# Feet that are already running do not skate along in the landing crouch.
		if _land_shown >= _LAND_SHOWN and (absf(forward_speed) > _WALK_SPEED or turning):
			_land_left = 0.0
		if _land_left > 0.0 and _play_bank(_land_kind, _land_rate, delta, false):
			return
		_land_left = 0.0
		_land_kind = ""
	else:
		_jump_kind = ""
	# Toon.setSpeed. RunCutOff and above is the run loop. Slower forward
	# motion, backing up, and turning in place stay on the walk loop.
	if forward_speed >= _RUN_CUTOFF:
		# With Run on, the feet keep up with the ground.
		if _play_bank("run", _run_pace(forward_speed), delta):
			return
		_play_cycle("walk", _walk_clips, _walk_joints, _frame_count, 1.0, delta)
	elif forward_speed > _WALK_SPEED:
		_play_cycle("walk", _walk_clips, _walk_joints, _frame_count, _walk_pace(forward_speed), delta)
	elif forward_speed < -_WALK_SPEED:
		_play_cycle("walk", _walk_clips, _walk_joints, _frame_count, -_walk_pace(forward_speed), delta)
	elif turning:
		_play_cycle("walk", _walk_clips, _walk_joints, _frame_count, 1.0, delta)
	else:
		_play_idle(delta)


func _run_pace(speed: float) -> float:
	return clampf(speed / _RUN_SPEED, 0.6 if paced else 1.0, 1.6)


## Coming down from a jump at a run. The knees and the back take the landing
## without breaking stride. True while that clip is the one to show.
func _run_out_of_landing(forward_speed: float, delta: float) -> bool:
	var frames := int((_extra.get("runland", {}) as Dictionary).get("frames", 0))
	var running := forward_speed >= _RUN_CUTOFF
	if _land_kind != "runland":
		if frames <= 1 or not running or (_land_left <= 0.0 and _jump_kind == ""):
			return false
		_land_kind = "runland"
		_land_left = 1.0
		_jump_kind = ""
		_clip = ""
	var at := float(_cycle_time.get("runland", 0.0)) if _clip == "runland" else 0.0
	if running and at < float(frames - 1):
		# Never quicker than the standing landing, even with Run turned on.
		return _play_bank("runland", minf(_run_pace(forward_speed), 1.0), delta, false)
	_land_kind = ""
	_land_left = 0.0
	if running:
		# The same pose under another name, so there is nothing to ease.
		_clip = "run"
		_drawn_clip = "run"
		_cycle_time["run"] = _RUN_LAND_EXIT
	elif absf(forward_speed) <= _WALK_SPEED and at < _RUN_LAND_STOP:
		_land_rate = _SOFT_LAND_RATE
		_land_on_the_spot()
	return false


## Backing up at full speed is the pace the walk loop was made for.
func _walk_pace(speed: float) -> float:
	return clampf(absf(speed) / _WALK_PACE, 0.6, 1.3) if paced else 1.0


## LocalToon.trackAnimToSpeed starts the walk loop or the run loop when the
## action changes, and stops both when the toon stands still.
func _footsteps(speed: float, turning: bool) -> void:
	if not footsteps:
		_play_footsteps("")
		return
	var mode := ""
	if speed >= _RUN_CUTOFF:
		mode = "run"
	elif absf(speed) > _WALK_SPEED or turning:
		mode = "walk"
	_play_footsteps(mode)


func _play_footsteps(mode: String) -> void:
	if mode == _step_mode:
		return
	_step_mode = mode
	if mode != "" and _walk_steps == null:
		_walk_steps = _loop_steps(_WALK_STEPS)
		_run_steps = _loop_steps(_RUN_STEPS)
	if _walk_steps != null:
		if mode == "walk" and not _walk_steps.playing:
			_walk_steps.play()
		elif mode != "walk":
			_walk_steps.stop()
	if _run_steps != null:
		if mode == "run" and not _run_steps.playing:
			_run_steps.play()
		elif mode != "run":
			_run_steps.stop()


func _loop_steps(path: String) -> AudioStreamPlayer:
	var loaded := load(path) as AudioStream
	if loaded == null:
		return null
	var stream := loaded.duplicate() as AudioStream
	var mp3 := stream as AudioStreamMP3
	if mp3:
		mp3.loop = true
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	return player


## Tutorial Tom's opening line loops tutorial-neutral: the gesturing body,
## the moving head, and the ear cycle. Other toons have no talk clip and stay idle.
func set_dialogue(delta: float) -> void:
	if _style == null:
		return
	_locomotion_msec = Time.get_ticks_msec()
	_ensure_clips()
	_hold_head()
	if _gesture != "":
		_play_bank(_gesture, _gesture_rate, delta, _gesture_loop)
		return
	if _play_bank("talk", 1.0, delta):
		return
	_play_idle(delta)


## right-hand and right-point from the tutorial quest movie. A negative rate
## plays the clip backward. loop false holds the last frame it reaches.
func play_gesture(suffix: String, rate: float, loop: bool) -> void:
	if _style == null:
		return
	# A held battle pose must not stay locked underneath a gesture. set_locomotion
	# refuses to play while that lock is set, so the body would freeze.
	if _pose_lock:
		_pose_lock = false
		_locked_clip = ""
	_ensure_clips()
	if _gesture != suffix:
		var frames := int((_extra.get(suffix, {}) as Dictionary).get("frames", 0))
		_cycle_time[suffix] = float(maxi(frames - 1, 0)) if rate < 0.0 else 0.0
		_clip = ""
	_gesture = suffix
	_gesture_rate = rate
	_gesture_loop = loop
	_hold_head()


func _hold_head() -> void:
	_look_enabled = false
	if _looking:
		_looking = false
		_place_pupils(Vector3.ZERO, Vector3.ZERO)
	# The head turns back to the front over a few frames. See _settle_head.
	_head_settling = true


func _settle_head(delta: float) -> void:
	if not _head_settling:
		return
	if _looking or _head_emote != "":
		_head_settling = false
		return
	var keep := exp(-14.0 * delta)
	_heading *= keep
	_pitch *= keep
	if absf(_heading) + absf(_pitch) < 0.005:
		_heading = 0.0
		_pitch = 0.0
		_head_settling = false
	var look_basis := Basis(Vector3(0, 0, 1), _heading) * Basis(Vector3(1, 0, 0), _pitch)
	var looks: Array = _looks
	for look in looks:
		if is_instance_valid(look):
			(look as Node3D).basis = look_basis


func clear_gesture() -> void:
	_gesture = ""
	_look_enabled = true


## A body emotion, sleep, or laugh holds the toon the way the open book does.
func holding_emote() -> bool:
	return _emote_hold


## Toon.enterSleep: the eyes shut, the head drops, and the idle slows down until somebody
## comes back. Called every frame. The Zzz takes turns with the name, so both can be read.
func rest_asleep(asleep: bool) -> void:
	if not asleep:
		if not _dozing:
			return
		_dozing = false
		if _head_emote == "sleep":
			_clear_emote()
		if String(get_meta("chat_kind", "")) == "sleep":
			set_meta("chat_until", 0)
			set_meta("chat_kind", "")
		return
	if _emote < 0 and _gesture == "":
		play_emote(4)
	if _head_emote != "sleep":
		return
	_dozing = true
	_emote_left = 0.0
	var now := Time.get_ticks_msec()
	if now >= int(get_meta("chat_until", 0)) and now % 9000 < 4500:
		set_meta("chat_line", _ZZZ)
		set_meta("chat_kind", "sleep")
		set_meta("chat_until", now - now % 9000 + 4500)


func asleep() -> bool:
	return _dozing


## TTEmote.doEmote. The index is the one SpeedChat stores on a phrase.
func play_emote(index: int) -> void:
	if _style == null or index < 0 or _swimming or _book_phase != "":
		return
	if index >= 25 and index <= 32:
		_sing(index - 25)
		return
	_clear_emote()
	_ensure_clips()
	_emote = index
	var skirt := _style.torso.length() > 1 and _style.torso.substr(1, 1) == "d"
	match index:
		0:
			_start_emote_clip("wave", 1.0, "", 0.0)
		1:
			_start_emote_clip("happy", 1.0, "", 0.0)
		2:
			set_expression("sad")
			_emote_left = 3.0
		3:
			set_expression("angry")
			_start_emote_clip("angry", 1.0, _EMOTE_AUDIO + ("bear.ogg" if _style.species() == "b" else "angry.ogg"), 0.0)
		4:
			_emote_hold = true
			_emote_left = 4.0
			_idle_rate = 0.4
			_blink_hold = true
			_eyes_shut = true
			_apply_eyes()
			_head_emote = "sleep"
			_head_clock = 0.0
			_look_enabled = false
		5:
			_start_emote_clip("shrug", 1.0, _EMOTE_AUDIO + "shrug.ogg", 0.0)
		6:
			_start_emote_clip("victory", 1.0, _EMOTE_AUDIO + "win.ogg", 0.0)
		7:
			_start_emote_clip("think", 1.0, "", 0.0)
		8:
			_start_emote_clip("bored", 1.0, _EMOTE_AUDIO + "bored.ogg", 2.2)
		9:
			_start_emote_clip("applause", 1.0, _EMOTE_AUDIO + "applause.ogg", 0.0)
		10:
			_start_emote_clip("cringe", 1.0, "", 0.0)
		11:
			_start_emote_clip("confused", 1.0, _EMOTE_AUDIO + "confused.ogg", 0.0)
		12:
			_start_emote_clip("slip-forward", 1.0, _EMOTE_AUDIO + "dirt.ogg", 0.7)
		13:
			_start_emote_clip("curtsy" if skirt else "bow", 1.0, "", 0.0)
		14:
			_start_emote_clip("slip-backward", 1.0, _EMOTE_AUDIO + "dirt.ogg", 0.7)
		15:
			# The resistance salute. The clip eases up to the raised hand and back down.
			_start_emote_clip("salute", 1.0, "", 0.0)
		16, 24:
			_emote_hold = true
			_emote_left = 2.0
			_idle_rate = 10.0
			_queue_emote_sound(_EMOTE_AUDIO + "laugh.ogg", 0.0)
		17:
			_head_emote = "yes"
			_head_clock = 0.0
			_look_enabled = false
		18:
			_head_emote = "no"
			_head_clock = 0.0
			_look_enabled = false
		19:
			_emote = -1
		20:
			set_expression("surprised")
			_emote_hold = true
			_emote_left = 3.0
			_start_emote_clip("conked", 1.0, _EMOTE_AUDIO + "surprise.ogg", 0.0)
			_emote_left = 3.0
		21:
			set_expression("sad")
			_emote_left = 4.0
			_start_emote_clip("bad-putt", 1.0, _EMOTE_AUDIO + "cry.ogg", 0.0)
			_emote_left = 4.0
		22:
			_start_emote_clip("left", 1.0, _EMOTE_AUDIO + "delighted.ogg", 0.0)
		23:
			set_expression("angry")
			_start_emote_clip("angry", 1.0, _EMOTE_AUDIO + "furious.ogg", 0.0)
		_:
			_emote = -1


## TTEmote.singNote1 through singNote8. Phrase 9008 has no note function.
## Short torsos start on octave 1, medium on 2, long on 3. The last note is one octave higher.
const _SING_LETTERS: Array[String] = ["g", "a", "b", "c", "d", "e", "f", "g"]


func _sing(step: int) -> void:
	if step < 0 or step >= _SING_LETTERS.size():
		return
	var octave := 2
	if not _style.torso.is_empty():
		var size := _style.torso.substr(0, 1)
		if size == "s":
			octave = 1
		elif size == "l":
			octave = 3
	if step == _SING_LETTERS.size() - 1:
		octave += 1
	var the_species := _style.species_name().to_lower()
	var note := "%s%d" % [_SING_LETTERS[step], octave]
	var root := ProjectSettings.globalize_path("res://")
	var path := root.path_join("../../Original Toontown Assets/Game Assets/phase_3.5/audio/dial/tt_s_dlg_sng_%s_%s.ogg" % [the_species, note]).simplify_path()
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var voice := ToonAudio.effect_3d()
	add_child(voice)
	voice.stream = stream
	voice.finished.connect(voice.queue_free)
	voice.play()


func _start_emote_clip(suffix: String, rate: float, sound: String, sound_delay: float) -> void:
	ensure_clip(suffix)
	var frames := int((_extra.get(suffix, {}) as Dictionary).get("frames", 0))
	if frames <= 1:
		if _emote_left <= 0.0 and _head_emote == "":
			_clear_emote()
		return
	_emote_hold = true
	play_gesture(suffix, rate, false)
	_queue_emote_sound(sound, sound_delay)


func _queue_emote_sound(path: String, delay: float) -> void:
	if path == "":
		return
	if delay > 0.0:
		_emote_sound = path
		_emote_sound_wait = delay
		return
	_play_emote_sound(path)


func _play_emote_sound(path: String) -> void:
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if _emote_voice == null or not is_instance_valid(_emote_voice):
		_emote_voice = ToonAudio.effect_3d()
		add_child(_emote_voice)
	_emote_voice.stream = stream
	_emote_voice.play()


func _clear_emote() -> void:
	var had := _emote
	_emote = -1
	_emote_left = 0.0
	_emote_hold = false
	_emote_phase = 0
	_emote_sound = ""
	_emote_sound_wait = 0.0
	_idle_rate = 1.0
	var reopen := _blink_hold
	_blink_hold = false
	_head_emote = ""
	_head_clock = 0.0
	_heading = 0.0
	_pitch = 0.0
	var looks: Array = _looks
	for look in looks:
		if is_instance_valid(look):
			(look as Node3D).basis = Basis.IDENTITY
	if reopen:
		_eyes_shut = false
		_apply_eyes()
	if _emote_voice != null and is_instance_valid(_emote_voice):
		_emote_voice.stop()
	if _gesture != "" and _gesture != "swim":
		clear_gesture()
	if had >= 0:
		set_expression("sad" if _sad else "normal")
		_look_enabled = true


func _tick_emote(delta: float) -> void:
	if _emote < 0:
		return
	if _emote_sound_wait > 0.0:
		_emote_sound_wait -= delta
		if _emote_sound_wait <= 0.0 and _emote_sound != "":
			_play_emote_sound(_emote_sound)
			_emote_sound = ""
	if _head_emote == "yes" or _head_emote == "no":
		_head_clock += delta
		if _head_clock >= _head_span(_head_emote):
			_clear_emote()
		return
	if _head_emote == "sleep":
		_head_clock += delta
	if _emote_left > 0.0:
		_emote_left -= delta
		if _emote_left <= 0.0:
			_clear_emote()
		return
	if _gesture == "" or _gesture_loop:
		return
	if not gesture_finished():
		return
	if _emote_phase == 0 and (_emote == 7 or _emote == 22):
		_emote_phase = 1
		_gesture = ""
		play_gesture("think" if _emote == 7 else "left", -1.0, false)
		return
	_clear_emote()


func _head_span(which: String) -> float:
	var total := 0.0
	var keys := _YES_NOD if which == "yes" else _NO_SHAKE
	var index := 0
	while index < keys.size():
		total += float(keys[index])
		index += 2
	return total


func _head_sample(which: String, clock: float) -> float:
	var keys := _YES_NOD if which == "yes" else _NO_SHAKE
	var cursor := 0.0
	var previous := 0.0
	var index := 0
	while index + 1 < keys.size():
		var span := float(keys[index])
		var target := float(keys[index + 1])
		if clock <= cursor + span:
			var blend := 0.0 if span <= 0.0 else (clock - cursor) / span
			return lerpf(previous, target, blend)
		cursor += span
		previous = target
		index += 2
	return previous


func _apply_head_emote() -> void:
	if _head_emote == "" or not is_instance_valid(_look):
		return
	if _head_emote == "sleep":
		_pitch = deg_to_rad(lerpf(0.0, -25.0, clampf(_head_clock / 0.25, 0.0, 1.0)))
		_heading = 0.0
	elif _head_emote == "yes":
		_pitch = deg_to_rad(_head_sample("yes", _head_clock))
		_heading = 0.0
	else:
		_heading = deg_to_rad(_head_sample("no", _head_clock))
		_pitch = 0.0
	var look_basis := Basis(Vector3(0, 0, 1), _heading) * Basis(Vector3(1, 0, 0), _pitch)
	var looks: Array = _looks
	for look in looks:
		if is_instance_valid(look):
			(look as Node3D).basis = look_basis


## True from the open clip through the close clip. Walking stays off.
func holding_book() -> bool:
	return _book_phase != ""


## Taking the book out. The pages come up right after it.
func opening_book() -> bool:
	return _book_phase == "open"


## enterOpenBook plays book from 1.2s to 1.5s, waits a tenth, then readBook.
func open_shticker() -> void:
	if _book_phase == "open" or _book_phase == "read":
		return
	_ensure_book_prop()
	if _book_prop != null:
		_book_prop.visible = true
	_book_phase = "open"
	_book_clock = 1.2
	_book_hold = 0.0
	_look_enabled = false
	_pose_book_frame(1.2 * 24.0)


## enterCloseBook plays book from 4.96s to 6.5s and then hides it.
func close_shticker() -> void:
	if _book_phase == "" or _book_phase == "close":
		return
	if _book_phase == "open":
		shticker_opened.emit()
	_book_phase = "close"
	_book_clock = 4.96
	_book_hold = 0.0
	if _book_prop != null and is_instance_valid(_book_prop):
		_book_prop.visible = true
	_pose_book_frame(4.96 * 24.0)


func _tick_shticker(delta: float) -> void:
	if _book_phase == "open":
		_book_clock += delta
		if _book_clock < 1.5:
			_pose_book_frame(_book_clock * 24.0)
			return
		_pose_book_frame(36.0)
		_book_hold += delta
		if _book_hold < 0.1:
			return
		_book_phase = "read"
		_book_clock = 0.0
		shticker_opened.emit()
		_pose_book_frame(38.0)
	elif _book_phase == "read":
		# pingpong from frame 38 to frame 118.
		_book_clock += delta
		var span := 80.0
		var trip := fposmod(_book_clock * 24.0, span * 2.0)
		var along := trip if trip <= span else span * 2.0 - trip
		_pose_book_frame(38.0 + along)
	elif _book_phase == "close":
		_book_clock += delta
		_pose_book_frame(minf(_book_clock * 24.0, 155.0))
		if _book_clock >= 6.5:
			_book_phase = ""
			if _book_prop != null and is_instance_valid(_book_prop):
				_book_prop.visible = false


func _pose_book_frame(time: float) -> void:
	_book_frame = time
	ensure_clip("book")
	var bank: Dictionary = _extra.get("book", {})
	var frames := int(bank.get("frames", 0))
	var clips: Array = bank.get("clips", [])
	if frames <= 1 or clips.is_empty():
		_pose_book_prop(time)
		return
	var posed_time := clampf(time, 0.0, float(frames - 1))
	var frame := mini(int(posed_time), frames - 1)
	var following := mini(frame + 1, frames - 1)
	var blend := 0.0 if following == frame else posed_time - float(frame)
	_posing = true
	_clip = "book"
	var drawn := _pose_target("book", clips, bank["joints"])
	if not drawn.is_empty():
		_draw_pose("book", drawn, frame, following, blend)
	_pose_book_prop(posed_time)


func _ensure_book_prop() -> void:
	if _book_prop != null and is_instance_valid(_book_prop):
		var held := find_child("def_joint_right_hold", true, false) as Node3D
		if held != null and _book_prop.get_parent() != held:
			held.add_child(_book_prop)
		return
	var packed := load(_BOOK_MODEL) as PackedScene
	if packed == null:
		return
	var prop := packed.instantiate() as Node3D
	if prop == null:
		return
	prop.name = "ShtickerBookProp"
	_book_prop = prop
	var hand := find_child("def_joint_right_hold", true, false) as Node3D
	if hand == null:
		add_child(prop)
	else:
		hand.add_child(prop)
	_book_joints.clear()
	if not _clip_cache.has(_BOOK_CLIP):
		_clip_cache[_BOOK_CLIP] = _parse_walk(_BOOK_CLIP, true)
	_ingest(_clip_cache[_BOOK_CLIP], [], _book_joints, prop)


func _pose_book_prop(time: float) -> void:
	if _book_joints.is_empty() or _book_prop == null or not is_instance_valid(_book_prop):
		return
	var count := 0
	var first: Dictionary = _book_joints[0]
	count = (first.get("frames", []) as Array).size()
	if count <= 1:
		return
	var posed_time := clampf(time, 0.0, float(count - 1))
	var frame := mini(int(posed_time), count - 1)
	var following := mini(frame + 1, count - 1)
	var blend := 0.0 if following == frame else posed_time - float(frame)
	for joint in _book_joints:
		var node := joint["node"] as Node3D
		if not is_instance_valid(node):
			continue
		# The frames are where the covers go. Our book is built at its real size, so it only
		# takes how far out the original has grown, not how the original was stretched.
		var from: Transform3D = joint["frames"][frame]
		var to: Transform3D = joint["frames"][following]
		var along := from.basis.x.lerp(to.basis.x, blend)
		var grown := clampf(along.length() / _BOOK_FULL, 0.001, 1.0)
		var wide := along.normalized()
		var out := wide.cross(from.basis.y.lerp(to.basis.y, blend)).normalized()
		node.transform = Transform3D(Basis(wide, out.cross(wide), out) * Basis.from_scale(Vector3.ONE * grown), from.origin.lerp(to.origin, blend))


## enterSwim pitches the geom -89 degrees and loops swim. enterDive sinks that
## same body two units. The drop shadow stays off, the way both games hide it.
func pose_swimming(sunk: bool) -> void:
	_tilt_swim(sunk)
	play_gesture("swim", 1.0, true)
	set_locomotion(0.0, false, false, 0.0)


## Walk.py enters swimming once the toon is under the water. The pitch is the
## same one enterSwim puts on the geom, so the swim cycle reads as swimming.
func set_swimming(on: bool) -> void:
	if on:
		if not _swimming:
			_swimming = true
			play_gesture("swim", 1.0, true)
		# SwimWalker keeps the toon on the floor. The geom bob is what keeps
		# the pitched body out of that floor.
		_aim_nose()
		_tilt_swim(false, true)
		return
	if not _swimming:
		return
	_swimming = false
	_swim_nose = 0.0
	_swim_tick = 0
	_untilt_swim()
	if _gesture == "swim":
		clear_gesture()


func is_swimming() -> bool:
	return _swimming


## The feet are deep enough to swim. The original checks for this in three
## places only, and there the toon wades until the water is over its head. Every
## other pond is for wading, whatever its depth.
## The returned height is the surface. INF means the toon is not swimming.
func swim_surface() -> float:
	if not is_inside_tree():
		return INF
	var feet := global_position
	var found := INF
	var planes := _water_planes(self)
	for index: int in planes.size():
		var box := planes[index]
		if feet.x < box.position.x or feet.x > box.end.x:
			continue
		if feet.z < box.position.z or feet.z > box.end.z:
			continue
		var surface := box.end.y
		if feet.y < surface - _plane_depths[index] and surface < found:
			found = surface
			_swim_depth = _plane_depths[index]
	return found


func under_water() -> bool:
	return swim_surface() < INF


## Swimming up lifts the nose and swimming down drops it. It goes by where the toon
## really went, so everyone else's toons do it too.
func _aim_nose() -> void:
	var now := Time.get_ticks_msec()
	var gap := float(now - _swim_tick) * 0.001
	if _swim_tick > 0 and gap > 0.005:
		var rate := (global_position.y - _swim_height) / gap if gap < 0.3 else 0.0
		_swim_nose = lerpf(_swim_nose, clampf(rate * 3.2, -48.0, 48.0), 1.0 - exp(-6.0 * minf(gap, 0.3)))
	if gap > 0.005:
		_swim_tick = now
		_swim_height = global_position.y


## Where the feet are when the toon floats at the top, or INF out of the water.
func swim_top() -> float:
	return swim_surface() - _swim_depth - 0.1


func _tilt_swim(sunk: bool, bob := false) -> void:
	var lifted := Vector3.ZERO
	if sunk:
		lifted = Vector3(0.0, 0.0, -2.0)
	elif bob:
		# startBobSwimTask. The geom rides 3 to 4 units up, clear of the floor.
		var wave := sin(float(Time.get_ticks_msec()) * 0.001 * PI)
		lifted = Vector3(0.0, -3.0, 3.5 + 0.5 * wave)
	for key in _lod_roots.keys():
		var root := _lod_roots[key] as Node3D
		if root == null:
			continue
		var hips := _find(root, "joint_hips") as Node3D
		if hips == null:
			continue
		var body := hips
		while body.get_parent() != root and body.get_parent() is Node3D:
			body = body.get_parent() as Node3D
		body.rotation_degrees.x = -89.0 + _swim_nose
		# The body turns around its feet. This keeps its middle where it was.
		body.position = lifted - Vector3(0.0, 0.0, sin(deg_to_rad(_swim_nose)) * 1.6)
	for shadow in find_children("drop_shadow", "MeshInstance3D", true, false):
		shadow.visible = false


func _untilt_swim() -> void:
	for key in _lod_roots.keys():
		var root := _lod_roots[key] as Node3D
		if root == null:
			continue
		var hips := _find(root, "joint_hips") as Node3D
		if hips == null:
			continue
		var body := hips
		while body.get_parent() != root and body.get_parent() is Node3D:
			body = body.get_parent() as Node3D
		body.rotation_degrees.x = 0.0
		body.position = Vector3.ZERO
	for shadow in find_children("drop_shadow", "MeshInstance3D", true, false):
		shadow.visible = true


## How far under each surface the feet have to be. DDPlayground swims below
## -2.33, and OZPlayground and Estate below -4, measured from their own water.
const _SWIM_DEPTHS: Dictionary[String, float] = {"top_surface": 4.24, "water1": 3.4, "lake": 3.7}
static var _planes: Array[AABB] = []
static var _plane_depths: Array[float] = []
static var _plane_place := 0


static func _water_planes(actor: Node) -> Array[AABB]:
	var place := actor
	while place.get_parent() != null and place.scene_file_path.is_empty():
		place = place.get_parent()
	var id := place.get_instance_id()
	if id == _plane_place:
		return _planes
	_plane_place = id
	_planes = []
	_plane_depths = []
	_collect_water(place)
	return _planes


static func _collect_water(node: Node) -> void:
	if node is MeshInstance3D and _water_surface(node.name):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null:
			_planes.append(mesh.global_transform * mesh.mesh.get_aabb())
			_plane_depths.append(float(_SWIM_DEPTHS.get(String(node.name).to_lower(), INF)))
	for child in node.get_children():
		_collect_water(child)


## Every pond, for a doodle to paddle in.
static func _water_surface(node_name: String) -> bool:
	var low := node_name.to_lower()
	if low.contains("waterfall") or low.contains("tower") or low.begins_with("dx_") or low.contains("ice"):
		return false
	if low == "top_surface" or low == "lake" or low == "water1" or low == "water_surface":
		return true
	if low.ends_with("pd_water") or low.ends_with("sz_water"):
		return true
	return "street_water" in low and low.ends_with("water")


func gesture_finished() -> bool:
	if _gesture == "" or _gesture_loop:
		return true
	var frames := int((_extra.get(_gesture, {}) as Dictionary).get("frames", 0))
	if frames <= 1:
		return true
	var time := float(_cycle_time.get(_gesture, 0.0))
	if _gesture_rate < 0.0:
		return time <= 0.05
	return time >= float(frames - 1) - 0.05


## angry, sad, and surprised are the eye sets the quest movie swaps in.
func set_expression(mood: String) -> void:
	# Sad locomotion asks for this every frame. Rebuilding the eye card each
	# time would throw away the open sheet on the next blink.
	if mood == _mood:
		return
	_mood = mood
	_mood_open = _expression_texture(mood, false)
	_mood_closed = _expression_texture(mood, true)
	if mood == "normal":
		_eyes_shut = false
		_blink_left = 0.0
	_apply_eyes()


## Everything a Toon can do besides walking and standing.
const _MOVES: Array[String] = ["run", "jump", "rjump", "land", "rland", "runland", "talk", "rhand", "rstart", "rpoint", "pstart", "throw", "toss", "pushbutton", "battlecast", "hold-magnet", "hypnotize", "sound", "tickle", "smooch", "happy-dance", "sprinkle-dust", "juggle", "climb", "spit", "water-gun", "hold-bottle", "firehose", "conked", "cringe", "slip-forward", "slip-backward", "catch-neutral", "catch-run", "struggle", "sidestep-left", "sidestep-right", "duck", "victory", "teleport", "leap", "bank", "sit-start", "sit", "swim", "lose", "sad-neutral", "sad-walk", "cast", "castlong", "pole", "pole-neutral", "fish-neutral", "reel", "reel-neutral", "fish-again", "fish-end", "book", "happy", "wave", "shrug", "angry", "applause", "confused", "bow", "curtsy", "bored", "think", "left", "bad-putt", "leverReach", "leverNeutral", "leverPull"]


func _ensure_clips() -> void:
	# Load every clip while the joints are still in the standing pose. A later
	# load would record an already-posed joint as the rest pose.
	if not load_extra_clips:
		_walk_missing = true
	elif not _walk_loaded and not _walk_missing:
		_load_walk()
		if not _walk_loaded:
			_walk_missing = true
	if not _idle_loaded and not _idle_missing:
		_load_idle()
		if not _idle_loaded:
			_idle_missing = true
	if not load_extra_clips:
		return
	# Extra clips have to load with the walk, while the joints are still at rest.
	# A gag clip loaded on first use records the idle pose as the bind, and the
	# throw, squirt, or lure never matches the original.
	for suffix: String in _MOVES:
		if not _extra.has(suffix):
			var clips: Array = []
			var joints: Array = []
			var frames := _load_clip(suffix, clips, joints)
			_extra[suffix] = {"clips": clips, "joints": joints, "frames": frames}


## Jungle Vines poses swing. It is not in the everyday set: 144 frames per part.
## Call this while the toon is still in the standing pose.
func ensure_clip(suffix: String) -> void:
	if _style == null:
		return
	_ensure_clips()
	var bank: Dictionary = _extra.get(suffix, {})
	if int(bank.get("frames", 0)) > 0:
		return
	var clips: Array = []
	var joints: Array = []
	var frames := _load_clip(suffix, clips, joints)
	_extra[suffix] = {"clips": clips, "joints": joints, "frames": frames}
	if not _cycle_time.has(suffix):
		_cycle_time[suffix] = 0.0


## GravityWalker sends jumpHardLand when the impact is faster than 30.
## The land pose plays for one second, then locomotion takes over again.
func hard_land() -> void:
	if _style == null:
		return
	_ensure_clips()
	_land_kind = "rland" if _jump_kind == "rjump" else "land"
	_jump_kind = ""
	_land_left = 1.0
	_land_rate = 1.0
	_land_shown = 0.0
	_clip = ""
	_cycle_time[_land_kind] = 0.0


## running-jump-land is a whole running stride. A toon that has stopped would
## take it without going anywhere, so it bends its knees and stands up instead.
func _land_on_the_spot() -> void:
	_land_kind = "land"
	_clip = "land"
	_posing = true
	_cycle_time["land"] = _LAND_TOUCHDOWN
	_land_left = maxf(action_length("land") - _LAND_TOUCHDOWN / 24.0, 0.0) / _land_rate


## Any other jump. It plays through to standing, unless the toon walks off first.
func soft_land() -> void:
	if _style == null or _sad or _land_left > 0.0:
		return
	hard_land()
	_land_rate = _SOFT_LAND_RATE
	_land_left = action_length(_land_kind) / _SOFT_LAND_RATE
	_land_shown = _LAND_SHOWN


func _play_bank(suffix: String, direction: float, delta: float, loop: bool = true) -> bool:
	var bank: Dictionary = _extra.get(suffix, {})
	var frames := int(bank.get("frames", 0))
	var clips: Array = bank.get("clips", [])
	if frames <= 0 or clips.is_empty():
		return false
	_play_cycle(suffix, clips, bank["joints"], frames, direction, delta, loop)
	return true


## One battle clip, held on a frame. The movie advances elapsed itself so a
## pie can leave the hand while the throw is still playing.
func action_length(suffix: String) -> float:
	ensure_clip(suffix)
	var bank: Dictionary = _extra.get(suffix, {})
	var frames := int(bank.get("frames", 0))
	if frames <= 1:
		return 0.0
	return float(frames - 1) / 24.0


func pose_action(suffix: String, elapsed: float) -> void:
	# A held pose owns the ears too. The idle flop would replace them after a tenth of a second.
	_locomotion_msec = Time.get_ticks_msec()
	_shown_pose = elapsed
	# A held throw, teleport, or emote is not a walk. Stop the footstep loop.
	if _step_mode != "":
		_play_footsteps("")
	ensure_clip(suffix)
	var bank: Dictionary = _extra.get(suffix, {})
	var frames := int(bank.get("frames", 0))
	var clips: Array = bank.get("clips", [])
	if frames <= 1 or clips.is_empty():
		return
	_pose_lock = true
	_locked_clip = suffix
	# RemoteToons leaves a clip alone when the battle movie posed it this frame.
	set_meta("pose_frame", Engine.get_process_frames())
	var time := clampf(elapsed * 24.0, 0.0, float(frames - 1))
	var frame := mini(int(time), frames - 1)
	var following := mini(frame + 1, frames - 1)
	var blend: float = 0.0 if following == frame else time - float(frame)
	_posing = true
	_clip = suffix
	var drawn := _pose_target(suffix, clips, bank["joints"])
	if drawn.is_empty():
		return
	# The body mixes the two baked frames in the shader. A held prop follows
	# the joint at that same fraction, so the hand does not step ahead of it.
	_draw_pose(suffix, drawn, frame, following, blend, true)


## The sit loop uses the wall clock, so every rider is on the same frame.
func pose_synced_loop(suffix: String) -> void:
	var length := action_length(suffix)
	var elapsed := 0.0
	if length > 0.0:
		elapsed = fposmod(Time.get_unix_time_from_system(), length)
	pose_action(suffix, elapsed)


func release_pose() -> void:
	_pose_lock = false
	_locked_clip = ""


## The clip other clients should play. Empty means the walk speed is enough.
func remote_anim() -> String:
	if disguised or _style == null:
		return ""
	if _book_phase != "":
		return "book"
	# Swim, walk, and sit already go out as the movement state.
	if _pose_lock and _clip != "" and _clip != "walk" and _clip != "idle" and _clip != "run" and _clip != "swim" and _clip != "sit":
		return _clip
	if _gesture != "" and _gesture != "swim" and _gesture != "sit" and _gesture != "sit-start":
		return _gesture
	return ""


## Seconds into a held clip, or a shticker frame index while the book is open.
func remote_pose_time() -> float:
	if _book_phase != "":
		return _book_frame
	if _pose_lock:
		return _shown_pose
	if _gesture != "":
		return float(_cycle_time.get(_gesture, 0.0)) / 24.0
	return 0.0


## A remote toon reads the book the owner has open. Word of it comes a few times a second,
## so this keeps the pages turning in between.
func pose_remote_book(told: float) -> void:
	var frame := told
	if _book_prop == null or not is_instance_valid(_book_prop) or not _book_prop.visible:
		_book_told = told
		_book_shown = 1.2 * 24.0 if told < 118.5 else told
		_book_back = false
	elif told != _book_told:
		_book_back = told < _book_told and told < 118.5
		_book_told = told
	var step := get_process_delta_time() * 24.0
	if told > 118.5 or _book_shown > 118.5:
		# Closing. It runs to the end by itself.
		_book_shown = minf(maxf(_book_shown, 4.96 * 24.0) + step, 155.0)
	elif _book_shown < 38.0:
		_book_shown = minf(_book_shown + step, 38.0)
	else:
		_book_shown += -step if _book_back else step
		if absf(_book_shown - told) > 9.0:
			_book_shown = lerpf(_book_shown, told, 0.15)
		if _book_shown >= 118.0:
			_book_shown = 118.0
			_book_back = true
		elif _book_shown <= 38.0:
			_book_shown = 38.0
			_book_back = false
	frame = _book_shown
	_locomotion_msec = Time.get_ticks_msec()
	_pose_lock = true
	_ensure_book_prop()
	if _book_prop != null and is_instance_valid(_book_prop):
		_book_prop.visible = true
	_pose_book_frame(frame)


func hide_remote_book() -> void:
	if _book_prop != null and is_instance_valid(_book_prop):
		_book_prop.visible = false


func set_look_enabled(enabled: bool) -> void:
	if enabled:
		_look_enabled = true
		return
	_hold_head()


## enterTeleportOut clips the geom on a plane through the toon's feet.
func set_hole_clip(enabled: bool, floor_y: float) -> void:
	_apply_hole_clip(self, 1.0 if enabled else 0.0, floor_y)


func _apply_hole_clip(node: Node, enabled: float, floor_y: float) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		_clip_material(mesh_instance.material_override, enabled, floor_y)
		var mesh := mesh_instance.mesh
		if mesh != null:
			for index in mesh.get_surface_count():
				_clip_material(mesh.surface_get_material(index), enabled, floor_y)
				_clip_material(mesh_instance.get_surface_override_material(index), enabled, floor_y)
	for child in node.get_children():
		_apply_hole_clip(child, enabled, floor_y)


func _clip_material(material: Material, enabled: float, floor_y: float) -> void:
	var shader_material := material as ShaderMaterial
	if shader_material == null:
		return
	shader_material.set_shader_parameter("hole_clip", enabled)
	shader_material.set_shader_parameter("hole_floor", floor_y)


func end_action(suffix: String) -> void:
	var on_screen := _drawn_clip == suffix
	var bank: Dictionary = _extra.get(suffix, {})
	var clips: Array = bank.get("clips", [])
	var joints: Array = bank.get("joints", [])
	_restore_clip(clips, joints)
	if _gesture == suffix:
		_gesture = ""
		_look_enabled = true
	if _clip == suffix:
		_clip = ""
		_posing = false
	# play_gesture clears _clip without dropping the lock. The lock is what
	# freezes the last dance frame, so release it by the clip that took it.
	if _locked_clip == suffix:
		_pose_lock = false
		_locked_clip = ""
		_posing = false
	# Ease out of it from here. Waiting for the next tick can show the bare
	# standing pose for one frame in between.
	if on_screen and _idle_loaded and load_extra_clips and not disguised and not _swimming and not _pose_lock and _book_phase == "":
		_play_idle(0.0)


## The battle is over. Drop whatever clip is holding the body, even if a
## gesture cleared the clip name and left the lock behind.
func release_held_pose() -> void:
	var suffix := _locked_clip
	if suffix == "":
		if not _pose_lock or _clip == "" or _clip == "book":
			return
		suffix = _clip
	end_action(suffix)


func _play_idle(delta: float) -> void:
	if not _idle_loaded:
		if _posing:
			_restore_posed_meshes()
			_posing = false
			_clip = ""
		return
	if _clip != "idle":
		# enterNeutral poses a random frame, then loops from there.
		_idle_time = float(randi() % _idle_frames)
		_posing = true
		_clip = "idle"
	_idle_time = fposmod(_idle_time + delta * 24.0 * _idle_rate, float(_idle_frames))
	if _idle_time >= float(_idle_frames):
		_idle_time = 0.0
	var frame := mini(int(_idle_time), _idle_frames - 1)
	var following := (frame + 1) % _idle_frames
	var drawn := _pose_target("idle", _idle_clips, _idle_joints)
	if drawn.is_empty():
		return
	_draw_pose("idle", drawn, frame, following, _idle_time - float(frame))


## The frame of a run or walk whose legs are nearest to the ones on screen.
## Always starting on the first one swapped the legs over after a running jump.
func _matching_step(clips: Array, frame_count: int) -> int:
	var shown := {}
	for clip in _drawn.get("clips", []) as Array:
		shown[clip.get("instance")] = clip
	for clip in clips:
		var instance := _kept_mesh(clip.get("instance"))
		if instance == null or String(instance.name) != "legs" or not shown.has(instance):
			continue
		var old_frames: Array = ((shown[instance]["surfaces"] as Array)[0] as Dictionary)["frames"]
		var new_frames: Array = ((clip["surfaces"] as Array)[0] as Dictionary)["frames"]
		if old_frames.is_empty() or new_frames.is_empty():
			continue
		var now: PackedVector3Array = old_frames[int(_drawn["frame"]) % old_frames.size()]
		var best := 0
		var least := INF
		for frame in mini(frame_count, new_frames.size()):
			var points: PackedVector3Array = new_frames[frame]
			if points.size() != now.size():
				return 0
			var apart := 0.0
			for index in range(0, points.size(), 5):
				apart += points[index].distance_squared_to(now[index])
			if apart < least:
				least = apart
				best = frame
		return best
	return 0


func _play_cycle(clip_name: String, clips: Array, joints: Array, frame_count: int, direction: float, delta: float, loop: bool = true) -> void:
	if frame_count <= 0 or clips.is_empty():
		return
	# Changing animation restarts it. Changing only the play rate, which is how
	# backing up uses the walk cycle, keeps the current frame.
	if _clip != clip_name:
		# A backward one-shot starts on the last frame. play_gesture already
		# parked the clock there; don't snap it back to the first frame.
		if not _cycle_time.has(clip_name) or direction >= 0.0:
			_cycle_time[clip_name] = 0.0
		if loop and (clip_name == "run" or clip_name == "walk"):
			_cycle_time[clip_name] = float(_matching_step(clips, frame_count))
		_posing = true
		_clip = clip_name
	var time := float(_cycle_time.get(clip_name, 0.0))
	time += delta * 24.0 * direction
	if loop:
		time = fposmod(time, float(frame_count))
	# fposmod can return the modulus itself. That index does not exist.
		if time >= float(frame_count):
			time = 0.0
	else:
		time = clampf(time, 0.0, float(frame_count - 1))
	_cycle_time[clip_name] = time
	var frame := mini(int(time), frame_count - 1)
	var following := frame
	if loop or frame < frame_count - 1:
		following = (frame + 1) % frame_count
	var blend: float = 0.0 if following == frame else time - float(frame)
	var drawn := _pose_target(clip_name, clips, joints)
	if drawn.is_empty():
		return
	_draw_pose(clip_name, drawn, frame, following, blend)


func _load_walk() -> void:
	_frame_count = _load_clip("walk", _walk_clips, _walk_joints)
	_walk_loaded = _frame_count > 0 and not _walk_clips.is_empty()


func _load_idle() -> void:
	_idle_frames = _load_clip("idle", _idle_clips, _idle_joints)
	_idle_loaded = _idle_frames > 0 and not _idle_clips.is_empty()


## How a joint or a mesh stood before any clip touched it. A clip that is first
## needed halfway through a movie would otherwise record that movie's pose.
func _rest_of(joint: Node3D) -> Transform3D:
	if not _rests.has(joint):
		_rests[joint] = joint.transform
	return _rests[joint]


func _rest_mesh(instance: MeshInstance3D) -> Mesh:
	if not _rests.has(instance):
		_rests[instance] = instance.mesh
	return _rests[instance]


func _load_clip(suffix: String, clips: Array, joints: Array, host: Node = null, lod: int = 1000) -> int:
	var scope: Node = self if host == null else host
	var frame_count := 0
	var leg := "legs_%s" % _style.legs
	var torso := "torso_%s" % _style.torso
	var head := _style.head
	if lod != 1000:
		leg = "%s_%d" % [leg, lod]
		torso = "%s_%d" % [torso, lod]
		head = "%s_%d" % [head, lod]
	var files := [
		_read_walk(_ANIMS + leg + "." + suffix),
		_read_walk(_ANIMS + torso + "." + suffix),
		_read_walk(_ANIMS + head + "." + suffix),
	]
	for clip in files:
		var surfaces_by_name: Dictionary = clip.get("surfaces", {})
		for node_name in surfaces_by_name.keys():
			# Shoes only move on a Toon that wears them. _adopt_shoe sees to that.
			if _SHOE_RIG.NAMES.has(String(node_name)):
				continue
			var surfaces: Array = surfaces_by_name[node_name]
			var bound := _bind_part(scope, String(node_name), surfaces, clips)
			if bound <= 0:
				continue
			frame_count = maxi(frame_count, bound)
			if String(node_name) == "feet":
				clips[-1]["feet"] = true
			if String(node_name) == "arms":
				_anchor_wrists(scope, surfaces)
		var joint_records: Dictionary = clip.get("joints", {})
		for joint_name in joint_records.keys():
			var joint := _find(scope, String(joint_name)) as Node3D
			var record: Dictionary = joint_records[joint_name]
			var frames: Array = record["frames"]
			if joint == null or frames.is_empty():
				continue
			# Three of the dogs' ear clips bring a head joint that never moves. The torso's own
			# is the one that carries the head.
			if joint_name == "def_head" and is_same(clip, files[2]):
				continue
			frame_count = maxi(frame_count, frames.size())
			joints.append({
				"node": joint,
				"rest": _rest_of(joint),
				"bind": record["bind"],
				"frames": frames,
			})
	if _shoe_mesh != "":
		_adopt_shoe(_lod_roots.get(1000) if host == null else host, clips, suffix, lod)
	return frame_count


static var _clip_cache: Dictionary = {}


func _read_walk(path: String) -> Dictionary:
	if not _clip_cache.has(path):
		_clip_cache[path] = _parse_walk(path)
	return _clip_cache[path]


## With sized on, the joints keep their size in each frame. The Shticker Book needs it:
## it starts out tiny and grows as it comes out.
static func _parse_walk(path: String, sized := false) -> Dictionary:
	var result := {"surfaces": {}, "joints": {}}
	if not FileAccess.file_exists(path):
		return result
	var file: _PACKED = _PACKED.open(path)
	if file == null:
		return result
	var magic := file.get_buffer(8)
	if magic.slice(0, 6).get_string_from_ascii() != "TWALK3":
		file.close()
		return result
	var frame_count := file.get_32()
	var node_count := file.get_32()
	var surfaces_by_name: Dictionary = {}
	for _node_index in node_count:
		var name_len := file.get_16()
		var node_name := file.get_buffer(name_len).get_string_from_utf8()
		var surface_count := file.get_32()
		var surfaces: Array = []
		for _surface_index in surface_count:
			var vertex_count := file.get_32()
			var has_uv := file.get_8()
			var uvs := PackedVector2Array()
			if has_uv != 0:
				uvs = file.get_buffer(vertex_count * 8).to_vector2_array()
			var frames: Array = []
			for _frame_index in frame_count:
				var positions := file.get_buffer(vertex_count * 12).to_vector3_array()
				frames.append(positions)
			surfaces.append({"uv": uvs, "frames": frames})
		if node_name == "hands" and surfaces_by_name.has(node_name):
			# The farthest torsos store each hand by itself and call both of them hands. The left
			# is first, as it is in the model, and _bind_part gives each mesh its own.
			(surfaces_by_name[node_name] as Array).append_array(surfaces)
		else:
			surfaces_by_name[node_name] = surfaces
	var joints: Dictionary = {}
	var joint_count := file.get_32()
	for _joint_index in joint_count:
		var name_len := file.get_16()
		var joint_name := file.get_buffer(name_len).get_string_from_utf8()
		var frames: Array = []
		var bind_cells := PackedFloat32Array()
		bind_cells.resize(16)
		for cell in 16:
			bind_cells[cell] = file.get_float()
		for _frame_index in frame_count:
			var cells := file.get_buffer(64).to_float32_array()
			frames.append(_transform_from_panda(cells, sized))
		joints[joint_name] = {"bind": _transform_from_panda(bind_cells, sized), "frames": frames}
	file.close()
	result["surfaces"] = surfaces_by_name
	result["joints"] = joints
	return result


static func _transform_from_panda(cells: PackedFloat32Array, sized := false) -> Transform3D:
	# Same reading as the glTF importer: Panda's row-vector matrix becomes a Godot basis.
	var the_basis := Basis(
		Vector3(cells[0], cells[1], cells[2]),
		Vector3(cells[4], cells[5], cells[6]),
		Vector3(cells[8], cells[9], cells[10])
	)
	if not sized:
		the_basis = the_basis.orthonormalized()
	return Transform3D(the_basis, Vector3(cells[12], cells[13], cells[14]))


## Catalog hats and glasses sit on the head. Backpacks sit on the flower
## joint. Shoes take the place of the feet, and the original leg models have all three kinds.
func wear_accessories(worn: Dictionary) -> void:
	var before := _shoe_mesh
	_accessory_ids = worn.duplicate()
	set_meta("accessories", _accessory_ids)
	_dress_all()
	if _shoe_mesh != before:
		_adopt_shoe_clips()
		_pose_shoes()


func _dress_all() -> void:
	if _style == null:
		return
	for key in _lod_roots.keys():
		var body := _lod_roots[key] as Node
		if body:
			_dress_body(body)
	if _cheesy != null:
		_cheesy.again()


func _dress_body(body: Node) -> void:
	for old in body.find_children("catalog_*", "", true, false):
		old.free()
	var book := _accessory_catalog()
	var items: Dictionary = book.get("items", {})
	var head_key := _style.head.substr(0, 2) if _style.head.length() >= 2 else ""
	var torso_key := _style.torso.substr(0, 1) if not _style.torso.is_empty() else "m"
	var hide_ears := false
	var hide_lashes := false
	var hide_curl := false
	_shoe_mesh = ""
	_shoe_shown = ""
	for slot in _accessory_ids.keys():
		var item: Dictionary = items.get(str(int(_accessory_ids[slot])), {})
		if item.is_empty():
			continue
		var kind := String(item.get("slot", slot))
		if kind == "hat" or kind == "glasses":
			_place_accessory(body, item, head_key, "head_look")
			hide_curl = hide_curl or (kind == "hat" and not _LIGHT_HATS.has(int(_accessory_ids[slot])))
			hide_ears = hide_ears or bool(item.get("hide_ears", false))
			hide_lashes = hide_lashes or bool(item.get("hide_lashes", false))
		elif kind == "backpack":
			_place_accessory(body, item, torso_key, "def_joint_attachFlower")
		elif kind == "shoes":
			_shoe_mesh = String(item.get("mesh", ""))
			_paint_shoes(body, item)
	_set_named_visible(body, "ears", not hide_ears)
	_set_named_visible(body, "inner", not hide_ears)
	_set_named_visible(body, "curl", not hide_curl)
	var lashes := _style.gender == "f" and not hide_lashes
	for node in body.find_children("eyelashes", "", true, false):
		node.visible = lashes
	_sync_shoes([])


func _place_accessory(body: Node, item: Dictionary, key: String, anchor_name: String) -> void:
	var model := String(item.get("model", ""))
	if model == "":
		return
	var host := _find(body, anchor_name)
	if host == null:
		return
	if anchor_name == "head_look" and host.get_child_count() > 0 and host.get_child(0) is Node3D:
		host = host.get_child(0) as Node3D
	var prop := _instance(model)
	if prop == null:
		return
	prop.name = "catalog_" + String(item.get("slot", "acc"))
	host.add_child(prop)
	prop.transform = _accessory_xform(item, key)
	_retint_accessory(prop, _mapped(String(item.get("texture", ""))))


const _WOOL_HAT := 1.18
const _WOOL_LIFT := Vector3(0.0, 0.0, 0.1)
## A frog's eyes sit wider apart than a bear's, and its two bumps are wider than a bear's crown.
## How much bigger each thing is, and how far it moves, on a tall head and on a short one.
const _FROG_FIT := {
	"hatl": [1.3, Vector3(0.0, 0.03, -0.09)],
	"hats": [1.38, Vector3(0.0, 0.03, -0.02)],
	"glassesl": [1.26, Vector3(0.0, -0.01, 0.04)],
	"glassess": [1.26, Vector3(0.0, -0.03, 0.02)],
}
## Bows, hearts, crowns, and other hats that leave a sheep's big front curl showing.
const _LIGHT_HATS: Array[int] = [103, 106, 107, 108, 109, 116, 118, 120, 130, 131, 132, 133, 134, 147, 148, 166, 169, 175, 198, 1002, 1007, 1012]


func _accessory_xform(item: Dictionary, key: String) -> Transform3D:
	var book := _accessory_catalog()
	var slot := String(item.get("slot", ""))
	var extra: Dictionary = book.get(slot + "_extra", {})
	var special: Dictionary = extra.get(str(int(item.get("index", 0))), {})
	# The sheep's and the frog's heads are built on the bear's, so they wear things the same way.
	var sheep := key.begins_with("w")
	var frog := key.begins_with("g")
	if sheep or frog:
		key = "b" + key.substr(1)
	var cells: Array = special.get(key, [])
	if cells.is_empty():
		var base: Dictionary = book.get(slot, {})
		cells = base.get(key, [])
	if cells.size() < 16:
		return Transform3D.IDENTITY
	var worn := _cells_to_xform(cells)
	if sheep and slot == "hat":
		# A hat sits up on the wool instead of down on the skull.
		worn = Transform3D(worn.basis.scaled(Vector3.ONE * _WOOL_HAT), worn.origin + _WOOL_LIFT)
	if frog and _FROG_FIT.has(slot + key.substr(1)):
		var fit: Array = _FROG_FIT[slot + key.substr(1)]
		worn = Transform3D(worn.basis.scaled(Vector3.ONE * float(fit[0])), worn.origin + (fit[1] as Vector3))
	# Something flat stands on top of the head instead of around it.
	if item.has("lift"):
		worn = worn.translated_local(Vector3(0.0, 0.0, float(item["lift"])))
	return worn


func _cells_to_xform(cells: Array) -> Transform3D:
	var the_basis := Basis(
		Vector3(float(cells[0]), float(cells[1]), float(cells[2])),
		Vector3(float(cells[4]), float(cells[5]), float(cells[6])),
		Vector3(float(cells[8]), float(cells[9]), float(cells[10]))
	)
	return Transform3D(the_basis, Vector3(float(cells[12]), float(cells[13]), float(cells[14])))


func _retint_accessory(node: Node, texture: Texture2D) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var found := texture
		if found == null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			var material := mesh.mesh.surface_get_material(0)
			if material is BaseMaterial3D:
				found = (material as BaseMaterial3D).albedo_texture
		var paint := _body_material(found, Color.WHITE, 0.0)
		paint.set_shader_parameter("clear_parts", clear_parts(mesh))
		mesh.material_override = paint
	for child in node.get_children():
		_retint_accessory(child, texture)


## For the shader's clear_parts. The model itself says whether its picture is clear in places: the
## lenses of glasses, the gaps in a tiara, the edge of a straw hat. One that fades instead of being
## cut out loses more, or the slats of the Mini Blinds would close over the eyes from a few steps away.
static func clear_parts(mesh: MeshInstance3D) -> float:
	if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
		return 0.0
	var own := mesh.mesh.surface_get_material(0) as BaseMaterial3D
	if own == null or own.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		return 0.0
	return 0.5 if own.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.75


func _paint_shoes(body: Node, item: Dictionary) -> void:
	var path := String(item.get("texture", ""))
	if _style.legs == "l" and String(item.get("long_texture", "")) != "":
		path = String(item.get("long_texture", ""))
	var texture := _mapped(path)
	if texture == null:
		return
	var mesh := _find(body, _shoe_mesh) as MeshInstance3D
	if mesh == null:
		mesh = _add_far_shoes(body)
	if mesh != null:
		mesh.material_override = _body_material(texture, Color.WHITE, 0.0)
		# The plain paint underneath is never seen again. Left there, it goes before its mesh
		# when the Toon is freed, and the renderer complains.
		for surface in mesh.get_surface_override_material_count():
			mesh.set_surface_override_material(surface, null)


## The far leg models were made without their shoes. This puts the worn pair beside the feet.
func _add_far_shoes(body: Node) -> MeshInstance3D:
	var feet := _find(body, "feet") as MeshInstance3D
	var legs := "legs_%s_%s" % [_style.legs, body.name]
	var key := "%s:%s" % [legs, _shoe_mesh]
	if feet == null:
		return null
	if not _far_shoes.has(key):
		var surfaces := _shoe_surfaces(legs, "idle")
		if surfaces.is_empty():
			return null
		_SHOE_RIG.fill(surfaces[0], 0)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = surfaces[0]["frames"][0]
		arrays[Mesh.ARRAY_NORMAL] = _frame_normals(surfaces[0], 0, _shoe_mesh)
		arrays[Mesh.ARRAY_TEX_UV] = surfaces[0]["uv"]
		var standing := ArrayMesh.new()
		standing.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_far_shoes[key] = standing
	var mesh := MeshInstance3D.new()
	mesh.name = _shoe_mesh
	mesh.mesh = _far_shoes[key]
	mesh.transform = feet.transform
	mesh.cast_shadow = feet.cast_shadow
	mesh.layers = int(_saved_layers.get(feet, feet.layers))
	feet.get_parent().add_child(mesh)
	if _ghost_local:
		_ghost_visuals(mesh, true)
	return mesh


func _set_named_visible(body: Node, prefix: String, shown: bool) -> void:
	for node in body.find_children("*", "MeshInstance3D", true, false):
		if String(node.name).begins_with(prefix):
			node.visible = shown


func _sync_shoes(clips: Array) -> void:
	var want := "feet"
	if _shoe_mesh != "":
		want = _shoe_mesh
		# Feet that move and shoes that do not would come apart. No shipped clip does that.
		for clip: Dictionary in clips:
			if clip.has("shoe"):
				want = _shoe_mesh
				break
			if clip.has("feet"):
				want = "feet"
	if want == _shoe_shown:
		return
	_shoe_shown = want
	_set_named_visible(self, "feet", want == "feet")
	for the_name in _SHOE_RIG.NAMES:
		_set_named_visible(self, the_name, the_name == want)


func _adopt_shoe_clips() -> void:
	if _style == null:
		return
	var near := _kept_node(_lod_roots.get(1000))
	_adopt_shoe(near, _walk_clips, "walk")
	_adopt_shoe(near, _idle_clips, "idle")
	for suffix in _extra.keys():
		_adopt_shoe(near, (_extra[suffix] as Dictionary).get("clips", []), String(suffix))
	for key in _far_clips.keys():
		var label := String(key).split(":")
		_adopt_shoe(_kept_node(_lod_roots.get(int(label[0]))), (_far_clips[key] as Dictionary).get("clips", []), label[1], int(label[0]))


## Gives a clip the shoes that are worn now and takes out the ones from before.
func _adopt_shoe(body: Node, clips: Array, suffix: String, lod: int = 1000) -> void:
	var has_feet := false
	for index in range(clips.size() - 1, -1, -1):
		var clip: Dictionary = clips[index]
		has_feet = has_feet or clip.has("feet")
		if clip.has("shoe"):
			var old := _kept_mesh(clip["instance"])
			if old != null:
				old.mesh = clip["original"]
			clips.remove_at(index)
	if _shoe_mesh == "" or not has_feet:
		return
	var shoe := _find(body, _shoe_mesh) as MeshInstance3D
	if shoe == null:
		return
	var surfaces := _shoe_surfaces("legs_%s" % _style.legs if lod == 1000 else "legs_%s_%d" % [_style.legs, lod], suffix)
	if surfaces.is_empty():
		return
	clips.append({
		"instance": shoe,
		"original": _rest_mesh(shoe),
		"surfaces": surfaces,
		"shoe": true,
	})


## The worn shoes in one leg clip. A few clips were saved with them. The rest get them from the
## feet and legs in the same clip, which are kept with it so every Toon with these legs shares them.
func _shoe_surfaces(legs: String, suffix: String) -> Array:
	var clip := _read_walk("%s%s.%s" % [_ANIMS, legs, suffix])
	var saved: Array = (clip.get("surfaces", {}) as Dictionary).get(_shoe_mesh, [])
	if not saved.is_empty():
		return saved
	var made: Dictionary = clip.get_or_add("shoes", {})
	if not made.has(_shoe_mesh):
		var source := _SHOE_RIG.source(legs, _shoe_mesh)
		made[_shoe_mesh] = _SHOE_RIG.surfaces(legs, _shoe_mesh, _read_walk("%s%s.%s" % [_ANIMS, source, suffix])) if source != "" else []
	return made[_shoe_mesh]


## Shoes that change on a Toon that holds still go straight to the pose the legs are in.
func _pose_shoes() -> void:
	var parts: Array = []
	for clip: Dictionary in _drawn.get("clips", []):
		if clip.has("shoe"):
			parts.append(clip)
		elif clip.has("feet"):
			var legs := _find((clip["instance"] as Node).get_parent(), "legs") as MeshInstance3D if _kept_mesh(clip.get("instance")) != null else null
			# Standing the way the model came, so the shoes are right as they are.
			if legs == null or legs.mesh == _rest_mesh(legs):
				return
			parts.append(clip)
	if not parts.is_empty():
		_pose_clip(parts, [], int(_drawn["frame"]), int(_drawn["following"]), float(_drawn["blend"]))


func _accessory_catalog() -> Dictionary:
	if not _accessory_book.is_empty():
		return _accessory_book
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/toons/accessories/catalog.json"))
	if parsed is Dictionary:
		_accessory_book = parsed
		(_accessory_book.get("items", {}) as Dictionary).merge(_BOARD_ITEMS.accessories())
	return _accessory_book


func _kept_mesh(value: Variant) -> MeshInstance3D:
	if value != null and is_instance_valid(value) and value is MeshInstance3D:
		return value
	return null


func _kept_node(value: Variant) -> Node3D:
	if value != null and is_instance_valid(value) and value is Node3D:
		return value
	return null


## Every body clip is drawn here, so every change of clip eases into the next.
func _draw_pose(clip_name: String, drawn: Dictionary, frame: int, following: int, blend: float, smooth := false) -> void:
	var now := Engine.get_process_frames()
	if clip_name != _drawn_clip:
		# A pose nobody has seen yet is not worth easing out of. A portrait that
		# is posed and photographed in one frame has to show the last pose.
		if _drawn_clip != "" and _drawn_frame != now:
			_begin_fade()
		_drawn_clip = clip_name
		_drawn_frame = now
	if smooth:
		_pose_battle(drawn["clips"], drawn["joints"], frame, following, blend)
	else:
		_pose_clip(drawn["clips"], drawn["joints"], frame, following, blend)
	_drawn = {"clips": drawn["clips"], "joints": drawn["joints"], "frame": frame, "following": following, "blend": blend}
	if _fade_left <= 0.0:
		return
	var posed := {}
	for joint in drawn["joints"] as Array:
		posed[joint.get("node")] = true
	for held in _fade_joints:
		var node := _kept_node(held["node"])
		if node != null and posed.has(node):
			held["to"] = node.transform
	_show_fade()


## Remember where everything is right now, on its way out of the old clip.
func _begin_fade() -> void:
	var clips: Array = _drawn.get("clips", [])
	var weight := _fade_weight()
	var fading := {}
	for part in _fade_parts:
		fading[part["instance"]] = part["points"]
	var parts: Array = []
	for clip in clips:
		var instance := _kept_mesh(clip.get("instance"))
		var surfaces: Array = clip["surfaces"]
		if instance == null or surfaces.size() != 1 or (clip.has("feet") and _shoe_shown != "feet"):
			continue
		var surface: Dictionary = surfaces[0]
		var count := (surface["frames"] as Array).size()
		if count == 0:
			continue
		var amount := float(_drawn["blend"])
		if not _blends_in_shader(instance):
			amount = roundf(amount * float(_POSE_STEPS)) / float(_POSE_STEPS)
		var points: PackedVector3Array = surface["frames"][int(_drawn["frame"]) % count]
		var ahead: PackedVector3Array = surface["frames"][int(_drawn["following"]) % count]
		if amount > 0.001 and ahead.size() == points.size():
			# Not the cached steps. This is the exact pose on screen, used once.
			var between := PackedVector3Array()
			between.resize(points.size())
			for index in points.size():
				between[index] = points[index].lerp(ahead[index], amount)
			points = between
		# Interrupted halfway, as in a hop on the first step of a run.
		var older: Variant = fading.get(instance)
		if weight > 0.001 and older is PackedVector3Array and (older as PackedVector3Array).size() == points.size():
			var from: PackedVector3Array = older
			var mixed := PackedVector3Array()
			mixed.resize(points.size())
			for index in points.size():
				mixed[index] = points[index].lerp(from[index], weight)
			points = mixed
		parts.append({"instance": instance, "points": points, "texture": _fade_texture(points)})
	var turning := {}
	for held in _fade_joints:
		turning[held["node"]] = held["from"]
	# Worked out from the clip. A movie that just ended has already stood the
	# joints back up, so the nodes themselves may not show the old pose.
	var joints: Array = []
	for joint in _drawn.get("joints", []) as Array:
		var node := _kept_node(joint.get("node"))
		var count := (joint["frames"] as Array).size()
		if node == null or count == 0:
			continue
		var from := _joint_pose(joint, int(_drawn["frame"]) % count, int(_drawn["following"]) % count, float(_drawn["blend"]))
		if weight > 0.001 and turning.has(node):
			from = from.interpolate_with(turning[node], weight)
		joints.append({"node": node, "from": from, "to": node.transform})
	_end_fade()
	_fade_parts = parts
	_fade_joints = joints
	_fade_left = _FADE_SECONDS


static func _fade_texture(points: PackedVector3Array) -> ImageTexture:
	var rows := ceili(float(points.size()) / float(_FADE_ROW))
	var bytes := points.to_byte_array()
	bytes.resize(_FADE_ROW * rows * 12)
	return ImageTexture.create_from_image(Image.create_from_data(_FADE_ROW, rows, false, Image.FORMAT_RGBF, bytes))


func _fade_weight() -> float:
	return smoothstep(0.0, 1.0, clampf(_fade_left / _FADE_SECONDS, 0.0, 1.0))


func _tick_fade(delta: float) -> void:
	if _fade_left <= 0.0:
		return
	_fade_left -= delta
	if _fade_left <= 0.0:
		_end_fade()
		return
	_show_fade()


func _show_fade() -> void:
	var weight := _fade_weight()
	for part in _fade_parts:
		_write_fade(_kept_mesh(part["instance"]), part["texture"], weight)
	for held in _fade_joints:
		var node := _kept_node(held["node"])
		if node != null:
			node.transform = (held["to"] as Transform3D).interpolate_with(held["from"], weight)


func _end_fade() -> void:
	_fade_left = 0.0
	for part in _fade_parts:
		_write_fade(_kept_mesh(part["instance"]), null, 0.0)
	for held in _fade_joints:
		var node := _kept_node(held["node"])
		if node != null:
			node.transform = held["to"]
	_fade_parts = []
	_fade_joints = []


func _write_fade(instance: MeshInstance3D, texture: Texture2D, weight: float) -> void:
	if instance == null:
		return
	var materials: Array[Material] = [instance.material_override]
	for index in instance.get_surface_override_material_count():
		materials.append(instance.get_surface_override_material(index))
	for material in materials:
		var shader_mat := material as ShaderMaterial
		if shader_mat == null or not _is_body_shader(shader_mat):
			continue
		# Both every time. A shirt recolored mid-fade has a new material.
		shader_mat.set_shader_parameter("fade_from", texture)
		shader_mat.set_shader_parameter("fade_blend", weight)


func _pose_clip(clips: Array, joints: Array, frame: int, following: int, blend: float, steps: int = _POSE_STEPS) -> void:
	# The next baked frame is only a small step away, so the pose can meet it
	# without folding a leg. The pose is one of the cached fractions. Holding
	# the whole frame made the cycle pop, and rebuilding a mesh every draw
	# was the hitch. The body shader blends on every drawn frame, so only a part
	# without that shader uses the cached steps.
	var divisions := maxi(steps, 1)
	var step := 0
	if blend > 0.001:
		step = mini(int(round(blend * float(divisions))), divisions - 1)
	var amount := float(step) / float(divisions)
	var cache_key := divisions * 100000 + frame * divisions + step
	var posed_head: MeshInstance3D = null
	var built := false
	_sync_shoes(clips)
	for clip in clips:
		var instance := _kept_mesh(clip.get("instance"))
		# Nobody sees feet that are in shoes.
		if instance == null or (clip.has("feet") and _shoe_shown != "feet"):
			continue
		if _blends_in_shader(instance):
			var mixed := _battle_mesh(clip, frame, following)
			if mixed != null:
				if instance.mesh != mixed:
					instance.mesh = mixed
				_set_pose_blend(instance, clampf(blend, 0.0, 1.0))
				continue
		var cache: Dictionary = clip.get("posed_meshes", {})
		var posed: ArrayMesh = cache.get(cache_key) as ArrayMesh
		if posed == null:
			posed = _mesh_for_frame(clip, frame, amount, divisions)
			if posed == null:
				continue
			cache[cache_key] = posed
			clip["posed_meshes"] = cache
			built = true
		if posed == null:
			continue
		if instance.mesh != posed:
			instance.mesh = posed
		# A battle pose may have left the mix up. Walk frames have no next pose.
		_set_pose_blend(instance, 0.0)
		if String(instance.name).begins_with("head"):
			posed_head = instance
	if built and posed_head != null:
		var host: Node = posed_head
		while host.get_parent() != null and host.get_parent() != self:
			host = host.get_parent()
		_unify_forehead(host)
		for clip in clips:
			var instance := _kept_mesh(clip.get("instance"))
			if instance == null or not is_instance_valid(instance.mesh) or not (instance.mesh is ArrayMesh):
				continue
			if _blends_in_shader(instance):
				continue
			var cache: Dictionary = clip.get("posed_meshes", {})
			cache[cache_key] = instance.mesh
			clip["posed_meshes"] = cache
	for joint in joints:
		var node := _kept_node(joint.get("node"))
		if node == null:
			continue
		var frames: Array = joint["frames"]
		if frames.is_empty():
			continue
		var count := frames.size()
		var shown := frame % count
		var nxt := (shown + 1) % count
		node.transform = _joint_pose(joint, shown, nxt, clampf(blend, 0.0, 1.0))
	_seat_hands(joints)


## True when every material on this part can slide between two poses itself.
## A head is left out, because its forehead is matched up on the finished mesh.
func _blends_in_shader(instance: MeshInstance3D) -> bool:
	if String(instance.name).begins_with("head"):
		return false
	if instance.material_override != null:
		return _is_body_shader(instance.material_override)
	var count := instance.get_surface_override_material_count()
	for index in count:
		if not _is_body_shader(instance.get_surface_override_material(index)):
			return false
	return count > 0


func _is_body_shader(material: Material) -> bool:
	var shader_mat := material as ShaderMaterial
	return shader_mat != null and (shader_mat.shader == _BODY_SHADER or shader_mat.shader == _BODY_GHOST or shader_mat.shader == _BODY_VIRTUAL)


## One mesh holds this frame and the next. pose_blend slides between them.
func _pose_battle(clips: Array, joints: Array, frame: int, following: int, blend: float) -> void:
	var amount := clampf(blend, 0.0, 1.0)
	_sync_shoes(clips)
	for clip in clips:
		var instance := _kept_mesh(clip.get("instance"))
		if instance == null or (clip.has("feet") and _shoe_shown != "feet"):
			continue
		var posed := _battle_mesh(clip, frame, following)
		if posed != null and instance.mesh != posed:
			instance.mesh = posed
		_set_pose_blend(instance, amount)
	for joint in joints:
		var node := _kept_node(joint.get("node"))
		if node == null:
			continue
		var frames: Array = joint["frames"]
		if frames.is_empty():
			continue
		var count := frames.size()
		var shown := frame % count
		node.transform = _joint_pose(joint, shown, (shown + 1) % count, amount)
	_seat_hands(joints)


func _battle_mesh(clip: Dictionary, frame: int, following: int) -> ArrayMesh:
	var instance := _kept_mesh(clip.get("instance"))
	var source: Variant = clip.get("original")
	if instance == null or not is_instance_valid(source) or not (source is Mesh):
		return null
	var original := source as Mesh
	var cache: Dictionary = clip.get("blend_meshes", {})
	var key := frame * 10000 + following
	var cached: ArrayMesh = cache.get(key) as ArrayMesh
	if cached != null and cached.get_surface_count() > 0:
		return cached
	var surfaces: Array = clip["surfaces"]
	var posed := ArrayMesh.new()
	var part := String(instance.name)
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	for surface_index in surfaces.size():
		var surface: Dictionary = surfaces[surface_index]
		var frames: Array = surface["frames"]
		if frames.is_empty():
			continue
		var frame_index := frame % frames.size()
		var next_index := following % frames.size()
		if surface.has("shoe"):
			_SHOE_RIG.fill(surface, frame_index)
			_SHOE_RIG.fill(surface, next_index)
		var positions: PackedVector3Array = frames[frame_index]
		var next_positions: PackedVector3Array = frames[next_index]
		if positions.size() != next_positions.size() or positions.is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		arrays[Mesh.ARRAY_NORMAL] = _frame_normals(surface, frame_index, part)
		var uvs: PackedVector2Array = surface["uv"]
		if uvs.size() == positions.size():
			arrays[Mesh.ARRAY_TEX_UV] = uvs
		if surface_index < original.get_surface_count():
			var colors := _colors_of(clip, original, surface_index, positions.size())
			if colors.size() == positions.size():
				arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_CUSTOM0] = _pose_rgba(next_positions)
		arrays[Mesh.ARRAY_TANGENT] = _pose_tangents(_frame_normals(surface, next_index, part))
		posed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		if surface_index < original.get_surface_count():
			posed.surface_set_material(surface_index, original.surface_get_material(surface_index))
	if posed.get_surface_count() == 0:
		return null
	cache[key] = posed
	clip["blend_meshes"] = cache
	return posed


func _set_pose_blend(instance: MeshInstance3D, amount: float) -> void:
	_write_pose_blend(instance.material_override, amount)
	var mesh := instance.mesh
	if mesh == null:
		return
	for index in mesh.get_surface_count():
		_write_pose_blend(instance.get_surface_override_material(index), amount)


func _write_pose_blend(material: Material, amount: float) -> void:
	if _is_body_shader(material):
		(material as ShaderMaterial).set_shader_parameter("pose_blend", amount)


static func _pose_rgba(points: PackedVector3Array) -> PackedFloat32Array:
	var packed := PackedFloat32Array()
	packed.resize(points.size() * 4)
	var at := 0
	for point in points:
		packed[at] = point.x
		packed[at + 1] = point.y
		packed[at + 2] = point.z
		packed[at + 3] = 0.0
		at += 4
	return packed


static func _pose_tangents(normals: PackedVector3Array) -> PackedFloat32Array:
	var packed := PackedFloat32Array()
	packed.resize(normals.size() * 4)
	var at := 0
	for normal in normals:
		packed[at] = normal.x
		packed[at + 1] = normal.y
		packed[at + 2] = normal.z
		packed[at + 3] = 1.0
		at += 4
	return packed


func _mesh_for_frame(clip: Dictionary, frame: int, amount: float, steps: int = _POSE_STEPS) -> ArrayMesh:
	var instance := _kept_mesh(clip.get("instance"))
	var source: Variant = clip.get("original")
	if instance == null or not is_instance_valid(source) or not (source is Mesh):
		return null
	var original := source as Mesh
	var surfaces: Array = clip["surfaces"]
	var posed := ArrayMesh.new()
	var part := String(instance.name)
	for surface_index in surfaces.size():
		var surface: Dictionary = surfaces[surface_index]
		var frames: Array = surface["frames"]
		if frames.is_empty():
			continue
		var frame_index := frame % frames.size()
		var next_index := (frame_index + 1) % frames.size()
		if surface.has("shoe"):
			_SHOE_RIG.fill(surface, frame_index)
			_SHOE_RIG.fill(surface, next_index)
		var positions := _blend_positions(surface, frame_index, next_index, amount, steps)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		arrays[Mesh.ARRAY_NORMAL] = _blend_normals(surface, frame_index, next_index, amount, part)
		var uvs: PackedVector2Array = surface["uv"]
		if uvs.size() == positions.size():
			arrays[Mesh.ARRAY_TEX_UV] = uvs
		if surface_index < original.get_surface_count():
			var colors := _colors_of(clip, original, surface_index, positions.size())
			if colors.size() == positions.size():
				arrays[Mesh.ARRAY_COLOR] = colors
		posed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if surface_index < original.get_surface_count():
			posed.surface_set_material(surface_index, original.surface_get_material(surface_index))
	if posed.get_surface_count() == 0:
		return null
	return posed


func _joint_pose(joint: Dictionary, frame: int, following: int, blend: float) -> Transform3D:
	# Same fraction as the body meshes, so the hip does not lag the legs.
	var frames: Array = joint["frames"]
	var posed: Transform3D = frames[frame]
	if blend > 0.001:
		var nxt: Transform3D = frames[following]
		# Copes with a joint whose axes drifted a hair off unit length.
		posed = posed.interpolate_with(nxt, blend)
	# The standing joint came from the glTF importer. Apply only the change from
	# that pose to the walk frame, so the hips and head are not twisted into the clothes.
	var bind: Transform3D = joint["bind"]
	var rest: Transform3D = joint["rest"]
	return rest * bind.affine_inverse() * posed


func _frame_normals(surface: Dictionary, frame: int, part: String) -> PackedVector3Array:
	var frames: Array = surface["frames"]
	var cached: Array = surface.get("normals", [])
	if cached.size() != frames.size():
		cached = []
		cached.resize(frames.size())
		surface["normals"] = cached
	var found: Variant = cached[frame]
	if found is PackedVector3Array:
		return found
	var positions: PackedVector3Array = frames[frame]
	var normals := _smooth_normals(positions, part.begins_with("ears"))
	cached[frame] = normals
	return normals


func _blend_positions(surface: Dictionary, frame: int, following: int, amount: float, steps: int = _POSE_STEPS) -> PackedVector3Array:
	var frames: Array = surface["frames"]
	var current: PackedVector3Array = frames[frame]
	if amount <= 0.001 or following == frame:
		return current
	var stored: Dictionary = surface.get("blend_pos", {})
	var divisions := maxi(steps, 1)
	var key := divisions * 100000 + frame * divisions + int(round(amount * float(divisions)))
	var found: Variant = stored.get(key)
	if found is PackedVector3Array:
		return found
	var nxt: PackedVector3Array = frames[following]
	var mixed := PackedVector3Array()
	mixed.resize(current.size())
	for index in current.size():
		mixed[index] = current[index].lerp(nxt[index], amount)
	stored[key] = mixed
	surface["blend_pos"] = stored
	return mixed


func _blend_normals(surface: Dictionary, frame: int, following: int, amount: float, part: String) -> PackedVector3Array:
	var current := _frame_normals(surface, frame, part)
	if amount <= 0.001 or following == frame:
		return current
	var nxt := _frame_normals(surface, following, part)
	if nxt.size() != current.size():
		return current
	var mixed := PackedVector3Array()
	mixed.resize(current.size())
	for index in current.size():
		var normal := current[index].lerp(nxt[index], amount)
		mixed[index] = normal.normalized() if normal.length_squared() > 0.000001 else current[index]
	return mixed


func _restore_posed_meshes() -> void:
	_restore_clip(_walk_clips, _walk_joints)
	_restore_clip(_idle_clips, _idle_joints)
	for bank in _extra.values():
		_restore_clip(bank["clips"], bank["joints"])


func _restore_clip(clips: Array, joints: Array) -> void:
	# The standing mesh orders its corners differently. No fade may reach it.
	_end_fade()
	for clip in clips:
		var instance := _kept_mesh(clip.get("instance"))
		var source: Variant = clip.get("original")
		if instance != null and is_instance_valid(source) and source is Mesh:
			instance.mesh = source
			_set_pose_blend(instance, 0.0)
	for joint in joints:
		var node := _kept_node(joint.get("node"))
		if node != null:
			node.transform = joint["rest"]


func _instance(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Node3D


## Every body the Toon has, near and far, has a shadow of its own.
func show_shadow(shown: bool) -> void:
	for shadow: Node in find_children("drop_shadow", "MeshInstance3D", true, false):
		(shadow as Node3D).visible = shown


## phase_3 drop_shadow on joint_shadow. The card is 8 units, scaled to 0.4,
## black at half strength, and it lies flat in the Z-up leg space.
func _add_shadow(root: Node = null) -> void:
	var host: Node = self if root == null else root
	var joint := _find(host, "joint_shadow")
	if joint == null:
		return
	var mesh := QuadMesh.new()
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.size = Vector2(3.2, 3.2)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.0, 0.0, 0.0, 0.5)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var texture := load("res://assets/neighborhoods/toontown_central/props/drop_shadow.png") as Texture2D
	if texture:
		material.albedo_texture = texture
	var shadow := MeshInstance3D.new()
	shadow.name = "drop_shadow"
	shadow.mesh = mesh
	shadow.material_override = material
	shadow.position = Vector3(0.0, 0.0, 0.05)
	joint.add_child(shadow)


## ~ghost. The local player keeps a see-through toon. Anyone else does not
## draw it: pass local_player false for a replicated avatar, or omit
## LOCAL_GHOST_LAYER from that camera's cull mask.
func set_ghost_mode(enabled: bool, local_player: bool) -> void:
	ghost_mode = enabled
	if enabled and not local_player:
		_ghost_local = false
		_show_ghost_body(false)
		visible = false
		return
	visible = true
	_ghost_local = enabled
	_show_ghost_body(enabled)


func _show_ghost_body(enabled: bool) -> void:
	_ghost_visuals(self, enabled)
	if not enabled:
		_saved_layers.clear()
		wear_effect_again()


func _ghost_visuals(node: Node, enabled: bool) -> void:
	if node is GeometryInstance3D:
		var visual := node as GeometryInstance3D
		if enabled:
			if not _saved_layers.has(visual):
				_saved_layers[visual] = visual.layers
			visual.layers = LOCAL_GHOST_LAYER
		elif _saved_layers.has(visual):
			visual.layers = int(_saved_layers[visual])
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		_ghost_shadow(mesh, enabled)
		if mesh.material_override != null:
			_ghost_shader(mesh.material_override, enabled)
		if mesh.mesh != null:
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_surface_override_material(surface)
				if material != null:
					_ghost_shader(material, enabled)
	for child in node.get_children():
		_ghost_visuals(child, enabled)


func _ghost_shadow(mesh: MeshInstance3D, enabled: bool) -> void:
	if mesh.name != "drop_shadow" or not (mesh.material_override is StandardMaterial3D):
		return
	var material := mesh.material_override as StandardMaterial3D
	if enabled:
		if not mesh.has_meta("solid_shadow"):
			mesh.set_meta("solid_shadow", material.albedo_color.a)
		var faded := material.albedo_color
		faded.a = float(mesh.get_meta("solid_shadow")) * _GHOST_ALPHA
		material.albedo_color = faded
	elif mesh.has_meta("solid_shadow"):
		var solid := material.albedo_color
		solid.a = float(mesh.get_meta("solid_shadow"))
		material.albedo_color = solid
		mesh.remove_meta("solid_shadow")


func _ghost_shader(material: Material, enabled: bool) -> void:
	var shader_mat := material as ShaderMaterial
	if shader_mat == null or shader_mat.shader == null:
		return
	var path := shader_mat.shader.resource_path
	var face := path.contains("toon_face")
	var body := path.contains("toon_body")
	if not face and not body:
		return
	if enabled:
		shader_mat.shader = _FACE_GHOST if face else _BODY_GHOST
		shader_mat.set_shader_parameter("ghost_alpha", _GHOST_ALPHA)
	elif path.contains("_ghost"):
		shader_mat.shader = _FACE_SHADER if face else _BODY_SHADER


## Color and clothes only. The meshes and the idle clip stay where they are,
## so Make a Toon can change an option without dropping into the bind pose.
## Puts on new clothes. A skirt is another body, so the Toon is built again for one.
func change_clothes(style: ToonStyle, worn: Dictionary) -> void:
	if style.torso == _built_torso:
		recolor(style)
	else:
		var reading := _book_phase in ["open", "read"]
		show_style(style)
		if reading:
			open_shticker()
			_book_phase = "read"
	wear_accessories(worn)


func recolor(style: ToonStyle) -> void:
	_style = style
	_recolor(self)


func _recolor(node: Node) -> void:
	if node is MeshInstance3D and _style != null:
		var mesh := node as MeshInstance3D
		var material := mesh.material_override as ShaderMaterial
		if material != null:
			var part := _part_name(mesh)
			var color := Color.WHITE
			var texture: Texture2D = null
			var paint := false
			if part == "hands":
				paint_gloves(material, _style, _own_picture(mesh))
			elif part == "arms" or part == "neck":
				color = _style.painted_color("arm")
				texture = _own_picture(mesh)
				paint = true
			elif part == "legs" or part == "feet":
				color = _style.painted_color("leg")
				texture = _own_picture(mesh)
				paint = true
			elif part.begins_with("ears"):
				color = Color.BLACK if _style.species() == "d" else _style.painted_color("head")
				texture = _own_picture(mesh)
				paint = true
			elif part.begins_with("head"):
				color = _style.painted_color("head")
				texture = _own_picture(mesh)
				paint = true
			elif part == "torso-top":
				color = ToonStyle.clothes_color(_style.top_color)
				texture = _shirt_texture(_style)
				paint = true
			elif part == "sleeves":
				color = ToonStyle.clothes_color(_style.top_color)
				texture = _sleeve_texture(_style)
				paint = true
			elif part.begins_with("torso-bot"):
				color = ToonStyle.clothes_color(_style.bot_color)
				if part.ends_with("cap"):
					color = color.darkened(0.35)
				texture = _bottom_texture(_style)
				paint = true
			if paint:
				material.set_shader_parameter("albedo_color", color)
				material.set_shader_parameter("use_albedo_texture", 1.0 if texture else 0.0)
				if texture:
					material.set_shader_parameter("albedo_texture", texture)
	for child in node.get_children():
		_recolor(child)


## Other gloves and nothing else. The Toon keeps standing the way it was.
func change_gloves(style: ToonStyle) -> void:
	_style = style
	repaint_gloves(style)


## Shows these gloves on the hands without making them the Toon's own, so a color can be tried
## while it is still being picked. recolor puts the Toon's own back.
func repaint_gloves(style: ToonStyle) -> void:
	for mesh in painted_meshes():
		var material := mesh.material_override as ShaderMaterial
		if material != null and _part_name(mesh) == "hands":
			paint_gloves(material, style, _own_picture(mesh))


## Paints one hands mesh with the gloves of this look. own_picture is the gray picture the hands
## came with, which is what Classic gloves show. All of it is set every time, so nothing of the
## last pair stays behind. A pair whose pictures are not there yet is Classic in its main color.
static func paint_gloves(material: ShaderMaterial, style: ToonStyle, own_picture: Texture2D) -> void:
	var pictures: Array[Texture2D] = []
	for path in _GLOVE_BOOK.files(style.glove):
		var picture := _LOAD_AHEAD.take(path) as Texture2D
		if picture == null:
			pictures.clear()
			break
		pictures.append(picture)
	var custom := pictures.size() >= 2
	# One picture by itself is finished, and none of it takes a color.
	var finished := pictures.size() == 1
	var paint := pictures[0] if custom or finished else own_picture
	var emblem := pictures[2] if pictures.size() > 2 else null
	var effect := float(_GLOVE_BOOK.EFFECTS.get(_GLOVE_BOOK.by_design(style.glove).get("effect", ""), 0.0)) if custom else 0.0
	material.set_shader_parameter("albedo_color", Color.WHITE if finished else style.painted_color("glove"))
	material.set_shader_parameter("use_albedo_texture", 1.0 if paint != null else 0.0)
	material.set_shader_parameter("albedo_texture", paint)
	material.set_shader_parameter("glove", 1.0 if custom else 0.0)
	material.set_shader_parameter("glove_trim", style.painted_color("glove_trim") if custom else Color.WHITE)
	material.set_shader_parameter("glove_mask", pictures[1] if custom else null)
	material.set_shader_parameter("glove_emblem", emblem)
	material.set_shader_parameter("glove_has_emblem", 1.0 if emblem != null else 0.0)
	material.set_shader_parameter("glove_effect", effect)


func _paint(node: Node, style: ToonStyle) -> void:
	if String(node.name) == "eyelashes":
		node.visible = style.gender == "f"
	if node is MeshInstance3D:
		_paint_mesh(node as MeshInstance3D, style)
	for child in node.get_children():
		_paint(child, style)


func _paint_mesh(mesh: MeshInstance3D, style: ToonStyle) -> void:
	var part := _part_name(mesh)
	var face := _face_kind(part)
	if face != "":
		_apply_face(mesh, style, face)
		return
	var color := Color.WHITE
	var texture: Texture2D = null
	if part == "hands":
		var gloves := _body_material(null, color, 0.0)
		paint_gloves(gloves, style, _own_picture(mesh))
		mesh.material_override = gloves
		return
	elif part == "arms" or part == "neck":
		color = style.painted_color("arm")
		texture = _own_picture(mesh)
	elif part == "legs" or part == "feet":
		color = style.painted_color("leg")
		texture = _own_picture(mesh)
	elif part.begins_with("muzzle"):
		# The snout keeps the normals it was exported with. Rebuilding them from
		# the snout's own center points the two halves apart and draws a seam.
		_painted_surface(mesh, 0.0)
		return
	elif part == "nose":
		_painted_surface(mesh, 0.004)
		return
	elif part.begins_with("ears"):
		# Dogs keep the black ears from the model. Other species take the head color.
		# Ears are a thin shell. The two sides share corners, so a single averaged
		# normal cancels and every triangle shades on its own.
		_smooth_sides(mesh)
		color = Color.BLACK if style.species() == "d" else style.painted_color("head")
		texture = _own_picture(mesh)
	elif part.begins_with("wool") or part.begins_with("curl"):
		# A sheep's wool is a pale puff of its own color.
		color = style.painted_color("head").lerp(Color.WHITE, 0.72)
	elif part.begins_with("head"):
		color = style.painted_color("head")
		texture = _own_picture(mesh)
	elif part == "torso-top":
		color = ToonStyle.clothes_color(style.top_color)
		texture = _shirt_texture(style)
	elif part == "sleeves":
		color = ToonStyle.clothes_color(style.top_color)
		texture = _sleeve_texture(style)
	elif part.begins_with("torso-bot"):
		color = ToonStyle.clothes_color(style.bot_color)
		if part.ends_with("cap"):
			color = color.darkened(0.35)
		texture = _bottom_texture(style)
	else:
		_shade_existing(mesh)
		return
	# Clothes are a shell over the body so the body underneath cannot show through.
	var shell := 0.0
	if part == "torso-top" or part == "sleeves" or part.begins_with("torso-bot"):
		shell = 0.06
	mesh.material_override = _body_material(texture, color, shell)


## The gray picture this part came with. The colors multiply it, and it holds
## the only shading the original ever had: soft edges, fingers and elbows.
func _own_picture(mesh: MeshInstance3D) -> Texture2D:
	if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
		return null
	var paint := mesh.mesh.surface_get_material(0) as BaseMaterial3D
	return null if paint == null else paint.albedo_texture


func _mapped(path: String) -> Texture2D:
	if path == "":
		return null
	return load(path) as Texture2D


func _shirt_texture(style: ToonStyle) -> Texture2D:
	var mapped := _mapped(style.top_map)
	if mapped != null:
		return mapped
	return _SHIRT[clampi(style.top_tex, 0, _SHIRT.size() - 1)]


func _sleeve_texture(style: ToonStyle) -> Texture2D:
	var mapped := _mapped(style.sleeve_map)
	if mapped != null:
		return mapped
	return _SLEEVE[clampi(style.top_tex, 0, _SLEEVE.size() - 1)]


func _bottom_texture(style: ToonStyle) -> Texture2D:
	var mapped := _mapped(style.bottom_map)
	if mapped != null:
		return mapped
	if style.wears_skirt():
		return _SKIRT
	if style.bot_tex == 1:
		return _SHORTS[1]
	# BoyShorts index 2 is desat_shorts_4. Make a Toon stays on 0 and 1.
	if style.bot_tex == 2:
		return _SHORTS[2]
	return _SHORTS[0]


func _part_name(mesh: MeshInstance3D) -> String:
	var part := String(mesh.name)
	var parent := mesh.get_parent()
	# Pupil cards are unnamed meshes. A second card is renamed node2 on import.
	if parent and _is_pupil_joint(String(parent.name)):
		return String(parent.name)
	if part == "node" or part.is_empty():
		# Mouse noses are an unnamed mesh under the head. Pupils already returned above.
		if parent and String(parent.name).to_lower().contains("head"):
			return "nose"
		if parent:
			part = String(parent.name)
	# The farthest model has a mesh for each hand, and the importer calls the second one hands2.
	if _same_part(part, "hands"):
		return "hands"
	return part


func _face_kind(part: String) -> String:
	# Muzzle and nose are lit with the head. Only the eye cards stay flat.
	if part.begins_with("eyes"):
		return "eyes"
	if part == "eyelashes" or part.begins_with("eyelash"):
		return "lashes"
	if part.contains("pupil"):
		return "pupil"
	return ""


func _apply_face(mesh: MeshInstance3D, style: ToonStyle, kind: String) -> void:
	var source := mesh.mesh
	if source == null:
		return
	# The cards already sit on the face. Pushing them along the normal opened a
	# gap. They stay in the opaque pass (alpha scissor). Writing DEPTH to fake
	# that gap drops the cards in the compatibility renderer, so the eyes vanish.
	# Alpha blending sorted those cards behind the head and left holes in the face.
	var scissor := 0.0
	var push := 0.0
	match kind:
		"muzzle":
			push = 0.001
		"nose":
			push = 0.0015
		"eyes":
			scissor = 0.5
		"pupil":
			scissor = 0.5
		"lashes":
			scissor = 0.5
	mesh.material_override = null
	for surface in source.get_surface_count():
		var texture: Texture2D = null
		var color := Color.WHITE
		if kind == "front":
			color = style.painted_color("head")
			texture = _own_picture(mesh)
		else:
			var made := source.surface_get_material(surface)
			if made is BaseMaterial3D:
				var standard := made as BaseMaterial3D
				texture = standard.albedo_texture
				color = standard.albedo_color
		# The blink swaps in a plain image. The open sheet has to be one too, or the
		# sclera's alpha does not survive and the fur shows through the eye.
		if kind == "eyes" or kind == "pupil" or kind == "lashes":
			texture = _raw_face_texture(texture)
		if kind == "eyes" and texture:
			# The open sheet stays on the mesh. Putting it back onto a material
			# that already showed the closed lids does not stick in this renderer.
			mesh.set_meta(&"open_eye", texture)
			mesh.set_meta(&"eye_color", color)
		var material := _face_material(texture, color, scissor, push)
		if kind == "pupil":
			# ToonHead draws the pupils in front of the eyes, so a glance never sinks one.
			material.set_shader_parameter("view_pull", _PUPIL_PULL)
		mesh.set_surface_override_material(surface, material)


static var _raw_face_textures: Dictionary = {}


func _raw_face_texture(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var path := texture.resource_path
	if path.is_empty():
		return texture
	if _raw_face_textures.has(path):
		return _raw_face_textures[path] as Texture2D
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return texture
	var image := Image.new()
	if image.load_png_from_buffer(bytes) != OK:
		return texture
	var raw := ImageTexture.create_from_image(image)
	_raw_face_textures[path] = raw
	return raw


func _face_material(texture: Texture2D, color: Color, scissor: float, push: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = _FACE_GHOST if _ghost_local else _FACE_SHADER
	material.set_shader_parameter("albedo_color", color)
	material.set_shader_parameter("scissor_threshold", scissor)
	material.set_shader_parameter("surface_push", push)
	material.set_shader_parameter("use_albedo_texture", 1.0 if texture else 0.0)
	if texture:
		material.set_shader_parameter("albedo_texture", texture)
	if _ghost_local:
		material.set_shader_parameter("ghost_alpha", _GHOST_ALPHA)
	if _cheesy != null:
		_cheesy.fit(material, true)
	return material


func _shade_existing(mesh: MeshInstance3D) -> void:
	var source := mesh.mesh
	if source == null:
		return
	for surface in source.get_surface_count():
		var texture: Texture2D = null
		var color := Color.WHITE
		var material := source.surface_get_material(surface)
		if material is BaseMaterial3D:
			var standard := material as BaseMaterial3D
			texture = standard.albedo_texture
			color = standard.albedo_color
		mesh.set_surface_override_material(surface, _body_material(texture, color, 0.0))


func _painted_surface(mesh: MeshInstance3D, shell: float) -> void:
	var source := mesh.mesh
	if source == null or source.get_surface_count() == 0:
		return
	var texture: Texture2D = null
	var color := Color.WHITE
	var material := source.surface_get_material(0)
	if material is BaseMaterial3D:
		var standard := material as BaseMaterial3D
		texture = standard.albedo_texture
		color = standard.albedo_color
	mesh.material_override = _body_material(texture, color, shell)


func _body_material(texture: Texture2D, color: Color, shell: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = _BODY_GHOST if _ghost_local else _BODY_SHADER
	material.set_shader_parameter("albedo_color", color)
	material.set_shader_parameter("shell", shell)
	material.set_shader_parameter("use_albedo_texture", 1.0 if texture else 0.0)
	if texture:
		material.set_shader_parameter("albedo_texture", texture)
	if _ghost_local:
		material.set_shader_parameter("ghost_alpha", _GHOST_ALPHA)
	if _cheesy != null:
		_cheesy.fit(material, false)
	return material


func _smooth_normals(positions: PackedVector3Array, split_back: bool = false) -> PackedVector3Array:
	if not split_back:
		return _smooth_closed(positions)
	var normals := PackedVector3Array()
	normals.resize(positions.size())
	var faces: Array[Vector3] = []
	var groups := {}
	var tri_count := positions.size() / 3
	faces.resize(tri_count)
	for tri in tri_count:
		var face := (positions[tri * 3 + 1] - positions[tri * 3]).cross(positions[tri * 3 + 2] - positions[tri * 3])
		face = face.normalized() if face.length_squared() > 0.0000001 else Vector3.FORWARD
		faces[tri] = face
		for corner in 3:
			normals[tri * 3 + corner] = face
			var point := positions[tri * 3 + corner]
			var key := Vector3i(roundi(point.x * 100.0), roundi(point.y * 100.0), roundi(point.z * 100.0))
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(tri)
	for tri in tri_count:
		var face: Vector3 = faces[tri]
		for corner in 3:
			var point := positions[tri * 3 + corner]
			var key := Vector3i(roundi(point.x * 100.0), roundi(point.y * 100.0), roundi(point.z * 100.0))
			var sum := Vector3.ZERO
			for other in groups[key]:
				var other_face: Vector3 = faces[int(other)]
				# The back of an ear shares these corners and points the other way.
				if face.dot(other_face) > 0.0:
					sum += other_face
			normals[tri * 3 + corner] = sum.normalized() if sum.length_squared() > 0.0000001 else face
	return normals


## Clothes are a thin shell. Front and back share corners, so their face normals
## cancel. One shared direction keeps the clothing push from opening a cut.
func _smooth_closed(positions: PackedVector3Array) -> PackedVector3Array:
	var normals := PackedVector3Array()
	normals.resize(positions.size())
	var groups := {}
	for index in range(0, positions.size() - 2, 3):
		var a := positions[index]
		var b := positions[index + 1]
		var c := positions[index + 2]
		var face := (b - a).cross(c - a)
		for corner in 3:
			var point: Vector3 = positions[index + corner]
			var key := Vector3i(roundi(point.x * 100.0), roundi(point.y * 100.0), roundi(point.z * 100.0))
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(index + corner)
			normals[index + corner] = face
	for key in groups:
		var sum := Vector3.ZERO
		var corners: Array = groups[key]
		for corner in corners:
			sum += normals[int(corner)]
		if sum.length_squared() < 0.0000001:
			sum = Vector3.UP
		else:
			sum = sum.normalized()
		for corner in corners:
			normals[int(corner)] = sum
	return normals


## Standing ears keep the exported normals, which cancelled across the shell.
func _smooth_sides(instance: MeshInstance3D) -> void:
	var source := instance.mesh
	if source == null:
		return
	var rebuilt := ArrayMesh.new()
	for surface_index in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface_index)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if vertices.is_empty():
			continue
		var corners := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			corners = arrays[Mesh.ARRAY_INDEX]
		if corners.is_empty():
			corners.resize(vertices.size())
			for index in vertices.size():
				corners[index] = index
		if corners.size() < 3:
			continue
		var expanded := PackedVector3Array()
		expanded.resize(corners.size())
		for index in corners.size():
			expanded[index] = vertices[corners[index]]
		var normals := _smooth_normals(expanded, true)
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var built: Array = []
		built.resize(Mesh.ARRAY_MAX)
		built[Mesh.ARRAY_VERTEX] = expanded
		built[Mesh.ARRAY_NORMAL] = normals
		if uvs.size() == vertices.size():
			var out_uv := PackedVector2Array()
			out_uv.resize(corners.size())
			for index in corners.size():
				out_uv[index] = uvs[corners[index]]
			built[Mesh.ARRAY_TEX_UV] = out_uv
		if colors.size() == vertices.size():
			var out_color := PackedColorArray()
			out_color.resize(corners.size())
			for index in corners.size():
				out_color[index] = colors[corners[index]]
			built[Mesh.ARRAY_COLOR] = out_color
		rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, built)
		rebuilt.surface_set_material(surface_index, source.surface_get_material(surface_index))
	instance.mesh = rebuilt


## The forehead patch is a second copy of the front of the skull. Its exported
## normals point at the camera while the skull at the same points points
## sideways, so the overlap draws a line. Smooth both meshes as one surface.
func _unify_forehead(root: Node) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(root, meshes)
	for patch in meshes:
		var patch_name := String(patch.name)
		if not patch_name.begins_with("head-front"):
			continue
		var suffix := patch_name.trim_prefix("head-front")
		for skull in meshes:
			var skull_name := String(skull.name)
			if skull_name.begins_with("head-front") or not skull_name.begins_with("head"):
				continue
			if skull_name.trim_prefix("head") != suffix:
				continue
			_smooth_joined(skull, patch)
			break


func _collect_meshes(node: Node, into: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		into.append(node)
	for child in node.get_children():
		_collect_meshes(child, into)


func _smooth_joined(skull: MeshInstance3D, patch: MeshInstance3D) -> void:
	if skull.mesh == null or patch.mesh == null:
		return
	var skull_corners := _triangle_positions(skull.mesh)
	var patch_corners := _triangle_positions(patch.mesh)
	if skull_corners.is_empty() or patch_corners.is_empty():
		return
	var joined := PackedVector3Array()
	joined.append_array(skull_corners)
	joined.append_array(patch_corners)
	var normals := _smooth_closed(joined)
	_apply_corner_normals(skull, normals, 0)
	_apply_corner_normals(patch, normals, skull_corners.size())


func _triangle_positions(mesh: Mesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	for surface_index in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface_index)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if vertices.is_empty():
			continue
		var indices := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			indices = arrays[Mesh.ARRAY_INDEX]
		if indices.is_empty():
			for vertex in vertices:
				out.append(vertex)
		else:
			for index in indices:
				out.append(vertices[index])
	return out


func _apply_corner_normals(instance: MeshInstance3D, corner_normals: PackedVector3Array, offset: int) -> void:
	var source := instance.mesh
	if source == null:
		return
	var rebuilt := ArrayMesh.new()
	var cursor := offset
	for surface_index in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface_index)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if vertices.is_empty():
			continue
		var indices := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			indices = arrays[Mesh.ARRAY_INDEX]
		var normals := PackedVector3Array()
		normals.resize(vertices.size())
		normals.fill(Vector3.UP)
		var corner_count := indices.size() if not indices.is_empty() else vertices.size()
		for corner in corner_count:
			if cursor >= corner_normals.size():
				break
			var vertex_index := indices[corner] if not indices.is_empty() else corner
			normals[vertex_index] = corner_normals[cursor]
			cursor += 1
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var built: Array = []
		built.resize(Mesh.ARRAY_MAX)
		built[Mesh.ARRAY_VERTEX] = vertices
		built[Mesh.ARRAY_NORMAL] = normals
		if not indices.is_empty():
			built[Mesh.ARRAY_INDEX] = indices
		if uvs.size() == vertices.size():
			built[Mesh.ARRAY_TEX_UV] = uvs
		if colors.size() == vertices.size():
			built[Mesh.ARRAY_COLOR] = colors
		rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, built)
		rebuilt.surface_set_material(surface_index, source.surface_get_material(surface_index))
	instance.mesh = rebuilt


## The colors are the same in every pose, and asking the renderer for them is slow.
func _colors_of(clip: Dictionary, mesh: Mesh, surface_index: int, corner_count: int) -> PackedColorArray:
	var key := "%d:%d:%d" % [mesh.get_instance_id(), surface_index, corner_count]
	var known: Dictionary = clip.get_or_add("corner_colors", {})
	if not known.has(key):
		known[key] = _corner_colors(mesh, surface_index, corner_count)
	return known[key]


func _corner_colors(mesh: Mesh, surface_index: int, corner_count: int) -> PackedColorArray:
	var arrays := mesh.surface_get_arrays(surface_index)
	if arrays[Mesh.ARRAY_COLOR] == null:
		return PackedColorArray()
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	if colors.is_empty():
		return PackedColorArray()
	var indices := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		indices = arrays[Mesh.ARRAY_INDEX]
	if indices.is_empty():
		return colors if colors.size() == corner_count else PackedColorArray()
	if indices.size() != corner_count:
		return PackedColorArray()
	var expanded := PackedColorArray()
	expanded.resize(corner_count)
	for index in corner_count:
		var source := indices[index]
		if source < 0 or source >= colors.size():
			return PackedColorArray()
		expanded[index] = colors[source]
	return expanded


func _physics_process(delta: float) -> void:
	if not follows_ground or get_parent() is CharacterBody3D:
		return
	_ground.step(self, delta)


## Toon.stunToon. Four half-second fades down to 0.6 and back.
func flash_stun() -> void:
	_stun_flash = 3.5


## Toon.enterSquish. Flat as paper, and back with a jump and a wobble.
func squash() -> void:
	if _squash_age < 0.0:
		_squash_size = scale
	_squash_age = 0.0


func _tick_squash(delta: float) -> void:
	if _squash_age < 0.0:
		return
	var before := _squash_age
	_squash_age += delta
	var flat := Vector3(2.0, 0.025, 2.0)
	var shape := Vector3.ONE
	if _squash_age < 1.5:
		shape = Vector3.ONE.lerp(flat, minf(_squash_age / 0.1, 1.0))
	elif _squash_age < 1.6:
		shape = flat.lerp(Vector3.ONE * 1.4, (_squash_age - 1.5) / 0.1)
	elif _squash_age < 1.65:
		shape = Vector3.ONE * lerpf(1.4, 0.8, (_squash_age - 1.6) / 0.05)
	else:
		shape = Vector3.ONE * lerpf(0.8, 1.0, minf((_squash_age - 1.65) / 0.033, 1.0))
	scale = _squash_size * shape
	if _squash_age >= 1.1:
		pose_action("jump", minf(_squash_age - 0.9, action_length("jump")))
		if before < 1.1:
			var voice := AudioStreamPlayer.new()
			voice.stream = load("res://assets/audio/sfx/toon_decompress.ogg")
			add_child(voice)
			voice.finished.connect(voice.queue_free)
			voice.play()
	if _squash_age >= 1.95:
		_squash_age = -1.0
		scale = _squash_size
		release_pose()


func _tick_stun_flash(delta: float) -> void:
	if _stun_flash <= 0.0:
		if _stun_faded:
			_ghost_visuals(self, false)
			_stun_faded = false
			wear_effect_again()
		return
	_stun_flash = maxf(_stun_flash - delta, 0.0)
	var faded := int(_stun_flash / 0.5) % 2 == 1
	if faded == _stun_faded and _stun_flash > 0.0:
		return
	_ghost_visuals(self, faded)
	if faded:
		_set_ghost_alpha(0.6 * (_cheesy.see_through() if _cheesy != null else 1.0))
	else:
		wear_effect_again()
	_stun_faded = faded
	if _stun_flash <= 0.0 and _stun_faded:
		_ghost_visuals(self, false)
		_stun_faded = false
		wear_effect_again()


func _set_ghost_alpha(amount: float) -> void:
	_set_ghost_alpha_on(self, amount)


func _set_ghost_alpha_on(node: Node, amount: float) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.material_override != null:
			_write_ghost_alpha(mesh.material_override, amount)
		if mesh.mesh != null:
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_surface_override_material(surface)
				if material != null:
					_write_ghost_alpha(material, amount)
	for child in node.get_children():
		_set_ghost_alpha_on(child, amount)


func _write_ghost_alpha(material: Material, amount: float) -> void:
	var shader_mat := material as ShaderMaterial
	if shader_mat != null:
		shader_mat.set_shader_parameter("ghost_alpha", amount)


func _process(delta: float) -> void:
	if _style == null:
		return
	_tick_fade(delta)
	_settle_head(delta)
	_tick_stun_flash(delta)
	_tick_squash(delta)
	if disguised:
		_tick_blink(delta)
		return
	if _book_phase != "":
		_tick_shticker(delta)
	_tick_blink(delta)
	_tick_look(delta)
	# DistributedNPCToon loops neutral. A toon nobody is walking keeps that
	# idle. Dogs with no body clip still flop their ears.
	var standing := Time.get_ticks_msec() - _locomotion_msec > 100
	if standing and load_extra_clips and _book_phase == "" and not _pose_lock:
		_tick_stand(delta)
	elif standing and _style.species() == "d":
		_tick_dog_ears(delta)
	if footsteps and _step_mode != "" and standing:
		_footsteps(0.0, false)
	_apply_head_emote()


func _tick_stand(delta: float) -> void:
	if _swimming:
		return
	_ensure_clips()
	_tick_emote(delta)
	if _gesture != "":
		_play_bank(_gesture, _gesture_rate, delta, _gesture_loop)
		return
	if _sad and _play_bank("sad-neutral", 1.0, delta):
		return
	_play_idle(delta)


func _prepare_face() -> void:
	_pupils.clear()
	_eyes.clear()
	_lashes.clear()
	_collect_face(self)
	_blink_wait = randf() * 4.0 + 1.0
	_look_wait = randf() * 5.0 + 2.0
	_apply_eyes()


func _collect_face(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var kind := _face_kind(_part_name(mesh))
		if kind == "eyes":
			var open_texture: Texture2D = null
			var eye_color := Color.WHITE
			if mesh.has_meta(&"open_eye"):
				open_texture = mesh.get_meta(&"open_eye") as Texture2D
			if mesh.has_meta(&"eye_color"):
				eye_color = mesh.get_meta(&"eye_color")
			# Stamp matches the painted card, so the first blink is what builds a new one.
			_eyes.append({"mesh": mesh, "open": open_texture, "color": eye_color, "stamp": "0" + _mood})
		elif kind == "pupil":
			var mover := mesh as Node3D
			var parent := mesh.get_parent()
			var label := String(mesh.name)
			if parent and _is_pupil_joint(String(parent.name)):
				mover = parent
				label = String(parent.name)
			var side := "right" if label.contains("right") or label.contains("pupilR") or label.contains("Right") else "left"
			_pupils.append({"mesh": mesh, "mover": mover, "rest": mover.position, "side": side})
		elif kind == "lashes":
			_lashes.append(mesh)
	for child in node.get_children():
		_collect_face(child)


func _is_pupil_joint(the_name: String) -> bool:
	return the_name.begins_with("def_left_pupil") or the_name.begins_with("def_right_pupil") or the_name.begins_with("joint_pupil")


func _tick_blink(delta: float) -> void:
	if _blink_hold:
		if not _eyes_shut:
			_eyes_shut = true
			_apply_eyes()
		return
	if _mood == "surprised":
		return
	if _eyes_shut:
		_blink_left -= delta
		var elapsed := Time.get_ticks_msec() - _blink_started_msec
		if _blink_left > 0.0 and elapsed < 125:
			return
		_finish_blink()
		return
	_blink_wait -= delta
	if _blink_wait <= 0.0:
		_shut_eyes()


func _shut_eyes() -> void:
	if _eyes_shut:
		return
	_eyes_shut = true
	_blink_left = 0.125
	_blink_started_msec = Time.get_ticks_msec()
	_apply_eyes()
	var tree := get_tree()
	if tree == null:
		return
	# The frame clock and a one-shot both open the lids, so a hitch cannot leave them down.
	var timer := tree.create_timer(0.125)
	timer.timeout.connect(_finish_blink, CONNECT_ONE_SHOT)


func _finish_blink() -> void:
	if _blink_hold or not _eyes_shut or _mood == "surprised":
		return
	_eyes_shut = false
	_blink_left = 0.0
	_blink_wait = 0.2 if randf() < 0.1 else randf() * 4.0 + 1.0
	_apply_eyes()


func _expression_texture(mood: String, closed: bool) -> Texture2D:
	var file := ""
	match mood:
		"angry":
			file = "eyesAngryClosed.png" if closed else "eyesAngry.png"
		"sad":
			file = "eyesSadClosed.png" if closed else "eyesSad.png"
		"surprised":
			file = "eyesSurprised.png"
		_:
			return _load_closed_eyes() if closed else null
	return load("res://assets/toons/face/" + file) as Texture2D


func _apply_eyes() -> void:
	# A material that has already drawn the closed lids keeps them if we only
	# write the open sheet back onto it. Each change gets a new material.
	var stamp: String = ("1" if _eyes_shut else "0") + _mood
	for eye in _eyes:
		# Cast after the check. A freed lid throws before is_instance_valid can run.
		var mesh_ref: Variant = eye["mesh"]
		if not is_instance_valid(mesh_ref):
			continue
		var mesh := mesh_ref as MeshInstance3D
		if mesh == null:
			continue
		if String(eye.get("stamp", "")) == stamp:
			continue
		eye["stamp"] = stamp
		var open: Texture2D = _mood_open if _mood_open else eye["open"]
		if open == null and mesh.has_meta(&"open_eye"):
			open = mesh.get_meta(&"open_eye") as Texture2D
			eye["open"] = open
		var closed: Texture2D = _mood_closed if _mood_closed else _load_closed_eyes()
		var texture: Texture2D = closed if _eyes_shut and closed else open
		if texture == null:
			continue
		var color: Color = eye["color"] if eye.has("color") else Color.WHITE
		var material := _face_material(texture, color, 0.5, 0.0)
		mesh.material_override = material
		for surface in mesh.get_surface_override_material_count():
			mesh.set_surface_override_material(surface, material)
	for pupil in _pupils:
		var mesh_ref: Variant = pupil["mesh"]
		if is_instance_valid(mesh_ref):
			(mesh_ref as MeshInstance3D).visible = not _eyes_shut
	var lashes: Array = _lashes
	for lash in lashes:
		if is_instance_valid(lash):
			(lash as MeshInstance3D).visible = not _eyes_shut and _style.gender == "f"


func _load_closed_eyes() -> Texture2D:
	if _eyes_closed:
		return _eyes_closed
	var bytes := FileAccess.get_file_as_bytes("res://assets/toons/face/eyes_closed.png")
	if bytes.is_empty():
		return null
	var image := Image.new()
	if image.load_png_from_buffer(bytes) != OK:
		return null
	_eyes_closed = ImageTexture.create_from_image(image)
	return _eyes_closed


func _tick_look(delta: float) -> void:
	if disguised or _head_emote != "" or not is_instance_valid(_look) or not _look_enabled:
		return
	if not _looking:
		_look_wait -= delta
		if _look_wait > 0.0:
			return
		_begin_look()
	_look_time += delta
	var t := clampf(_look_time / 1.0, 0.0, 1.0)
	var head_blend := t * t * (3.0 - 2.0 * t)
	_heading = lerpf(_heading_from, _heading_to, head_blend)
	_pitch = lerpf(_pitch_from, _pitch_to, head_blend)
	var look_basis := Basis(Vector3(0, 0, 1), _heading) * Basis(Vector3(1, 0, 0), _pitch)
	var looks: Array = _looks
	for look in looks:
		if is_instance_valid(look):
			(look as Node3D).basis = look_basis
	var weight := 0.0
	if t < 0.2:
		weight = _ease_out(t / 0.2)
	elif t < 0.7:
		weight = 1.0
	else:
		weight = 1.0 - _ease_out((t - 0.7) / 0.3)
	_place_pupils(_left_target * weight, _right_target * weight)
	if t >= 1.0:
		_looking = false
		_look_wait = randf() * 4.0 + 3.0


func _begin_look() -> void:
	_looking = true
	_look_time = 0.0
	_heading_from = _heading
	_pitch_from = _pitch
	var x := 0.0
	var z := 0.0
	# One look in three picks a point in front of the face. The rest return forward.
	if randf() < 0.33:
		var xs: Array[float] = [-0.8, -0.5, 0.0, 0.5, 0.8]
		var zs: Array[float] = [-0.5, 0.0, 0.5, 0.8]
		x = xs[randi() % xs.size()]
		z = zs[randi() % zs.size()]
	_heading_to = clampf(-atan2(x, 1.5), deg_to_rad(-60.0), deg_to_rad(60.0))
	_pitch_to = clampf(atan2(z, 1.5), deg_to_rad(-20.0), deg_to_rad(30.0))
	var pupil_x := clampf(x / 1.5, -1.0, 1.0)
	var pupil_y := clampf(z / 1.5, -1.0, 1.0)
	_left_target = _pupil_point(true, pupil_x, pupil_y) * 0.5
	_right_target = _pupil_point(false, pupil_x, pupil_y) * 0.5


func _ease_out(t: float) -> float:
	var clamped := clampf(t, 0.0, 1.0)
	return 1.0 - (1.0 - clamped) * (1.0 - clamped)


## Both eyes on the end of the nose. The gaze moves them back by itself.
func cross_eyes() -> void:
	var inward: Array[Vector3] = []
	for left: bool in [true, false]:
		var one := _pupil_point(left, 0.95, -0.2)
		var other := _pupil_point(left, -0.95, -0.2)
		var home := 0.0
		for pupil: Dictionary in _pupils:
			if (String(pupil["side"]) == "left") == left:
				home = (pupil["rest"] as Vector3).x
		inward.append(one if absf(home + one.x) < absf(home + other.x) else other)
	_place_pupils(inward[0], inward[1])


func _pupil_point(left: bool, x: float, y: float) -> Vector3:
	if left:
		return _pupil_side(_LEFT_A, _LEFT_B, _LEFT_AD, _LEFT_BC, _LEFT_D, _LEFT_C, x, y)
	return _pupil_side(_RIGHT_A, _RIGHT_B, _RIGHT_AD, _RIGHT_BC, _RIGHT_D, _RIGHT_C, x, y)


func _pupil_side(up_a: Vector3, up_b: Vector3, flat_ad: Vector3, flat_bc: Vector3, down_d: Vector3, down_c: Vector3, x: float, y: float) -> Vector3:
	var y2 := absf(y)
	var first: Vector3
	var second: Vector3
	if y < 0.0:
		first = flat_ad + (down_d - flat_ad) * y2
		second = flat_bc + (down_c - flat_bc) * y2
	else:
		first = flat_ad + (up_a - flat_ad) * y2
		second = flat_bc + (up_b - flat_bc) * y2
	var span := second.x - first.x
	var origin_z := 0.0
	if absf(span) > 0.0001:
		origin_z = first.z - first.x * (second.z - first.z) / span
	var origin := Vector3(0.0, 0.0, origin_z)
	if x < 0.0:
		return origin + (second - origin) * -x
	return origin + (first - origin) * x


## ToonHead.__fixEyes, the leye and reye matrices. A pupil slides over its own eye. Straight
## sideways it would sink into it.
const _LEFT_EYE := Basis(Vector3(0.802174, 0.59709, 0.0), Vector3(-0.586191, 0.787531, 0.190197), Vector3(0.113565, -0.152571, 0.981746))
const _RIGHT_EYE := Basis(Vector3(0.786788, -0.617224, 0.0), Vector3(0.602836, 0.768447, 0.214658), Vector3(-0.132492, -0.16889, 0.976689))


func _place_pupils(left_offset: Vector3, right_offset: Vector3) -> void:
	for pupil in _pupils:
		var mover_ref: Variant = pupil["mover"]
		if not is_instance_valid(mover_ref):
			continue
		var mover := mover_ref as Node3D
		var rest: Vector3 = pupil["rest"]
		mover.position = rest + (_LEFT_EYE * left_offset if String(pupil["side"]) == "left" else _RIGHT_EYE * right_offset)


func _tick_far_ears(delta: float) -> void:
	if _shown == 0:
		return
	var bank: Dictionary = _far_clips.get("%d:head-idle" % _shown, {})
	var frames := int(bank.get("frames", 0))
	var clips: Array = bank.get("clips", [])
	if frames <= 0 or clips.is_empty():
		return
	if not _head_idle_started:
		_head_idle_time = float(randi() % frames)
		_head_idle_started = true
	_head_idle_time = fposmod(_head_idle_time + delta * 24.0, float(frames))
	if _head_idle_time >= float(frames):
		_head_idle_time = 0.0
	var frame := mini(int(_head_idle_time), frames - 1)
	var following := (frame + 1) % frames
	_pose_clip(clips, [], frame, following, _head_idle_time - float(frame))


func _tick_dog_ears(delta: float) -> void:
	if _shown != 1000:
		_tick_far_ears(delta)
		return
	if _head_idle_missing:
		return
	if _head_idle_frames <= 0:
		_head_idle_frames = _ingest(_read_walk(_ANIMS + "%s.idle" % _style.head), _head_idle_clips, [])
		if _head_idle_frames <= 0:
			_head_idle_missing = true
			return
		_head_idle_time = float(randi() % _head_idle_frames)
		_head_idle_started = true
	if not _head_idle_started:
		_head_idle_time = float(randi() % _head_idle_frames)
		_head_idle_started = true
	_head_idle_time = fposmod(_head_idle_time + delta * 24.0, float(_head_idle_frames))
	if _head_idle_time >= float(_head_idle_frames):
		_head_idle_time = 0.0
	var frame := mini(int(_head_idle_time), _head_idle_frames - 1)
	var following := (frame + 1) % _head_idle_frames
	_pose_clip(_head_idle_clips, [], frame, following, _head_idle_time - float(frame))


## One clip entry per mesh. Far torsos name both gloves "hands", and each glove
## is its own surface. Giving both surfaces to the first glove draws the other
## hand in the wrong place on every toon that drops to that model.
func _bind_part(scope: Node, node_name: String, surfaces: Array, clips: Array) -> int:
	var meshes: Array = []
	_collect_named_meshes(scope, node_name, meshes)
	if meshes.is_empty() or surfaces.is_empty():
		return 0
	var frames: Array = surfaces[0]["frames"]
	if frames.is_empty():
		return 0
	if meshes.size() > 1 and meshes.size() == surfaces.size():
		for index in meshes.size():
			var the_mesh := meshes[index] as MeshInstance3D
			if the_mesh == null or the_mesh.mesh == null:
				continue
			var one: Array = [surfaces[index]]
			clips.append({
				"instance": the_mesh,
				"original": _rest_mesh(the_mesh),
				"surfaces": one,
			})
		return frames.size()
	var mesh := meshes[0] as MeshInstance3D
	if mesh == null or mesh.mesh == null:
		return 0
	clips.append({
		"instance": mesh,
		"original": _rest_mesh(mesh),
		"surfaces": surfaces,
	})
	return frames.size()


func _collect_named_meshes(node: Node, wanted: String, into: Array) -> void:
	# The importer renames the second glove hands2. It is still the hands part.
	if node is MeshInstance3D and _same_part(String(node.name), wanted):
		into.append(node)
	for child in node.get_children():
		_collect_named_meshes(child, wanted, into)


func _same_part(the_name: String, wanted: String) -> bool:
	if the_name == wanted:
		return true
	if not the_name.begins_with(wanted):
		return false
	return the_name.substr(wanted.length()).is_valid_int()


func _ingest(clip: Dictionary, clips: Array, joints: Array, host: Node = null) -> int:
	var scope: Node = self if host == null else host
	var frame_count := 0
	var surfaces_by_name: Dictionary = clip.get("surfaces", {})
	for node_name in surfaces_by_name.keys():
		var surfaces: Array = surfaces_by_name[node_name]
		frame_count = maxi(frame_count, _bind_part(scope, String(node_name), surfaces, clips))
	var joint_records: Dictionary = clip.get("joints", {})
	for joint_name in joint_records.keys():
		var joint := _find(scope, String(joint_name)) as Node3D
		var record: Dictionary = joint_records[joint_name]
		var frames: Array = record["frames"]
		if joint == null or frames.is_empty():
			continue
		frame_count = maxi(frame_count, frames.size())
		joints.append({
			"node": joint,
			"rest": _rest_of(joint),
			"bind": record["bind"],
			"frames": frames,
		})
	return frame_count


## The middle of the right glove as it is drawn now. The lever clips came without the
## hand joints, so def_joint_right_hold stays at the hip while the glove is up in front.
func right_glove() -> Vector3:
	var clips: Array = _drawn.get("clips", [])
	for clip: Dictionary in clips:
		var glove := _kept_mesh(clip.get("instance"))
		if glove == null or not _same_part(String(glove.name), "hands"):
			continue
		var surfaces: Array = clip["surfaces"]
		var frames: Array = surfaces[0]["frames"]
		var points: PackedVector3Array = frames[int(_drawn["frame"]) % frames.size()]
		var bones: Dictionary = _extra.get("pushbutton", {})
		# In the first frame of pushbutton both arms hang down, so +X is the right glove.
		for rest: Dictionary in bones.get("clips", []):
			if _kept_mesh(rest.get("instance")) != glove:
				continue
			var hung: PackedVector3Array = rest["surfaces"][0]["frames"][0]
			var middle := Vector3.ZERO
			var count := 0
			for index in mini(hung.size(), points.size()):
				if hung[index].x > 0.0:
					middle += points[index]
					count += 1
			if count > 0:
				return glove.to_global(middle / float(count))
	var joint := _find(self, "def_joint_right_hold")
	return joint.global_position if joint != null else global_position


## 250 hands are parented to the wrist joints, and the clips never pose those
## joints. Remember the arm corner that sits on the wrist while it is at rest.
func _anchor_wrists(scope: Node, surfaces: Array) -> void:
	var frames: Array = surfaces[0]["frames"]
	if frames.is_empty():
		return
	for wrist_name in ["def_left_wrist", "def_right_wrist"]:
		var wrist := _find(scope, wrist_name)
		if wrist == null or wrist.has_meta("arm_corner"):
			continue
		var best := 0
		var best_dist := 1000000.0
		var origin := wrist.transform.origin
		for frame in frames:
			var posed: PackedVector3Array = frame
			for index in posed.size():
				var dist := posed[index].distance_squared_to(origin)
				if dist < best_dist:
					best_dist = dist
					best = index
		wrist.set_meta("arm_corner", best)
		wrist.set_meta("bind_rest", wrist.transform)


func _seat_hands(joints: Array) -> void:
	var head: Node3D = null
	for joint in joints:
		var node := _kept_node(joint.get("node"))
		if node != null and String(node.name) == "def_head":
			head = node
	if head == null:
		return
	var body: Node = head
	while body.get_parent() != null and body.get_parent() != self:
		var parent_name := String(body.get_parent().name)
		if parent_name == "1000" or parent_name == "500" or parent_name == "250":
			body = body.get_parent()
			break
		body = body.get_parent()
	var left := _find(body, "def_left_wrist")
	var right := _find(body, "def_right_wrist")
	if left == null and right == null:
		return
	var arms := _find(body, "arms") as MeshInstance3D
	if arms == null or arms.mesh == null or arms.mesh.get_surface_count() == 0:
		return
	var arrays := arms.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if vertices.is_empty():
		return
	for wrist in [left, right]:
		if wrist == null or not wrist.has_meta("arm_corner") or not wrist.has_meta("bind_rest"):
			continue
		var index := int(wrist.get_meta("arm_corner"))
		if index < 0 or index >= vertices.size():
			continue
		var rest: Transform3D = wrist.get_meta("bind_rest")
		rest.origin = vertices[index]
		wrist.transform = rest


# Joint and mesh lookups run many times a frame. Remember what each search
# found, and search again only if that node is gone or no longer inside.
var _found_parts: Dictionary = {}


func _find(node: Node, wanted: String) -> Node3D:
	if node == null:
		return null
	var key := "%d:%s" % [node.get_instance_id(), wanted]
	var known: Variant = _found_parts.get(key)
	if known != null and is_instance_valid(known):
		var hit := known as Node3D
		if hit != null and String(hit.name) == wanted and (hit == node or node.is_ancestor_of(hit)):
			return hit
	var result := _search_part(node, wanted)
	if result != null:
		if _found_parts.size() > 256:
			_found_parts.clear()
		_found_parts[key] = result
	return result


func _search_part(node: Node, wanted: String) -> Node3D:
	if String(node.name) == wanted and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _search_part(child, wanted)
		if found:
			return found
	return null
