class_name ToonGui
extends RefCounted

## Shared sign-font styling and aspect2d placement. One aspect unit is half
## the window height, matching Panda's aspect2d.

static var _font: Font
static var _suit: Font
static var _sign: Font


static func font() -> Font:
	# ImpressBT.ttf is the toon font. Toon and NPC nametags use it.
	if _font == null:
		_font = load("res://assets/toons/fonts/ImpressBT.ttf")
	return _font


static func suit_font() -> Font:
	# vtRemingtonPortable.ttf is the suit font. Cog nametags use it.
	if _suit == null:
		_suit = load("res://assets/toons/fonts/vtRemingtonPortable.ttf")
	return _suit


static func sign_font() -> Font:
	# MickeyFont.bam is a glyph atlas, not a TrueType file.
	if _sign == null:
		_sign = _load_sign_font()
	return _sign


static func _load_sign_font() -> FontFile:
	var description: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/toons/fonts/mickey_font.json"))
	var image := (preload("res://assets/toons/fonts/mickey_font.png") as Texture2D).get_image()
	var px := int(description["size"])
	var the_sign := FontFile.new()
	the_sign.allow_system_fallback = false
	# The atlas is authored at one pixel size. Labels ask for other sizes,
	# and Godot only finds these glyphs when that size is the fixed size.
	the_sign.fixed_size = px
	the_sign.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	var cache := Vector2i(px, 0)
	the_sign.set_texture_image(0, cache, 0, image)
	the_sign.set_cache_ascent(0, px, float(description["ascent"]))
	the_sign.set_cache_descent(0, px, float(description["descent"]))
	for item in description["glyphs"]:
		var glyph: Dictionary = item
		var code := int(glyph["cp"])
		var uv: Array = glyph["uv"]
		the_sign.set_glyph_advance(0, px, code, Vector2(float(glyph["advance"]), 0.0))
		the_sign.set_glyph_offset(0, cache, code, Vector2(float(glyph["ox"]), float(glyph["oy"])))
		the_sign.set_glyph_size(0, cache, code, Vector2(float(glyph["w"]), float(glyph["h"])))
		the_sign.set_glyph_uv_rect(0, cache, code, Rect2(float(uv[0]), float(uv[1]), float(uv[2]), float(uv[3])))
		the_sign.set_glyph_texture_idx(0, cache, code, 0)
	return the_sign


static func style_title(label: Label, color: Color, px: int) -> void:
	# Screen titles use the Mickey sign font.
	style_sign(label, color, px, Color(0, 0, 0), maxi(int(round(px * 0.16)), 2))


static func style_sign(label: Label, color: Color, px: int, outline: Color, outline_px: int) -> void:
	label.add_theme_font_override("font", sign_font())
	label.add_theme_font_size_override("font_size", maxi(px, 1))
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", outline)
	label.add_theme_constant_override("outline_size", maxi(outline_px, 0))


static func style_label(label: Label, color: Color, px: int, outline: Color, outline_px: int) -> void:
	# Each override makes the label work its text out again, even when nothing
	# changed, and a page of settings has a hundred of them.
	if _styled(label, color, maxi(px, 1), outline, maxi(outline_px, 0)):
		return
	label.add_theme_font_override("font", font())
	label.add_theme_font_size_override("font_size", maxi(px, 1))
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", outline)
	label.add_theme_constant_override("outline_size", maxi(outline_px, 0))


static func _styled(label: Label, color: Color, px: int, outline: Color, outline_px: int) -> bool:
	for color_name: String in ["font_color", "font_outline_color"]:
		if not label.has_theme_color_override(color_name):
			return false
	if not label.has_theme_font_override("font") or not label.has_theme_font_size_override("font_size") or not label.has_theme_constant_override("outline_size"):
		return false
	if label.get_theme_font("font") != font() or label.get_theme_font_size("font_size") != px:
		return false
	if label.get_theme_color("font_color") != color or label.get_theme_color("font_outline_color") != outline:
		return false
	return label.get_theme_constant("outline_size") == outline_px


