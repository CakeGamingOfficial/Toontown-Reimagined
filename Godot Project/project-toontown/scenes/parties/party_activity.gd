extends Node3D

## What every party activity shares: the toon it holds, the sounds, the score at
## the top of the screen, and letting go of the toon at the end.
##
## The toon has two parts. The body is what moves through the party. The actor
## stands inside it and plays the clips.

signal finished(base_beans: int, message: String)

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _BEAN_COLORS: Array[Color] = [
	Color(0.95, 0.25, 0.3), Color(0.25, 0.8, 0.3), Color(0.3, 0.55, 1.0),
	Color(1.0, 0.85, 0.2), Color(1.0, 0.55, 0.15), Color(0.8, 0.4, 0.95),
]

var body: CharacterBody3D
var actor: ToonActor
var keeper: Node
var origin := Vector3.ZERO
var book: Dictionary = {}
var act_id := 0
## The record this activity shares with everyone at the party.
var spot := ""
var board: Node
var _silent := 0.0
var _name_book: Dictionary = {}
var heading := 0.0
var over := false
var _layer_was := 1
var _held := false
var _title: Label
var _score: Label
var _clock: Label
var _hint: Label
var _hint_left := 9.0
var _esc_was := true


func setup(player: CharacterBody3D, at: Vector3, party: Dictionary) -> void:
	body = player
	origin = at
	book = party
	act_id = int(get_meta("act_id", 0))
	global_position = at
	for child in body.get_children():
		if child is ToonActor:
			actor = child
			break
	var host := body.get_parent()
	keeper = host.get_node_or_null("PlaygroundToon") if host != null else null
	if keeper != null:
		heading = float(keeper.get("_heading"))
	_layer_was = body.collision_layer
	body.collision_layer = 0
	body.velocity = Vector3.ZERO
	_held = true
	spot = String(get_meta("spot", ""))
	board = preload("res://scenes/parties/party_board.gd").board()
	if board != null:
		board.connect("heard", _heard_any)
	_build_hud()
	begin()


## Overridden by each activity.
func begin() -> void:
	pass


## Overridden by each activity. Leaving early keeps what was earned so far.
func leave_early() -> void:
	done(0, "")


func holds_camera() -> bool:
	return not over


func aim(_camera: Camera3D) -> void:
	pass


## True once, on the frame the player asks to leave.
func wants_out(delta: float) -> bool:
	if _hint_left > 0.0:
		_hint_left -= delta
		_hint.modulate.a = clampf(_hint_left, 0.0, 1.0)
	var esc := Input.is_physical_key_pressed(KEY_ESCAPE) or Keybinds.pad_held("cancel")
	var fresh := esc and not _esc_was
	_esc_was = esc
	return fresh


func stick() -> Vector2:
	var move := Vector2.ZERO
	if Keybinds.held("left") or Input.is_physical_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Keybinds.held("right") or Input.is_physical_key_pressed(KEY_RIGHT):
		move.x += 1.0
	if Keybinds.held("forward") or Input.is_physical_key_pressed(KEY_UP):
		move.y += 1.0
	if Keybinds.held("back") or Input.is_physical_key_pressed(KEY_DOWN):
		move.y -= 1.0
	return move


func pressing() -> bool:
	return Keybinds.held("jump") or Input.is_physical_key_pressed(KEY_SPACE)


## Puts the toon somewhere, facing a heading. 0 looks away from the camera.
func stand(at: Vector3, facing: float) -> void:
	heading = facing
	body.global_position = at
	body.velocity = Vector3.ZERO
	if actor != null and not actor.has_meta("party_tilt"):
		actor.rotation_degrees = Vector3(-90.0, wrapf(facing, -180.0, 180.0), 0.0)


static func heading_of(way: Vector3) -> float:
	return rad_to_deg(atan2(-way.x, -way.z))


## The clip on this screen, and the one everybody else sees.
func pace(speed: float, jumping: bool, delta: float, clip: String = "") -> void:
	if actor == null:
		return
	if clip == "" or clip == "swim":
		actor.set_locomotion(speed, false, jumping, delta)
	if keeper != null and keeper.has_method("party_pose"):
		keeper.call("party_pose", heading, speed, jumping, clip)


func done(beans: int, message: String) -> void:
	if over:
		return
	let_go()
	finished.emit(beans, message)
	queue_free()


## The party ended, or the toon left, in the middle of a round.
func let_go() -> void:
	if not over and board != null:
		tell("quit")
	over = true
	if not _held:
		return
	_held = false
	if body == null or not is_instance_valid(body):
		return
	body.collision_layer = _layer_was
	body.velocity = Vector3.ZERO
	if actor != null:
		actor.release_pose()
		actor.set_swimming(false)
		actor.clear_gesture()
		actor.rotation_degrees = Vector3(-90.0, wrapf(heading, -180.0, 180.0), 0.0)


