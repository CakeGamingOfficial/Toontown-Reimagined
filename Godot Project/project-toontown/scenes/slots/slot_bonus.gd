extends Control

## The pie throw, the slot machine's bonus round. It is a booth at a fair: Cogs pop up behind
## three counters and a click throws a pie at them. Every Cog that is hit pays the bet, the gold
## one pays three times that, and every fourth hit in a row pays once more.

signal hit(won: int, at: Vector2)
signal done(won: int, hits: int, perfect: bool)
signal sound(path: String, pitch: float)

const _ODDS := preload("res://scenes/slots/slot_odds.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _PIE := preload("res://assets/battle/gags/creampie.glb")
const _SPLAT := preload("res://assets/battle/props/splat_1.png")
const _CAST: PackedStringArray = ["tbc", "tm", "bw", "pp", "rb", "mh", "f"]
const _SFX := "res://assets/audio/sfx/"
const _THROW := "res://assets/audio/battle/AA_pie_throw_only.ogg"
const _LAND := "res://assets/audio/battle/AA_wholepie_only.ogg"
const _GRUNT := "res://assets/audio/dial/COG_VO_grunt.mp3"
const _READY := 2.4
const _FLIGHT := 0.27
## How far a Cog's feet are under the top of his counter, up and hidden.
const _UP := 4.0
const _DOWN := 12.5
const _ROWS: Array[Vector2] = [Vector2(2.0, 2.4), Vector2(-6.0, 7.2), Vector2(-14.0, 12.4)]
const _COLUMNS: PackedFloat32Array = [-8.5, -4.3, 0.0, 4.3, 8.5]
const _HEIGHT := 9.4
const _TAUNTS: PackedStringArray = ["finger-wag", "smile", "speak"]
const _CREAM := Color(1.0, 0.97, 0.84)

var bet := 10
var _clock := 0.0
var _port: SubViewport
var _camera := Camera3D.new()
var _cast: Array[Node3D] = []
var _rows: Array[Dictionary] = []
var _pies: Array[Dictionary] = []
var _hand: Node3D
var _recoil := 0.0
var _won := 0
var _hits := 0
var _run := 0
var _call := ""
var _call_age := 9.0
var _shake := 0.0
var _ended := -1.0
var _bulbs: Array[StandardMaterial3D] = []
var _front := Control.new()
var _floats: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	var gold := randi_range(4, _ODDS.COGS - 2)
	var due := _READY
	var last := Vector2i(-1, -1)
	for index in _ODDS.COGS:
		var spot := Vector2i(randi_range(0, 4), randi_range(0, 2))
		while absi(spot.x - last.x) < 2 and spot.y == last.y or spot == last:
			spot = Vector2i(randi_range(0, 4), randi_range(0, 2))
		last = spot
		var late := float(index) / float(_ODDS.COGS - 1)
		# After the first few, some of them run along behind the counter.
		var slides := 0.0 if index < 3 or randf() < 0.5 else (-1.0 if spot.x > 2 or spot.x == 2 and randf() < 0.5 else 1.0) * 3.2
		_rows.append({
			"row": spot.y, "x": _COLUMNS[spot.x], "from": due, "stays": lerpf(1.75, 1.2, late) * (0.85 if index == gold else 1.0),
			"gold": index == gold, "slides": slides, "up": false, "pied": -1.0, "gone": false, "taunt": _TAUNTS[index % _TAUNTS.size()],
		})
		due += lerpf(1.05, 0.62, late)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.msaa_3d = Viewport.MSAA_2X
	frame.add_child(_port)
	_build_booth()
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)


# --------------------------------------------------------------- the booth
func _coat(tint: Color, glow := false) -> StandardMaterial3D:
	var coat := StandardMaterial3D.new()
	coat.albedo_color = tint
	coat.roughness = 0.8
	if glow:
		coat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return coat


func _piece(mesh: PrimitiveMesh, at: Vector3, coat: Material) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	mesh.material = coat
	made.mesh = mesh
	made.position = at
	_port.add_child(made)
	return made


