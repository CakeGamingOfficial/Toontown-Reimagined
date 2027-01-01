extends Control

## The deck of SOS cards, sixteen to a page. A card is only shown for a Toon the
## player holds. The Shticker Book asks this for each Toon's face and draws the cards on
## its own page, and the battle panel is built on top of it and shows the cards to call.

signal tab_ready(icon: Texture2D)
## A Toon's face has been drawn, so a card that shows it can use it.
signal face_ready

const ART := preload("res://scenes/shticker/card_art.gd")
const FORM := preload("res://scenes/shticker/toon_form.gd")
const _LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _SLOTS := 16
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _CARD := "res://assets/minigames/playing_card.glb"
const _LOGO := preload("res://assets/gui/loading/toontown_logo.png")
const _DNA := "res://scenes/shticker/sos_dna.json"
const _INK := Color(0.3, 0.25, 0.2, 1)
const _GOLD := Color(1.0, 0.8, 0.2)
const _TRACKS: PackedStringArray = [
	"Toon-Up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop",
	"Restock", "Toons Hit", "Cogs Miss",
]
const _GAG_UP := 7
## Read when a card is drawn. That script leads back to the battle panel built on this one.
const _POCKETS := "res://scenes/battle/toon_loadout.gd"
const _TOONS_HIT := 8

## Which page of cards the slots show, from 0.
var leaf := 0
var _slots: Array[Control] = []
## The card in each slot, or an empty one.
var _held_cards: Array[Dictionary] = []
static var _shared_back: Texture2D
var _dna: Dictionary = {}
var _portraits: Dictionary = {}
## Faces still to draw. They are drawn one at a time, so the game does not stop.
var _waiting: Array[int] = []
var _busy := false
var _page := Vector2.ZERO


func _ready() -> void:
	name = "SOSToons"
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.name = "Title"
	title.text = "SOS Toons"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(title)
	for index in _SLOTS:
		var card := Control.new()
		card.mouse_filter = MOUSE_FILTER_IGNORE
		card.set_meta("npc", -1)
		card.draw.connect(_draw_slot.bind(index))
		add_child(card)
		_slots.append(card)
		_held_cards.append({})
	_load_dna()
	_bake_back()


func layout(page_size: Vector2) -> void:
	_page = page_size


func _fit_card(index: int, card_w: float, card_h: float) -> void:
	_slots[index].size = Vector2(card_w, card_h)
	_slots[index].queue_redraw()


func refresh() -> void:
	var held: Array = _REWARDS.sos_cards()
	for index in _slots.size():
		var card: Dictionary = {}
		var at := leaf * _SLOTS + index
		if at < held.size() and held[at] is Dictionary:
			card = held[at]
		_held_cards[index] = card
		var npc_id := int(card.get("id", 0)) if not card.is_empty() else -1
		_slots[index].set_meta("npc", npc_id)
		if npc_id > 0:
			face_of(npc_id)
		_slots[index].queue_redraw()
	if _page != Vector2.ZERO:
		layout(_page)


func _draw_slot(index: int) -> void:
	var card := _held_cards[index]
	if not card.is_empty():
		draw_card(_slots[index], Rect2(Vector2.ZERO, _slots[index].size), card, face_of(int(card.get("id", 0))))


## This Toon's face, or null until it has been drawn.
func face_of(npc_id: int) -> Texture2D:
	if _portraits.has(npc_id):
		return _portraits[npc_id] as Texture2D
	if not _waiting.has(npc_id):
		_waiting.append(npc_id)
		_draw_faces()
	return null


func _draw_faces() -> void:
	if _busy or not is_inside_tree():
		return
	_busy = true
	while not _waiting.is_empty():
		var style := _style_for(_waiting[0])
		if style != null:
			await _bake_head(_waiting[0], style)
		_waiting.pop_front()
	_busy = false


## The gag track color, or gold, green, and red for the three kinds that are not gags.
static func card_color(card: Dictionary) -> Color:
	var track := int(card.get("track", 0))
	if track < _GAG_UP:
		return load(_POCKETS).TRACK_COLORS[maxi(track, 0)]
	if track == _GAG_UP:
		return Color(0.98, 0.72, 0.2)
	return Color(0.38, 0.78, 0.36) if track == _TOONS_HIT else Color(0.93, 0.4, 0.36)


static func card_kind(card: Dictionary) -> String:
	var track := clampi(int(card.get("track", 0)), 0, _TRACKS.size() - 1)
	var level := int(card.get("level", 0))
	if track != _GAG_UP:
		return _TRACKS[track]
	return "Restock All" if level < 0 else "Restock " + _TRACKS[clampi(level, 0, 6)]


