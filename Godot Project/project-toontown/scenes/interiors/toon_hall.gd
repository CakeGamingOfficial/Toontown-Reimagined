extends Node3D

## DistributedToonHallInterior for zone 2513. Flippy stands
## on npc_origin_0, the first toon createNpcsInZone places in that zone.
## silly_meter.gd adds the working Silly Meter and its three scientists.

const _DOOR := preload("res://scenes/interiors/toon_hall_door.gd")
const _COLLISION := preload("res://scenes/playgrounds/playground_collision.gd")
const _TOON := preload("res://scenes/playgrounds/playground_toon.gd")
const _LANDMARK := preload("res://scenes/interiors/landmark_room.gd")
const _NPC_LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _ROOM := "res://assets/interiors/toon_hall/toon_hall.glb"
const _MUSIC := "res://assets/neighborhoods/toontown_central/audio/TC_SZ_activity.mp3"
const MUSIC_VOLUME := 0.8

# NPCToons 2001. head, torso, legs, gender, arm, glove, leg, head,
# top texture, top color, bottom texture, bottom color.
const _FLIPPY: Array = ["Flippy", "dss", "ms", "m", "m", 17, 0, 17, 17, 3, 3, 7, 2]


func _ready() -> void:
	_build_room()
	_place_flippy()
	preload("res://scenes/interiors/silly_meter.gd").attach(self)
	preload("res://scenes/guilds/guild_desk.gd").place(self)
	_play_music()
	_TOON.attach(self)
	preload("res://scenes/ending/ending_party.gd").hang_blueprint(self)
	preload("res://scenes/interiors/attic_hatch.gd").attach(self)


func _build_room() -> void:
	var packed := load(_ROOM) as PackedScene
	if packed == null:
		push_error("Toon Hall room is missing")
		return
	var geom := packed.instantiate()
	geom.name = "Geometry"
	geom.set_script(_COLLISION)
	_LANDMARK.dress_hall(geom as Node3D)
	add_child(geom)
	_DOOR.seal(_DOOR.find_interior_door(self))


func _place_flippy() -> void:
	var origin := find_child("npc_origin_0", true, false) as Node3D
	if origin == null:
		return
	var body := StaticBody3D.new()
	body.name = "Flippy"
	body.set_meta("npc_id", 2001)
	add_child(body)
	body.global_position = origin.global_position + Vector3(0.0, 0.02, 0.0)
	var actor := ToonActor.new()
	actor.name = "Flippy"
	body.add_child(actor)
	var clothes := _style(_FLIPPY)
	clothes.dress_as_flippy()
	_NPC_LOOKS.show(actor, clothes, "2001")
	_face(actor, origin)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.6
	shape.height = 3.0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, shape.height * 0.5, 0.0)
	body.add_child(collision)


func _style(row: Array) -> ToonStyle:
	var style := ToonStyle.new()
	style.first_name = String(row[0])
	style.head = String(row[1])
	style.torso = String(row[2])
	style.legs = String(row[3])
	style.gender = String(row[4])
	style.arm_color = int(row[5])
	style.glove_color = int(row[6])
	style.leg_color = int(row[7])
	style.head_color = int(row[8])
	style.top_tex = int(row[9])
	style.top_color = int(row[10])
	style.bot_tex = int(row[11])
	style.bot_color = int(row[12])
	return style


func _face(actor: Node3D, origin: Node3D) -> void:
	var ahead := origin.to_global(Vector3(0.0, 1.0, 0.0)) - origin.global_position
	ahead.y = 0.0
	var heading := 0.0
	if ahead.length_squared() > 0.0001:
		heading = rad_to_deg(atan2(-ahead.x, -ahead.z))
	var body_scale := actor.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	actor.transform.basis = upright.scaled(Vector3.ONE * body_scale)


func _play_music() -> void:
	if not ToonAudio.present(_MUSIC):
		return
	var stream := load(_MUSIC) as AudioStreamMP3
	if stream == null:
		return
	var copy := stream.duplicate() as AudioStreamMP3
	copy.loop = true
	var player := ToonAudio.music_player()
	player.name = "NeighborhoodMusic"
	player.stream = copy
	player.volume_db = linear_to_db(MUSIC_VOLUME)
	add_child(player)
	player.play()
