extends Node

## Nametag2d plus the MarginManager cells from ToonBase.initNametagGlobals.
## The word sits on phase_3/models/props/panel, and the phase_3 arrow points
## at the avatar, when that avatar's card is off the screen. Toon buildings
## use CCToonBuilding, cog buildings use CCSuitBuilding, and both drop off
## past 40 units the way Nametag2d.considerVisible measures them.

const _DOORS := preload("res://scenes/interiors/shop_door.gd")
## phase_3/models/props/arrow, the quad NametagGlobals.setArrowModel installs.
const _ARROW_TEX := preload("res://assets/gui/nametag/arrow.png")
const _MOVER := preload("res://scenes/shticker/screen_mover.gd")
const _SIDE_NOTE := preload("res://scenes/friends/side_note.gd")
const _TagCard := preload("res://scenes/toons/tag_card.gd")
const _HENCHMEN := preload("res://scenes/cogs/henchmen.gd")
const _LOOKS := preload("res://scenes/toons/tag_looks.gd")
const _SpeechBox := preload("res://scenes/chat/speech_box.gd")
const _ChatSettings := preload("res://scenes/shticker/chat_settings.gd")
## Hood id from the playground scene file. Kept here so this board does not
## pull the place table back into the toon that owns it.
const _HOODS: Dictionary = {
	"donalds_dock.tscn": 1000,
	"toontown_central.tscn": 2000,
	"the_burrrgh.tscn": 3000,
	"minnies_melodyland.tscn": 4000,
	"daisy_gardens.tscn": 5000,
	"funny_farm.tscn": 7000,
	"donalds_dreamland.tscn": 9000,
	"acorn_oaks.tscn": 19000,
	"hideout.tscn": 20000,
}
## NametagGroup wordwrap. Buildings are wider than a toon or a suit.
const _TOON_WRAP := 7.5
const _BUILDING_WRAP := 8.5
const _COG_WRAP := 11.0
## Wide enough for "Chairman's Henchman" on one line.
const _HENCH_WRAP := 13.0
## considerVisible keeps a building nametag only while distance squared is under this.
const _BUILDING_REACH := 1600.0
## Forty units, the same as a building.
const _COG_REACH := 1600.0
const _TEXT_PX := 18
## Half of the room a card takes, as a part of how tall the window is.
const _REACH := Vector2(0.09, 0.035)
const _COG_CARD := Vector2(0.13, 0.055)
## _TEXT_PX and the other pixel sizes were picked on a window 974 pixels tall.
## The cells already sit in aspect units, so the cards, arrows, and margin
## chat balloons grow and shrink with the window height to match them.
const _REF_HEIGHT := 974.0
## getArrowColor / the inactive or ready name color for each code we draw.
const _TOON_INK := Color(0.0, 0.6, 0.2, 1.0)
const _TOON_ARROW := Color(0.3, 0.7, 0.3, 1.0)
const _NPC_INK := Color(0.8, 0.4, 0.0, 1.0)
const _NPC_ARROW := Color(1.0, 0.4, 0.2, 1.0)
const _SUIT_INK := Color(1.0, 1.0, 1.0, 1.0)
const _SUIT_ARROW := Color(1.0, 0.4, 0.2, 1.0)
const _TOON_BUILDING := Color(0.1, 0.4, 0.85, 1.0)
const _SUIT_BUILDING := Color(0.85, 0.87, 0.92, 1.0)
## addGridCell columns and rows. Left 0/1-3, bottom 0.5-4.5/0, right 5/2 and 5/1.
const _CELLS: Array[Vector2] = [
	Vector2(0.0, 1.0), Vector2(0.0, 2.0), Vector2(0.0, 3.0),
	Vector2(0.5, 0.0), Vector2(1.5, 0.0), Vector2(2.5, 0.0), Vector2(3.5, 0.0), Vector2(4.5, 0.0),
	Vector2(5.0, 2.0), Vector2(5.0, 1.0),
]
## zone2TitleDict for the playground landmarks (hood + 500 + the sz number).
const _PLAYGROUND_TITLES: Dictionary = {
	1506: "Gag Shop",
	1507: "Toon Headquarters",
	1508: "Clothing Shop",
	2513: "Toon Hall",
	2514: "Toontown Bank",
	2516: "Toontown School House",
	2518: "Toontown Library",
	2519: "Gag Shop",
	2520: "Toon HQ",
	2521: "Clothing Shop",
	2522: "Pet Shop",
	3507: "Gag Shop",
	3508: "Toon HQ",
	3509: "Clothing Shop",
	4503: "Gag Shop",
	4504: "Toon Headquarters",
	4506: "Clothing Shop",
	5501: "Gag Shop",
	5502: "Toon HQ",
	5503: "Clothing Shop",
	7519: "Gag Shop",
	7520: "Toon HQ",
	7521: "Clothing Shop",
	7522: "Pet Shop",
	9501: "Lullaby Library",
	9503: "The Snooze Bar",
	9504: "Gag Shop",
	9505: "Toon HQ",
	9506: "Clothing Shop",
	19519: "Gag Shop",
	19520: "Toon HQ",
	19521: "Clothing Shop",
	19522: "Pet Shop",
}

