extends Node3D

## buildTrophy. The shopkeeper of a building Toons took back hangs up one plaque for each
## Toon who saved it, with that Toon's head and name, until the Cogs take the building again.
## Who saved it is kept by toon_platoon.gd on the server, and asked for on the way in.
## tools/build_rescue_plaque.py makes the frame.

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _DOOR := preload("res://scenes/interiors/shop_door.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _PLATOON := preload("res://scenes/streets/toon_platoon.gd")
const _FRAME := preload("res://assets/interiors/plaque/rescue_plaque.glb")
const _STAR := preload("res://assets/interiors/hq/name_star.png")
## Where they hang in the farm shops, which have rooms of their own. tools/find_plaque_spots.py.
const _SPOTS := "res://assets/interiors/plaque/spots.json"
## Middle to middle, as in buildTrophy.
const _APART := 2.5
const _DOWN := 3.7
const _PIXELS := 384
## Middle, width and height of the window and of the name plate on the frame.
const _FACE_AT := Vector3(0.0, 0.37, 0.12)
const _FACE_WIDE := 1.66
const _NAME_AT := Vector3(0.0, -0.98, 0.15)
const _NAME_ROOM := Vector2(1.62, 0.44)
const _NAME_TALL := 0.27
const _FONT := 96

var _slug := ""
var _block := 0
var _per_row := 4


## Call after the room is built. Rooms no Toon has saved look the way they always did.
static func hang(room: Node3D, zone: int) -> void:
	var row := _DOOR.record(zone)
	var slug := _DOOR.street_slug(int(row.get("street", 0)))
	if slug == "":
		return
	var wall: Node3D = load("res://scenes/interiors/rescue_plaque.gd").new()
	wall.name = "RescuePlaques"
	wall.set("_slug", slug)
	wall.set("_block", int(row.get("block", 0)))
	var spots: Variant = JSON.parse_string(FileAccess.get_file_as_string(_SPOTS))
	if spots is Dictionary and (spots as Dictionary).has(str(zone)):
		var at: Array = spots[str(zone)]
		wall.position = Vector3(at[0], at[1], at[2])
		wall.rotation_degrees.y = float(at[3])
		wall.scale = Vector3.ONE * float(at[5])
		wall.set("_per_row", int(at[4]))
		room.add_child(wall)
		return
	var spot := room.find_child("trophy_origin", true, false) as Node3D
	if spot == null:
		wall.free()
		return
	# The room's own up is Z.
	wall.rotation_degrees.x = 90.0
	spot.add_child(wall)


func _ready() -> void:
	var net := ToonNet.live()
	if net != null:
		net.state_changed.connect(_on_state)
	ToonNet.ask_rescue(_slug, _block)


func _on_state(channel: String) -> void:
	if channel == _PLATOON.rescue_channel(ToonNet.district_id(), _slug, _block):
		show_rows(ToonNet.latest(channel).get("rows", []))


## Rows are [avatar id, name, look].
func show_rows(rows: Array) -> void:
	for old: Node in get_children():
		old.queue_free()
	var lines := ceili(float(rows.size()) / float(_per_row))
	for index: int in rows.size():
		var savior: Array = rows[index]
		var plaque := _FRAME.instantiate() as Node3D
		var line := floori(float(index) / float(_per_row))
		var beside := mini(rows.size() - line * _per_row, _per_row)
		plaque.position.x = (float(index - line * _per_row) - float(beside - 1) * 0.5) * _APART
		plaque.position.y = (float(lines - 1) * 0.5 - float(line)) * _DOWN
		add_child(plaque)
		_write(plaque, String(savior[1]))
		var look: Dictionary = savior[2] if savior.size() > 2 and savior[2] is Dictionary else {}
		_paint(plaque, look)


func _write(plaque: Node3D, text: String) -> void:
	var label := Label3D.new()
	label.font = _GUI.font()
	label.font_size = _FONT
	label.outline_size = 0
	label.modulate = Color(0.16, 0.09, 0.05)
	label.double_sided = false
	label.position = _NAME_AT
	label.text = text
	var words := text.split(" ", false)
	var size := _NAME_TALL
	var best := _size_for(label.font, [text])
	# A name with several words goes on two lines when that lets it be bigger.
	for cut: int in range(1, words.size()):
		var lines := [" ".join(words.slice(0, cut)), " ".join(words.slice(cut))]
		var fits := _size_for(label.font, lines)
		if fits > best:
			best = fits
			label.text = "\n".join(lines)
	label.pixel_size = minf(size, best) / _FONT
	label.line_spacing = -0.12 * _FONT
	plaque.add_child(label)


func _size_for(font: Font, lines: Array) -> float:
	var wide := 0.01
	for line: String in lines:
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _FONT).x / _FONT)
	return minf(_NAME_ROOM.x / wide, _NAME_ROOM.y / (1.15 * float(lines.size())))


## A plaque from before looks were kept has a gold star in the window.
func _paint(plaque: Node3D, look: Dictionary) -> void:
	var picture: Texture2D = _STAR
	var wide := 1.1
	if look.get("style") is Dictionary and not (look["style"] as Dictionary).is_empty():
		picture = await _portrait(look)
		wide = _FACE_WIDE
		if picture == null or not is_instance_valid(plaque):
			return
	var shadow := _card(picture, wide, Color(0.05, 0.12, 0.30, 0.32))
	shadow.position = _FACE_AT + Vector3(0.05, -0.05, -0.02)
	plaque.add_child(shadow)
	var face := _card(picture, wide, Color.WHITE)
	face.position = _FACE_AT
	face.render_priority = 1
	plaque.add_child(face)


func _card(picture: Texture2D, wide: float, tint: Color) -> Sprite3D:
	var card := Sprite3D.new()
	card.texture = picture
	card.pixel_size = wide / float(picture.get_width())
	card.modulate = tint
	card.shaded = false
	card.double_sided = false
	card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return card


func _portrait(look: Dictionary) -> Texture2D:
	var made: Dictionary = _FACES.stage(Vector2i(_PIXELS, _PIXELS))
	var view: SubViewport = made["view"]
	add_child(view)
	var worn: Dictionary = look["worn"] if look.get("worn") is Dictionary else {}
	var toon: ToonActor = _FACES.pose(view, ToonStyle.from_dict(look["style"]), worn)
	await get_tree().process_frame
	if not is_instance_valid(toon):
		return null
	_FACES.aim(toon, made["camera"])
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for frame: int in 2:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(view):
		return null
	var image := view.get_texture().get_image()
	view.queue_free()
	if image == null or image.is_empty():
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
