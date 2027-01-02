extends RefCounted

## HoodMgr.addLinkTunnelHooks names each shaft linktunnel_{hood}_{zone}.
## The zone is where that tunnel comes out. ZoneUtil.getBranchZone picks the
## street or playground scene that contains it. A trip remembers the zone the
## toon left so the far side can find the matching shaft, the way
## Place.enterTunnelIn looks up makeLinkTunnelName.

const _FORWARD := 20.0

static var arrival_from_zone := -1
static var arrival_from_code := ""
static var arrival_lateral := 0.0

const _CODE: Dictionary = {
	1000: "dd",
	2000: "tt",
	3000: "br",
	4000: "mm",
	5000: "dg",
	6000: "oz",
	7000: "ff",
	8000: "gs",
	9000: "dl",
	10000: "bosshq",
	11000: "sellhq",
	12000: "cashhq",
	13000: "lawhq",
	14000: "protohq",
	17000: "gz",
	19000: "aa",
	20000: "cn",
}

const _BRANCH: Dictionary = {
	1000: "res://scenes/playgrounds/donalds_dock.tscn",
	1100: "res://scenes/streets/barnacle_boulevard.tscn",
	1200: "res://scenes/streets/seaweed_street.tscn",
	1300: "res://scenes/streets/lighthouse_lane.tscn",
	1400: "res://scenes/streets/driftwood_drive.tscn",
	2000: "res://scenes/playgrounds/toontown_central.tscn",
	2100: "res://scenes/streets/silly_street.tscn",
	2200: "res://scenes/streets/loopy_lane.tscn",
	2300: "res://scenes/streets/punchline_place.tscn",
	3000: "res://scenes/playgrounds/the_burrrgh.tscn",
	3100: "res://scenes/streets/walrus_way.tscn",
	3200: "res://scenes/streets/sleet_street.tscn",
	3300: "res://scenes/streets/polar_place.tscn",
	4000: "res://scenes/playgrounds/minnies_melodyland.tscn",
	4100: "res://scenes/streets/alto_avenue.tscn",
	4200: "res://scenes/streets/baritone_boulevard.tscn",
	4300: "res://scenes/streets/tenor_terrace.tscn",
	5000: "res://scenes/playgrounds/daisy_gardens.tscn",
	5100: "res://scenes/streets/elm_street.tscn",
	5200: "res://scenes/streets/maple_street.tscn",
	5300: "res://scenes/streets/oak_street.tscn",
	6000: "res://scenes/playgrounds/acorn_acres.tscn",
	7000: "res://scenes/playgrounds/funny_farm.tscn",
	7100: "res://scenes/streets/barnyard_boulevard.tscn",
	7200: "res://scenes/streets/haywire_highway.tscn",
	7300: "res://scenes/streets/pitchfork_place.tscn",
	8000: "res://scenes/playgrounds/goofy_speedway.tscn",
	9000: "res://scenes/playgrounds/donalds_dreamland.tscn",
	9300: "res://scenes/streets/sleep_street.tscn",
	9100: "res://scenes/streets/lullaby_lane.tscn",
	9200: "res://scenes/streets/pajama_place.tscn",
	10000: "res://scenes/cog_hq/bossbot_country_club.tscn",
	10100: "res://scenes/cog_hq/bossbot_lobby.tscn",
	11000: "res://scenes/cog_hq/sellbot_courtyard.tscn",
	11200: "res://scenes/cog_hq/sellbot_factory_exterior.tscn",
	12000: "res://scenes/cog_hq/cashbot_trainyard.tscn",
	13000: "res://scenes/cog_hq/lawbot_courtyard.tscn",
	14000: "res://scenes/cog_hq/protobot_yard.tscn",
	17000: "res://scenes/playgrounds/chip_n_dales_minigolf.tscn",
	19000: "res://scenes/playgrounds/acorn_oaks.tscn",
	19100: "res://scenes/streets/hickory_hollow.tscn",
	19200: "res://scenes/streets/smore_street.tscn",
	19300: "res://scenes/streets/pancake_pass.tscn",
	20000: "res://scenes/cog_nation/hideout.tscn",
	20100: "res://scenes/cog_nation/pipeline_pass.tscn",
	20200: "res://scenes/cog_nation/red_tape_row.tscn",
	20300: "res://scenes/cog_nation/dig_room.tscn",
	20400: "res://scenes/cog_nation/cog_city.tscn",
}


