extends SceneTree

## Enlarges the pictures the landmark tunnels keep from the original: Goofy,
## Chip, Dale and the golf sign. The edge of each is redrawn so it stays clean.
##
##     godot --headless --path . -s res://tools/sharpen_tunnel_art.gd

const _TIMES := 4
const _OUT := "res://assets/tunnels/%s.png"


func _initialize() -> void:
	_make("res://assets/neighborhoods/toontown_central/toontown_central.glb", "linktunnel_gs_8000*", "polySurface4*", 2, "art_goofy")
	_make("res://assets/neighborhoods/acorn_acres/acorn_acres.glb", "chip_dale_entrance*", "Dale*", 0, "art_golfers")
	_make("res://assets/neighborhoods/acorn_acres/acorn_acres.glb", "front_building*", "sign*", 0, "art_golf_sign")
	quit()


func _make(scene: String, holder: String, part: String, surface: int, to: String) -> void:
	var place := (load(scene) as PackedScene).instantiate()
	var card := place.find_child(holder, true, false).find_child(part, true, false) as MeshInstance3D
	var picture := (card.get_active_material(surface) as BaseMaterial3D).albedo_texture.get_image()
	if picture.is_compressed():
		picture.decompress()
	picture.convert(Image.FORMAT_RGBA8)
	picture.clear_mipmaps()
	picture.fix_alpha_edges()
	picture.resize(picture.get_width() * _TIMES, picture.get_height() * _TIMES, Image.INTERPOLATE_LANCZOS)
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			var ink := picture.get_pixel(x, y)
			ink.a = smoothstep(0.32, 0.68, ink.a)
			picture.set_pixel(x, y, ink)
	picture.save_png(ProjectSettings.globalize_path(_OUT % to))
	print(to, " ", picture.get_size())
	place.free()
