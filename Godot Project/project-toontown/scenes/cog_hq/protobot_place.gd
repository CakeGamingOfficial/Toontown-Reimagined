extends Node3D

## What the Protobot HQ yard and the rooms behind its doors share: painted light,
## plain solids, flat letters, Cog heads on display, and steel doors that lift.
## Places are given in Panda's axes, the ones the models were built in: X across,
## Y north, Z up.

const _LIGHT := preload("res://scenes/chars/painted_light.gd")
const _HEADS := "res://assets/cogs/heads/%s.glb"
## Panda's axes in Godot, for something that stands on a node of the model.
const _STAND := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
const _INK := Color(1.0, 0.72, 0.3)
const _LIFT_SFX := "res://assets/cog_hq/audio/CHQ_FACT_door_open_sliding.ogg"
const _THUD_SFX := "res://assets/cog_hq/audio/CHQ_FACT_door_open_final.ogg"
const _YARD := "res://scenes/cog_hq/protobot_yard.tscn"
const _LOBBY := "res://scenes/cog_hq/protobot_lobby.tscn"
const _BLUEPRINT := "res://scenes/cog_hq/protobot_blueprint.tscn"
const _WORKS := "res://scenes/cog_hq/protobot_works.tscn"
const _CHAMBER := "res://scenes/cog_hq/protobot_chamber.tscn"
const _CONCEPT := "res://scenes/cog_hq/protobot_concept.tscn"
const _CRD := "res://scenes/cog_hq/protobot_crd.tscn"
## Where a toon stands after each door, and the way they face.
const _ARRIVE := {
	"lobby in": [_LOBBY, Vector3(0.0, 0.35, 38.0), 0.0],
	"lobby out": [_YARD, Vector3(0.0, 0.35, -123.0), 180.0],
	"hall in": [_BLUEPRINT, Vector3(0.0, 0.35, -12.0), 0.0],
	"hall out": [_YARD, Vector3(112.0, 0.35, 60.0), 90.0],
	"works in": [_WORKS, Vector3(0.0, 0.35, -12.0), 0.0],
	"works out": [_YARD, Vector3(-112.0, 0.35, -70.0), -90.0],
	"chamber in": [_CHAMBER, Vector3(0.0, 0.35, -12.0), 0.0],
	"chamber out": [_YARD, Vector3(112.0, 0.35, -70.0), 90.0],
	"concept in": [_CONCEPT, Vector3(0.0, 0.35, -12.0), 0.0],
	"concept out": [_YARD, Vector3(-95.0, 0.35, -112.0), 180.0],
	"boss in": [_CRD, Vector3(0.0, 0.35, 80.0), 0.0],
	"boss out": [_LOBBY, Vector3(0.0, 0.35, -36.0), 180.0],
	"nation down": ["res://scenes/cog_nation/pipeline_pass.tscn", Vector3(0.0, 0.35, 34.0), 0.0],
	"nation up": ["res://scenes/cog_nation/dig_room.tscn", Vector3(0.0, 0.35, -26.0), 180.0],
	"row in": ["res://scenes/cog_nation/red_tape_row.tscn", Vector3(0.0, 0.35, 24.0), 0.0],
	"city back": ["res://scenes/cog_nation/red_tape_row.tscn", Vector3(-380.0, 0.35, -338.0), 180.0],
	"hideout in": ["res://scenes/cog_nation/hideout.tscn", Vector3(0.0, 0.35, 54.0), 0.0],
	"hideout out": ["res://scenes/cog_nation/cog_city.tscn", Vector3(-1158.4, 0.35, 615.9), -62.0],
	"row back": ["res://scenes/cog_nation/pipeline_pass.tscn", Vector3(380.0, 0.35, -344.0), 180.0],
}

## The door a toon is on their way through, or empty. PlaygroundToon reads it.
static var trip := ""

var _told := -1
var _leaving := false
var _warned := false


static func arrival(host: Node) -> Dictionary:
	var row: Array = _ARRIVE.get(trip, [])
	trip = ""
	if host == null or row.is_empty() or host.scene_file_path != String(row[0]):
		return {}
	return {"point": row[1], "heading": row[2]}