## SellbotCogHQLoader.loadPlaceGeom renames the raw model shafts. Tunnel1 is
## the Daisy Gardens exit. Tunnel2 leads to the factory, and the factory
## exterior's tunnel_group2 comes back to the courtyard.
static func name_hq_exits(host: Node) -> void:
	var file := host.scene_file_path.get_file()
	if file == "sellbot_courtyard.tscn":
		_rename_tunnel(host, "Tunnel1", "linktunnel_dg_5316_DNARoot", 11000)
		_rename_tunnel(host, "Tunnel2", "linktunnel_sellhq_11200_DNARoot", 11000)
	elif file == "sellbot_factory_exterior.tscn":
		_rename_tunnel(host, "tunnel_group2", "linktunnel_sellhq_11000_DNARoot", 11200)
	elif file == "bossbot_country_club.tscn":
		# BossbotCogHQLoader.loadPlaceGeom. This shaft comes out at the minigolf.
		_rename_tunnel(host, "LinkTunnel1", "linktunnel_gz_17000_DNARoot", 10000)


static func _rename_tunnel(host: Node, node_name: String, link_name: String, from_zone: int) -> void:
	var node := host.find_child(node_name, true, false)
	if node == null:
		return
	node.name = link_name
	node.set_meta("link_from_zone", from_zone)


static func arriving() -> bool:
	return arrival_from_zone >= 0


static func depart(from_zone: int, from_code: String, lateral: float) -> void:
	arrival_from_zone = from_zone
	arrival_from_code = from_code
	arrival_lateral = lateral


static func take() -> Dictionary:
	var trip := {
		"from_zone": arrival_from_zone,
		"from_code": arrival_from_code,
		"lateral": arrival_lateral,
	}
	arrival_from_zone = -1
	arrival_from_code = ""
	arrival_lateral = 0.0
	return trip


static func hood_of(zone_id: int) -> int:
	return zone_id - posmod(zone_id, 1000)


static func branch_of(zone_id: int) -> int:
	var branch := zone_id - posmod(zone_id, 100)
	var cog := zone_id >= 10000 and zone_id < 15000
	if not cog and posmod(zone_id, 1000) >= 500:
		branch -= 500
	return branch


## Street or playground branches that have a Toon HQ building.
const _HQ_BRANCH: Array[int] = [
	1000, 1100, 1200, 1300, 1400,
	2000, 2100, 2200, 2300,
	3000, 3100, 3200, 3300,
	4000, 4100, 4200, 4300,
	5000, 5100, 5200, 5300,
	9000, 9100, 9200,
	7000, 7100, 7200, 7300,
	19000, 19100, 19200, 19300,
	20000,
]

## Where each branch's tunnels come out. Cog HQ shafts that the loader renames
## are included, so a toon in the factory can be walked back to Oak Street.
const _EXITS: Dictionary = {
	1000: [1100, 1200, 1300, 1400, 6000],
	1100: [1000, 2300],
	1200: [1000, 5200],
	1300: [1000, 3100],
	1400: [1000, 19100],
	2000: [2100, 2200, 2300, 8000],
	2100: [2000, 5100],
	2200: [2000, 4100],
	2300: [2000, 1100],
	3000: [3100, 3200, 3300],
	3100: [3000, 1300],
	3200: [3000, 4200],
	3300: [3000, 13000],
	4000: [4100, 4200, 4300],
	4100: [4000, 2200],
	4200: [4000, 3200],
	4300: [4000, 9100],
	5000: [5100, 5200, 5300],
	5100: [5000, 2100],
	5200: [5000, 1200],
	5300: [5000, 11000],
	6000: [1000, 17000],
	8000: [2000],
	7000: [7100, 7200, 7300],
	7100: [9300, 7000],
	7200: [7000],
	7300: [7000, 14000],
	9000: [9100, 9200, 9300],
	9300: [9000, 7100],
	9100: [9000, 4300],
	9200: [9000, 12000],
	10000: [17000],
	11000: [5300, 11200],
	11200: [11000],
	12000: [9200],
	13000: [3300],
	14000: [7300],
	17000: [6000, 10000],
	19000: [19100, 19200, 19300],
	19100: [19000, 1400],
	19200: [19000],
	19300: [19000],
	20100: [20300, 20200],
	20200: [20100],
	20300: [6000],
	20400: [20000, 20200],
	20000: [20400],
}


static func has_toon_hq(zone_id: int) -> bool:
	return _HQ_BRANCH.has(branch_of(zone_id))


