class_name Nametags
extends Node

## One board can follow every toon and cog in an area. The cards themselves are
## drawn by tag_card.gd: steel plates for Cogs, bright bubbles for Toons.

const _TAG_BODY := ["legs", "hands", "torso", "arms", "node", "drop_shadow", "CorpIcon"]
const _LOOKS := preload("res://scenes/toons/tag_looks.gd")
const _TagCard := preload("res://scenes/toons/tag_card.gd")
const _ScreenSettings := preload("res://scenes/shticker/ui_settings.gd")
const _PLATOON := preload("res://scenes/streets/toon_platoon.gd")
const _STAR := preload("res://assets/interiors/hq/name_star.png")
const _HENCHMEN := preload("res://scenes/cogs/henchmen.gd")
const _SpeechBox := preload("res://scenes/chat/speech_box.gd")
const _ChatSettings := preload("res://scenes/shticker/chat_settings.gd")
## A toon's own name stays this color. putOnSuit is the only time it changes.
const _TOON_INK := Color(0.25, 0.28, 0.75, 1.0)
const _GUILD := preload("res://scenes/guilds/guild_book.gd")
const _LEVELS := preload("res://scenes/guilds/guild_levels.gd")
## A Doodle's name.
const PET_INK := Color(0.45, 0.0, 0.61, 1.0)
const _TITLE_INK := Color(0.66, 0.36, 0.05, 1.0)
const _GM_WHISTLE := preload("res://assets/gui/nametag/gm_whistle.png")
const _GM_FIST := preload("res://assets/gui/nametag/gm_fist.png")
const _GM_CONNECTED := preload("res://assets/gui/nametag/gm_connected.png")

## From this number on, the icon over a name is one of the Toon Platoon's stars.
const _STAR_ICON := 100

var camera: Camera3D
var layer: CanvasLayer
## Return true to hide this card for one frame. The toontorial uses it for
## Tom's shop and for a wall between the camera and an NPC.
var occlude: Callable = Callable()

signal cog_clicked(actor: Node3D, tag: Control)
signal friend_clicked(actor: Node3D)
signal toon_clicked(actor: Node3D)

static var picking_friends := false
## The Toons in this Toon's battle while they pick their gags. Somebody who only walks through is
## in the way then, so clicks go past their name.
static var fighters: Array = []

## A scene that plays behind a wall. Nobody outside of it shows a name through that wall: no Cog
## while it is set, and no Toon either once it has the "inside" mark.
static var stage: Node3D
## Part of the view, from the top, that a Cog's balloon keeps out of. The name
## of its attack is written there.
static var kept_clear := 0.0

var _tags: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("nametag_boards")


func has_tag(actor: Node3D) -> bool:
	for item in _tags:
		if is_same(item["actor"], actor):
			return true
	return false


func add(actor: Node3D, text: String, kind: String = "player", text_tint: Color = Color(0, 0, 0, 0)) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text_color := Color(0.25, 0.28, 0.75)
	var face := ToonGui.font()
	if kind == "player":
		text_color = _TOON_INK
	if kind == "pet":
		text_color = PET_INK
	elif kind == "npc":
		text_color = text_tint if text_tint.a > 0.0 else Color(0.93, 0.45, 0.14)
	elif kind == "cog":
		text_color = _TagCard.COG_WORDS
		face = ToonGui.suit_font()
	if kind == "cog":
		panel.add_theme_stylebox_override("panel", _suit_card(text))
	else:
		panel.add_theme_stylebox_override("panel", _toon_card(actor, text_color))
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ToonGui.style_label(label, text_color, 16, Color(0, 0, 0, 0), 0)
	if face:
		label.add_theme_font_override("font", face)
	panel.add_child(label)
	panel.visible = false
	if kind == "cog":
		_TagCard.add_title(panel, label)
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.z_index = 35
		panel.set_meta("cog_name", text.get_slice("\n", 0))
		if actor.get("dept") != null:
			panel.set_meta("dept", String(actor.get("dept")))
		panel.gui_input.connect(_on_cog_tag.bind(panel, actor))
		panel.mouse_entered.connect(_suit_look.bind(panel, label, true))
		panel.mouse_entered.connect(ring.bind(panel))
		panel.mouse_exited.connect(_suit_look.bind(panel, label, false))
	if layer != null:
		layer.add_child(panel)
	# Measured once, from the resting head. A live head would bob the card.
	# The scale is remembered so a teleport hole shrinks the card with the toon.
	# Suit.setHeight puts a cog card one unit above the suit height.
	var born := actor.global_transform.basis.get_scale().y
	# A door marker has no head. The default lift would park its balloon
	# above the top of the view when you stand in front of the door.
	var lift := float(actor.get_meta("nametag_lift", -1.0))
	if lift < 0.0:
		lift = _lift(actor)
	if kind == "cog" and actor.get("height") != null:
		var suit_height := float(actor.get("height"))
		if suit_height > 0.05:
			var suit_scale := born if born > 0.05 else 1.0
			lift = (suit_height + 1.0) * suit_scale
	_tags.append({
		"label": panel,
		"actor": actor,
		"lift": lift,
		"scale": born,
		"kind": kind,
		"plain": text,
		"gm": -1,
	})
	return panel


