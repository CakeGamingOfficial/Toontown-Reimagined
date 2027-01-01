extends Node

## The cabin in Chip 'n Dale's Park whose tunnel has always been under construction. It was
## the Cogs who were digging. It opens for a Toon who has finished the main story and the Cog
## HQs, and then it leads down to Cog Nation. Until then it only hums. Either way the cabin
## is dressed from tools/pipeline_pass/cabin.py: a few odd things before, and the Cogs' own
## steel all over it once the Toon knows.

const _CABIN := "prop_outdoor_zone_entrance_DNARoot"
const _SIGN := "prop_golf_construction_sign_DNARoot"
const _LINK := "linktunnel_cn_20300_DNARoot"
const _GATE := "tunnel_gate"
const _DRESS := "res://assets/cog_nation/cabin_%s.glb"
const _BOARD_INK := Color(0.33, 0.19, 0.1)
const _COG_INK := Color(1.0, 0.72, 0.3)
## What stands in front of the wall, on the gate's own axes: where, and how big.
const _SOLIDS: Array[Array] = [[Vector3(16.6, 7.0, 6.4), Vector3(4.8, 14.0, 3.0)], [Vector3(-15.8, 6.0, 6.6), Vector3(2.6, 12.0, 3.0)]]
const _HINT_SOLIDS: Array[Array] = [[Vector3(15.6, 4.0, 6.4), Vector3(2.4, 8.0, 2.4)]]
const _NEAR := 13.0
const _SHUT := "This tunnel is under construction.\n\nThat's odd. Something down there is humming, and it sounds a lot like an elevator..."

var _mouth := Vector3.ZERO
var _told := false
var _open := false
var _dressed := false


static func place(host: Node) -> void:
	var cabin := host.find_child(_CABIN, true, false) as Node3D
	if cabin == null:
		return
	var tasks := ToonTasks.for_selected()
	var ready := tasks != null and tasks.nation_open()
	if ready:
		cabin.name = _LINK
		cabin.set_meta("link_from_zone", 6000)
		var board := host.find_child(_SIGN, true, false) as Node3D
		if board != null:
			board.queue_free()
	var origin := cabin.find_child("tunnel_origin*", true, false) as Node3D
	var way := (load("res://scenes/cog_nation/cabin_way.gd") as GDScript).new() as Node
	way.name = "CabinWay"
	way.set("_mouth", origin.global_position if origin != null else cabin.global_position)
	way.set("_open", ready)
	host.add_child(way)


## The cabin's own model is swapped in by tunnel_gates.gd a little after the park loads.
func _dress() -> void:
	var cabin := get_parent().find_child(_LINK if _open else _CABIN, true, false)
	if cabin == null:
		_dressed = true
		return
	var gate := cabin.find_child(_GATE, true, false) as Node3D
	if gate == null:
		return
	_dressed = true
	var packed := load(_DRESS % ("taken" if _open else "hint")) as PackedScene
	if packed == null:
		return
	var model := packed.instantiate() as Node3D
	model.name = "CogDress"
	gate.add_child(model)
	for item: Node in model.find_children("*", "MeshInstance3D", true, false):
		(item as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.name = "CogDressSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	model.add_child(body)
	for row: Array in _SOLIDS if _open else _HINT_SOLIDS:
		var box := BoxShape3D.new()
		box.size = row[1]
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = row[0]
		body.add_child(shape)
	if _open:
		_words(model, "COG NATION", Vector3(0.0, 20.5, 5.75), 20.0, _COG_INK, ToonGui.suit_font())
		_words(model, "AUTHORIZED SUITS ONLY", Vector3(0.0, 17.7, 5.75), 15.0, _COG_INK, ToonGui.suit_font())
	else:
		_words(model, "COMING SOON", Vector3(0.0, 19.5, 4.1), 17.0, _BOARD_INK, ToonGui.sign_font())


func _words(model: Node3D, text: String, at: Vector3, wide: float, ink: Color, font: Font) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = font
	label.font_size = 96
	label.outline_size = 0
	label.modulate = ink
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.pixel_size = wide / maxf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x, 1.0)
	label.position = at
	model.add_child(label)


func _process(_delta: float) -> void:
	if not _dressed:
		_dress()
	if _open:
		return
	var body := get_parent().get_node_or_null("Player") as Node3D
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if body == null or toon == null:
		return
	var gap := body.global_position.distance_to(_mouth)
	if gap > _NEAR * 2.0:
		_told = false
	elif gap < _NEAR and not _told and not bool(toon.get("_locked")):
		_told = true
		toon.call("show_popup", _SHUT)