## Which of these doors the toon is standing at, or -1. Each has the middle of
## its foot (at), the way it looks (out) and how wide it is (wide).
func _door_at(doors: Array[Dictionary]) -> int:
	var body := get_parent().get_node_or_null("Player") as Node3D
	if body == null:
		return -1
	var here := to_local(body.global_position)
	for index: int in doors.size():
		var out: Vector3 = doors[index]["out"]
		var gap := Vector3(here.x, -here.z, 0.0) - (doors[index]["at"] as Vector3)
		if gap.dot(out) < 6.5 and absf(gap.cross(out).z) < float(doors[index]["wide"]) * 0.5:
			return index
	_warned = false
	return -1


## Tells the toon something once, until they step away from the door.
func _tell(index: int, text: String) -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if _told == index or toon == null or bool(toon.call("battle_busy")):
		return
	_told = index
	toon.call("show_popup", text)


## Opens a door and goes through it.
func _go_through(door: String, high: float, way: String) -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if _leaving or toon == null or bool(toon.call("battle_busy")):
		return
	# A Boarding Group stays together. The doors stay down for its members.
	if not BoardingParty.allow_scene(String((_ARRIVE[way] as Array)[0])):
		if not _warned:
			BoardingParty.warn_leave()
		_warned = true
		return
	_leaving = true
	toon.set("_locked", true)
	_lift(door, high, true)
	await get_tree().create_timer(1.1).timeout
	if not is_inside_tree():
		return
	trip = way
	ToonLoading.change_to(String((_ARRIVE[way] as Array)[0]))


func _part(wanted: String) -> Node3D:
	return find_child(wanted, true, false) as Node3D


func _model_head(code: String, size: float) -> Node3D:
	var packed := load(_HEADS % code) as PackedScene
	if packed == null:
		return null
	var holder := Node3D.new()
	var head := packed.instantiate() as Node3D
	head.scale = Vector3.ONE * size
	_LIGHT.use(head)
	holder.add_child(head)
	return holder


func _use_painted_light() -> void:
	for item: Node in find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if part.mesh == null:
			continue
		for index: int in part.mesh.get_surface_count():
			var paint := part.mesh.surface_get_material(index) as BaseMaterial3D
			if paint == null:
				continue
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true
			paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## Plain boxes, as [width, height, depth, x, y, z] in Godot's axes.
func _block(plan_path: String) -> void:
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(plan_path))
	if not (plan is Dictionary):
		return
	var body := StaticBody3D.new()
	body.name = "ProtoSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	for row: Array in (plan as Dictionary).get("solid", []):
		var box := BoxShape3D.new()
		box.size = Vector3(row[0], row[1], row[2])
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(row[3], row[4], row[5])
		body.add_child(shape)
	add_child(body)


## Flat letters as large as the board allows, in Panda axes.
func _letter(text: String, at: Vector3, out: Vector3, room: Vector2, ink: Color = _INK) -> Label3D:
	var label := Label3D.new()
	label.name = "ProtoSign"
	label.text = text
	label.font = ToonGui.suit_font()
	label.font_size = 96
	label.outline_size = 0
	label.modulate = ink
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96)
	label.pixel_size = minf(room.x / maxf(size.x, 1.0), room.y / maxf(label.font.get_ascent(96), 1.0))
	label.position = Vector3(at.x, at.z, -at.y)
	label.rotation.y = atan2(out.x, -out.y)
	add_child(label)
	return label


## Lifts both leaves of a door up behind the board over it, or lets them down.
func _lift(door: String, high: float, up: bool) -> void:
	_sound(_LIFT_SFX if up else _THUD_SFX)
	for side: String in ["L", "R"]:
		var leaf := _part(door + side)
		if leaf == null:
			continue
		if not leaf.has_meta("shut"):
			leaf.set_meta("shut", leaf.position)
		var shut: Vector3 = leaf.get_meta("shut")
		var open := shut + Vector3(0, 0, high)
		leaf.position = shut if up else open
		var tween := create_tween()
		tween.tween_property(leaf, "position", open if up else shut, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _sound(path: String) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var speaker := ToonAudio.effect_player()
	speaker.stream = stream
	speaker.volume_db = -4.0
	add_child(speaker)
	speaker.play()
	speaker.finished.connect(speaker.queue_free)
