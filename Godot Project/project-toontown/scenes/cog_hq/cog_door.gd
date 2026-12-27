extends RefCounted

## The handshake door, wherever a Cog HQ building uses one. The bars let go, then the
## two halves, then the two sides, and nothing is left standing in the way.

const _ARMS := preload("res://assets/cog_hq/audio/CHQ_FACT_arms_retracting.ogg")
const _SLIDE := preload("res://assets/cog_hq/audio/CHQ_FACT_door_open_sliding.ogg")
const _FINAL := preload("res://assets/cog_hq/audio/CHQ_FACT_door_open_final.ogg")
const _SLOTS: PackedStringArray = ["One", "Two", "Three"]
## How much of a door part is left when it is all the way in the frame.
const _THIN := 0.04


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


## Quiet is for a door that was already open when this toon came in.
static func open(model: Node3D, quiet: bool, done: Callable = Callable()) -> void:
	if quiet:
		_clear(model, done)
		return
	var steps := model.create_tween()
	steps.tween_interval(0.6)
	steps.tween_callback(_sound.bind(model, _ARMS))
	var drawn: Array[Array] = []
	for slot: int in _SLOTS.size():
		var bars := _bars(model, slot)
		if bars.size() < 3:
			continue
		steps.tween_callback(bars[0].set_visible.bind(false))
		steps.tween_callback(bars[1].set_visible.bind(true))
		steps.tween_callback(bars[2].set_visible.bind(true))
		drawn.append([bars[1], Vector3(-7.1, 0, 0), Vector3(_THIN, 1, 1)])
		drawn.append([bars[2], Vector3(7.3, 0, 0), Vector3(_THIN, 1, 1)])
	_draw(steps, drawn, 1.1)
	steps.tween_callback(_sound.bind(model, _SLIDE))
	_draw(steps, [[named(model, "doortop"), Vector3(0, 0, 14.1), Vector3(1, 1, _THIN)], [named(model, "doorbottom"), Vector3.ZERO, Vector3(1, 1, _THIN)]], 1.2)
	steps.tween_callback(_sound.bind(model, _SLIDE))
	_draw(steps, [[named(model, "doorLeft"), Vector3(-6.6, 0, 0), Vector3(_THIN, 1, 1)], [named(model, "doorRight"), Vector3(6.8, 0, 0), Vector3(_THIN, 1, 1)]], 1.2)
	steps.tween_callback(_sound.bind(model, _FINAL))
	steps.tween_callback(_clear.bind(model, done))


## Draws parts back into the frame. The walls are single sheets, so a part has to close
## up toward its outer edge. It cannot slide away behind the wall.
static func _draw(steps: Tween, parts: Array[Array], seconds: float) -> void:
	for part: Array in parts:
		for change: Array in [["scale", part[2]], ["position", part[1] * (1.0 - _THIN)]]:
			steps.parallel().tween_property(part[0], String(change[0]), change[1], seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for part: Array in parts:
		steps.tween_callback((part[0] as Node3D).set_visible.bind(false))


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
