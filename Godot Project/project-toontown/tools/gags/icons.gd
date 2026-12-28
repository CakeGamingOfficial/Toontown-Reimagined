extends SceneTree

## Photographs the gag models for their icons. tools/gags/icons.py turns the photographs into
## the icons in assets/gui/tutorial/gags. It needs a window, so do not run it headless, and
## point APPDATA somewhere else first, since the project's autoloads write saves.
## GAG_SHOTS=<folder> godot --path . -s tools/gags/icons.gd

const _TURN := PI * 0.5
## icon: model, then how far it is turned, how far down the camera looks, how far the camera
## leans, and how far the model is tipped up first.
const _SHOTS: Dictionary = {
	"feather": ["feather", 0.5, 0.5, 0.0, 0.0], "megaphone": ["megaphone", 0.45 + _TURN * 3.0, 0.35, 0.3, 0.0],
	"lipstick": ["lipstick", 0.45 + _TURN, 0.35, -0.5, 0.0], "bamboo_cane": ["cane", 0.45 + _TURN, 0.1, 0.0, _TURN],
	"juggling_cubes": ["cubes", 0.5, 0.5, 0.0, 0.0], "ladder": ["ladder", 0.3, 0.0, 0.0, 0.0],
	"rake": ["rake", 0.45, 0.3, 0.0, _TURN], "marbles": ["marbles", 0.5, 0.5, 0.0, 0.0],
	"quicksand_icon": ["quicksand", 0.5, 0.85, 0.0, 0.0], "trapdoor": ["trapdoor", 0.5, 0.8, 0.0, 0.0],
	"tnt": ["tnt", 0.5, 0.5, 0.0, 0.0], "traintracks": ["train", 0.5, 0.5, 0.0, 0.0],
	"small_magnet": ["magnet", 0.5, 0.75, -0.5, 0.0], "hypno_goggles": ["hypno-goggles", 0.5, 0.5, 0.0, 0.0],
	"screen": ["slideshow", 0.35 + _TURN * 2.0, 0.3, 0.0, 0.0], "bikehorn": ["bikehorn", 0.5, 0.5, 0.0, 0.0],
	"whistle": ["whistle", 0.45 + _TURN, 0.35, 0.0, 0.0], "bugle": ["bugle", 0.5, 0.5, 0.0, 0.0],
	"aoogah": ["aoogah", 0.5, 0.5, 0.0, 0.0], "elephant": ["elephant", 0.5, 0.5, 0.0, 0.0],
	"fog_horn": ["fog_horn", 0.45 + _TURN, 0.35, 0.3, 0.0], "opera_singer": ["singing", 0.4 + _TURN * 2.0, 0.2, 0.0, 0.0],
	"tart": ["tart", 0.5, 0.5, 0.0, 0.0], "fruit_pie_slice": ["fruitpie-slice", 0.5, 0.5, 0.0, 0.0],
	"cream_pie_slice": ["creampie-slice", 0.5, 0.5, 0.0, 0.0], "fruitpie": ["fruitpie", 0.5, 0.6, 0.0, 0.0],
	"creampie": ["creampie", 0.5, 0.5, 0.0, 0.0], "cake": ["birthday-cake", 0.5, 0.5, 0.0, 0.0],
	"wedding": ["wedding-cake", 0.5, 0.35, 0.0, 0.0], "squirt_flower": ["squirting-flower", 0.5, 0.5, 0.0, 0.0],
	"glass_of_water": ["glass", 0.45, 0.35, 0.15, _TURN], "water_gun": ["water-gun", 0.5, 0.35, 0.0, 0.0],
	"seltzer_bottle": ["bottle", 0.45, 0.3, 0.6, _TURN], "firehose": ["firehose", 0.5, 0.5, 0.0, 0.0],
	"hydrant": ["hydrant", 0.45 + _TURN, 0.35, 0.0, 0.0], "storm_cloud": ["stormcloud", 0.5, 0.5, 0.0, 0.0],
	"geyser": ["geyser", 0.5, 0.5, 0.0, 0.0], "flower_pot": ["flowerpot", 0.5, 0.5, 0.0, 0.0],
	"sandbag": ["sandbag", 0.5, 0.35, 0.0, 0.0], "anvil": ["anvil", 0.5, 0.5, 0.0, 0.0],
	"weight": ["weight", 0.5, 0.5, 0.0, 0.0], "safe_box": ["safe", 0.35 + _TURN * 2.0, 0.35, 0.0, 0.0],
	"piano": ["piano", 0.45, 0.35, 0.0, _TURN], "ship": ["ship", 0.5, 0.5, 0.0, 0.0],
	"1dollarbill": ["1dollar", 0.35 + _TURN, 0.8, -0.45, 0.0], "5dollarbill": ["5dollar", 0.35 + _TURN, 0.8, -0.45, 0.0],
	"10dollarbill": ["10dollar", 0.35 + _TURN, 0.8, -0.45, 0.0], "bannana_peel": ["banana", 0.4 + _TURN, 0.45, 0.0, _TURN],
}
## How many seconds into its clip each one looks best.
const _POSED: Dictionary = {
	"feather": 1.5, "cubes": 3.0, "rake": 0.5, "marbles": 1.2, "tnt": 0.5, "hypno-goggles": 1.5,
	"glass": 0.8, "firehose": 2.0, "stormcloud": 1.0, "birthday-cake": 0.5,
}
## These start out shrunk to nothing on the end of a line. The frame to show, and its box.
const _HUNG: Dictionary = {
	"1dollar": [79, AABB(Vector3(-0.33, 0.0, 0.24), Vector3(0.61, 0.97, 0.15))],
	"5dollar": [79, AABB(Vector3(-0.33, 0.0, 0.24), Vector3(0.61, 0.97, 0.15))],
	"10dollar": [79, AABB(Vector3(-0.33, 0.0, 0.24), Vector3(0.61, 0.97, 0.15))],
	"banana": [30, AABB(Vector3(-0.4, -0.9, -0.8), Vector3(1.1, 1.55, 1.05))],
}

