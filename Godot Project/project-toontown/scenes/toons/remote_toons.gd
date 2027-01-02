extends Node
class_name RemoteToons

## Other players are DistributedToon copies. The owner walks a local toon.
## Everyone else is built with show_style from that toon's DNA and plays the
## anim state the owner published. The owner's doodle is on the estate with
## them, and a battle call uses the published look. Poses arrive about five times a second, the old smooth-node
## broadcast, and this fills in the frames between them.

const _WORN_HEAD := preload("res://scenes/cogs/worn_head.gd")
const _WORN_SUIT := preload("res://scenes/cogs/worn_suit.gd")
const _CHEESY := preload("res://scenes/toons/cheesy.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _LOAD_AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _PERIOD := 0.2
## Render one broadcast behind the newest pose, between the two snapshots
## that bracket that time. Chasing the latest packet is what rubber-bands.
const _INTERP_DELAY := 0.2
const _SNAP_BUFFER := 8
# Farther than ~run travels in a few broadcasts. A door or ~tp is much farther.
const _SNAP := 96.0
## Toons bump into each other, as in the original. This is how close two of them can stand.
const _ROOM := 1.2
## Above or below this, they are on different floors or one is jumping over the other.
const _TALL := 2.6
## Pushing at somebody this long lets a toon past, so nobody can block a doorway.
const _PATIENCE := 1.2
const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _DOODLE := preload("res://scenes/pets/doodle.gd")
const _AWAY := preload("res://scenes/toons/away_watch.gd")
const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _PORTAL := preload("res://scenes/playgrounds/teleport_portal.gd")
const _ACTS := preload("res://scenes/playgrounds/teleport_acts.gd")
const _DOOR := preload("res://scenes/interiors/door_motion.gd")
const _SHOP_DOOR := preload("res://scenes/interiors/shop_door.gd")
const _HOUSE_DOOR := preload("res://scenes/interiors/house_door.gd")
const _GAG_DOOR := preload("res://scenes/interiors/gag_shop_door.gd")
const _PET_DOOR := preload("res://scenes/interiors/pet_shop_door.gd")
const _KART_DOOR := preload("res://scenes/interiors/kart_shop_door.gd")
const _HALL_DOOR := preload("res://scenes/interiors/toon_hall_door.gd")
const _LIB_DOOR := preload("res://scenes/interiors/library_door.gd")
const _BANK_DOOR := preload("res://scenes/interiors/bank_door.gd")
const _HQ_DOOR := preload("res://scenes/interiors/toon_hq_door.gd")
const _TELEPORT_SFX := "res://assets/audio/sfx/AV_teleport.ogg"
# Toon.getTeleportOutTrack. The hole leaves the hand at 1.708 and the clip ends at 3.4.
const _OUT_TIME := 3.4
const _SOUND_AT := 0.5
const _DROP_AT := 1.708
const _IN_OPEN := 0.3
const _IN_HOLD := 0.6
const _JUMP_FROM := 0.45

## The Cog suit this player has on in a boss lobby, as [department, rank, level]. playground_toon.gd
## sets it.
var worn_suit: Array = []
var _world: Node
var _body: Node3D
var _actor: ToonActor
var _tags: Nametags
var _own_tags := false
var _place := ""
var _wait := 0.0
var _heading := 0.0
var _speed := 0.0
var _turning := false
var _jumping := false
var _hidden := false
var _anim := ""
var _arrival := false
var _clip_pose := -1.0
## When the last word about each Toon came in.
var _told_at: Dictionary = {}
var _sent_pose_anim := ""
var _silent := 0.0
var _door_path := ""
var _door_kind := ""
var _door_stamp := 0
var _door_pos := Vector3.ZERO
var _door_tokens: Dictionary = {}
var _fishing := false
var _fish_pose := -1.0
var _fish_rod := 0
var _sent_gm := -1
var _sent_effect := 0
var _meter: LaffMeter
var _puppets: Dictionary = {}
var _pins: Dictionary = {}
## How long this toon has been pushing straight at somebody, and whether they are let through.
var _pushing := 0.0
var _slipping := false


## Inside a Cog building. It is part of the street, so the place alone does not say so.
func _upstairs() -> bool:
	var building := _world.get_node_or_null("CogBuilding") if _world != null else null
	return building != null and bool(building.call("inside"))


func bind(world: Node, body: Node3D, actor: ToonActor, tags: Nametags) -> void:
	_world = world
	_body = body
	_actor = actor
	_tags = tags
	_place = _place_of(world)
	if _tags == null:
		_own_tags = true
		_tags = Nametags.new()
		_tags.name = "RemoteNametags"
		var layer := CanvasLayer.new()
		layer.layer = 0  # Under the screen UI.
		add_child(layer)
		add_child(_tags)
		_tags.layer = layer
	add_to_group("remote_toons")
	var net := ToonNet.live()
	if net != null and not net.state_changed.is_connected(_on_state):
		net.state_changed.connect(_on_state)
	_watch_puppets()
	for channel in ToonNet.channels("toon:"):
		_apply(channel)


func note(heading: float, speed: float, turning: bool, jumping: bool, hidden: bool) -> void:
	var anim := _anim_name(speed, turning, jumping)
	var changed := anim != _anim or hidden != _hidden or _fishing or _arrival
	_heading = heading
	_speed = speed
	_turning = turning
	_jumping = jumping
	_hidden = hidden
	_anim = anim
	_arrival = false
	_fishing = false
	_fish_pose = -1.0
	if changed:
		_wait = 0.0


## Something else placed this Toon, like a seat in an elevator, so the others see the way it
## faces there and not the way it last walked.
func turn(heading: float) -> void:
	if absf(wrapf(heading - _heading, -180.0, 180.0)) > 15.0:
		_wait = 0.0
	_heading = heading


## The trolley publishes sit instead of a walk speed. A change goes out immediately.
func note_anim(heading: float, anim: String) -> void:
	# The teleport movie owns the channel until the hole finishes.
	if _arrival:
		return
	var changed := anim != _anim or _fishing
	_heading = heading
	_speed = 0.0
	_turning = false
	_jumping = false
	_anim = anim
	_fishing = false
	_fish_pose = -1.0
	if changed:
		_wait = 0.0


## Teleport out and teleport in. pose is seconds into that movie.
func note_clip(heading: float, anim: String, pose: float) -> void:
	var changed := anim != _anim or not _arrival
	_heading = heading
	_speed = 0.0
	_turning = false
	_jumping = false
	_hidden = false
	_fishing = false
	_fish_pose = -1.0
	_arrival = true
	_anim = anim
	_clip_pose = pose
	if changed:
		_wait = 0.0


func published_anim() -> String:
	return _anim


## DistributedDoor.setState. The owner names the door they just opened.
func note_door(door: Node3D, kind: String) -> void:
	if door == null or not is_instance_valid(door):
		return
	var scene := get_tree().current_scene if get_tree() != null else null
	if scene == null:
		return
	_door_path = str(scene.get_path_to(door))
	_door_kind = kind
	_door_pos = door.global_position
	_door_stamp = Time.get_ticks_msec()
	_wait = 0.0


## The fishing spot plays castlong by pose time. pose is -1 when the clip runs on its own.
func note_fishing(heading: float, anim: String, pose: float, rod: int) -> void:
	if _arrival:
		return
	var changed := anim != _anim or rod != _fish_rod or absf(pose - _fish_pose) > 0.12 or not _fishing
	_heading = heading
	_speed = 0.0
	_turning = false
	_jumping = false
	_hidden = false
	_anim = anim
	_fishing = true
	_fish_pose = pose
	_fish_rod = rod
	if changed:
		_wait = 0.0


func _process(delta: float) -> void:
	if _own_tags and _tags != null:
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			_tags.camera = camera
		_tags.place()
	# setGM is broadcast with the toon. Send the new icon on this frame.
	if MagicWords.gm_type() != _sent_gm:
		_wait = 0.0
	if _actor != null and is_instance_valid(_actor) and _actor.effect() != _sent_effect:
		_wait = 0.0
	# A teleport, the shticker book, or an emote replaces the walk the moment it starts.
	var posed := ""
	if _actor != null and is_instance_valid(_actor) and not _arrival:
		posed = _actor.remote_anim()
	if posed != _sent_pose_anim:
		_sent_pose_anim = posed
		_wait = 0.0
	# Loading takes one long frame, and that does not count.
	_silent += minf(delta, 0.05)
	_wait -= delta
	if _wait <= 0.0:
		_wait = _PERIOD
		# A Cog HQ trip can get its number a moment after the room opens.
		if _TRIPS.inside(_VISIT.plain(_place)):
			_place = _place_of(_world)
		# A new scene says what the Toon is doing a moment later. Until then the others would
		# see a Toon standing there before the arrival hole opens.
		if _anim != "" or _silent > 1.0:
			_send()
		_look_again()
	_move_puppets(delta)
	if _WORN_SUIT.lobby(_place) != "":
		_dress_puppets(delta)


func _send() -> void:
	if _body == null or _actor == null or not is_instance_valid(_body):
		return
	var style := ToonRoster.selected_style()
	if style == null:
		return
	var where := _body.global_position
	var av := ToonRoster.avatar_id()
	var gm := MagicWords.gm_type()
	var laff := _laff()
	_sent_gm = gm
	_sent_effect = _actor.effect()
	_actor.set_meta("av", av)
	_actor.set_meta("gm", gm)
	var pet_dna: Array = []
	var pet_name := ""
	var pet_x := where.x
	var pet_y := where.y
	var pet_z := where.z
	var pet_yaw := 0.0
	var pet_anim := "neutral"
	var pet_trick: Array = [0, -1, 0]
	var pet_mood := "neutral"
	var pet_find: Array = [0, 0]
	var record := _KENNEL.current()
	var mine = _world.get_node_or_null("Doodle") if _world != null else null
	var pet_present := false
	var pet_facts := {}
	if not record.is_empty():
		pet_facts = _KENNEL.battle_facts()
		for number in record.get("dna", []):
			pet_dna.append(int(number))
		pet_name = String(record.get("name", ""))
		if mine is Node3D and is_instance_valid(mine) and not bool(mine.get("away")):
			var body := mine as Node3D
			pet_present = true
			pet_x = body.global_position.x
			pet_y = body.global_position.y
			pet_z = body.global_position.z
			pet_yaw = body.rotation.y
			pet_anim = String(body.call("clip_name"))
			pet_mood = String(body.call("feeling"))
			pet_trick = (body.get("trick_told") as Array).duplicate()
			pet_find = (body.get("find_told") as Array).duplicate()
	var worn := _CLOSET.accessory_ids()
	# A quest close-up hides the local mesh because the camera sits on that
	# spot. Other toons still see you standing where the movie left you.
	var anim := _anim
	var clip_pose := -1.0
	if _arrival:
		clip_pose = _clip_pose
	else:
		var posed := "" if _anim.begins_with("sling-") or _anim.begins_with("ride-") else _actor.remote_anim()
		if posed != "":
			anim = posed
			clip_pose = _actor.remote_pose_time()
	var concealed := _hidden or not _actor.visible
	if _world != null and _world.has_method("in_cutscene") and bool(_world.call("in_cutscene")):
		concealed = false
	# The arrival hole hides the local mesh until the leap. Other toons still play it.
	if not MagicWords.ghosting() and (_arrival or anim == "teleport" or anim == "book" or _battle_clip(anim)):
		concealed = false
	ToonNet.submit("toon:%d" % ToonNet.peer_id(), {
		"district": ToonNet.district_id(),
		"district_name": ToonNet.district_name(),
		"place": _place,
		"upstairs": _upstairs(),
		"spot": _VISIT.plain(_place).get_file().get_basename().replace("_", " "),
		"av": av,
		"name": style.display_name(),
		"guild": preload("res://scenes/guilds/guild_book.gd").called(),
		"guild_ink": preload("res://scenes/guilds/guild_book.gd").ink(),
		"title": _title(),
		"x": where.x,
		"y": where.y,
		"z": where.z,
		"heading": _heading,
		"speed": _speed,
		"anim": anim,
		"clip_pose": clip_pose,
		"door_path": _door_path if _door_stamp > 0 and Time.get_ticks_msec() - _door_stamp < 3000 else "",
		"door_kind": _door_kind if _door_stamp > 0 and Time.get_ticks_msec() - _door_stamp < 3000 else "",
		"door_stamp": _door_stamp if _door_stamp > 0 and Time.get_ticks_msec() - _door_stamp < 3000 else 0,
		"door_x": _door_pos.x,
		"door_y": _door_pos.y,
		"door_z": _door_pos.z,
		"fishing": _fishing,
		"pose": _fish_pose,
		"rod": _fish_rod,
		"gm": gm,
		"hp": laff.x,
		"max_hp": laff.y,
		"held": _held(),
		"promo": [
			DisguisePage.ready_for_promotion(0),
			DisguisePage.ready_for_promotion(1),
			DisguisePage.ready_for_promotion(2),
			DisguisePage.ready_for_promotion(3),
			DisguisePage.ready_for_promotion(4),
		],
		"story_waits": _story_waits(),
		"boss_promos": [
			DisguisePage.promotions(0),
			DisguisePage.promotions(1),
			DisguisePage.promotions(2),
			DisguisePage.promotions(3),
			DisguisePage.promotions(4),
		],
		"ghost": MagicWords.ghosting(),
		# What shows, so nobody else has to know where effects are off or when they end.
		"effect": _sent_effect,
		"asleep": _actor.asleep(),
		"away": _AWAY.away(),
		"instant_kill": MagicWords.instant_kill(),
		"hidden": concealed,
		"style": _public_look(style),
		"accessories": worn,
		"pet_name": pet_name,
		"pet_dna": pet_dna,
		"pet_present": pet_present,
		"pet_skill": pet_facts.get("skill", []),
		"pet_happy": bool(pet_facts.get("happy", true)),
		"pet_x": pet_x,
		"pet_y": pet_y,
		"pet_z": pet_z,
		"pet_yaw": pet_yaw,
		"pet_anim": pet_anim,
		"pet_trick": pet_trick,
		"pet_mood": pet_mood,
		"pet_find": pet_find,
		"parcel": _actor.carrying_parcel(),
		"suit_type": _sellbot_type(),
		"suit_level": int(DisguisePage.suit_progress(3).get("level", 0)),
		"suit_ready": DisguisePage.suit_complete(3),
		"proto_suit": _protobot_suit(),
		"cog_head": DisguisePage.cog_head(),
		"worn_suit": worn_suit,
		"exp": _experience(),
	})


func _experience() -> Array:
	var loadout := ToonLoadout.for_selected()
	var points: Array = []
	if loadout == null:
		return points
	for track in ToonLoadout.TRACK_COUNT:
		points.append(loadout.experience_of(track))
	return points


func _sellbot_type() -> int:
	# A finished suit is the one they are climbing. Otherwise the elevator uses a Cold Caller.
	if not DisguisePage.suit_complete(3):
		return 0
	return clampi(int(DisguisePage.suit_progress(3).get("type", 0)), 0, 7)


## The rank and level the C.R.D.'s volunteers are dressed as.
func _protobot_suit() -> Array:
	var progress := DisguisePage.suit_progress(4)
	var rank := clampi(int(progress.get("type", 0)), 0, 7) if DisguisePage.suit_complete(4) else 0
	return [rank, int(progress.get("level", 0)) + 1]


func _title() -> int:
	var tasks := ToonTasks.live()
	return 0 if tasks == null or tasks.title_text() == "" else int(tasks.line["title"])


## Boarding Groups for the C.R.D. need to know who may not see him yet.
func _story_waits() -> bool:
	var tasks := ToonTasks.live()
	return tasks != null and tasks.crd_waits()


func _held() -> bool:
	var host := get_parent()
	if host == null:
		return false
	# This node sits inside the toon. The hall and lobby scenes put it beside one.
	var toon := host if "_battle_hold" in host else host.get_node_or_null("PlaygroundToon")
	if toon == null or not ("_battle_hold" in toon):
		return false
	return bool(toon.get("_battle_hold"))


func _laff() -> Vector2i:
	if _meter != null and is_instance_valid(_meter) and _meter.loadout() != null:
		var followed := _meter.loadout()
		return Vector2i(followed.hp, followed.max_hp)
	_meter = null
	if _world == null:
		return Vector2i(15, 15)
	for node in _world.find_children("", "LaffMeter", true, false):
		var meter := node as LaffMeter
		if meter != null and meter.loadout() != null:
			_meter = meter
			var followed := meter.loadout()
			return Vector2i(followed.hp, followed.max_hp)
	return Vector2i(15, 15)


func _on_state(channel: String) -> void:
	if channel.begins_with("toon:"):
		_told_at[channel] = Time.get_ticks_msec()
		_apply(channel)


## Nothing comes in about a Toon who stands still. This looks at the last word about them again,
## so one who was hidden for a moment shows, and one who is still on the way in gets here.
func _look_again() -> void:
	var now := Time.get_ticks_msec()
	for channel: String in ToonNet.channels("toon:"):
		if now - int(_told_at.get(channel, 0)) > 300:
			_apply(channel, true)


func _apply(channel: String, again := false) -> void:
	var peer := channel.trim_prefix("toon:").to_int()
	if peer == ToonNet.peer_id():
		return
	var state := ToonNet.latest(channel)
	if state.is_empty() or int(state.get("district", -1)) != ToonNet.district_id() or String(state.get("place", "")) != _place:
		# Leaving the zone used to delete the toon on the spot. Finish the hole first.
		if _keep_teleport(peer):
			return
		_drop(peer)
		return
	if bool(state.get("ghost", false)) or bool(state.get("hidden", false)):
		_hide(peer)
		return
	var puppet: Dictionary = _puppets.get(peer, {})
	var actor := _actor_in(puppet)
	if actor != null and not is_instance_valid(actor):
		actor = null
	if actor == null:
		actor = _actor_on_puppet(peer)
		if actor != null:
			puppet["actor"] = actor
	var style_key := _style_key(state.get("style", {})) + "|" + _worn_key(state.get("accessories", {}))
	var glove_key := _glove_key(state.get("style", {}))
	var fresh := actor == null or not is_instance_valid(actor)
	if fresh:
		if _await_spawn(peer, puppet):
			puppet["pending"] = state
			if int(puppet.get("pending_at", 0)) == 0:
				puppet["pending_at"] = Time.get_ticks_msec()
				# The wait is long enough to read their gloves in the background.
				var look: Variant = state.get("style", {})
				if look is Dictionary:
					for path in _GLOVE_BOOK.files(str((look as Dictionary).get("glove", ""))):
						_LOAD_AHEAD.ask(path)
			_puppets[peer] = puppet
			return
		actor = _create(state)
		var holder := _puppet_node(peer)
		if holder != null and actor != null:
			actor.reparent(holder)
		if actor == null:
			return
		var tag: Control = null
		if _tags != null:
			tag = _tags.add(actor, String(state.get("name", ToonActor.name_of(actor))), "toon")
		var kept_pet = puppet.get("pet")
		var kept_key := String(puppet.get("pet_key", ""))
		puppet = {"actor": actor, "tag": tag, "style": style_key, "gloves": glove_key, "pet": kept_pet, "pet_key": kept_key}
	elif String(puppet.get("style", "")) != style_key:
		var the_dressed := ToonStyle.from_dict(state.get("style", {}))
		# The new body needs its own head back. The suit goes on again right after.
		_undress(puppet)
		actor.show_style(the_dressed)
		_wear(actor, state)
		puppet["style"] = style_key
		puppet["gloves"] = glove_key
	elif String(puppet.get("gloves", "")) != glove_key:
		# Only the paint is new, so the body and what it is doing stay.
		actor.change_gloves(ToonStyle.from_dict(state.get("style", {})))
		puppet["gloves"] = glove_key
	# Somebody who walks into view already has theirs on.
	actor.set_effect(_CHEESY.known(int(state.get("effect", 0))), not fresh and actor.visible)
	var target := Vector3(float(state.get("x", 0.0)), float(state.get("y", 0.0)), float(state.get("z", 0.0)))
	# ~run covers more than a normal step between broadcasts. Snapping that
	# gap plants the toon on each packet, so the walk never reads. Only a
	# real teleport should jump.
	var jumped := actor.global_position.distance_squared_to(target) > _SNAP * _SNAP
	if jumped:
		actor.global_position = target
		puppet["snaps"] = []
	puppet["pos"] = target
	puppet["heading"] = float(state.get("heading", 0.0))
	# While words about somebody on the move are late, they are not standing still.
	if not again or is_zero_approx(float(state.get("speed", 0.0))):
		_remember_snap(puppet, target, float(puppet["heading"]))
	puppet["speed"] = float(state.get("speed", 0.0))
	puppet["anim"] = String(state.get("anim", "neutral"))
	if not again or fresh:
		puppet["clip_pose"] = float(state.get("clip_pose", -1.0))
		puppet["pose_msec"] = Time.get_ticks_msec()
	puppet["departing"] = false
	puppet["asleep"] = bool(state.get("asleep", false))
	puppet["fishing"] = bool(state.get("fishing", false))
	if String(state.get("name", "")) != "":
		puppet["called"] = String(state["name"])
	puppet["pose"] = float(state.get("pose", -1.0))
	puppet["rod"] = int(state.get("rod", 0))
	puppet["seen"] = true
	puppet["worn_suit"] = state.get("worn_suit", [])
	puppet["cog_head"] = bool(state.get("cog_head", false))
	var swung := int(state.get("door_stamp", 0))
	if swung > 0 and swung != int(puppet.get("door_stamp", 0)):
		puppet["door_stamp"] = swung
		_play_remote_door(String(state.get("door_path", "")), String(state.get("door_kind", "")), Vector3(float(state.get("door_x", 0.0)), float(state.get("door_y", 0.0)), float(state.get("door_z", 0.0))))
	_puppets[peer] = puppet
	actor.set_meta("peer", peer)
	actor.set_meta("av", int(state.get("av", 0)))
	actor.set_meta("gm", int(state.get("gm", 0)))
	actor.set_meta("guild", String(state.get("guild", "")).left(24))
	actor.set_meta("guild_ink", int(state.get("guild_ink", 0)))
	# Only the number is sent, so nobody can write a title of their own.
	actor.set_meta("title", String(ToonTasks.TITLES.get(int(state.get("title", 0)), "")))
	actor.set_meta("hp", int(state.get("hp", 15)))
	actor.set_meta("max_hp", int(state.get("max_hp", 15)))
	if bool(actor.get_meta("ran_home", false)) and jumped:
		actor.set_meta("ran_home", false)
	elif bool(actor.get_meta("gone_sad", false)) or bool(actor.get_meta("ran_home", false)):
			actor.visible = false
			var hidden_tag: Control = puppet.get("tag")
			if hidden_tag != null:
				hidden_tag.visible = false
			var sad_pet = puppet.get("pet")
			if sad_pet is Node3D and is_instance_valid(sad_pet):
				(sad_pet as Node3D).visible = false
			return
	var dressed: Variant = state.get("style", {})
	if dressed is Dictionary:
		actor.set_meta("style", dressed)
	actor.visible = true
	actor.hold_parcel(bool(state.get("parcel", false)))
	var shown: Control = puppet.get("tag")
	if shown != null:
		shown.visible = true
	_sync_pet(peer, puppet, state)


func claim_puppet(node: Node3D) -> void:
	if node == null:
		return
	var peer := int(node.get_meta("peer", 0))
	if peer == 0 or peer == ToonNet.peer_id() or bool(node.get_meta("self_puppet", false)):
		return
	if not node.tree_exiting.is_connected(_puppet_left):
		node.tree_exiting.connect(_puppet_left.bind(peer))
	var arrived := ToonNet.latest("toon:%d" % peer)
	if arrived.is_empty():
		return
	_apply("toon:%d" % peer)


func _puppet_left(peer: int) -> void:
	_drop(peer)


func _watch_puppets() -> void:
	var net := ToonNet.live()
	if net == null:
		return
	var root := net.get_node_or_null("RemotePuppets")
	if root == null:
		return
	for child in root.get_children():
		if child is MultiplayerSpawner:
			continue
		if child is Node3D:
			claim_puppet(child as Node3D)


func _puppet_node(peer: int) -> Node3D:
	var net := ToonNet.live()
	if net == null:
		return null
	var root := net.get_node_or_null("RemotePuppets")
	if root == null:
		return null
	return root.get_node_or_null("ToonPuppet%d" % peer) as Node3D


## Everyone else's toons that are standing in this place.
func shown_toons() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for puppet: Dictionary in _puppets.values():
		var actor := _actor_in(puppet)
		if actor != null and actor.is_inside_tree() and actor.is_visible_in_tree():
			out.append(actor)
	return out


## A freed body can't go into a typed variable, so look before taking it.
func _actor_in(puppet: Dictionary) -> ToonActor:
	var found: Variant = puppet.get("actor")
	return found as ToonActor if is_instance_valid(found) else null


func _actor_on_puppet(peer: int) -> ToonActor:
	var node := _puppet_node(peer)
	if node == null:
		return null
	for child in node.get_children():
		# The last room frees the body it had as this one opens.
		if child is ToonActor and not child.is_queued_for_deletion():
			return child as ToonActor
	return null


func _await_spawn(peer: int, puppet: Dictionary) -> bool:
	if not ToonNet.networked():
		return false
	if _puppet_node(peer) != null:
		return false
	var started := int(puppet.get("pending_at", 0))
	if started == 0:
		return true
	return Time.get_ticks_msec() - started < 1000


func _remember_snap(puppet: Dictionary, pos: Vector3, heading: float) -> void:
	var raw: Variant = puppet.get("snaps", [])
	var snaps: Array = raw if raw is Array else []
	var snap := {
		"t": Time.get_ticks_msec() / 1000.0,
		"pos": pos,
		"heading": heading,
	}
	snaps.append(snap)
	while snaps.size() > _SNAP_BUFFER:
		snaps.pop_front()
	puppet["snaps"] = snaps


func _play_snapshot(actor: ToonActor, puppet: Dictionary) -> void:
	var raw: Variant = puppet.get("snaps", [])
	var snaps: Array = raw if raw is Array else []
	if snaps.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0 - _INTERP_DELAY
	var first: Dictionary = snaps[0] as Dictionary
	if snaps.size() == 1 or now <= float(first["t"]):
		actor.global_position = first["pos"]
		_face(actor, float(first["heading"]))
		return
	var last: Dictionary = snaps[snaps.size() - 1] as Dictionary
	if now >= float(last["t"]):
		actor.global_position = last["pos"]
		_face(actor, float(last["heading"]))
		return
	var index := 0
	while index + 1 < snaps.size() and float((snaps[index + 1] as Dictionary)["t"]) < now:
		index += 1
	var before: Dictionary = snaps[index] as Dictionary
	var after: Dictionary = snaps[index + 1] as Dictionary
	var span := float(after["t"]) - float(before["t"])
	var weight := 0.0
	if span > 0.0001:
		weight = clampf((now - float(before["t"])) / span, 0.0, 1.0)
	var from: Vector3 = before["pos"]
	var toward: Vector3 = after["pos"]
	actor.global_position = from.lerp(toward, weight)
	var turn := angle_difference(deg_to_rad(float(before["heading"])), deg_to_rad(float(after["heading"])))
	_face(actor, float(before["heading"]) + rad_to_deg(turn) * weight)


func _create(state: Dictionary) -> ToonActor:
	var raw: Variant = state.get("style", {})
	if not (raw is Dictionary):
		return null
	var style := ToonStyle.from_dict(raw)
	var actor := ToonActor.new()
	actor.name = style.display_name()
	if _world != null:
		_world.add_child(actor)
	else:
		add_child(actor)
	actor.show_style(style)
	_wear(actor, state)
	actor.hold_parcel(bool(state.get("parcel", false)))
	actor.footsteps = true
	actor.global_position = Vector3(float(state.get("x", 0.0)), float(state.get("y", 0.0)), float(state.get("z", 0.0)))
	_face(actor, float(state.get("heading", 0.0)))
	return actor


func pin(peer: int, point: Vector3, heading: float) -> void:
	_pins[peer] = {"pos": point, "heading": heading}
	var actor := actor_for(peer)
	if actor == null:
		return
	actor.global_position = point
	_face(actor, heading)


func unpin(peer: int) -> void:
	_pins.erase(peer)


func unpin_all() -> void:
	_pins.clear()


func actor_for(peer: int) -> ToonActor:
	var puppet: Dictionary = _puppets.get(peer, {})
	var actor := _actor_in(puppet)
	if actor != null and is_instance_valid(actor):
		return actor
	return null


## The other Toons who are here to be seen, for a doodle to take an interest in.
## What that player's Toon is called.
func name_for(peer: int, fallback: String) -> String:
	var puppet: Dictionary = _puppets.get(peer, {})
	return String(puppet.get("called", fallback))


func people() -> Array[ToonActor]:
	var found: Array[ToonActor] = []
	for peer in _puppets:
		var actor := actor_for(int(peer))
		if actor != null and actor.visible and not bool((_puppets[peer] as Dictionary).get("departing", false)):
			found.append(actor)
	return found


## The speed across the ground with the part that would walk into another toon taken out.
## Nobody is ever pushed, so walking away always works, even from inside each other.
func mind_others(at: Vector3, wanted: Vector2, delta: float) -> Vector2:
	var going := wanted
	var crowded := false
	var blocked := false
	for peer in _puppets:
		if _pins.has(peer):
			continue
		var puppet: Dictionary = _puppets[peer]
		var actor := _actor_in(puppet)
		if actor == null or not actor.is_inside_tree() or not actor.is_visible_in_tree() or bool(puppet.get("departing", false)):
			continue
		var anim := String(puppet.get("anim", ""))
		if anim == "teleport" or anim == "arrival" or anim.begins_with("sit") or anim.begins_with("sling-") or anim.begins_with("ride-"):
			continue
		var gap := actor.global_position - at
		var apart := Vector2(gap.x, gap.z)
		var far := apart.length()
		if absf(gap.y) > _TALL or far < 0.05:
			continue
		crowded = crowded or far < _ROOM + 0.3
		if _slipping:
			continue
		var toward := apart / far
		var into := going.dot(toward)
		var left := maxf(far - _ROOM, 0.0) / maxf(delta, 0.001)
		if into > left:
			going -= toward * (into - left)
			blocked = true
	if not crowded:
		_slipping = false
	_pushing = _pushing + delta if blocked and going.length() < wanted.length() * 0.5 else 0.0
	if _pushing > _PATIENCE:
		_slipping = true
		_pushing = 0.0
	return going


func _move_puppets(delta: float) -> void:
	for peer in _puppets.keys():
		var puppet: Dictionary = _puppets[peer]
		_move_pet(puppet, delta)
		var actor := _actor_in(puppet)
		if actor == null or not is_instance_valid(actor):
			continue
		if bool(puppet.get("departing", false)):
			# In the middle of a battle move, the hole waits until the move is over.
			if GagMovie.holds(actor):
				puppet["depart_late"] = true
				continue
			if bool(puppet.get("depart_late", false)):
				_drop(int(peer))
				continue
			actor.visible = true
			_play_portal(actor, puppet, "teleport")
			if _elapsed_pose(puppet) >= _OUT_TIME:
				_drop(int(peer))
			continue
		if not actor.visible and String(puppet.get("anim", "")) != "arrival":
			continue
		if _pins.has(peer):
			var pinned: Dictionary = _pins[peer]
			actor.global_position = pinned.get("pos", actor.global_position)
			_face(actor, float(pinned.get("heading", 0.0)))
			actor.set_swimming(false)
			# The battle slot used to freeze the body. Duck, lose, and the
			# victory dance are published on the same channel as a teleport.
			var pinned_anim := String(puppet.get("anim", ""))
			var has_pose := float(puppet.get("clip_pose", -1.0)) >= 0.0
			var frame_now := Engine.get_process_frames()
			var posed_frame := int(actor.get_meta("pose_frame", -1))
			var posed_this_frame := posed_frame == frame_now
			var owned := String(actor.get_meta("net_clip", ""))
			var showing := actor.remote_anim()
			if _battle_clip(pinned_anim) and has_pose and not posed_this_frame:
				_clear_portal(actor, puppet)
				actor.hide_remote_book()
				actor.pose_action(pinned_anim, _elapsed_pose(puppet))
				actor.set_meta("net_clip", pinned_anim)
			elif not posed_this_frame and owned != "" and owned == showing:
				actor.release_pose()
				actor.set_locomotion(0.0, false, false, 0.0)
				actor.remove_meta("net_clip")
			continue
		_play_snapshot(actor, puppet)
		var anim := String(puppet.get("anim", "neutral"))
		actor.rest_asleep(bool(puppet.get("asleep", false)) and anim == "neutral")
		# Toon Slingshot poses its own toons. See game_target.gd.
		if anim.begins_with("sling-"):
			_clear_portal(actor, puppet)
			actor.hide_remote_book()
			actor.set_meta("sling", anim)
			continue
		# The train in Cog Nation city puts its riders in their seats. See city_train.gd.
		if anim.begins_with("ride-"):
			_clear_portal(actor, puppet)
			actor.hide_remote_book()
			actor.set_swimming(false)
			actor.set_meta("ride", anim)
			continue
		if actor.has_meta("ride"):
			actor.remove_meta("ride")
			actor.release_pose()
		actor.set_sad(anim == "sad-walk" or anim == "sad-neutral")
		if bool(puppet.get("fishing", false)):
			_clear_portal(actor, puppet)
			_play_fishing(actor, puppet, anim, delta)
			continue
		_drop_pole(puppet)
		if anim == "teleport" or anim == "arrival":
			_play_portal(actor, puppet, anim)
			continue
		if anim == "book":
			_clear_portal(actor, puppet)
			actor.set_swimming(false)
			actor.pose_remote_book(float(puppet.get("clip_pose", 0.0)))
			continue
		if _held_clip(anim) and float(puppet.get("clip_pose", -1.0)) >= 0.0:
			_clear_portal(actor, puppet)
			actor.hide_remote_book()
			actor.set_swimming(false)
			# The lineup pins a toon while the victory dance plays. After the
			# fight, the last "victory" update must not lock the body again.
			# The SpeedChat dance is the same clip, played as a gesture.
			if anim == "victory":
				if String(puppet.get("emote", "")) != "victory":
					puppet["emote"] = "victory"
					actor.play_gesture("victory", 1.0, false)
				continue
			puppet["emote"] = ""
			actor.pose_action(anim, _elapsed_pose(puppet))
			continue
		_clear_portal(actor, puppet)
		actor.hide_remote_book()
		actor.set_swimming(actor.under_water())
		if String(puppet.get("emote", "")) == "victory":
			puppet["emote"] = ""
			actor.clear_gesture()
		if anim == "sit":
			actor.pose_synced_loop("sit")
			continue
		if anim == "sit-start":
			actor.release_pose()
			actor.play_gesture("sit-start", 1.0, false)
			actor.set_locomotion(0.0, false, false, delta)
			continue
		actor.release_pose()
		var speed := float(puppet.get("speed", 0.0))
		if anim == "run":
			actor.set_locomotion(speed if speed >= 8.0 else 9.0, false, false, delta)
		elif anim == "walk":
			var paced := speed
			if paced <= 0.5 or paced >= 8.0:
				paced = 4.0
			actor.set_locomotion(paced, false, false, delta)
		elif anim == "reverse":
			actor.set_locomotion(speed if speed < -0.5 else -4.0, false, false, delta)
		elif anim == "turn":
			actor.set_locomotion(0.0, true, false, delta)
		elif anim == "jump":
			var hopping := speed if absf(speed) > 0.5 else 4.0
			actor.set_locomotion(hopping, false, true, delta)
		elif anim == "sad-walk":
			actor.set_locomotion(speed if absf(speed) > 0.5 else 4.0, false, false, delta)
		elif anim == "sad-neutral":
			actor.set_locomotion(0.0, false, false, delta)
		else:
			actor.set_locomotion(0.0, false, false, delta)


## Everybody in a boss lobby is in a Cog suit. Each player's own game says which one.
func _dress_puppets(delta: float) -> void:
	for peer: int in _puppets:
		var puppet: Dictionary = _puppets[peer]
		var actor := _actor_in(puppet)
		var told: Variant = puppet.get("worn_suit", [])
		var anim := String(puppet.get("anim", ""))
		var wanted: Array = told if told is Array and (told as Array).size() == 3 else []
		# A Toon jumps into the hole as themselves.
		if actor == null or anim == "teleport" or anim == "arrival" or bool(puppet.get("departing", false)):
			wanted = []
		if wanted != puppet.get("suit_on", []):
			_undress(puppet)
			if not wanted.is_empty():
				_dress(puppet, actor, wanted)
		var suit: Variant = puppet.get("suit")
		if actor == null or not is_instance_valid(suit):
			continue
		var worn := suit as StreetCog
		worn.visible = actor.visible
		if not worn.visible:
			continue
		var cog := bool(puppet.get("cog_head", false))
		if cog != bool(puppet.get("cog_on", false)):
			puppet["cog_on"] = cog
			_WORN_HEAD.wear(worn, cog)
		worn.global_position = actor.global_position
		worn.rotation = Vector3(0.0, deg_to_rad(facing(actor)), 0.0)
		worn.play_step(anim in ["walk", "run", "reverse", "turn"], delta)


func _dress(puppet: Dictionary, actor: ToonActor, wanted: Array) -> void:
	puppet["suit_on"] = wanted.duplicate()
	var spec := _WORN_SUIT.spec(str(wanted[0]), int(wanted[1]), int(wanted[2]))
	if spec.is_empty():
		return
	var suit := _WORN_SUIT.put_on(actor.get_parent(), actor, spec)
	if suit == null:
		return
	puppet["suit"] = suit
	puppet["cog_on"] = false
	if _tags != null:
		_tags.dress_suit(actor, _WORN_SUIT.card(actor, spec), float(spec["height"]) + 1.3, suit.find_child("joint_head", true, false) as Node3D)


func _undress(puppet: Dictionary) -> void:
	var suit: Variant = puppet.get("suit")
	var actor := _actor_in(puppet)
	if is_instance_valid(suit):
		_WORN_SUIT.take_off(suit as Node3D, actor)
		if _tags != null and actor != null:
			_tags.undress_suit(actor)
	puppet["suit"] = null
	puppet["suit_on"] = []


func _held_clip(anim: String) -> bool:
	return anim != "neutral" and anim != "walk" and anim != "run" and anim != "reverse" and anim != "turn" and anim != "jump" and anim != "sad-walk" and anim != "sad-neutral" and anim != "sit" and anim != "sit-start"


## Duck, lose, and victory. The teleport hole and the shticker book have their own movies.
func _battle_clip(anim: String) -> bool:
	return _held_clip(anim) and anim != "teleport" and anim != "arrival" and anim != "book"


func _elapsed_pose(puppet: Dictionary) -> float:
	var base := float(puppet.get("clip_pose", 0.0))
	var stamp := int(puppet.get("pose_msec", 0))
	if stamp <= 0:
		return base
	return base + float(Time.get_ticks_msec() - stamp) / 1000.0


func _keep_teleport(peer: int) -> bool:
	var puppet: Dictionary = _puppets.get(peer, {})
	if puppet.is_empty():
		return false
	if String(puppet.get("anim", "")) != "teleport":
		return false
	if bool(puppet.get("departing", false)):
		return true
	if _elapsed_pose(puppet) >= _OUT_TIME:
		return false
	puppet["departing"] = true
	_puppets[peer] = puppet
	return true


func _play_portal(actor: ToonActor, puppet: Dictionary, anim: String) -> void:
	actor.hide_remote_book()
	actor.set_swimming(false)
	actor.show_shadow(false)
	var tag: Control = puppet.get("tag")
	var pose := _elapsed_pose(puppet)
	if anim == "teleport":
		if pose >= _OUT_TIME:
			_clear_portal(actor, puppet)
			actor.visible = false
			if tag != null:
				tag.visible = false
			return
		actor.visible = true
		if _play_act(actor, puppet, true, pose):
			return
		actor.set_hole_clip(true, actor.global_position.y)
		actor.pose_action("teleport", pose)
		_stretch(actor, puppet, _PORTAL.dive_shape(pose))
		var hole := _ensure_hole(actor, puppet, pose < _DROP_AT)
		if hole != null:
			hole.call("pose_at", pose)
		if pose >= _SOUND_AT and not bool(puppet.get("sounded", false)):
			puppet["sounded"] = true
			_play_teleport_sound(actor)
		return
	var leap := actor.action_length("leap")
	var total := _IN_OPEN + _IN_HOLD + _IN_OPEN
	if leap > _JUMP_FROM:
		total = maxf(total, _IN_OPEN + (leap - _JUMP_FROM))
	if _PORTAL.worn_by(actor).has("act"):
		total = _ACTS.BACK
	if pose >= total:
		_clear_portal(actor, puppet)
		actor.visible = true
		if tag != null:
			tag.visible = true
		actor.release_pose()
		actor.set_locomotion(0.0, false, false, 0.016)
		return
	if _play_act(actor, puppet, false, pose):
		if tag != null:
			tag.visible = actor.visible
		return
	var landing := _ensure_hole(actor, puppet, false)
	if landing != null:
		if not bool(puppet.get("hole_set", false)):
			puppet["hole_set"] = true
			landing.global_transform = actor.global_transform
			landing.global_position = actor.to_global(Vector3(0.0, -2.4, 0.0))
		landing.call("pose_at", _arrival_hole(pose))
	if pose < _IN_OPEN:
		actor.visible = false
		if tag != null:
			tag.visible = false
		return
	actor.visible = true
	if tag != null:
		tag.visible = true
	actor.set_hole_clip(false, 0.0)
	actor.pose_action("leap", _JUMP_FROM + (pose - _IN_OPEN))
	_stretch(actor, puppet, _PORTAL.pop_shape(pose - _IN_OPEN))


## A teleport with an act of its own. False for the ones that use a hole.
func _play_act(actor: ToonActor, puppet: Dictionary, going: bool, pose: float) -> bool:
	var act: Variant = puppet.get("act")
	if not is_instance_valid(act) or bool(act.going) != going:
		if is_instance_valid(act):
			act.finish()
		act = _ACTS.start(actor, going)
		if act == null:
			puppet.erase("act")
			return false
		act.watched = true
		puppet["act"] = act
	act.go(pose)
	return true


func _stretch(actor: ToonActor, puppet: Dictionary, shape: Vector3) -> void:
	if not puppet.has("own_size"):
		puppet["own_size"] = actor.scale
	actor.scale = (puppet["own_size"] as Vector3) * shape


func _arrival_hole(elapsed: float) -> float:
	if elapsed < _IN_OPEN:
		return lerpf(_OUT_TIME, 3.1, elapsed / _IN_OPEN)
	if elapsed < _IN_OPEN + _IN_HOLD:
		return 3.1
	var shut := clampf((elapsed - _IN_OPEN - _IN_HOLD) / _IN_OPEN, 0.0, 1.0)
	return lerpf(3.1, _OUT_TIME, shut)


func _ensure_hole(actor: ToonActor, puppet: Dictionary, on_hand: bool) -> Node3D:
	var portal := puppet.get("portal") as Node3D
	if portal == null or not is_instance_valid(portal):
		portal = _PORTAL.new() as Node3D
		portal.name = "TeleportPortal"
		actor.add_child(portal)
		portal.call("setup", _PORTAL.worn_by(actor))
		puppet["portal"] = portal
		puppet["hole_down"] = false
		puppet["hole_set"] = false
	if on_hand and not bool(puppet.get("hole_down", false)):
		var hand := actor.find_child("def_joint_right_hold", true, false) as Node3D
		var parent := actor as Node
		if hand != null:
			parent = hand
		if portal.get_parent() != parent:
			portal.reparent(parent, false)
			portal.transform = Transform3D.IDENTITY
		return portal
	if not bool(puppet.get("hole_down", false)):
		portal.reparent(actor, false)
		portal.transform = Transform3D.IDENTITY
		puppet["hole_down"] = true
	return portal


func _clear_portal(actor: ToonActor, puppet: Dictionary) -> void:
	if puppet.has("own_size"):
		actor.scale = puppet["own_size"]
		puppet.erase("own_size")
	if puppet.has("act"):
		if is_instance_valid(puppet["act"]):
			puppet["act"].finish()
		puppet.erase("act")
		_show_ground(actor)
	var portal: Variant = puppet.get("portal")
	if not (portal is Node):
		return
	if is_instance_valid(portal):
		(portal as Node).queue_free()
	puppet.erase("portal")
	puppet.erase("hole_down")
	puppet.erase("hole_set")
	puppet.erase("sounded")
	_show_ground(actor)


func _show_ground(actor: ToonActor) -> void:
	actor.set_hole_clip(false, 0.0)
	actor.show_shadow(true)


func _play_teleport_sound(actor: ToonActor) -> void:
	var stream := ToonAudio.stream(_TELEPORT_SFX)
	if stream == null:
		return
	var player := ToonAudio.effect_3d()
	player.stream = stream
	actor.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _play_remote_door(path: String, kind: String, at: Vector3) -> void:
	var door := _find_shared_door(path, at)
	if door == null:
		return
	_swing_shared(door, kind)
	var token := Time.get_ticks_msec()
	_door_tokens[path] = token
	await get_tree().create_timer(2.0).timeout
	if int(_door_tokens.get(path, 0)) != token:
		return
	_door_tokens.erase(path)
	if is_instance_valid(door):
		_close_shared(door, kind)


func _find_shared_door(path: String, at: Vector3) -> Node3D:
	var scene := get_tree().current_scene if get_tree() != null else null
	if scene == null:
		return null
	if path != "":
		var named := scene.get_node_or_null(path) as Node3D
		if named != null:
			return named
	var state := {"door": null, "dist": 12.0}
	_scan_shared_door(scene, at, state)
	return state["door"] as Node3D


func _scan_shared_door(node: Node, at: Vector3, state: Dictionary) -> void:
	if node is Node3D:
		var called := str(node.name)
		if called.begins_with("door_double_") or called == "door_0" or called.begins_with("door_origin") or called.ends_with("_Door"):
			var here := (node as Node3D).global_position
			if here.distance_to(at) < float(state["dist"]):
				state["dist"] = here.distance_to(at)
				state["door"] = node
	for child in node.get_children():
		_scan_shared_door(child, at, state)


func _swing_shared(door: Node3D, kind: String) -> void:
	match kind:
		"shop":
			_SHOP_DOOR.open(self, door, false)
		"house":
			_HOUSE_DOOR.open(self, door, false)
		"gag":
			_GAG_DOOR.open(self, door, false)
		"pet":
			_PET_DOOR.open(self, door, false)
		"kart":
			_KART_DOOR.open(self, door, false)
		"hall":
			_HALL_DOOR.open(self, door, false)
		"hall-out":
			_HALL_DOOR.open_out(self, door, false)
		"library":
			_LIB_DOOR.open(self, door, false)
		"bank":
			_BANK_DOOR.open(self, door, false)
		"hq":
			_HQ_DOOR.open(self, door, false)


func _close_shared(door: Node3D, kind: String) -> void:
	if kind == "hall-out":
		_HALL_DOOR.close_out(self, door)
		return
	if kind == "kart":
		_DOOR.close_in(self, door)
		_DOOR.close_left(self, door)
		return
	if kind == "shop":
		_SHOP_DOOR.close(self, door)
		return
	_DOOR.close_in(self, door)


func _play_fishing(actor: ToonActor, puppet: Dictionary, anim: String, delta: float) -> void:
	actor.set_swimming(false)
	if anim == "run":
		_drop_pole(puppet)
		actor.release_pose()
		actor.set_locomotion(9.0, false, false, delta)
		return
	_hold_pole(actor, puppet, int(puppet.get("rod", 0)))
	var pose := float(puppet.get("pose", -1.0))
	if pose >= 0.0:
		actor.pose_action(anim, pose)
		return
	actor.release_pose()
	var looping := anim == "pole-neutral" or anim == "fish-neutral"
	actor.play_gesture(anim, 1.0, looping)
	actor.set_locomotion(0.0, false, false, delta)


func _hold_pole(actor: ToonActor, puppet: Dictionary, rod: int) -> void:
	var pole: Node3D = puppet.get("pole")
	if pole == null or not is_instance_valid(pole) or int(puppet.get("pole_rod", -1)) != rod:
		if pole != null and is_instance_valid(pole):
			pole.queue_free()
		pole = Node3D.new()
		pole.name = "FishingPole"
		var paths: PackedStringArray = [
			"res://assets/props/fishing_pole.glb",
			"res://assets/props/fishing_pole_bamboo.glb",
			"res://assets/props/fishing_pole_wood.glb",
			"res://assets/props/fishing_pole_steel.glb",
			"res://assets/props/fishing_pole_gold.glb",
		]
		var which := clampi(rod, 0, paths.size() - 1)
		var packed := load(paths[which]) as PackedScene
		if packed != null:
			pole.add_child(packed.instantiate())
		puppet["pole"] = pole
		puppet["pole_rod"] = rod
	var hand := actor.find_child("def_joint_right_hold", true, false) as Node3D
	if hand == null:
		if pole.get_parent() != actor:
			actor.add_child(pole)
	elif pole.get_parent() != hand:
		hand.add_child(pole)
	pole.scale = Vector3.ONE


func _drop_pole(puppet: Dictionary) -> void:
	var pole: Node3D = puppet.get("pole")
	if pole != null and is_instance_valid(pole):
		pole.queue_free()
	puppet.erase("pole")
	puppet.erase("pole_rod")


func _hide(peer: int) -> void:
	var puppet: Dictionary = _puppets.get(peer, {})
	var actor := _actor_in(puppet)
	if actor != null and is_instance_valid(actor):
		actor.visible = false
		actor.set_swimming(false)
		actor.set_locomotion(0.0, false, false, 0.0)
	var pet = puppet.get("pet")
	if pet is Node3D and is_instance_valid(pet):
		(pet as Node3D).visible = false


func _drop(peer: int, closing := false) -> void:
	var puppet: Dictionary = _puppets.get(peer, {})
	if puppet.is_empty():
		return
	var actor := _actor_in(puppet)
	if _tags != null and actor != null and is_instance_valid(actor):
		_tags.release(actor)
	_drop_pole(puppet)
	_undress(puppet)
	if actor != null and is_instance_valid(actor):
		if not closing and GagMovie.holds(actor):
			GagMovie.keep(actor)
		else:
			actor.queue_free()
	_free_pet(puppet)
	_puppets.erase(peer)
	_pins.erase(peer)


func _exit_tree() -> void:
	for peer in _puppets.keys():
		_drop(int(peer), true)
	_sweep()


## A body nobody here knew about would stay behind and stand in the next room. When another
## room is already open, the bodies are its own.
func _sweep() -> void:
	for other in get_tree().get_nodes_in_group("remote_toons"):
		if other != self and not other.is_queued_for_deletion():
			return
	var net := ToonNet.live()
	var root := net.get_node_or_null("RemotePuppets") if net != null else null
	if root == null:
		return
	for stand in root.get_children():
		for child in stand.get_children():
			if child is ToonActor:
				child.queue_free()


func _sync_pet(peer: int, puppet: Dictionary, state: Dictionary) -> void:
	var raw: Variant = state.get("pet_dna", [])
	var pet = puppet.get("pet")
	var crowded := not _at_estate() and not DisplaySettings.other_doodles()
	if crowded or not bool(state.get("pet_present", false)) or not (raw is Array) or (raw as Array).size() < 9:
		_free_pet(puppet)
		return
	var dna: Array = raw
	var pet_name := String(state.get("pet_name", ""))
	var key := _pet_key(dna, pet_name)
	if pet == null or not is_instance_valid(pet):
		pet = _DOODLE.new()
		pet.name = "RemoteDoodle%d" % peer
		pet.remote = true
		if _world != null:
			_world.add_child(pet)
		else:
			add_child(pet)
		pet.show_pet(dna, pet_name)
		pet.peer = peer
		puppet["pet"] = pet
		puppet["pet_key"] = key
	elif String(puppet.get("pet_key", "")) != key:
		pet.show_pet(dna, pet_name)
		puppet["pet_key"] = key
	var node := pet as Node3D
	if node == null:
		return
	# In a battle there is only room for your own. The others run in for their tricks.
	node.visible = not node.has_meta("on_stage") and (_at_estate() or not _in_battle())
	var point := Vector3(float(state.get("pet_x", 0.0)), float(state.get("pet_y", 0.0)), float(state.get("pet_z", 0.0)))
	var anim := String(state.get("pet_anim", "neutral"))
	puppet["pet_pos"] = point
	puppet["pet_yaw"] = float(state.get("pet_yaw", 0.0))
	puppet["pet_anim"] = anim
	node.set("told_mood", String(state.get("pet_mood", "neutral")))
	_hear_trick(puppet, node, state.get("pet_trick"))
	_see_find(puppet, node, state.get("pet_find"))
	if node.global_position.distance_squared_to(point) > 144.0:
		node.global_position = point
		node.rotation.y = float(puppet["pet_yaw"])


func _at_estate() -> bool:
	return _world != null and String(_world.scene_file_path).contains("toon_estate")


func _in_battle() -> bool:
	var host := get_parent()
	return host != null and host.has_method("held_for_battle") and bool(host.call("held_for_battle"))


## A trick by somebody else's doodle. The start of it has a sound, and the end heals.
func _hear_trick(puppet: Dictionary, node: Node3D, told: Variant) -> void:
	if not (told is Array) or (told as Array).size() < 3:
		return
	var count := int(told[0])
	var last := int(puppet.get("trick_count", -1))
	puppet["trick_count"] = count
	# The first look at a doodle only finds out where the count is.
	if last < 0 or count == last:
		return
	var amount := clampi(int(told[2]), 0, 22)
	if amount <= 0:
		node.call("trick_sound", int(told[1]))
		return
	if _body == null or not is_instance_valid(_body) or node.global_position.distance_to(_body.global_position) > 15.0:
		return
	if _world != null and String(_world.scene_file_path).contains("/streets/"):
		return
	var host := get_parent()
	if host != null and host.has_method("heal"):
		host.heal(amount)


## Something a visiting Toon's friend's doodle dug up. Only its own Toon keeps it.
func _see_find(puppet: Dictionary, node: Node3D, told: Variant) -> void:
	if not (told is Array) or (told as Array).size() < 2:
		return
	var last := int(puppet.get("find_count", -1))
	puppet["find_count"] = int(told[0])
	# The first look only finds out where the count is.
	if last >= 0 and int(told[0]) != last:
		node.call("show_find", int(told[1]))


func _move_pet(puppet: Dictionary, delta: float) -> void:
	var pet = puppet.get("pet")
	if not (pet is Node3D) or not is_instance_valid(pet):
		return
	var node := pet as Node3D
	# One that is only out of sight for a battle still has to know where it is.
	if not node.visible and not _in_battle():
		return
	var target: Vector3 = puppet.get("pet_pos", node.global_position)
	var blend := clampf(delta / _PERIOD, 0.0, 1.0)
	node.global_position = node.global_position.lerp(target, blend)
	node.rotation.y = lerp_angle(node.rotation.y, float(puppet.get("pet_yaw", node.rotation.y)), blend)
	node.call("use_remote", String(puppet.get("pet_anim", "neutral")))


func _free_pet(puppet: Dictionary) -> void:
	var pet = puppet.get("pet")
	if pet != null and is_instance_valid(pet):
		pet.queue_free()
	puppet.erase("pet")
	puppet.erase("pet_key")
	puppet.erase("trick_count")
	puppet.erase("find_count")


func _pet_key(dna: Array, pet_name: String) -> String:
	var parts: PackedStringArray = []
	for number in dna:
		parts.append(str(int(number)))
	parts.append(pet_name)
	return "|".join(parts)


func _anim_name(speed: float, turning: bool, jumping: bool) -> String:
	if _actor != null and _actor.is_sad():
		if absf(speed) > 0.5 or turning:
			return "sad-walk"
		return "sad-neutral"
	if jumping:
		return "jump"
	if speed >= 8.0:
		return "run"
	if speed > 0.5:
		return "walk"
	if speed < -0.5:
		return "reverse"
	if turning:
		return "turn"
	return "neutral"


func _place_of(world: Node) -> String:
	if world != null and world.is_inside_tree():
		var current := world.get_tree().current_scene
		if current != null and current.scene_file_path != "":
			# Every party is on the same grounds, and six scenes serve every estate.
			return _VISIT.place_key(current.scene_file_path)
	if world == null:
		return ""
	if world.scene_file_path != "":
		return world.scene_file_path
	return String(world.name)


func _wear(actor: ToonActor, state: Dictionary) -> void:
	var worn: Variant = state.get("accessories", {})
	if worn is Dictionary:
		actor.wear_accessories(worn)
	else:
		actor.wear_accessories({})


func _worn_key(value: Variant) -> String:
	if not (value is Dictionary):
		return ""
	var worn: Dictionary = value
	var slots: Array = worn.keys()
	slots.sort()
	var bits := ""
	for slot in slots:
		bits += "%s=%s," % [slot, worn[slot]]
	return bits


func _style_key(value: Variant) -> String:
	if not (value is Dictionary):
		return ""
	var data: Dictionary = value
	return "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [
		data.get("head", ""), data.get("torso", ""), data.get("legs", ""),
		data.get("gender", ""), data.get("head_color", 0), data.get("arm_color", 0),
		data.get("leg_color", 0), data.get("head_hex", ""), data.get("arm_hex", ""),
		data.get("leg_hex", ""), data.get("top_tex", 0), data.get("top_color", 0),
		data.get("bot_tex", 0), data.get("bot_color", 0), data.get("top_map", ""),
		data.get("sleeve_map", ""), data.get("bottom_map", ""), data.get("first_name", ""),
		data.get("last_name", ""),
	]


## Gloves are apart from the rest of the look, because they go on without building the Toon again.
func _glove_key(value: Variant) -> String:
	if not (value is Dictionary):
		return ""
	var data: Dictionary = value
	return "%s|%s|%s|%s|%s" % [
		data.get("glove", ""), data.get("glove_color", 0), data.get("glove_hex", ""),
		data.get("glove_trim", 0), data.get("glove_trim_hex", ""),
	]


static func facing(actor: Node3D) -> float:
	var forward := actor.global_transform.basis * Vector3(0, 1, 0)
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return 0.0
	forward = forward.normalized()
	return rad_to_deg(atan2(-forward.x, -forward.z))


func _face(actor: Node3D, heading: float) -> void:
	var body_scale := actor.transform.basis.get_scale().x
	if body_scale < 0.01:
		body_scale = 1.0
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	actor.transform.basis = upright.scaled(Vector3.ONE * body_scale)


## What other players are told about a toon. A name that is still being
## reviewed stays on this machine.
func _public_look(style: ToonStyle) -> Dictionary:
	var look := style.to_dict()
	look.erase("wish_name")
	look.erase("wish_state")
	return look
