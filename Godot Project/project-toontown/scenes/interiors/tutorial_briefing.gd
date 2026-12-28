class_name TutorialBriefing
extends Node

## quest_assign_101, with the wording from the tutorial clip: posters, the
## gag handoff, the laff meter, and the first ToonTask.

const _POSTERS := {
	"suits": preload("res://assets/gui/tutorial/posters/suits.png"),
	"toon_buildings": preload("res://assets/gui/tutorial/posters/toon_buildings.png"),
	"suit_buildings": preload("res://assets/gui/tutorial/posters/suit_buildings.png"),
	"squirt1": preload("res://assets/gui/tutorial/posters/squirt1.png"),
	"squirt2": preload("res://assets/gui/tutorial/posters/squirt2.png"),
}
const _CUPCAKE := preload("res://assets/gui/tutorial/gags/inventory_tart.png")
const _FLOWER := preload("res://assets/gui/tutorial/gags/inventory_squirt_flower.png")
const _BLACK := Color(0.08, 0.08, 0.1)
const _TEAL := Color(0.0, 0.58, 0.64)
const _PINK := Color(0.84, 0.27, 0.45)

const _STAGE := preload("res://scenes/interiors/tutorial_stage.gd")
const _GIFT := preload("res://scenes/interiors/tutorial_gift.gd")
const _POCKETS := preload("res://scenes/interiors/tutorial_pockets.gd")
const _POP := "res://assets/audio/sfx/GUI_balloon_popup.ogg"

var started := false
var finished := false

var _host: Node3D
var _meter: LaffMeter
var _loadout: ToonLoadout
var _poster: MeshInstance3D
var _bubble: PanelContainer
var _label: Label
var _quest: QuestPoster
var _advance := false
var _poster_now := ""
var _poster_drop: Tween
var _shot := Transform3D.IDENTITY
var _watching := false
var _bubble_on := false
# Height above Tom's feet, taken once from the resting head. The talk cycle
# moves def_head, and following that makes the bubble bob.
var _speech_offset := Vector3(0.15, 4.7, 0.0)
var _speech_cached := false


func setup(host: Node3D, meter: LaffMeter, loadout: ToonLoadout) -> void:
	_host = host
	_meter = meter
	_loadout = loadout
	_build_poster()
	_build_bubble()
	_build_quest()
	_cache_speech_anchor()


func start() -> void:
	if started:
		return
	started = true
	_run()


func _run() -> void:
	_host.call("set_cutscene", true)
	_host.call("dismiss_welcome")
	_STAGE.hush(_tom(), true)
	_expression("angry")
	await _pan_to_tom()
	_shot = _camera().global_transform
	# The picture closes in a little while he explains.
	_STAGE.glide(self, _camera(), _shot.origin - _shot.basis.z * 0.9, _shot.origin - _shot.basis.z * 10.0, 14.0)
	await _line("These are Cogs. They're the business bots trying to take over Toontown.", _BLACK, "suits")
	await _line("There are all sorts of Cogs.", _TEAL, "suits")
	await _line("They turn happy Toon buildings...", _TEAL, "toon_buildings")
	_expression("sad")
	await _line("...into ugly Cog buildings!", _TEAL, "suit_buildings")
	_expression("normal")
	await _line("The Cogs are tough, but they can't take a joke!", _TEAL, "squirt1")
	await _line("A good gag will put a stop to them.", _TEAL, "squirt2")
	_show_poster("")
	# The inventory and the gags are seated from the first framing, so go back to it.
	await _STAGE.glide(self, _camera(), _shot.origin, _shot.origin - _shot.basis.z * 10.0, 0.6).finished
	_camera().global_transform = _shot
	await _line("There are lots of gags, but Clara will tell you about them later. Take these two to start...", _BLACK, "")
	_bubble_on = false
	_bubble.visible = false
	await _hand_over_gags()
	await _present_laff()
	_host.call("face_tom", 130.0)
	_expression("surprised")
	await _gesture("pstart", 1.5, false)
	_gesture("rpoint", 1.0, true)
	_look_outside()
	await _line("OH NO! There's a Cog outside my shop!", _TEAL, "")
	_watching = false
	_STAGE.cut(_camera(), _shot.origin, _shot.origin - _shot.basis.z * 10.0)
	await _line("HELP ME, PLEASE! Defeat that Cog!", _TEAL, "")
	await _gesture("pstart", -1.0, false)
	_host.call("face_tom", 180.0)
	_expression("angry")
	_clear_gesture()
	var tasks := _host.call("tasks") as ToonTasks
	if tasks != null:
		tasks.assign(101)
	_show_first_task()
	_quest.visible = true
	_STAGE.pop(_quest)
	ToonGui.play_sfx(self, _POP)
	await _line("Here is your first ToonTask!", _TEAL, "")
	_quest.visible = false
	# He points at the door.
	_host.call("face_tom", 112.0)
	_gesture("rpoint", 1.0, true)
	await _line("Hurry up! Go defeat that Flunky!", _TEAL, "")
	_host.call("face_tom", 180.0)
	_bubble_on = false
	_bubble.visible = false
	_show_poster("")
	_loadout.set_hp(15, 15)
	_loadout.save()
	_host.call("place_player", Vector3(0.776, 0.2, -14.6), 58.0)
	_expression("normal")
	_clear_gesture()
	_STAGE.hush(_tom(), false)
	_STAGE.halt(_camera())
	_host.call("set_cutscene", false)
	finished = true


