extends RefCounted

## The cheesy effect one Toon has on. ToonActor makes this the first time the Toon gets one, so
## everybody else pays nothing for it. Sizes go on the nodes the clips and the head turning
## leave alone, colors go through a uniform of their own, and hidden parts are hidden by
## distance, because blinking, hats, battles and the first person view already own the rest.

const _CHEESY := preload("res://scenes/toons/cheesy.gd")
const _BODY := preload("res://scenes/toons/toon_body.gdshader")
const _FACE := preload("res://scenes/toons/toon_face.gdshader")
const _BODY_GHOST := preload("res://scenes/toons/toon_body_ghost.gdshader")
const _FACE_GHOST := preload("res://scenes/toons/toon_face_ghost.gdshader")
const _BODY_VIRTUAL := preload("res://scenes/toons/toon_body_virtual.gdshader")
const _FACE_VIRTUAL := preload("res://scenes/toons/toon_face_virtual.gdshader")
const _HEADS: Dictionary[int, String] = {
	_CHEESY.PUMPKIN: "res://assets/estate/furniture/pumpkin_%s.glb",
	_CHEESY.SNOWMAN: "res://assets/toons/effects/snowman_%s.glb",
}
## How far these go over the top of a plain head, for a short one and a tall one.
const _TOPS: Dictionary[int, Vector2] = {
	_CHEESY.BIG_HEAD: Vector2(1.9, 1.9),
	_CHEESY.PUMPKIN: Vector2(0.3, 1.3),
	_CHEESY.SNOWMAN: Vector2(0.5, 0.7),
}
const _DUST := "res://assets/effects/dust_cloud.glb"
const _POOF := "res://assets/effects/fireworks/firework_distance_02.ogg"
const _BLEND := 0.5
const _SEE_THROUGH := 0.6
## See toon_body_virtual.gdshader.
const _LIGHT := 0.45
## Nobody is ever this far from a Toon, so a part that starts there is never drawn.
const _FAR := 1000000.0
const _WHITE := Color(1.0, 1.0, 1.0, 1.0)
const _BLUE := Color(0.25, 0.25, 1.0, 1.0)
const _SKIN := Color(76 / 255.0, 240 / 255.0, 84 / 255.0, 1.0)
const _MUZZLE := Color(4 / 255.0, 205 / 255.0, 90 / 255.0, 1.0)
const _GLOVES := Color(14 / 255.0, 173 / 255.0, 40 / 255.0, 1.0)
const _LEAN := 10.0

## Heads, dust and the poof, shared by every Toon once they have been read.
static var _art: Dictionary[String, Resource] = {}
static var _dust_paint: Array[StandardMaterial3D] = []

## The effect asked for. What shows gets there a moment later.
var id := 0
var _actor: ToonActor
## What is on the body right now, and how much of it, from 0 to 1.
var _worn := 0
var _amount := 0.0
var _tween: Tween
var _lean_tween: Tween
var _lean := 0.0
var _lean_to := 0.0
## The see-through paints of the blend under way, and whether Big White's paint is on already.
## Going over the whole Toon takes a while, and only this changes from one frame to the next.
## Whatever gives the Toon new parts or paint empties them, so the next frame looks again.
var _fading: Array[ShaderMaterial] = []
var _whitened := false


func _init(actor: ToonActor) -> void:
	_actor = actor


## Toon.applyCheesyEffect. Half a second from normal or back to it. From one effect to
## another, half of that undoes the old one first.
func change(next: int, animate: bool) -> void:
	if next == id:
		return
	_finish()
	var before := id
	id = next
	if _CHEESY.flat(next):
		_lean = 0.0
		_lean_to = 0.0
	if not animate or not _actor.is_inside_tree():
		_wear(before, 0.0)
		_wear(next, 1.0)
		return
	var part := _BLEND if before == 0 or next == 0 else _BLEND * 0.5
	_tween = _actor.create_tween()
	if before != 0:
		_blend(before, 1.0, 0.0, part)
	if next != 0:
		_blend(next, 0.0, 1.0, part)