## Drawn in the button's own pixels. The 2003 quit-button picture is not used.
## shade 0 is the yellow pill, 1 is the blue rollover, 2 is pressed.
## marked darkens the rim so a selected tab stays yellow.
const _PILL_SHADER := "shader_type canvas_item;
uniform vec2 quad_size = vec2(200.0, 40.0);
uniform float shade = 0.0;
uniform float marked = 0.0;
void fragment() {
	vec2 size = max(quad_size, vec2(4.0, 4.0));
	vec2 p = UV * size;
	float radius = min(size.x, size.y) * 0.5;
	vec2 center = size * 0.5;
	vec2 box = vec2(max(center.x - radius, 0.0), max(center.y - radius, 0.0));
	vec2 q = abs(p - center) - box;
	float dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	float alpha = clamp(0.5 - dist, 0.0, 1.0);
	float t = clamp(p.y / size.y, 0.0, 1.0);
	vec3 fill = mix(vec3(1.0, 0.92, 0.28), vec3(0.98, 0.78, 0.05), t);
	vec3 rim = vec3(0.62, 0.42, 0.0);
	if (shade > 0.5 && shade < 1.5) {
		fill = mix(vec3(0.62, 0.90, 1.0), vec3(0.12, 0.58, 0.90), t);
		rim = vec3(0.04, 0.28, 0.52);
	} else if (shade > 1.5) {
		fill = mix(vec3(0.86, 0.62, 0.02), vec3(1.0, 0.86, 0.16), t);
		rim = vec3(0.48, 0.30, 0.0);
	}
	if (marked > 0.5) {
		rim = vec3(0.38, 0.22, 0.0);
	}
	float edge = clamp(size.y * 0.075, 1.6, 4.0);
	// A shine along the top half, a darker lip at the foot, then the ink line.
	float inside = -dist - edge;
	float shine = (1.0 - smoothstep(0.12, 0.46, t)) * smoothstep(0.0, 2.0, inside - size.y * 0.05);
	fill = mix(fill, vec3(1.0), shine * 0.6);
	fill = mix(fill, rim, smoothstep(0.74, 1.0, t) * 0.4);
	vec3 col = mix(fill, vec3(0.16, 0.12, 0.3), smoothstep(-edge - 0.6, -edge + 0.6, dist));
	if (marked > 0.5) {
		col = mix(col, vec3(1.0), smoothstep(-edge * 2.0, -edge * 1.7, dist) * (1.0 - smoothstep(-edge - 0.6, -edge + 0.6, dist)));
	}
	COLOR = vec4(col, alpha) * COLOR;
}
"
static var _pill_shader: Shader
static var _pill_blank: Texture2D


static func _blank_pill() -> Texture2D:
	if _pill_blank == null:
		var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_pill_blank = ImageTexture.create_from_image(image)
	return _pill_blank


static func pill_art(button: CanvasItem) -> void:
	if _pill_shader == null:
		_pill_shader = Shader.new()
		_pill_shader.code = _PILL_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _pill_shader
	button.material = mat
	var painted := button as TextureButton
	if painted != null:
		var blank := _blank_pill()
		painted.texture_normal = blank
		painted.texture_pressed = blank
		painted.texture_hover = blank
		painted.texture_disabled = blank
		painted.ignore_texture_size = true
		painted.stretch_mode = TextureButton.STRETCH_SCALE
	var control := button as Control
	if control == null:
		return
	if not bool(control.get_meta("pill_ready", false)):
		control.set_meta("pill_ready", true)
		control.resized.connect(_pill_fit.bind(control))
		var press := button as BaseButton
		if press != null:
			press.mouse_entered.connect(_pill_shade.bind(press, 1.0))
			press.mouse_exited.connect(_pill_shade.bind(press, 0.0))
			press.button_down.connect(_pill_shade.bind(press, 2.0))
			press.button_up.connect(_pill_release.bind(press))
	_pill_fit(control)