func _camera() -> Camera3D:
	return _host.get_node_or_null("Camera") as Camera3D


## Through the shop window, following the Flunky as he paces.
func _look_outside() -> void:
	_STAGE.cut(_camera(), Vector3(-10.6, 4.5, -13.9), Vector3(-20.0, 3.2, -14.0), 56.0)
	_watching = true


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("ui_accept"):
		_advance = true
	if not _bubble_on or _host == null or _bubble == null:
		return
	var camera := _host.get_node_or_null("Camera") as Camera3D
	var tom := _host.get_node_or_null("Tutorial Tom") as Node3D
	if camera == null or tom == null or not tom.visible:
		_bubble.visible = false
		return
	var flunky := _host.get_node_or_null("Flunky") as Node3D
	if _watching and flunky != null:
		var ahead := camera.global_position.direction_to(flunky.global_position + Vector3(0.0, 3.0, 0.0))
		camera.look_at(camera.global_position + (-camera.global_basis.z).lerp(ahead, minf(delta * 3.0, 1.0)), Vector3.UP)
	_bubble.visible = true
	_bubble.reset_size()
	var view := _view()
	var screen := Vector2(view.x * 0.58, view.y * 0.28)
	if not _speech_cached:
		_cache_speech_anchor()
	var point := tom.global_position + _speech_offset
	if not camera.is_position_behind(point):
		screen = camera.unproject_position(point) + Vector2(36, -_bubble.size.y - 8)
	if _watching:
		screen = Vector2((view.x - _bubble.size.x) * 0.5, view.y * 0.86 - _bubble.size.y * 0.5)
	var pos := screen
	pos.x = clampf(pos.x, 20.0, maxf(20.0, view.x - _bubble.size.x - 20.0))
	pos.y = clampf(pos.y, 20.0, maxf(20.0, view.y - _bubble.size.y - 20.0))
	_bubble.position = pos


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_advance = true
	elif event.is_action_pressed("ui_accept"):
		_advance = true


func _cache_speech_anchor() -> void:
	var tom := _tom()
	if tom == null:
		return
	var head := tom.find_child("def_head", true, false) as Node3D
	if head == null:
		return
	var lift := head.global_position.y - tom.global_position.y + 0.7
	_speech_offset = Vector3(0.15, lift, 0.0)
	_speech_cached = true


func hide_speech() -> void:
	_bubble_on = false
	if _bubble:
		_bubble.visible = false


func _tom() -> ToonActor:
	if _host == null:
		return null
	return _host.get_node_or_null("Tutorial Tom") as ToonActor


func _expression(mood: String) -> void:
	var tom := _tom()
	if tom:
		tom.set_expression(mood)


func _clear_gesture() -> void:
	var tom := _tom()
	if tom:
		tom.clear_gesture()


func _gesture(suffix: String, rate: float, loop: bool) -> void:
	var tom := _tom()
	if tom == null:
		return
	tom.play_gesture(suffix, rate, loop)
	if loop:
		return
	while is_instance_valid(tom) and not tom.gesture_finished():
		await get_tree().process_frame