## Another Toon's name at the edge of the screen was clicked.
signal picked(actor: Node3D)

## NametagGlobals.setMasterArrowsOn. Nobody is pointed at while this Toon is in a battle.
var arrows := true
var _layer: CanvasLayer
## Over the Shticker Book. The words of whoever is talking show beside it while it is open.
var _over: CanvasLayer
var _reading := false
var _widgets: Array[Dictionary] = []
var _playground: Array[Dictionary] = []
var _playground_host: Node
var _sticky: Dictionary = {}
var _sticky_at: Dictionary = {}
var _scale := 1.0


func setup(layer: CanvasLayer) -> void:
	_layer = layer
	for _index in _CELLS.size():
		_widgets.append(_make_widget())


func place(camera: Camera3D, host: Node, people: Array) -> void:
	# A scene behind a wall is on. Whoever is out there isn't pointed at.
	if camera == null or _layer == null or is_instance_valid(preload("res://scenes/toons/nametags.gd").stage):
		_hide_all()
		return
	var view := camera.get_viewport().get_visible_rect()
	if view.size.x < 2.0 or view.size.y < 2.0:
		_hide_all()
		return
	_scale = clampf(view.size.y / _REF_HEIGHT, 0.4, 4.0) * preload("res://scenes/shticker/ui_settings.gd").words_up()
	_rise(host)
	var wish: Array[Dictionary] = []
	_cache_playground(host)
	for item in people:
		if item is Dictionary:
			_offer_card(item, camera, view, wish)
	if not _reading:
		_gather_buildings(host, camera, view, wish)
	wish.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["score"]) > float(b["score"])
	)
	if wish.size() > _CELLS.size():
		wish.resize(_CELLS.size())
	var centers := _cell_centers(view.size)
	# A Cog's card is wider and taller than the rest, so it needs more room.
	var blocked := _covered(centers, host, view.size.y, _REACH)
	var cog_blocked := _covered(centers, host, view.size.y, _COG_CARD)
	var shown := {}
	for item in wish:
		var key := String(item["key"])
		var used := (cog_blocked if bool(item["cog"]) else blocked).merged(shown)
		var cell := _claim_cell(key, item["screen"], centers, used)
		if cell < 0:
			continue
		shown[cell] = true
		_show_widget(cell, item, centers[cell])
	for index in _widgets.size():
		if shown.has(index):
			continue
		var widget: Dictionary = _widgets[index]
		(widget["root"] as Control).visible = false


