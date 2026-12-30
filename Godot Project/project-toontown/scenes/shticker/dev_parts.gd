extends RefCounted

## The bigger pieces of the Developer page's Tasks, Cogs, Toons and Gags tabs: choices
## in a row, color dots, gag pockets, charts, and the pictures of what is being changed.
## They draw themselves like the rest of toon_form.gd. The ones in a form get
## `fit_line` whenever the book changes size.

const _SharpView := preload("res://scenes/gui/sharp_view.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const DEPT_ICONS := {
	"c": preload("res://assets/gui/cogs/CorpIcon.png"),
	"l": preload("res://assets/gui/cogs/LegalIcon.png"),
	"m": preload("res://assets/gui/cogs/MoneyIcon.png"),
	"s": preload("res://assets/gui/cogs/SalesIcon.png"),
	"p": preload("res://assets/gui/cogs/ProtoIcon.png"),
}
const DEPT_TINTS := {
	"c": Color(0.76, 0.54, 0.36), "l": Color(0.4, 0.55, 0.9), "m": Color(0.32, 0.72, 0.52),
	"s": Color(0.84, 0.38, 0.58), "p": Color(0.93, 0.64, 0.22),
}


## A grid of things to click. The kinds below say what one looks like.
class Grid extends Control:
	var tint := _FORM.BLUE
	var px := 16
	var _line := 26.0
	var _over := -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		resized.connect(_settle)
		mouse_exited.connect(func() -> void:
			_over = -1
			queue_redraw()
		)

	func fit_line(letters: int, line: float, color: Color) -> void:
		px = letters
		_line = line
		tint = color
		_settle()

	func count() -> int:
		return 0

	func columns() -> int:
		return maxi(count(), 1)

	func deep() -> float:
		return _line

	func rows() -> int:
		return ceili(float(count()) / float(columns()))

	func _settle() -> void:
		custom_minimum_size.y = float(rows()) * deep()
		queue_redraw()

	func box(index: int) -> Rect2:
		var across := columns()
		@warning_ignore("integer_division")
		var down := index / across
		var wide := size.x / float(across)
		return Rect2(float(index % across) * wide, float(down) * deep(), wide, deep())

	func at(spot: Vector2) -> int:
		for index in count():
			if box(index).has_point(spot):
				return index
		return -1

	func press(_index: int, _back: bool) -> void:
		pass

	func words_for(_index: int) -> String:
		return ""

	func _get_tooltip(spot: Vector2) -> String:
		var index := at(spot)
		var words := words_for(index) if index >= 0 else ""
		return words if words != "" else tooltip_text

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var over := at((event as InputEventMouseMotion).position)
			if over != _over:
				_over = over
				queue_redraw()
			return
		var click := event as InputEventMouseButton
		if click == null or not click.pressed or not click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			return
		var index := at(click.position)
		if index >= 0:
			accept_event()
			press(index, click.button_index == MOUSE_BUTTON_RIGHT)
			queue_redraw()


## A few choices side by side, for picking one of them or, with `many`, any of them.
class Choices extends Grid:
	var names: PackedStringArray
	var values: Array
	var read: Callable
	var write: Callable
	var many := false
	var across := 0

	func _init(titles: PackedStringArray, codes: Array, get_it: Callable, set_it: Callable, in_a_row := 0) -> void:
		super()
		names = titles
		values = codes
		read = get_it
		write = set_it
		across = in_a_row

	func count() -> int:
		return names.size()

	func columns() -> int:
		return across if across > 0 else maxi(count(), 1)

	func chosen(index: int) -> bool:
		var now: Variant = read.call()
		if many:
			return (now as Array).has(values[index])
		return str(now) == str(values[index])

	func press(index: int, _back: bool) -> void:
		write.call(values[index])

	func _draw() -> void:
		for index in count():
			var area := box(index).grow(-2.0)
			var on := chosen(index)
			var face := tint.lightened(0.15) if on else Color.WHITE
			if index == _over:
				face = face.lerp(_FORM.YELLOW.lightened(0.3), 0.45)
			_ART.shape(self, area, area.size.y * 0.32, face.lightened(0.35), face, _FORM.INK if on else tint.lerp(_FORM.GREY, 0.4), 2.0 if on else 1.4)
			_ART.fit(self, names[index], area.get_center(), mini(px, int(area.size.y * 0.66)), area.size.x - 6.0, _FORM.INK)