func _finish() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
		if _worn != id:
			_wear(_worn, 0.0)
		_wear(id, 1.0)
	_tween = null


func _blend(effect: int, from: float, to: float, seconds: float) -> void:
	if _CHEESY.dusty(effect):
		if _HEADS.has(effect):
			_bring(_head_path(effect))
		_tween.tween_callback(_puff.bind(effect != _CHEESY.SNOWMAN))
		_tween.tween_interval(_BLEND)
		_tween.tween_callback(_wear.bind(effect, to))
	elif effect == _CHEESY.NO_COLOR or effect == _CHEESY.VIRTUAL:
		_tween.tween_callback(_wear.bind(effect, to))
	else:
		_tween.tween_method(func(at: float) -> void:
			var along := lerpf(from, to, at)
			_wear(effect, along * along * (3.0 - 2.0 * along))
		, 0.0, 1.0, seconds)


## Puts back what a new body, a new hat or the end of a stun took off. A battle can also leave
## the head and the colors of an effect that has worn off since, so those start from plain.
func again() -> void:
	_forget_paint()
	for head in _actor.head_roots():
		head.scale = Vector3.ONE
	for mesh in _actor.painted_meshes():
		_tint(mesh, _WHITE, false)
	if _worn != 0:
		_wear(_worn, _amount)


func height() -> float:
	return lerpf(1.0, _CHEESY.height(_worn), _amount)


## How far the neck is above where a plain Toon of this size has it.
func neck_rise() -> float:
	return (_CHEESY.legs_scale(_worn) - 1.0) * _amount * _actor.leg_height() if _worn in [_CHEESY.BIG_LEGS, _CHEESY.SMALL_LEGS] else 0.0


## The same for the top of the head, so a name is not inside it.
func top_rise() -> float:
	if not _TOPS.has(_worn):
		return neck_rise()
	var tops: Vector2 = _TOPS[_worn]
	return (tops.y if _actor.long_headed() else tops.x) * _amount * _actor.global_basis.get_scale().y


## How much more room there is between the head's joint and the top of the head. Speech is
## put over the joint, which has already gone up with the legs.
func over_head() -> float:
	return (top_rise() if _TOPS.has(_worn) else 0.0) + (height() - 1.0) * _actor.global_basis.get_scale().y


## Every new material asks this, so a blink or a new hat does not flash the everyday look.
func fit(paint: ShaderMaterial, face: bool) -> void:
	_forget_paint()
	if _worn == 0 or _amount <= 0.0:
		return
	match _worn:
		_CHEESY.NO_COLOR, _CHEESY.BIG_WHITE:
			paint.set_shader_parameter("effect_tint", _WHITE)
		_CHEESY.VIRTUAL:
			paint.set_shader_parameter("effect_tint", _BLUE)
			_shade(paint, _FACE_VIRTUAL if face else _BODY_VIRTUAL, _LIGHT)
		_CHEESY.TRANSPARENT:
			_shade(paint, _FACE_GHOST if face else _BODY_GHOST, see_through())
		_CHEESY.INVISIBLE:
			if face and _amount < 1.0:
				_shade(paint, _FACE_GHOST, 1.0 - _amount)


## The alpha a see-through Toon rests at. A stun fades down from here.
func see_through() -> float:
	return lerpf(1.0, _SEE_THROUGH, _amount) if _worn == _CHEESY.TRANSPARENT else 1.0


func _shade(paint: ShaderMaterial, shader: Shader, alpha: float) -> void:
	# ~ghost comes first. The effect waits until it is off.
	if _actor.ghosting_locally():
		return
	if paint.shader != shader:
		paint.shader = shader
	paint.set_shader_parameter("ghost_alpha", alpha)


