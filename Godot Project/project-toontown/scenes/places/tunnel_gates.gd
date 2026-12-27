extends RefCounted

## Swaps the original tunnels for the themed ones in assets/tunnels.
##
## Every classic tunnel was the same stone gate. The new front belongs to the
## place it stands in, and its arch, ornaments and far shaft belong to the
## place it leads to. tools/build_tunnels.py makes the models.
##
## Only what is drawn and bumped into changes. The linktunnel node, its
## tunnel_origin and the sign stay, because the trip and the arrival are
## measured from them. The floor stays too, so it still meets the pavement.
##
## Three tunnels were already one of a kind: the Speedway tire, the log cabin and
## the golf clubhouse. Those are the same design built again with more detail, by
## tools/build_landmark_tunnels.py.
##
## This has to run before a street is folded or a playground gets its solids.

const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _MODELS := "res://assets/tunnels/%s_%s_%s.glb"
## How far the sign stands out from the wall, in front of the new arch.
const _SIGN_OUT := 1.75
## Where each street's far end comes out. A playground's gate wears that
## neighborhood's colors. A street that ends at a Cog HQ keeps its own.
const _LEADS: Dictionary[int, String] = {
	1100: "tt", 1200: "dg", 1300: "br",
	2100: "dg", 2200: "mm", 2300: "dd",
	3100: "dd", 3200: "mm", 3300: "br",
	4100: "tt", 4200: "br", 4300: "dl",
	5100: "tt", 5200: "dd", 5300: "dg",
	9100: "mm", 9200: "dl", 9300: "ff",
}
## The signposts beside a gate used to lean on its wall. This clears the columns.
const _POST_OUT := 4.4
const _HOMES: Array[String] = ["tt", "dd", "dg", "mm", "br", "dl", "gs"]


static func install(root: Node, host: Node) -> void:
	var home := _home_of(host)
	for found: Node in root.find_children("linktunnel_*", "Node3D", true, false):
		dress(found as Node3D, home)
	_speedway(root)
	_cabins(root)
	_clubhouses(root)


static func _home_of(host: Node) -> String:
	if host != null:
		for zone: int in _LINKS._BRANCH:
			if String(_LINKS._BRANCH[zone]) == host.scene_file_path:
				return String(_LINKS._CODE.get(_LINKS.hood_of(zone), "tt"))
	# The tutorial's street is a piece of Toontown Central.
	return "tt"


## For a tunnel that is put up after the place has loaded.
static func dress(tunnel: Node3D, home: String) -> void:
	var words := String(tunnel.name).split("_")
	if words.size() < 3 or not words[2].is_valid_int():
		return
	var code := words[1]
	if not code in _HOMES or not home in _HOMES:
		return
	var kind := ""
	var to := code
	var front := _child(tunnel, "neighborhood_tunnel_front")
	var old: Array[Node3D] = []
	if front != null:
		kind = "link"
		old.append(_child(tunnel, "neighborhood_tunnel_building"))
	else:
		front = _child(tunnel, "safe_zone_entrance_front")
		var body := _child(tunnel, "tunnel_down_entrance")
		if front == null or body == null:
			return
		old.append(body)
		kind = "back"
		if String(body.name).begins_with("tunnel_down_entrance_2"):
			kind = "gate"
			to = _LEADS.get(_LINKS.branch_of(words[2].to_int()), code)
	var face := front as MeshInstance3D
	var path := _MODELS % [kind, home, to]
	if face == null or face.mesh == null or not ResourceLoader.exists(path):
		return
	for part: String in ["tunnel_walls", "tunnel_ceiling", "s_tunnel_walls", "s_tunnel_ceiling"]:
		old.append(_child(tunnel, part))
	var gate := (load(path) as PackedScene).instantiate() as Node3D
	gate.name = "tunnel_gate"
	gate.transform = _seat(face.get_aabb(), kind == "gate")
	_match_light(gate, face)
	var ahead := gate.transform.basis.z
	for child: Node in face.get_children():
		if child is MeshInstance3D and String(child.name).begins_with("sign"):
			_stand_out(child as MeshInstance3D, gate.transform, ahead)
	for child: Node in tunnel.get_children():
		if child is Label3D:
			(child as Label3D).position += ahead * (_SIGN_OUT - 0.1)
	if kind == "gate":
		_clear_posts(tunnel, face, gate.transform)
	# The sign hangs from the old front, so that node stays without its mesh.
	face.mesh = null
	face.add_child(gate)
	for piece: Node3D in old:
		if piece != null:
			piece.free()


