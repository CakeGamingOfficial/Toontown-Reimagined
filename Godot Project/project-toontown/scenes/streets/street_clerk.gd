extends StaticBody3D

## A gag seller beside the Toon HQ on every street, so a toon can fill up without
## walking back to the playground. Walking up opens the same shop as Goofy's Gag
## Shop. The original streets have nobody like this.

const _HQ := preload("res://scenes/interiors/toon_hq_door.gd")
const _NPC_LOOKS := preload("res://scenes/toons/npc_looks.gd")
const GROUP := &"street_clerk"
## How near a toon has to come. Shorter than indoors, so running past is safe.
const REACH := 2.6
const _USUAL := Vector2(6.5, 1.5)
## Past this the seller is hidden and stands still.
const _SEEN := 130.0
## A name farther off than this, or behind a building, stays out of the way.
const _NAMED := 70.0

## Which HQ door the seller is beside, the one nearer the road, and which side.
## Then the name, and the look in the order gag_shop.gd uses for its clerks:
## head, torso, legs, gender, arm, glove, leg, head, top, top color, bottom,
## bottom color.
const _CREW: Dictionary = {
	"silly_street.tscn": [1, 1, "Clerk Chuckles", "dll", "ms", "m", "m", 4, 0, 4, 4, 0, 5, 0, 10],
	"loopy_lane.tscn": [0, 1, "Clerk Loopy Lou", "rsl", "ls", "l", "m", 11, 0, 11, 11, 1, 3, 1, 2],
	"punchline_place.tscn": [0, 1, "Clerk Joy Buzzer", "cls", "md", "m", "f", 7, 0, 7, 7, 0, 23, 0, 5],
	"barnacle_boulevard.tscn": [0, 1, "Clerk Sandy", "fls", "ld", "m", "f", 9, 0, 9, 9, 0, 24, 5, 6],
	"seaweed_street.tscn": [0, 1, "Clerk Kelp", "hls", "ms", "l", "m", 15, 0, 15, 15, 0, 1, 0, 13],
	"lighthouse_lane.tscn": [0, -1, "Clerk Beacon", "dsl", "ls", "m", "m", 8, 0, 8, 8, 1, 10, 0, 18],
	"driftwood_drive.tscn": [1, -1, "Clerk Skipper", "pll", "ms", "m", "m", 12, 0, 12, 12, 0, 1, 0, 6],
	"elm_street.tscn": [0, 1, "Clerk Fern", "rls", "sd", "l", "f", 13, 0, 13, 13, 0, 21, 2, 3],
	"maple_street.tscn": [1, 1, "Clerk Sprout", "mls", "ss", "m", "m", 14, 0, 14, 14, 0, 9, 0, 1],
	"oak_street.tscn": [1, 1, "Clerk Acorn", "cll", "ms", "s", "m", 5, 0, 5, 5, 1, 7, 1, 9],
	"alto_avenue.tscn": [1, 1, "Clerk Melody", "fss", "md", "m", "f", 20, 0, 20, 20, 1, 4, 8, 8],
	"baritone_boulevard.tscn": [1, 1, "Clerk Bass", "hsl", "ls", "m", "m", 22, 0, 22, 22, 0, 8, 1, 12],
	"tenor_terrace.tscn": [0, 1, "Clerk Clef", "dss", "ms", "l", "m", 19, 0, 19, 19, 1, 3, 1, 19],
	"walrus_way.tscn": [1, 1, "Clerk Frosty", "bss", "ls", "s", "m", 17, 0, 17, 17, 1, 7, 1, 9],
	"sleet_street.tscn": [1, 1, "Clerk Flurry", "rll", "ld", "m", "f", 16, 0, 16, 16, 0, 24, 0, 9],
	"polar_place.tscn": [1, 1, "Clerk Icicle", "css", "ss", "l", "m", 18, 0, 18, 18, 0, 11, 0, 2],
	"lullaby_lane.tscn": [1, 1, "Clerk Hush", "mss", "md", "m", "f", 21, 0, 21, 21, 1, 9, 12, 27],
	"pajama_place.tscn": [0, 1, "Clerk Slippers", "dls", "ss", "m", "m", 23, 0, 23, 23, 0, 12, 0, 11],
	"sleep_street.tscn": [1, 1, "Clerk Yawn", "hll", "ls", "s", "m", 6, 0, 6, 6, 0, 7, 0, 13],
	"barnyard_boulevard.tscn": [1, 1, "Clerk Hayseed", "hss", "ms", "l", "m", 12, 0, 12, 12, 1, 10, 0, 4],
	"haywire_highway.tscn": [1, -1, "Clerk Sparky", "sls", "ms", "m", "m", 3, 0, 3, 3, 0, 11, 0, 0],
	"pitchfork_place.tscn": [1, 1, "Clerk Clover", "rss", "sd", "m", "f", 10, 0, 10, 10, 0, 25, 8, 5],
	"hickory_hollow.tscn": [1, 1, "Clerk Chestnut", "sls", "ls", "m", "m", 5, 0, 5, 5, 0, 7, 0, 16],
	"smore_street.tscn": [1, 1, "Clerk Graham", "hss", "ls", "l", "m", 6, 0, 6, 6, 0, 9, 0, 12],
	"pancake_pass.tscn": [1, -1, "Clerk Butterworth", "dls", "sd", "l", "f", 12, 0, 12, 12, 0, 23, 0, 5],
}
## How far along the wall and how far out, where the usual spot is taken. The
## docks' HQ is a boat in the water, so those sellers stand on the planks in front
## of the rail. Pitchfork Place has hay bales by the door and Haywire Highway a barrel.
const _SPOT: Dictionary = {
	"barnacle_boulevard.tscn": Vector2(5.5, 10.0),
	"seaweed_street.tscn": Vector2(5.5, 10.0),
	"lighthouse_lane.tscn": Vector2(5.5, 10.0),
	"driftwood_drive.tscn": Vector2(23.4, 1.8),
	"haywire_highway.tscn": Vector2(5.5, 1.5),
	"pitchfork_place.tscn": Vector2(6.0, 4.5),
	"hickory_hollow.tscn": Vector2(8.0, 2.6),
	"smore_street.tscn": Vector2(12.6, 2.4),
	"pancake_pass.tscn": Vector2(12.4, 2.0),
}