## Every color there is, as dots. The chosen one gets a gold ring.
class Dots extends Grid:
	var colors: Array[Color]
	var read: Callable
	var write: Callable

	func _init(paints: Array[Color], get_it: Callable, set_it: Callable) -> void:
		super()
		colors = paints
		read = get_it
		write = set_it

	func count() -> int:
		return colors.size()

	func columns() -> int:
		return maxi(int(size.x / maxf(_line * 0.74, 8.0)), 1)

	func deep() -> float:
		return _line * 0.74

	func words_for(index: int) -> String:
		return "Color %d" % index

	func press(index: int, _back: bool) -> void:
		write.call(index)

	func _draw() -> void:
		var now := int(read.call())
		for index in count():
			var area := box(index)
			var by := minf(area.size.x, area.size.y) * (0.48 if index == now or index == _over else 0.4)
			var hub := area.get_center()
			if index == now:
				draw_circle(hub, by, _FORM.INK, true, -1.0, true)
				draw_circle(hub, by - 1.5, _ART.GOLD, true, -1.0, true)
				by -= 4.0
			draw_circle(hub, by, _FORM.INK, true, -1.0, true)
			draw_circle(hub, by - 1.4, colors[index], true, -1.0, true)


## One track's seven gags with how many are in the pouch. Click for one more, and
## right-click for one less. Going below none takes the gag away.
class Pocket extends Grid:
	var track := 0
	## Gives [how many, owned] for a level, and takes the same back.
	var read: Callable
	var write: Callable

	func _init(which: int, get_it: Callable, set_it: Callable) -> void:
		super()
		track = which
		read = get_it
		write = set_it

	func count() -> int:
		return ToonLoadout.LEVEL_COUNT

	func deep() -> float:
		return _line * 1.5

	func words_for(index: int) -> String:
		return "%s. Click for one more, right-click for one less." % String(ToonLoadout.gag_record(track, index).get("name", ""))

	func press(index: int, back: bool) -> void:
		var now: Array = read.call(index)
		var held := int(now[0])
		if back:
			write.call(index, maxi(held - 1, 0), held > 0)
		else:
			write.call(index, held + 1 if bool(now[1]) else 0, true)

	func _draw() -> void:
		var paint := ToonLoadout.TRACK_COLORS[track]
		for index in count():
			var area := box(index).grow(-1.5)
			var now: Array = read.call(index)
			var owned := bool(now[1])
			var face := paint.lightened(0.25) if owned else Color(0.84, 0.84, 0.88)
			if index == _over:
				face = face.lightened(0.35)
			_ART.shape(self, area, area.size.y * 0.2, face.lightened(0.4), face, Color(_FORM.INK, 1.0 if owned else 0.3), 1.6)
			var picture := BattleMenu.icon_for(track, index)
			if picture != null:
				var side := minf(area.size.x, area.size.y) * 0.86
				draw_texture_rect(picture, Rect2(area.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color.WHITE if owned else Color(0.2, 0.2, 0.3, 0.35))
			if owned:
				var letters := int(area.size.y * 0.42)
				_ART.write(self, str(int(now[0])), area.end - Vector2(area.size.x * 0.22, area.size.y * 0.22), letters, area.size.x * 0.6, Color.WHITE, _FORM.INK, maxi(int(letters * 0.34), 3))


## One bar cut into shares. `read` gives rows of [color, amount, name].
class Mix extends Grid:
	var read: Callable

	func _init(get_it: Callable) -> void:
		super()
		read = get_it
		mouse_default_cursor_shape = Control.CURSOR_ARROW

	func count() -> int:
		return 1

	func _draw() -> void:
		var parts: Array = read.call()
		var total := 0.0
		for part: Array in parts:
			total += maxf(float(part[1]), 0.0)
		var tube := Rect2(2.0, 3.0, size.x - 4.0, size.y - 6.0)
		_ART.shape(self, tube, tube.size.y * 0.3, Color(0.9, 0.9, 0.94), Color(0.8, 0.8, 0.86), _FORM.INK, 2.0)
		if total <= 0.0:
			_ART.fit(self, "Nothing here yet", tube.get_center(), px, tube.size.x, _FORM.INK)
			return
		var x := tube.position.x + 2.0
		for part: Array in parts:
			var wide := (tube.size.x - 4.0) * maxf(float(part[1]), 0.0) / total
			if wide < 1.0:
				continue
			var slab := Rect2(x, tube.position.y + 2.0, wide, tube.size.y - 4.0)
			var paint: Color = part[0]
			_ART.blob(self, slab.grow_individual(-0.5, 0.0, -0.5, 0.0), 4.0, paint.lightened(0.45), paint)
			if wide > px * 2.0:
				_ART.fit(self, "%s %d%%" % [part[2], roundi(float(part[1]) * 100.0 / total)] if wide > px * 6.5 else "%d%%" % roundi(float(part[1]) * 100.0 / total), slab.get_center(), int(px * 0.88), wide - 4.0, _FORM.INK)
			x += wide


## How strong a track's seven gags are next to each other. Click one to open it.
class Chart extends Grid:
	var track := -1
	var level := -1
	## Gives [least, most] for a level, so changes show before they are saved.
	var read: Callable
	var write: Callable

	func _init(get_it: Callable, set_it: Callable) -> void:
		super()
		read = get_it
		write = set_it

	func count() -> int:
		return ToonLoadout.LEVEL_COUNT if track >= 0 else 0

	func rows() -> int:
		return 1

	func deep() -> float:
		return _line * 3.5

	func words_for(index: int) -> String:
		return String(ToonLoadout.gag_record(track, index).get("name", ""))

	func press(index: int, _back: bool) -> void:
		write.call(index)

	func _draw() -> void:
		if track < 0:
			return
		var top := 1.0
		for index in count():
			top = maxf(top, float((read.call(index) as Array)[1]))
		var paint := ToonLoadout.TRACK_COLORS[track]
		var side := _line * 0.95
		for index in count():
			var area := box(index)
			var damage: Array = read.call(index)
			var room := area.size.y - side - px * 1.3
			# The square root keeps a feather from vanishing next to a level seven gag.
			var most := maxf(room * sqrt(float(damage[1]) / top), 3.0)
			var least := maxf(room * sqrt(maxf(float(damage[0]), 0.0) / top), 2.0)
			var foot := area.end.y - side
			var wide := area.size.x * 0.56
			var post := Rect2(area.get_center().x - wide * 0.5, foot - most, wide, most)
			var open := index == level
			if open or index == _over:
				_ART.blob(self, area.grow(-1.0), 7.0, Color(_ART.GOLD, 0.45 if open else 0.2), Color(_ART.GOLD, 0.25))
			_ART.shape(self, post, 4.0, paint.lightened(0.6), paint.lightened(0.45), _FORM.INK, 1.5)
			_ART.blob(self, Rect2(post.position.x + 1.0, foot - minf(least, most) + 1.0, wide - 2.0, minf(least, most) - 1.0), 3.0, paint.lightened(0.15), paint.darkened(0.08))
			_ART.fit(self, str(int(damage[1])), Vector2(area.get_center().x, post.position.y - px * 0.55), int(px * 0.88), area.size.x, _FORM.INK)
			var picture := BattleMenu.icon_for(track, index)
			if picture != null:
				draw_texture_rect(picture, Rect2(area.get_center().x - side * 0.5, foot + 1.0, side, side), false)


## The card under the list: a picture of what is open, its name, and a line about it.
class Badge extends Control:
	var tint := _FORM.BLUE
	var words := ""
	var line := ""
	var picture: Texture2D
	var px := 16

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter = Control.MOUSE_FILTER_PASS

	func show_it(title: String, about: String, image: Texture2D, color: Color) -> void:
		words = title
		line = about
		tooltip_text = about
		picture = image
		tint = color
		queue_redraw()

	func put(area: Rect2, letters: int) -> void:
		position = area.position
		size = area.size
		px = letters
		queue_redraw()

	func _draw() -> void:
		_ART.shape(self, Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0), 11.0, tint.lightened(0.75), tint.lightened(0.45), _FORM.INK, 2.0)
		var by := minf(size.y * 0.4, size.x * 0.2)
		_ART.medal(self, Vector2(by + 8.0, size.y * 0.5), by, tint, picture)
		var left := by * 2.0 + 16.0
		var room := size.x - left - 8.0
		var small := maxi(int(px * 0.8), 10)
		var deep := float(small) * 1.2
		var lines := maxi(int((size.y - px * 1.6) / deep), 1)
		var top := (size.y - px * 1.3 - deep * float(mini(lines, ceili(ToonGui.font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x / maxf(room, 1.0) * 1.12)))) * 0.5
		_ART.fit(self, words, Vector2(left, maxf(top, 2.0) + px * 0.65), px, room, _FORM.INK, 0.0)
		draw_multiline_string(ToonGui.font(), Vector2(left, maxf(top, 2.0) + px * 1.3 + small), line, HORIZONTAL_ALIGNMENT_LEFT, room, small, lines, Color(_FORM.INK, 0.8))