## Names and speech belong to the world, so they are drawn under the screen UI:
## the chat box, the Laff meter, the task tracker and the battle buttons.
const WORLD_LAYER := 0


## The layer for names and speech that goes with a screen UI layer, and hides with it.
static func under(hud: CanvasLayer) -> CanvasLayer:
	var found := hud.get_node_or_null("WorldTags") as CanvasLayer
	if found == null:
		found = CanvasLayer.new()
		found.name = "WorldTags"
		found.layer = WORLD_LAYER
		hud.add_child(found)
		hud.visibility_changed.connect(func() -> void: found.visible = hud.visible)
		found.visible = hud.visible
	return found


## True when a wall hides all of a name. A lamp in front of part of it does not.
## Each name is looked at every few frames, because the ray walks the room's mesh.
static func behind_wall(actor: Node3D, point: Vector3, the_camera: Camera3D) -> bool:
	var tick := Engine.get_process_frames()
	var since := tick - int(actor.get_meta("occ_at", -100))
	actor.set_meta("occ_at", tick)
	if tick % 8 != int(actor.get_instance_id()) % 8 and since <= 1:
		return bool(actor.get_meta("occ", false))
	var side := the_camera.global_basis.x * 1.6
	var blocked := true
	for spot: Vector3 in [point, point + side, point - side]:
		if not wall_between(actor.get_world_3d(), the_camera.global_position, spot):
			blocked = false
			break
	actor.set_meta("occ", blocked)
	return blocked


## Toons and Cogs do not count as walls.
static func wall_between(world: World3D, from: Vector3, to: Vector3) -> bool:
	if world == null:
		return false
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.collide_with_areas = false
	query.hit_back_faces = true
	var skip: Array[RID] = []
	for _look in 5:
		query.exclude = skip
		var hit := world.direct_space_state.intersect_ray(query)
		if hit.is_empty() or (hit["position"] as Vector3).distance_to(to) < 0.45:
			return false
		var body := hit["collider"] as Node
		if not (body is CharacterBody3D) and not body.has_meta("do_id") and not (body.get_parent() != null and body.get_parent().has_meta("do_id")):
			return true
		skip.append(hit["rid"])
	return false


## The margin board reads these. The 3D card stays up while the head is on screen.
func cards() -> Array:
	var rows: Array = []
	for item in _tags:
		# A Cog behind a shut door has no name at the edge of the screen either.
		var hidden: Variant = item.get("actor")
		if is_instance_valid(hidden) and (bool((hidden as Node).get_meta("office_hidden", false)) or bool((hidden as Node).get_meta("name_away", false)) or bool((hidden as Node).get_meta("undercover", false))):
			continue
		# Nor does a Toon whose name is still a secret.
		if is_instance_valid(hidden) and bool((hidden as Node).get_meta("mystery", false)):
			continue
		# The Toons who live here would fill the edges of the screen all day long.
		if is_instance_valid(hidden) and bool((hidden as Node).get_meta("at_home", false)):
			continue
		rows.append({
			"actor": item.get("actor"),
			"kind": String(item.get("kind", "")),
			"plain": String(item.get("plain", "")),
			"lift": float(item.get("lift", 3.2)),
		})
	return rows


## putOnSuit. The toon's card becomes the suit card for the elevator ride.
func dress_suit(actor: Node3D, text: String, lift: float, head: Node3D = null) -> void:
	for item in _tags:
		if item.get("actor") != actor:
			continue
		if not item.has("toon_plain"):
			item["toon_plain"] = String(item.get("plain", ""))
			item["toon_lift"] = float(item.get("lift", 3.6))
			var kept := _TOON_INK
			var current := item["label"] as Control
			var named := current.get_child(0) as Label if current != null else null
			if named != null:
				kept = named.get_theme_color("font_color")
			item["toon_ink"] = kept
		item["plain"] = text
		item["lift"] = lift
		if head != null:
			item["suit_head"] = head
		var panel := item["label"] as Control
		var written := panel.get_child(0) as Label if panel != null else null
		if written != null:
			written.text = text
			written.add_theme_font_override("font", ToonGui.suit_font())
			written.add_theme_color_override("font_color", _TagCard.COG_WORDS)
		if panel != null:
			panel.add_theme_stylebox_override("panel", _suit_card(text))
		return


