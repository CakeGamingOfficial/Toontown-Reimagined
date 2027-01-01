extends SceneTree
## Pictures of accessories on every head and body, to check the fit.
##   godot --path . -s tools/accessories/fit_sheet.gd -- OUT_FOLDER ID_OR_MODEL[:slot:index] ...
const FACES := preload("res://scenes/friends/friend_faces.gd")
const KINDS := "dchmrfpbswg"
const COLORS: Array[int] = [10, 9, 5, 16, 1, 12, 19, 4, 14, 8, 11]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var heads := _room(Vector2i(2000, 460), 4.6)
	var bodies := _room(Vector2i(2000, 460), 7.4)
	var on_heads: Array[ToonActor] = []
	var on_bodies: Array[ToonActor] = []
	for i in KINDS.length() * 2:
		on_heads.append(_toon(heads, KINDS[i % KINDS.length()] + ("l" if i < KINDS.length() else "s") + "s", "ms", "m" if i % 3 else "f", COLORS[i % KINDS.length()]))
	for i in 9:
		on_bodies.append(_toon(bodies, KINDS[i] + "ss", ["s", "m", "l"][i % 3] + "s", "m", COLORS[i]))
	for step in 12:
		await process_frame
	for i in KINDS.length() * 2:
		var toon := on_heads[i]
		var skull := toon.call("_find", toon, "def_head") as Node3D
		toon.global_position += Vector3(-9.1 + 1.82 * (i % KINDS.length()), (1.15 if i < KINDS.length() else -1.15) - 0.75, 0.0) - skull.global_position
		for part: Node in toon.find_children("*", "MeshInstance3D", true, false):
			if not skull.is_ancestor_of(part):
				(part as MeshInstance3D).layers = 0
	for i in 9:
		on_bodies[i].position = Vector3(-12.8 + 3.2 * i, -2.9, 0.0)
		on_bodies[i].rotation_degrees.y = [15.0, 80.0, 195.0][i / 3]
	for i in range(1, args.size()):
		var bits := args[i].split("|")
		var item := _item(bits)
		var slot := String(item["slot"])
		var body := slot == "backpack" or slot == "shoes"
		for toon: ToonActor in (on_bodies if body else on_heads):
			_put_on(toon, item, bits[0])
		var view: SubViewport = bodies if body else heads
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [out, bits[0].get_file().get_basename()])
	quit()


func _room(pixels: Vector2i, tall: float) -> SubViewport:
	var made: Dictionary = FACES.stage(pixels)
	var view: SubViewport = made["view"]
	view.transparent_bg = false
	for lamp: Node in view.get_children():
		if lamp is WorldEnvironment:
			(lamp as WorldEnvironment).environment.background_color = Color(0.62, 0.76, 0.86)
	view.msaa_3d = Viewport.MSAA_4X
	root.add_child(view)
	var camera: Camera3D = made["camera"]
	camera.size = tall
	camera.position = Vector3(0.0, 0.0, 14.0)
	return view


func _toon(view: SubViewport, head: String, torso: String, gender: String, color: int) -> ToonActor:
	var toon := ToonActor.new()
	toon.load_extra_clips = false
	toon.footsteps = false
	view.add_child(toon)
	toon.show_style(ToonStyle.from_dict({"gender": gender, "head": head, "torso": torso, "legs": torso.substr(0, 1), "head_color": color, "arm_color": color, "leg_color": color, "top_tex": 0, "top_color": 0, "bot_tex": 0, "bot_color": 10}))
	toon.rotation_degrees.y = 208.0
	return toon


func _item(bits: PackedStringArray) -> Dictionary:
	if bits.size() == 1:
		var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/toons/accessories/catalog.json"))
		return (parsed["items"] as Dictionary)[bits[0]]
	return {"slot": bits[1], "index": int(bits[2]), "light": bits.size() > 3, "mesh": bits[3] if bits.size() > 3 else ""}


func _put_on(toon: ToonActor, item: Dictionary, named: String) -> void:
	var slot := String(item["slot"])
	if named.is_valid_int():
		toon.wear_accessories({slot: int(named)})
		if slot == "shoes":
			toon.call("_sync_shoes", [{"instance": toon.call("_find", toon, String(item["mesh"]))}])
		return
	# Not in the game yet: read straight from its file and put where the game would.
	if slot == "shoes":
		# Shoes are named MESH-LONG after the picture: bits are picture|shoes|0|mesh.
		var book: Dictionary = toon.call("_accessory_catalog")
		(book["items"] as Dictionary)["99"] = {"slot": "shoes", "mesh": item["mesh"], "texture": "", "index": 0}
		toon.wear_accessories({"shoes": 99})
		var style_now: ToonStyle = toon.get("_style")
		var long_one := named.get_basename() + "_long.png"
		var picture := Image.load_from_file(long_one if style_now.legs == "l" and FileAccess.file_exists(long_one) else named)
		for part: Node in toon.find_children(String(item["mesh"]), "MeshInstance3D", true, false):
			(part as MeshInstance3D).material_override = toon.call("_body_material", ImageTexture.create_from_image(picture), Color.WHITE, 0.0)
			(part as MeshInstance3D).visible = true
		toon.set_locomotion(0.0, false, false, 0.0)
		return
	toon.wear_accessories({} if slot != "hat" or item["light"] else {"hat": 110})
	for old: Node in toon.find_children("catalog_*", "", true, false):
		old.free()
	var paper := GLTFDocument.new()
	var state := GLTFState.new()
	paper.append_from_file(named, state)
	var prop := paper.generate_scene(state) as Node3D
	prop.name = "catalog_" + slot
	var host := toon.call("_find", toon, "def_joint_attachFlower" if slot == "backpack" else "head_look") as Node3D
	if slot != "backpack" and host.get_child_count() > 0 and host.get_child(0) is Node3D:
		host = host.get_child(0) as Node3D
	host.add_child(prop)
	var style: ToonStyle = toon.get("_style")
	prop.transform = toon.call("_accessory_xform", item, style.torso.substr(0, 1) if slot == "backpack" else style.head.substr(0, 2))
	toon.call("_retint_accessory", prop, null)