## A Cog's head for the badge, looking out of a little room of its own.
class HeadShot extends Node:
	var _view: SubViewport
	var _head: Node3D
	var _code := ""

	## Null for a Cog that has no head of its own yet.
	func of(code: String) -> Texture2D:
		if code == _code and _head != null:
			return _view.get_texture()
		_code = code
		if is_instance_valid(_head):
			_head.queue_free()
		_head = null
		var path := "res://assets/cogs/heads/%s.glb" % code
		if code == "" or not code.is_valid_identifier() or not ResourceLoader.exists(path):
			return null
		if _view == null:
			var made := _FACES.stage(Vector2i(160, 160))
			_view = made["view"]
			var camera: Camera3D = made["camera"]
			camera.projection = Camera3D.PROJECTION_PERSPECTIVE
			camera.fov = 28.0
			camera.position = Vector3(0.0, 0.02, 2.2)
			_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
			add_child(_view)
		var actor := (load(path) as PackedScene).instantiate() as Node3D
		CogCloth.sharpen(actor)
		_head = Node3D.new()
		_head.add_child(actor)
		_view.add_child(_head)
		var whole := AABB()
		for part: Node in actor.find_children("*", "MeshInstance3D", true, false):
			var mesh := part as MeshInstance3D
			var area := mesh.global_transform * mesh.get_aabb()
			whole = area if whole.size == Vector3.ZERO else whole.merge(area)
		var most := maxf(maxf(whole.size.x, whole.size.y), maxf(whole.size.z, 0.01))
		actor.position -= whole.get_center()
		_head.scale = Vector3.ONE / most
		return _view.get_texture()