## A disguise is a whole Cog tall, but the Toon's own small head sits on it. The
## original left the name where the Cog's head would have been, floating well
## clear of the Toon. This follows the head slowly, so the name does not bob with
## the walk, and comes down after a jump out of a teleport hole.
func _sit_on_head(item: Dictionary, actor: Node3D) -> void:
	var raw: Variant = item["suit_head"]
	if not is_instance_valid(raw) or not (raw is Node3D):
		item.erase("suit_head")
		return
	if not item.has("suit_shapes"):
		item["suit_shapes"] = (raw as Node3D).find_children("*", "GeometryInstance3D", true, false)
	var top := -INF
	for node: Variant in item["suit_shapes"]:
		if not is_instance_valid(node):
			continue
		var shape := node as GeometryInstance3D
		if shape != null and shape.is_visible_in_tree():
			top = maxf(top, (shape.global_transform * shape.get_aabb()).end.y)
	var grown := actor.global_transform.basis.get_scale().y / maxf(float(item.get("scale", 1.0)), 0.05)
	if top == -INF or grown < 0.5:
		return
	var lift := (top - actor.global_position.y + 0.3) / grown
	var follow := 1.0 - exp(-3.0 * get_process_delta_time())
	item["lift"] = lerpf(float(item["lift"]), lift, follow if item.has("suit_met") else 1.0)
	item["suit_met"] = true


func undress_suit(actor: Node3D) -> void:
	for item in _tags:
		if item.get("actor") != actor:
			continue
		if not item.has("toon_plain"):
			return
		var text := String(item["toon_plain"])
		item["plain"] = text
		item["lift"] = float(item["toon_lift"])
		var restored: Color = item.get("toon_ink", _TOON_INK)
		item.erase("toon_plain")
		for key: String in ["suit_head", "suit_shapes", "suit_met"]:
			item.erase(key)
		item.erase("toon_lift")
		item.erase("toon_ink")
		var panel := item["label"] as Control
		var written := panel.get_child(0) as Label if panel != null else null
		if written != null:
			written.text = text
			written.add_theme_color_override("font_color", restored)
			written.add_theme_font_override("font", ToonGui.font())
		item["tag_look"] = []
		if panel != null:
			panel.add_theme_stylebox_override("panel", _toon_card(actor, restored))
		return


func release(actor: Node3D) -> void:
	var kept: Array[Dictionary] = []
	for item in _tags:
		var raw: Variant = item.get("actor")
		var label := item["label"] as Control
		if raw == actor:
			if is_instance_valid(label):
				label.queue_free()
			var icon: TextureRect = item.get("icon")
			if icon != null and is_instance_valid(icon):
				icon.queue_free()
			_free_chat(item)
			continue
		kept.append(item)
	_tags = kept


## Rooms inside buildings are built high above the street, one group's over another's. A name
## further up or down than this is on another level, so it is not shown through the floor.
const _LEVEL := 60.0

## A Cog's name is fully there up to the first distance from the camera, and gone at the second.
const COG_NEAR := 50.0
const COG_FAR := 75.0


func _off_stage(item: Dictionary, actor: Node3D) -> bool:
	if bool(actor.get_meta("behind_doors", false)):
		return true
	if not is_instance_valid(stage) or stage.is_ancestor_of(actor):
		return false
	return String(item.get("kind", "")) == "cog" or stage.has_meta("inside")


## How much of its name a Cog shows from here. The big bosses fill their own rooms, and keep theirs.
func _nearness(actor: Node3D, point: Vector3) -> float:
	if not actor is StreetCog:
		return 1.0
	return 1.0 - smoothstep(COG_NEAR, COG_FAR, camera.global_position.distance_to(point))



