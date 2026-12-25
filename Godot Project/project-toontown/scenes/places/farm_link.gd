extends RefCounted

## Funny Farm is zone 7000. Sleep Street (9300) leaves the pillow in Donald's
## Dreamland, and Barnyard Boulevard (7100) meets it on the way to the farm.
## Dreamland shafts are the pillow and the two streets. The farm mouth that
## opens onto Barnyard Boulevard uses the Toontown Central playground tunnel.
## A shaft's name is the zone it comes out in.

const _GLB := "res://assets/neighborhoods/donalds_dreamland/donalds_dreamland.glb"
const _FF_SIGN := "res://assets/neighborhoods/funny_farm/FF_PlaygroundSign.glb"
const _FF_SIGN_LEFT := "res://assets/neighborhoods/funny_farm/FF_PlaygroundSign_Left.glb"
const _SOURCE := "linktunnel_dl_9101_DNARoot"
const _TT_GLB := "res://assets/neighborhoods/toontown_central/toontown_central.glb"
const _TT_SOURCE := "linktunnel_tt_2226_DNARoot"

# Melodyland posts are about 7 tall. The imported sign already carries the glTF
# scale, so this is only the rest of the way there.
const _SIGN_FIT := 6.95 / (0.789 * 1.8376)
## The old Sleep Street signs with the road on their +Y side. The rest have a
## wall there.
const _ROAD_AHEAD: Array[String] = [
	"neighborhood_sign_MM_DNARoot3", "neighborhood_sign_MM_DNARoot5", "neighborhood_sign_MM_DNARoot7",
]

static var _template: Node3D
static var _tt_template: Node3D


static func place(host: Node3D) -> void:
	var file := host.scene_file_path.get_file()
	if file == "donalds_dreamland.tscn":
		_pillow(host)
	elif file == "funny_farm.tscn":
		_farm(host)
	elif file == "sleep_street.tscn":
		_sleep(host)
	elif file == "barnyard_boulevard.tscn":
		_boulevard(host)


static func _farm(host: Node3D) -> void:
	var zone := host.get_node_or_null("7000_safe_zone") as Node3D
	if zone == null:
		return
	preload("res://scenes/places/farm_yard.gd").build(zone)
	# South gate, on the main-entrance path. Walking out runs north into the playground.
	_barn_gate(zone, "linktunnel_ff_7100_DNARoot", Vector3(0.0, 0.0, 154.0), Vector3(0.0, 0.0, -1.0), "BARNYARD BOULEVARD", "FUNNY FARMS")
	# Haywire Highway is the west end of the ring and Pitchfork Place is the east end.
	_barn_gate(zone, "linktunnel_ff_7200_DNARoot", Vector3(-136.0, 0.0, -2.0), Vector3(1.0, 0.0, 0.0), "HAYWIRE HIGHWAY", "FUNNY FARMS")
	_barn_gate(zone, "linktunnel_ff_7300_DNARoot", Vector3(136.0, 0.0, -4.0), Vector3(-1.0, 0.0, 0.0), "PITCHFORK PLACE", "FUNNY FARMS")
	preload("res://scenes/places/farm_yard.gd").level_gates(zone, ["linktunnel_ff_7100_DNARoot", "linktunnel_ff_7200_DNARoot", "linktunnel_ff_7300_DNARoot"])
	_solidify(zone)


## A copy of Lullaby Lane. The playground mouth already faces Donald's
## Dreamland. The far mouth was Tenor Terrace in Minnie's Melodyland. That
## arch comes out and the Funny Farm barn tunnel goes in its place.
static func _sleep(host: Node3D) -> void:
	var geom := host.get_node_or_null("Geometry") as Node3D
	if geom == null:
		return
	var dream := geom.find_child("linktunnel_dl_9000_DNARoot", true, false) as Node3D
	if dream != null:
		_lettering(dream, dream.name)
	_farm_signs(geom)
	preload("res://scenes/places/sleep_names.gd").place(geom)
	if geom.find_child("linktunnel_ff_7100_DNARoot", true, false) != null:
		return
	var old := geom.find_child("linktunnel_mm_4301_DNARoot", true, false) as Node3D
	if old == null:
		return
	var origin := _mouth(old)
	var marker: Node3D = origin if origin != null else old
	var mouth := marker.global_position
	# tunnel_origin +Y points out of the shaft onto the street.
	var out := marker.global_transform.basis.y
	var parent := old.get_parent()
	old.free()
	if parent == null:
		return
	var barn := preload("res://scenes/places/farm_yard.gd").barn_gate("Barnyard Boulevard", "Funny Farm")
	barn.name = "linktunnel_ff_7100_DNARoot"
	parent.add_child(barn)
	_seat_mouth(barn, mouth, out)
	_post_signs(parent, mouth, out, true)


