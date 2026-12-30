extends Node3D

## Everything in the Night Auditor's counting room that is not one of the fighters: the lights,
## the bill that hangs over a Toon, and the light switch that comes down when he calls for it.
## The rules of the fight are in night_audit.gd.
##
## It stands in the middle of the room. cog_building.gd tells it about the fight every frame, and
## street_fight.gd and gag_movie.gd call the rest through the "night_show" group.

const _NIGHT := preload("res://scenes/battle/night_audit.gd")
const _LIGHTS := preload("res://scenes/battle/night_lights.gdshader")
const PROPS := "res://assets/buildings/boss/auditor_%s.glb"
const _POP := "res://assets/audio/sfx/GUI_balloon_popup.ogg"
const _PAID := "res://assets/audio/battle/SA_writeoff_ding_only.ogg"
## How high over a Toon's feet the middle of the bill hangs, and how big it is.
const _OVER := 5.5
const _SIZE := 0.62
## Where the lever is on the light switch, and how far it swings.
const _HINGE := Vector3(0.0, -1.89, 0.28)
const _SWUNG := 2.5

var _paint: ShaderMaterial
var _sheet: MeshInstance3D
var _dark := false
var _down := 0.0
var _flicker := 0.0
var _bill: Node3D
var _owes := 0
var _clock := 0.0
var _fight: Dictionary = {}
var _actor_of := Callable()


func _ready() -> void:
	add_to_group("night_show")
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_paint = ShaderMaterial.new()
	_paint.shader = _LIGHTS
	# It goes over the room and under everything that is see-through, like the name tags.
	_paint.render_priority = Material.RENDER_PRIORITY_MIN
	quad.material = _paint
	_sheet = MeshInstance3D.new()
	_sheet.mesh = quad
	_sheet.extra_cull_margin = 16384.0
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.visible = false
	add_child(_sheet)


func watch(fight: Dictionary, delta: float) -> void:
	_clock += delta
	_fight = fight
	# While a movie plays, tell() changes these at the right moment.
	if String(fight.get("state", "")) != "movie":
		var boss := _NIGHT.auditor(fight)
		_dark = int(boss.get("dark", 0)) > 0
		var owes := int(_NIGHT.debtor(fight).get("id", 0))
		if owes != _owes:
			_drop_bill(false)
			if owes != 0:
				_hang_bill(owes)
	_pose_bill()
	_down = move_toward(_down, 1.0 if _dark else 0.0, delta / (0.12 if _dark else 0.5))
	_flicker = maxf(_flicker - delta, 0.0)
	var shown := _down
	if _flicker > 0.0 and sin(_flicker * 47.0) > 0.1:
		shown = 1.0
	_sheet.visible = shown > 0.0
	_paint.set_shader_parameter("down", shown)
	_paint.set_shader_parameter("middle", global_position)


## The part of a beat that happens in the room. It comes when the move lands.
func tell(beat: Dictionary, actor_of: Callable) -> void:
	_actor_of = actor_of
	if bool(beat.get("paid", false)):
		_drop_bill(true)
	match String(beat.get("kind", "")):
		"bill":
			_drop_bill(false)
			_hang_bill(int(beat.get("toon", 0)))
		"lights_out":
			_dark = true
		"lights_on":
			_dark = false
			_flicker = 0.7


## He is beaten. The lights come back on, and nobody owes him anything.
func lights_up() -> void:
	_dark = false
	_drop_bill(true)


## He is about to collect, so the little bill makes way for the big one.
func take_bill() -> void:
	_drop_bill(false)


func _hang_bill(peer: int) -> void:
	_owes = peer
	_bill = (load(PROPS % "bill") as PackedScene).instantiate() as Node3D
	add_child(_bill)
	_bill.scale = Vector3.ONE * 0.01
	_bill.set_meta("since", _clock)
	_pose_bill()


func _drop_bill(paid: bool) -> void:
	_owes = 0
	var old := _bill
	_bill = null
	if not is_instance_valid(old):
		return
	if paid:
		_sound(_PAID)
	else:
		_sound(_POP)
	var away := create_tween()
	away.tween_property(old, "position", old.position + Vector3(0.0, 5.0 if paid else 0.6, 0.0), 0.5 if paid else 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	away.parallel().tween_property(old, "scale", Vector3.ONE * 0.01, 0.5 if paid else 0.15)
	if paid:
		away.parallel().tween_property(old, "rotation:y", old.rotation.y + TAU * 2.0, 0.5)
	away.tween_callback(old.queue_free)


## It hangs over the Toon and turns to whoever is looking. In the last round it shakes.
func _pose_bill() -> void:
	if not is_instance_valid(_bill):
		return
	var actor: ToonActor = _actor_of.call(_owes) if _actor_of.is_valid() else null
	var camera := get_viewport().get_camera_3d()
	_bill.visible = actor != null and is_instance_valid(actor) and actor.is_visible_in_tree() and camera != null
	if not _bill.visible:
		return
	var late := _NIGHT.collects(_NIGHT.auditor(_fight))
	var size := minf((_clock - float(_bill.get_meta("since"))) * 5.0, 1.0) * _SIZE * (1.0 + (sin(_clock * 9.0) * 0.08 if late else 0.0))
	var at := actor.global_position + Vector3.UP * (_OVER + sin(_clock * 2.4) * 0.15)
	var way := camera.global_position - at
	var turn := Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, sin(_clock * (23.0 if late else 2.0)) * (0.09 if late else 0.05))
	_bill.global_transform = Transform3D(turn.scaled(Vector3.ONE * maxf(size, 0.01)), at)


func set_actors(actor_of: Callable) -> void:
	_actor_of = actor_of


func _sound(path: String) -> void:
	var stream := load(path) as AudioStream if ResourceLoader.exists(path) else null
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


# The light switch and what he holds

static func take(host: Node, prop: String, size: float) -> Node3D:
	var held := (load(PROPS % prop) as PackedScene).instantiate() as Node3D
	host.add_child(held)
	held.scale = Vector3.ONE * size
	held.set_meta("size", size)
	held.visible = false
	return held


## A light switch on a cord from the ceiling.
static func make_switch(host: Node) -> Node3D:
	var whole := Node3D.new()
	whole.name = "LightSwitch"
	host.add_child(whole)
	whole.add_child((load(PROPS % "switch") as PackedScene).instantiate())
	var lever := (load(PROPS % "lever") as PackedScene).instantiate() as Node3D
	lever.name = "Lever"
	whole.add_child(lever)
	lever.position = _HINGE
	var cord := MeshInstance3D.new()
	var rope := CylinderMesh.new()
	rope.top_radius = 0.09
	rope.bottom_radius = 0.09
	rope.height = 40.0
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(0.1, 0.11, 0.18)
	rope.material = paint
	cord.mesh = rope
	cord.position = Vector3(0.0, 22.6, -0.1)
	whole.add_child(cord)
	return whole


## up is 1 with the lights on and 0 with them off.
static func set_lever(whole: Node3D, up: float) -> void:
	var lever := whole.get_node_or_null("Lever") as Node3D
	if lever != null:
		lever.rotation.x = (1.0 - up) * _SWUNG