func place() -> void:
	if camera == null:
		return
	var kept: Array[Dictionary] = []
	for item in _tags:
		var label := item["label"] as Control
		var raw: Variant = item.get("actor")
		if not is_instance_valid(raw):
			if is_instance_valid(label):
				label.queue_free()
			var gone: TextureRect = item.get("icon")
			if gone != null and is_instance_valid(gone):
				gone.queue_free()
			_free_chat(item)
			continue
		var actor := raw as Node3D
		if actor == null or not actor.visible or not actor.is_visible_in_tree() or _off_stage(item, actor):
			if is_instance_valid(label):
				label.visible = false
			_hide_icon(item)
			_hide_chat(item)
			kept.append(item)
			continue
		kept.append(item)
		if String(item.get("kind", "")) == "pet":
			item["plain"] = String(actor.call("pet_title"))
		_sync_gm(item)
		_sync_look(item, actor)
		_sync_guild(item, actor)
		if item.has("suit_head"):
			_sit_on_head(item, actor)
		var lift := float(item.get("lift", 3.6))
		var born := float(item.get("scale", 1.0))
		var now := actor.global_transform.basis.get_scale().y
		if born > 0.05 and now > 0.001:
			lift *= now / born
		if actor is ToonActor:
			lift = (actor as ToonActor).effect_lift(lift)
		if actor.has_method("head_top"):
			lift = maxf(lift, float(actor.call("head_top")) + 0.6)
		# A boss whose defeat takes him up off the floor takes his words along.
		lift += float(actor.get_meta("tag_lift", 0.0))
		var point := actor.global_position + Vector3(0.0, lift, 0.0) + (actor.get_meta("tag_move", Vector3.ZERO) as Vector3)
		# Somebody whose clip walks them away from where they stand keeps their name overhead.
		var feet: Variant = actor.get_meta("tag_over") if actor.has_meta("tag_over") else null
		if is_instance_valid(feet):
			point.x = (feet as Node3D).global_position.x
			point.z = (feet as Node3D).global_position.z
		if actor.has_method("tag_point"):
			# The C.R.D. leans and drops his head. His name goes with it, and is
			# gone once he is under the floor.
			point = actor.call("tag_point")
			item["lift"] = point.y - actor.global_position.y
			if point.y < actor.global_position.y:
				label.visible = false
				_hide_icon(item)
				_hide_chat(item)
				continue
		var shown := _nearness(actor, point)
		if shown <= 0.01 and Time.get_ticks_msec() >= int(actor.get_meta("chat_until", 0)):
			label.visible = false
			_hide_icon(item)
			_hide_chat(item)
			continue
		if String(item.get("kind", "")) == "cog" and _too_tall(actor, point):
			_say_from_top(item, label, actor, point)
			continue
		if bool(actor.get_meta("hush", false)) or bool(actor.get_meta("name_away", false)) or Engine.get_process_frames() - int(actor.get_meta("starred", -9)) < 3:
			# The Toontorial's speech bubble stands where this card would be, and so
			# does the star for a skipped phase.
			label.visible = false
			_hide_icon(item)
			_hide_chat(item)
			continue
		# The Toon in the V.P.'s cage shouts from high above, and is meant to be heard.
		var far_shout := bool(actor.get_meta("mystery", false)) and String(actor.get_meta("chat_line", "")) != ""
		if not far_shout and (absf(point.y - camera.global_position.y) > _LEVEL or (occlude.is_valid() and bool(occlude.call(actor, point)))):
			label.visible = false
			_hide_icon(item)
			_hide_chat(item)
			continue
		if camera.is_position_behind(point):
			label.visible = false
			_hide_icon(item)
			_hide_chat(item)
			continue
		# Suit nametags are world cards on the cog. An off-screen suit does not
		# leave its name pinned to the edge of the view.
		if String(item.get("kind", "")) == "cog" and not _in_view(point):
			label.visible = false
			_hide_icon(item)
			_hide_chat(item)
			continue
		# In a battle the health card shows the name. The tag can still be clicked.
		var carded := Engine.get_process_frames() - int(actor.get_meta("carded", -9)) < 3
		if not carded:
			_fit(label, point, float(actor.get_meta("nametag_scale", 1.0)))
		label.modulate.a = 0.0 if carded else shown
		_place(label, point)
		_place_icon(item, label)
		_arm_friend(item, label)
		_place_chat(item, label, actor)
		if bool(actor.get_meta("mystery", false)):
			# What they say still shows, only not who they are.
			label.visible = false
			_hide_icon(item)
	_tags = kept


func _on_cog_tag(event: InputEvent, tag: Control, actor: Node3D) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	var label := tag.get_child(0) as Label
	if mouse.pressed:
		tag.set_meta("suit_down", true)
		if label != null:
			_suit_colors(tag, label, _TagCard.Look.DOWN)
	else:
		tag.set_meta("suit_down", false)
		if label != null:
			_suit_look(tag, label, true)
	if not mouse.pressed:
		return
	var host := get_parent()
	if host != null and host.has_method("in_cutscene") and bool(host.call("in_cutscene")):
		return
	tag.accept_event()
	ToonGui.play_sfx(self, ToonGui.CLICK_SFX)
	_open_cog_card(actor, tag)
	cog_clicked.emit(actor, tag)


func _open_cog_card(actor: Node3D, tag: Control) -> void:
	if not is_instance_valid(actor) or actor.get("cog_level") == null:
		return
	var host := _cog_card_host()
	var panel := host.get_node_or_null("CogPanel") as CogPanel
	if panel == null:
		panel = CogPanel.new()
		panel.name = "CogPanel"
		host.add_child(panel)
	var cog_name := String(tag.get_meta("cog_name", "Cog"))
	var dept := String(tag.get_meta("dept", "c"))
	panel.show_cog(actor, cog_name, dept)


func _cog_card_host() -> Node:
	var scene := get_tree().current_scene if get_tree() != null else null
	if scene != null:
		var toon := scene.find_child("PlaygroundToon", true, false)
		if toon != null:
			var hud := toon.get_node_or_null("Hud")
			if hud != null:
				return hud
	if layer != null:
		return layer
	return self


