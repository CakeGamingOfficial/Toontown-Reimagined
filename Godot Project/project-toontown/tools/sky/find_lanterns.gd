extends SceneTree

## Finds the lanterns in the hand-built places and writes assets/sky/lanterns.json, which
## night_lights.gd reads. They are part of bigger meshes, so they are told by the color of their
## glass. Run it again after a street or playground in the list has been rebuilt:
## godot --headless --path . -s tools/sky/find_lanterns.gd

const _OUT := "res://assets/sky/lanterns.json"
const _PLACES: Array[String] = [
	"playgrounds/acorn_oaks", "playgrounds/funny_farm", "streets/smore_street", "streets/hickory_hollow",
	"streets/pancake_pass", "streets/pitchfork_place", "streets/haywire_highway", "streets/barnyard_boulevard",
	"streets/driftwood_drive",
]
const _GLASS: Array[Color] = [Color("ffe48a"), Color("ffe58c"), Color("ffe28a")]
## The hard hats along Haywire Highway have bulbs of their own yellow, all higher than this.
const _BULB := Vector2(0.955, 0.63)
const _BULBS_ABOVE := 9.0


func _initialize() -> void:
	_look.call_deferred()


func _look() -> void:
	var book := {}
	for place in _PLACES:
		change_scene_to_file("res://scenes/%s.tscn" % place)
		# These places put themselves together as they open.
		for frame in 90:
			await process_frame
		var scene := current_scene
		var groups: Array[Dictionary] = []
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			if node.mesh == null:
				continue
			var at := node.global_transform
			for surface in node.mesh.get_surface_count():
				var arrays := node.mesh.surface_get_arrays(surface)
				if arrays[Mesh.ARRAY_COLOR] == null:
					continue
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
				for index in points.size():
					var point := at * points[index]
					if place.ends_with("haywire_highway"):
						var color := colors[index]
						if point.y > _BULBS_ABOVE and point.y < 11.5 and color.r > 0.8 and Vector2(color.g / color.r, color.b / color.r).distance_to(_BULB) < 0.02:
							_join(groups, point)
					elif _is_glass(colors[index]):
						_join(groups, point)
		var found: Array = []
		for group in groups:
			var box: AABB = group["box"]
			var wide := maxf(box.size.x, box.size.z)
			var round_one := int(group["count"]) >= 8 and wide > 0.7 and wide < 4.0 and absf(box.size.x - box.size.z) < 0.5
			# Driftwood Drive's lamps have one band of glass, so all of its points are level.
			var band := place.ends_with("driftwood_drive") and box.size.y < 0.1 and wide > 1.4
			if round_one and (band or (int(group["count"]) >= 16 and box.size.y > 0.3 and box.size.y < 5.0)):
				var middle := box.get_center()
				found.append([snappedf(middle.x, 0.1), snappedf(middle.y, 0.1), snappedf(middle.z, 0.1)])
		book[place.get_file()] = found
		print("CHECK ", place, " ", found.size(), " of ", groups.size())
	var file := FileAccess.open(_OUT, FileAccess.WRITE)
	file.store_string(JSON.stringify(book, "", false))
	quit()


## The glass was shaded a little when the place was built, so only the hue is compared.
static func _is_glass(color: Color) -> bool:
	if color.r < 0.55:
		return false
	for glass in _GLASS:
		if absf(color.g / color.r - glass.g / glass.r) < 0.012 and absf(color.b / color.r - glass.b / glass.r) < 0.018:
			return true
	return false


static func _join(groups: Array[Dictionary], point: Vector3) -> void:
	for turn in range(groups.size() - 1, -1, -1):
		var box: AABB = groups[turn]["box"]
		if box.grow(1.3).has_point(point):
			groups[turn]["box"] = box.expand(point)
			groups[turn]["count"] = int(groups[turn]["count"]) + 1
			return
	groups.append({"box": AABB(point, Vector3.ZERO), "count": 1})