static func pill_fit(button: Control) -> void:
	_pill_fit(button)


static func _pill_fit(control: Control) -> void:
	var mat := control.material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("quad_size", control.size)


static func pill_mark(button: CanvasItem, marked: bool) -> void:
	var mat := button.material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("marked", 1.0 if marked else 0.0)


static func _pill_shade(button: BaseButton, shade: float) -> void:
	var mat := button.material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("shade", shade)


static func _pill_release(button: BaseButton) -> void:
	_pill_shade(button, 1.0 if button.is_hovered() else 0.0)


## NametagGroup chat wordwrap. TextNode breaks a line after this many font
## heights, and a shorter line stays on one row so the balloon hugs the words.
const CHAT_WORDWRAP := 10.0


static func wrap_words(the_font: Font, text: String, px: int, budget: float) -> String:
	if the_font == null or text.is_empty():
		return text
	var size := maxi(px, 1)
	var lines: PackedStringArray = []
	for source in text.split("\n", false):
		var line := ""
		for word in source.split(" ", false):
			var trial := word if line.is_empty() else "%s %s" % [line, word]
			if the_font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > budget and not line.is_empty():
				lines.append(line)
				line = word
			else:
				line = trial
		if not line.is_empty():
			lines.append(line)
	return "\n".join(lines)


static func wrap_speech(the_font: Font, text: String, px: int) -> String:
	var face := the_font if the_font != null else font()
	var size := maxi(px, 1)
	return wrap_words(face, text, size, float(size) * CHAT_WORDWRAP)


## Pre-wrap, then turn autowrap off. A Label that wraps inside a balloon
## sized to its own minimum collapses to a few pixels and stacks one word
## under the next.
## Shrinks the letters until the longest line fits the width.
static func fit_width(label: Label, px: int, width: float) -> void:
	var face := label.get_theme_font("font")
	var widest := 0.0
	for line: String in label.text.split("\n"):
		widest = maxf(widest, face.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var fitted := px if widest <= width else maxi(floori(px * width / widest), 6)
	if label.get_theme_font_size("font_size") != fitted:
		label.add_theme_font_size_override("font_size", fitted)


static func show_speech(label: Label, text: String, px: int, grow := true) -> void:
	# The Text Size setting. Words that were measured with it already do not grow again.
	if grow:
		if not label.has_meta("said_px"):
			label.set_meta("said_px", label.get_theme_font_size("font_size"))
		var wanted := roundi(float(label.get_meta("said_px")) * (load("res://scenes/shticker/ui_settings.gd") as GDScript).call("words_up"))
		if label.get_theme_font_size("font_size") != wanted:
			label.add_theme_font_size_override("font_size", wanted)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = wrap_speech(label.get_theme_font("font"), text, px)
	if label.get_parent() != null:
		_speech_card(label, px)
	elif not label.tree_entered.is_connected(_speech_card):
		label.tree_entered.connect(_speech_card.bind(label, px), CONNECT_ONE_SHOT)


## Swaps the plain white card around somebody's words for a speech box. It keeps the room
## the card had around the words. Words in the Cogs' lettering get the Cogs' box.
static func _speech_card(label: Label, px: int) -> void:
	var host := label.get_parent()
	if not (host is PanelContainer) and host != null:
		host = host.get_parent()
	var panel := host as PanelContainer
	if panel == null:
		return
	var plain := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if plain == null:
		return
	var script := load("res://scenes/chat/speech_box.gd") as GDScript
	var is_cog := label.get_theme_font("font") == suit_font()
	var box := script.call("make", script.get("NPC_RIM"), float(px), Vector2(12.0, 8.0), is_cog) as StyleBox
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, maxf(plain.get_margin(side), box.get_content_margin(side) if is_cog else px * 0.4))
	panel.add_theme_stylebox_override("panel", box)


