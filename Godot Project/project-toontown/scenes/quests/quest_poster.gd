class_name QuestPoster
extends Control

## One poster from the Shticker Book task page: a bright card with a colored band for its
## headline. The words and pictures keep the places they had on the original scroll.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _ICONS := preload("res://scenes/quests/task_icons.gd")
const _REEL := preload("res://scenes/quests/task_reel.gd")
const _WORDS := preload("res://scenes/quests/taskline/task_words.gd")
## QuestPoster colors the picture square. Cog tasks are blue, the trolley is light blue.
const _BLUE := Color(0.34, 0.45, 0.98)
const _LIGHT_BLUE := Color(0.25, 0.68, 1.0)
const _GREEN := Color(0.35, 0.8, 0.4)
const _BROWN := Color(0.86, 0.56, 0.26)
const _BEAN := preload("res://assets/gui/quests/icons/bean.png")
const _SHOPS := "res://assets/interiors/shops/shops.json"
const _DONE := Color(0.25, 0.75, 0.35)
const _RANGERS := preload("res://scenes/resistance/resistance_toon.gd")
const _INK := Color(0.16, 0.12, 0.3)
const _RIBBON := preload("res://scenes/quests/prize_ribbon.gd")
const _LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _WATCH := preload("res://scenes/quests/shop_watch.gd")
## How far the red note reaches below the poster, as part of its height.
const NOTE_TALL := 0.2

## The place on its own, and the line on how the task is done that goes under it.
## How far to each side of the middle two pictures stand.
const _SIDE := 0.156

## The picture of the Toon a finished task goes back to.
var _return_port: SubViewport
var _place := ""
var _how := ""
var _card: Control
var _headline: Label
var _caption: Label
var _where: Label
var _bar: Panel
var _progress := ""
var _bar_on := false
var _bar_value := 0.0
var _quest_id: Label
var _reward_text := ""
var _know := false
var _choosing := false
## QuestBookPoster shrinks the body type. The choice card and the briefing keep the full poster.
var _journal := false
## The jellybeans this task pays, on the right side of the scroll.
var _bean: TextureRect
var _beans: Label
var _return: Label
## The Teleport button and its price. Only the journal offers it.
var _trip: TextureButton
var _trip_bean: TextureRect
var _trip_cost: Label
var _left_name: Label
var _right_name: Label
var _aux: Label
var _badge: Panel
var _count: Label
var _badge_box: StyleBoxFlat
var _frame: TextureRect
var _icon: TextureRect
## Takes the picture's place when several things would finish the task. The right one is for
## the Cogs who have a lost item.
var _reel: _REEL
var _right_reel: _REEL
var _right_frame: TextureRect
var _right_icon: TextureRect
var _port: SubViewport
var _right_port: SubViewport
var _officer_port: SubViewport
static var _npc_dna: Dictionary = {}
static var _npcs_ready := false
var _head_code := ""
var _icon_fit := 0.8
var _right_fit := 0.8
var _complete := false
## This task leaves the choice between three Cog facilities to the Toon.
var _choices := false
var _split := false
var _hovered := false
var _trackable := false
var _tracked := false
var _task_id := 0
var _line_mark: Texture2D
var _tracking: Label
var _hover_tween: Tween
## Where the caption ends, so the place never runs into it.
var _caption_low := 0.0
## The Cogs have the building this task leads to: the districts where it is open.
var _held: Dictionary = {}


func _init() -> void:
	# The book cover sits under the posters and would take the hover otherwise.
	mouse_filter = MOUSE_FILTER_STOP
	mouse_entered.connect(_hover_in)
	mouse_exited.connect(_hover_out)
	var card := Control.new()
	_card = card
	card.draw.connect(_draw_card)
	card.mouse_filter = MOUSE_FILTER_IGNORE
	card.set_anchors_preset(PRESET_FULL_RECT)
	card.offset_left = 0
	card.offset_top = 0
	card.offset_right = 0
	card.offset_bottom = 0
	add_child(card)
	_frame = TextureRect.new()
	_frame.self_modulate = Color.TRANSPARENT
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = MOUSE_FILTER_IGNORE
	_frame.visible = false
	add_child(_frame)
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = MOUSE_FILTER_IGNORE
	_icon.visible = false
	add_child(_icon)
	_reel = _REEL.new()
	add_child(_reel)
	_right_frame = TextureRect.new()
	_right_frame.self_modulate = Color.TRANSPARENT
	_right_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_right_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_right_frame.mouse_filter = MOUSE_FILTER_IGNORE
	_right_frame.visible = false
	add_child(_right_frame)
	_right_icon = TextureRect.new()
	_right_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_right_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_right_icon.mouse_filter = MOUSE_FILTER_IGNORE
	_right_icon.visible = false
	for picture: TextureRect in [_icon, _right_icon]:
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_right_icon)
	_right_reel = _REEL.new()
	add_child(_right_reel)
	_reel.filled.connect(_icon.hide)
	_right_reel.filled.connect(_right_icon.hide)
	_return = _label()
	_left_name = _label()
	_right_name = _label()
	_aux = _label()
	_aux.visible = false
	_return.visible = false
	_left_name.visible = false
	_right_name.visible = false
	_badge = Panel.new()
	_badge.mouse_filter = MOUSE_FILTER_IGNORE
	_badge_box = StyleBoxFlat.new()
	_badge_box.bg_color = Color(0.92, 0.25, 0.22)
	_badge_box.border_color = _INK
	_badge_box.set_border_width_all(2)
	_badge_box.anti_aliasing_size = 0.6
	_badge.add_theme_stylebox_override("panel", _badge_box)
	add_child(_badge)
	_count = Label.new()
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.mouse_filter = MOUSE_FILTER_IGNORE
	_badge.add_child(_count)
	_tracking = _label()
	_tracking.text = "Tracking"
	_tracking.visible = false
	_tracking.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_headline = _label()
	_caption = _label()
	_where = _label()
	_bar = Panel.new()
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_bar.visible = false
	_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	_bean = TextureRect.new()
	_bean.texture = _BEAN
	_bean.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bean.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bean.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bean.mouse_filter = MOUSE_FILTER_IGNORE
	_bean.visible = false
	add_child(_bean)
	_beans = _label()
	_beans.autowrap_mode = TextServer.AUTOWRAP_OFF
	_beans.visible = false
	_quest_id = _label()
	_quest_id.autowrap_mode = TextServer.AUTOWRAP_OFF
	_quest_id.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quest_id.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quest_id.visible = false
	layout(Vector2(230, 180))


