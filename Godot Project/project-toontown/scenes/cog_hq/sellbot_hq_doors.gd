extends Node

## CSHoodDataAI. Courtyard doors 0 through 3 all open the V.P. lobby,
## and the lobby's one door comes back out through courtyard door 0.
## The courtyard side stays shut until the Sellbot suit is complete.
## Walking forward lines up, the right leaf opens, and the toon walks through
## while the iris closes. The next room opens the left leaf and steps them in.

const _COURT := "res://scenes/cog_hq/sellbot_courtyard.tscn"
const _LOBBY := "res://scenes/cog_hq/sellbot_lobby.tscn"
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _OPEN_SFX := "res://assets/cog_hq/audio/CHQ_door_open.ogg"
const _CLOSE_SFX := "res://assets/cog_hq/audio/CHQ_door_close.ogg"
const _REACH := 2.4
const _WORN_SUIT := preload("res://scenes/cogs/worn_suit.gd")
const _LOCKED := "You'll get caught going in there as a Toon! You need to complete your Sellbot Disguise first!\n\nBuild your Sellbot Disguise out of parts from the Factory."

static var trip := ""
static var _arrive_index := 0

var _origins: Array[Node3D] = []
var _dests: PackedStringArray = PackedStringArray()
var _arrive: PackedInt32Array = PackedInt32Array()
var _armed := true
var _told := false
var _traveling := false
## Street cogs crossing the four lobby doors. See _process.
var _cog_doors: Array[Dictionary] = []

## DistributedSuitAI.openCogHQDoor. A suit on a COGHQ_IN_POINT or
## COGHQ_OUT_POINT asks that door to let it through: the leaf swings, the suit
## walks the doorway, and the leaf shuts behind it. The DNA has suits go in at
## doors 1 and 3 and come out at doors 0 and 2, but its edges let a door be
## used either way, so the leaf follows the suit's direction (see _process).
const _COG_IN_DOORS: Array[int] = [1, 3]
## About one second of walking at StreetCog.WALK_SPEED, so the leaf is open
## (0.4s wait plus a 0.6s swing) before the suit reaches the doorway.
const _COG_REACH := 5.5
const _COG_SIDE := 3.0
## How long the doorway stays clear before the leaf shuts.
const _COG_HOLD := 0.6


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	var file := host.scene_file_path.get_file()
	if file != "sellbot_courtyard.tscn" and file != "sellbot_lobby.tscn":
		return
	if host.get_node_or_null("SellbotHqDoors") != null:
		return
	var script := load("res://scenes/cog_hq/sellbot_hq_doors.gd") as GDScript
	var node := script.new() as Node
	node.name = "SellbotHqDoors"
	host.add_child(node)


static func arrival(host: Node) -> Dictionary:
	if trip == "" or host == null:
		return {}
	var origin := _find(host, "door_origin_%d" % _arrive_index)
	var taken := trip
	trip = ""
	if origin == null:
		return {}
	var door := _find(host, "door_%d" % _arrive_index)
	var into := _room_dir(origin, door)
	var right := _right_of(into)
	# avatarExitTrack starts on the left jamb, then steps six feet into the room.
	var point := origin.global_position - right * 1.5
	point.y = _floor_y(origin, point + into * 1.0, origin.global_position.y)
	return {
		"point": point,
		"heading": rad_to_deg(atan2(-into.x, -into.z)),
		"trip": taken,
	}


func _ready() -> void:
	var file := ""
	var host := get_parent()
	if host != null:
		file = host.scene_file_path.get_file()
	if file == "sellbot_courtyard.tscn":
		for index in 4:
			var origin := _find(host, "door_origin_%d" % index)
			_add(origin, _LOBBY, 0)
			if origin != null and origin.get_parent() is Node3D:
				_cog_doors.append({
					"origin": origin,
					"door": origin.get_parent(),
					"inward": _COG_IN_DOORS.has(index),
					"open": false,
					"quiet": 0.0,
					"deg": 0.0,
					"tween": null,
				})
	elif file == "sellbot_lobby.tscn":
		_add(_find(host, "door_origin_0"), _COURT, 0)