func _wear(effect: int, amount: float) -> void:
	if not is_instance_valid(_actor) or effect == 0:
		_worn = 0
		_amount = 0.0
		return
	var grew := not is_equal_approx(height(), lerpf(1.0, _CHEESY.height(effect), amount))
	_worn = effect
	_amount = amount
	match effect:
		_CHEESY.BIG_HEAD, _CHEESY.SMALL_HEAD:
			for head in _actor.head_roots():
				head.scale = Vector3.ONE * lerpf(1.0, _CHEESY.head_scale(effect), amount)
		_CHEESY.BIG_LEGS, _CHEESY.SMALL_LEGS:
			_scale_legs(lerpf(1.0, _CHEESY.legs_scale(effect), amount))
		_CHEESY.PUMPKIN, _CHEESY.SNOWMAN:
			_swap_heads(effect, amount > 0.0)
		_CHEESY.TRANSPARENT, _CHEESY.INVISIBLE:
			var alpha := see_through() if effect == _CHEESY.TRANSPARENT else 1.0 - amount
			if _fading.is_empty() or amount <= 0.0 or amount >= 1.0 or alpha >= 1.0 or _actor.ghosting_locally():
				_paint_parts(effect, amount)
			else:
				for paint in _fading:
					paint.set_shader_parameter("ghost_alpha", alpha)
		_CHEESY.NO_COLOR, _CHEESY.GREEN, _CHEESY.VIRTUAL:
			_paint_parts(effect, amount)
		_CHEESY.BIG_WHITE:
			if amount <= 0.0 or not _whitened:
				_paint_parts(effect, amount)
				_whitened = amount > 0.0
			_scale_bodies()
		_:
			_scale_bodies()
	if amount <= 0.0:
		_worn = 0
	if grew:
		_actor.effect_grew.emit()


func _scale_bodies() -> void:
	var turned := body_basis()
	for body in _actor.lod_bodies():
		body.basis = turned


func body_basis() -> Basis:
	var size := Vector3.ONE.lerp(_CHEESY.body_scale(_worn), _amount)
	return Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(_lean) * _amount) * Basis.from_scale(size)


## __doLegsScale. The torso shrinks by as much as the legs grow, so only the legs change.
func _scale_legs(factor: float) -> void:
	for body in _actor.lod_bodies():
		var hips := body.find_child("joint_hips", true, false)
		if hips == null:
			continue
		(body.get_child(0) as Node3D).scale = Vector3.ONE * factor
		for child in hips.get_children():
			if child is Node3D and child.find_child("def_head", true, false) != null:
				(child as Node3D).scale = Vector3.ONE / factor


func _forget_paint() -> void:
	_fading.clear()
	_whitened = false


func _paint_parts(effect: int, amount: float) -> void:
	_forget_paint()
	for mesh in _actor.painted_meshes():
		if (effect == _CHEESY.TRANSPARENT or effect == _CHEESY.VIRTUAL) and _is_worn_item(mesh) and _on_head(mesh):
			# See-through things are drawn in order, and glasses go over the eyes.
			mesh.sorting_offset = 0.6
		match effect:
			_CHEESY.NO_COLOR, _CHEESY.BIG_WHITE:
				_tint(mesh, _WHITE, amount > 0.0)
			_CHEESY.GREEN:
				_green(mesh, amount > 0.0)
			_CHEESY.VIRTUAL:
				_tint(mesh, _BLUE, amount > 0.0)
				_fade(mesh, 1.0, amount > 0.0)
			_CHEESY.TRANSPARENT:
				_fade(mesh, see_through(), false)
				if String(mesh.name).ends_with("-cap"):
					_hide(mesh, amount > 0.0)
			_CHEESY.INVISIBLE:
				if _is_skin(mesh):
					_fade(mesh, 1.0 if amount >= 1.0 else 1.0 - amount, false)
					_hide(mesh, amount >= 1.0)


## The arms, neck, legs, feet and the whole head. Clothes, gloves and accessories stay.
func _is_skin(mesh: MeshInstance3D) -> bool:
	if String(mesh.name) in ["arms", "neck", "legs", "feet"]:
		return true
	return _on_head(mesh) and not _is_worn_item(mesh)


func _on_head(mesh: MeshInstance3D) -> bool:
	return _actor.head_roots().any(func(head: Node3D) -> bool: return head.is_ancestor_of(mesh))


func _is_worn_item(mesh: Node) -> bool:
	while mesh != null and mesh != _actor:
		if String(mesh.name).begins_with("catalog_"):
			return true
		mesh = mesh.get_parent()
	return false