## QuestBookPoster is image_scale (0.8, 1, 0.58) and then scaled by 1.06.
func layout(card: Vector2) -> void:
	custom_minimum_size = card
	size = card
	_card.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_badge_box.bg_color = Color(0.9, 0.62, 0.05) if _tracked else Color(0.92, 0.25, 0.22)
	_place_tracking(card)
	_badge.size = Vector2.ONE * card.y * 0.14
	_place_quest_id(card)
	_place_beans(card)
	_place_trip(card)
	_badge_box.set_corner_radius_all(maxi(int(_badge.size.x * 0.5), 1))
	_count.position = Vector2.ZERO
	_count.size = _badge.size
	var body := maxi(int(card.y * 0.051), 11)
	# A number such as 1500 only fits the circle when it is smaller.
	ToonGui.style_label(_count, Color.WHITE, body if _count.text.length() < 4 else maxi(int(body * 0.85), 8), Color(0, 0, 0), 1)
	if _complete:
		_place_sign(_headline, 0.23, 0.05, card)
		_place_line(_return, 0.0, 0.12, 0.04, card, 11.0)
		_place_line(_left_name, -_SIDE, 0.02, 0.0325, card, 11.0)
		_place_line(_right_name, _SIDE, 0.02, 0.0325, card, 11.0)
		_place_line(_where, 0.0, _where_z(), _where_scale(), card, _info_wrap())
		_narrow_caption(card, _left_name, -_SIDE, 0.38)
		var low := _caption_low
		_narrow_caption(card, _right_name, _SIDE, 0.38)
		_where.position.y = maxf(_where.position.y, maxf(low, _caption_low))
	elif _split:
		# RecoverItemQuest puts the package at x -0.18, "from:" in the middle,
		# and the holder at x 0.18. Ours stand a little closer, clear of the number. Each caption sits under its picture.
		_place_sign(_headline, 0.23, 0.05, card)
		_place_line(_caption, -_SIDE, 0.02, 0.0325, card, 11.0)
		_place_line(_right_name, _SIDE, 0.02, 0.0325, card, 11.0)
		_place_line(_aux, 0.0, 0.12, 0.04, card, 8.0)
		_where.text = _place
		_place_line(_where, 0.0, _where_z(), _where_scale(), card, _info_wrap())
		_narrow_caption(card, _right_name, _SIDE, 0.34)
		var low := _caption_low
		_narrow_caption(card, _caption, -_SIDE, 0.42)
		_where.position.y = maxf(_where.position.y, maxf(low, _caption_low))
	else:
		# An open poster keeps the picture centered. The headline sits at z 0.23,
		# the caption under the frame, and the location under that.
		_place_sign(_headline, 0.23, 0.05, card)
		_place_line(_caption, 0.0, 0.015, _info_scale(), card, 13.0)
		_widen_caption(card)
		_where.text = _place
		_place_line(_where, 0.0, _where_z(), _where_scale(), card, _info_wrap())
		_where.position.y = maxf(_where.position.y, _caption_low)
	_place_bar(card)
	if _choices and not _complete:
		_where_on_one_line(card)
	else:
		_fit_how(card)
	_headline.self_modulate = Color.TRANSPARENT
	_tracking.self_modulate = Color.TRANSPARENT
	# The picture square is image_scale 0.15. Open tasks center it at z 0.13. Our band is
	# taller than the original's headline, so the pictures are a little lower and smaller.
	# A finished task, and an open recover task, have one on each side.
	var frame := card * Vector2(0.15 / 0.8, 0.15 / 0.58) * 0.88
	var open_center := Vector2(card.x * 0.5, card.y * 0.298)
	var left_center := Vector2(card.x * ((0.4 - _SIDE) / 0.8), open_center.y)
	var right_center := Vector2(card.x * ((0.4 + _SIDE) / 0.8), open_center.y)
	var shown := left_center if _complete or _split else open_center
	_frame.position = shown - frame * 0.5
	_frame.size = frame
	var icon := frame * _icon_fit
	_icon.position = _frame.position + (frame - icon) * 0.5
	_icon.size = icon
	_reel.place(_icon.position + icon * 0.5, minf(icon.x, icon.y))
	_right_frame.position = right_center - frame * 0.5
	_right_frame.size = frame
	var officer := frame * _right_fit
	_right_icon.position = _right_frame.position + (frame - officer) * 0.5
	_right_icon.size = officer
	_right_reel.place(_right_icon.position + officer * 0.5, minf(officer.x, officer.y))
	_card.queue_redraw()


## The band's color says what sort of task it is, the same way the picture's ring does.
func _tint() -> Color:
	if _complete:
		return _DONE
	if not _frame.visible:
		return Color(0.55, 0.6, 0.72)
	match _frame.modulate:
		_BLUE:
			return Color(0.36, 0.42, 0.92)
		_LIGHT_BLUE:
			return Color(0.15, 0.62, 0.98)
		_GREEN:
			return Color(0.95, 0.5, 0.15)
	return Color(0.7, 0.42, 0.85)


## The picture and the color, for the small card this poster pops up from.
func small_look() -> Dictionary:
	return {"picture": _icon.texture if _icon.visible else null, "fit": _icon_fit, "ink": _icon.modulate, "ring": _frame.modulate, "tint": _tint()}