func _block(size: Vector3, at: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _piece(mesh, at, _coat(tint))


func _ball(r: float, at: Vector3, coat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return _piece(mesh, at, coat)


func _build_booth() -> void:
	var world := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0.1, 0.06, 0.24)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color(1.0, 0.96, 0.92)
	sky.ambient_light_energy = 0.8
	world.environment = sky
	_port.add_child(world)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-38.0, -18.0, 0.0)
	lamp.light_energy = 0.75
	_port.add_child(lamp)
	_camera.fov = 50.0
	_camera.position = Vector3(0.0, 10.6, 24.0)
	_port.add_child(_camera)
	_camera.look_at(Vector3(0.0, 8.6, -6.0))
	_camera.current = true
	for half in 2:
		_bulbs.append(_coat(Color.WHITE, true))
	# The cloth at the back: rays of night blue, with gold stars.
	for ray in 24:
		var skin := SurfaceTool.new()
		skin.begin(Mesh.PRIMITIVE_TRIANGLES)
		var turn := TAU * float(ray) / 24.0
		for corner: Vector3 in [Vector3.ZERO, Vector3(cos(turn), sin(turn), 0.0) * 44.0, Vector3(cos(turn + TAU / 24.0), sin(turn + TAU / 24.0), 0.0) * 44.0]:
			skin.set_normal(Vector3.BACK)
			skin.add_vertex(corner)
		var cloth := MeshInstance3D.new()
		cloth.mesh = skin.commit()
		var coat := _coat(Color(0.3, 0.17, 0.56) if ray % 2 == 0 else Color(0.21, 0.11, 0.43), true)
		coat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth.material_override = coat
		cloth.position = Vector3(0.0, 11.0, -18.0)
		_port.add_child(cloth)
	for star in 46:
		var turn := float(star) * 2.4
		var far := 5.0 + 3.1 * sqrt(float(star)) * 1.3
		var gem := _ball(0.16 + 0.1 * float(star % 3), Vector3(cos(turn) * far, 13.0 + sin(turn) * far, -17.6), _coat(Color(1.0, 0.86, 0.4), true))
		gem.scale.z = 0.2
	for row in _ROWS.size():
		_build_counter(row)
	# The posts and the striped awning.
	for side: float in [-1.0, 1.0]:
		_block(Vector3(1.5, 30.0, 1.5), Vector3(side * 15.2, 8.0, 4.0), Color(1.0, 0.78, 0.25))
		for ring in 9:
			_block(Vector3(1.62, 1.3, 1.62), Vector3(side * 15.2, -3.0 + 2.9 * float(ring), 4.0), Color(0.88, 0.16, 0.22))
	for stripe in 20:
		var x := -15.2 + 1.6 * float(stripe)
		var tint := Color(0.9, 0.17, 0.22) if stripe % 2 == 0 else Color(1.0, 0.97, 0.9)
		var cloth := _block(Vector3(1.6, 0.3, 6.5), Vector3(x, 20.2, 2.6), tint)
		cloth.rotation_degrees.x = 24.0
		_block(Vector3(1.6, 1.5, 0.3), Vector3(x, 18.3, 5.6), tint)
		var lip := CylinderMesh.new()
		lip.top_radius = 0.8
		lip.bottom_radius = 0.8
		lip.height = 0.3
		_piece(lip, Vector3(x, 17.55, 5.6), _coat(tint)).rotation_degrees.x = 90.0
		_ball(0.27, Vector3(x + 0.8, 18.95, 5.95), _bulbs[stripe % 2])
	_hand = _PIE.instantiate() as Node3D
	_port.add_child(_hand)