func _feet(toon: Node) -> Node3D:
	var body := toon.get_node_or_null("Player") as Node3D
	if body != null:
		return body
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("Player") as Node3D


func _add(origin: Node3D, dest: String, arrive: int) -> void:
	if origin == null:
		return
	_origins.append(origin)
	_dests.append(dest)
	_arrive.append(arrive)


func _physics_process(_delta: float) -> void:
	if _traveling or _origins.is_empty():
		return
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon == null or bool(toon.call("battle_busy")):
		return
	# PlaygroundToon parents Player to the courtyard, next to itself.
	var body := _feet(toon)
	if body == null:
		return
	var here := body.global_position
	var pick := -1
	var best := _REACH
	for index in _origins.size():
		var there := _origins[index].global_position
		var flat := Vector2(here.x, here.z).distance_to(Vector2(there.x, there.z))
		if flat > _REACH or absf(here.y - there.y) >= 3.0:
			continue
		if pick == -1 or flat <= best:
			best = flat
			pick = index
	if pick < 0:
		_armed = true
		_told = false
		return
	if not _armed or not _KEYS.ahead():
		return
	_armed = false
	# DistributedSellbotHQDoorAI.requestEnter locks only the exterior door.
	if BoardingParty.has_active_group():
		if not _told:
			BoardingParty.warn_leave()
			_told = true
		return
	if _WORN_SUIT.kept_out(_dests[pick]) != "":
		if not _told and toon.has_method("show_popup"):
			toon.call("show_popup", _LOCKED)
			_told = true
		return
	_traveling = true
	toon.set("_locked", true)
	_open_and_go(toon, pick, _origins[pick])


## Opens a lobby door while a street cog walks through it, then shuts it.
func _process(delta: float) -> void:
	if _cog_doors.is_empty() or _traveling:
		return
	var host := get_parent()
	var suits := host.get_node_or_null("StreetSuits") if host != null else null
	if suits == null:
		return
	var cogs: Array[Node3D] = []
	for child in suits.get_children():
		if child is StreetCog:
			cogs.append(child as Node3D)
	for record in _cog_doors:
		var origin := record["origin"] as Node3D
		if not is_instance_valid(origin):
			continue
		var at := origin.global_position
		var near := false
		var inward := true
		for cog in cogs:
			var spot := cog.global_position
			# The doors stand on the raised platform. A suit in the yard below,
			# or in a battle, is not walking a doorway.
			if spot.y < at.y - 2.0:
				continue
			if absf(spot.x - at.x) <= _COG_SIDE and absf(spot.z - at.z) <= _COG_REACH:
				near = true
				# Still on the yard side of the wall means it is on its way in.
				inward = (spot.z - at.z) * _door_forward(origin).z < 0.0
				break
		if near:
			record["quiet"] = 0.0
			if not bool(record["open"]):
				record["open"] = true
				# A suit going in gets the right leaf, one coming out the left.
				record["inward"] = inward
				_cog_open(record)
		elif bool(record["open"]):
			record["quiet"] = float(record["quiet"]) + delta
			if float(record["quiet"]) >= _COG_HOLD:
				record["open"] = false
				_cog_close(record)