func _draw_card() -> void:
	var tall := size.y
	if tall < 20.0:
		return
	var tint := _tint()
	var edge := tall * 0.024
	var area := Rect2(Vector2.ONE * edge, size - Vector2.ONE * edge * 2.0)
	if not _held.is_empty() and not _choosing:
		_draw_note(area)
	if _tracked:
		_ART.blob(_card, area.grow(edge * 0.8), tall * 0.1, _ART.GOLD.lightened(0.3), Color(1.0, 0.65, 0.1))
	_ART.card(_card, area, tall * 0.085, tint, edge)
	if _headline.text == "" and not _frame.visible:
		_ART.write(_card, "No ToonTasks yet!", size * Vector2(0.5, 0.42), int(tall * 0.12), size.x * 0.8, _INK)
		_ART.write(_card, "A Toon HQ will have one for you.", size * Vector2(0.5, 0.58), int(tall * 0.075), size.x * 0.84, _INK)
		return
	var band := Rect2(area.position + Vector2.ONE * edge, Vector2(area.size.x - edge * 2.0, tall * 0.115))
	_ART.blob(_card, band, tall * 0.055, tint.lightened(0.3), tint.darkened(0.12))
	# Room is left at the right end for the Choose button or the Tracking tag.
	var room := size.x * (0.4 if _choosing or _tracked else 0.8)
	_ART.write(_card, _headline.text, Vector2(size.x * 0.5, band.get_center().y), int(tall * 0.092), room, Color.WHITE, _INK, maxi(int(tall * 0.028), 3), 0.5, ToonGui.sign_font())
	_ICONS.draw_line_mark(_card, _line_mark, Vector2(band.position.x + band.size.y * 0.7 if _choosing or _tracked else band.end.x - band.size.y * 0.7, band.get_center().y), band.size.y * 0.94)
	if _tracked:
		var tag := Rect2(size.x * 0.73, band.position.y + band.size.y * 0.1, size.x * 0.23, band.size.y * 0.8)
		_ART.blob(_card, tag, tag.size.y * 0.5, _ART.GOLD.lightened(0.45), _ART.GOLD)
		_ART.write(_card, "Tracking", tag.get_center(), int(tall * 0.066), tag.size.x * 0.86, _INK)
	for frame: TextureRect in [_frame, _right_frame]:
		if frame.visible:
			_ART.medal(_card, frame.position + frame.size * 0.5, tall * 0.119, frame.modulate.lightened(0.4), null, 0.0)
	if _bean.visible:
		var cup := Rect2(size.x * 0.84, tall * 0.19, size.x * 0.12, tall * 0.215)
		_ART.blob(_card, cup.grow(1.5), tall * 0.05, tint, tint.darkened(0.2))
		_ART.blob(_card, cup, tall * 0.045, Color.WHITE, _ART.PAPER)
	if not _reward_text.is_empty():
		_RIBBON.draw_both(_card, Rect2(size.x * 0.13, tall * 0.825, size.x * 0.75, tall * 0.115), _reward_text, _reward_text.trim_prefix("Reward: "), _know)
	elif _know:
		_RIBBON.draw(_card, Rect2(size.x * 0.3, tall * 0.825, size.x * 0.42, tall * 0.115), _RIBBON.KNOW, "+1 Know-How point")
	if not _held.is_empty() and _choosing:
		# The posters to choose from stand close together, so it goes on the lower edge.
		var tag := Rect2(size.x * 0.06, tall * 0.9, size.x * 0.88, tall * 0.13)
		_ART.blob(_card, tag.grow(tall * 0.008), tag.size.y * 0.5, Color.WHITE, Color.WHITE)
		_ART.blob(_card, tag, tag.size.y * 0.5, _WATCH.RED.lightened(0.15), _WATCH.RED)
		_ART.write(_card, _WATCH.brief(_held), tag.get_center(), int(tall * 0.085), tag.size.x * 0.92, Color.WHITE)


## A red note that hangs out from under the poster, so nothing on the poster is covered.
func _draw_note(area: Rect2) -> void:
	var tall := size.y
	var note := Rect2(area.position.x + tall * 0.05, area.end.y - tall * 0.1, area.size.x - tall * 0.1, tall * (NOTE_TALL + 0.1))
	_ART.blob(_card, note.grow(tall * 0.012), tall * 0.07, Color.WHITE, Color.WHITE)
	_ART.blob(_card, note, tall * 0.06, _WATCH.RED.lightened(0.12), _WATCH.RED)
	var lines: PackedStringArray = _WATCH.words(_held)
	for index: int in lines.size():
		_ART.write(_card, lines[index], Vector2(size.x * 0.5, area.end.y + tall * (0.058 + index * 0.078)), int(tall * (0.072 if index == 0 else 0.06)), note.size.x * 0.93, Color.WHITE)


func show_taken(held: Dictionary) -> void:
	if held != _held:
		_held = held
		_card.queue_redraw()


signal track_pressed(quest_id: int)
signal trip_pressed


## The Shticker Book page uses QuestBookPoster, which is the same card with smaller type.
func for_journal() -> void:
	_journal = true


func _info_scale() -> float:
	return 0.0315 if _journal else 0.045


func _info_wrap() -> float:
	return 12.48 if _journal else 15.6


## The journal page can be clicked. Choice cards and the briefing cannot.
func allow_track() -> void:
	_trackable = true


## The book hands over one of its own buttons, so it matches the other pages.
func offer_trip(button: TextureButton, cost: int, affordable: bool) -> void:
	_trip = button
	_trip.pressed.connect(func() -> void: trip_pressed.emit())
	add_child(_trip)
	_trip_bean = TextureRect.new()
	_trip_bean.texture = _BEAN
	_trip_bean.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_trip_bean.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_trip_bean.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_trip_bean.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_trip_bean)
	_trip_cost = _label()
	_trip_cost.autowrap_mode = TextServer.AUTOWRAP_OFF
	_trip_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_trip_cost.text = "-%d" % cost if cost > 0 else "Free"
	_trip_bean.visible = cost > 0
	if not affordable:
		for part: CanvasItem in [_trip, _trip_bean, _trip_cost]:
			part.modulate = Color(1, 1, 1, 0.55)


func show_tracked(on: bool) -> void:
	_tracked = on
	if _tracking != null:
		_tracking.visible = on
	_badge_box.bg_color = Color(0.9, 0.62, 0.05) if on else Color(0.92, 0.25, 0.22)
	if size.y > 1.0:
		_place_tracking(size)
	_card.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not _trackable or _task_id <= 0:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		track_pressed.emit(_task_id)
		accept_event()


