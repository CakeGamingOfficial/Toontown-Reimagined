extends SceneTree
## Makes the Toon cut-outs that stand in the launcher's scenes.
##   godot --path <game> -s launcher/art/toons.gd -- FOLDER
## Each row: the picture's name, the Toon's looks, and the move, stopped at that second.
const FACES := preload("res://scenes/friends/friend_faces.gd")
const CAST: Array = [
	["main_a", {"gender": "m", "head": "dss", "torso": "ms", "legs": "m", "head_color": 10, "arm_color": 10, "leg_color": 10, "top_tex": 0, "top_color": 0, "bot_tex": 0, "bot_color": 10}, "wave", 1.3, 205.0],
	["main_b", {"gender": "f", "head": "rls", "torso": "sd", "legs": "l", "head_color": 1, "arm_color": 1, "leg_color": 1, "top_tex": 1, "top_color": 8, "bot_tex": 0, "bot_color": 11}, "wave", 1.3, 160.0],
	["exp_a", {"gender": "m", "head": "css", "torso": "ls", "legs": "s", "head_color": 9, "arm_color": 9, "leg_color": 9, "top_tex": 1, "top_color": 7, "bot_tex": 0, "bot_color": 12}, "wave", 1.3, 205.0],
	["exp_b", {"gender": "f", "head": "mss", "torso": "ms", "legs": "m", "head_color": 16, "arm_color": 16, "leg_color": 16, "top_tex": 0, "top_color": 26, "bot_tex": 0, "bot_color": 4}, "happy", 0.7, 165.0],
]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := OS.get_cmdline_user_args()[0]
	for row: Array in CAST:
		var set_up: Dictionary = FACES.stage(Vector2i(1100, 1100))
		var view: SubViewport = set_up["view"]
		var camera: Camera3D = set_up["camera"]
		for lamp: Node in view.get_children():
			if lamp is WorldEnvironment:
				(lamp as WorldEnvironment).environment.ambient_light_energy = 1.7
		root.add_child(view)
		var toon := ToonActor.new()
		toon.footsteps = false
		view.add_child(toon)
		toon.show_style(ToonStyle.from_dict(row[1]))
		toon.rotation_degrees.y = row[4]
		view.msaa_3d = Viewport.MSAA_8X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		toon.ensure_clip(row[2])
		for step in 12:
			await process_frame
			toon.pose_action(row[2], row[3])
		_whiten(toon)
		camera.size = 7.0
		camera.global_position = Vector3(0.0, 2.7, 12.0)
		camera.rotation = Vector3.ZERO
		for step in 4:
			toon.pose_action(row[2], row[3])
			await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [out, row[0]])
		view.queue_free()
	quit()


## The game paints the palms a soft gray. Out in the sun they should be white.
func _whiten(toon: Node) -> void:
	for part: Node in toon.find_children("hands*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		var skin := mesh.get_active_material(0) as ShaderMaterial
		if skin != null:
			var white := skin.duplicate() as ShaderMaterial
			white.set_shader_parameter("albedo_color", Color(2.0, 2.0, 2.06))
			mesh.material_override = white
