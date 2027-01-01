class_name DistrictPage
extends Control

## ShardPage. The district tab shows where the toon is, and a card for every district with
## how full it is, any Cog invasion there, and which friends are in it. Clicking a card
## teleports into that district's copy of the playground. The current district cannot be
## clicked. A full one answers with the original rejection.

const _PLACES := preload("res://scenes/places/hood_places.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _PARTS := preload("res://scenes/shticker/dev_parts.gd")

const _TINT := Color(0.2, 0.68, 0.85)
const _COG_TINT := Color(0.6, 0.55, 0.52)
const _INTRO := "Each District is a copy of the Toontown world. To move to a new District, click on its name."
const _REJECT := "Sorry, that district is full. Please try another one."
const _SHOWS: PackedStringArray = ["All", "Invasions", "Friends"]
const _NONE: PackedStringArray = ["No Districts are open.", "No Cog invasions right now. Hooray!", "None of your friends are in a District right now."]
const _SORTS: PackedStringArray = ["A to Z", "Quietest first", "Busiest first"]

# The list opens the way it was left.
static var _show := 0
static var _sort := 0

var _page := Vector2.ZERO
var _px := 14
var _wait := 5.0
var _tick := 0.0
var _pending := -1
var _queued := false
var _rows: Array[Dictionary] = []
var _shown := 0
var _here := Here.new()
var _quiet := _FORM.Push.new("Quietest", _FORM.GREEN)
var _surprise := _FORM.Push.new("Surprise Me!", _FORM.YELLOW)
var _filters: Array[Control] = []
var _order := _FORM.Picker.new(_TINT)
var _scroll := ScrollContainer.new()
var _bed := Control.new()
var _cards: Array[Card] = []
var _none := Label.new()
var _hint := Label.new()
var _notice: Control
var _notice_text: Label
var _notice_ok: Control


## The toon's own district, across the top of the page.
class Here extends Control:
	var called := ""
	var count := 0
	var total := 0
	var districts := 0
	var note := ""
	var px := 14

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if size.y < 8.0:
			return
		_ART.card(self, Rect2(Vector2.ZERO, size - Vector2(3.0, 5.0)), 16.0, _FORM.GREEN, 4.0)
		var by := size.y * 0.35
		var hub := Vector2(by + size.y * 0.14, size.y * 0.47)
		_ART.medal(self, hub, by, _TINT, _FORM.icon("play"))
		var left := hub.x + by + size.y * 0.14
		var room := size.x * 0.68 - left
		_ART.fit(self, "You are in", Vector2(left, size.y * 0.2), px, room, Color(_FORM.INK, 0.75), 0.0)
		_ART.fit(self, called, Vector2(left, size.y * 0.46), int(px * 1.75), room, Color.WHITE, 0.0, _FORM.INK, int(px * 0.34))
		_ART.fit(self, note, Vector2(left, size.y * 0.74), px, room, _FORM.INK, 0.0)


## One district to click on.
class Card extends _FORM.Press:
	var id := -1
	var called := ""
	var count := 0
	var here := false
	var county := false
	var friends: PackedStringArray = []
	var invasion := {}
	var _head: Node

	func show_row(row: Dictionary, pals: PackedStringArray) -> void:
		id = int(row.get("id", 0))
		called = String(row.get("name", ""))
		count = int(row.get("avatar_count", 0))
		here = id == ToonNet.district_id()
		county = _HOLIDAYS.is_county(id)
		friends = pals
		disabled = here
		mouse_default_cursor_shape = Control.CURSOR_ARROW if here else Control.CURSOR_POINTING_HAND
		tick()

	## Invasion clocks count down while the page is open.
	func tick() -> void:
		invasion = _HOLIDAYS.district_invasion(id)
		queue_redraw()

	func full() -> bool:
		return id != ToonNet.WELCOME_VALLEY and count > ToonNet.MID_POP

	func about() -> String:
		if here:
			return "This is the District you are in now."
		if not friends.is_empty():
			return "Friends in %s: %s" % [called, ", ".join(friends)]
		if full():
			return "%s is full. Please try another one." % called
		if id == ToonNet.WELCOME_VALLEY:
			return "A friendly District where new Toons can meet. It always leads to Toontown Central."
		if county:
			return "%s is a Cog County. Every shop is taken. Great for training gags!" % called
		return "Click to teleport to %s." % called

	func _draw() -> void:
		if size.y < 8.0:
			return
		var edge := _TINT
		if here:
			edge = _FORM.GREEN
		elif county:
			edge = _COG_TINT
		elif not invasion.is_empty():
			edge = _FORM.RED
		elif id == ToonNet.WELCOME_VALLEY:
			edge = _FORM.YELLOW
		var face := edge.lightened(0.78)
		if lit():
			face = _FORM.YELLOW.lightened(0.55)
		var sink := 2.0 if sunk() else 0.0
		var area := Rect2(1.5, 1.5 + sink, size.x - 3.0, size.y - 6.0)
		if not sunk():
			_ART.blob(self, Rect2(area.position + Vector2(0.0, 3.0), area.size), size.y * 0.2, edge.darkened(0.45), edge.darkened(0.45))
		_ART.shape(self, area, size.y * 0.2, Color.WHITE, face, edge.darkened(0.25), 2.4)
		var by := area.size.y * 0.37
		var hub := Vector2(area.position.x + by + size.y * 0.1, area.get_center().y)
		_draw_medal(hub, by)
		if county and not invasion.is_empty():
			_ART.medal(self, hub + Vector2(by, by) * 0.72, by * 0.42, _COG_TINT, _FORM.icon("cogs"))
		var left := hub.x + by + size.y * 0.13
		var end := area.end.x - size.y * 0.14
		var top := area.position.y
		var tall := area.size.y
		var word := "You are here" if here else ToonNet.population_word(count)
		var word_px := int(px * 0.88)
		var word_w := ToonGui.font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, word_px).x + px
		var tag := Rect2(end - word_w, top + tall * 0.09, word_w, tall * 0.29)
		var tag_tint := _FORM.GREEN if here else ToonNet.population_color(count).lerp(Color.WHITE, 0.25)
		_ART.shape(self, tag, tag.size.y * 0.5, tag_tint.lightened(0.3), tag_tint, _FORM.INK, 1.4)
		_ART.fit(self, word, tag.get_center(), word_px, word_w - 6.0, _FORM.INK)
		_ART.fit(self, called, Vector2(left, top + tall * 0.24), int(px * 1.18), tag.position.x - left - 6.0, _FORM.INK, 0.0)
		var toons := "1 Toon" if count == 1 else "%d Toons" % count
		var toons_w := px * 5.2
		var tube := Rect2(left + 3.0, top + tall * 0.47, end - left - toons_w - 8.0, tall * 0.13)
		_ART.bar(self, tube, float(count) / float(ToonNet.MID_POP + 1), 0.0, ToonNet.population_color(count))
		_ART.fit(self, toons, Vector2(end, tube.get_center().y), word_px, toons_w, _FORM.INK, 1.0)
		var foot := top + tall * 0.8
		if not invasion.is_empty():
			var left_words := String(invasion.get("left", ""))
			var clock_w := ToonGui.font().get_string_size(left_words, HORIZONTAL_ALIGNMENT_LEFT, -1, word_px).x + 6.0
			_ART.fit(self, left_words, Vector2(end, foot), word_px, clock_w, _FORM.RED.darkened(0.35), 1.0)
			_ART.fit(self, ("Cog County: %s invasion!" if county else "%s invasion!") % String(invasion.get("name", "Cog")), Vector2(left, foot), word_px, end - left - clock_w, _FORM.RED.darkened(0.35), 0.0)
		elif not friends.is_empty():
			var words := "%s is here" % friends[0] if friends.size() == 1 else "%d friends are here" % friends.size()
			_ART.fit(self, words, Vector2(left, foot), word_px, end - left, _FORM.GREEN.darkened(0.45), 0.0)
		else:
			var calm := "Cog County" if county else "No invasion"
			_ART.fit(self, calm, Vector2(left, foot), word_px, end - left, Color(_FORM.INK, 0.6), 0.0)

	func _draw_medal(hub: Vector2, by: float) -> void:
		if invasion.is_empty():
			_ART.medal(self, hub, by, _COG_TINT if county else _TINT, _FORM.icon("cogs" if county else "toons"))
			return
		if bool(invasion.get("all", false)):
			_ART.medal(self, hub, by, Color.WHITE, null, 0.08)
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			for index in _PARTS.DEPT_ICONS.size():
				var spot := hub + Vector2.from_angle(TAU * (float(index) / _PARTS.DEPT_ICONS.size() - 0.25)) * by * 0.43
				draw_texture_rect(_PARTS.DEPT_ICONS.values()[index], Rect2(spot - Vector2.ONE * by * 0.26, Vector2.ONE * by * 0.52), false)
			return
		if int(invasion.get("level", 0)) > 0:
			_ART.medal(self, hub, by, _COG_TINT)
			_ART.fit(self, str(int(invasion["level"])), hub, int(by * 1.05), by * 1.4, Color.WHITE, 0.5, _FORM.INK, int(by * 0.22))
			return
		var dept := String(invasion.get("dept", "c"))
		if _head == null:
			_head = _PARTS.HeadShot.new()
			add_child(_head)
		var face: Texture2D = _head.of(String(invasion.get("code", "")))
		if face == null:
			face = _PARTS.DEPT_ICONS.get(dept)
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_ART.medal(self, hub, by, _PARTS.DEPT_TINTS.get(dept, _COG_TINT), face)