## The next branch toward the nearest Toon HQ. The current branch, when it
## already has one. Zero when the zone is not on the map.
static func hq_step(zone_id: int) -> int:
	var start := branch_of(zone_id)
	if _HQ_BRANCH.has(start):
		return start
	if not _EXITS.has(start):
		return 0
	var queue: Array[int] = [start]
	var prev := {start: start}
	var head := 0
	while head < queue.size():
		var zone: int = queue[head]
		head += 1
		var exits: Array = _EXITS[zone]
		for next in exits:
			var dest := int(next)
			if prev.has(dest):
				continue
			prev[dest] = zone
			if _HQ_BRANCH.has(dest):
				var step := dest
				while int(prev[step]) != start:
					step = int(prev[step])
				return step
			queue.append(dest)
	return 0


## The next branch on the shortest walk to a place. Zero when there is no way to walk there,
## or when the Toon is in that playground or HQ already.
static func step_toward(from_zone: int, to_zone: int) -> int:
	var start := branch_of(from_zone)
	var goal := branch_of(to_zone) if _EXITS.has(branch_of(to_zone)) else hood_of(to_zone)
	if start == goal or not _EXITS.has(start) or not _EXITS.has(goal):
		return 0
	# Walked backward, so the first one to touch the start is the next step.
	var queue: Array[int] = [goal]
	var seen := {goal: true}
	while not queue.is_empty():
		var zone: int = queue.pop_front()
		if (_EXITS[start] as Array).has(zone):
			return zone
		for next: int in _EXITS[zone]:
			if not seen.has(next) and _EXITS.has(next):
				seen[next] = true
				queue.append(next)
	return 0


static func scene_for_zone(zone_id: int) -> String:
	var branch := branch_of(zone_id)
	if _BRANCH.has(branch):
		return String(_BRANCH[branch])
	return ""


static func zone_for_scene(path: String) -> int:
	var keys: Array = _BRANCH.keys()
	for i in keys.size():
		var key := int(keys[i])
		if String(_BRANCH[key]) == path:
			return key
	return 0


## Places that were started ahead of time and not picked up yet.
static var _asked: Dictionary[String, bool] = {}


## Lets go of places that were started ahead of time for a tunnel nobody took.
## Without this, each of them would stay in memory for the rest of the session.
static func drop_unused(going_to: String) -> void:
	for path: String in _asked.keys():
		if path == going_to:
			_asked.erase(path)
			continue
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(path)
		_asked.erase(path)


## Start the destination while the tunnel movie is still playing, so the iris
## is the only black frame. A scene that is already in the cache is skipped.
static func request_scene(path: String) -> void:
	if path.is_empty() or ResourceLoader.has_cached(path):
		return
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS or status == ResourceLoader.THREAD_LOAD_LOADED:
		return
	if ResourceLoader.load_threaded_request(path) == OK:
		_asked[path] = true


static func take_scene(path: String) -> PackedScene:
	if path.is_empty():
		return null
	# A finished background load comes first, since Godot keeps hold of one that
	# is never picked up.
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		var place := ResourceLoader.load_threaded_get(path) as PackedScene
		drop_unused(path)
		return place
	if ResourceLoader.has_cached(path):
		return load(path) as PackedScene
	return null


static func code_for_zone(zone_id: int) -> String:
	var hood := hood_of(zone_id)
	if _CODE.has(hood):
		return String(_CODE[hood])
	return ""


static func run_speed() -> float:
	return _FORWARD


## tunnel_origin +Y points out of the shaft onto the street. The original
## tunnel_sphere sits inside the opening, and tunnel in finishes at local Y 5
## on the sidewalk. The trip starts only after the toon steps into the shaft.
## The shaft is 19 wide, and a toon along its side wall is going in too.
static func in_mouth(local: Vector3) -> bool:
	return local.y <= -0.35 and local.y >= -8.5 and absf(local.x) <= 9.5 and absf(local.z) <= 4.0


const _PIVOT_X := -14.0
const _PIVOT_Y := -6.0
const _PIVOT_DUR := 2.0
const _PIVOT_ANGLE := 135.0
const _CENTER := 9.0
const _INFLUENCE := 0.6
const _OUT_Y := 5.0
const _FEET := 0.1