const CLICK_SFX := "res://assets/toons/audio/GUI_create_toon_fwd.mp3"
const ROLLOVER_SFX := "res://assets/toons/audio/GUI_rollover.mp3"

static var _streams: Dictionary = {}
static var _primed: Dictionary = {}


## Load and play the click and rollover once, so the first welcome button
## does not decode them or open the effect bus on the click itself.
static func warm_clicks() -> void:
	_stream(CLICK_SFX)
	_stream(ROLLOVER_SFX)
	_prime(CLICK_SFX)
	_prime(ROLLOVER_SFX)


static func _prime(path: String) -> void:
	if _primed.has(path) or DisplayServer.get_name() == "headless":
		return
	var stream := _stream(path)
	if stream == null:
		return
	_primed[path] = true
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	player.volume_db = -80.0
	player.finished.connect(player.queue_free)
	tree.root.add_child(player)
	player.play()


static func _stream(path: String) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	var stream := load(path) as AudioStream
	if stream != null:
		_streams[path] = stream
	return stream


## DirectGui's default click and rollover, used by every Make a Toon and Pick a Toon button.
static func button_sounds(button: BaseButton) -> void:
	button.mouse_entered.connect(func() -> void:
		if button.disabled:
			return
		play_sfx(button, ROLLOVER_SFX)
	)
	button.pressed.connect(func() -> void:
		play_sfx(button, CLICK_SFX)
	)


## A pressed handler that hides or frees its control lets that same click
## land on whatever is behind it. Wait until the click has finished.
static func dismiss_after_click(control: Node) -> void:
	if control == null or not is_instance_valid(control):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		control.queue_free()
		return
	# By number, because the screen behind it may already have thrown it away.
	var pending := control.get_instance_id()
	tree.process_frame.connect(func() -> void:
		var found := instance_from_id(pending) as Node
		if found != null:
			found.queue_free()
	, CONNECT_ONE_SHOT)


static func play_sfx(host: Node, path: String) -> void:
	if path.is_empty():
		return
	var stream: AudioStream = _streams.get(path)
	if stream == null:
		if not ResourceLoader.exists(path):
			return
		stream = _stream(path)
	if stream == null:
		return
	# A click can rebuild the shop and pull the button out of the tree before
	# this runs. The scene root still can play it.
	var tree: SceneTree = null
	if host != null and is_instance_valid(host) and host.is_inside_tree():
		tree = host.get_tree()
	if tree == null:
		tree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var parent: Node = tree.current_scene if tree.current_scene != null else tree.root
	if parent == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	player.play()


## Where a speech bubble's tail comes down on somebody, just over the top of the head. The
## spot follows them slowly, so the bubble does not bob along with the way they talk.
static func above_head(actor: Node3D) -> Vector3:
	var high := Vector3(0.0, 4.7, 0.0)
	var head := actor.find_child("def_head", true, false) as Node3D
	if head != null:
		var tall := actor.global_basis.get_scale().y
		high = head.global_position - actor.global_position + Vector3.UP * (tall if tall > 0.05 else 1.0)
		if actor is ToonActor:
			high += Vector3.UP * (actor as ToonActor).effect_over_head()
	var last: Variant = actor.get_meta("speech_spot", high)
	if last is Vector3 and (last as Vector3).distance_to(high) < 1.5:
		high = (last as Vector3).lerp(high, 0.08)
	actor.set_meta("speech_spot", high)
	return actor.global_position + high


## Seats a speech bubble over whoever is talking. It hides when they are behind the camera.
static func seat_over(bubble: Control, actor: Node3D, camera: Camera3D) -> void:
	var point := above_head(actor)
	bubble.visible = not camera.is_position_behind(point)
	if bubble.visible:
		bubble.reset_size()
		var view := camera.get_viewport().get_visible_rect()
		var spot := camera.unproject_position(point)
		seat_bubble(bubble, spot, view)
		clear_of_chat(bubble, spot, view)