## Lullaby Lane has seven signs along the road that point to Minnie's
## Melodyland. The same end of Sleep Street goes to Funny Farm, so a farm sign
## stands on each spot with its glove pointing the same way.
static func _farm_signs(geom: Node3D) -> void:
	var right := load(_FF_SIGN) as PackedScene
	var left := load(_FF_SIGN_LEFT) as PackedScene
	if right == null or left == null:
		return
	for old_node in geom.find_children("neighborhood_sign_MM_DNARoot*", "Node3D", true, false):
		var old := old_node as Node3D
		if old.get_child_count() == 0:
			continue
		var board := old.get_child(0) as Node3D
		var parent := old.get_parent()
		if board == null or parent == null:
			continue
		# The board is flat on its local Y, and the glove is to the right of
		# someone looking along it. Both farm models read from either side, but
		# only the front has the cow, so the front goes toward the road.
		var along := board.global_transform.basis.y
		along.y = 0.0
		along = along.normalized()
		var road_ahead := _ROAD_AHEAD.has(String(old.name))
		var front := along if road_ahead else -along
		var face := Basis(Vector3.UP.cross(front), Vector3.UP, front)
		var at := old.global_position
		old.free()
		_one_post(parent, left if road_ahead else right, at, _SIGN_FIT, face, true)


## A copy of Loopy Lane. Its playground arch comes out on Funny Farm.
## Its other street arch comes out on Sleep Street.
static func _boulevard(host: Node3D) -> void:
	var geom := host.get_node_or_null("Geometry") as Node3D
	if geom == null:
		return
	var farm := geom.find_child("linktunnel_tt_2000_DNARoot", true, false) as Node3D
	var sleep := geom.find_child("linktunnel_mm_4101_DNARoot", true, false) as Node3D
	if farm != null:
		farm.name = "linktunnel_ff_7000_DNARoot"
		_lettering(farm, farm.name)
	if sleep != null:
		sleep.name = "linktunnel_dl_9300_DNARoot"
		_lettering(sleep, sleep.name)


static func _pillow(host: Node3D) -> void:
	if host.find_child("linktunnel_dl_9300_DNARoot", true, false) != null:
		return
	var pillow := host.find_child("pillow_main", true, false) as Node3D
	if pillow == null:
		return
	# The pillow fills x -120..-58, y -15..1.6, z -59..58. The west face is the
	# headboard. The arch is 34 deep, so the mouth sits on the bed and the
	# back of the shaft meets the wall. It opens east, toward the playground.
	var mouth := Vector3(-86.0, 1.6, -0.4)
	_shaft(pillow, "linktunnel_dl_9300_DNARoot", mouth, Vector3(1.0, 0.0, 0.0))
	var placed := pillow.find_child("linktunnel_dl_9300_DNARoot", true, false)
	if placed != null:
		_solidify(placed)
	# Melodyland posts flank a mouth about 16 to each side, a step in front.
	_post_signs(pillow, mouth, Vector3(1.0, 0.0, 0.0))


## Two Funny Farms posts, standing like the Melodyland signs at Lullaby Lane.
## Both boards face out of the tunnel. Mirroring the mesh turns the letters
## backwards, so each post is spun instead and the glove stays on the model.
static func _post_signs(parent: Node3D, mouth: Vector3, out_dir: Vector3, plant_now: bool = false) -> void:
	var packed := load(_FF_SIGN) as PackedScene
	var packed_left := load(_FF_SIGN_LEFT) as PackedScene
	if packed == null or packed_left == null:
		return
	var out := out_dir
	out.y = 0.0
	if out.length_squared() < 0.01:
		return
	out = out.normalized()
	var side := out.cross(Vector3.UP)
	var at := mouth + out * 1.5
	at.y = mouth.y
	# Both boards face out. The glove model on +X is the viewer's left post.
	# The other post uses the left-pointing model so its glove aims at the arch.
	var face := Basis(-side, Vector3.UP, out)
	_one_post(parent, packed, at + side * 16.0, _SIGN_FIT, face, plant_now)
	_one_post(parent, packed_left, at - side * 16.0, _SIGN_FIT, face, plant_now)


