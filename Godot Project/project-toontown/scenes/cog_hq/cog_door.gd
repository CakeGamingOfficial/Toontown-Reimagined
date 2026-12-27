extends RefCounted

## The handshake door, wherever a Cog HQ building uses one, moving the way
## DistributedDoorEntity does. The bars slide apart, then the top half goes up and the
## bottom half down, then the two sides part. They all go into the pocket in the wall,
## and nothing is left standing in the way.

const _UNLOCK := preload("res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg")
const _ARMS := preload("res://assets/cog_hq/audio/CHQ_FACT_arms_retracting.ogg")
const _SLIDE := preload("res://assets/cog_hq/audio/CHQ_FACT_door_open_sliding.ogg")
const _FINAL := preload("res://assets/cog_hq/audio/CHQ_FACT_door_open_final.ogg")
const _SLOTS: PackedStringArray = ["One", "Two", "Three"]
## How far a bar and a door part slide, and how many seconds each takes.
const _BAR_REACH := 7.5
const _BAR_TIME := 3.2
const _PART_REACH := 8.0
## The doorway in the door's own units: the left and right edges, and the bottom and top.
const _GAP := Vector4(-7.3, 7.3, -0.1, 14.6)
const _HIDE := "shader_type spatial;
render_mode cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough = 1.0;
uniform float cutoff = 0.0;
uniform mat4 door;
uniform vec4 gap;
varying vec3 at;
void vertex() {
	at = (door * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (at.x < gap.x || at.x > gap.y || at.z < gap.z || at.z > gap.w) {
		discard;
	}
	vec4 color = texture(paint, UV) * tint;
	if (color.a < cutoff) {
		discard;
	}
	ALBEDO = color.rgb;
	ROUGHNESS = rough;
	SPECULAR = 0.0;
}"
const _PART_TIME := 2.0


## Leaves only the bars for the locks that are shut. The model comes with every bar,
## both shut and drawn back.
static func dress(model: Node3D, shut: Array[int]) -> void:
	for slot: int in _SLOTS.size():
		for part: Node3D in _bars(model, slot):
			if not shut.has(slot):
				part.get_parent().remove_child(part)
				part.free()
			elif not String(part.name).ends_with("Closed"):
				part.visible = false


## A Mint or an Office hallway has a doorway but no pocket in its wall. The parts there
## show only inside the doorway, so they still look as if they slide into the wall.
static func hide_past_frame(model: Node3D) -> void:
	var cut := Shader.new()
	cut.code = _HIDE
	var parts: Array[Node3D] = []
	for slot: int in _SLOTS.size():
		parts.append_array(_bars(model, slot))
	for label: String in ["doortop", "doorbottom", "doorLeft", "doorRight"]:
		parts.append(named(model, label))
	for part: Node3D in parts:
		var meshes: Array[Node] = part.find_children("*", "MeshInstance3D", true, false)
		if part is MeshInstance3D:
			meshes.append(part)
		for node: Node in meshes:
			var mesh := node as MeshInstance3D
			for surface: int in mesh.mesh.get_surface_count():
				var plain := mesh.get_active_material(surface) as BaseMaterial3D
				if plain == null:
					continue
				var paint := ShaderMaterial.new()
				paint.shader = cut
				paint.set_shader_parameter("paint", plain.albedo_texture)
				paint.set_shader_parameter("tint", plain.albedo_color)
				paint.set_shader_parameter("rough", plain.roughness)
				paint.set_shader_parameter("cutoff", plain.alpha_scissor_threshold if plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else 0.0)
				paint.set_shader_parameter("door", model.global_transform.affine_inverse())
				paint.set_shader_parameter("gap", _GAP)
				mesh.set_surface_override_material(surface, paint)


## One lock lets go: its bar comes apart and slides into the wall on both sides.
static func unlock(model: Node3D, slot: int) -> void:
	if slot < 0 or slot >= _SLOTS.size():
		return
	var bars := _bars(model, slot)
	if bars.size() < 3 or bars[0].has_meta("going"):
		return
	bars[0].set_meta("going", true)
	model.set_meta("bars_clear", Time.get_ticks_msec() + int((0.4 + _BAR_TIME) * 1000.0))
	_sound(model, _UNLOCK)
	_sound(model, _ARMS)
	var steps := model.create_tween()
	steps.tween_interval(0.4)
	steps.tween_callback(bars[0].set_visible.bind(false))
	steps.tween_callback(bars[1].set_visible.bind(true))
	steps.tween_callback(bars[2].set_visible.bind(true))
	steps.tween_interval(0.01)
	_slide(steps, {bars[1]: Vector3(-_BAR_REACH, 0.0, 0.0), bars[2]: Vector3(_BAR_REACH, 0.0, 0.0)}, _BAR_TIME)


## Quiet is for a door that was already open when this toon came in.
static func open(model: Node3D, quiet: bool, done: Callable = Callable()) -> void:
	if quiet:
		_clear(model, done)
		return
	for slot: int in _SLOTS.size():
		unlock(model, slot)
	var waiting := float(int(model.get_meta("bars_clear", 0)) - Time.get_ticks_msec()) / 1000.0
	var steps := model.create_tween()
	steps.tween_interval(maxf(waiting, 0.0) + 0.5)
	_part(steps, model, {named(model, "doortop"): Vector3(0.0, 0.0, _PART_REACH), named(model, "doorbottom"): Vector3(0.0, 0.0, -_PART_REACH)})
	# The way through is wide enough before the sides are all the way in the wall.
	if done.is_valid():
		var through := model.create_tween()
		through.tween_interval(maxf(waiting, 0.0) + 0.5 + _PART_TIME * 1.5)
		through.tween_callback(done)
	_part(steps, model, {named(model, "doorLeft"): Vector3(-_PART_REACH, 0.0, 0.0), named(model, "doorRight"): Vector3(_PART_REACH, 0.0, 0.0)})
	steps.tween_callback(_clear.bind(model, Callable()))


## Two door parts, with the sliding sound and the clunk as they get there.
static func _part(steps: Tween, model: Node3D, ways: Dictionary) -> void:
	steps.tween_callback(_sound.bind(model, _SLIDE))
	_slide(steps, ways, _PART_TIME)
	steps.tween_callback(_sound.bind(model, _FINAL))


static func _slide(steps: Tween, ways: Dictionary, seconds: float) -> void:
	var first := true
	for part: Node3D in ways:
		var move := (steps if first else steps.parallel()).tween_property(part, "position", ways[part], seconds)
		move.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		first = false
	for part: Node3D in ways:
		steps.tween_callback(part.set_visible.bind(false))


## The parts go altogether, and what made them solid goes with them.
static func _clear(model: Node3D, done: Callable) -> void:
	var parts: Array[Node3D] = []
	for slot: int in _SLOTS.size():
		parts.append_array(_bars(model, slot))
	for label: String in ["doortop", "doorbottom", "doorLeft", "doorRight"]:
		parts.append(named(model, label))
	for part: Node3D in parts:
		if part != null:
			part.queue_free()
	if done.is_valid():
		done.call()


## The shut bar, then its left and right halves.
static func _bars(model: Node3D, slot: int) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for ending: String in ["Closed", "Left_Open", "Right_Open"]:
		var part := named(model, "Slide_%s_%s" % [_SLOTS[slot], ending])
		if part != null:
			found.append(part)
	return found


static func named(node: Node, wanted: String) -> Node3D:
	if String(node.name) == wanted:
		return node as Node3D
	for child: Node in node.get_children():
		var found := named(child, wanted)
		if found != null:
			return found
	return null


static func _sound(at: Node3D, stream: AudioStream) -> void:
	if not at.is_visible_in_tree():
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = stream
	voice.unit_size = 30.0
	voice.max_distance = 220.0
	voice.finished.connect(voice.queue_free)
	at.add_child(voice)
	voice.play()