var _views: Dictionary[String, SubViewport] = {}


func _initialize() -> void:
	_shoot.call_deferred()


func _shoot() -> void:
	var out := OS.get_environment("GAG_SHOTS")
	await process_frame
	var movie: Node = (load("res://scenes/battle/gag_movie.gd") as GDScript).new()
	movie.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(movie)
	for icon: String in _SHOTS:
		await _set_up(movie, icon)
	await create_timer(0.8).timeout
	for icon: String in _views:
		_views[icon].get_texture().get_image().save_png(out.path_join(icon + ".png"))
	print("Photographed %d gags" % _views.size())
	quit()


func _set_up(movie: Node, icon: String) -> void:
	var shot: Array = _SHOTS[icon]
	var gag := String(shot[0])
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i.ONE * (1200 if gag in ["ladder", "cubes", "cane", "rake"] else 512)
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var prop := movie.call("_make", gag) as Node3D
	prop.reparent(view)
	prop.transform = Transform3D.IDENTITY
	if _POSED.has(gag):
		movie.call("_pose_prop", prop, gag, float(_POSED[gag]))
	var box := AABB()
	if _HUNG.has(gag):
		var above := prop.find_child("BendingSkin", true, false).get_parent() as Node3D
		while above != prop:
			above.transform = Transform3D.IDENTITY
			above = above.get_parent() as Node3D
		(load("res://scenes/battle/gag_paint.gd") as GDScript).call("pose", prop, float(_HUNG[gag][0]))
		box = _HUNG[gag][1]
	else:
		box = _box_of(prop)
	# The models stand on their Z side.
	prop.basis = Basis(Vector3.UP, float(shot[1])) * Basis(Vector3.RIGHT, float(shot[4])) * Basis(Vector3.RIGHT, -_TURN)
	await process_frame
	box = prop.global_transform * box
	var reach := box.size.length() * 0.5
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = reach * 2.1
	camera.near = 0.01
	camera.far = reach * 10.0
	camera.global_position = box.get_center() + Vector3(0.0, sin(float(shot[2])), cos(float(shot[2]))) * reach * 3.0
	camera.look_at(box.get_center())
	camera.rotate_object_local(Vector3.BACK, float(shot[3]))
	camera.current = true
	_views[icon] = view


func _box_of(prop: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or not part.visible:
			continue
		var here := prop.global_transform.affine_inverse() * part.global_transform * part.mesh.get_aabb()
		box = here if first else box.merge(here)
		first = false
	return box