func _on_friend_tag(event: InputEvent, actor: Node) -> void:
	if not picking_friends:
		return
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if not (actor is Node3D) or not is_instance_valid(actor):
		return
	get_viewport().set_input_as_handled()
	click_toon(actor as Node3D)


func _on_toon_tag(event: InputEvent, actor: Node) -> void:
	if picking_friends:
		return
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if not (actor is Node3D) or not is_instance_valid(actor):
		return
	get_viewport().set_input_as_handled()
	click_toon(actor as Node3D)


## NametagGlobals.setRolloverSound. Only for a name that does something when it is clicked.
func ring(panel: Control) -> void:
	if panel.mouse_filter == Control.MOUSE_FILTER_STOP:
		ToonGui.play_sfx(self, ToonGui.ROLLOVER_SFX)


## The same Toon's name at the edge of the screen does what the one over their head does.
func click_toon(actor: Node3D) -> void:
	ToonGui.play_sfx(self, ToonGui.CLICK_SFX)
	if actor.has_method("name_clicked"):
		actor.call("name_clicked")
	elif picking_friends:
		friend_clicked.emit(actor)
	else:
		toon_clicked.emit(actor)


static func walks_by(actor: Variant) -> bool:
	return not fighters.is_empty() and not picking_friends and not actor in fighters


func _arm_friend(item: Dictionary, panel: Control) -> void:
	var kind := String(item.get("kind", ""))
	if kind != "player" and kind != "toon" and kind != "pet":
		return
	if not panel.has_meta("rings"):
		panel.set_meta("rings", true)
		panel.mouse_entered.connect(ring.bind(panel))
	if kind == "pet" and (picking_friends or not fighters.is_empty()):
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	# Another toon's nametag opens ToonAvatarPanel. Pick-a-friend still wins.
	if kind == "toon" and walks_by(item.get("actor")):
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	if kind == "pet" or kind == "toon" and not picking_friends:
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.z_index = 36
		if not panel.has_meta("toon_hook"):
			panel.set_meta("toon_hook", true)
			var other: Variant = item.get("actor")
			panel.gui_input.connect(_on_toon_tag.bind(other))
		return
	if picking_friends:
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.z_index = 36
		if not panel.has_meta("friend_hook"):
			panel.set_meta("friend_hook", true)
			var actor: Variant = item.get("actor")
			panel.gui_input.connect(_on_friend_tag.bind(actor))
		return
	if panel.has_meta("friend_hook") and not panel.has_meta("toon_hook"):
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.mouse_default_cursor_shape = Control.CURSOR_ARROW


func _place_chat(item: Dictionary, label: Control, actor: Node3D) -> void:
	var line := String(actor.get_meta("chat_line", ""))
	var until := int(actor.get_meta("chat_until", 0))
	if line == "" or Time.get_ticks_msec() >= until:
		_hide_chat(item)
		return
	var bubble := _chat_panel(item)
	var words := bubble.get_node_or_null("Words") as Label
	var px := 18
	if words != null:
		var face := ToonGui.font()
		var name_label := label.get_child(0) as Label
		if name_label != null:
			px = maxi(name_label.get_theme_font_size("font_size"), 12)
			var named := name_label.get_theme_font("font")
			# A name can be in fancy letters. What a Toon says is in the plain ones.
			if named != null and String(item.get("kind", "")) == "cog":
				face = named
		words.add_theme_font_override("font", face)
		words.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05))
		ToonGui.show_speech(words, line, px)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bubble.visible = label.visible and Time.get_ticks_msec() >= int(actor.get_meta("edge_chat", 0))
	var box := bubble.get_theme_stylebox("panel") as _SpeechBox
	if box != null:
		var card := label.get_theme_stylebox("panel") as _TagCard
		var edge := card.trim if card != null else _SpeechBox.TOON_RIM
		if String(item.get("kind", "")) == "npc":
			edge = _SpeechBox.NPC_RIM
		box.tune(_ChatSettings.bubble(String(actor.get_meta("chat_kind", ""))), edge, float(px))
	bubble.reset_size()
	# NametagFloat shows a name or the words, never both. The words point where the
	# speaker's name was, and the name is back as soon as they are done.
	var spot := label.position + Vector2(label.size.x * 0.5, label.size.y)
	var view := camera.get_viewport().get_visible_rect()
	ToonGui.seat_bubble(bubble, spot, view)
	if bubble.visible and String(item.get("kind", "")) == "npc":
		ToonGui.clear_of_chat(bubble, spot, view)
	if String(item.get("kind", "")) == "cog" and camera != null:
		bubble.position.y = maxf(bubble.position.y, camera.get_viewport().get_visible_rect().size.y * kept_clear)
	if bubble.visible:
		_take_clicks(bubble, label)
		label.visible = false
		_hide_icon(item)