## The tire on the way to the Speedway. Goofy and the lettering are kept.
static func _speedway(root: Node) -> void:
	for found: Node in root.find_children("linktunnel_gs_8000*", "Node3D", true, false):
		var plate := found.find_child("sign_front*", true, false) as MeshInstance3D
		if plate == null or not _raise(plate, "speedway", true):
			continue
		var group := plate.get_parent()
		for child: Node in group.get_children():
			var part := String(child.name)
			if part.begins_with("polySurface4"):
				_lift_goofy(child as MeshInstance3D)
			elif part.begins_with("pTorus") or part.begins_with("pC") or part.begins_with("polySurface") or part.begins_with("group"):
				child.free()


## Goofy is the last piece of a mesh that also holds the old frame. He leans
## out over the new frame, which is thicker.
static func _lift_goofy(card: MeshInstance3D) -> void:
	if card == null or card.mesh == null or card.mesh.get_surface_count() != 3:
		return
	var only := ArrayMesh.new()
	for surface: int in [0, 2]:
		only.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, card.mesh.surface_get_arrays(surface))
		only.surface_set_material(only.get_surface_count() - 1, card.get_active_material(surface))
	card.mesh = only
	card.position.y += 0.45
	_sharpen(card, 1, "art_goofy")


## The log cabin stands at both ends of the way between Acorn Acres and the Dock.
static func _cabins(root: Node) -> void:
	for found: Node in root.find_children("outdoor_zone_entrance_cabin_front*", "MeshInstance3D", true, false):
		var face := found as MeshInstance3D
		if not _raise(face, "cabin", false):
			continue
		var cabin := face.get_parent()
		for child: Node in cabin.get_children():
			var part := String(child.name)
			if child != face and not part.contains("floor") and not part.contains("shadow"):
				child.free()
		for child: Node in cabin.get_parent().get_children():
			if String(child.name).begins_with("outdoor_zone_entrance_tree"):
				child.free()
		# The lettering hangs from the old board, so only its picture goes.
		var board := _child(face, "sign") as MeshInstance3D
		if board != null:
			board.mesh = null


## Chip 'n Dale's clubhouse, at both ends of the way to the golf course.
static func _clubhouses(root: Node) -> void:
	for found: Node in root.find_children("chip_dale_entrance*", "Node3D", true, false):
		var wall := found.find_child("building1*", true, false) as MeshInstance3D
		if wall == null or not _raise(wall, "clubhouse", false):
			continue
		var front := _child(found, "front_building")
		if front != null:
			# At the golf course the lettering hangs from a piece of the roof.
			var lettering := front.find_child("sign*", true, false) as Node3D
			if lettering != null and lettering.get_parent() != front:
				var kept := (lettering.get_parent() as Node3D).transform * lettering.transform
				lettering.get_parent().remove_child(lettering)
				front.add_child(lettering)
				lettering.transform = kept
			for child: Node in front.get_children():
				if child == lettering and not child is MeshInstance3D:
					continue
				if String(child.name).begins_with("sign"):
					_sharpen(child as MeshInstance3D, 0, "art_golf_sign")
				else:
					child.free()
		for child: Node in wall.get_parent().get_children():
			if child != wall:
				child.free()
		for child: Node in found.get_children():
			if child is MeshInstance3D and String(child.name).begins_with("tunnel"):
				child.free()
		var pair := found.find_child("chip_dale", true, false)
		if pair == null:
			continue
		for child: Node in pair.get_children():
			var part := String(child.name)
			if part.begins_with("Dale") or part.begins_with("pPlane2"):
				_sharpen(child as MeshInstance3D, 0, "art_golfers")
			else:
				child.free()