## __doGreenToon. A dog's ears are black, and black times green is still black.
func _green(mesh: MeshInstance3D, on: bool) -> void:
	if _is_worn_item(mesh):
		return
	var part := _actor.part_of(mesh)
	if part == "hands":
		_tint(mesh, _GLOVES, on)
	elif part in ["arms", "neck", "legs", "feet"] or part.begins_with("head"):
		_tint(mesh, _SKIN, on)
	elif part.begins_with("ears"):
		if _actor.species() != "d":
			_tint(mesh, _SKIN, on)
	elif part.begins_with("muzzle"):
		_tint(mesh, _MUZZLE, on)
	elif part.begins_with("wool") or part.begins_with("curl"):
		_tint(mesh, _SKIN.lerp(_WHITE, 0.72), on)


func _paints(mesh: MeshInstance3D) -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	if mesh.material_override is ShaderMaterial:
		found.append(mesh.material_override as ShaderMaterial)
	for index in mesh.get_surface_override_material_count():
		var paint := mesh.get_surface_override_material(index) as ShaderMaterial
		if paint != null and not found.has(paint):
			found.append(paint)
	return found


func _tint(mesh: MeshInstance3D, color: Color, on: bool) -> void:
	for paint in _paints(mesh):
		paint.set_shader_parameter("effect_tint", color if on else Color(1.0, 1.0, 1.0, 0.0))


## Solid when alpha is 1, unless the Toon is made of light.
func _fade(mesh: MeshInstance3D, alpha: float, light: bool) -> void:
	for paint in _paints(mesh):
		if paint.shader == null:
			continue
		var path := paint.shader.resource_path
		var face := path.contains("toon_face")
		if not face and not path.contains("toon_body"):
			continue
		if light:
			_shade(paint, _FACE_VIRTUAL if face else _BODY_VIRTUAL, _LIGHT)
		elif alpha < 1.0:
			_shade(paint, _FACE_GHOST if face else _BODY_GHOST, alpha)
			_fading.append(paint)
		else:
			_shade(paint, _FACE if face else _BODY, 1.0)


func _hide(mesh: GeometryInstance3D, on: bool) -> void:
	mesh.visibility_range_begin = _FAR if on else 0.0


func _head_path(effect: int) -> String:
	return _HEADS[effect] % ("tall" if _actor.long_headed() else "short")


## __doPumpkinHeadSwitch. The hat and the glasses go away along with the head.
func _swap_heads(effect: int, on: bool) -> void:
	var model: PackedScene = null
	if on:
		var path := _head_path(effect)
		if not _art.has(path):
			_swap_when_read(path)
			return
		model = _art[path] as PackedScene
	for head in _actor.head_roots():
		var worn := head.get_node_or_null("effect_head")
		if worn != null and (not on or int(worn.get_meta("effect", 0)) != effect):
			worn.free()
			worn = null
		if on and worn == null and model != null:
			worn = _make_head(model, effect)
			_seen_like_head(worn, head)
			head.add_child(worn)
		for node in head.find_children("*", "MeshInstance3D", true, false):
			if worn == null or not worn.is_ancestor_of(node):
				_hide(node as MeshInstance3D, on and worn != null)


func _swap_when_read(path: String) -> void:
	if await _bring(path) != null and _HEADS.has(_worn) and _head_path(_worn) == path:
		again()


func _make_head(model: PackedScene, effect: int) -> Node3D:
	var prop := model.instantiate() as Node3D
	var pumpkin := prop.find_child("pumpkin", true, false)
	if pumpkin != null:
		# The pumpkin is also a thing for the yard. This is only the part under what stands it
		# up out there, so it is as Z-up as the Toon, and its shadow stays behind.
		var part := pumpkin.get_parent()
		part.get_parent().remove_child(part)
		part.owner = null
		prop.free()
		prop = part as Node3D
	prop.name = "effect_head"
	prop.set_meta("effect", effect)
	prop.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), PI).scaled(Vector3.ONE * (0.5 if effect == _CHEESY.PUMPKIN else 1.0)), Vector3(0.0, 0.0, -0.5))
	_actor.paint_like_toon(prop)
	return prop