## ShtickerBook.enter left the margins on, and made everybody's words show there.
func _rise(_host: Node) -> void:
	var book := _layer.get_parent().get_node_or_null("ShtickerBook")
	var reading := book != null and bool(book.call("is_open"))
	if reading == _reading:
		return
	_reading = reading
	if _over == null:
		_over = CanvasLayer.new()
		_over.name = "BesideBook"
		var hud := _layer.get_parent() as CanvasLayer
		_over.layer = (hud.layer if hud != null else 1) + 1
		add_child(_over)
	for widget: Dictionary in _widgets:
		(widget["root"] as Control).reparent(_over if reading else _layer, false)


func _offer_card(item: Dictionary, camera: Camera3D, view: Rect2, wish: Array[Dictionary]) -> void:
	var kind := String(item.get("kind", ""))
	if kind == "player" or kind == "":
		return
	var raw: Variant = item.get("actor")
	# `is` throws when the actor was already freed. Check that first.
	if typeof(raw) != TYPE_OBJECT or not is_instance_valid(raw) or not (raw is Node3D):
		return
	var actor := raw as Node3D
	if not actor.visible or not actor.is_visible_in_tree():
		return
	var lift := float(item.get("lift", 3.2))
	var point := actor.global_position + Vector3.UP * lift
	# Building floors sit far above their street. A cog walking the street down
	# there is not in the room with you.
	if absf(camera.global_position.y - point.y) > 150.0:
		return
	var chat := ""
	var spoken := String(actor.get_meta("chat_line", ""))
	if spoken != "" and Time.get_ticks_msec() < int(actor.get_meta("chat_until", 0)):
		chat = spoken
	if _reading:
		if chat == "":
			return
	elif not _needs_margin(camera, point, view):
		return
	# SuitBaseNameWithLevel is the name, the department, then the level.
	# A toon or an NPC only shows the first line.
	var plain := String(item.get("plain", ""))
	if kind != "cog":
		plain = plain.get_slice("\n", 0)
	if plain.is_empty():
		return
	var ink := _TOON_INK
	var arrow := _TOON_ARROW
	var face := ToonGui.font()
	var the_wrap := _TOON_WRAP
	var design := ""
	if kind == "toon":
		var worn: Dictionary = actor.get_meta("accessories", {})
		design = _LOOKS.design_in(worn)
		ink = (_LOOKS.LOOKS.get(design, {}) as Dictionary).get("ink", ink)
		var letters := _LOOKS.font_in(worn)
		face = letters if letters != null else face
	elif kind == "npc":
		ink = _NPC_INK
		arrow = _NPC_ARROW
	elif kind == "cog":
		ink = _SUIT_INK
		arrow = _SUIT_ARROW
		face = ToonGui.suit_font()
		the_wrap = _HENCH_WRAP if plain.contains(_HENCHMEN.TITLE) else _COG_WRAP
	elif kind == "pet":
		if not arrows:
			return
		ink = Nametags.PET_INK
		arrow = Nametags.PET_INK.lightened(0.3)
	var dist2 := camera.global_position.distance_squared_to(point)
	# A boss is so tall that the spot over his head is nearly always off the
	# screen, and a Cog in a battle is only a camera cut away. Their names do not
	# wait at the edge. They only come there with something to say.
	# While the C.R.D.'s opening plays, nobody's does.
	var opening := _playground_host != null and is_instance_valid(_playground_host) and bool(_playground_host.get_meta("edge_quiet", false))
	var bare := opening or (kind == "cog" and bool(actor.get_meta("edge_quiet", false)))
	if bare or (kind == "cog" and bool(actor.get_meta("in_fight", false))):
		if chat == "":
			return
		if bool(actor.get_meta("in_fight", false)) and camera.is_position_in_frustum(actor.global_position.lerp(point, 0.5)):
			return
	# Only a Cog who is close by, with no wall between, has a name at the edge.
	if kind == "cog" and chat == "" and (dist2 > _COG_REACH or _walled(actor, point)):
		return
	if kind == "pet" and dist2 > _COG_REACH:
		return
	if chat != "":
		# nametags.gd leaves these words to the edge, so nobody says them twice.
		actor.set_meta("edge_chat", Time.get_ticks_msec() + 200)
	wish.append({
		"key": "who:%d" % actor.get_instance_id(),
		"who": actor if kind == "pet" or kind == "toon" and not Nametags.walks_by(actor) else null,
		"text": plain,
		"bare": bare,
		"chat": chat,
		"chat_kind": String(actor.get_meta("chat_kind", "")),
		"ink": ink,
		"arrow": arrow,
		"cog": kind == "cog",
		"design": design,
		"font": face,
		"wrap": the_wrap,
		"screen": _aim_point(camera, point, view),
		"score": 1000.0 - dist2,
	})


