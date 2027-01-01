extends RefCounted

## Help for players who can't tell some colors apart. A filter over the whole game moves those
## colors further from each other, and symbols say what a color says. Both are in the Options.

const FILTERS: PackedStringArray = ["off", "protan", "deutan", "tritan"]
const NAMES: PackedStringArray = ["Off", "Red-Weak", "Green-Weak", "Blue-Weak"]
const _SHADER := preload("res://scenes/gui/color_help.gdshader")
const _FILE := "user://color_help.cfg"
const _LAYER := 127

static var _ready := false
static var _filter := 0
static var _marks := false


static func filter() -> int:
	_ensure()
	return _filter


static func set_filter(which: int) -> void:
	_ensure()
	_filter = clampi(which, 0, FILTERS.size() - 1)
	_save()
	apply()


## Whether a symbol goes with every color that means something.
static func marks() -> bool:
	_ensure()
	return _marks


static func set_marks(on: bool) -> void:
	_ensure()
	_marks = on
	_save()


## Good, worse, bad and very bad, for a light that goes from green to red.
static func health_mark(step: int) -> String:
	return ["+", "-", "!", "X"][clampi(step, 0, 3)]


## A letter in the middle of something flat, if symbols are on.
static func draw_mark(on: CanvasItem, words: String, middle: Vector2, px: int) -> void:
	if not marks() or px < 4 or words == "":
		return
	var font := ToonGui.font()
	var size := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var from := middle + Vector2(-size.x * 0.5, font.get_ascent(px) - size.y * 0.5)
	on.draw_string_outline(font, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(px / 4, 2), Color.WHITE)
	on.draw_string(font, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0.08, 0.08, 0.14))


## The same on something in the world. It is made the first time and kept on its parent.
static func hang_mark(on: Node3D, words: String, at: Transform3D, tall: float) -> void:
	var sign_node := on.get_node_or_null("ColorMark") as Label3D
	if not marks() or words == "":
		if sign_node != null:
			sign_node.visible = false
		return
	if sign_node == null:
		sign_node = Label3D.new()
		sign_node.name = "ColorMark"
		sign_node.font = ToonGui.font()
		sign_node.font_size = 96
		sign_node.outline_size = 24
		sign_node.modulate = Color(0.08, 0.08, 0.14)
		sign_node.outline_modulate = Color.WHITE
		sign_node.shaded = false
		sign_node.double_sided = true
		sign_node.render_priority = 12
		sign_node.outline_render_priority = 11
		on.add_child(sign_node)
	sign_node.transform = at
	sign_node.pixel_size = tall / 96.0
	sign_node.text = words
	sign_node.visible = true


## A sign that always faces the player and shows through what it is on. Without a size, it is
## as big as what it hangs on.
static func crown_mark(on: Node3D, words: String, tall := 0.0, at := Vector3.INF) -> void:
	if not marks() or words == "":
		hang_mark(on, "", Transform3D.IDENTITY, 1.0)
		return
	var box := AABB()
	if tall <= 0.0 or at == Vector3.INF:
		for item: Node in on.find_children("*", "MeshInstance3D", true, false):
			var place := Transform3D.IDENTITY
			var part: Node = item
			while part != on and part is Node3D:
				place = (part as Node3D).transform * place
				part = part.get_parent()
			var room := place * (item as MeshInstance3D).get_aabb()
			box = room if box.size == Vector3.ZERO else box.merge(room)
		if on is MeshInstance3D and box.size == Vector3.ZERO:
			box = (on as MeshInstance3D).get_aabb()
	hang_mark(on, words, Transform3D(Basis.IDENTITY, box.get_center() if at == Vector3.INF else at), tall if tall > 0.0 else maxf(box.size.y, box.size.x) * 0.75)
	var sign_node := on.get_node("ColorMark") as Label3D
	sign_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_node.no_depth_test = true


## Puts the filter over the game, or takes it away.
static func apply() -> void:
	_ensure()
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or DisplayServer.get_name() == "headless":
		return
	var pane := tree.root.get_node_or_null("ColorHelp") as CanvasLayer
	if _filter == 0:
		if pane != null:
			pane.visible = false
		return
	if pane == null:
		pane = CanvasLayer.new()
		pane.name = "ColorHelp"
		pane.layer = _LAYER
		var glass := ColorRect.new()
		glass.name = "Glass"
		glass.set_anchors_preset(Control.PRESET_FULL_RECT)
		glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glass.material = ShaderMaterial.new()
		(glass.material as ShaderMaterial).shader = _SHADER
		pane.add_child(glass)
		tree.root.add_child.call_deferred(pane)
	pane.visible = true
	((pane.get_node("Glass") as ColorRect).material as ShaderMaterial).set_shader_parameter("kind", _filter)


static func _ensure() -> void:
	if _ready:
		return
	_ready = true
	var config := ConfigFile.new()
	if config.load(_FILE) != OK:
		return
	_filter = maxi(FILTERS.find(String(config.get_value("color", "filter", "off"))), 0)
	_marks = bool(config.get_value("color", "marks", false))


static func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("color", "filter", FILTERS[_filter])
	config.set_value("color", "marks", _marks)
	config.save(_FILE)