func _build_counter(row: int) -> void:
	var at := _ROWS[row]
	var wide := 30.0 + 3.0 * float(row)
	var tints: Array = [[Color(0.9, 0.17, 0.22), Color(1.0, 0.96, 0.88)], [Color(0.16, 0.5, 0.9), Color(1.0, 0.96, 0.88)], [Color(0.98, 0.66, 0.14), Color(1.0, 0.96, 0.88)]][row]
	var boards := int(wide / 1.5)
	for board in boards:
		_block(Vector3(1.5, 13.0, 0.4), Vector3((float(board) - float(boards - 1) * 0.5) * 1.5, at.y - 6.5, at.x), tints[board % 2])
	_block(Vector3(wide + 1.0, 0.5, 1.5), Vector3(0.0, at.y, at.x + 0.3), Color(1.0, 0.8, 0.3))
	_block(Vector3(wide + 1.0, 0.16, 1.7), Vector3(0.0, at.y - 0.3, at.x + 0.3), Color(0.75, 0.45, 0.12))
	for bulb in 15:
		_ball(0.2, Vector3((float(bulb) - 7.0) * 2.05, at.y - 0.7, at.x + 0.55), _bulbs[bulb % 2])


## One Cog a frame, so the booth opens without a hitch.
func _hire() -> void:
	var holder := Node3D.new()
	_port.add_child(holder)
	var code := _CAST[_cast.size()]
	for row: Dictionary in CogCatalog.cog_rows():
		if String(row["code"]) == code:
			var cog := StreetCog.new()
			holder.add_child(cog)
			var made := row.duplicate()
			made["level"] = int(made.get("level", 1))
			cog.present(made, CogCatalog.data().get("timing", {}))
			cog.call("_release_nametag")
			cog.set_process(false)
			cog.set_meta("in_fight", false)
			cog.set("_detail", 2)
			cog.play_attack("neutral", 0.0)
			holder.set_meta("cog", cog)
			holder.set_meta("tall", clampf(float(row["height"]), 4.5, 9.0))
			break
	var splat := Sprite3D.new()
	splat.name = "Splat"
	splat.texture = _SPLAT
	splat.pixel_size = 5.0 / float(_SPLAT.get_width())
	splat.modulate = _CREAM
	splat.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	splat.no_depth_test = false
	splat.visible = false
	holder.add_child(splat)
	holder.visible = false
	_cast.append(holder)


# --------------------------------------------------------------- playing
func _process(delta: float) -> void:
	if _cast.size() < _CAST.size():
		_hire()
	_clock += delta
	_call_age += delta
	_recoil = maxf(_recoil - delta * 3.5, 0.0)
	_shake = maxf(_shake - delta * 2.5, 0.0)
	var step := int(_clock * 5.0) % 2
	for half in 2:
		_bulbs[half].albedo_color = Color(1.0, 0.95, 0.65) if half == step else Color(0.62, 0.34, 0.12)
	_camera.h_offset = sin(_clock * 61.0) * _shake * 0.16
	_camera.v_offset = cos(_clock * 53.0) * _shake * 0.16
	for index in _rows.size():
		_move_cog(index)
	_move_pies(delta)
	_move_hand()
	for float_up in _floats:
		float_up["age"] += delta
	_floats = _floats.filter(func(row: Dictionary) -> bool: return float(row["age"]) < 1.0)
	_front.queue_redraw()
	if _ended < 0.0 and _rows.all(func(row: Dictionary) -> bool: return bool(row["gone"])):
		_ended = _clock
		if _hits == _rows.size():
			_shout("PERFECT!")
	elif _ended >= 0.0 and _clock > _ended + 1.6:
		set_process(false)
		done.emit(_won, _hits, _hits == _rows.size())