func _ready() -> void:
	name = "Districts"
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_build()
	var net := ToonNet.live()
	if net != null:
		net.districts_changed.connect(refresh)
		net.district_rejected.connect(_on_rejected)
		net.district_seated.connect(_on_seated)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		_count_down()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 5.0
	refresh()


func _build() -> void:
	var title := Label.new()
	title.name = "Title"
	title.text = "Districts"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(title)
	add_child(_here)
	_here.add_child(_quiet)
	_here.add_child(_surprise)
	_quiet.tooltip_text = "Teleport to the District with the fewest Toons."
	_surprise.tooltip_text = "Teleport to any District that has room."
	_quiet.pressed.connect(_go_quietest)
	_surprise.pressed.connect(_go_anywhere)
	for index in _SHOWS.size():
		var button := _FORM.Push.new(_SHOWS[index], _TINT)
		button.pressed.connect(_choose.bind(index))
		add_child(button)
		_filters.append(button)
	_order.stepped.connect(_resort)
	add_child(_order)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bed.mouse_filter = MOUSE_FILTER_PASS
	_bed.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(_bed)
	add_child(_scroll)
	for label: Label in [_none, _hint]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(label)
	_hint.text = _INTRO


func layout(page_size: Vector2) -> void:
	_page = page_size
	_px = maxi(int(page_size.y * 0.031), 11)
	theme = _FORM.dress(_TINT, _px)
	var edge := page_size.x * 0.018
	var wide := page_size.x - edge * 2.0
	_here.px = _px
	_here.position = Vector2(edge, page_size.y * 0.11)
	_here.size = Vector2(wide, page_size.y * 0.168)
	var button_w := wide * 0.27
	var button_h := _here.size.y * 0.35
	_quiet.put(Rect2(wide - button_w - 16.0, _here.size.y * 0.1, button_w, button_h), _px)
	_surprise.put(Rect2(wide - button_w - 16.0, _here.size.y * 0.49, button_w, button_h), _px)
	var bar_y := page_size.y * 0.293
	var bar_h := page_size.y * 0.062
	var filter_w := wide * 0.165
	for index in _filters.size():
		(_filters[index] as _FORM.Push).put(Rect2(edge + float(index) * (filter_w + 6.0), bar_y, filter_w, bar_h), _px)
	_order.put(Rect2(edge + wide * 0.62, bar_y, wide * 0.38, bar_h), _px)
	_hint.position = Vector2(edge, page_size.y * 0.925)
	_hint.add_theme_font_size_override("font_size", int(_px * 0.95))
	_fit(_hint, Vector2(wide, page_size.y * 0.07))
	_scroll.position = Vector2(edge, page_size.y * 0.37)
	_scroll.size = Vector2(wide, page_size.y * 0.552)
	_none.position = _scroll.position
	_none.add_theme_font_size_override("font_size", int(_px * 1.3))
	_fit(_none, _scroll.size)
	_place_cards()
	_place_notice()
	refresh()