static func _one_post(parent: Node3D, packed: PackedScene, at: Vector3, fit: float, face: Basis, plant_now: bool = false) -> void:
	var sign := packed.instantiate() as Node3D
	if sign == null:
		return
	sign.name = "PlaygroundSign"
	parent.add_child(sign)
	sign.global_transform = Transform3D(face.scaled(Vector3(fit, fit, fit)), at)
	var ground := at.y
	# A street folds its meshes on the first frame. The posts have to be on
	# the ground before that, or the folded copy stays in the air.
	if plant_now:
		var low := _mesh_min_y(sign)
		if low < 1.0e7:
			sign.global_position.y += ground - low
		return
	parent.get_tree().process_frame.connect(_plant_post.bind(sign, ground), CONNECT_ONE_SHOT)


## The imported sign keeps its own lift. Wait a frame so the pillow collision
## exists, then drop the base onto whatever is under it.
static func _plant_post(sign: Node3D, ground: float) -> void:
	if not is_instance_valid(sign):
		return
	var low := _mesh_min_y(sign)
	if low > 1.0e7:
		_solidify(sign)
		return
	sign.global_position.y += _floor_y(sign, ground) - low
	_solidify(sign)


static func _floor_y(sign: Node3D, fallback: float) -> float:
	var world := sign.get_world_3d()
	if world == null:
		return fallback
	var space := world.direct_space_state
	if space == null:
		return fallback
	var from := sign.global_position + Vector3(0.0, 40.0, 0.0)
	var to := sign.global_position + Vector3(0.0, -40.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return fallback
	return hit.position.y


static func _mesh_min_y(node: Node3D) -> float:
	var low := 1.0e8
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh != null:
			var box := mesh_node.global_transform * mesh_node.mesh.get_aabb()
			low = minf(low, box.position.y)
	for child in node.get_children():
		if child is Node3D:
			low = minf(low, _mesh_min_y(child as Node3D))
	return low


static func _shaft(parent: Node, link_name: String, mouth_at: Vector3, out_dir: Vector3, source: Node3D = null, top := "", bottom := "") -> void:
	if parent.get_node_or_null(link_name) != null or parent.find_child(link_name, true, false) != null:
		return
	var template: Node3D = source
	if template == null:
		template = _tunnel()
	if template == null:
		return
	var tunnel := template.duplicate() as Node3D
	tunnel.name = link_name
	parent.add_child(tunnel)
	# The copied shaft still wears its original street name.
	_lettering(tunnel, link_name, top, bottom)
	_seat_mouth(tunnel, mouth_at, out_dir)


static func _seat_mouth(tunnel: Node3D, mouth_at: Vector3, out_dir: Vector3) -> void:
	var origin := _mouth(tunnel)
	if origin == null:
		return
	var out := out_dir
	out.y = 0.0
	if out.length_squared() < 0.01:
		out = Vector3(1.0, 0.0, 0.0)
	out = out.normalized()
	var side := out.cross(Vector3.UP)
	var wanted := Transform3D(Basis(side, out, Vector3.UP), mouth_at)
	# Place from the mouth's transform inside the shaft, not the shaft's
	# baked playground position.
	var seated := wanted * _under(tunnel, origin).affine_inverse()
	var parent_node := tunnel.get_parent() as Node3D
	if parent_node == null:
		tunnel.global_transform = seated
	else:
		tunnel.transform = parent_node.global_transform.affine_inverse() * seated


static func _under(root: Node3D, node: Node3D) -> Transform3D:
	var rel := Transform3D.IDENTITY
	var current := node
	while current != root:
		rel = current.transform * rel
		var up := current.get_parent()
		if up is Node3D:
			current = up as Node3D
		else:
			break
	return rel


static func _barn_gate(parent: Node, gate_name: String, mouth_at: Vector3, out_dir: Vector3, line_top: String, line_bottom: String) -> void:
	if parent.get_node_or_null(gate_name) != null or parent.find_child(gate_name, true, false) != null:
		return
	var barn := preload("res://scenes/places/farm_yard.gd").barn_gate(line_top, line_bottom)
	barn.name = gate_name
	parent.add_child(barn)
	var planted := mouth_at
	if parent is Node3D:
		planted.y = preload("res://scenes/places/farm_yard.gd")._lawn_y(parent as Node3D, mouth_at)
	_seat_mouth(barn, planted, out_dir)


static func _tunnel() -> Node3D:
	return _cached(_GLB, _SOURCE, _template, false)


static func _tt_tunnel() -> Node3D:
	return _cached(_TT_GLB, _TT_SOURCE, _tt_template, true)


static func _cached(path: String, source_name: String, cached: Node3D, central: bool) -> Node3D:
	if cached != null and is_instance_valid(cached):
		return cached
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var temp := packed.instantiate()
	var found := temp.find_child(source_name, true, false) as Node3D
	if found == null:
		temp.free()
		return null
	var copy := found.duplicate() as Node3D
	temp.free()
	if central:
		_tt_template = copy
	else:
		_template = copy
	return copy


static func _mouth(node: Node) -> Node3D:
	if node is Node3D and String(node.name).begins_with("tunnel_origin"):
		return node as Node3D
	for child in node.get_children():
		var found := _mouth(child)
		if found != null:
			return found
	return null


## The baked sign is two Mickey lines: the place you come out, then its hood.
## Both sit on the mouth plane, local Y 95, centered on local X 60.
static func _lettering(tunnel: Node3D, link_name: String, top := "", bottom := "") -> void:
	var zone := 0
	for part in link_name.split("_"):
		if part.is_valid_int():
			zone = part.to_int()
			break
	var street := ""
	var hood := ""
	if zone == 9300:
		street = "Sleep Street"
		hood = "Donald's Dreamland"
	elif zone == 7100:
		street = "Barnyard Boulevard"
		hood = "Funny Farm"
	elif zone == 7000:
		street = "Playground"
		hood = "Funny Farm"
	elif zone == 9000:
		street = "Playground"
		hood = "Donald's Dreamland"
	if street == "" and top == "":
		return
	# Dreamland arches keep Donald's picture. The two yellow lines name the exit.
	var keep_picture := hood == "Donald's Dreamland"
	if top != "":
		street = top
	if bottom != "":
		hood = bottom
	# The imported shaft names the letter mesh baseline2, not baseline.
	_clear_letters(tunnel, not keep_picture)
	# The plaque is the XZ card at local Y 95. The cream inside the red
	# border is about 14 wide, so a long name has to shrink to stay on it.
	_line(tunnel, street, Vector3(60.0, 95.4, 23.3), 1.6, 14.0)
	_line(tunnel, hood, Vector3(60.0, 95.4, 21.5), 1.05, 13.0)


static func _clear_letters(node: Node, hide_logo: bool) -> void:
	var low := String(node.name).to_lower()
	if low.begins_with("baseline") and node is MeshInstance3D:
		(node as MeshInstance3D).mesh = null
	elif hide_logo and low.begins_with("donald") and node is Node3D:
		(node as Node3D).visible = false
	for child in node.get_children():
		_clear_letters(child, hide_logo)


static func _line(tunnel: Node3D, text: String, at: Vector3, tall: float, wide: float) -> void:
	var label := Label3D.new()
	label.name = "StreetName"
	label.text = text
	label.font = ToonGui.sign_font()
	label.font_size = 110
	label.pixel_size = 0.01
	label.modulate = Color(1.0, 1.0, 0.501961, 1.0)
	label.outline_size = 0
	label.shaded = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.double_sided = true
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ascent: float = label.font.get_ascent(110)
	var measured: Vector2 = label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 110)
	var by_height := tall / maxf(ascent * label.pixel_size, 0.001)
	var by_width := wide / maxf(measured.x * label.pixel_size, 0.001)
	var fit := minf(by_height, by_width)
	# Label3D faces its -Z. Outside the mouth is local +Y, and up is local +Z.
	# The negative width turns the line around so it reads left to right.
	label.basis = Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0))
	label.scale = Vector3(-fit, fit, 1.0)
	label.position = at
	tunnel.add_child(label)


static func _solidify(node: Node) -> void:
	if node.has_meta("no_solid"):
		return
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.visible:
			mesh.create_trimesh_collision()
	for child in node.get_children():
		_solidify(child)
