extends StaticBody3D

## DistributedNPCFisherman.initToonState stands on npc_fisherman_origin_0 and
## loops neutral at 1.05. createNpcsInZone gives that origin to the fisherman
## because he is the first NPC in his pond zone. DNA and names are NPCToons
## and NPCToonNames. The estate pond has no origin and no fisherman NPC. The ones in
## Acorn Acres and Funny Farm are this game's own.

const _NPC_LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _RATE := 1.05

# name, head, torso, legs, gender, arm, glove, leg, head, shirt, shirt color,
# shorts, shorts color. Sleeve indices are unused, the same as the clerks.
const _CREW := {
	"toontown_central.tscn": ["Fisherman Freddy", "rss", "ls", "l", "m", 17, 0, 17, 17, 1, 6, 1, 1],
	"silly_street.tscn": ["Fisherman Billy", "dls", "ls", "l", "m", 10, 0, 10, 10, 1, 9, 1, 10],
	"loopy_lane.tscn": ["Fisherman Droopy", "cll", "ls", "m", "m", 9, 0, 9, 9, 1, 1, 0, 13],
	"punchline_place.tscn": ["Fisherman Punchy", "fsl", "ss", "l", "m", 21, 0, 21, 21, 1, 5, 0, 12],
	"donalds_dock.tscn": ["Fisherman Furball", "cls", "ms", "m", "m", 3, 0, 3, 3, 0, 27, 0, 17],
	"barnacle_boulevard.tscn": ["Fisherman Barney", "cls", "ms", "l", "m", 4, 0, 4, 4, 1, 11, 0, 19],
	"seaweed_street.tscn": ["Fisherman Reed", "cll", "ms", "l", "m", 8, 0, 8, 8, 1, 9, 1, 0],
	"lighthouse_lane.tscn": ["Fisherman Shane", "cll", "ms", "m", "m", 5, 0, 5, 5, 0, 4, 1, 13],
	"driftwood_drive.tscn": ["Fisherman Barnaby", "fll", "ms", "l", "m", 6, 0, 6, 6, 1, 2, 1, 13],
	"the_burrrgh.tscn": ["Fisherman Frizzy", "rss", "ls", "l", "f", 19, 0, 19, 19, 0, 26, 4, 23],
	"walrus_way.tscn": ["Fisherman Lucille", "rll", "ms", "l", "f", 11, 0, 11, 11, 0, 3, 12, 27],
	"sleet_street.tscn": ["Fisherman Albert", "rls", "ss", "m", "m", 3, 0, 3, 3, 0, 10, 1, 9],
	"polar_place.tscn": ["Fisherman Fredrica", "rss", "ls", "m", "f", 11, 0, 11, 11, 1, 24, 1, 9],
	"minnies_melodyland.tscn": ["Fisherman Fanny", "hsl", "ld", "m", "f", 19, 0, 19, 19, 1, 6, 12, 27],
	"alto_avenue.tscn": ["Fisherman Jed", "hll", "ms", "l", "m", 4, 0, 4, 4, 1, 8, 1, 4],
	"baritone_boulevard.tscn": ["Fisherman Larry", "cls", "ls", "m", "m", 3, 0, 3, 3, 1, 3, 1, 16],
	"tenor_terrace.tscn": ["Fisherman Walden", "hsl", "ms", "l", "m", 22, 0, 22, 22, 1, 0, 0, 6],
	"daisy_gardens.tscn": ["Fisherman Flora", "cll", "md", "s", "f", 4, 0, 4, 4, 1, 22, 19, 27],
	"elm_street.tscn": ["Fisherman Sally", "dll", "md", "m", "f", 7, 0, 7, 7, 0, 23, 17, 27],
	"maple_street.tscn": ["Fisherman Lily", "hss", "ms", "s", "f", 3, 0, 3, 3, 0, 11, 16, 27],
	"oak_street.tscn": ["Fisherman Rose", "cls", "ss", "m", "f", 10, 0, 10, 10, 0, 2, 11, 27],
	"donalds_dreamland.tscn": ["Fisherman Freud", "csl", "ss", "l", "m", 7, 0, 7, 7, 0, 8, 0, 4],
	"lullaby_lane.tscn": ["Fisherman Taylor", "rll", "ss", "l", "m", 17, 0, 17, 17, 1, 0, 1, 6],
	"sleep_street.tscn": ["Fisherman Taylor", "rll", "ss", "l", "m", 17, 0, 17, 17, 1, 0, 1, 6],
	"acorn_acres.tscn": ["Fisherman Hickory", "bss", "ms", "m", "m", 5, 0, 5, 5, 1, 9, 1, 4],
	"acorn_oaks.tscn": ["Fisherman Chestnut", "rll", "ms", "l", "m", 5, 0, 5, 5, 1, 9, 1, 4],
	"funny_farm.tscn": ["Fisherman Clover", "cls", "ms", "m", "f", 12, 0, 12, 12, 1, 10, 11, 27],
	"barnyard_boulevard.tscn": ["Fisherman Barley", "hsl", "ls", "m", "m", 6, 0, 6, 6, 1, 3, 1, 9],
	"haywire_highway.tscn": ["Fisherman Tangle", "dll", "ss", "l", "m", 16, 0, 16, 16, 1, 2, 0, 15],
	"pitchfork_place.tscn": ["Fisherman Bob Appleby", "csl", "ls", "m", "m", 8, 0, 8, 8, 1, 4, 1, 12],
	"hickory_hollow.tscn": ["Fisherman Cider", "hls", "ls", "m", "f", 13, 0, 13, 13, 1, 8, 11, 27],
	"smore_street.tscn": ["Fisherman Marsh", "bss", "ls", "l", "m", 9, 0, 9, 9, 1, 3, 1, 14],
	"pancake_pass.tscn": ["Fisherman Maple", "cll", "md", "m", "f", 5, 0, 5, 5, 1, 9, 12, 27],
	"pajama_place.tscn": ["Fisherman Jung", "dls", "ss", "l", "m", 14, 0, 14, 14, 0, 7, 0, 10],
}