func _move_cog(index: int) -> void:
	var row := _rows[index]
	var age := _clock - float(row["from"])
	if age < 0.0 or bool(row["gone"]) or _cast.size() < _CAST.size():
		return
	var holder := _cast[index % _CAST.size()]
	var cog := holder.get_meta("cog") as StreetCog
	var splat := holder.get_node("Splat") as Sprite3D
	if not row["up"]:
		row["up"] = true
		holder.visible = true
		splat.visible = false
		holder.scale = Vector3.ONE * _HEIGHT / float(holder.get_meta("tall"))
		_gild(cog, row["gold"])
		sound.emit(_SFX + "GUI_balloon_popup.ogg", 1.35 if row["gold"] else randf_range(0.9, 1.1))
	var stays := float(row["stays"])
	var pied := float(row["pied"])
	# Up with a bounce, and quickly down again. One who was hit reels first.
	var out := 0.0
	if pied >= 0.0:
		var since := _clock - pied
		if since < 0.0:
			out = 1.0
		else:
			out = 1.0 - pow(clampf((since - 0.85) / 0.3, 0.0, 1.0), 2.0)
			cog.play_attack("pie-small", 0.1 + since * 1.25)
			splat.visible = true
			splat.position = _face(holder) + Vector3(0.0, 0.0, -0.9)
			splat.scale = Vector3.ONE * (1.0 + 0.5 * maxf(0.0, 1.0 - since * 6.0)) * float(holder.get_meta("tall")) / _HEIGHT
			if since > 1.2:
				row["gone"] = true
	else:
		out = minf(_spring(age / 0.26), clampf((stays - age) / 0.16, 0.0, 1.0))
		if float(row["slides"]) != 0.0:
			cog.play_step(true, get_process_delta_time())
		else:
			cog.play_attack(row["taunt"], 0.25 + age * 1.1)
		if age >= stays:
			row["gone"] = true
			if _run > 0:
				_run = 0
			sound.emit(_SFX + "MG_pairing_card_flip_face_down.ogg", 0.7)
	var place := _ROWS[int(row["row"])]
	var x := float(row["x"])
	var moved := minf(age, pied - float(row["from"])) if pied >= 0.0 else age
	if float(row["slides"]) != 0.0:
		x += float(row["slides"]) * moved
		holder.rotation.y = PI + (0.86 * signf(float(row["slides"])) if pied < 0.0 else 0.0)
	else:
		holder.rotation.y = PI  # A Cog's own front is -Z.
	holder.position = Vector3(x, place.y - lerpf(_DOWN, _UP, out), place.x - 3.9)
	holder.visible = not row["gone"]


## The middle of a Cog's head, as his holder sees it. It rocks back when a pie hits him.
func _face(holder: Node3D) -> Vector3:
	var head := holder.find_child("joint_head", true, false)
	for node in head.find_children("*", "MeshInstance3D", true, false) if head != null else []:
		var mesh := node as MeshInstance3D
		if mesh.is_visible_in_tree():
			return holder.global_transform.affine_inverse() * (mesh.global_transform * mesh.get_aabb().get_center())
	return Vector3(0.0, float(holder.get_meta("tall")) * 0.84, 0.0)


static func _spring(part: float) -> float:
	var at := clampf(part, 0.0, 1.6)
	return minf(at, 1.0) + 0.14 * sin(minf(maxf(at - 0.75, 0.0) / 0.85, 1.0) * PI)


func _gild(cog: Node3D, on: bool) -> void:
	for node in cog.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if on:
			var coat := StandardMaterial3D.new()
			coat.albedo_color = Color(1.0, 0.82, 0.25, 0.62)
			coat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			coat.emission_enabled = true
			coat.emission = Color(0.55, 0.36, 0.02)
			mesh.material_overlay = coat
		else:
			mesh.material_overlay = null


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if _clock >= _READY - 0.3 and _ended < 0.0:
		throw_at(click.position)


## Where a Cog is on the screen, from his belt to his hat.
func cog_box(index: int) -> Rect2:
	var holder := _cast[index % _CAST.size()]
	var hub := holder.position + Vector3(0.0, _HEIGHT * 0.72, 0.0)
	var middle := _camera.unproject_position(hub)
	var unit := middle.distance_to(_camera.unproject_position(hub + Vector3.RIGHT))
	return Rect2(middle - Vector2(2.5, 3.0) * unit, Vector2(5.0, 6.0) * unit)


func can_hit(index: int) -> bool:
	var row := _rows[index]
	return row["up"] and not row["gone"] and float(row["pied"]) < 0.0