func show_task(task: Dictionary, choosing := false) -> void:
	_choosing = choosing
	var quest_id := int(task.get("id", 0))
	_task_id = quest_id
	_held = _WATCH.look(task)
	_line_mark = _ICONS.line(task)
	_quest_id.text = str(quest_id) if quest_id > 0 else ""
	_quest_id.visible = quest_id > 0
	_reward_text = String(task.get("reward_line", ""))
	_know = bool(task.get("know", false))
	var beans := int(task.get("bonus_beans", 0))
	_beans.text = str(beans)
	_beans.visible = beans > 0
	_bean.visible = beans > 0
	_complete = bool(task.get("ready", false))
	var goal := int(task.get("goal", 1))
	var done := mini(maxi(int(task.get("progress", 0)), 0), goal)
	# QuestPoster.questProgress. A counted task fills the bar; a choice card hides it.
	_bar_on = not _complete and not _choosing and goal > 1
	_bar_value = 0.0
	if _bar_on and goal > 0:
		_bar_value = clampf(float(done) / float(goal), 0.0, 1.0)
		_progress = "%d of %d %s" % [done, goal, String(task.get("done_word", _progress_word(String(task.get("kind", "")))))]
	else:
		_progress = ""
	var task_number := int(task.get("task_number", 0))
	if task_number > 0:
		_badge.visible = true
		_count.text = str(task_number)
	else:
		var show_count := bool(task.get("show_count", false))
		_badge.visible = show_count
		_count.text = str(goal)
	if _return_port != null and is_instance_valid(_return_port):
		_return_port.queue_free()
	_return_port = null
	_return.visible = _complete
	_left_name.visible = _complete
	_right_name.visible = _complete
	_right_frame.visible = _complete
	_right_icon.visible = _complete
	_caption.visible = not _complete
	if _complete:
		# QuestPoster sets the headline to COMPLETE and the card to lightGreen.
		_headline.text = "COMPLETE"
		_return.text = "Return to:"
		_left_name.text = String(task.get("caption", ""))
		_right_name.text = "HQ Officer"
		_where.text = "Toon HQ\nAny Street\nAny Neighborhood"
		_bar_on = false
		_progress = ""
	else:
		_headline.text = String(task.get("headline", ""))
		_caption.text = String(task.get("caption", ""))
		_where.text = String(task.get("where", ""))
		if task.has("clock"):
			_where.text = ("Time left: %s\n" % task["clock"]) + _where.text
	_choices = task.has("parts") and (task["parts"][0] as Dictionary).has("zones")
	_place = _where.text
	_how = "" if _complete else String(task.get("how", ""))
	_show_activity(task)
	if _complete:
		var return_name := String(task.get("return_name", ""))
		if return_name == "":
			_show_officer()
		else:
			# A visit or a Flippy task goes back to that toon, not an HQ officer.
			_right_name.text = return_name
			_where.text = String(task.get("return_where", _where.text))
			var known := _show_return(int(task.get("return_npc", 0)))
			_right_frame.visible = known
			_right_icon.visible = known


## The clock of a timed task moves on while its poster is up.
func tick(clock: String) -> void:
	if _complete or not _place.begins_with("Time left: "):
		return
	_place = "Time left: %s%s" % [clock, _place.trim_prefix(_place.get_slice("\n", 0))]
	if size.y > 1.0:
		layout(size)


func _show_activity(task: Dictionary) -> void:
	_clear_head()
	_split = false
	_aux.visible = false
	_right_fit = 0.8
	_icon.modulate = Color.WHITE
	_right_icon.modulate = Color.WHITE
	var kind := String(task.get("kind", ""))
	_frame.visible = kind != ""
	_icon.visible = kind != ""
	if kind == "cog":
		_frame.modulate = _BLUE
		_show_cog_icon(String(task.get("cog", "")), String(task.get("dept", "")), false)
	elif kind == "trolley":
		_frame.modulate = _LIGHT_BLUE
		_icon_fit = 0.13 / 0.15
		_icon.texture = _ICONS.of(task)
	elif kind == "recover":
		# RecoverItemQuest puts the package on the left. The holder is the
		# cog, the department, or nothing when the holder is a fish.
		_frame.modulate = _GREEN
		_icon_fit = 0.12 / 0.15
		_icon.texture = _ICONS.PACKAGE
		_icon.visible = true
		if not _complete:
			_show_recover_holder(task)
	elif kind == "visit":
		_frame.modulate = _BROWN
		_icon_fit = 0.8
		_show_visit(int(task.get("npc", 0)))
	elif kind == "friend":
		_frame.modulate = _BROWN
		_icon_fit = 0.13 / 0.15
		_icon.texture = _ICONS.of(task)
	elif kind == "phone":
		_frame.modulate = _LIGHT_BLUE
		_icon_fit = 0.12 / 0.15
		_icon.texture = _ICONS.of(task)
	elif kind == "track":
		# TrackChoiceQuest shows the two offered gag icons with "or" between them.
		_frame.modulate = _GREEN
		_icon_fit = 0.8
		var left := 0
		var right := 3
		var offered: Variant = task.get("tracks", [])
		if typeof(offered) == TYPE_ARRAY and (offered as Array).size() >= 2:
			left = int(offered[0])
			right = int(offered[1])
		_icon.texture = _track_icon(left)
		if not _complete:
			_split = true
			_aux.text = "or"
			_aux.visible = true
			_right_frame.visible = true
			_right_frame.modulate = _GREEN
			_right_icon.texture = _track_icon(right)
			_right_icon.visible = true
			_right_fit = 0.8
	elif kind == "gag":
		_frame.modulate = _BROWN
		_icon_fit = 0.8
		_show_visit(int(task.get("npc", 0)))
	elif kind == "building":
		_frame.modulate = _BLUE
		_icon_fit = 0.13 / 0.15
		_icon.texture = _ICONS.of(task)
	elif kind == "rescue":
		_frame.modulate = _BLUE
		_icon_fit = 0.13 / 0.15
		_show_portrait(_npc_style(2001), _LOOKS.worn("2001"))
	elif not _show_later(task):
		_frame.visible = false
		_icon.visible = false
	if _reel.show_task(task):
		_icon.visible = false
	if _right_reel.show_task(task if kind == "recover" else {}, true):
		_right_icon.visible = false
	if size.x > 1.0:
		layout(size)
	if _complete and _right_frame != null:
		_right_frame.visible = true
		_right_frame.modulate = _frame.modulate
		_right_icon.visible = true


