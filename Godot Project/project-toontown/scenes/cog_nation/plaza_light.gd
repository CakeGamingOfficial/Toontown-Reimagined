extends Node3D

## The light that sweeps the plaza of the Cog Nation city, from an eye high up on Chairman Tower.
## light_watch.gd on the server says who it caught. Then it turns red, stays on that Toon for a
## moment, and a Cog flies in to check their papers.

const _WATCH := preload("res://scenes/cog_nation/light_watch.gd")
## Where the light comes from, in the city.
const _EYE := Vector3(0.0, 470.0, 30.0)
const _ALARM := "res://assets/audio/CHQ_GOON_tractor_beam_alarmed.ogg"
const _CALM := Color(1.0, 0.94, 0.72)
const _ANGRY := Color(1.0, 0.16, 0.1)
## How long the light takes to come to a Toon it caught, and to go back to its round.
const _TURN := 0.35
const _BACK := 1.6
const _SHOUTS: Array[String] = ["PAPERS, PLEASE!", "TOON ON THE PLAZA!", "YOU ARE NOT ON THE LIST!", "WHERE IS YOUR BADGE?"]

var _beam: MeshInstance3D
var _pool: MeshInstance3D
var _glow: StandardMaterial3D
var _shine: StandardMaterial3D
var _told := 0.0
var _shout: Label
var _voice: AudioStreamPlayer
var _said := 0.0


func _ready() -> void:
	_glow = _paint(_wash())
	var cone := CylinderMesh.new()
	# One long and one wide, so that the node's own size says how big the beam is.
	cone.height = 1.0
	cone.top_radius = 1.0
	cone.bottom_radius = 0.06
	cone.radial_segments = 32
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = _glow
	_beam = _piece("Beam", cone)
	_shine = _paint(_disc())
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 2.0
	flat.material = _shine
	_pool = _piece("Pool", flat)
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_shout = Label.new()
	_shout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shout.visible = false
	layer.add_child(_shout)
	_voice = ToonAudio.effect_player()
	_voice.stream = ToonAudio.stream(_ALARM)
	add_child(_voice)
	# What happened before this Toon came is over.
	_told = float(ToonNet.latest(_WATCH.channel(ToonNet.district_id())).get("at", 0.0))


func _process(delta: float) -> void:
	var now := ToonNet.now()
	var at := _WATCH.spot(now)
	var caught := ToonNet.latest(_WATCH.channel(ToonNet.district_id()))
	var since := now - float(caught.get("at", -INF))
	var anger := 0.0
	if since >= -1.0 and since < _WATCH.HOLD + _BACK:
		anger = smoothstep(0.0, _TURN, since) * (1.0 - smoothstep(_WATCH.HOLD, _WATCH.HOLD + _BACK, since))
		at = at.lerp(Vector2(float(caught["x"]), float(caught["z"])), anger)
	if caught.has("at") and float(caught["at"]) > _told:
		_told = float(caught["at"])
		if int(caught.get("id", 0)) == ToonNet.peer_id() and since < _WATCH.HOLD:
			_call_out()
	var ink := _CALM.lerp(_ANGRY, anger)
	_glow.albedo_color = Color(ink, 0.62 + 0.1 * anger)
	_shine.albedo_color = Color(ink, 0.55 + 0.25 * anger * (0.5 + 0.5 * sin(now * 14.0)))
	_aim(Vector3(at.x, 0.0, at.y))
	_said -= delta
	_shout.visible = _said > 0.0
	if _shout.visible:
		_shout.modulate.a = clampf(_said / 0.5, 0.0, 1.0)


func _aim(at: Vector3) -> void:
	_pool.position = at + Vector3(0.0, 0.32, 0.0)
	_pool.scale = Vector3(_WATCH.REACH, 1.0, _WATCH.REACH)
	var along := at - _EYE
	var up := along.normalized()
	var side := up.cross(Vector3.FORWARD).normalized()
	_beam.transform = Transform3D(Basis(side * _WATCH.REACH, along, side.cross(up) * _WATCH.REACH), _EYE + along * 0.5)


func _call_out() -> void:
	var view := get_viewport().get_visible_rect().size
	var px := maxi(int(view.y * 0.06), 18)
	ToonGui.style_label(_shout, Color(1.0, 0.3, 0.22), px, Color(0.12, 0.04, 0.06), maxi(px / 5, 4))
	_shout.add_theme_font_override("font", ToonGui.suit_font())
	_shout.text = _SHOUTS.pick_random()
	_shout.offset_top = view.y * 0.2
	_said = 2.6
	_voice.play()


func _piece(title: String, mesh: Mesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = title
	piece.mesh = mesh
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece


func _paint(look: Texture2D) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_texture = look
	return paint


## Bright at the eye and thin at the ground, so that the Toons in it can still see.
func _wash() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 0.5])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.34), Color(1, 1, 1, 1.0)])
	var look := GradientTexture2D.new()
	look.gradient = fade
	look.fill_from = Vector2.ZERO
	look.fill_to = Vector2(0.0, 1.0)
	look.width = 4
	look.height = 128
	return look


func _disc() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.86, 0.9, 0.97, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.45), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.0)])
	var look := GradientTexture2D.new()
	look.gradient = fade
	look.fill = GradientTexture2D.FILL_RADIAL
	look.fill_from = Vector2(0.5, 0.5)
	look.fill_to = Vector2(1.0, 0.5)
	look.width = 256
	look.height = 256
	return look