## The numbers of the ones the original game had. Sleep Street has the same Taylor as Lullaby Lane.
const _NPC_IDS: Dictionary[String, int] = {
	"toontown_central.tscn": 2012, "silly_street.tscn": 2140, "loopy_lane.tscn": 2225, "punchline_place.tscn": 2321,
	"donalds_dock.tscn": 1008, "barnacle_boulevard.tscn": 1126, "seaweed_street.tscn": 1228, "lighthouse_lane.tscn": 1332,
	"the_burrrgh.tscn": 3009, "walrus_way.tscn": 3140, "sleet_street.tscn": 3232, "polar_place.tscn": 3307,
	"minnies_melodyland.tscn": 4009, "alto_avenue.tscn": 4141, "baritone_boulevard.tscn": 4235, "tenor_terrace.tscn": 4335,
	"daisy_gardens.tscn": 5008, "elm_street.tscn": 5129, "maple_street.tscn": 5229, "oak_street.tscn": 5322,
	"donalds_dreamland.tscn": 9011, "lullaby_lane.tscn": 9136, "sleep_street.tscn": 9136, "pajama_place.tscn": 9237,
}

## How far from the Cogs' sidewalk a pond's alley starts.
const _MOUTH := 3.0
## The most it reaches from him or a dock. Some ponds are a long way back, and the end
## of another road can be nearer than that.
const _DEEP := 70.0

var _actor: ToonActor
var _host: Node
## On a street: the fisherman and the docks, and how far round each one is alley.
var _alley: Array[Vector4] = []
var _look_in := 0.0