func _show_cog_icon(code: String, dept: String, on_right: bool) -> void:
	var icon := _right_icon if on_right else _icon
	var frame := _right_frame if on_right else _frame
	if not on_right:
		_icon_fit = 0.85
	else:
		_right_fit = 0.85
	if code != "" and code != "any":
		if not on_right:
			_icon_fit = 0.8
		else:
			_right_fit = 0.8
		_show_head(code, on_right)
		return
	if dept != "":
		icon.texture = _ICONS.dept(dept)
		icon.modulate = Color.WHITE
		icon.visible = true
		frame.visible = true
		if on_right:
			_right_fit = 0.13 / 0.15
		else:
			_icon_fit = 0.13 / 0.15
		return
	icon.texture = _ICONS.COG
	icon.modulate = Color.WHITE
	icon.visible = true
	frame.visible = true


func _track_icon(track: int) -> Texture2D:
	if track < 0 or track >= _ICONS.GAGS.size():
		return _ICONS.GAGS[0]
	return _ICONS.GAGS[track]


func _show_recover_holder(task: Dictionary) -> void:
	_split = true
	var holder := String(task.get("holder", ""))
	var holder_name := String(task.get("holder_name", "The Cogs"))
	_right_name.text = holder_name if holder_name != "" else "The Cogs"
	_right_name.visible = true
	_right_frame.visible = true
	_right_frame.modulate = _GREEN
	if holder == "fish":
		# A pond has it, or it is lying around for anyone to pick up.
		_split = bool(task.get("pond", false))
		_right_icon.texture = _ICONS.of({"kind": "catch"})
		_right_icon.visible = _split
		_right_frame.visible = _split
		_right_frame.modulate = _LIGHT_BLUE
		_right_name.visible = _split
		_right_name.text = "A Pond"
		_aux.text = "from:"
		_aux.visible = _split
		return
	_aux.text = "from:"
	_aux.visible = true
	var holder_type := String(task.get("holder_type", ""))
	if holder_type == "level" or holder == "" or holder == "any":
		_show_cog_icon("any", "", true)
	elif holder_type == "track":
		_show_cog_icon("any", holder, true)
	else:
		_show_cog_icon(holder, "", true)


func _show_visit(npc_id: int) -> void:
	if npc_id == 0 or npc_id == 1000:
		_show_portrait(_officer_style(), _LOOKS.worn("poster.officer"))
		return
	var leader: Array = _RANGERS.leader_row(npc_id)
	if not leader.is_empty():
		_show_portrait(_RANGERS.style_of(leader), _LOOKS.worn(_LOOKS.resistance_key(String(leader[0])), leader[8]))
		return
	var style := _npc_style(npc_id)
	if style == null:
		_icon.visible = false
		return
	_show_portrait(style, _LOOKS.worn(str(npc_id)))


func _show_later(task: Dictionary) -> bool:
	var picture: Texture2D = _ICONS.of(task)
	if picture == null:
		return false
	match String(task.get("kind", "")):
		"cogpart":
			_frame.modulate = _GREEN
		"mailbox", "deliver":
			_frame.modulate = _LIGHT_BLUE
		_:
			_frame.modulate = _BLUE
	_icon_fit = 0.13 / 0.15
	_icon.texture = picture
	_icon.visible = true
	return true


func _show_head(code: String, on_right := false) -> void:
	var icon := _right_icon if on_right else _icon
	# The Mastermind has no head model of his own. He wears this one in his fight.
	var path := "res://assets/cogs/heads/%s.glb" % ("mt" if code == "mastermind" else code)
	var packed := load(path) as PackedScene if ResourceLoader.exists(path) else null
	if packed == null:
		icon.texture = _ICONS.COG
		icon.modulate = Color.WHITE
		icon.visible = true
		return
	var port := SubViewport.new()
	if on_right:
		_right_port = port
	else:
		_port = port
		_head_code = code
	port.transparent_bg = true
	port.own_world_3d = true
	port.size = Vector2i(160, 160)
	port.msaa_3d = Viewport.MSAA_4X
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(port)
	var stage := Node3D.new()
	port.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.1
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.2
	key.rotation_degrees = Vector3(-25.0, 180.0, 0.0)
	stage.add_child(key)
	var actor := packed.instantiate() as Node3D
	CogCloth.sharpen(actor)
	stage.add_child(actor)
	var holder := Node3D.new()
	stage.add_child(holder)
	_copy_head(actor, holder)
	stage.remove_child(actor)
	actor.free()
	var camera := Camera3D.new()
	camera.fov = 28.0
	camera.current = true
	camera.position = Vector3(0.0, 0.02, 2.05)
	stage.add_child(camera)
	icon.texture = port.get_texture()
	icon.visible = true


func _clear_head() -> void:
	_head_code = ""
	if _port != null and is_instance_valid(_port):
		_port.queue_free()
	_port = null
	if _right_port != null and is_instance_valid(_right_port):
		_right_port.queue_free()
	_right_port = null


func _copy_head(actor: Node3D, holder: Node3D) -> void:
	var merged := AABB()
	var found := false
	for node in actor.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var copy := mesh.duplicate() as MeshInstance3D
		copy.transform = _pose(mesh, actor)
		holder.add_child(copy)
		var box := copy.transform * copy.get_aabb()
		merged = box if not found else merged.merge(box)
		found = true
	if not found:
		return
	var center := merged.get_center()
	for child in holder.get_children():
		var placed := child as Node3D
		placed.position -= center
	var biggest := maxf(merged.size.x, maxf(merged.size.y, merged.size.z))
	if biggest < 0.001:
		biggest = 1.0
	holder.scale = Vector3.ONE / biggest