## A Toon or a Cog who is talking can still be clicked on, by its words.
func _take_clicks(bubble: Control, label: Control) -> void:
	bubble.mouse_filter = label.mouse_filter
	bubble.mouse_default_cursor_shape = label.mouse_default_cursor_shape
	if bubble.has_meta("passes_on"):
		return
	bubble.set_meta("passes_on", true)
	bubble.gui_input.connect(func(event: InputEvent) -> void:
		if is_instance_valid(label):
			label.gui_input.emit(event))


func _chat_panel(item: Dictionary) -> PanelContainer:
	var existing: PanelContainer = item.get("chat")
	if existing != null and is_instance_valid(existing):
		return existing
	var bubble := PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.z_index = 16
	bubble.add_theme_stylebox_override("panel", _SpeechBox.make(_SpeechBox.TOON_RIM, 18.0, Vector2(12.0, 8.0), String(item.get("kind", "")) == "cog"))
	var words := Label.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ToonGui.style_label(words, Color(0.05, 0.05, 0.08), 18, Color(0, 0, 0, 0), 0)
	bubble.add_child(words)
	bubble.visible = false
	if layer != null:
		layer.add_child(bubble)
	item["chat"] = bubble
	return bubble


func _hide_chat(item: Dictionary) -> void:
	var bubble: PanelContainer = item.get("chat")
	if bubble != null and is_instance_valid(bubble):
		bubble.visible = false


func _free_chat(item: Dictionary) -> void:
	var bubble: PanelContainer = item.get("chat")
	if bubble != null and is_instance_valid(bubble):
		bubble.queue_free()


func _lift(actor: Node3D) -> float:
	var head := _find(actor, "def_head")
	if head:
		var scale := actor.global_transform.basis.get_scale().y
		if scale < 0.05:
			scale = 1.0
		var neck := head.global_position.y - actor.global_position.y
		if actor is ToonActor:
			# place() adds what a cheesy effect does, so it starts from the plain height.
			neck = (actor as ToonActor).effect_unlift(neck)
		return neck + 0.96 * scale
	var top := -1.0
	for node in actor.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null or _TAG_BODY.has(String(mesh.name)):
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		top = maxf(top, box.position.y + box.size.y)
	if top >= 0.0:
		return top - actor.global_position.y + 0.04
	return 3.6


## A Cog in the middle of its attack whose head is above the top of the view.
## The rest of it is still on screen, so its words should be as well.
func _too_tall(actor: Node3D, point: Vector3) -> bool:
	# The C.R.D.'s words go to the edge of the screen, clear of his health bar.
	if bool(actor.get_meta("edge_quiet", false)):
		return false
	if String(actor.get_meta("chat_line", "")) == "" or Time.get_ticks_msec() >= int(actor.get_meta("chat_until", 0)):
		return false
	if camera.is_position_behind(point) or camera.unproject_position(point).y >= 0.0:
		return false
	return _in_view(actor.global_position.lerp(point, 0.5))


## The name stays above the view. The balloon is pushed down until all of it shows.
func _say_from_top(item: Dictionary, label: Control, actor: Node3D, point: Vector3) -> void:
	_fit(label, point, float(actor.get_meta("nametag_scale", 1.0)))
	_place(label, point)
	_hide_icon(item)
	_place_chat(item, label, actor)
	label.visible = false


## Nametag3d grows a card with the square root of its distance, up to fifty
## feet. A name still shrinks as it moves off, but far less than its owner does.
func _fit(panel: Control, point: Vector3, tag_scale := 1.0) -> void:
	var away := clampf(camera.global_position.distance_to(point), 1.0, 50.0)
	var tall := 0.055 * sqrt(away) * tag_scale
	var here := camera.unproject_position(point)
	var above := camera.unproject_position(point + camera.global_basis.y * tall)
	var px := int(clampi(int(absf(here.y - above.y)), 12, 36) * _ScreenSettings.words_up())
	var label := panel.get_child(0) as Label
	if label:
		label.add_theme_font_size_override("font_size", px)
		label.add_theme_constant_override("line_spacing", -maxi(int(px * 0.12), 1))
		_fit_guild(panel, label, px)
		var title := panel.get_node_or_null("Title") as Label
		if title != null:
			title.add_theme_font_size_override("font_size", px)
			title.add_theme_constant_override("line_spacing", -maxi(int(px * 0.12), 1))
	var card := panel.get_theme_stylebox("panel") as _TagCard
	if card != null and card.px != px:
		card.fit(px)


func _suit_card(text: String) -> _TagCard:
	var card := _TagCard.new()
	card.cog = true
	card.dept = _TagCard.dept_in(text)
	card.lines = text.count("\n") + 1
	card.henchman = text.contains(_HENCHMEN.TITLE)
	card.fit(16)
	return card