## The chat log is drawn over speech bubbles, so one that would go under it steps to the side.
static func clear_of_chat(bubble: Control, spot: Vector2, view: Rect2) -> void:
	for chat: Node in bubble.get_tree().get_nodes_in_group("speedchat"):
		var log_box: Rect2 = chat.call("screen_rect")
		if not log_box.has_area() or not log_box.intersects(bubble.get_rect()):
			continue
		var right := Rect2(log_box.end.x, view.position.y, view.end.x - log_box.end.x, view.size.y)
		var left := Rect2(view.position, Vector2(log_box.position.x - view.position.x, view.size.y))
		var side := right if spot.x >= log_box.get_center().x or left.size.x < bubble.size.x + 24.0 else left
		if side.size.x >= bubble.size.x + 24.0:
			seat_bubble(bubble, spot, side)


## Puts the tip of the bubble's tail at a spot on the screen. At the edge of the view the
## bubble stops, and its tail slides along it to keep pointing at the spot.
static func seat_bubble(bubble: Control, spot: Vector2, view: Rect2) -> void:
	const TAIL_AT := 0.36
	var box := bubble.get_theme_stylebox("panel")
	var px := 18.0
	if box.get("tail_at") != null:
		px = float(box.get("px"))
	var wide := maxf(bubble.size.x, 1.0)
	var tip := spot.x + px * 0.2
	var room := (view.end - bubble.size - Vector2(12.0, 12.0 + px * 0.85)).max(view.position + Vector2(12.0, 12.0))
	bubble.position = Vector2(tip - wide * TAIL_AT, spot.y - bubble.size.y - px).clamp(view.position + Vector2(12.0, 12.0), room)
	if box.get("tail_at") == null:
		return
	var along := clampf((tip - bubble.position.x) / wide, 0.0, 1.0)
	if absf(along - TAIL_AT) < 0.01:
		along = TAIL_AT
	if absf(float(box.get("tail_at")) - along) > 0.004:
		box.set("tail_at", along)
		box.emit_changed()


## Click-to-continue speech. The arrow is a sibling, so a PanelContainer
## cannot stretch it across the card, and it blinks in the bottom-right corner.
static func attach_next_arrow(host: Control) -> TextureRect:
	var arrow := TextureRect.new()
	arrow.set_script(preload("res://scenes/toons/chat_next_arrow.gd"))
	arrow.call("follow", host)
	var parent := host.get_parent()
	if parent == null:
		parent = host
	parent.add_child(arrow)
	arrow.z_index = host.z_index + 1
	return arrow


## A wrapping label still asks for the height it needed at its last width. A new
## one was a pixel wide, so its first size comes out thousands of pixels tall and
## centered words land far below the card. A moment later it knows its real height.
static func settle(control: Control, box: Vector2) -> void:
	var label := control as Label
	if label != null and label.autowrap_mode != TextServer.AUTOWRAP_OFF and label.size.y > box.y + 0.5:
		label.set_deferred("size", box)


## Where the middle of the white face is on alarm_clock.png. The bells push it down.
const _CLOCK_FACE := Vector2(0.467, 0.549)


## Puts a clock's number in the middle of its face. `clock` is where the picture is drawn.
static func clock_number(label: Label, clock: Rect2) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = clock.size * Vector2(0.8, 0.5)
	# The font draws its digits a touch above the middle of the line.
	var drop := float(label.get_theme_font_size("font_size")) * 0.02
	label.position = clock.position + clock.size * _CLOCK_FACE + Vector2(0.0, drop) - label.size * 0.5


static func place(control: Control, view: Vector2, x: float, z: float, width: float, height: float) -> void:
	var unit := view.y * 0.5
	var center := Vector2(view.x * 0.5 + x * unit, view.y * 0.5 - z * unit)
	var box := Vector2(width, height) * unit
	control.position = center - box * 0.5
	control.size = box
	control.pivot_offset = box * 0.5
	settle(control, box)