func _pose(mesh: Node3D, actor: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var node: Node = mesh
	while node is Node3D:
		xform = (node as Node3D).transform * xform
		if node == actor:
			break
		node = node.get_parent()
	return xform


func _show_portrait(style: ToonStyle, worn := {}) -> void:
	if style == null:
		_icon.visible = false
		return
	var shot := _head_shot(style, worn)
	_port = shot["port"]
	_icon.texture = _port.get_texture()
	_icon.visible = true
	_frame_head(shot["port"], shot["actor"], shot["camera"])


func _npc_style(npc_id: int) -> ToonStyle:
	var team: GDScript = load("res://scenes/interiors/silly_scientists.gd")
	if npc_id in team.IDS:
		return team.call("style", npc_id)
	_load_npcs()
	var dna: Variant = _npc_dna.get(npc_id, [])
	if typeof(dna) != TYPE_ARRAY or (dna as Array).size() < 14:
		return null
	var style := _style_from_dna(dna)
	if npc_id == 2001 and style != null:
		style.dress_as_flippy()
	return style


func _load_npcs() -> void:
	if _npcs_ready:
		return
	_npcs_ready = true
	# Flippy and Librarian Larry are interior toons, not shopkeepers.
	_npc_dna[2001] = ["dss", "ms", "m", "m", 17, 0, 17, 17, 3, 3, 0, 0, 7, 2]
	_npc_dna[2005] = ["cls", "ls", "l", "m", 4, 0, 4, 4, 0, 4, 0, 0, 0, 4]
	if not FileAccess.file_exists(_SHOPS):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_SHOPS))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var shops: Dictionary = parsed
	for zone in shops.keys():
		var row: Variant = shops[zone]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var people: Variant = (row as Dictionary).get("npcs", [])
		if typeof(people) != TYPE_ARRAY:
			continue
		for npc in people:
			if typeof(npc) != TYPE_DICTIONARY:
				continue
			var who: Dictionary = npc
			var dna: Array = who.get("dna", [])
			var npc_id := int(who.get("id", 0))
			if npc_id != 0 and dna.size() >= 14:
				_npc_dna[npc_id] = dna


func _style_from_dna(dna: Array) -> ToonStyle:
	var style := ToonStyle.new()
	style.head = String(dna[0])
	style.torso = String(dna[1])
	style.legs = String(dna[2])
	style.gender = String(dna[3])
	style.arm_color = int(dna[4])
	style.glove_color = int(dna[5])
	style.leg_color = int(dna[6])
	style.head_color = int(dna[7])
	style.top_tex = int(dna[8])
	style.top_color = int(dna[9])
	style.bot_tex = int(dna[12])
	style.bot_color = int(dna[13])
	return style


## The Toon who is waiting, next to "Return to:".
func _show_return(npc_id: int) -> bool:
	var leader: Array = _RANGERS.leader_row(npc_id)
	var style: ToonStyle = _RANGERS.style_of(leader) if not leader.is_empty() else _npc_style(npc_id)
	if npc_id <= 0 or style == null:
		return false
	var shot := _head_shot(style, leader[8] if not leader.is_empty() else {})
	_return_port = shot["port"]
	_right_icon.texture = _return_port.get_texture()
	_frame_head(shot["port"], shot["actor"], shot["camera"])
	return true


func _show_officer() -> void:
	if _officer_port != null and is_instance_valid(_officer_port):
		_right_icon.texture = _officer_port.get_texture()
		return
	var shot := _head_shot(_officer_style(), _LOOKS.worn("poster.officer"))
	_officer_port = shot["port"]
	_right_icon.texture = _officer_port.get_texture()
	_frame_head(shot["port"], shot["actor"], shot["camera"])


## QuestPoster.createNpcToonHead uses ToonHead with forGui, then fitGeometry.
## A close perspective lens sits inside the skull and shows the body.
## Only the head shows, so the pictures of the clothes are not loaded.
func _head_shot(style: ToonStyle, worn := {}) -> Dictionary:
	style.top_map = ""
	style.sleeve_map = ""
	style.bottom_map = ""
	var port := SubViewport.new()
	port.transparent_bg = true
	port.own_world_3d = true
	port.size = Vector2i(180, 180)
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(port)
	var stage := Node3D.new()
	port.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.15, 1.15, 1.15)
	env.ambient_light_energy = 1.15
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.05
	key.rotation_degrees = Vector3(-35.0, 25.0, 0.0)
	stage.add_child(key)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.7
	camera.near = 0.05
	camera.current = true
	stage.add_child(camera)
	var actor := ToonActor.new()
	actor.load_extra_clips = false
	actor.footsteps = false
	stage.add_child(actor)
	actor.show_style(style)
	if not worn.is_empty():
		actor.wear_accessories(worn)
	_keep_head(actor)
	actor.set_locomotion(0.0, false, false, 0.0)
	return {"port": port, "actor": actor, "camera": camera}


func _frame_head(port: SubViewport, actor: ToonActor, camera: Camera3D) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if port != _port and port != _officer_port and port != _return_port:
		return
	if not is_instance_valid(actor) or not is_instance_valid(camera):
		return
	aim_at_head(actor, camera)


## Points the camera of a portrait at the head. It backs up for a hat that is taller than the picture.
static func aim_at_head(actor: ToonActor, camera: Camera3D) -> void:
	var focus := actor.global_position + Vector3(0.0, 3.2, 0.0)
	var neck := actor.find_child("def_head", true, false) as Node3D
	if neck != null:
		focus = neck.global_position + Vector3(0.0, 0.24, 0.0)
	var top := focus.y + camera.size * 0.5
	for hat: Node in actor.find_children("catalog_hat*", "", true, false):
		var parts := hat.find_children("*", "MeshInstance3D", true, false)
		if hat is MeshInstance3D:
			parts.append(hat)
		for part: MeshInstance3D in parts:
			top = maxf(top, (part.global_transform * part.get_aabb()).end.y + 0.04)
	var taller := top - focus.y - camera.size * 0.5
	camera.size += taller
	focus.y += taller * 0.5
	camera.global_position = focus + Vector3(0.0, 0.0, 4.0)
	camera.look_at(focus, Vector3.UP)


func _keep_head(actor: Node) -> void:
	var neck := actor.find_child("def_head", true, false)
	_keep_head_walk(actor, neck)


func _keep_head_walk(node: Node, neck: Node) -> void:
	if node is MeshInstance3D and (neck == null or not neck.is_ancestor_of(node)):
		node.visible = false
	for child in node.get_children():
		_keep_head_walk(child, neck)


static func _officer_style() -> ToonStyle:
	# The finished poster returns the task to a Toon HQ officer. The attached
	# card shows the pink pig with lashes that HQ uses for that picture.
	var style := ToonStyle.new()
	style.gender = "f"
	style.head = "sls"
	style.torso = "md"
	style.legs = "m"
	style.arm_color = 1
	style.glove_color = 0
	style.leg_color = 1
	style.head_color = 1
	style.top_tex = 0
	style.top_color = 3
	style.bot_tex = 0
	style.bot_color = 3
	return style