func _exit_tree() -> void:
	let_go()


# ---- Everyone else ----------------------------------------------------------


func state() -> Dictionary:
	return board.call("seen", spot) if board != null else {}


func tell(kind: String, data: Dictionary = {}, fast: bool = false) -> void:
	if board != null:
		board.call("tell", spot, kind, data, fast)


func _heard_any(where: String, kind: String, data: Dictionary) -> void:
	if where == spot and not over:
		on_heard(kind, data)


## Overridden by each activity.
func on_heard(kind: String, _data: Dictionary) -> void:
	if kind == "busy":
		done(0, "A round is already going. Try again in a minute!")
	elif kind == "full":
		done(0, "That side is full. Try the other side!")


## The party board did not answer, so there is no round to wait for.
func gone_quiet(delta: float) -> bool:
	if not state().is_empty():
		_silent = 0.0
		return false
	_silent += delta
	if _silent > 6.0:
		done(0, "Nobody answered. Please try again in a moment.")
	return true


func waiting_line() -> String:
	var here := state()
	var count := (here.get("who", {}) as Dictionary).size()
	var left := maxi(int(ceil(float(here.get("until", 0.0)) - ToonNet.now())), 0)
	return "Starting in %d...     %s" % [left, "Just you so far" if count <= 1 else "%d Toons" % count]


func actor_of(peer: int) -> ToonActor:
	if peer == ToonNet.peer_id():
		return actor
	var others: Variant = keeper.get("_remotes") if keeper != null else null
	if others == null or not is_instance_valid(others):
		return null
	return others.call("actor_for", peer)


func name_of(peer: int) -> String:
	if not _name_book.has(peer):
		_name_book[peer] = String(ToonNet.latest("toon:%d" % peer).get("name", "A Toon"))
	return _name_book[peer]


# ---- Screen -----------------------------------------------------------------


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	_title = _line(layer)
	_score = _line(layer)
	_clock = _line(layer)
	_hint = _line(layer)
	get_viewport().size_changed.connect(_lay_out)
	_lay_out()


func _line(layer: CanvasLayer) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)
	return label


func _lay_out() -> void:
	if not is_inside_tree() or _title == null:
		return
	var view := get_viewport().get_visible_rect().size
	var px := maxi(int(view.y * 0.05), 14)
	_GUI.style_sign(_title, Color(1.0, 0.9, 0.3), px, Color(0.1, 0.1, 0.35), maxi(px / 7, 2))
	_GUI.place(_title, view, 0.0, 0.9, 2.0, 0.14)
	_GUI.style_label(_score, Color.WHITE, int(px * 0.9), Color(0.1, 0.1, 0.35), maxi(px / 7, 2))
	_GUI.place(_score, view, 0.0, 0.76, 2.0, 0.12)
	_GUI.style_sign(_clock, Color.WHITE, int(px * 1.2), Color(0.1, 0.1, 0.35), maxi(px / 7, 2))
	_GUI.place(_clock, view, 0.95, 0.88, 0.5, 0.16)
	_GUI.style_label(_hint, Color(1.0, 1.0, 0.8), int(px * 0.7), Color(0.1, 0.1, 0.35), maxi(px / 9, 2))
	_GUI.place(_hint, view, 0.0, -0.72, 2.4, 0.2)


func show_title(text: String, hint: String) -> void:
	_title.text = text
	_hint.text = hint
	_hint_left = 9.0


func show_score(text: String) -> void:
	_score.text = text


func show_clock(left: float) -> void:
	var whole := maxi(int(ceil(left)), 0)
	_clock.text = "%d:%02d" % [whole / 60, whole % 60]


# ---- Props ------------------------------------------------------------------


func sound(path: String, volume: float = 1.0) -> void:
	var stream := ToonAudio.stream(path if path.begins_with("res://") else "res://assets/audio/sfx/%s.ogg" % path)
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	player.volume_db = linear_to_db(maxf(volume, 0.001))
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func prop(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	return packed.instantiate() as Node3D if packed != null else null


## A jellybean lying on its side.
func bean(color: Color, size: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = size * 0.55
	mesh.height = size * 2.0
	node.mesh = mesh
	node.material_override = _paint(color)
	node.rotation_degrees.z = 65.0
	return node


func _paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.25
	paint.emission_enabled = true
	paint.emission = color * 0.12
	return paint


func shadow(size: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = Vector2(size, size)
	node.mesh = quad
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0, 0, 0, 0.55)
	paint.albedo_texture = load("res://assets/neighborhoods/toontown_central/props/drop_shadow.png")
	node.material_override = paint
	return node


func suit_row(code: String) -> Dictionary:
	for item in CogCatalog.cog_rows():
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			return (item as Dictionary).duplicate()
	return {"code": code, "name": code, "dept": "c", "body": "c", "height": 4.0}