## In the view through the Toon's own eyes their head is not drawn, and as a ghost it is
## drawn apart. A head that comes in then has to start out the same way.
func _seen_like_head(worn: Node3D, head: Node3D) -> void:
	if _actor.ghosting_locally():
		_actor.ghost_too(worn)
		return
	var own := head.find_children("*", "MeshInstance3D", true, false)
	if own.is_empty():
		return
	for mesh in worn.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).layers = (own[0] as MeshInstance3D).layers


## Reads something on another thread, once. The Toon wears it when it is here.
func _bring(path: String) -> Resource:
	if _art.has(path):
		return _art[path]
	if not ResourceLoader.exists(path) or ResourceLoader.load_threaded_request(path) != OK:
		return null
	while not _art.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await Engine.get_main_loop().process_frame
	if not _art.has(path):
		_art[path] = ResourceLoader.load_threaded_get(path)
	return _art[path]


## DustCloud. It belongs to the place and not to the Toon, so it is never small or flat.
func _puff(loud: bool) -> void:
	if loud:
		_poof()
	var packed := await _bring(_DUST) as PackedScene
	if packed == null or not is_instance_valid(_actor) or not _actor.is_visible_in_tree():
		return
	var cloud := packed.instantiate() as Node3D
	var frames := cloud.find_child("frames", true, false)
	if frames == null:
		cloud.free()
		return
	var count := frames.get_child_count()
	for index in count:
		var card := frames.get_child(index) as MeshInstance3D
		card.visible = index == 0
		if _dust_paint.size() <= index:
			var own := card.get_active_material(0) as StandardMaterial3D
			var paint := own.duplicate() as StandardMaterial3D if own != null else StandardMaterial3D.new()
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			paint.cull_mode = BaseMaterial3D.CULL_DISABLED
			_dust_paint.append(paint)
		card.material_override = _dust_paint[index]
	cloud.top_level = true
	_actor.get_parent().add_child(cloud)
	cloud.scale = Vector3.ONE * 0.4
	var roll := cloud.create_tween()
	roll.tween_method(func(at: float) -> void:
		for index in count:
			(frames.get_child(index) as Node3D).visible = index == int(at)
		if is_instance_valid(_actor):
			cloud.global_position = _actor.global_position + Vector3.UP * 3.0
		var camera := cloud.get_viewport().get_camera_3d()
		if camera == null:
			return
		var seen := camera.global_position
		seen.y = cloud.global_position.y
		if seen.distance_squared_to(cloud.global_position) > 0.04:
			# A little nearer than the head, as the original drew it over everything.
			cloud.look_at(seen, Vector3.UP)
			cloud.scale = Vector3.ONE * 0.4
	, 0.0, float(count) - 0.001, count / 24.0)
	roll.tween_callback(cloud.queue_free)


func _poof() -> void:
	var sound := await _bring(_POOF) as AudioStream
	if sound == null or not is_instance_valid(_actor) or not _actor.is_inside_tree():
		return
	var player := ToonAudio.effect_3d()
	player.stream = sound
	player.unit_size = 20.0
	player.finished.connect(player.queue_free)
	_actor.add_child(player)
	player.play()


## LocalAvatar.handlePlayerAnim. A flat Toon turns a little to the camera as it turns, so there
## is something to see. turn is above 0 to the left.
func lean(turn: float, speed: float) -> void:
	if not _CHEESY.flat(id):
		return
	var wanted := _lean_to
	if turn > 0.0:
		wanted = -_LEAN
	elif turn < 0.0:
		wanted = _LEAN
	elif speed != 0.0:
		wanted = 0.0
	if wanted == _lean_to:
		return
	_lean_to = wanted
	if _lean_tween != null:
		_lean_tween.kill()
	_lean_tween = _actor.create_tween()
	_lean_tween.tween_method(func(at: float) -> void:
		_lean = at
		if _CHEESY.flat(_worn):
			_scale_bodies()
	, _lean, wanted, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