func _find(node: Node, wanted: String) -> Node3D:
	if node != null and node.name == wanted and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, wanted)
		if found != null:
			return found
	return null


## The poster under the pointer grows a little and comes to the front.
func _hover_in() -> void:
	if _hovered or size.y < 2.0:
		return
	_hovered = true
	z_index = 6
	move_to_front()
	_grow(1.05)


func _hover_out() -> void:
	if not _hovered:
		return
	# The Teleport button on the poster takes the pointer too. Look again before settling.
	call_deferred("_finish_hover")


func _finish_hover() -> void:
	if not _hovered or not is_inside_tree():
		return
	if get_global_rect().has_point(get_global_mouse_position()):
		return
	_hovered = false
	z_index = 0
	_grow(1.0)


func _grow(to: float) -> void:
	pivot_offset = size * 0.5
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.tween_property(self, "scale", Vector2.ONE * to, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _label() -> Label:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label


## The location starts under the caption, or lower when the caption takes two lines.
func _where_z() -> float:
	return -0.08 if _caption_wraps() else -0.045


## The names of three facilities go on one line across the card, right above the bar.
func _where_on_one_line(card: Vector2) -> void:
	var face := _where.get_theme_font("font")
	var px := _where.get_theme_font_size("font_size")
	var wide := card.x * 0.93
	while px > 7 and face.get_string_size(_where.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
		px -= 1
	_where.add_theme_font_size_override("font_size", px)
	_where.position.x = (card.x - wide) * 0.5
	_where.size.x = wide
	if _bar_on:
		_where.position.y = _bar.position.y - face.get_height(px) - card.y * 0.012


func _where_scale() -> float:
	if _journal:
		return 0.0315
	return 0.033 if _caption_wraps() else 0.038


func _caption_wraps() -> bool:
	var px := _caption.get_theme_font_size("font_size")
	return _caption.visible and _caption.text != "" and ToonGui.font().get_string_size(_caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > _caption.size.x


## QuestPoster.questProgress sits at z -0.195. The journal keeps the reward on
## the scroll, so a counted task lifts the bar just above that line.
func _place_bar(card: Vector2) -> void:
	_bar.visible = _bar_on
	if not _bar_on or card.y < 2.0:
		return
	var bar_size := Vector2(card.x * 0.6, card.y * 0.085)
	var center_y := card.y * ((0.29 + 0.195) / 0.58)
	if _know or not _reward_text.is_empty():
		center_y = card.y * 0.805 - bar_size.y * 0.5
	var center := Vector2(card.x * 0.5, center_y)
	_bar.position = center - bar_size * 0.5
	_bar.size = bar_size
	_bar.queue_redraw()


func _draw_bar() -> void:
	var tube := Rect2(Vector2.ZERO, _bar.size)
	_ART.bar(_bar, tube, _bar_value, 0.0, _DONE)
	_ART.write(_bar, _progress, tube.get_center(), maxi(int(tube.size.y * 0.72), 8), tube.size.x * 0.94, Color.WHITE, _INK, maxi(int(tube.size.y * 0.3), 3))


## QuestsCogQuestProgress and the other counted-task lines.
func _progress_word(kind: String) -> String:
	if kind == "recover":
		return "recovered"
	if kind == "rescue":
		return "rescued"
	if kind == "cogpart":
		return "retrieved"
	if kind == "gag":
		return "delivered"
	if kind == "friend":
		return "made"
	if kind == "exp":
		return "earned"
	if kind == "use":
		return "used"
	return String(_WORDS.DONE_WORD.get(kind, "defeated"))


## A quest-card z is the text baseline, on the 0.8 by 0.58 poster. wrap_ems is text_wordwrap.
func _place_line(label: Label, x: float, z: float, text_scale: float, card: Vector2, wrap_ems: float) -> void:
	var px := maxi(int(card.y * text_scale / 0.58), 10)
	var width := card.x * clampf(text_scale * wrap_ems / 0.8, 0.2, 0.95)
	if label == _headline:
		var ink := _DONE if _complete else _INK
		ToonGui.style_sign(label, ink, px, Color(0, 0, 0, 0), 0)
	else:
		ToonGui.style_label(label, _INK, px, Color(0, 0, 0, 0), 0)
	label.remove_theme_constant_override("line_spacing")
	var metrics := _font_metrics(label.get_theme_font("font"), px)
	var rows := 1
	if label == _where:
		rows = 4
	elif label == _caption or label == _left_name or label == _right_name:
		rows = 2
	var baseline_y := card.y * ((0.29 - z) / 0.58)
	var center_x := card.x * ((x + 0.4) / 0.8)
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.position = Vector2(center_x - width * 0.5, baseline_y - metrics.x)
	label.size = Vector2(width, metrics.y * float(rows))


## The caption goes on one line when it can, using the whole width of the card and letters
## that are a little smaller. Otherwise there is room for two lines above the place. A longer
## caption spreads toward the edges of the card until it fits in them, and then shrinks.
func _widen_caption(card: Vector2) -> void:
	var face := _caption.get_theme_font("font")
	var px := _caption.get_theme_font_size("font_size")
	var line := face.get_height(px)
	var wide := _caption.size.x
	if _caption_height(face, px, wide) > line * 1.5:
		for small in range(px, maxi(roundi(px * 0.82), 9) - 1, -1):
			if _caption_height(face, small, card.x * 0.92) < face.get_height(small) * 1.5:
				px = small
				line = face.get_height(px)
				# A little to spare, or the last word can still drop to a second line.
				wide = card.x * 0.96
				break
	while _caption_height(face, px, wide) > line * 2.5:
		if wide < card.x * 0.9:
			wide = minf(wide + card.x * 0.05, card.x * 0.9)
		elif px > 9:
			px -= 1
			line = face.get_height(px)
		else:
			break
	_caption.add_theme_font_size_override("font_size", px)
	_caption.position.x = (card.x - wide) * 0.5
	_caption.size.x = wide
	# A long line would run into the jellybeans above its end.
	if _beans.visible and face.get_multiline_string_size(_caption.text, HORIZONTAL_ALIGNMENT_CENTER, wide, px).x > card.x * 0.7:
		_caption.position.y += card.y * 0.022
	_caption_low = _caption.position.y + _tall(face, _caption.text, px, wide, _caption)


## Under its own picture there is less than half a card, so a long caption gets smaller letters.
func _narrow_caption(card: Vector2, label: Label, x: float, part: float) -> void:
	var face := label.get_theme_font("font")
	var px := label.get_theme_font_size("font_size")
	var wide := card.x * part
	var least := maxi(roundi(px * 0.75), 9)
	while px > least and _caption_height(face, px, wide) > face.get_height(px) * 2.5:
		px -= 1
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_constant_override("line_spacing", -roundi(px * 0.3))
	label.position.x = card.x * ((x + 0.4) / 0.8) - wide * 0.5
	label.position.x = maxf(label.position.x, card.x * 0.02)
	label.size.x = wide
	_caption_low = label.position.y + _tall(face, label.text, px, wide, label)


## The place gets smaller letters when it would run into the bar. How the task is done goes
## under it, when there is a free line for that.
func _fit_how(card: Vector2) -> void:
	if _complete:
		return
	var face := _where.get_theme_font("font")
	var px := _where.get_theme_font_size("font_size")
	var floor_y := card.y * (0.8 if _know or not _reward_text.is_empty() else 0.95)
	if _bar.visible:
		floor_y = _bar.position.y
	var room := floor_y - _where.position.y - px * 0.05
	var least := maxi(roundi(px * 0.62), 7)
	# A full card first gives up the gap between its lines, and only then the size of its letters.
	_where.remove_theme_constant_override("line_spacing")
	if _tall(face, _place, px, card.x * 0.94) > room:
		_where.add_theme_constant_override("line_spacing", -roundi(px * 0.3))
	if _how != "":
		var words := (_place + "\n" + _how).strip_edges()
		for small in range(px, maxi(roundi(px * 0.85), 8) - 1, -1):
			if _tall(face, words, small, card.x * 0.94) <= room:
				_set_where(words, small, card)
				return
	while px > least and _tall(face, _place, px, card.x * 0.94) > room:
		px -= 1
	_set_where(_place, px, card)


func _set_where(words: String, px: int, card: Vector2) -> void:
	_where.add_theme_font_size_override("font_size", px)
	_where.text = words
	_where.position.x = card.x * 0.03
	_where.size.x = card.x * 0.94


## How tall the words come out in a label, with the gap it leaves between lines.
func _tall(face: Font, words: String, px: int, wide: float, label: Label = _where) -> float:
	var high := face.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, wide, px).y
	return high + roundf(high / face.get_height(px) - 1.0) * label.get_theme_constant("line_spacing")


func _caption_height(face: Font, px: int, wide: float) -> float:
	return face.get_multiline_string_size(_caption.text, HORIZONTAL_ALIGNMENT_CENTER, wide, px).y


func _font_metrics(face: Font, px: int) -> Vector2:
	if face == null:
		return Vector2(float(px) * 0.8, float(px))
	return Vector2(face.get_ascent(px), maxf(face.get_height(px), float(px)))


## The round badge and the quest number sit at the top left.
func _place_quest_id(card: Vector2) -> void:
	var id_px := maxi(int(card.y * 0.033 / 0.58), 8)
	ToonGui.style_label(_quest_id, _INK, id_px, Color(0, 0, 0, 0), 0)
	var text_w := 0.0
	if _quest_id.visible:
		text_w = ToonGui.font().get_string_size(_quest_id.text, HORIZONTAL_ALIGNMENT_LEFT, -1, id_px).x
	# The number stands under the round badge, or in its place.
	var origin := card * Vector2(0.046, 0.305 if _badge.visible else 0.165)
	_quest_id.position = origin
	_quest_id.size = Vector2(maxf(text_w, 1.0), card.y * 0.09)
	_badge.position = Vector2(card.x * 0.046, card.y * 0.17)


## The jellybean and its number stand in the empty strip to the right of the
## pictures. The widest card, with two pictures, ends just short of it.
func _place_beans(card: Vector2) -> void:
	var middle := card.x * 0.9
	var icon := Vector2(card.x * 0.115, card.y * 0.125)
	_bean.position = Vector2(middle - icon.x * 0.5, card.y * 0.215)
	_bean.size = icon
	var px := maxi(int(card.y * 0.038 / 0.58), 9)
	ToonGui.style_label(_beans, _INK, px, Color(0, 0, 0, 0), 0)
	_beans.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_beans.position = Vector2(middle - card.x * 0.08, card.y * 0.335)
	_beans.size = Vector2(card.x * 0.16, float(px) * 1.4)


## Under the task's own jellybeans, in the empty strip beside the location.
func _place_trip(card: Vector2) -> void:
	if _trip == null:
		return
	var middle := card.x * 0.855
	_trip.size = Vector2(card.x * 0.215, card.y * 0.1)
	_trip.position = Vector2(middle - _trip.size.x * 0.5, card.y * 0.585)
	ToonGui.pill_fit(_trip)
	var px := maxi(int(card.y * 0.034 / 0.58), 8)
	ToonGui.style_label(_trip.get_child(0) as Label, Color(0.12, 0.12, 0.14), px, Color(0, 0, 0, 0), 0)
	var icon := Vector2(card.x * 0.06, card.y * 0.07)
	_trip_bean.size = icon
	_trip_bean.position = Vector2(middle - icon.x - card.x * 0.005, card.y * 0.69)
	ToonGui.style_label(_trip_cost, _INK, px, Color(0, 0, 0, 0), 0)
	_trip_cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_trip_cost.position = Vector2(middle + card.x * 0.005, card.y * 0.69)
	_trip_cost.size = Vector2(card.x * 0.1, icon.y)


func _place_tracking(card: Vector2) -> void:
	if _tracking == null:
		return
	_tracking.visible = _tracked
	if not _tracked:
		return
	var px := maxi(int(card.y * 0.045 / 0.58), 10)
	ToonGui.style_label(_tracking, Color(0.05, 0.38, 0.12), px, Color(0, 0, 0, 0), 0)
	var width := card.x * 0.42
	var height := float(px) * 1.3
	_tracking.position = Vector2(card.x - width - card.x * (14.0 / 230.0), card.y * (20.0 / 180.0))
	_tracking.size = Vector2(width, height)


func _place_sign(label: Label, z: float, text_scale: float, card: Vector2) -> void:
	_place_line(label, 0.0, z, text_scale, card, 12.0)