## The toon being changed, standing on the page. Drag to turn them.
class Mirror extends Control:
	var _box := _SharpView.new()
	var _view: SubViewport
	var _camera: Camera3D
	var _actor: ToonActor
	var _called := ""
	var _look := ""
	var _worn := {}
	# Toons face away from this camera until they are turned.
	var _turn := PI
	var _px := 16
	var _tint := _FORM.GREEN

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_DRAG
		tooltip_text = "How the toon will look. Drag to turn them around."
		var made := _FACES.stage(Vector2i(300, 460))
		_view = made["view"]
		_camera = made["camera"]
		_view.msaa_3d = Viewport.MSAA_4X
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(_view)
		add_child(_box)
		_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE

	func put(area: Rect2, letters: int, color: Color) -> void:
		position = area.position
		size = area.size
		_px = letters
		_tint = color
		_box.position = Vector2(5.0, 5.0)
		_box.size = size - Vector2(10.0, 12.0 + letters * 1.4)
		queue_redraw()

	## Nothing to show clears the page.
	func show_toon(style: ToonStyle) -> void:
		var look := JSON.stringify(style.to_dict()) if style != null else ""
		if look == _look:
			return
		_look = look
		_called = style.display_name() if style != null else "Empty slot"
		queue_redraw()
		if style == null:
			if _actor != null:
				_actor.visible = false
			return
		if _actor == null:
			_actor = ToonActor.new()
			_actor.load_extra_clips = false
			_actor.footsteps = false
			_view.add_child(_actor)
		_actor.visible = true
		_actor.show_style(style)
		_actor.set_locomotion(0.0, false, false, 0.0)
		_actor.rotation.y = _turn
		var tall := style.avatar_height() + 0.7
		_camera.size = maxf(tall * 1.12, 4.0)
		_camera.position = Vector3(0.0, tall * 0.5, 9.0)

	## Hats and the rest, by slot.
	func wear(worn: Dictionary) -> void:
		if _actor != null and worn != _worn:
			_worn = worn.duplicate()
			_actor.wear_accessories(_worn)

	func _gui_input(event: InputEvent) -> void:
		var move := event as InputEventMouseMotion
		if move != null and move.button_mask & MOUSE_BUTTON_MASK_LEFT and _actor != null:
			_turn += move.relative.x * 0.012
			_actor.rotation.y = _turn

	func _draw() -> void:
		_ART.shape(self, Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0), 12.0, Color(0.72, 0.9, 1.0), Color(0.9, 0.98, 0.86), _tint.darkened(0.2), 2.4)
		_ART.fit(self, _called, Vector2(size.x * 0.5, size.y - _px * 0.95), _px, size.x - 10.0, _FORM.INK)