var _actor: ToonActor
var _landed := false


static func place(host: Node) -> void:
	if host == null or Engine.is_editor_hint() or host.get_node_or_null("StreetClerk") != null:
		return
	var file := host.scene_file_path.get_file()
	if not _CREW.has(file):
		return
	var building := _HQ.find_building(host)
	if building == null:
		return
	var row: Array = _CREW[file]
	var front := _HQ.enter_frame(building, int(row[0]))
	var outward: Vector3 = front["outward"]
	var mouth: Vector3 = front["mouth"]
	var side := outward.cross(Vector3.UP).normalized() * float(row[1])
	var body := (load("res://scenes/streets/street_clerk.gd") as GDScript).new() as StaticBody3D
	body.name = "StreetClerk"
	body.add_to_group(GROUP)
	host.add_child(body)
	var spot: Vector2 = _SPOT.get(file, _USUAL)
	body.global_position = mouth + side * spot.x + outward * spot.y + Vector3(0.0, 0.02, 0.0)
	body.call("_dress", row, rad_to_deg(atan2(-outward.x, -outward.z)), "street_clerk." + file.get_basename())


func _dress(row: Array, heading: float, key: String) -> void:
	var style := ToonStyle.new()
	style.first_name = String(row[2])
	style.head = String(row[3])
	style.torso = String(row[4])
	style.legs = String(row[5])
	style.gender = String(row[6])
	style.arm_color = int(row[7])
	style.glove_color = int(row[8])
	style.leg_color = int(row[9])
	style.head_color = int(row[10])
	style.top_tex = int(row[11])
	style.top_color = int(row[12])
	style.bot_tex = int(row[13])
	style.bot_color = int(row[14])
	_actor = ToonActor.new()
	_actor.name = String(row[2])
	# A node's name cannot hold every mark a person's can.
	_actor.set_meta("called", String(row[2]))
	_actor.set_meta("at_home", true)
	add_child(_actor)
	_NPC_LOOKS.show(_actor, style, key)
	var body_scale := _actor.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	_actor.transform.basis = upright.scaled(Vector3.ONE * body_scale)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.6
	shape.height = 3.0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, shape.height * 0.5, 0.0)
	add_child(collision)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(global_position) < _SEEN
	_actor.visible = near
	if near:
		_actor.set_locomotion(0.0, false, false, delta)
		mind_name(_actor, camera)


static func mind_name(actor: ToonActor, camera: Camera3D) -> void:
	var over := actor.global_position + Vector3.UP * 4.4
	var away := camera.global_position.distance_to(over) > _NAMED or Nametags.behind_wall(actor, over, camera)
	actor.set_meta("name_away", away)


## The docks' HQ doorstep is higher than the planks beside it. The street's floor
## is not solid until its blocks have loaded, so this waits until one is found.
func _physics_process(_delta: float) -> void:
	if _landed or not _actor.visible:
		return
	var from := global_position + Vector3(0.0, 2.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, -5.0, 0.0))
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit["collider"] is CharacterBody3D:
		return
	_landed = true
	global_position.y = float((hit["position"] as Vector3).y) + 0.02
	set_physics_process(false)