## What calling this Toon does, in plain words.
static func card_help(card: Dictionary) -> String:
	var track := int(card.get("track", 0))
	var level := int(card.get("level", 0))
	var power := int(card.get("hp", 0))
	if track == _GAG_UP:
		return "Refills every gag you own." if level < 0 else "Refills all of your %s gags." % _TRACKS[clampi(level, 0, 6)]
	if track == _TOONS_HIT:
		return "Every gag the Toons use will hit."
	if track > _TOONS_HIT:
		return "Every attack the Cogs use will miss."
	var gag := String(load(_POCKETS).GAG_NAMES[track][clampi(level, 0, 6)])
	if track == 0:
		return "Uses %s. All the Toons share %d Laff." % [gag, power]
	if track == 1:
		return "Puts a %s in front of every Cog, for %d damage." % [gag, power]
	if power > 0:
		return "Uses %s on every Cog for %d damage." % [gag, power]
	return "Uses %s to lure every Cog." % gag


## One card: its kind across the top, the face, the name, the stars, and the calls left.
static func draw_card(on: CanvasItem, area: Rect2, card: Dictionary, face: Texture2D) -> void:
	if area.size.x < 12.0 or area.size.y < 12.0:
		return
	var color := card_color(card)
	var tall := area.size.y
	var middle := area.get_center().x
	var bend := tall * 0.09
	ART.blob(on, Rect2(area.position + Vector2(0.0, 2.5), area.size - Vector2(0.0, 2.5)), bend, FORM.INK, FORM.INK)
	var body := Rect2(area.position + Vector2(1.0, 1.0), area.size - Vector2(2.0, 4.5))
	ART.shape(on, body, bend, Color(1.0, 0.99, 0.94), color.lightened(0.6), color.darkened(0.5), 2.0)
	var band := Rect2(body.position + Vector2(3.0, 3.0), Vector2(body.size.x - 6.0, tall * 0.19))
	ART.shape(on, band, bend * 0.7, color.lightened(0.2), color.darkened(0.1), color.darkened(0.5), 1.4)
	var letters := maxi(int(tall * 0.125), 8)
	ART.fit(on, card_kind(card), Vector2(middle, band.get_center().y), letters, band.size.x - 8.0, Color.WHITE, 0.5, FORM.INK, maxi(int(letters * 0.3), 3))
	var hub := Vector2(middle, area.position.y + tall * 0.435)
	var by := tall * 0.195
	on.draw_circle(hub, by, color.darkened(0.5), true, -1.0, true)
	on.draw_circle(hub, by - 2.0, color.lightened(0.45), true, -1.0, true)
	if face != null:
		var side := by * 2.05
		on.draw_texture_rect(face, Rect2(hub - Vector2(side, side) * 0.5, Vector2(side, side)), false)
	ART.fit(on, String(card.get("name", "")), Vector2(middle, area.position.y + tall * 0.7), letters, area.size.x - 12.0, FORM.INK)
	var stars := clampi(int(card.get("rarity", 0)), 0, 5)
	var low := area.position.y + tall * 0.855
	var calls := int(card.get("calls", 0))
	# On a narrow card the stars come closer together, so they stay off the words.
	var words := ToonGui.font().get_string_size("%d left" % calls, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var step := minf(tall * 0.125, (area.size.x - minf(words, area.size.x * 0.4) - tall * 0.2) / 5.0)
	for star: int in stars:
		_draw_star(on, Vector2(area.position.x + tall * 0.06 + step * (float(star) + 0.5), low), step * 0.464)
	ART.fit(on, "%d left" % calls, Vector2(area.end.x - tall * 0.08, low), letters, area.size.x * 0.4, color.darkened(0.55), 1.0)


static func _draw_star(on: CanvasItem, hub: Vector2, by: float) -> void:
	var points := PackedVector2Array()
	for point: int in 10:
		points.append(hub + Vector2.UP.rotated(float(point) * PI / 5.0) * (by if point % 2 == 0 else by * 0.48))
	on.draw_colored_polygon(points, _GOLD)
	points.append(points[0])
	on.draw_polyline(points, FORM.INK, maxf(by * 0.2, 1.0), true)


func _bake_head(npc_id: int, style: ToonStyle) -> void:
	var shot := _head_shot(style, _LOOKS.worn(str(npc_id)))
	var port := shot["port"] as SubViewport
	var actor := shot["actor"] as ToonActor
	var camera := shot["camera"] as Camera3D
	await get_tree().process_frame
	if not is_instance_valid(port) or not is_instance_valid(actor) or not is_instance_valid(camera):
		return
	QuestPoster.aim_at_head(actor, camera)
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	await get_tree().process_frame
	await get_tree().process_frame
	var image: Image = null
	if is_instance_valid(port) and port.get_texture() != null:
		image = port.get_texture().get_image()
	if is_instance_valid(port):
		port.queue_free()
	if image == null or image.is_empty():
		return
	var portrait := ImageTexture.create_from_image(image)
	_portraits[npc_id] = portrait
	for card in _slots:
		card.queue_redraw()
	face_ready.emit()


## Only the head shows, so the Toon keeps the plain clothes and the new ones are not loaded.
func _head_shot(style: ToonStyle, worn: Dictionary) -> Dictionary:
	var port := SubViewport.new()
	port.transparent_bg = true
	port.own_world_3d = true
	port.size = Vector2i(180, 180)
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(port)
	var stage := Node3D.new()
	port.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.15, 1.15, 1.15)
	env.ambient_light_energy = 1.15
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.05
	key.rotation_degrees = Vector3(-35.0, 25.0, 0.0)
	stage.add_child(key)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.7
	camera.near = 0.05
	camera.current = true
	stage.add_child(camera)
	var actor := ToonActor.new()
	actor.load_extra_clips = false
	actor.footsteps = false
	stage.add_child(actor)
	actor.show_style(style)
	# Before the body is hidden, or a backpack would float in the picture.
	actor.wear_accessories(worn)
	_keep_head(actor)
	actor.set_locomotion(0.0, false, false, 0.0)
	return {"port": port, "actor": actor, "camera": camera}


