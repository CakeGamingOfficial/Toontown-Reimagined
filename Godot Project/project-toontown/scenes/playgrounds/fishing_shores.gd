extends RefCounted

## DNA fishing_spot. Walking into the 1.5 sphere starts a cast. The spot's
## heading is the direction the toon faces, out over the pond.

const _DATA := preload("res://scenes/playgrounds/fishing_shore_data.gd")


## Pajama Place's piers met the shore at a slant, up to 13 degrees off, and one was
## higher and farther back than the rest. This is where each goes so that all four meet
## it squarely and reach as far over the water: yaw, then the place inside the pond.
const _SQUARED := {
	"pajama_place.tscn": {
		"fishing_spot_DNARoot": [-160.2, Vector3(239.66, -329.84, 0.35)],
		"fishing_spot_DNARoot2": [-108.1, Vector3(227.64, -345.19, 0.35)],
		"fishing_spot_DNARoot3": [-39.8, Vector3(233.24, -360.6, 0.35)],
		"fishing_spot_DNARoot4": [14.6, Vector3(249.12, -365.46, 0.35)],
	},
}


## The first digits of a place's zone, and the pier made for it. The farm and Acorn
## Acres build their own.
const _THEMES := {
	1: "donalds_dock",
	2: "toontown_central",
	3: "the_brrrgh",
	4: "minnies_melodyland",
	5: "daisy_gardens",
	9: "donalds_dreamland",
	16: "toon_estate",
}
## What stays solid under the new planks: the plain pier's deck, a hair lower.
const _DECK := AABB(Vector3(-1.95, -5.98, -0.2), Vector3(3.9, 8.08, 0.17))


## Lays each place's own piers over the plain ones. It has to run before the collision
## is built and the streets are folded, which is why playground_collision.gd calls it.
static func dress(host: Node) -> void:
	if host == null or host.has_meta("piers_dressed"):
		return
	host.set_meta("piers_dressed", true)
	_square_up(host)
	var file := host.scene_file_path.get_file()
	if file.begins_with("toon_estate"):
		file = "toon_estate.tscn"
	var info: Dictionary = _DATA.SHORES.get(file, {})
	@warning_ignore("integer_division")
	var theme: String = _THEMES.get(int(info.get("zone", 0)) / 1000, "")
	var path := "res://assets/fishing_piers/%s.glb" % theme
	if theme == "" or not ResourceLoader.exists(path):
		return
	var model := load(path) as PackedScene
	for node: Node in host.find_children("fishing_spot*", "Node3D", true, false):
		var pier := node as Node3D
		for piece: Node in pier.find_children("*", "MeshInstance3D", true, false):
			var mesh := piece as MeshInstance3D
			if String(mesh.name).begins_with("board"):
				mesh.mesh = _plain_deck(mesh.mesh)
			else:
				mesh.mesh = null
		var themed := model.instantiate() as Node3D
		themed.name = "ThemedPier"
		# The deck below is the solid part, and folding would lose the paint.
		themed.set_meta("no_solid", true)
		themed.rotation.x = PI / 2.0
		pier.add_child(themed)


static func _plain_deck(old: Mesh) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = _DECK.size
	tool.append_from(box, 0, Transform3D(Basis.IDENTITY, _DECK.get_center()))
	var deck := tool.commit()
	if old != null and old.get_surface_count() > 0:
		deck.surface_set_material(0, old.surface_get_material(0))
	return deck


static func _square_up(host: Node) -> void:
	var moves: Dictionary = _SQUARED.get(host.scene_file_path.get_file(), {})
	for pier_name: String in moves:
		var pier := host.find_child(pier_name, true, false) as Node3D
		if pier != null:
			# The pond lies the way Panda does, with Z up.
			pier.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(moves[pier_name][0])), moves[pier_name][1])


static func place(host: Node) -> void:
	if host == null or Engine.is_editor_hint():
		return
	if host.find_child("FishingShores", true, false) != null:
		return
	var file := host.scene_file_path.get_file()
	if file.begins_with("toon_estate"):
		file = "toon_estate.tscn"
	var info: Dictionary = _DATA.SHORES.get(file, {})
	if info.is_empty():
		return
	var anchored := bool(info["anchored"])
	var origin: Node3D = null
	if anchored:
		origin = host.find_child("npc_fisherman_origin_0", true, false) as Node3D
		if origin == null:
			return
	var pond := host.find_child("fishing_pond*", true, false) as Node3D
	if pond == null:
		pond = host as Node3D
	if pond == null:
		return
	var holder := Node3D.new()
	holder.name = "FishingShores"
	pond.add_child(holder)
	var zone := int(info["zone"])
	var water := float(info["water"])
	var spots: Array = info["spots"]
	var index := 0
	for entry in spots:
		index += 1
		var row: Array = entry
		var spot := Node3D.new()
		# A repeated name is discarded, so the later docks never matched a search.
		spot.name = "FishingShore%d" % index
		holder.add_child(spot)
		var heading := float(row[3])
		if anchored:
			spot.global_position = origin.global_position + Vector3(float(row[0]), float(row[1]), float(row[2]))
		else:
			spot.global_position = Vector3(float(row[0]), float(row[1]), float(row[2]))
		var pier := _take_pier(host, spot.global_position)
		if pier != null:
			# The cast stands on the exported pier, facing along its planks.
			spot.global_transform = pier.global_transform
			heading = _heading_of(pier)
		else:
			spot.global_basis = _basis(heading)
		spot.set_meta("heading", heading)
		spot.set_meta("zone", zone)
		spot.set_meta("water", water)


static func _take_pier(host: Node, near: Vector3) -> Node3D:
	var best: Node3D = null
	var best_gap := 12.0
	for node in host.find_children("fishing_spot*", "Node3D", true, false):
		var pier := node as Node3D
		if pier == null or pier.has_meta("shore_taken"):
			continue
		var gap := pier.global_position.distance_to(near)
		if gap < best_gap:
			best_gap = gap
			best = pier
	if best != null:
		best.set_meta("shore_taken", true)
	return best


static func _heading_of(pier: Node3D) -> float:
	var forward := pier.global_basis * Vector3(0.0, 1.0, 0.0)
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return 0.0
	return rad_to_deg(atan2(-forward.x, -forward.z))


static func _basis(heading: float) -> Basis:
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	return upright.rotated(Vector3.UP, deg_to_rad(heading))