## A label that wraps can come out taller than it was asked to be the first time.
func _fit(label: Label, box: Vector2) -> void:
	label.size = box
	ToonGui.settle(label, box)


func refresh() -> void:
	if _queued:
		return
	_queued = true
	_apply_refresh.call_deferred()


func _apply_refresh() -> void:
	_queued = false
	if _page == Vector2.ZERO or not is_inside_tree():
		return
	_rows = ToonNet.district_rows()
	var pals := _friends()
	var here := ToonNet.district_id()
	_here.called = ToonNet.name_of(here)
	_here.total = 0
	_here.count = 0
	for row in _rows:
		_here.total += int(row.get("avatar_count", 0))
		if int(row.get("id", -1)) == here:
			_here.count = int(row.get("avatar_count", 0))
	_here.note = "%s here, %s in all of Toontown" % [_toons(_here.count), _toons(_here.total)]
	_here.queue_redraw()
	var wanted := _wanted(pals)
	while _cards.size() < wanted.size():
		var card := Card.new()
		card.pressed.connect(func() -> void: _pick(card.id, card.called, card.count))
		card.mouse_entered.connect(func() -> void: _hint.text = card.about())
		card.mouse_exited.connect(func() -> void: _hint.text = _INTRO)
		_bed.add_child(card)
		_cards.append(card)
	_shown = wanted.size()
	for index in _cards.size():
		_cards[index].visible = index < _shown
		if index < _shown:
			_cards[index].show_row(wanted[index], pals.get(int(wanted[index].get("id", -1)), PackedStringArray()))
	for index in _filters.size():
		(_filters[index] as _FORM.Push).mark(index == _show)
		(_filters[index] as _FORM.Push).recolor(_FORM.YELLOW if index == _show else _TINT)
	_order.say(_SORTS[_sort])
	_none.visible = wanted.is_empty()
	_none.text = _NONE[_show]
	_place_cards()