## Looked at a few times a second.
func _walled(actor: Node3D, point: Vector3) -> bool:
	var body := _playground_host.get_node_or_null("Player") as Node3D if is_instance_valid(_playground_host) else null
	if body == null:
		return false
	var now := Time.get_ticks_msec()
	if now >= int(actor.get_meta("edge_next", 0)):
		actor.set_meta("edge_next", now + 250)
		var eye := body.global_position + Vector3.UP * 3.0
		actor.set_meta("edge_walled", Nametags.wall_between(actor.get_world_3d(), eye, Vector3(point.x, minf(point.y, actor.global_position.y + 5.0), point.z)))
	return bool(actor.get_meta("edge_walled", false))


func _gather_buildings(host: Node, camera: Camera3D, view: Rect2, wish: Array[Dictionary]) -> void:
	if host == null:
		return
	var taken := {}
	var buildings := host.get_node_or_null("StreetBuildings")
	if buildings != null:
		var district := int(buildings.get("district_id"))
		var slug := String(buildings.get("street_slug"))
		var net := get_node_or_null("/root/ToonNetwork")
		var rows: Variant = []
		if net != null and net.has_method("latest"):
			var snap: Variant = net.call("latest", "buildings:%d:%s" % [district, slug])
			if snap is Dictionary:
				rows = (snap as Dictionary).get("rows", [])
		if rows is Array:
			for item in rows:
				if not (item is Dictionary):
					continue
				var row: Dictionary = item
				if String(row.get("state", "suit")) == "clearing":
					continue
				var block := int(row.get("block", 0))
				taken[block] = true
				var title := String(buildings.call("tag_title", row))
				var marked: Variant = buildings.call("marker", block)
				var point := Vector3.ZERO
				if marked is Vector3:
					point = marked
				_offer_building(wish, camera, view, "cogb:%d" % block, title, point, true)
	for entry in _DOORS.named_doors():
		if not (entry is Dictionary):
			continue
		var row: Dictionary = entry
		var raw: Variant = row.get("building")
		if typeof(raw) != TYPE_OBJECT or not is_instance_valid(raw):
			continue
		var building := raw as Node3D
		if building.has_meta("cog_building") or building.has_meta("suit_approaching"):
			continue
		var block := _DOORS.block_of(str(building.name))
		if taken.has(block):
			continue
		var title := String(_DOORS.record(_DOORS.interior_zone(building)).get("title", "")).strip_edges()
		if title.is_empty():
			continue
		var door_raw: Variant = row.get("door")
		var point := building.global_position
		if typeof(door_raw) == TYPE_OBJECT and is_instance_valid(door_raw):
			point = (door_raw as Node3D).global_position
		_offer_building(wish, camera, view, "shop:%d" % building.get_instance_id(), title, point, false)
	_cache_playground(host)
	for spot in _playground:
		var node_raw: Variant = spot.get("node")
		if typeof(node_raw) != TYPE_OBJECT or not is_instance_valid(node_raw):
			continue
		var node := node_raw as Node3D
		_offer_building(wish, camera, view, String(spot["key"]), String(spot["title"]), node.global_position + Vector3.UP * 4.0, false)


