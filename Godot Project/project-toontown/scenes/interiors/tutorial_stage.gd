extends RefCounted

## Camera moves and small helpers the Toontorial's scenes share. Every move eases
## in and out and keeps the horizon level.


static func cut(camera: Camera3D, from: Vector3, look: Vector3, fov := 52.0) -> void:
	halt(camera)
	_aim(camera, from, look, fov)


## Moves from where the camera is now. The tween belongs to owner, so it stops with it.
static func glide(owner: Node, camera: Camera3D, to: Vector3, look: Vector3, seconds: float, fov := 52.0) -> Tween:
	halt(camera)
	var tween := owner.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if camera == null:
		tween.tween_interval(seconds)
		return tween
	camera.set_meta("stage_move", tween)
	var start := camera.global_position
	var reach := maxf(to.distance_to(look), 4.0)
	var seen := start - camera.global_basis.z * reach
	var lens := camera.fov
	tween.tween_method(func(along: float) -> void:
		_aim(camera, start.lerp(to, along), seen.lerp(look, along), lerpf(lens, fov, along))
	, 0.0, 1.0, seconds)
	return tween


## A player who clicks quickly reaches the next shot before the last one has finished moving.
static func halt(camera: Camera3D) -> void:
	if camera == null or not camera.has_meta("stage_move"):
		return
	var old := camera.get_meta("stage_move") as Tween
	if old != null and old.is_valid():
		old.kill()
	camera.remove_meta("stage_move")


static func _aim(camera: Camera3D, from: Vector3, look: Vector3, fov: float) -> void:
	if not is_instance_valid(camera):
		return
	camera.fov = fov
	camera.global_position = from
	if from.distance_squared_to(look) > 0.01:
		camera.look_at(look, Vector3.UP)


## A name card would sit on top of the words, so it steps aside while its owner talks.
static func hush(actor: Node, on: bool) -> void:
	if is_instance_valid(actor):
		actor.set_meta("hush", on)


static func pop(control: Control) -> void:
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * 0.6
	var tween := control.create_tween()
	tween.tween_property(control, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