func _toons(count: int) -> String:
	return "1 Toon" if count == 1 else "%d Toons" % count


## The rows the chosen filter keeps, in the chosen order.
func _wanted(pals: Dictionary) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for row in _rows:
		var id := int(row.get("id", -1))
		if _show == 1 and _HOLIDAYS.district_invasion(id).is_empty():
			continue
		if _show == 2 and not pals.has(id):
			continue
		kept.append(row)
	if _sort > 0:
		var way := 1 if _sort == 1 else -1
		kept.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var left := int(a.get("avatar_count", 0)) * way
			var right := int(b.get("avatar_count", 0)) * way
			return left < right if left != right else String(a.get("name", "")) < String(b.get("name", ""))
		)
	return kept


## Friends who are online now, by the district they are in.
func _friends() -> Dictionary:
	var found := {}
	for channel in ToonNet.channels("toon:"):
		var state := ToonNet.latest(channel)
		var av := int(state.get("av", 0))
		if av <= 0 or av == ToonRoster.avatar_id() or not FriendsBook.knows(av):
			continue
		var id := int(state.get("district", -1))
		var names: PackedStringArray = found.get(id, PackedStringArray())
		names.append(String(state.get("name", "Toon")))
		found[id] = names
	return found


func _place_cards() -> void:
	var gap := 6.0
	var wide := (_scroll.size.x - 16.0 - gap) * 0.5
	var tall := maxf(_page.y * 0.126, 56.0)
	for index in _shown:
		var down := floorf(float(index) * 0.5)
		_cards[index].put(Rect2(float(index % 2) * (wide + gap), down * (tall + gap), wide, tall), _px)
	_bed.custom_minimum_size = Vector2(0.0, ceilf(float(_shown) * 0.5) * (tall + gap))


## An invasion that starts or ends changes which cards the Invasions list holds.
func _count_down() -> void:
	for index in _shown:
		var card := _cards[index]
		var was := card.invasion.is_empty()
		if was and _HOLIDAYS.district_invasion(card.id).is_empty():
			continue
		card.tick()
		if was != card.invasion.is_empty() and _show == 1:
			refresh()


func _choose(index: int) -> void:
	_show = index
	_scroll.scroll_vertical = 0
	refresh()


func _resort(by: int) -> void:
	_sort = posmod(_sort + by, _SORTS.size())
	refresh()


## Districts the two buttons may pick. Cog Counties are only for toons who ask for them.
func _open_rows() -> Array[Dictionary]:
	var open: Array[Dictionary] = []
	for row in _rows:
		var id := int(row.get("id", -1))
		if id == ToonNet.district_id() or id == ToonNet.WELCOME_VALLEY or _HOLIDAYS.is_county(id):
			continue
		if int(row.get("avatar_count", 0)) <= ToonNet.MID_POP:
			open.append(row)
	return open