func _keep_head(actor: Node) -> void:
	var neck := actor.find_child("def_head", true, false)
	_keep_head_walk(actor, neck)


func _keep_head_walk(node: Node, neck: Node) -> void:
	if node is MeshInstance3D and (neck == null or not neck.is_ancestor_of(node)):
		(node as MeshInstance3D).visible = false
	for child in node.get_children():
		_keep_head_walk(child, neck)


func _style_for(npc_id: int) -> ToonStyle:
	var row: Variant = _dna.get(str(npc_id), [])
	if not (row is Array):
		return null
	var dna: Array = row
	if dna.size() < 14:
		return null
	var style := ToonStyle.new()
	style.head = String(dna[0])
	style.torso = String(dna[1])
	style.legs = String(dna[2])
	style.gender = String(dna[3])
	style.arm_color = int(dna[4])
	style.glove_color = int(dna[5])
	style.leg_color = int(dna[6])
	style.head_color = int(dna[7])
	style.top_tex = int(dna[8])
	style.top_color = int(dna[9])
	style.bot_tex = int(dna[12])
	style.bot_color = int(dna[13])
	return style


## The back of a playing card is the picture on the book's tab.
func _bake_back() -> void:
	if _shared_back != null:
		tab_ready.emit.call_deferred(_shared_back)
		return
	var packed := load(_CARD) as PackedScene
	if packed == null:
		return
	var view := _plate_view(packed)
	await get_tree().process_frame
	await get_tree().process_frame
	_shared_back = _copy_plate(view)
	if is_instance_valid(view):
		view.queue_free()
	if _shared_back != null:
		tab_ready.emit(_shared_back)


func _plate_view(packed: PackedScene) -> SubViewport:
	var port := SubViewport.new()
	port.transparent_bg = true
	port.own_world_3d = true
	port.size = Vector2i(600, 440)
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(port)
	var stage := Node3D.new()
	port.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.2
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.1
	key.rotation_degrees = Vector3(-50.0, 20.0, 0.0)
	stage.add_child(key)
	var holder := Node3D.new()
	# The model stands upright, so card_front already faces a camera on +Z and
	# half a turn shows card_back. A pitch of 90 is edge on and draws nothing.
	holder.rotation_degrees.y = 180.0
	stage.add_child(holder)
	var model := packed.instantiate() as Node3D
	holder.add_child(model)
	model.scale = Vector3(0.7, 0.7, 0.7)
	model.rotate_object_local(Vector3.UP, PI)
	var logo := model.find_child("logo", true, false) as MeshInstance3D
	if logo != null and logo.mesh != null:
		var skin := StandardMaterial3D.new()
		skin.albedo_texture = _LOGO
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		logo.material_override = skin
		# The quad is wider than it is tall and this logo is square, with an
		# empty border that may hang past the card.
		var span := logo.mesh.get_aabb().size
		if span.x > 0.01 and span.z > 0.01:
			logo.scale = Vector3(3.7 / span.x, 1.0, 3.7 / span.z)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.7
	camera.near = 0.05
	camera.current = true
	# The camera is not in the tree yet. look_at needs a parent and stalls the
	# place load when the editor breaks on that error.
	camera.look_at_from_position(Vector3(0.0, 0.0, 4.0), Vector3.ZERO, Vector3.UP)
	stage.add_child(camera)
	return port


func _copy_plate(port: SubViewport) -> Texture2D:
	if not is_instance_valid(port) or port.get_texture() == null:
		return null
	var image := port.get_texture().get_image()
	if image == null or image.is_empty():
		return null
	# Trim the empty edge so the card fills its slot.
	var used := image.get_used_rect()
	if used.size.x < 2 or used.size.y < 2:
		return null
	return ImageTexture.create_from_image(image.get_region(used))


func _load_dna() -> void:
	if not FileAccess.file_exists(_DNA):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_DNA))
	if parsed is Dictionary:
		_dna = parsed


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = MOUSE_FILTER_IGNORE
	ToonGui.style_label(label, _INK, 14, Color(0, 0, 0, 0), 0)
	return label