## DistributedDoor.enterOpening for a suit going in (right leaf, after 0.4s),
## or exitDoorEnterOpening for one coming out (left leaf, right away). The
## door keeps its collision, so a toon still cannot walk through.
func _cog_open(record: Dictionary) -> void:
	var inward := bool(record["inward"])
	var door := record["door"] as Node3D
	# Still closing the other leaf: shut it now so only one leaf is ever open.
	var shown: Variant = record.get("shown")
	if shown != null and bool(shown) != inward:
		_cog_stop(record)
		var old_leaf := _named(door, "rightDoor" if bool(shown) else "leftDoor")
		var old_hole := _named(door, "doorFrameHoleRight" if bool(shown) else "doorFrameHoleLeft")
		if old_leaf != null:
			_set_leaf(0.0, old_leaf)
			_hide(old_leaf)
		if old_hole != null:
			_hide(old_hole)
		record["deg"] = 0.0
	record["shown"] = inward
	var leaf := _named(door, "rightDoor" if inward else "leftDoor")
	if leaf == null:
		return
	_remember(leaf)
	var hole := _named(door, "doorFrameHoleRight" if inward else "doorFrameHoleLeft")
	_separate(door, leaf, hole)
	_cog_stop(record)
	var tween := create_tween()
	if inward:
		tween.tween_interval(0.4)
	tween.tween_callback(_show_tree.bind(leaf))
	if hole != null:
		tween.tween_callback(_show_tree.bind(hole))
	tween.tween_method(_cog_set.bind(record, leaf), float(record["deg"]), 100.0 if inward else -100.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	record["tween"] = tween
	_cog_sound(_OPEN_SFX, record["origin"] as Node3D)


## DistributedDoor.enterClosing: the leaf swings shut over one second, then
## the leaf and its frame hole hide again behind the closed flat.
func _cog_close(record: Dictionary) -> void:
	var inward := bool(record["inward"])
	var door := record["door"] as Node3D
	var leaf := _named(door, "rightDoor" if inward else "leftDoor")
	if leaf == null:
		return
	var hole := _named(door, "doorFrameHoleRight" if inward else "doorFrameHoleLeft")
	_cog_stop(record)
	var tween := create_tween()
	tween.tween_method(_cog_set.bind(record, leaf), float(record["deg"]), 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_hide.bind(leaf))
	if hole != null:
		tween.tween_callback(_hide.bind(hole))
	record["tween"] = tween
	var close_sound := create_tween()
	close_sound.tween_interval(0.5)
	close_sound.tween_callback(_cog_sound.bind(_CLOSE_SFX, record["origin"] as Node3D))


func _cog_stop(record: Dictionary) -> void:
	var running: Variant = record.get("tween")
	if running is Tween and (running as Tween).is_valid():
		(running as Tween).kill()
	record["tween"] = null


func _cog_set(degrees: float, record: Dictionary, leaf: Node3D) -> void:
	record["deg"] = degrees
	_set_leaf(degrees, leaf)


## The door sound comes from that doorway, like SoundInterval(node=rightDoor).
func _cog_sound(path: String, at: Node3D) -> void:
	if at == null or not is_instance_valid(at):
		return
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var speaker := ToonAudio.effect_3d()
	speaker.stream = stream
	at.add_child(speaker)
	speaker.play()
	speaker.finished.connect(speaker.queue_free)


## DistributedDoor.enterOpening, then avatarEnqueueTrack, then avatarEnterDoorTrack.
## The right leaf waits 0.4s and swings for 0.6s. The lineup takes that same second.
func _open_and_go(toon: Node, pick: int, origin: Node3D) -> void:
	var door := origin.get_parent() as Node3D
	_drop_door_parts(door)
	_swing_leaf(door, "rightDoor", "doorFrameHoleRight", 100.0, 0.4)
	_sound(_OPEN_SFX)
	# avatarEnqueueTrack faces the door node's heading 0 and stands on its
	# -Y side. That +Y is through the doorway, not the side the flat sits on.
	var into := _door_forward(origin)
	var right := _right_of(into)
	var feet := _feet(toon)
	var outside := origin.global_position - into * 5.0 + right * 1.5
	var through := origin.global_position + into * 2.0 + right * 1.5
	if feet != null:
		outside.y = feet.global_position.y
		through.y = outside.y
	var facing := rad_to_deg(atan2(-into.x, -into.z))
	await toon._hall_stride(outside, 0.5, facing)
	if not is_instance_valid(self):
		return
	await get_tree().create_timer(0.5).timeout
	if not is_instance_valid(self):
		return
	await toon._walk_into_door(through, true)
	if not is_instance_valid(self):
		return
	trip = "out" if _dests[pick] == _COURT else "in"
	_arrive_index = _arrive[pick]
	ToonLoading.change_to(_dests[pick])


## exitDoorEnterOpening, avatarExitTrack, then exitDoorEnterClosing.
## The left leaf is open as the iris lifts and the toon steps in. It shuts
## over one second, and the close sound starts halfway through that shut.
func play_exit(toon: Node) -> void:
	var origin := _find(get_parent(), "door_origin_%d" % _arrive_index)
	if origin == null:
		if toon != null and toon.has_method("_fade_in"):
			toon.call("_fade_in")
		return
	var door := origin.get_parent() as Node3D
	# Black from the first frame. The room must not show until the door is open
	# and the toon is standing in it, or it flashes up before the fade.
	var cover: ColorRect = toon.call("_blackout") if toon != null else null
	if cover != null:
		cover.color.a = 1.0
	_drop_door_parts(door)
	_swing_leaf(door, "leftDoor", "doorFrameHoleLeft", -100.0, 0.0)
	_sound(_OPEN_SFX)
	await get_tree().create_timer(0.6).timeout
	# A slow load can still be on screen. Fade only once it has gone.
	var loading := get_node_or_null("/root/ToonLoadingScreen") as CanvasLayer
	var give_up := Time.get_ticks_msec() + 4000
	while loading != null and is_instance_valid(loading) and loading.visible and Time.get_ticks_msec() < give_up:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if not is_instance_valid(self) or not is_instance_valid(toon):
		return
	var into := _room_dir(origin, door)
	var right := _right_of(into)
	var feet := _feet(toon)
	var start := origin.global_position - right * 1.5
	var goal := start + into * 6.0
	if feet != null:
		start.y = _floor_y(origin, start + into * 1.0, feet.global_position.y, feet)
		goal.y = _floor_y(origin, goal, start.y, feet)
		feet.global_position = start
	var facing := rad_to_deg(atan2(-into.x, -into.z))
	# The courtyard's Cogs use these doors too, so the Toon ends up beside their way.
	if feet is CollisionObject3D:
		var skip: Array[RID] = [(feet as CollisionObject3D).get_rid()]
		goal = preload("res://scenes/streets/safe_spot.gd").beside(get_parent() as Node3D, goal, facing, skip)
	if cover != null and is_instance_valid(cover):
		var fade := create_tween()
		fade.tween_property(cover, "color:a", 0.0, 0.2)
	await toon._hall_stride(goal, 0.2, facing)
	if cover != null and is_instance_valid(cover):
		cover.queue_free()
	_close_leaf(door, "leftDoor", "doorFrameHoleLeft", -100.0)
	# The leaf takes a second to shut. Then the closed door is solid again.
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(self) and is_instance_valid(door):
		_restore_door_parts(door)


static func _door_forward(origin: Node3D) -> Vector3:
	var forward := origin.global_basis.y
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return Vector3(0.0, 0.0, -1.0)
	return forward.normalized()


static func _right_of(into: Vector3) -> Vector3:
	var right := into.cross(Vector3.UP)
	if right.length_squared() < 0.0001:
		return Vector3.RIGHT
	return right.normalized()


func _swing_leaf(door: Node3D, leaf_name: String, hole_name: String, degrees: float, delay: float) -> void:
	if door == null:
		return
	var leaf := _named(door, leaf_name)
	if leaf == null:
		return
	_remember(leaf)
	_drop_solid(leaf)
	var hole := _named(door, hole_name)
	_separate(door, leaf, hole)
	var tween := create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_callback(_show_tree.bind(leaf))
	if hole != null:
		tween.tween_callback(_show_tree.bind(hole))
	tween.tween_method(_set_leaf.bind(leaf), 0.0, degrees, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _close_leaf(door: Node3D, leaf_name: String, hole_name: String, degrees: float) -> void:
	var leaf := _named(door, leaf_name)
	if leaf == null:
		return
	var hole := _named(door, hole_name)
	var tween := create_tween()
	tween.tween_method(_set_leaf.bind(leaf), degrees, 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_hide.bind(leaf))
	if hole != null:
		tween.tween_callback(_hide.bind(hole))
	var close_sound := create_tween()
	close_sound.tween_interval(0.5)
	close_sound.tween_callback(_sound.bind(_CLOSE_SFX))


## The closed flat, the black frame hole, and the leaf's front face all sit on
## the same plane in the export. Panda kept them apart with draw order; here
## they flicker against each other while a door is open and as it shuts. The
## leaf moves back toward the lobby and the hole forward toward the yard by
## half an inch, which is too small to see but clear of the flat.
const _SEPARATE := 0.05


func _separate(door: Node3D, leaf: Node3D, hole: Node3D) -> void:
	var origin := _named(door, "door_origin")
	if origin == null:
		return
	var into := _door_forward(origin)
	_shift_once(leaf, into * _SEPARATE)
	_shift_once(hole, -into * _SEPARATE)


func _shift_once(node: Node3D, offset: Vector3) -> void:
	if node == null or node.has_meta("separated"):
		return
	node.set_meta("separated", true)
	node.global_position += offset


func _remember(leaf: Node3D) -> void:
	if not leaf.has_meta("closed_basis"):
		leaf.set_meta("closed_basis", leaf.transform.basis)


func _set_leaf(degrees: float, leaf: Node3D) -> void:
	if not is_instance_valid(leaf) or not leaf.has_meta("closed_basis"):
		return
	var closed: Basis = leaf.get_meta("closed_basis")
	# LerpHprInterval turns the leaf's heading, which is a turn about the
	# world's up axis. The leaf's parent lies on its side in the export (its
	# local +Z is world up), so the hinge axis is world up seen from the parent.
	var axis := Vector3.UP
	var parent := leaf.get_parent() as Node3D
	if parent != null:
		axis = parent.global_basis.inverse() * Vector3.UP
		if axis.length_squared() < 0.0001:
			axis = Vector3.UP
		axis = axis.normalized()
	leaf.transform.basis = Basis(axis, deg_to_rad(degrees)) * closed


func _named(door: Node, part_name: String) -> Node3D:
	if door == null:
		return null
	return _named_under(door, part_name, true)


func _named_under(node: Node, part_name: String, skip: bool) -> Node3D:
	var node_name := String(node.name)
	if not skip and node is Node3D and (node_name == part_name or node_name.begins_with(part_name)):
		return node as Node3D
	for child in node.get_children():
		var found := _named_under(child, part_name, false)
		if found != null:
			return found
	return null


## The leaves, the closed flat, and the frame holes of one door. In the
## courtyard each door has its own node, but in the lobby the door hangs off
## twoStairsAll with the stairs and the landing, so only these parts may lose
## their collision while a toon walks the doorway.
const _DOOR_PARTS: PackedStringArray = ["leftDoor", "rightDoor", "doorDoubleFlat", "doorFrameHoleLeft", "doorFrameHoleRight"]


func _drop_door_parts(door: Node) -> void:
	for part_name in _DOOR_PARTS:
		_drop_solid(_named(door, part_name))


func _restore_door_parts(door: Node) -> void:
	for part_name in _DOOR_PARTS:
		_restore_solid(_named(door, part_name))


func _drop_solid(node: Node) -> void:
	if node == null:
		return
	if node is CollisionObject3D:
		var body := node as CollisionObject3D
		if not body.has_meta("solid"):
			body.set_meta("solid", Vector2i(body.collision_layer, body.collision_mask))
		body.collision_layer = 0
		body.collision_mask = 0
	for child in node.get_children():
		_drop_solid(child)


func _restore_solid(node: Node) -> void:
	if node == null:
		return
	if node is CollisionObject3D and node.has_meta("solid"):
		var body := node as CollisionObject3D
		var kept: Vector2i = body.get_meta("solid")
		body.collision_layer = kept.x
		body.collision_mask = kept.y
		body.remove_meta("solid")
	for child in node.get_children():
		_restore_solid(child)


func _show_tree(node: Node) -> void:
	if node is Node3D:
		(node as Node3D).visible = true
	for child in node.get_children():
		_show_tree(child)


func _hide(node: Node) -> void:
	if node is Node3D:
		(node as Node3D).visible = false
	for child in node.get_children():
		_hide(child)


func _sound(path: String) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var speaker := ToonAudio.effect_player()
	speaker.stream = stream
	speaker.volume_db = -4.0
	add_child(speaker)
	speaker.play()
	speaker.finished.connect(speaker.queue_free)


static func _room_dir(origin: Node3D, door: Node) -> Vector3:
	var forward := origin.global_basis.y
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		forward = Vector3(0.0, 0.0, -1.0)
	else:
		forward = forward.normalized()
	var host := door if door != null else origin.get_parent()
	if host == null:
		return forward
	# The closed picture sits a fraction of a foot in front of the origin.
	# Land on the other side, which is the room this door opens into.
	var side := _slab_side(host, origin.global_position, forward)
	var picked := forward
	if side.y >= 1.0 and side.x / side.y > 0.05:
		picked = -forward
	# Check the guess against the floor. The room side has floor running well
	# away from the door; the back of the doorway ends in a short step. In the
	# lobby the door hangs off the stairs model, which fools the slab test above.
	var ahead := _floor_reach(origin, picked)
	var behind := _floor_reach(origin, -picked)
	if behind > ahead:
		return -picked
	return picked


## How many of the probes 4, 8, 12 and 16 feet out from the door find floor
## near the door's height.
static func _floor_reach(origin: Node3D, dir: Vector3) -> int:
	if origin == null or not origin.is_inside_tree():
		return 0
	var world := origin.get_world_3d()
	if world == null:
		return 0
	var base := origin.global_position
	var found := 0
	for step in [4.0, 8.0, 12.0, 16.0]:
		var spot: Vector3 = base + dir * step
		var query := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 4.0, spot + Vector3.DOWN * 4.0)
		if not world.direct_space_state.intersect_ray(query).is_empty():
			found += 1
	return found


## The top of the floor the toon lands on. The door origin sits a few inches
## under the floor surface in these exports (23.15 against a 23.44 landing in
## the lobby), and a toon set there drops through a thin floor. Looks straight
## down from a little above the spot; keeps fallback when nothing is there.
static func _floor_y(origin: Node3D, spot: Vector3, fallback: float, skip: Node3D = null) -> float:
	if origin == null or not origin.is_inside_tree():
		return fallback + 0.5
	var world := origin.get_world_3d()
	if world == null:
		return fallback + 0.5
	var from := Vector3(spot.x, origin.global_position.y + 3.0, spot.z)
	var to := Vector3(spot.x, origin.global_position.y - 3.0, spot.z)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	if skip is CollisionObject3D:
		query.exclude = [(skip as CollisionObject3D).get_rid()]
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return fallback + 0.5
	return float((hit["position"] as Vector3).y) + 0.05


static func _slab_side(node: Node, spot: Vector3, forward: Vector3) -> Vector2:
	var sum := 0.0
	var count := 0.0
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var center := mesh.global_position
		if mesh.mesh != null:
			center = mesh.global_transform * mesh.get_aabb().get_center()
		sum += (center - spot).dot(forward)
		count += 1.0
	for child in node.get_children():
		var part := _slab_side(child, spot, forward)
		sum += part.x
		count += part.y
	return Vector2(sum, count)


static func _find(node: Node, wanted: String) -> Node3D:
	if node == null:
		return null
	if node is Node3D and String(node.name) == wanted:
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, wanted)
		if found != null:
			return found
	return null