## DistributedToon.getTunnelOutToonTrack. The straight run ends at the pivot,
## then the pivot heading goes from 0 to -135 while the toon eases toward the
## shaft center over the first 90/135 of that turn.
static func out_local(start: Vector3, start_x: float, straight: float, elapsed: float) -> Vector3:
	if elapsed <= straight:
		var along := clampf(elapsed / straight, 0.0, 1.0)
		return Vector3(lerpf(start.x, start_x, along), lerpf(start.y, _PIVOT_Y, along), _FEET)
	var swung := _swing(start_x, elapsed - straight)
	return Vector3(_PIVOT_X + swung.x, _PIVOT_Y + swung.y, _FEET)


## getTunnelInToonTrack. Wait already swung, unwind the pivot from -135 to 0,
## release the lateral pull over the last 90/135, then run straight out to Y 5.
static func in_local(end_x: float, elapsed: float) -> Vector3:
	var straight := absf(_OUT_Y - _PIVOT_Y) / _FORWARD
	if elapsed <= 0.8 + _PIVOT_DUR:
		var turn_t := clampf(maxf(elapsed - 0.8, 0.0), 0.0, _PIVOT_DUR)
		var swung := _unwind(end_x, turn_t)
		return Vector3(_PIVOT_X + swung.x, _PIVOT_Y + swung.y, _FEET)
	var along := clampf((elapsed - 0.8 - _PIVOT_DUR) / straight, 0.0, 1.0)
	return Vector3(end_x, lerpf(_PIVOT_Y, _OUT_Y, along), _FEET)


static func in_length() -> float:
	return 0.8 + _PIVOT_DUR + absf(_OUT_Y - _PIVOT_Y) / _FORWARD


static func world_on(origin: Node3D, local: Vector3) -> Vector3:
	var basis := origin.global_basis
	return origin.global_position + basis.x * local.x + basis.y * local.y + basis.z * local.z


static func local_on(origin: Node3D, world: Vector3) -> Vector3:
	return origin.global_transform.affine_inverse() * world


static func heading_of(dir: Vector3) -> float:
	return rad_to_deg(atan2(-dir.x, -dir.z))


## Godot numbers a second empty tunnel_origin as tunnel_origin2. The DNA name
## is still the shaft the movie is parented to.
static func origin_under(node: Node) -> Node3D:
	for child in node.get_children():
		if child is Node3D and _origin_name(String(child.name)):
			return child as Node3D
		var deeper := origin_under(child)
		if deeper != null:
			return deeper
	return null


static func find_link(node: Node, code: String, zone: int) -> Node3D:
	var prefix := "linktunnel_%s_%d" % [code, zone]
	var node_name := String(node.name)
	if node is Node3D and node_name.begins_with(prefix):
		var rest := node_name.substr(prefix.length())
		if rest.is_empty() or rest.begins_with("_") or rest.begins_with("@"):
			return node as Node3D
	for child in node.get_children():
		var found := find_link(child, code, zone)
		if found != null:
			return found
	return null


static func _origin_name(node_name: String) -> bool:
	if not node_name.begins_with("tunnel_origin"):
		return false
	var rest := node_name.substr("tunnel_origin".length())
	return rest.is_empty() or rest.begins_with("@") or rest.is_valid_int()


static func _swing(start_x: float, pivot_t: float) -> Vector2:
	var pivot_lerp := _PIVOT_DUR * (90.0 / _PIVOT_ANGLE)
	var ox := start_x - _PIVOT_X
	var target := _CENTER + (ox - _CENTER) * (1.0 - _INFLUENCE)
	var pulled := target
	if pivot_t < pivot_lerp:
		pulled = lerpf(ox, target, clampf(pivot_t / pivot_lerp, 0.0, 1.0))
	var angle := deg_to_rad(-_PIVOT_ANGLE * clampf(pivot_t / _PIVOT_DUR, 0.0, 1.0))
	return Vector2(pulled * cos(angle), pulled * sin(angle))


static func _unwind(end_x: float, turn_t: float) -> Vector2:
	var pivot_lerp := _PIVOT_DUR * (90.0 / _PIVOT_ANGLE)
	var ox := end_x - _PIVOT_X
	var pulled := _CENTER + (ox - _CENTER) * (1.0 - _INFLUENCE)
	var pivot_x := pulled
	var blend_at := _PIVOT_DUR - pivot_lerp
	if turn_t > blend_at:
		var along := clampf((turn_t - blend_at) / pivot_lerp, 0.0, 1.0)
		pivot_x = lerpf(pulled, ox, along)
	var angle := deg_to_rad(lerpf(-_PIVOT_ANGLE, 0.0, clampf(turn_t / _PIVOT_DUR, 0.0, 1.0)))
	return Vector2(pivot_x * cos(angle), pivot_x * sin(angle))