func _offer_building(wish: Array[Dictionary], camera: Camera3D, view: Rect2, key: String, title: String, point: Vector3, suit: bool) -> void:
	if title.is_empty() or point == Vector3.ZERO:
		return
	var dist2 := camera.global_position.distance_squared_to(point)
	if dist2 >= _BUILDING_REACH:
		return
	if not _needs_margin(camera, point, view):
		return
	var ink := _SUIT_BUILDING if suit else _TOON_BUILDING
	wish.append({
		"key": key,
		"text": title,
		"ink": ink,
		"arrow": ink,
		"cog": suit,
		"font": ToonGui.sign_font(),
		"wrap": _BUILDING_WRAP,
		"screen": _aim_point(camera, point, view),
		"score": 1000.0 - dist2,
	})


func _cache_playground(host: Node) -> void:
	if _playground_host == host:
		return
	_playground_host = host
	_playground.clear()
	var hood := int(_HOODS.get(host.scene_file_path.get_file(), 0))
	if hood == 0:
		return
	_collect_landmarks(host, hood)


func _collect_landmarks(node: Node, hood: int) -> void:
	var node_name := str(node.name)
	if node_name.begins_with("sz") and node_name.contains("_toon_landmark") and node_name.ends_with("_DNARoot"):
		var zone := _playground_zone(node_name, hood)
		var title := String(_PLAYGROUND_TITLES.get(zone, ""))
		if not title.is_empty() and node is Node3D:
			_playground.append({
				"node": node,
				"title": title,
				"key": "pg:%d" % zone,
			})
	for child in node.get_children():
		_collect_landmarks(child, hood)


func _playground_zone(node_name: String, hood: int) -> int:
	var digits := ""
	var index := 2
	while index < node_name.length() and node_name.substr(index, 1).is_valid_int():
		digits += node_name.substr(index, 1)
		index += 1
	if digits.is_empty():
		return 0
	return hood + 500 + int(digits)


func _needs_margin(camera: Camera3D, point: Vector3, view: Rect2) -> bool:
	if camera.is_position_behind(point):
		return true
	if not camera.is_position_in_frustum(point):
		return true
	var screen := camera.unproject_position(point)
	var pad := view.size * 0.06
	var inset := Rect2(view.position + pad, view.size - pad * 2.0)
	return not inset.has_point(screen)


func _aim_point(camera: Camera3D, point: Vector3, view: Rect2) -> Vector2:
	var rel := point - camera.global_position
	var forward := -camera.global_basis.z
	if rel.dot(forward) <= 0.5:
		var side := camera.global_basis.x.dot(rel)
		var x := view.position.x + 12.0 if side < 0.0 else view.end.x - 12.0
		return Vector2(x, view.position.y + view.size.y * 0.5)
	return camera.unproject_position(point)


func _cell_centers(view: Vector2) -> Array[Vector2]:
	var aspect := view.x / view.y
	var left := -aspect
	var bottom := -1.0
	var cell_w := (aspect * 2.0) / 6.0
	var cell_h := 2.0 / 6.0
	var unit := view.y * 0.5
	var centers: Array[Vector2] = []
	for spot in _CELLS:
		var ax := left + cell_w * (spot.x + 0.5)
		var az := bottom + cell_h * (spot.y + 0.5)
		centers.append(Vector2(view.x * 0.5 + ax * unit, view.y * 0.5 - az * unit))
	return centers


## The cells with a card, a button or the chat box over them. A name goes somewhere else.
func _covered(centers: Array[Vector2], host: Node, tall: float, half: Vector2) -> Dictionary:
	var used := {}
	var areas: Dictionary = _MOVER.rects(_layer.get_parent(), host)
	# The street map button follows the book, so it is not a piece of its own there.
	var map := _layer.get_parent().get_node_or_null("QuestMap")
	if map != null:
		areas["map"] = map.call("screen_rect")
	var notes: Array[Rect2] = _SIDE_NOTE.areas
	for spot: int in notes.size():
		areas["note%d" % spot] = notes[spot]
	var reach := half * tall
	for index: int in centers.size():
		var tag := Rect2(centers[index] - reach, reach * 2.0)
		for id: String in areas:
			if tag.intersects(areas[id]):
				used[index] = true
				break
	return used