static func place(host: Node) -> void:
	if host == null or Engine.is_editor_hint():
		return
	if host.find_child("Fishermen", true, false) != null:
		return
	var row: Array = _CREW.get(host.scene_file_path.get_file(), [])
	if row.is_empty():
		return
	var origin := host.find_child("npc_fisherman_origin_0", true, false) as Node3D
	if origin == null:
		return
	var body := (load("res://scenes/playgrounds/fishermen.gd") as GDScript).new() as StaticBody3D
	body.name = "Fishermen"
	origin.add_child(body)
	body.global_position = origin.global_position + Vector3(0.0, 0.02, 0.0)
	body.global_basis = Basis.IDENTITY
	var actor := ToonActor.new()
	actor.name = String(row[0])
	body.add_child(actor)
	_NPC_LOOKS.show(actor, _style(row), look_key(host.scene_file_path.get_file()))
	_face(actor, origin)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.6
	shape.height = 3.0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, shape.height * 0.5, 0.0)
	body.add_child(collision)
	body.call("watch", actor, host)


## Who fishes in this scene, for npc_looks.gd.
static func look_key(file: String) -> String:
	return str(_NPC_IDS[file]) if _NPC_IDS.has(file) else "fisherman." + file.get_basename()


func watch(actor: ToonActor, host: Node) -> void:
	_actor = actor
	_host = host
	_find_alley.call_deferred()


## A street's fisherman keeps his name to himself until a Toon is in the alley with the
## pond. The alley is all that is nearer to him or to a dock than the sidewalk is.
func _find_alley() -> void:
	var streets: Dictionary = preload("res://scenes/streets/street_suits.gd").STREETS
	var street := _host.scene_file_path.get_file().get_basename()
	if not streets.has(street):
		return
	var spots: Array[Vector3] = [global_position]
	for node: Node in _host.find_children("FishingShore?", "Node3D", true, false):
		if node.has_meta("heading"):
			spots.append((node as Node3D).global_position)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(streets[street])))
	if not parsed is Dictionary:
		return
	var points: Array[Vector2] = []
	for row: Array in (parsed as Dictionary).get("points", []):
		points.append(Vector2(float(row[0]), float(row[2])))
	var edges: Array = (parsed as Dictionary).get("edges", [])
	for spot: Vector3 in spots:
		var at := Vector2(spot.x, spot.z)
		var near := INF
		for edge: Array in edges:
			var beside := Geometry2D.get_closest_point_to_segment(at, points[int(edge[0])], points[int(edge[1])])
			near = minf(near, at.distance_to(beside))
		if near < INF and near > _MOUTH:
			_alley.append(Vector4(spot.x, spot.y, spot.z, minf(near - _MOUTH, _DEEP)))
	_hide_name()


func _hide_name() -> void:
	var toon := _host.get_node_or_null("Player") as Node3D
	var inside := _alley.is_empty()
	if toon != null:
		for part: Vector4 in _alley:
			var gap := toon.global_position - Vector3(part.x, part.y, part.z)
			if absf(gap.y) < 20.0 and Vector2(gap.x, gap.z).length() < part.w:
				inside = true
				break
	_actor.set_meta("name_away", not inside)


func _process(delta: float) -> void:
	if _actor == null:
		return
	_actor.set_locomotion(0.0, false, false, delta * _RATE)
	_look_in -= delta
	if _look_in <= 0.0 and not _alley.is_empty():
		_look_in = 0.2
		_hide_name()


static func _style(row: Array) -> ToonStyle:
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


static func _face(actor: Node3D, origin: Node3D) -> void:
	var ahead := origin.to_global(Vector3(0.0, 1.0, 0.0)) - origin.global_position
	ahead.y = 0.0
	var heading := 0.0
	if ahead.length_squared() > 0.0001:
		heading = rad_to_deg(atan2(-ahead.x, -ahead.z))
	var body_scale := actor.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	actor.transform.basis = upright.scaled(Vector3.ONE * body_scale)