func _go_quietest() -> void:
	var best := {}
	for row in _open_rows():
		if best.is_empty() or int(row.get("avatar_count", 0)) < int(best.get("avatar_count", 0)):
			best = row
	_go(best)


func _go_anywhere() -> void:
	var open := _open_rows()
	_go({} if open.is_empty() else open.pick_random())


func _go(row: Dictionary) -> void:
	if row.is_empty():
		_show_reject("There is no other District with room right now.")
		return
	_pick(int(row.get("id", 0)), String(row.get("name", "")), int(row.get("avatar_count", 0)))


func _pick(id: int, district_name: String, count: int) -> void:
	if _pending >= 0 or id == ToonNet.district_id():
		return
	if not _can_leave():
		return
	if id != ToonNet.WELCOME_VALLEY and count > ToonNet.MID_POP:
		_show_reject(_REJECT)
		return
	_pending = id
	var result := ToonNet.join_named(district_name)
	if result.begins_with("Asking"):
		return
	if not result.begins_with("You are in"):
		_pending = -1
		if result != "":
			_show_reject(result)
		return
	_depart(id)


func _on_seated(id: int) -> void:
	if id != _pending:
		return
	_depart(id)


func _on_rejected(reason: String) -> void:
	_pending = -1
	if reason == "":
		return
	_show_reject(reason)
	refresh()


## choseShard sends Welcome Valley to its playground and every other district
## to lastHood. The hole plays after the district AI accepts the seat.
func _depart(id: int) -> void:
	_pending = -1
	var book := _book()
	if book == null:
		return
	var welcome := id == ToonNet.WELCOME_VALLEY
	book.call("teleport_district", _hood_for(id), not welcome)


func _hood_for(id: int) -> int:
	if id == ToonNet.WELCOME_VALLEY:
		return _PLACES.TTC
	var tasks := ToonTasks.for_selected()
	var hood := 0
	if tasks != null:
		hood = tasks.return_hood()
	if hood < 1000:
		var scene := get_tree().current_scene
		if scene != null:
			hood = _PLACES.hood_for_scene(scene.scene_file_path)
	hood = _PLACES.hood_of(hood)
	if hood < 1000 or hood == _PLACES.ESTATE:
		return _PLACES.TTC
	return hood


func _can_leave() -> bool:
	var book := _book()
	return book != null and book.has_method("can_leave") and bool(book.call("can_leave"))


func _book() -> Node:
	var node: Node = self
	while node != null:
		if node.has_method("teleport_district"):
			return node
		node = node.get_parent()
	return null


func _show_reject(message_text: String) -> void:
	if _notice == null:
		_notice = Control.new()
		_notice.mouse_filter = MOUSE_FILTER_STOP
		_notice.draw.connect(_draw_notice)
		_notice_text = Label.new()
		_notice_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_notice_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_notice_text.mouse_filter = MOUSE_FILTER_IGNORE
		_notice.add_child(_notice_text)
		_notice_ok = _FORM.Push.new("OK", _FORM.GREEN)
		(_notice_ok as _FORM.Push).pressed.connect(_hide_reject)
		_notice.add_child(_notice_ok)
		add_child(_notice)
	_notice_text.text = message_text
	_notice.visible = true
	_place_notice()


func _hide_reject() -> void:
	if _notice != null:
		_notice.visible = false


func _notice_box() -> Rect2:
	var frame := _page * Vector2(0.62, 0.34)
	return Rect2((_page - frame) * 0.5, frame)


func _draw_notice() -> void:
	_ART.blob(_notice, Rect2(Vector2.ZERO, _notice.size), 14.0, Color(0.0, 0.0, 0.0, 0.4), Color(0.0, 0.0, 0.0, 0.4))
	_ART.card(_notice, _notice_box(), 18.0, _TINT, 5.0)


func _place_notice() -> void:
	if _notice == null or _page == Vector2.ZERO:
		return
	_notice.size = _page
	var box := _notice_box()
	_notice_text.position = box.position + box.size * Vector2(0.07, 0.1)
	_notice_text.add_theme_font_size_override("font_size", int(_px * 1.2))
	_fit(_notice_text, box.size * Vector2(0.86, 0.5))
	var ok := box.size * Vector2(0.34, 0.23)
	(_notice_ok as _FORM.Push).put(Rect2(box.position + Vector2((box.size.x - ok.x) * 0.5, box.size.y * 0.68), ok), _px)
	_notice.queue_redraw()