func _claim_cell(key: String, screen: Vector2, centers: Array[Vector2], used: Dictionary) -> int:
	var now := Time.get_ticks_msec()
	var held := int(_sticky.get(key, -1))
	if held >= 0 and held < centers.size() and not used.has(held):
		if now - int(_sticky_at.get(key, 0)) < 30000:
			_sticky_at[key] = now
			return held
	var best := -1
	var best_dist := INF
	for index in centers.size():
		if used.has(index):
			continue
		var dist := centers[index].distance_squared_to(screen)
		if dist < best_dist:
			best_dist = dist
			best = index
	if best >= 0:
		_sticky[key] = best
		_sticky_at[key] = now
	return best


func _show_widget(index: int, item: Dictionary, center: Vector2) -> void:
	var widget: Dictionary = _widgets[index]
	var root := widget["root"] as Control
	var panel := widget["panel"] as PanelContainer
	var label := widget["label"] as Label
	var arrow := widget["arrow"] as TextureRect
	var card := widget["card"] as _TagCard
	var text := String(item["text"])
	var font: Font = item["font"]
	var the_wrap := float(item["wrap"])
	var ink: Color = item["ink"]
	var px := _px()
	if card.cog != bool(item["cog"]):
		card.cog = bool(item["cog"])
		widget["px"] = 0
	card.trim = item["arrow"]
	if card.design != String(item.get("design", "")):
		card.design = String(item.get("design", ""))
		widget["px"] = 0
	if String(widget.get("text", "")) != text or widget.get("font") != font or int(widget.get("px", 0)) != px:
		var wrapped := _wrap(font, text, px, px * the_wrap)
		ToonGui.style_label(label, ink, px, Color(0, 0, 0, 0), 0)
		label.add_theme_font_override("font", font)
		label.text = wrapped
		_TagCard.add_title(panel, label)
		widget["text"] = text
		widget["font"] = font
		widget["px"] = px
		# rotateArrow scales the 1-unit arrow quad by 0.5, which is about one em.
		arrow.size = Vector2(px, px)
		arrow.pivot_offset = arrow.size * 0.5
		card.dept = _TagCard.dept_in(text) if card.cog else ""
		panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		card.henchman = card.cog and text.contains(_HENCHMEN.TITLE)
		card.lines = text.count("\n") + 1
		card.fit(px)
	else:
		label.add_theme_color_override("font_color", ink)
	arrow.modulate = item["arrow"]
	panel.reset_size()
	var panel_size := panel.size
	root.size = panel_size + Vector2(0.0, arrow.size.y * 0.5)
	root.position = center - Vector2(panel_size.x * 0.5, panel_size.y * 0.5)
	arrow.position = Vector2(panel_size.x * 0.5, panel_size.y) - arrow.size * 0.5
	_place_margin_chat(widget, item, panel_size)
	# Only the words, without a name hanging under them.
	panel.visible = not bool(item.get("bare", false))
	arrow.visible = panel.visible and arrows
	widget["who"] = item.get("who")
	var opens: bool = panel.visible and item.get("who") != null
	panel.mouse_filter = Control.MOUSE_FILTER_STOP if opens else Control.MOUSE_FILTER_IGNORE
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if opens else Control.CURSOR_ARROW
	var aim: Vector2 = item["screen"] - (root.position + arrow.position + arrow.size * 0.5)
	if aim.length_squared() > 1.0:
		arrow.rotation = atan2(aim.y, aim.x)
	root.visible = true


