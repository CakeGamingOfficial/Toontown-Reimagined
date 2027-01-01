extends RefCounted

## What the Toons see when a Cog Stronghold is beaten. The big head over the lift goes dark,
## sags off its bolts and hangs there, and a banner drops down over it with the good news.
##
## props is the "win" list of deep_offices.gd: the banner.

const _USUAL := preload("res://scenes/buildings/night_win.gd")
const _BITS := preload("res://scenes/buildings/damp_win.gd")
const _SFX := "res://assets/audio/sfx/"
const _SAGS := 0.7
const _BANNER := 2.0
const _WORDS := "OUT OF\nORDER"


static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, _delta: float) -> void:
	var at := room.global_position
	var head := room.find_child("Head", true, false) as Node3D
	var eyes := room.find_child("Eyes", true, false) as MeshInstance3D
	var banner := props[0]
	if _USUAL._once(banner, "dark", age >= 0.25, "res://assets/audio/battle/ENC_cogfall_apart.ogg") and eyes != null:
		_put_out(eyes)
	if _USUAL._once(banner, "sag", age >= _SAGS, "res://assets/audio/battle/AA_drop_bigweight.ogg"):
		_BITS._confetti(room, at + Vector3(0.0, 1.0, -9.0))
	var sag := clampf((age - _SAGS) / 0.35, 0.0, 1.0)
	var into := maxf(age - _SAGS - 0.35, 0.0)
	var tilt := 0.13 * sag * sag + 0.05 * exp(-into * 2.2) * sin(into * 9.0)
	for part: Node3D in [head, eyes]:
		if part != null:
			# It turns about the bolts on its right, which still hold.
			var pin := Vector3(25.0, 26.0, 0.0)
			var turn := Basis(Vector3.BACK, tilt)
			part.transform = Transform3D(turn, pin - turn * pin + Vector3(0.0, 0.0, 0.6 * sag))
	if banner.get_child_count() > 0 and _USUAL._once(banner, "words", true, ""):
		_write(banner)
	var fall := clampf((age - _BANNER) / 0.7, 0.0, 1.0)
	var after := maxf(age - _BANNER - 0.7, 0.0)
	var bob := exp(-after * 3.0) * sin(after * 13.0) * 0.7
	banner.visible = fall > 0.0
	banner.global_transform = Transform3D(Basis(Vector3.BACK, -0.05 + 0.05 * exp(-after * 0.8) * cos(after * 4.0)), at + Vector3(0.0, lerpf(44.0, 19.5, fall * fall) + bob, -27.0))
	_USUAL._once(banner, "win", age >= _BANNER, _SFX + "MG_pairing_all_matched.ogg")
	_USUAL._once(banner, "cheer", age >= _BANNER + 0.3, _SFX + "KART_Applause_3.ogg")
	camera.global_position = at + Vector3(2.5 - age * 0.4, 6.5, 23.0 - age * 0.3)
	camera.look_at(at + Vector3(0.0, 13.0, -28.0), Vector3.UP)
	camera.fov = 62.0


static func _put_out(eyes: MeshInstance3D) -> void:
	for index: int in eyes.mesh.get_surface_count():
		var paint := eyes.mesh.surface_get_material(index).duplicate() as StandardMaterial3D
		paint.albedo_color = Color(0.22, 0.2, 0.24)
		eyes.set_surface_override_material(index, paint)


static func _write(banner: Node3D) -> void:
	var label := Label3D.new()
	label.text = _WORDS
	label.font = ToonGui.suit_font()
	label.font_size = 96
	label.outline_size = 0
	label.modulate = Color(0.75, 0.16, 0.12)
	label.shaded = false
	label.line_spacing = -18.0
	label.pixel_size = 0.036
	label.position = Vector3(0.0, 0.0, 0.5)
	banner.add_child(label)