func _line(text: String, color: Color, poster: String) -> void:
	_show_poster(poster)
	ToonSpeech.npc(_tom(), text)
	ToonGui.show_speech(_label, text, 26)
	_label.add_theme_color_override("font_color", color)
	_bubble_on = true
	_advance = false
	while not _advance:
		await get_tree().process_frame
	_advance = false


func _hand_over_gags() -> void:
	var gift := _GIFT.new()
	gift.name = "Gift"
	_host.add_child(gift)
	gift.setup(_host, _tom(), _camera())
	var pockets := _POCKETS.new()
	_hud().add_child(pockets)
	pockets.setup(_loadout)
	await gift.walk_up()
	# quest_assign_101 seats each gag on def_joint_right_hold. These are its places.
	var flower := _make_prop("squirting-flower")
	_seat_in_hand(flower, Vector3(0.10, -0.14, 0.20), Vector3(180.0, 287.10, 168.69), 0.70)
	await gift.present(flower, 0.70, 1.25)
	await _line("This is a Squirting Flower. It soaks Cogs from a safe distance!", _BLACK, "")
	hide_speech()
	await gift.squirt()
	await gift.give("applause", _pocket_gag.bind(pockets, _FLOWER, ToonLoadout.SQUIRT))
	# The raised glove is about 0.77 across. The cupcake base is 1.15 at
	# scale 1, so 0.67 makes the bottom fill the palm.
	var cupcake := _make_prop("tart")
	_seat_in_hand(cupcake, Vector3(0.19, 0.02, 0.0), Vector3(0.0, 0.0, 349.38), 0.67)
	await gift.present(cupcake, 0.67, 1.15)
	await _line("And this is a Cupcake. Throw it right at a Cog's face!", _BLACK, "")
	hide_speech()
	await gift.toss()
	await gift.give("bow", _pocket_gag.bind(pockets, _CUPCAKE, ToonLoadout.THROW))
	await _line("Now they're in your inventory, ready for a Cog!", _TEAL, "")
	hide_speech()
	await pockets.slide(false)
	pockets.queue_free()
	gift.queue_free()
	_host.call("set_cutscene", true)
	_STAGE.cut(_camera(), _shot.origin, _shot.origin - _shot.basis.z * 10.0)