## A Toon's edge is the color of its head, kept strong enough to show on white.
func _toon_card(actor: Node3D, ink: Color) -> _TagCard:
	var card := _TagCard.new()
	card.trim = ink.lightened(0.15)
	var style := actor.get("_style") as ToonStyle
	if style != null:
		var fur := style.painted_color("head")
		card.trim = Color.from_hsv(fur.h, clampf(fur.s * 1.2, 0.0, 1.0), clampf(fur.v, 0.3, 0.85))
	card.fit(16)
	return card


func _suit_look(panel: Control, label: Label, over: bool) -> void:
	if over and bool(panel.get_meta("suit_down", false)):
		return
	if not over:
		panel.set_meta("suit_down", false)
	_suit_colors(panel, label, _TagCard.Look.OVER if over else _TagCard.Look.READY)


func _suit_colors(panel: Control, label: Label, look: _TagCard.Look) -> void:
	var card := panel.get_theme_stylebox("panel") as _TagCard
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if card != null:
		card.set_look(look)
	label.add_theme_color_override("font_color", _TagCard.COG_WORDS_OVER if look == _TagCard.Look.OVER else _TagCard.COG_WORDS)


func _in_view(point: Vector3) -> bool:
	if not camera.is_position_in_frustum(point):
		return false
	var view := camera.get_viewport().get_visible_rect()
	return view.has_point(camera.unproject_position(point))


func _place(control: Control, world: Vector3) -> void:
	var view := camera.get_viewport().get_visible_rect().size
	if view.x < 2.0 or view.y < 2.0:
		control.visible = false
		return
	control.reset_size()
	var screen := camera.unproject_position(world)
	control.position = screen - control.size * Vector2(0.5, 1.0)
	control.visible = true


## The name tag and the name font this Toon has on. They are worn like a hat is, so a change
## in the wardrobe or by another player shows right away.
func _sync_look(item: Dictionary, actor: Node3D) -> void:
	var kind := String(item.get("kind", ""))
	if (kind != "player" and kind != "toon") or item.has("toon_plain"):
		return
	var worn: Dictionary = actor.get_meta("accessories", {})
	var wanted := [int(worn.get("nametag", -1)), int(worn.get("font", -1))]
	if item.get("tag_look", [-1, -1]) == wanted:
		return
	item["tag_look"] = wanted
	item.erase("under")
	var panel := item["label"] as Control
	var card := panel.get_theme_stylebox("panel") as _TagCard
	var words := panel.get_child(0) as Label
	if card == null or words == null:
		return
	card.design = _LOOKS.design_in(worn)
	card.fit(card.px)
	var face := _LOOKS.font_in(worn)
	words.add_theme_font_override("font", face if face != null else ToonGui.font())
	words.add_theme_color_override("font_color", (_LOOKS.LOOKS.get(card.design, {}) as Dictionary).get("ink", _TOON_INK))


## A Toon's title and guild are written under its name, in smaller letters.
func _sync_guild(item: Dictionary, actor: Node3D) -> void:
	var kind := String(item.get("kind", ""))
	if kind != "player" and kind != "toon":
		return
	var wanted: PackedStringArray = ["", "", "0"]
	if not item.has("toon_plain"):
		if bool(actor.get_meta("my_tag", false)):
			var tasks := ToonTasks.live()
			wanted = [tasks.title_text() if tasks != null else "", _GUILD.called(), str(_GUILD.ink())]
		else:
			wanted = [String(actor.get_meta("title", "")), String(actor.get_meta("guild", "")), str(actor.get_meta("guild_ink", 0))]
	if item.get("under", PackedStringArray(["", "", "0"])) == wanted:
		return
	item["under"] = wanted
	var panel := item["label"] as Control
	var under := panel.get_node_or_null("Under") as VBoxContainer
	if under == null:
		under = VBoxContainer.new()
		under.name = "Under"
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		under.size_flags_vertical = Control.SIZE_SHRINK_END
		under.add_theme_constant_override("separation", -2)
		for ink: Color in [_TITLE_INK, _LEVELS.INKS[0]]:
			var line := Label.new()
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ToonGui.style_label(line, ink, 12, Color(0, 0, 0, 0), 0)
			under.add_child(line)
		panel.add_child(under)
	for index in 2:
		var line := under.get_child(index) as Label
		line.text = wanted[index]
		line.visible = wanted[index] != ""
	# A dark card needs lighter words.
	var card := panel.get_theme_stylebox("panel") as _TagCard
	var pale := 0.65 if card != null and (_LOOKS.LOOKS.get(card.design, {}) as Dictionary).has("ink") else 0.0
	(under.get_child(0) as Label).add_theme_color_override("font_color", _TITLE_INK.lightened(pale))
	(under.get_child(1) as Label).add_theme_color_override("font_color", _LEVELS.ink(int(wanted[2])).lightened(pale))
	under.visible = wanted[0] != "" or wanted[1] != ""