## The name size for this window. 18 pixels on a window 974 pixels tall.
func _px() -> int:
	return maxi(int(round(_TEXT_PX * _scale)), 8)


func _wrap(font: Font, text: String, px: int, budget: float) -> String:
	return ToonGui.wrap_words(font, text, px, budget)


## Nametag2d draws the chat balloon on the margin card when the speaker is
## off the screen. The same wordwrap the 3D balloon uses.
func _place_margin_chat(widget: Dictionary, item: Dictionary, panel_size: Vector2) -> void:
	var chat := String(item.get("chat", ""))
	var held: Variant = widget.get("bubble")
	var bubble: PanelContainer = null
	if typeof(held) == TYPE_OBJECT and is_instance_valid(held):
		bubble = held as PanelContainer
	if chat == "":
		if bubble != null:
			bubble.visible = false
		return
	var root := widget["root"] as Control
	if bubble == null:
		bubble = PanelContainer.new()
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble.z_index = 2
		bubble.add_theme_stylebox_override("panel", _SpeechBox.make(_SpeechBox.NPC_RIM, 18.0, Vector2(10.0, 6.0)))
		var words := Label.new()
		words.name = "Words"
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble.add_child(words)
		root.add_child(bubble)
		widget["bubble"] = bubble
	var written := bubble.get_node_or_null("Words") as Label
	if written != null:
		var raw_font: Variant = item.get("font")
		# A label's own colour is white, and so is the balloon.
		ToonGui.style_label(written, Color(0.05, 0.05, 0.05), _px(), Color(0, 0, 0, 0), 0)
		# What a Toon says is in plain letters, whatever their name is in.
		if raw_font is Font and bool(item["cog"]):
			written.add_theme_font_override("font", raw_font)
		ToonGui.show_speech(written, chat, _px(), false)
	bubble.visible = true
	var box := bubble.get_theme_stylebox("panel") as _SpeechBox
	if box != null:
		box.cog = bool(item["cog"])
		box.tail = not bool(item.get("bare", false))
		box.tune(_ChatSettings.bubble(String(item.get("chat_kind", ""))), item["arrow"], float(_px()))
		box.pad(Vector2(10.0, 6.0) * _scale)
	bubble.reset_size()
	bubble.position = Vector2((panel_size.x - bubble.size.x) * 0.5, -bubble.size.y - 15.0 * _scale)


func _hide_all() -> void:
	for widget in _widgets:
		(widget["root"] as Control).visible = false


func _make_widget() -> Dictionary:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	root.z_index = 30
	var card := _make_card()
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", card)
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	root.add_child(panel)
	var arrow := TextureRect.new()
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.texture = _ARROW_TEX
	arrow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow.stretch_mode = TextureRect.STRETCH_SCALE
	# rotateArrow scales the 1-unit arrow quad by 0.5, which is about one em.
	arrow.size = Vector2(_TEXT_PX, _TEXT_PX)
	arrow.pivot_offset = arrow.size * 0.5
	root.add_child(arrow)
	if _layer != null:
		_layer.add_child(root)
	var widget := {"root": root, "panel": panel, "label": label, "arrow": arrow, "card": card, "text": "", "font": null}
	panel.gui_input.connect(_on_card.bind(widget))
	panel.mouse_entered.connect(func() -> void:
		if panel.mouse_filter == Control.MOUSE_FILTER_STOP:
			ToonGui.play_sfx(panel, ToonGui.ROLLOVER_SFX))
	return widget


func _on_card(event: InputEvent, widget: Dictionary) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	var who: Variant = widget.get("who")
	if typeof(who) != TYPE_OBJECT or not is_instance_valid(who) or not (who is Node3D):
		return
	(widget["panel"] as Control).accept_event()
	picked.emit(who as Node3D)


func _make_card() -> _TagCard:
	var card := _TagCard.new()
	card.fit(_TEXT_PX)
	return card