## Stands a landmark on the old model's own center, in place of one of its parts.
static func _raise(face: MeshInstance3D, landmark: String, turned: bool) -> bool:
	var path := "res://assets/tunnels/landmark_%s.glb" % landmark
	if face.mesh == null or not ResourceLoader.exists(path):
		return false
	var gate := (load(path) as PackedScene).instantiate() as Node3D
	gate.name = "tunnel_gate"
	gate.transform = _seat(AABB(), turned)
	_match_light(gate, face)
	face.mesh = null
	face.add_child(gate)
	return true


## The same picture at four times the size, with a clean edge.
## tools/sharpen_tunnel_art.gd makes these.
static func _sharpen(card: MeshInstance3D, surface: int, picture: String) -> void:
	var path := "res://assets/tunnels/%s.png" % picture
	if card == null or card.mesh == null or not ResourceLoader.exists(path):
		return
	var before := card.get_active_material(surface) as BaseMaterial3D
	if before == null:
		return
	var paint := before.duplicate() as BaseMaterial3D
	paint.albedo_texture = load(path) as Texture2D
	card.set_surface_override_material(surface, paint)


## The new models are Y up and face +Z. The old ones are Z up. A playground's
## gate faces +Y there, and a street's faces -Y.
static func _seat(box: AABB, turned: bool) -> Transform3D:
	var basis := Basis(Vector3.RIGHT, Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0))
	if turned:
		basis = Basis(Vector3(0.0, 0.0, 1.0), PI) * basis
	return Transform3D(basis, Vector3(box.get_center().x, box.position.y, box.position.z))


static func _stand_out(plate: MeshInstance3D, seat: Transform3D, ahead: Vector3) -> void:
	var middle: Vector3 = plate.transform * plate.get_aabb().get_center()
	var out := (middle - seat.origin).dot(ahead)
	plate.position += ahead * maxf(_SIGN_OUT - out, 0.0)


## Walks the signposts out from between the new columns.
static func _clear_posts(tunnel: Node3D, face: MeshInstance3D, seat: Transform3D) -> void:
	if not face.is_inside_tree():
		return
	# The posts are kept with the props, in another branch of the playground.
	var place := tunnel.get_parent()
	var posts: Array[Node] = []
	while posts.is_empty() and place is Node3D:
		posts = place.find_children("neighborhood_sign_*", "Node3D", true, false)
		place = place.get_parent()
	var mouth := face.global_transform * seat
	for found: Node in posts:
		var post := found as Node3D
		if post.get_child_count() == 0:
			continue
		var foot := _child(post, "base")
		var spot := mouth.affine_inverse() * _middle(foot if foot != null else post)
		if absf(spot.x) < 23.0 and spot.z > -1.0 and spot.z < _POST_OUT and absf(spot.y) < 12.0:
			post.global_position += mouth.basis.z * (_POST_OUT - spot.z)


static func _middle(node: Node3D) -> Vector3:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return node.global_transform * (node as MeshInstance3D).get_aabb().get_center()
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		return _middle(found as Node3D)
	return node.global_position


## The Brrrgh and Dreamland light their buildings. The other places paint the
## light on. The gate follows whatever the old front did.
static func _match_light(gate: Node3D, face: MeshInstance3D) -> void:
	var before := face.get_active_material(0) as BaseMaterial3D
	if before == null:
		return
	for found: Node in gate.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var paint := mesh.get_active_material(surface) as StandardMaterial3D
			if paint == null or paint.shading_mode == before.shading_mode:
				continue
			paint = paint.duplicate() as StandardMaterial3D
			paint.shading_mode = before.shading_mode
			mesh.set_surface_override_material(surface, paint)


## The importer numbers a name it has already used.
static func _child(root: Node, wanted: String) -> Node3D:
	for child: Node in root.get_children():
		if child is Node3D and String(child.name).begins_with(wanted):
			return child as Node3D
	for child: Node in root.get_children():
		var deeper := _child(child, wanted)
		if deeper != null:
			return deeper
	return null