## The name keeps the top of the card, and leaves room under it for the rest.
func _fit_guild(panel: Control, label: Label, px: int) -> void:
	var under := panel.get_node_or_null("Under") as VBoxContainer
	if under == null:
		return
	if not under.visible:
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.custom_minimum_size.y = 0.0
		return
	for line: Label in under.get_children():
		line.add_theme_font_size_override("font_size", maxi(int(px * 0.72), 10))
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.custom_minimum_size.y = 0.0
	label.custom_minimum_size.y = label.get_minimum_size().y + under.get_combined_minimum_size().y * 0.86


func _sync_gm(item: Dictionary) -> void:
	var wanted := 0
	var actor := item.get("actor") as Node
	if String(item.get("kind", "")) == "player":
		wanted = MagicWords.gm_type()
	elif actor != null and actor.has_meta("gm"):
		wanted = int(actor.get_meta("gm"))
	# setTrophyScore. A game master's own icon comes first.
	if wanted <= 0 and actor != null and String(item.get("kind", "")) in ["player", "toon"]:
		var mine := String(item["kind"]) == "player"
		if not mine or bool(actor.get_meta("my_tag", false)):
			var star := _PLATOON.star_of(ToonNet.district_id(), ToonRoster.avatar_id() if mine else int(actor.get_meta("av", 0)), String(item.get("plain", "")))
			if star >= 0:
				wanted = _STAR_ICON + star
	var panel := item["label"] as Control
	var written := panel.get_child(0) as Label if panel != null else null
	var plain := String(item.get("plain", ""))
	if written != null and written.text != plain:
		written.text = plain
	if int(item.get("gm", -1)) == wanted:
		return
	item["gm"] = wanted
	if wanted <= 0:
		var old: TextureRect = item.get("icon")
		if old != null and is_instance_valid(old):
			old.queue_free()
		item.erase("icon")
		return
	var icon: TextureRect = item.get("icon")
	if icon == null or not is_instance_valid(icon):
		icon = TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if layer != null:
			layer.add_child(icon)
		item["icon"] = icon
	icon.modulate = _PLATOON.STARS[wanted - _STAR_ICON][1] if wanted >= _STAR_ICON else Color.WHITE
	icon.texture = _gm_texture(wanted)


func _gm_texture(kind: int) -> Texture2D:
	if kind >= _STAR_ICON:
		return _STAR
	if kind == 3:
		return _GM_FIST
	if kind == 4:
		return _GM_CONNECTED
	return _GM_WHISTLE


func _hide_icon(item: Dictionary) -> void:
	var icon: TextureRect = item.get("icon")
	if icon != null and is_instance_valid(icon):
		icon.visible = false


func _place_icon(item: Dictionary, panel: Control) -> void:
	var icon: TextureRect = item.get("icon")
	if icon == null or not is_instance_valid(icon):
		return
	if not panel.visible:
		icon.visible = false
		return
	var written := panel.get_child(0) as Label
	var px := 16.0
	if written != null:
		px = float(written.get_theme_font_size("font_size"))
	# The name icon sits at the name word's origin. The word is centered,
	# and ImpressBT at line height 1 fills z -0.2 to 0.8, so the card
	# center is z 0.3. whistleIcon's quad center is z 1.162. setScale(4)
	# and setZ(-2.5) put that center at z 2.15, centered above the card.
	var card_center_z := 0.3
	var center_z := (0.920009 + 1.4047) * 0.5 * 4.0 - 2.5
	var side := 0.484686 * 4.0 * px
	var turn := fmod(float(Time.get_ticks_msec()) / 3000.0, 1.0) * TAU
	var which := int(item.get("gm", 0)) - _STAR_ICON
	if which >= 0:
		side = float(_PLATOON.STARS[which][2]) * px
		center_z = float(_PLATOON.STARS[which][3])
		turn = deg_to_rad(fmod(Time.get_ticks_msec() * 0.001 * float(_PLATOON.STARS[which][4]), 360.0))
	var center := Vector2(panel.position.x + panel.size.x * 0.5, panel.position.y + panel.size.y * 0.5 - (center_z - card_center_z) * px)
	if which >= 0:
		# A title and a guild make the card taller, and the star stays clear of the words.
		center.y = minf(center.y, panel.position.y - side * 0.3)
	icon.custom_minimum_size = Vector2(side, side)
	icon.size = Vector2(side, side)
	icon.pivot_offset = icon.size * 0.5
	icon.rotation = turn
	icon.position = center - icon.size * 0.5
	icon.visible = true


func _find(root: Node, node_name: String) -> Node3D:
	if root.name == node_name and root is Node3D:
		return root as Node3D
	var found := root.find_child(node_name, true, false)
	return found as Node3D