## The gag hops out of the toon's hands and into its place on the card.
func _pocket_gag(at: Vector3, pockets: _POCKETS, texture: Texture2D, track: int) -> void:
	await pockets.slide(true)
	var from := _camera().unproject_position(at)
	var icon := _flat_icon(texture, from)
	var settle := create_tween()
	settle.tween_method(_settle_icon.bind(icon, from, pockets.slot_center(track, 0)), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await settle.finished
	icon.queue_free()
	# QuestParser.parseAddInventory plays tick_counter as the gag lands.
	ToonGui.play_sfx(self, "res://assets/audio/sfx/tick_counter.ogg")
	_loadout.set_gag(track, 0, 1, true)
	pockets.land(track, 0)


func _settle_icon(weight: float, icon: TextureRect, from: Vector2, slot: Vector2) -> void:
	if not is_instance_valid(icon):
		return
	var side := _view().y * lerpf(0.2, 0.05, weight)
	icon.size = Vector2(side, side)
	icon.global_position = from.lerp(slot, weight) + Vector2.UP * _view().y * 0.3 * weight * (1.0 - weight) - icon.size * 0.5


func _make_prop(prop_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = prop_name
	var packed := load("res://assets/battle/props/%s.glb" % prop_name) as PackedScene
	if packed:
		var model := packed.instantiate()
		root.add_child(model)
		# setScale in the quest replaces the egg root. The tart bakes that
		# 0.5 into the node, which would leave the cupcake half as big.
		if model is Node3D:
			(model as Node3D).scale = Vector3.ONE
		_two_sided(model)
	_host.add_child(root)
	return root


func _two_sided(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null:
			_unlock_surfaces(mesh)
	for child in node.get_children():
		_two_sided(child)


func _unlock_surfaces(mesh: MeshInstance3D) -> void:
	for surface in mesh.mesh.get_surface_count():
		var material := mesh.get_active_material(surface)
		if material is StandardMaterial3D:
			var copy := (material as StandardMaterial3D).duplicate() as StandardMaterial3D
			copy.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh.set_surface_override_material(surface, copy)


func _seat_in_hand(prop: Node3D, pos: Vector3, hpr: Vector3, amount: float) -> void:
	var tom := _tom()
	var hand := tom.find_child("def_joint_right_hold", true, false) as Node3D if tom else null
	if hand == null:
		prop.global_position = _hand_point(tom)
		prop.scale = Vector3.ONE * amount
		return
	# The hold joint is still in the Z-up part, so the quest script's Panda
	# position and HPR drop in as local coordinates.
	prop.reparent(hand)
	prop.position = pos
	prop.basis = _panda_hpr(hpr.x, hpr.y, hpr.z)
	prop.scale = Vector3.ONE * amount


## Panda setHpr in Z-up: heading about Z, pitch about X, roll about Y.
func _panda_hpr(heading: float, pitch: float, roll: float) -> Basis:
	var turn := Quaternion(Vector3(0, 0, 1), deg_to_rad(heading))
	var tilt := Quaternion(Vector3(1, 0, 0), deg_to_rad(pitch))
	var twist := Quaternion(Vector3(0, 1, 0), deg_to_rad(roll))
	return Basis(twist * tilt * turn)


func _hand_point(tom: ToonActor) -> Vector3:
	if tom == null:
		return Vector3(1.0, 2.8, -21.6)
	var hand := tom.find_child("def_joint_right_hold", true, false) as Node3D
	if hand:
		return hand.global_position
	return tom.global_position + Vector3(0.45, 2.7, 0.35)


func _flat_icon(texture: Texture2D, at: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.size = Vector2(70, 70)
	icon.global_position = at - icon.size * 0.5
	icon.z_index = 40
	_hud().add_child(icon)
	return icon


func _present_laff() -> void:
	var view := _view()
	var big := view.y * 0.46
	var shown := Vector2(view.x * 0.3, view.y * 0.4)
	_meter.set_hp(15, 15, true)
	# Docking puts the gold medal on and finds the spot the player gave the meter.
	_meter.dock(view)
	var dock := _meter.position + _meter.size * 0.5
	var small := _meter.size.y
	_meter.visible = true
	_meter.place(shown, big)
	_meter.pulse(true)
	await _gesture("rstart", 1.0, false)
	_gesture("rhand", 1.0, true)
	await _line("Oh! You also need a Laff meter!", _BLACK, "")
	await _line("When you run out of Laff, you'll turn sad!", _TEAL, "")
	_expression("sad")
	_meter.pulse(false)
	for current in range(14, -1, -1):
		_meter.set_hp(current, 15, true)
		await get_tree().create_timer(0.07).timeout
	await _line("A happy Toon is a healthy Toon, you know.", _PINK, "")
	_expression("normal")
	_meter.set_hp(15, 15)
	await _gesture("rstart", -2.0, false)
	_clear_gesture()
	var tween := create_tween()
	tween.tween_method(_slide_meter.bind(shown, dock, big, small), 0.0, 1.0, 0.55)
	await tween.finished
	_meter.dock(_view())


func _slide_meter(weight: float, shown: Vector2, dock: Vector2, big: float, small: float) -> void:
	_meter.place(shown.lerp(dock, weight), lerpf(big, small, weight))


func _pan_to_tom() -> void:
	var camera := _host.get_node_or_null("Camera") as Camera3D
	var finish := _cutscene_pose()
	if camera == null or finish == Transform3D.IDENTITY:
		return
	# The follow camera is already behind the player. Ease into the shot
	# instead of cutting. The horizon stays level, and the sine ease has no
	# snap at either end, which is what makes a fast pan feel sick.
	var start := camera.global_transform
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_blend_level.bind(camera, start, finish), 0.0, 1.0, 1.35)
	await tween.finished
	camera.global_transform = finish


func _blend_level(weight: float, camera: Camera3D, start: Transform3D, finish: Transform3D) -> void:
	if camera == null:
		return
	var pos := start.origin.lerp(finish.origin, weight)
	var from := (-start.basis.z).normalized()
	var to := (-finish.basis.z).normalized()
	var fwd := from.slerp(to, weight)
	if fwd.length_squared() < 0.001:
		fwd = to
	var back := -fwd.normalized()
	var side := Vector3.UP.cross(back)
	if side.length_squared() < 0.001:
		return
	side = side.normalized()
	var up := back.cross(side).normalized()
	camera.global_transform = Transform3D(Basis(side, up, back), pos)


func _cutscene_pose() -> Transform3D:
	var camera := _host.get_node_or_null("Camera") as Camera3D
	var tom := _tom()
	if camera == null or tom == null:
		return Transform3D.IDENTITY
	# quest_assign_101 parents the camera to the NPC root, then
	# POS -2.2 5.2 3.3, HPR 215 5 0. Avatar scale lives on the geom, so
	# this offset is not shrunk by Tom's body scale. Panda looks along +Y.
	var panda := _quest_camera_hpr(215.0, 5.0, 0.0)
	var axes := Basis(panda.x, panda.z, -panda.y)
	var local := Vector3(-2.2, 5.2, 3.3)
	var facing := tom.global_basis.orthonormalized()
	var world_basis := (facing * axes).orthonormalized()
	var pos := tom.global_position + facing * local
	# The left edge already cuts the door where it should. Step back along
	# the view so Tom and the rest of the shop sit a little further out.
	var look := (-world_basis.z).normalized()
	pos -= look * 2.0
	var forward := _door_in_frame(camera, pos, look)
	var back := -forward
	var side := Vector3.UP.cross(back)
	if side.length_squared() < 0.001:
		return Transform3D(world_basis, pos)
	side = side.normalized()
	var up := back.cross(side).normalized()
	return Transform3D(Basis(side, up, back), pos)


## Yaw the quest camera left until a little more than half the shop door
## sits inside the left edge of the frame. Position and pitch stay put.
func _door_in_frame(camera: Camera3D, pos: Vector3, forward: Vector3) -> Vector3:
	var door := _interior_door()
	if door == null:
		return forward.normalized()
	var box := _merged_aabb(door)
	if box.size.length_squared() < 0.01:
		return forward.normalized()
	var flat := Vector3(forward.x, 0.0, forward.z)
	var flat_len := flat.length()
	if flat_len < 0.0001:
		return forward.normalized()
	flat /= flat_len
	var right := Vector3(-flat.z, 0.0, flat.x)
	var height := pos.y
	var corners: Array[Vector3] = [
		Vector3(box.position.x, height, box.position.z),
		Vector3(box.position.x, height, box.end.z),
		Vector3(box.end.x, height, box.position.z),
		Vector3(box.end.x, height, box.end.z),
	]
	var left: Vector3 = corners[0]
	var right_edge: Vector3 = corners[0]
	var left_angle := 0.0
	var right_angle := 0.0
	var seen := false
	for corner in corners:
		var offset := corner - pos
		offset.y = 0.0
		if offset.length_squared() < 0.0001:
			continue
		offset = offset.normalized()
		var angle := atan2(offset.dot(right), offset.dot(flat))
		if not seen or angle < left_angle:
			left_angle = angle
			left = corner
		if not seen or angle > right_angle:
			right_angle = angle
			right_edge = corner
		seen = true
	if not seen:
		return forward.normalized()
	# 0.56 of the width, measured from the in-frame edge toward the left edge.
	var clip := right_edge.lerp(left, 0.56)
	var to_clip := clip - pos
	to_clip.y = 0.0
	if to_clip.length_squared() < 0.0001:
		return forward.normalized()
	to_clip = to_clip.normalized()
	var half := deg_to_rad(camera.fov * 0.5)
	if camera.keep_aspect != Camera3D.KEEP_WIDTH:
		var view := camera.get_viewport().get_visible_rect().size
		half = atan(tan(half) * view.x / maxf(view.y, 1.0))
	var clip_right := Vector3(-to_clip.z, 0.0, to_clip.x)
	var aimed := (to_clip * cos(half) + clip_right * sin(half)).normalized()
	var pitch := atan2(forward.y, flat_len)
	return aimed * cos(pitch) + Vector3.UP * sin(pitch)


func _interior_door() -> Node3D:
	var geometry := _host.get_node_or_null("Geometry")
	if geometry == null:
		return null
	return geometry.find_child("door_double_round_ur", true, false) as Node3D


func _merged_aabb(root: Node3D) -> AABB:
	var box := AABB()
	var started := false
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is MeshInstance3D:
			var mesh := node as MeshInstance3D
			if mesh.mesh != null:
				var local := mesh.get_aabb()
				for corner in 8:
					var point: Vector3 = mesh.global_transform * local.get_endpoint(corner)
					if not started:
						box = AABB(point, Vector3.ZERO)
						started = true
					else:
						box = box.expand(point)
		for child in node.get_children():
			pending.append(child as Node)
	return box


## Panda setHpr for this shot: pitch, then heading. The prop helper applies
## heading first, which swings this camera off the poster.
func _quest_camera_hpr(heading: float, pitch: float, roll: float) -> Basis:
	var turn := Quaternion(Vector3(0, 0, 1), deg_to_rad(heading))
	var tilt := Quaternion(Vector3(1, 0, 0), deg_to_rad(pitch))
	var twist := Quaternion(Vector3(0, 1, 0), deg_to_rad(roll))
	return Basis(turn * tilt * twist)


func _show_poster(which: String) -> void:
	if which == _poster_now:
		return
	_poster_now = which
	if _poster_drop != null:
		_poster_drop.kill()
	if which == "" or not _POSTERS.has(which):
		_poster.visible = false
		return
	var camera := _host.get_node_or_null("Camera") as Camera3D
	if camera:
		# Cards sit on the camera at POS -1.05 7 0. The suits card grows to
		# 1.875 before the first line, which is the size of this quad.
		_poster.reparent(camera)
		_poster.position = Vector3(-1.05, 0.0, -7.0)
		_poster.basis = Basis.IDENTITY
		_poster.scale = Vector3.ONE
	var material := _poster.material_override as StandardMaterial3D
	material.albedo_texture = _POSTERS[which]
	_poster.visible = true
	# Each one drops in from above, like a chart pulled down off its roller.
	_poster.position.y = 5.0
	_poster_drop = create_tween()
	_poster_drop.tween_property(_poster, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ToonGui.play_sfx(self, _POP)


func _build_poster() -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(4.2, 3.25)
	_poster = MeshInstance3D.new()
	_poster.name = "TutorialPoster"
	_poster.mesh = mesh
	_poster.position = Vector3(-1.15, 3.35, -24.85)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_poster.material_override = material
	_poster.visible = false
	_host.add_child(_poster)


func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	_bubble.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_bubble.z_index = 60
	_bubble.visible = false
	_bubble.gui_input.connect(_click_bubble)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.98)
	box.border_color = Color(0.1, 0.1, 0.12)
	box.set_border_width_all(3)
	box.set_corner_radius_all(18)
	box.content_margin_left = 16
	box.content_margin_right = 28
	box.content_margin_top = 10
	box.content_margin_bottom = 12
	_bubble.add_theme_stylebox_override("panel", box)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(_label, _BLACK, 26, Color(0, 0, 0, 0), 0)
	_bubble.add_child(_label)
	_hud().add_child(_bubble)
	ToonGui.attach_next_arrow(_bubble)


func _click_bubble(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_advance = true
		_bubble.accept_event()


func _build_quest() -> void:
	_quest = QuestPoster.new()
	_quest.name = "FirstTask"
	_quest.visible = false
	_quest.gui_input.connect(_click_bubble)
	_hud().add_child(_quest)


## showQuestsOnscreenTutorial drops the task page to z -0.2. The first poster
## sits at (-0.45, 0.25), so its center lands at (-0.45, 0.05).
func _show_first_task() -> void:
	var view := _view()
	var unit := view.y * 0.5
	var card := Vector2(0.8, 0.58) * 1.5 * unit
	var center := Vector2(maxf(view.x * 0.5 - 0.72 * unit, card.x * 0.55), view.y * 0.5)
	_quest.position = center - card * 0.5
	var task: Dictionary = (ToonTasks.CATALOG[101] as Dictionary).duplicate()
	task["progress"] = 0
	task["ready"] = false
	_quest.layout(card)
	_quest.show_task(task)


func _hud() -> CanvasLayer:
	return _host.call("hud") as CanvasLayer


func _view() -> Vector2:
	return _host.get_viewport().get_visible_rect().size