func throw_at(at: Vector2) -> void:
	var target := -1
	for index in _rows.size():
		if can_hit(index) and cog_box(index).has_point(at) and (target < 0 or int(_rows[index]["row"]) < int(_rows[target]["row"])):
			target = index
	var aim := _camera.project_position(at, 24.0 + 17.0)
	if target >= 0:
		_rows[target]["pied"] = _clock + _FLIGHT
		var holder := _cast[target % _CAST.size()]
		aim = holder.transform * _face(holder) + Vector3(0.0, 0.0, 1.0)
	var pie := _PIE.instantiate() as Node3D
	_port.add_child(pie)
	_pies.append({"node": pie, "from": _hand.position, "to": aim, "age": 0.0, "target": target, "at": at})
	_recoil = 1.0
	sound.emit(_THROW, randf_range(0.95, 1.1))


func _move_pies(delta: float) -> void:
	for pie in _pies:
		pie["age"] += delta
		var node := pie["node"] as Node3D
		var part := clampf(float(pie["age"]) / _FLIGHT, 0.0, 1.0)
		node.position = (pie["from"] as Vector3).lerp(pie["to"], part) + Vector3.UP * sin(part * PI) * 2.2
		# It leaves with the cream on top and lands with the cream in front.
		var tip := Basis(Vector3.RIGHT, lerpf(-0.9, -2.5, part)) * Basis(Vector3.BACK, float(pie["age"]) * 8.0)
		node.basis = tip.scaled(Vector3.ONE * lerpf(0.9, 2.3, part))
		if part >= 1.0:
			_land(pie)
			node.queue_free()
	_pies = _pies.filter(func(pie: Dictionary) -> bool: return float(pie["age"]) < _FLIGHT)


func _land(pie: Dictionary) -> void:
	sound.emit(_LAND, randf_range(0.95, 1.1))
	var target := int(pie["target"])
	if target < 0:
		_run = 0
		_stain(pie["to"])
		return
	_hits += 1
	_run += 1
	var gold := bool(_rows[target]["gold"])
	var won := _ODDS.pay_hit(bet, gold)
	_shake = 1.6 if gold else 0.8
	sound.emit(_GRUNT, 1.5 if gold else randf_range(0.9, 1.25))
	if gold:
		_shout("GOLD COG!")
		sound.emit(_SFX + "MG_pairing_all_matched.ogg", 1.0)
	if _run % _ODDS.COMBO == 0:
		won += _ODDS.pay_hit(bet, false)
		_shout("%d IN A ROW!" % _run)
		sound.emit(_SFX + "MG_pairing_match_bonus_both.ogg", 1.0)
	else:
		sound.emit(_SFX + "MG_pairing_match.ogg", 0.9 + 0.06 * float(mini(_run, 12)))
	_won += won
	_floats.append({"at": pie["at"], "said": "+%d" % won, "age": 0.0, "gold": gold})
	hit.emit(won, pie["at"])


## A pie that missed slides down the cloth.
func _stain(at: Vector3) -> void:
	var mark := Sprite3D.new()
	mark.texture = _SPLAT
	mark.pixel_size = 3.0 / float(_SPLAT.get_width())
	mark.modulate = _CREAM
	mark.position = at
	_port.add_child(mark)
	var slide := create_tween()
	slide.tween_property(mark, "position:y", at.y - 1.6, 1.4)
	slide.parallel().tween_property(mark, "modulate:a", 0.0, 1.4)
	slide.tween_callback(mark.queue_free)


## The next pie waits at the bottom of the screen and leans toward the mouse.
func _move_hand() -> void:
	var mouse := get_local_mouse_position() / size.max(Vector2.ONE) - Vector2.ONE * 0.5
	var ready := 1.0 - _recoil
	_hand.position = _camera.position + _camera.basis * Vector3(1.2 + mouse.x * 2.6, -1.75 - (1.0 - minf(ready * 2.0, 1.0)) * 2.0 + 0.05 * sin(_clock * 3.0), -5.0)
	_hand.rotation = Vector3(-0.9, 0.0, -mouse.x * 0.5)
	_hand.scale = Vector3.ONE * 0.72
	_hand.visible = _ended < 0.0


func _shout(words: String) -> void:
	_call = words
	_call_age = 0.0


# --------------------------------------------------------------- the signs
func _draw_front() -> void:
	var k := minf(size.y / 720.0, size.x / 900.0)
	var middle := size.x * 0.5
	_FORM.ribbon(_front, "PIE THROW", Vector2(middle, 42.0 * k), int(34.0 * k), _FORM.RED)
	_ART.blob(_front, Rect2(18.0 * k, 16.0 * k, 232.0 * k, 64.0 * k), 20.0 * k, Color(0.0, 0.0, 0.0, 0.55), Color(0.0, 0.0, 0.0, 0.55))
	_ART.write(_front, "Won  %d" % _won, Vector2(134.0, 48.0) * k, int(32.0 * k), 214.0 * k, Color(1.0, 0.9, 0.35))
	# One light for each Cog: green for a hit and grey for one that got away.
	var step := 25.0 * k
	var left := size.x - 18.0 * k - step * float(_rows.size()) - 12.0 * k
	_ART.blob(_front, Rect2(left, 16.0 * k, step * float(_rows.size()) + 12.0 * k, 40.0 * k), 16.0 * k, Color(0.0, 0.0, 0.0, 0.55), Color(0.0, 0.0, 0.0, 0.55))
	for index in _rows.size():
		var row := _rows[index]
		var tint := Color(0.4, 0.4, 0.5, 0.7)
		if float(row["pied"]) >= 0.0 and _clock >= float(row["pied"]):
			tint = Color(1.0, 0.82, 0.2) if row["gold"] else Color(0.35, 0.95, 0.35)
		elif row["gone"]:
			tint = Color(0.95, 0.25, 0.25)
		_front.draw_circle(Vector2(left + 6.0 * k + step * (float(index) + 0.5), 36.0 * k), 9.0 * k, tint)
	if _run >= 2:
		_ART.write(_front, "%d in a row" % _run, Vector2(size.x - 130.0 * k, 76.0 * k), int(24.0 * k), 220.0 * k, Color(1.0, 0.95, 0.6), Color(0.35, 0.05, 0.2), int(7.0 * k))
	for row in _floats:
		var age := float(row["age"])
		var tint := Color(1.0, 0.88, 0.25, 1.0 - age * age)
		_ART.write(_front, row["said"], row["at"] - Vector2(0.0, 40.0 + 90.0 * age) * k, int((60.0 if row["gold"] else 46.0) * k), 300.0 * k, tint, Color(0.45, 0.05, 0.1, tint.a), int(12.0 * k))
	if _clock < _READY:
		var first := _clock < _READY * 0.66
		_ART.write(_front, "Get ready!" if first else "THROW!", Vector2(middle, size.y * 0.46), int(96.0 * k), size.x * 0.9, Color.WHITE, Color(0.65, 0.05, 0.16), int(20.0 * k))
		if first:
			_ART.write(_front, "Click the Cogs to throw pies at them!", Vector2(middle, size.y * 0.46 + 74.0 * k), int(30.0 * k), size.x * 0.9, Color(1.0, 0.92, 0.5), Color(0.3, 0.03, 0.15), int(9.0 * k))
	elif _ended >= 0.0:
		_ART.write(_front, "PERFECT!" if _hits == _rows.size() else "TIME'S UP!", Vector2(middle, size.y * 0.42), int(100.0 * k), size.x * 0.9, Color(1.0, 0.88, 0.25), Color(0.65, 0.05, 0.16), int(20.0 * k))
		_ART.write(_front, "%s jellybeans!" % str(_won), Vector2(middle, size.y * 0.42 + 84.0 * k), int(46.0 * k), size.x * 0.9, Color.WHITE, Color(0.3, 0.03, 0.15), int(12.0 * k))
	elif _call_age < 1.0:
		var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - _call_age * 5.0)
		var clear := clampf((1.0 - _call_age) * 3.0, 0.0, 1.0)
		_ART.write(_front, _call, Vector2(middle, size.y * 0.24), int(64.0 * pop * k), size.x * 0.9, Color(1.0, 0.88, 0.25, clear), Color(0.65, 0.05, 0.16, clear), int(15.0 * k))
	var aim := get_local_mouse_position()
	_front.draw_arc(aim, 24.0 * k, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.9), 3.0 * k, true)
	_front.draw_circle(aim, 3.5 * k, Color(1.0, 0.3, 0.3))
