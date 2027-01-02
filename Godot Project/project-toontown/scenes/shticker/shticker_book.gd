class_name ShtickerBook
extends Control

## ShtikerBook. The corner button opens the book on a blue field, icon tabs
## sit down both edges, and the pages are Options, Districts, the map,
## Gags, ToonTasks, Gag Training, Know-How, the Cog Gallery, Fishing, Karts, Golf, Cog Disguise, SOS Toons, Gardening, Events, and Developer. Harry's reward still opens on the
## map and turns to gags, then tasks.

signal book_opened
signal book_closed
signal page_ready(which: int)

const PAGE_OPTIONS := 0
const PAGE_DISTRICTS := 1
const PAGE_MAP := 2
const PAGE_GAGS := 3
const PAGE_TASKS := 4
const PAGE_TRACKS := 5
const PAGE_KNOW := 6
const PAGE_COGS := 7
const PAGE_FISH := 8
const PAGE_KARTS := 9
const PAGE_GOLF := 10
const PAGE_DISGUISE := 11
const PAGE_SOS := 12
const PAGE_GARDEN := 13
const PAGE_EVENTS := 14
const PAGE_ACHIEVEMENTS := 15
const PAGE_LEVELS := 16
const PAGE_STATS := 17
const PAGE_CODES := 18
const PAGE_DEVELOPER := 19
const _PAGE_NAMES: PackedStringArray = ["Options", "Districts", "Map", "Gags", "ToonTasks", "Gag Training", "Know-How", "Cog Gallery", "Fishing", "Karts", "Golf", "Cog Disguise", "SOS Toons", "Gardening", "Events", "Achievements", "Activity Levels", "My Stats", "Codes", "Developer"]
const _ACHIEVEMENTS_PAGE := preload("res://scenes/achievements/achievement_page.gd")
const _LEVELS_PAGE := preload("res://scenes/activities/activity_page.gd")
const _STATS_PAGE := preload("res://scenes/stats/stats_page.gd")
const _CODES_PAGE := preload("res://scenes/codes/codes_page.gd")
const _KNOW_PAGE := preload("res://scenes/know_how/know_page.gd")
const _KNOW_STAR := preload("res://scenes/know_how/know_star.gd")
const _KNOW := preload("res://scenes/know_how/know_how.gd")
const _ACHIEVEMENT_POP := preload("res://scenes/achievements/achievement_pop.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")

const _BOOK := preload("res://assets/gui/tutorial/book/big_book.png")
const _CLOSED := preload("res://assets/gui/tutorial/book/BookIcon_CLSD.png")
const _OPEN_ICON := preload("res://assets/gui/tutorial/book/BookIcon_OPEN.png")
const _HOVER := preload("res://assets/gui/tutorial/book/BookIcon_RLVR.png")
const _ARROW := preload("res://assets/gui/tutorial/book/arrow_button.png")
const _MAP := preload("res://scenes/shticker/world_map.gd")
const _JAR := preload("res://scenes/gui/bean_jar.gd")
const _PILL := preload("res://assets/toons/gui/QuitBtn_UP.png")
const _PILL_DOWN := preload("res://assets/toons/gui/QuitBtn_DN.png")
const _PILL_HOVER := preload("res://assets/toons/gui/QuitBtn_RLVR.png")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
const _CANCEL_UP := preload("res://assets/toons/gui/CloseBtn_UP.png")
const _CANCEL_DOWN := preload("res://assets/toons/gui/CloseBtn_DN.png")
const _CANCEL_HOVER := preload("res://assets/toons/gui/CloseBtn_Rllvr.png")
const _PICK_SCENE := "res://scenes/toons/pick_a_toon.tscn"
## BookIcon_CLSD is 102 by 72. The original button is a square card, so the icon is stretched taller.
const _ART := preload("res://scenes/shticker/card_art.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
## One color for each page. Its tab and its title ribbon share it.
const _TAB_TINTS: Array[Color] = [
	Color(0.55, 0.6, 0.72), Color(0.2, 0.68, 0.85), Color(0.35, 0.75, 0.3), Color(0.98, 0.5, 0.2), Color(0.95, 0.75, 0.15),
	Color(0.65, 0.42, 0.9), Color(0.98, 0.76, 0.16), Color(0.62, 0.45, 0.36), Color(0.2, 0.55, 0.95), Color(0.92, 0.28, 0.25), Color(0.25, 0.7, 0.45),
	Color(0.48, 0.45, 0.55), Color(0.95, 0.45, 0.7), Color(0.5, 0.72, 0.2), Color(0.95, 0.55, 0.35), Color(0.98, 0.7, 0.15),
	Color(0.98, 0.6, 0.2), Color(0.3, 0.62, 0.85), Color(0.98, 0.42, 0.62), Color(0.4, 0.5, 0.6),
]
## The first pages keep their tabs on the right edge, as in the original. Every later page,
## and any new one, goes on the left. Each side has room for sixteen.
const _RIGHT_TABS := 9
const _MOST_TABS := 16
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _BUTTON_SIZE := Vector2(102.0, 102.0)
const _GAGS := preload("res://scenes/battle/gag_board.gd")
const _BOOST_MEDALS := preload("res://scenes/quests/boost_medals.gd")
const _TRASH_CLOSED := preload("res://assets/toons/gui/TrashCan_CLSD.png")
const _TRASH_OPEN := preload("res://assets/toons/gui/TrashCan_OPEN.png")
const _TRASH_HOVER := preload("res://assets/toons/gui/TrashCan_RLVR.png")
## One picture for each page, in the order of _PAGE_NAMES.
const _TAB_ICONS: Array[Texture2D] = [
	preload("res://assets/gui/shticker/pages/options.png"),
	preload("res://assets/gui/shticker/pages/districts.png"),
	preload("res://assets/gui/shticker/pages/map.png"),
	preload("res://assets/gui/shticker/pages/gags.png"),
	preload("res://assets/gui/shticker/pages/tasks.png"),
	preload("res://assets/gui/shticker/pages/training.png"),
	preload("res://assets/gui/shticker/pages/know_how.png"),
	preload("res://assets/gui/shticker/pages/gallery.png"),
	preload("res://assets/gui/shticker/pages/fishing.png"),
	preload("res://assets/gui/shticker/pages/karts.png"),
	preload("res://assets/gui/shticker/pages/golf.png"),
	preload("res://assets/gui/shticker/pages/disguise.png"),
	preload("res://assets/gui/shticker/pages/sos.png"),
	preload("res://assets/gui/shticker/pages/garden.png"),
	preload("res://assets/gui/shticker/pages/events.png"),
	preload("res://assets/gui/shticker/pages/achievements.png"),
	preload("res://assets/gui/shticker/pages/levels.png"),
	preload("res://assets/gui/shticker/pages/stats.png"),
	preload("res://assets/gui/shticker/pages/codes.png"),
	preload("res://assets/gui/shticker/pages/developer.png"),
]
const _FISH_PAGE := preload("res://scenes/shticker/fish_page.gd")
const _KART_PAGE := preload("res://scenes/shticker/kart_page.gd")
const _GOLF_PAGE := preload("res://scenes/shticker/golf_page.gd")
const _SOS_PAGE := preload("res://scenes/shticker/sos_book.gd")
const _GARDEN_PAGE := preload("res://scenes/shticker/garden_page.gd")
const _EVENTS_PAGE := preload("res://scenes/shticker/events_page.gd")
const _DEVELOPER_PAGE := preload("res://scenes/shticker/developer_page.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _TRIP := preload("res://scenes/quests/task_trip.gd")
const _TITLE_CARD := preload("res://scenes/places/zone_title.gd")
const _ARRIVAL := preload("res://scenes/playgrounds/playground_toon.gd")

var _tasks: ToonTasks
var _cogs: CogGallery
var _tracks_page: TrackPage
var _know: _KNOW_PAGE
var _fish: Control
var _karts: Control
var _golf: Control
var _garden: Control
var _disguise: DisguisePage
var _sos: Control
var _events: Control
var _achievements: _ACHIEVEMENTS_PAGE
var _levels: _LEVELS_PAGE
var _stats: _STATS_PAGE
var _codes: _CODES_PAGE
var _developer: Control
var _districts_page: DistrictPage
var _loadout: ToonLoadout
var _button: TextureButton
var _dim: ColorRect
var _ribbon: Control
var _cover: TextureRect
var _pages: Array[Control] = []
var _tabs: Array[Button] = []
var _tab_name: Label
var _next: TextureButton
var _prev: TextureButton
var _gag_board := _GAGS.new()
var _gag_boosts := _BOOST_MEDALS.new()
var _gag_back := Control.new()
var _detail: Label
var _totals: Label
var _beans: Label
var _saved: Label
var _gag_title: Label
var _gag_hover := Vector2i(-1, -1)
var _totals_px := 12
var _trash: TextureButton
var _trash_caption: Label
var _deleting := false
const _SLOT_CARD := preload("res://scenes/quests/task_slot_card.gd")
const _BOUNTY_CARD := preload("res://scenes/quests/bounty_slot_card.gd")
const _TASK_ICONS := preload("res://scenes/quests/task_icons.gd")
const _BOUNTIES := preload("res://scenes/quests/bounties.gd")
const _QUEST_CHOICE := preload("res://scenes/quests/quest_choice.gd")
const _LINE_PROGRESS := preload("res://scenes/quests/line_progress.gd")
const _SPECIAL := preload("res://scenes/quests/special_tasks.gd")
const _GUILD := preload("res://scenes/guilds/guild_book.gd")
const _GUILD_HALL := preload("res://scenes/guilds/guild_hall.gd")
const _GUILD_CARD := preload("res://scenes/guilds/guild_card.gd")
const _FRIEND_BUTTON := preload("res://scenes/friends/friend_button.gd")
var _here: Label
var _go_home: TextureButton
var _go_back: TextureButton
var _options: OptionsPanel
var _exit_dialog: Control
## The three tasks a reset can bring, over the open book.
var _swap: QuestChoice
var _exit_accept: Callable
var _map: _MAP
var _page := 0
var _open := false
var _presented := false
var _peek := ""
var _gag_peek_at := -10.0
var _task_peek_at := -10.0
## The ToonTasks page is turned to the guild's tasks.
var _guild_tasks := false
var _story_tasks := false
var _guild_tick := 0.0
var _guided := false
var _open_armed := false
var _next_armed := false
var _close_armed := false
var _pulse: Tween
var _open_sound: AudioStreamPlayer
var _turn_sound: AudioStreamPlayer
var _close_sound: AudioStreamPlayer
var _gift_sound: AudioStreamPlayer


func setup(tasks: ToonTasks, loadout: ToonLoadout) -> void:
	_tasks = tasks
	_loadout = loadout
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0
	_build_sounds()
	_build_button()
	_build_book()
	if _tasks != null:
		var bosses: Array[String] = []
		for slot: String in _BOUNTIES.SLOTS:
			var boss := String(_tasks._bounty_row(slot).get("boss", ""))
			if boss != "":
				bosses.append(boss)
		_TASK_ICONS.read_ahead(bosses)
	var pop := _ACHIEVEMENT_POP.new()
	pop.tasks = _tasks
	pop.loadout = _loadout
	add_child(pop)
	if _tasks != null and _tasks.book_ready():
		_button.visible = true
		call_deferred("_place_button")


## Somebody hands the toon the book. It pops out of their hand, shows itself off over a
## sunburst, then flies to its corner.
func present_button(hand := Vector2.INF, look: Control = null) -> void:
	if _tasks != null:
		_tasks.grant_book()
	_guided = true
	_open_armed = false
	_close_armed = false
	_next_armed = false
	_lock_button(true)
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	var view := get_viewport_rect().size
	var home := _button_home()
	var half := _button.size * 0.5
	var stage := view * Vector2(0.36, 0.42)
	var start := stage if hand == Vector2.INF else hand
	var big := view.y * 0.3 / _button.size.y
	_button.visible = true
	_button.pivot_offset = half
	_button.position = start - half
	_button.scale = Vector2.ONE * 0.1
	_button.modulate = Color.WHITE
	if look != null:
		look.set("gift", stage)
		look.set("gift_size", view.y * 0.3)
		# In front of the sunburst until it lands.
		_button.z_index = look.z_index + 1
	_play(_gift_sound)
	var pop := create_tween().set_parallel(true)
	pop.tween_property(_button, "position", stage - half, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(_button, "scale", Vector2.ONE * big, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if look != null:
		pop.tween_property(look, "gift_shown", 1.0, 0.45).set_delay(0.3).set_trans(Tween.TRANS_SINE)
	await pop.finished
	var show_off := create_tween()
	for turn: float in [0.1, -0.1, 0.07, 0.0]:
		show_off.tween_property(_button, "rotation", turn, 0.28).set_trans(Tween.TRANS_SINE)
	show_off.tween_interval(0.9)
	await show_off.finished
	var fly := create_tween().set_parallel(true)
	if look != null:
		fly.tween_property(look, "gift_shown", 0.0, 0.3)
	fly.tween_property(_button, "position", home, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	fly.tween_property(_button, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	fly.tween_property(_button, "rotation", TAU, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await fly.finished
	_button.rotation = 0.0
	_button.z_index = 0
	_pulse = create_tween()
	_pulse.tween_property(_button, "scale", Vector2(1.12, 1.12), 0.35).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(_button, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)
	_pulse.set_loops()


func arm_open() -> void:
	_open_armed = true
	_lock_button(false)


func arm_next() -> void:
	_next_armed = true
	_apply_arrows()


func arm_close() -> void:
	_close_armed = true
	_guided = true


func is_open() -> bool:
	return _open


## The corner book stays off during a fight, then comes back if the toon has it.
func set_corner_button(shown: bool) -> void:
	if not shown:
		close()
		if _button != null:
			_button.visible = false
		return
	if _button != null and _tasks != null and _tasks.book_ready() and not _open:
		_button.visible = true


## InventoryHotkey is Home, QuestsHotkey is End. The page stays up only while the key is held.
func show_peek(which: String) -> void:
	if which != "gags" and which != "tasks":
		return
	var now := Time.get_ticks_msec() / 1000.0
	var last := _gag_peek_at if which == "gags" else _task_peek_at
	if now - last < 0.7:
		return
	if which == "gags":
		_gag_peek_at = now
	else:
		_task_peek_at = now
	if _open or _peek != "" or _pages.size() <= PAGE_TASKS:
		return
	_peek = which
	_layout()


func peeking() -> bool:
	return _peek != ""


func hide_peek(which: String) -> void:
	if _peek != which:
		return
	_peek = ""
	_restore_peek()


func page() -> int:
	return _page


func button_center() -> Vector2:
	return _button.get_global_rect().get_center()


func button_rect() -> Rect2:
	if _button == null:
		return Rect2()
	return _button.get_global_rect()


func turn_center() -> Vector2:
	return _next.get_global_rect().get_center()


func turn_rect() -> Rect2:
	if _next == null:
		return Rect2()
	return _next.get_global_rect()


## Where the toon's first ToonTask card is on the open page.
func first_task_rect() -> Rect2:
	for child: Node in _pages[PAGE_TASKS].get_children():
		if child.has_meta("spot") and int(child.get_meta("spot")) == 0:
			return (child as Control).get_global_rect()
	return Rect2()


func cover_rect() -> Rect2:
	return _cover.get_global_rect()


func let_clicks_through(on: bool) -> void:
	var filter := MOUSE_FILTER_IGNORE if on else MOUSE_FILTER_STOP
	if _dim != null:
		_dim.mouse_filter = filter
	if _cover != null:
		_cover.mouse_filter = filter


func toggle_hotkey() -> void:
	if _tasks == null or not _tasks.book_ready():
		return
	if _open and _presented:
		if _guided and not _close_armed:
			return
		_close()
		return
	if _guided and not _open_armed:
		return
	if _open:
		_open = false
	open_to_gags()


## The Cog Gallery key. It opens the book there, turns to it, or closes the book again.
func toggle_gallery() -> void:
	if _guided or _tasks == null or not _tasks.book_ready():
		return
	if _open and _presented and _page == PAGE_COGS:
		_close()
		return
	if not _open:
		_open_book()
	_set_page(PAGE_COGS)


func open_to_know() -> void:
	if _guided or _tasks == null or not _tasks.book_ready():
		return
	if not _open:
		_open_book()
	_set_page(PAGE_KNOW)


func open_to_gags() -> void:
	if _tasks == null or not _tasks.book_ready():
		return
	_guided = false
	_close_armed = true
	if not _open:
		_open_book()
	_set_page(PAGE_GAGS)


func _build_sounds() -> void:
	_open_sound = _sound("res://assets/gui/tutorial/book/GUI_stickerbook_open.mp3")
	_turn_sound = _sound("res://assets/gui/tutorial/book/GUI_stickerbook_turn.mp3")
	_close_sound = _sound("res://assets/gui/tutorial/book/GUI_stickerbook_delete.mp3")
	_gift_sound = _sound("res://assets/audio/sfx/threeSparkles.ogg")


func _sound(path: String) -> AudioStreamPlayer:
	var player := ToonAudio.effect_player()
	var stream := load(path) as AudioStream
	if stream != null:
		player.stream = stream
	add_child(player)
	return player


func _build_button() -> void:
	_button = TextureButton.new()
	_button.texture_normal = _CLOSED
	_button.texture_hover = _HOVER
	_button.texture_pressed = _OPEN_ICON
	_button.ignore_texture_size = true
	# BookIcon_CLSD is 102 by 72 on a square card, so the cover is stretched taller.
	_button.stretch_mode = TextureButton.STRETCH_SCALE
	_button.custom_minimum_size = _BUTTON_SIZE
	_button.size = _BUTTON_SIZE
	_button.visible = false
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(_on_button)
	add_child(_button)
	_add_star(_button, Vector2(0.83, 0.2), 0.19)


func _build_book() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.15, 0.4, 1.0)
	_dim.mouse_filter = MOUSE_FILTER_STOP
	_dim.visible = false
	_dim.set_anchors_preset(PRESET_FULL_RECT)
	_dim.draw.connect(_draw_backdrop)
	add_child(_dim)
	_cover = TextureRect.new()
	_cover.texture = _BOOK
	_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# big_book is a square card. image_scale (2, 1, 1.5) stretches it to 4:3.
	_cover.stretch_mode = TextureRect.STRETCH_SCALE
	_cover.mouse_filter = MOUSE_FILTER_STOP
	_cover.visible = false
	add_child(_cover)
	_ribbon = Control.new()
	_ribbon.name = "Ribbon"
	_ribbon.mouse_filter = MOUSE_FILTER_IGNORE
	_ribbon.draw.connect(_draw_ribbon)
	_cover.add_child(_ribbon)
	_pages.append(_build_options())
	_districts_page = DistrictPage.new()
	_cover.add_child(_districts_page)
	_pages.append(_districts_page)
	_pages.append(_build_map())
	_pages.append(_build_gags())
	_pages.append(_build_tasks())
	_tracks_page = TrackPage.new()
	_cover.add_child(_tracks_page)
	_pages.append(_tracks_page)
	_know = _KNOW_PAGE.new()
	_know.tasks = _tasks
	_know.see_map.connect(_set_page.bind(PAGE_MAP))
	_know.gags_came.connect(refresh_gags)
	_know.paid.connect(refresh_jar)
	_cover.add_child(_know)
	_pages.append(_know)
	_cogs = CogGallery.new()
	_cover.add_child(_cogs)
	_pages.append(_cogs)
	_fish = _FISH_PAGE.new()
	_cover.add_child(_fish)
	_pages.append(_fish)
	_karts = _KART_PAGE.new()
	_cover.add_child(_karts)
	_pages.append(_karts)
	_golf = _GOLF_PAGE.new()
	_cover.add_child(_golf)
	_pages.append(_golf)
	_disguise = DisguisePage.new()
	_cover.add_child(_disguise)
	_pages.append(_disguise)
	_sos = _SOS_PAGE.new()
	_cover.add_child(_sos)
	_pages.append(_sos)
	_garden = _GARDEN_PAGE.new()
	_cover.add_child(_garden)
	_pages.append(_garden)
	_events = _EVENTS_PAGE.new()
	_events.name = "EventsPage"
	_events.connect("go_to", func(hood: int) -> void: teleport_district(hood, false))
	_cover.add_child(_events)
	_pages.append(_events)
	_achievements = _ACHIEVEMENTS_PAGE.new()
	_achievements.tasks = _tasks
	_achievements.loadout = _loadout
	_cover.add_child(_achievements)
	_pages.append(_achievements)
	_levels = _LEVELS_PAGE.new()
	_cover.add_child(_levels)
	_pages.append(_levels)
	_stats = _STATS_PAGE.new()
	_cover.add_child(_stats)
	_pages.append(_stats)
	_codes = _CODES_PAGE.new()
	_codes.prize_came.connect(_after_code)
	_cover.add_child(_codes)
	_pages.append(_codes)
	_developer = _DEVELOPER_PAGE.new()
	_developer.name = "DeveloperPage"
	_cover.add_child(_developer)
	_pages.append(_developer)
	for index in _PAGE_NAMES.size():
		var tab := Button.new()
		tab.focus_mode = Control.FOCUS_NONE
		tab.icon = _TAB_ICONS[index]
		tab.expand_icon = true
		tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.add_theme_stylebox_override("normal", _tab_style(index, false))
		tab.add_theme_stylebox_override("hover", _tab_style(index, false))
		tab.add_theme_stylebox_override("pressed", _tab_style(index, true))
		tab.pressed.connect(_on_tab.bind(index))
		tab.mouse_entered.connect(_show_tab_name.bind(index))
		tab.mouse_exited.connect(_hide_tab_name)
		_cover.add_child(tab)
		_tabs.append(tab)
	_add_star(_tabs[PAGE_KNOW], Vector2(0.8, 0.24), 0.36)
	_tab_name = Label.new()
	_tab_name.mouse_filter = MOUSE_FILTER_IGNORE
	_tab_name.visible = false
	ToonGui.style_label(_tab_name, Color.WHITE, 22, Color.BLACK, 4)
	add_child(_tab_name)
	_prev = _arrow(true)
	_next = _arrow(false)
	_prev.pressed.connect(_turn.bind(-1))
	_next.pressed.connect(_turn.bind(1))
	_cover.add_child(_prev)
	_cover.add_child(_next)


## A star on this while there are Know-How points to spend.
func _add_star(on: Control, corner: Vector2, big: float) -> void:
	var star := _KNOW_STAR.new()
	star.tasks = _tasks
	star.corner = corner
	star.big = big
	on.add_child(star)


func _build_options() -> Control:
	var panel := OptionsPanel.new()
	panel.name = "Options"
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.visible = false
	panel.enable_game_actions(_ask_switch, _ask_quit)
	_cover.add_child(panel)
	_options = panel
	return panel


func _build_map() -> Control:
	var sheet := Control.new()
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.visible = false
	sheet.name = "Map"
	_cover.add_child(sheet)
	_map = _MAP.new()
	_map.name = "Picture"
	_map.picked.connect(_pick_hood)
	sheet.add_child(_map)
	_here = Label.new()
	_here.name = "Here"
	_here.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_here.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_here.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_here.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.add_child(_here)
	_go_home = _pill("Go Home")
	_go_home.pressed.connect(_travel.bind(16000))
	sheet.add_child(_go_home)
	_go_back = _pill("Back to Playground")
	_go_back.pressed.connect(_back_to_hood)
	sheet.add_child(_go_back)
	return sheet


func _build_gags() -> Control:
	var sheet := Control.new()
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.visible = false
	sheet.name = "Gags"
	_cover.add_child(sheet)
	_gag_title = _title("Gags")
	sheet.add_child(_gag_title)
	# Only the Home view needs a card. In the book, the page is behind the gags.
	_gag_back.mouse_filter = MOUSE_FILTER_IGNORE
	_gag_back.visible = false
	_gag_back.draw.connect(_draw_gag_back)
	sheet.add_child(_gag_back)
	_gag_board.pointed.connect(_on_gag)
	_gag_board.pressed.connect(_click_gag)
	sheet.add_child(_gag_board)
	sheet.add_child(_gag_boosts)
	_detail = _cream_label()
	_detail.name = "Detail"
	_detail.visible = false
	_totals = _cream_label()
	_totals.name = "Totals"
	_totals.clip_text = true
	# The plate cannot share the label's name. Godot renames the second sibling,
	# and the layout then never finds the plate, so the hotkey text floats.
	var detail_plate := _dialog_plate()
	detail_plate.name = "DetailPlate"
	detail_plate.visible = false
	var totals_plate := _dialog_plate()
	totals_plate.name = "TotalsPlate"
	sheet.add_child(detail_plate)
	sheet.add_child(_detail)
	sheet.add_child(totals_plate)
	sheet.add_child(_totals)
	var jar := TextureRect.new()
	jar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	jar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	jar.mouse_filter = MOUSE_FILTER_IGNORE
	jar.name = "Jar"
	sheet.add_child(jar)
	_beans = Label.new()
	_beans.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_beans.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_beans.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.add_child(_beans)
	_saved = Label.new()
	_saved.name = "SavedBeans"
	_saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_saved.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_saved.mouse_filter = MOUSE_FILTER_IGNORE
	_saved.text = _saved_beans()
	sheet.add_child(_saved)
	_trash = TextureButton.new()
	_trash.name = "Trash"
	_trash.texture_normal = _TRASH_CLOSED
	_trash.texture_pressed = _TRASH_OPEN
	_trash.texture_hover = _TRASH_HOVER
	_trash.ignore_texture_size = true
	_trash.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_trash.pressed.connect(_toggle_delete)
	ToonGui.button_sounds(_trash)
	sheet.add_child(_trash)
	_trash_caption = Label.new()
	_trash_caption.text = "DELETE"
	_trash_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trash_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_trash_caption.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.add_child(_trash_caption)
	return sheet


func _build_tasks() -> Control:
	var sheet := Control.new()
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.visible = false
	sheet.name = "Tasks"
	_cover.add_child(sheet)
	sheet.add_child(_title("ToonTasks"))
	return sheet


func _title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.name = "Title"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


func _pill(text: String) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _PILL
	button.texture_hover = _PILL_HOVER
	button.texture_pressed = _PILL_DOWN
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	ToonGui.pill_art(button)
	var caption := Label.new()
	caption.text = text
	caption.name = "Caption"
	caption.mouse_filter = MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_preset(PRESET_FULL_RECT)
	button.add_child(caption)
	return button


func _cream_label() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


## InventoryPage.trackInfo and gagFrame. Both sit on the default dialog.
func _dialog_plate() -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _BOX.make(Color.WHITE, _ART.PAPER, Color(0.2, 0.55, 0.95), 4.0, 14.0, Vector2(12.0, 10.0)))
	return panel


func _arrow(flip: bool) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _ARROW
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.custom_minimum_size = Vector2.ZERO
	button.focus_mode = Control.FOCUS_NONE
	if flip:
		button.scale = Vector2(-1, 1)
	button.visible = false
	return button


func _tab_style(index: int, chosen: bool) -> StyleBox:
	var tint := _TAB_TINTS[index % _TAB_TINTS.size()]
	var rim := _ART.GOLD if chosen else _ART.INK
	var box := _BOX.make(tint.lightened(0.75 if chosen else 0.5), tint.lightened(0.3) if chosen else tint, rim, 3.0 if chosen else 2.0, 9.0, Vector2(5.0, 4.0), true, true)
	return box


## Slow sunbeams on blue behind the book.
func _draw_backdrop() -> void:
	var hub := _dim.size * Vector2(0.5, 0.45)
	var far := _dim.size.length()
	for ray: int in 14:
		var at := ray * TAU / 14.0
		_dim.draw_colored_polygon(PackedVector2Array([hub, hub + Vector2.from_angle(at) * far, hub + Vector2.from_angle(at + PI / 14.0) * far]), Color(0.3, 0.6, 1.0, 0.16))


## The page's name on a ribbon in its color. The label keeps the words and the place.
func _draw_ribbon() -> void:
	if _page < 0 or _page >= _pages.size():
		return
	var sheet := _pages[_page]
	# The gallery and the disguise page have signs of their own.
	var title := sheet.get_node_or_null("Title") as Label
	if title == null and _page != PAGE_COGS and _page != PAGE_DISGUISE:
		title = sheet.find_child("Title", true, false) as Label
	if title == null or not title.visible or title.text == "":
		return
	if not title.draw.is_connected(_ribbon.queue_redraw):
		title.draw.connect(_ribbon.queue_redraw)
	title.self_modulate = Color.TRANSPARENT
	var px := mini(title.get_theme_font_size("font_size"), int(sheet.size.y * 0.066))
	var middle := title.get_global_rect().get_center() - _cover.global_position
	middle.y = minf(middle.y, sheet.position.y + px * 0.78)
	_FORM.ribbon(_ribbon, title.text, middle, px, _TAB_TINTS[_page % _TAB_TINTS.size()])


func _on_button() -> void:
	if _open and _presented:
		if _guided and not _close_armed:
			return
		_close()
		return
	if _guided and not _open_armed:
		return
	# A cutscene reload can cancel the open while the flag stays set.
	if _open:
		_open = false
	_open_book()


func _on_tab(index: int) -> void:
	if _guided:
		return
	_set_page(index)


func _turn(step: int) -> void:
	if _guided and step > 0 and not _next_armed:
		return
	if _guided and step < 0:
		return
	_set_page(_page + step)


func _input(event: InputEvent) -> void:
	if _exit_dialog == null:
		return
	if _KEYS.event_is_cancel(event):
		get_viewport().set_input_as_handled()
		_close_exit()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("ui_cancel"):
			_close_exit()


func _open_book() -> void:
	if _peek != "":
		_peek = ""
		_restore_peek()
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	_button.scale = Vector2.ONE
	_open = true
	_presented = false
	if _options != null:
		_options.cancel_listen()
	_page = PAGE_MAP if _guided else PAGE_OPTIONS
	_next_armed = false
	var parent := get_parent()
	if parent != null:
		parent.move_child(self, parent.get_child_count() - 1)
		# The page covers the playground, including the toon's speech bubble.
		# SpeedChat stays in front so the log can still be used.
		var chat := parent.get_node_or_null("SpeedChat")
		if chat != null:
			parent.move_child(chat, parent.get_child_count() - 1)
	move_child(_button, get_child_count() - 1)
	_layout()
	# enterOpenBook finishes before the pages are shown.
	var actor := _local_toon()
	if actor != null:
		actor.open_shticker()
		# The pages never wait on a Toon who cannot play it, such as one in a Cog suit.
		var give_up := Time.get_ticks_msec() + 700
		while is_inside_tree() and is_instance_valid(actor) and actor.opening_book() and Time.get_ticks_msec() < give_up:
			await get_tree().process_frame
		if not is_inside_tree():
			return
	if not _open:
		return
	_present()


func _present() -> void:
	_presented = true
	_dim.visible = true
	_cover.visible = true
	_button.texture_normal = _OPEN_ICON
	_show_page(_page)
	_play(_open_sound)
	book_opened.emit()


func _local_toon() -> ToonActor:
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("local_toon"):
		return scene.local_toon()
	# In a playground, a street or a shop, the walking part of the scene has the Toon.
	var walker := scene.get_node_or_null("PlaygroundToon") if scene != null else null
	var actor: ToonActor = walker.call("local_toon") if walker != null and walker.has_method("local_toon") else null
	return actor if actor != null and not actor.disguised else null


func close() -> void:
	if _open:
		_close()


func _close() -> void:
	_set_deleting(false)
	_close_exit()
	_close_swap()
	var was_open := _presented
	_open = false
	_presented = false
	_guided = false
	if _options != null:
		_options.cancel_listen()
	_next_armed = false
	_close_armed = false
	_dim.visible = false
	_cover.visible = false
	_tab_name.visible = false
	_button.texture_normal = _CLOSED
	var actor := _local_toon()
	if actor != null:
		actor.close_shticker()
	if was_open:
		_play(_close_sound)
	book_closed.emit()


func _set_page(index: int) -> void:
	var next_page := clampi(index, 0, _pages.size() - 1)
	if next_page == _page and _pages[next_page].visible:
		return
	if next_page != PAGE_GAGS:
		_set_deleting(false)
	_page = next_page
	if _options != null:
		_options.cancel_listen()
	_next_armed = false
	if not _presented:
		return
	_show_page(_page)
	_play(_turn_sound)
	page_ready.emit(_page)


func _show_page(index: int) -> void:
	if index == PAGE_OPTIONS and _options != null:
		_options.layout(_options.size, maxi(int(_options.size.y * 0.038), 13), _guided)
	elif index == PAGE_DISTRICTS and _districts_page != null:
		_districts_page.refresh()
	elif index == PAGE_MAP:
		_refresh_map()
	elif index == PAGE_GAGS:
		_refresh_gags()
	elif index == PAGE_TASKS:
		_fill_tasks()
	elif index == PAGE_TRACKS and _tracks_page != null:
		_tracks_page.refresh()
	elif index == PAGE_KNOW:
		_know.refresh()
	elif index == PAGE_COGS:
		_cogs.refresh()
	elif index == PAGE_FISH and _fish != null:
		_fish.call("refresh")
	elif index == PAGE_KARTS and _karts != null:
		_karts.call("refresh")
	elif index == PAGE_GOLF and _golf != null:
		_golf.call("refresh")
	elif index == PAGE_DISGUISE and _disguise != null:
		_disguise.refresh()
	elif index == PAGE_SOS and _sos != null:
		_sos.call("refresh")
	elif index == PAGE_GARDEN and _garden != null:
		_garden.call("refresh")
	elif index == PAGE_EVENTS and _events != null:
		_events.call("refresh")
	elif index == PAGE_ACHIEVEMENTS:
		_achievements.refresh()
	elif index == PAGE_LEVELS:
		_levels.refresh()
	elif index == PAGE_STATS:
		_stats.refresh()
	elif index == PAGE_CODES:
		_codes.refresh()
	elif index == PAGE_DEVELOPER and _developer != null:
		_developer.call("refresh")
	for page_index in _pages.size():
		_pages[page_index].visible = page_index == index
	for tab_index in _tabs.size():
		var sunken := tab_index == index
		_tabs[tab_index].add_theme_stylebox_override("normal", _tab_style(tab_index, sunken))
		_tabs[tab_index].mouse_filter = MOUSE_FILTER_IGNORE if _guided else MOUSE_FILTER_STOP
	_ribbon.queue_redraw()
	_apply_arrows()


## The page is filled again whenever it is shown, so nothing is drawn while it is out of sight.
func refresh_tasks() -> void:
	if _pages[PAGE_TASKS].is_visible_in_tree():
		_fill_tasks()
	if _tracks_page != null:
		_tracks_page.refresh()


func refresh_cogs() -> void:
	if _cogs != null and _cogs.is_visible_in_tree():
		_cogs.refresh()


func refresh_jar() -> void:
	if _beans == null:
		return
	var jar := _beans.get_parent().get_node_or_null("Jar") as TextureRect
	if jar != null:
		_JAR.show(jar, _beans, _BEANS.pouch(), _BEANS.pouch_limit(), "%d/%d" % [_BEANS.pouch(), _BEANS.pouch_limit()])
	if _saved != null:
		_saved.text = _saved_beans()


## A code can pay jellybeans or fill the gag bag, which other pages show.
func _after_code() -> void:
	refresh_jar()
	refresh_gags()


func _saved_beans() -> String:
	var vault_cap := _BEANS.vault_limit()
	return "Bank %d/%d\nVault %d/%d" % [_BEANS.bank(), _BEANS.BANK_MAX, _BEANS.vault(), vault_cap]


func refresh_gags() -> void:
	if _gag_board.get_parent() == null:
		return
	_refresh_gags()


func _refresh_gags() -> void:
	refresh_jar()
	_clear_gag()
	var carried := 0
	var limit := ToonLoadout.CARRY
	if _loadout != null:
		carried = _loadout.gag_count()
		limit = _loadout.pouch_size()
	if _gag_hover.x < 0:
		_show_carry(carried, limit)
	_gag_board.loadout = _loadout
	_gag_board.deleting = _deleting
	_gag_board.refresh()


func _on_gag(track: int, level: int) -> void:
	if _loadout == null or track < 0 or not _loadout.unlocked(track, level):
		_clear_gag()
		return
	_gag_hover = Vector2i(track, level)
	if _deleting:
		if _loadout.count_of(track, level) <= 0:
			_show_on_totals("Click on a gag to DELETE it.")
		else:
			_show_on_totals("%s\nClick to delete." % _loadout.gag_name(track, level))
		return
	var grown := _loadout.is_organic(track, level)
	var damage := ToonLoadout.gag_damage(track, level, _loadout.experience_of(track))
	var extra := ToonLoadout.damage_bonus(damage) if grown else 0
	var bonus := " (+%d)" % extra if extra > 0 else ""
	var accuracy := ToonLoadout.accuracy_label(track, level, grown)
	var credit := _HOLIDAYS.gag_credit(0 if preload("res://scenes/cog_hq/facility_trips.gd").inside(get_tree().current_scene.scene_file_path) else ToonNet.district_id(), false, 0) * preload("res://scenes/guilds/guild_boosts.gd").times("gags")
	_show_on_totals("%s\nDamage: %d%s   Accuracy: %s\n%s   %s" % [
		_loadout.gag_name(track, level),
		damage,
		bonus,
		accuracy,
		ToonLoadout.affects_label(track),
		ToonLoadout.experience_line(level, credit * preload("res://scenes/quests/toon_boosts.gd").gags(track)),
	])


func _clear_gag() -> void:
	_gag_hover = Vector2i(-1, -1)
	if _totals == null:
		return
	var carried := 0
	var limit := ToonLoadout.CARRY
	if _loadout != null:
		carried = _loadout.gag_count()
		limit = _loadout.pouch_size()
	_show_carry(carried, limit)


func _show_carry(carried: int, limit: int) -> void:
	_show_on_totals("Total gags: %d / %d\nDamage Rate: 100%%" % [carried, limit])


## InventoryNew.showDetail hides the carry line and uses that same card.
## The words stay inside the dialog plate.
func _show_on_totals(text: String) -> void:
	if _totals == null:
		return
	_totals.text = text
	_totals.clip_text = true
	_totals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_totals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_totals.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var px := _totals_px
	# Smaller letters until every line fits, both across and down.
	var font := ToonGui.font()
	var lines := text.split("\n")
	while px > 9 and _totals.size.y > 8.0:
		var wide := 0.0
		for line in lines:
			wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		if wide <= _totals.size.x and font.get_height(px) * 1.2 * lines.size() <= _totals.size.y:
			break
		px -= 1
	ToonGui.style_label(_totals, Color(0.05, 0.14, 0.4), px, Color(0, 0, 0, 0), 0)


func _toggle_delete() -> void:
	_set_deleting(not _deleting)


## InventoryPage.enterDeleteMode. The book turns yellow, and one click
## throws away a single gag. Nothing is refunded.
func _set_deleting(on: bool) -> void:
	if _deleting == on:
		return
	_deleting = on
	if _cover != null:
		_cover.self_modulate = Color(1, 1, 0) if on else Color.WHITE
	if _gag_title != null:
		_gag_title.text = "DELETE GAGS" if on else "Gags"
	if _trash != null:
		_trash.texture_normal = _TRASH_OPEN if on else _TRASH_CLOSED
		_trash.texture_pressed = _TRASH_CLOSED if on else _TRASH_OPEN
	if _trash_caption != null:
		_trash_caption.text = "DONE" if on else "DELETE"
	if _gag_board.get_parent() == null:
		return
	_refresh_gags()


func _click_gag(track: int, level: int) -> void:
	if not _deleting:
		return
	if _loadout == null or not _loadout.toss_gag(track, level):
		return
	_refresh_gags()
	_on_gag(track, level)


func _refresh_map() -> void:
	var scene_path := ""
	var current := get_tree().current_scene
	if current != null:
		scene_path = current.scene_file_path
	var info := _TITLE_CARD.caption(scene_path)
	if info.is_empty():
		_here.text = "You are in: Toontown Central\nPlayground"
	else:
		var lines := String(info["text"]).split("\n")
		var place := ""
		if lines.size() > 1:
			place = lines[1]
		_here.text = "You are in: %s\n%s" % [lines[0], place]
	var visiting: bool = _VISIT.visiting() and _VISIT.is_home(scene_path)
	if visiting:
		_here.text = "You are at %s estate" % _VISIT.possessive(_VISIT.owner_name())
	elif _VISIT.is_home(scene_path):
		_here.text = "You are at\nyour estate"
	var zone := _LINKS.zone_for_scene(scene_path)
	if zone == 0:
		zone = _PLACES.hood_for_scene(scene_path)
	var hood_id := _LINKS.hood_of(zone) if zone > 0 else 0
	var on_street := zone > 0 and zone != hood_id
	var at_home := _PLACES.is_estate(scene_path) or _PLACES.is_house(scene_path)
	var dest := hood_id
	if at_home and _tasks != null:
		dest = _tasks.return_hood()
	# MapPage shows Back to Playground everywhere except a playground itself.
	# A shopkeeper's room uses the playground's scene id, so the street test misses it.
	var in_shop := _PLACES.is_shop(scene_path) or _PLACES.is_gag_shop(scene_path) or _PLACES.is_pet_shop(scene_path) or _PLACES.is_kart_shop(scene_path)
	_go_back.visible = not _guided and (on_street or in_shop or (at_home and dest > 0))
	var back_caption := _go_back.get_child(0) as Label
	if dest >= 10000 and dest < 16000:
		back_caption.text = "Back to Cog Headquarters"
	else:
		back_caption.text = "Back to Playground"
	_fit_pill(_go_back)
	_go_home.visible = not _guided and _tasks != null and _tasks.in_playground and (visiting or not at_home)
	_map.refresh(_tasks, 16000 if at_home else zone, _guided)


func _fill_tasks() -> void:
	var sheet := _pages[PAGE_TASKS]
	for child in sheet.get_children():
		if child.name != "Title":
			sheet.remove_child(child)
			child.queue_free()
	if _tasks == null:
		return
	if _peek == "" and not _guided:
		_task_tabs(sheet)
		if _story_tasks:
			var story := _LINE_PROGRESS.new()
			story.name = "Story"
			sheet.add_child(story)
			story.show_rows(_tasks.line_progress(), _tasks.hard_on())
			_layout_tasks(sheet.size)
			return
		if _guild_tasks:
			_fill_guild(sheet)
			_layout_tasks(sheet.size)
			return
	elif not _GUILD.mine().is_empty():
		_fill_guild(sheet)
	var cards := _tasks.entries()
	var chosen := int(_tasks.tracked_card().get("id", 0))
	for index: int in ToonTasks.SLOT_MAX:
		var card := _SLOT_CARD.new()
		card.set_meta("spot", index)
		sheet.add_child(card)
		if index >= cards.size():
			card.show_slot(index + 1, index < _tasks.quest_carry)
			continue
		var task: Dictionary = cards[index]
		# The red circle is this task's place in the book, starting at 1.
		task["task_number"] = index + 1
		var tracked := int(task.get("id", 0)) == chosen
		var poster := QuestPoster.new()
		poster.visible = false
		sheet.add_child(poster)
		poster.for_journal()
		poster.show_task(task)
		poster.allow_track()
		poster.track_pressed.connect(_pick_task)
		poster.show_tracked(tracked)
		_offer_trip(poster, task)
		card.show_task(index + 1, task, tracked, poster)
		card.track_pressed.connect(_pick_task)
	_fill_specials(sheet, chosen)
	var count := Label.new()
	count.name = "Count"
	count.text = "Carrying %d of %d" % [cards.size(), _tasks.quest_carry]
	count.mouse_filter = MOUSE_FILTER_IGNORE
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sheet.add_child(count)
	_layout_tasks(sheet.size)


## This Toon's own tasks, the ones the whole guild shares, or how far the taskline has come.
func _task_tabs(sheet: Control) -> void:
	for index: int in 3:
		var tab := _FRIEND_BUTTON.make(sheet, "", ["My Tasks", "Guild", "Progress"][index], [Color(0.16, 0.53, 0.9), Color(0.58, 0.4, 0.9), Color(0.95, 0.5, 0.12)][index], func() -> void:
			_guild_tasks = index == 1
			_story_tasks = index == 2
			call_deferred("_fill_tasks"))
		tab.set("faded", index != (2 if _story_tasks else (1 if _guild_tasks else 0)))
		tab.set_meta("task_tab", index)


func _fill_guild(sheet: Control) -> void:
	var shared := _GUILD.tasks()
	if _GUILD.mine().is_empty():
		var note := Label.new()
		note.name = "GuildNote"
		note.text = "You are not in a guild yet.\n\nVisit the Guild Desk in Toon Hall to start one,\nor ask a friend's guild to invite you!"
		note.mouse_filter = MOUSE_FILTER_IGNORE
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sheet.add_child(note)
		return
	for slot: int in _GUILD_HALL.SLOTS:
		var card := _GUILD_CARD.new()
		card.set_meta("guild", slot)
		sheet.add_child(card)
		card.show_task(shared[slot] if slot < shared.size() else {}, false, "Picked in the Friends list")
	if _peek == "":
		var count := Label.new()
		count.name = "Count"
		count.text = _GUILD.called()
		count.mouse_filter = MOUSE_FILTER_IGNORE
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sheet.add_child(count)


## Other members add to the guild's tasks while the page is open.
func _process(delta: float) -> void:
	_guild_tick -= delta
	if _guild_tick > 0.0 or _pages.size() <= PAGE_TASKS or not _pages[PAGE_TASKS].is_visible_in_tree():
		return
	_guild_tick = 0.5
	var shared := _GUILD.tasks()
	for child: Node in _pages[PAGE_TASKS].get_children():
		if child.has_meta("guild"):
			var slot := int(child.get_meta("guild"))
			(child as _GUILD_CARD).show_task(shared[slot] if slot < shared.size() else {}, false, "Picked in the Friends list")
	_tick_clocks()


## A task with a time limit counts down on the open page.
func _tick_clocks() -> void:
	var timed: Array[_SLOT_CARD] = []
	for child: Node in _pages[PAGE_TASKS].get_children():
		if child is _SLOT_CARD and (child as _SLOT_CARD).timed() > 0:
			timed.append(child)
	if timed.is_empty() or _tasks == null:
		return
	var now: Dictionary = {}
	for task: Dictionary in _tasks.entries() + _tasks.special_cards():
		now[int(task["id"])] = task
	for card: _SLOT_CARD in timed:
		var task: Dictionary = now.get(card.timed(), {})
		if not task.has("clock"):
			# Its time is up, or it is done.
			call_deferred("_fill_tasks")
			return
		card.tick(task)


## The Daily, Weekly and Just for Fun tasks, down the right side of the page, and the Bounties
## along the bottom.
func _fill_specials(sheet: Control, chosen: int) -> void:
	var found: Dictionary = {}
	for task: Dictionary in _tasks.special_cards():
		found[String(task["special"])] = task
	for row: int in _SPECIAL.SLOTS.size():
		var slot: String = _SPECIAL.SLOTS[row]
		var task: Dictionary = found.get(slot, {})
		var card := _SLOT_CARD.new()
		card.set_meta("row", row)
		var resets := _tasks.resets_left(slot) if _peek == "" else -1
		card.show_special(slot, task, int(task.get("id", -1)) == chosen, resets, _tasks.in_playground)
		card.track_pressed.connect(_pick_task)
		card.reset_pressed.connect(_ask_reset)
		card.drop_pressed.connect(_ask_drop)
		card.day_changed.connect(refresh_tasks, CONNECT_DEFERRED)
		sheet.add_child(card)
	for at: int in _BOUNTIES.SLOTS.size():
		var bounty := _tasks.bounty_card(_BOUNTIES.SLOTS[at])
		var card := _BOUNTY_CARD.new()
		card.set_meta("bounty", at)
		card.show_bounty(bounty, int(bounty["id"]) == chosen)
		card.track_pressed.connect(_pick_task)
		sheet.add_child(card)


## A reset is only used up once one of the new tasks is picked.
func _ask_reset(slot: String) -> void:
	var name_of := String(_SPECIAL.NAMES[slot])
	var left := _tasks.resets_left(slot)
	if left <= 0:
		_ask_confirm("You are out of resets for your %s.\nYou get a new one every %s!" % [name_of, "day" if slot == _SPECIAL.DAILY else "week"], Callable())
		return
	var cost := "your last reset" if left == 1 else "1 of your %d resets" % left
	_ask_confirm("Swap your %s for a new one?\nYou will start over from 0.\nThis uses %s." % [name_of, cost], _open_swap.bind(slot))


func _open_swap(slot: String) -> void:
	_close_swap()
	var offers: Array = _tasks.reset_choices(slot).map(func(id: int) -> Dictionary: return {"id": id})
	if not _open or offers.is_empty():
		call_deferred("_fill_tasks")
		return
	_swap = _QUEST_CHOICE.new() as QuestChoice
	_swap.name = "SwapChoice"
	_swap.over_book()
	_swap.chosen.connect(_swap_picked.bind(slot))
	add_child(_swap)
	_swap.show_quests(_QUEST_CHOICE.special_cards(_tasks, offers), "Pick a new %s!" % _SPECIAL.NAMES[slot])


func _swap_picked(quest_id: int, slot: String) -> void:
	_close_swap()
	if quest_id != 0 and _tasks.use_reset(slot, quest_id):
		ToonGui.play_sfx(self, "res://assets/audio/sfx/tick_counter.ogg")
	call_deferred("_fill_tasks")


func _close_swap() -> void:
	var panel := _swap
	_swap = null
	ToonGui.dismiss_after_click(panel)


func _ask_drop() -> void:
	_ask_confirm("Give up this Just for Fun task?\nAn HQ Officer still has the same three for you.", func() -> void:
		_tasks.drop_fun()
		call_deferred("_fill_tasks"))


## A task with somebody to see gets a Teleport button, paid in jellybeans.
func _offer_trip(poster: QuestPoster, task: Dictionary) -> void:
	var scene := get_tree().current_scene
	if _guided or scene == null or (_loadout != null and _loadout.hp < 1):
		return
	var arrival := scene.get_node_or_null("PlaygroundToon")
	if arrival == null or not arrival.has_method("teleport_to_task"):
		return
	var trip: Dictionary = _TRIP.plan(task, scene.scene_file_path, _tasks)
	if trip.is_empty():
		return
	poster.offer_trip(_pill("Teleport"), int(trip["cost"]), _beans_held() >= int(trip["cost"]))
	poster.trip_pressed.connect(_ask_trip.bind(trip))


## The jar pays first, then the bank and the vault.
func _beans_held() -> int:
	return _BEANS.pouch() + _BEANS.bank() + _BEANS.vault()


func _ask_trip(trip: Dictionary) -> void:
	var cost := int(trip["cost"])
	if _beans_held() < cost:
		_ask_confirm("You need %d jellybeans to teleport. You have %d." % [cost, _beans_held()], Callable())
		return
	var price := "for %d jellybeans" % cost if cost > 0 else "for free"
	_ask_confirm("Teleport to %s %s?" % [String(trip["place"]), price], _take_trip.bind(trip))


func _take_trip(trip: Dictionary) -> void:
	var scene := get_tree().current_scene
	var arrival: Node = scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if arrival == null or not arrival.has_method("teleport_to_task"):
		return
	close()
	arrival.call("teleport_to_task", trip)


func _pick_task(quest_id: int) -> void:
	if _tasks == null:
		return
	_tasks.track(quest_id)
	call_deferred("_fill_tasks")


func _back_to_hood() -> void:
	var scene_path := ""
	var current := get_tree().current_scene
	if current != null:
		scene_path = current.scene_file_path
	if _PLACES.is_estate(scene_path) or _PLACES.is_house(scene_path):
		if _tasks == null:
			return
		var dest := _tasks.return_hood()
		if dest == 0:
			return
		_travel(dest)
		return
	var zone := _LINKS.zone_for_scene(scene_path)
	var hood := _LINKS.hood_of(zone) if zone != 0 else _PLACES.hood_for_scene(scene_path)
	if hood == 0:
		return
	# The Hideout is a secret until a Toon has found it, so the way back is the park above it.
	if hood == ToonTasks.HIDEOUT and (_tasks == null or not _tasks.has_teleport(hood)):
		hood = 6000
	_travel(hood)


func _ask_switch() -> void:
	_ask_confirm("Switch toons?", _leave_for_chooser)


func _ask_quit() -> void:
	_ask_confirm("Quit the game?", _leave_game)


func _ask_confirm(message_text: String, action: Callable) -> void:
	if _guided or _exit_dialog != null:
		return
	_exit_accept = action
	var dialog := Control.new()
	dialog.name = "ExitConfirm"
	dialog.mouse_filter = MOUSE_FILTER_STOP
	dialog.set_anchors_preset(PRESET_FULL_RECT)
	_exit_dialog = dialog
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.mouse_filter = MOUSE_FILTER_STOP
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dialog.add_child(dim)
	var frame := TextureRect.new()
	frame.texture = _DIALOG
	frame.modulate = Color(1, 1, 0.75)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	dialog.add_child(frame)
	var message := Label.new()
	message.text = message_text
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.mouse_filter = MOUSE_FILTER_IGNORE
	dialog.add_child(message)
	dialog.add_child(_exit_choice(_OK_UP, _OK_DOWN, _OK_HOVER, "OK", _accept_exit))
	dialog.add_child(_exit_choice(_CANCEL_UP, _CANCEL_DOWN, _CANCEL_HOVER, "Cancel", _close_exit))
	add_child(dialog)
	move_child(dialog, get_child_count() - 1)
	_layout_exit()


func _exit_choice(up: Texture2D, down: Texture2D, hover: Texture2D, caption: String, action: Callable) -> Control:
	var box := Control.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	var button := TextureButton.new()
	button.texture_normal = up
	button.texture_pressed = down
	button.texture_hover = hover
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	box.add_child(button)
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(label)
	return box


func _layout_exit() -> void:
	if _exit_dialog == null or not is_instance_valid(_exit_dialog):
		return
	var view := get_viewport_rect().size
	if view.y < 2.0:
		return
	_exit_dialog.position = Vector2.ZERO
	_exit_dialog.size = view
	var dim := _exit_dialog.get_child(0) as Control
	dim.position = Vector2.ZERO
	dim.size = view
	ToonGui.place(_exit_dialog.get_child(1), view, -0.0281, -0.0426, 1.4792, 1.3047)
	var message := _exit_dialog.get_child(2) as Label
	var px := maxi(int(round(0.07 * view.y * 0.5)), 1)
	ToonGui.style_label(message, Color(0.08, 0.08, 0.08), px, Color(0, 0, 0, 0), 0)
	ToonGui.place(message, view, 0.0, 0.08, 1.2, 0.22)
	_place_exit_choice(_exit_dialog.get_child(3), view, -0.2)
	_place_exit_choice(_exit_dialog.get_child(4), view, 0.2)


func _place_exit_choice(box: Node, view: Vector2, x: float) -> void:
	var host := box as Control
	host.position = Vector2.ZERO
	host.size = view
	var button := box.get_child(0) as Control
	var caption := box.get_child(1) as Label
	ToonGui.place(button, view, x, -0.4, 0.1125, 0.1125)
	var px := maxi(int(round(0.06 * view.y * 0.5)), 1)
	ToonGui.style_label(caption, Color(0, 0, 0), px, Color(0, 0, 0, 0), 0)
	ToonGui.place(caption, view, x, -0.5, 0.4, 0.1)


func _close_exit() -> void:
	var dialog := _exit_dialog
	_exit_dialog = null
	_exit_accept = Callable()
	ToonGui.dismiss_after_click(dialog)


func _accept_exit() -> void:
	var action := _exit_accept
	var dialog := _exit_dialog
	_exit_dialog = null
	_exit_accept = Callable()
	ToonGui.dismiss_after_click(dialog)
	if action.is_valid():
		action.call_deferred()


func _leave_for_chooser() -> void:
	var scene := get_tree().current_scene
	var arrival: Node = scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if arrival != null and arrival.has_method("quit_to_chooser"):
		close()
		arrival.call("quit_to_chooser")
		return
	ToonLoading.change_to(_PICK_SCENE)


func _leave_game() -> void:
	if _tasks != null and _tasks.in_playground:
		_tasks.save()
	if _loadout != null:
		_loadout.save()
	var tree := get_tree()
	var scene := tree.current_scene
	var arrival: Node = scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if arrival != null and arrival.has_method("quit_by_hole"):
		await arrival.call("quit_by_hole")
	tree.quit()


func can_leave() -> bool:
	return not _guided


## ShardPage.choseShard. Welcome Valley keeps lastHood. Any other district
## throws the hole and comes up in that district's copy of the playground.
func teleport_district(hood: int, remember: bool) -> void:
	if not can_leave():
		return
	var scene := get_tree().current_scene
	var arrival: Node = scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if arrival != null and arrival.has_method("teleport_to_hood"):
		close()
		arrival.call("teleport_to_hood", hood, remember)
		return
	close()
	_ARRIVAL.keep_last_hood = not remember
	_ARRIVAL.teleport_in = true
	_ARRIVAL.portal_in = true
	if remember and _tasks != null:
		_tasks.note_hood(hood)
	ToonLoading.change_to(_PLACES.scene_for(hood))


func _travel(hood: int) -> void:
	if _guided:
		return
	var scene := get_tree().current_scene
	var arrival: Node = scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if arrival != null and arrival.has_method("teleport_to_hood"):
		close()
		arrival.call("teleport_to_hood", hood)
		return
	_ARRIVAL.teleport_in = true
	if _tasks != null:
		_tasks.note_hood(hood)
	ToonLoading.change_to(_PLACES.scene_for(hood))


func _show_tab_name(index: int) -> void:
	if _guided or not _open:
		return
	_tab_name.text = _PAGE_NAMES[index]
	_tab_name.visible = true
	var tab := _tabs[index]
	var wide := _tab_name.get_minimum_size().x + 4.0
	var left := _on_left(index)
	var before := _cover.position.x + tab.position.x - 8.0
	var after := _cover.position.x + tab.position.x + tab.size.x + 8.0
	# The name goes beside the book, or over the page when the screen has no room there.
	var goes_before := before - wide >= 0.0 if left else after + wide > get_viewport_rect().size.x
	_tab_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if goes_before else HORIZONTAL_ALIGNMENT_LEFT
	_tab_name.position = Vector2(before - wide if goes_before else after, _cover.position.y + tab.position.y + tab.size.y * 0.2)
	_tab_name.size = Vector2(wide, tab.size.y)


func _on_left(index: int) -> bool:
	return index >= _right_count()


## How many tabs are on the right. It only grows once the left edge is full.
func _right_count() -> int:
	return maxi(_RIGHT_TABS, _tabs.size() - _MOST_TABS)


func _hide_tab_name() -> void:
	_tab_name.visible = false


func _lock_button(locked: bool) -> void:
	if _button == null:
		return
	_button.mouse_filter = MOUSE_FILTER_IGNORE if locked else MOUSE_FILTER_STOP


func _apply_arrows() -> void:
	_prev.visible = _open and not _guided and _page > 0
	_next.visible = _open and _page < _pages.size() - 1 and (not _guided or _next_armed)


func _layout() -> void:
	var view := get_viewport_rect().size
	_place_button()
	# The open book is 2 by 1.5 aspect units, 75% of the screen tall, shifted up 0.1.
	# Handheld Mode opens it as tall as the screen has room for, except in the Toontorial,
	# where HQ Harry talks underneath it.
	var book_h := view.y * (0.9 if _UI.handheld_on() and not _guided else 0.75)
	var book_w := book_h * (2.0 / 1.5)
	if book_w > view.x:
		book_w = view.x
		book_h = book_w * (1.5 / 2.0)
	var top := (view.y - book_h) * 0.5 - view.y * 0.05
	_cover.size = Vector2(book_w, book_h)
	_cover.position = Vector2((view.x - book_w) * 0.5, maxf(top, 0.0))
	# MapPage's map is the page footprint: 1.746 by 1.3095, just under the top of the book.
	var page_origin := _cover.size * Vector2(0.0635, 0.0118)
	var page_size := _cover.size * Vector2(0.873, 0.873)
	var title_px := maxi(int(page_size.y * 0.07), 18)
	var body_px := maxi(int(page_size.y * 0.038), 13)
	for sheet in _pages:
		sheet.position = page_origin
		sheet.size = page_size
		var title := sheet.get_node_or_null("Title") as Label
		if title:
			title.position = Vector2(0, 0)
			title.size = Vector2(page_size.x, float(title_px) + 8.0)
			ToonGui.style_label(title, Color(0.08, 0.08, 0.08), title_px, Color(0, 0, 0, 0), 0)
	if _options != null:
		_options.layout(page_size, body_px, _guided)
	_layout_exit()
	if _districts_page != null:
		_districts_page.layout(page_size)
	_layout_map(page_size, body_px)
	_layout_gags(page_size, body_px)
	_layout_tasks(page_size)
	if _tracks_page != null:
		_tracks_page.layout(page_size)
		if _open and _page == PAGE_TRACKS:
			_tracks_page.refresh()
	if _know != null:
		_know.layout(page_size)
	if _cogs != null:
		_cogs.layout(page_size)
	if _fish != null:
		_fish.call("layout", page_size)
	if _karts != null:
		_karts.call("layout", page_size)
	if _golf != null:
		_golf.call("layout", page_size)
	if _disguise != null:
		_disguise.layout(page_size)
	if _sos != null:
		_sos.call("layout", page_size)
	if _garden != null:
		_garden.call("layout", page_size)
	if _events != null:
		_events.call("layout", page_size)
	if _achievements != null:
		_achievements.layout(page_size)
	if _codes != null:
		_levels.layout(page_size)
		_stats.layout(page_size)
		_codes.layout(page_size)
	if _developer != null:
		_developer.call("layout", page_size)
	# pageTabFrame scale 1.25, each tab scale 0.06, frame ±0.575, step 0.07.
	var tab_size := Vector2(_cover.size.x * 0.058, _cover.size.y * 0.0548)
	for tab_index in _tabs.size():
		var tab := _tabs[tab_index]
		var left := _on_left(tab_index)
		var row := tab_index - _right_count() if left else tab_index
		var center := Vector2(_cover.size.x * (0.026 if left else 0.974), _cover.size.y * (0.1 + float(row) * 0.0565))
		tab.position = center - tab_size * 0.5
		tab.size = tab_size
	# arrow_button is a 1x1 card at scale 0.1, centered on (±0.838, -0.661).
	var arrow := Vector2(_cover.size.x, _cover.size.x) * 0.05
	_prev.custom_minimum_size = Vector2.ZERO
	_next.custom_minimum_size = Vector2.ZERO
	_prev.size = arrow
	_next.size = arrow
	_prev.pivot_offset = arrow * 0.5
	_next.pivot_offset = arrow * 0.5
	var prev_center := Vector2(_cover.size.x * 0.081, _cover.size.y * 0.9406667)
	var next_center := Vector2(_cover.size.x * 0.919, prev_center.y)
	_prev.position = prev_center - arrow * 0.5
	_next.position = next_center - arrow * 0.5
	_ribbon.queue_redraw()
	_apply_peek()


func _layout_map(page_size: Vector2, _body_px: int) -> void:
	_map.fit(page_size)
	# MapPage parents these to the map, below the picture: the label at
	# (-0.43, 0, -0.726), Go Home at (0.15, 0, -0.74), Back at (0.55, 0, -0.74).
	var here_px := maxi(int(page_size.y * 0.046), 13)
	var here_size := _map_span(0.84, 0.15, page_size)
	_here.position = _map_footer(-0.43, -0.726, page_size) - here_size * 0.5
	_here.size = here_size
	ToonGui.settle(_here, here_size)
	ToonGui.style_label(_here, Color(0, 0, 0, 1), here_px, Color(0, 0, 0, 0), 0)
	var home_size := _map_span(0.425 * 0.66, 0.108333 * 1.1, page_size)
	_place_pill(_go_home, _map_footer(0.15, -0.74, page_size) - home_size * 0.5, home_size, maxi(int(page_size.y * 0.042), 12))
	var back_size := _map_span(0.425 * 1.3, 0.108333 * 1.1, page_size)
	_place_pill(_go_back, _map_footer(0.55, -0.74, page_size) - back_size * 0.5, back_size, maxi(int(page_size.y * 0.042), 12))


func _layout_gags(page_size: Vector2, body_px: int) -> void:
	var sheet := _pages[PAGE_GAGS]
	_gag_title.visible = false
	var row_w := page_size.x * 0.95
	_gag_board.fit(Rect2((page_size.x - row_w) * 0.5, page_size.y * 0.075, row_w, page_size.y * 0.655))
	_gag_boosts.fit(Rect2((page_size.x - row_w) * 0.5, page_size.y * 0.004, row_w, page_size.y * 0.064))
	_gag_back.size = page_size
	_gag_back.queue_redraw()
	var row_h := page_size.y * 0.09
	var footer_y := page_size.y * 0.745
	var box := Vector2(page_size.x * 0.48, maxf(page_size.y * 0.215, row_h))
	_totals_px = maxi(body_px - 1, 12)
	_place_cream(sheet, _totals, "TotalsPlate", Vector2(page_size.x * 0.03, footer_y), box, _totals_px)
	if _gag_hover.x >= 0:
		_on_gag(_gag_hover.x, _gag_hover.y)
	else:
		_clear_gag()
	var can := minf(box.y * 0.92, page_size.x * 0.14)
	_trash.position = Vector2(page_size.x * 0.53, footer_y + (box.y - can) * 0.5)
	_trash.size = Vector2(can, can)
	_trash_caption.position = _trash.position + Vector2(0.0, can * 0.62)
	_trash_caption.size = Vector2(can, can * 0.38)
	ToonGui.style_label(_trash_caption, Color.WHITE, maxi(int(can * 0.16), 10), Color(0, 0, 0), 2)
	var jar := sheet.get_node("Jar") as TextureRect
	jar.position = Vector2(page_size.x * 0.70, footer_y)
	jar.size = Vector2(box.y, box.y)
	refresh_jar()
	var note_h := page_size.y * 0.075
	var note_x := jar.position.x - page_size.x * 0.06
	var note_w := page_size.x * 0.93 - note_x
	_saved.position = Vector2(note_x, page_size.y * 0.965)
	_saved.size = Vector2(note_w, note_h)
	_saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_saved.clip_text = true
	var note_px := maxi(int(note_h * 0.42), 18)
	while note_px > 8 and ToonGui.font().get_multiline_string_size(_saved.text, HORIZONTAL_ALIGNMENT_LEFT, -1, note_px).x > note_w:
		note_px -= 1
	ToonGui.style_label(_saved, Color(0.05, 0.14, 0.4), note_px, Color(0, 0, 0, 0), 0)


func _draw_gag_back() -> void:
	var the_page := _gag_back.size
	_ART.card(_gag_back, Rect2(the_page.x * -0.02, the_page.y * 0.02, the_page.x * 1.04, the_page.y * 1.07), the_page.y * 0.06, Color(0.2, 0.55, 0.95), the_page.y * 0.014)


func _layout_tasks(page_size: Vector2) -> void:
	var sheet := _pages[PAGE_TASKS]
	var title := sheet.get_node_or_null("Title") as Label
	if title != null:
		var title_px := maxi(int(_map_span(0.12, 0.12, page_size).y), 16)
		var title_h := float(title_px) * 1.3
		var title_at := _book_point(0.0, 0.6, page_size)
		title.position = Vector2(0.0, title_at.y - title_h * 0.5)
		title.size = Vector2(page_size.x, title_h)
		ToonGui.style_label(title, Color(0.08, 0.08, 0.08), title_px, Color(0, 0, 0, 0), 0)
	# Three across and three down, in line with the three special tasks beside them.
	var top := page_size.y * 0.125
	var gap := Vector2(page_size.x * 0.0095, page_size.y * 0.016)
	var card := Vector2(page_size.x * 0.236, page_size.y * 0.212)
	var side := Vector2(page_size.x * 0.262, card.y)
	# The three Bounties go under everything else.
	var wanted := Vector2((page_size.x - gap.x * 2.0) / 3.0, page_size.y * 0.176)
	var poster := Vector2(page_size.x * 0.4, page_size.x * 0.4 * 0.704)
	# Held up by its hotkey, the page leaves room at the bottom for the guild's four tasks.
	var strip := _peek != "" and not _GUILD.mine().is_empty()
	if strip:
		card.y = page_size.y * 0.185
		side.y = card.y
		wanted.y = page_size.y * 0.125
	var low := top + 3.0 * (card.y + gap.y)
	for child in sheet.get_children():
		var box := child as Control
		if box.has_meta("spot"):
			var spot := int(box.get_meta("spot"))
			box.position = Vector2((spot % 3) * (card.x + gap.x), top + floori(spot / 3.0) * (card.y + gap.y))
			box.call("layout", card)
			box.call("place_poster", page_size, poster)
		elif box.has_meta("row"):
			box.position = Vector2(page_size.x - side.x, top + int(box.get_meta("row")) * (side.y + gap.y))
			box.call("layout", side)
		elif box.has_meta("bounty"):
			box.position = Vector2(int(box.get_meta("bounty")) * (wanted.x + gap.x), low)
			box.call("layout", wanted)
		elif box.has_meta("guild"):
			var slot := int(box.get_meta("guild"))
			if strip:
				var each := (page_size.x - gap.x * 3.0) / 4.0
				box.position = Vector2(slot * (each + gap.x), low + wanted.y + gap.y)
				box.size = Vector2(each, page_size.y * 0.985 - box.position.y)
			else:
				var each := Vector2(page_size.x * 0.49, page_size.y * 0.33)
				box.position = Vector2((slot % 2) * page_size.x * 0.51, page_size.y * 0.17 + floori(slot / 2.0) * page_size.y * 0.36)
				box.size = each
		elif box.has_meta("task_tab"):
			var wide := page_size.x * 0.114
			var k := maxf(page_size.y, 1.0) / 560.0
			box.set("letters", 14.0)
			box.call("seat", (page_size.x - (3 - int(box.get_meta("task_tab"))) * wide * 1.03) / k, 22.0, wide / k, 37.0, k)
		elif box.name == "Story":
			box.position = Vector2(0.0, page_size.y * 0.125)
			box.size = Vector2(page_size.x, page_size.y * 0.86)
		elif box.name == "GuildNote":
			box.position = Vector2(0.0, page_size.y * 0.3)
			box.size = Vector2(page_size.x, page_size.y * 0.3)
			ToonGui.style_label(box as Label, Color(0.16, 0.12, 0.3), maxi(int(page_size.y * 0.045), 10), Color(0, 0, 0, 0), 0)
		elif box.name == "Count":
			box.position = Vector2(page_size.x * 0.012, page_size.y * 0.045)
			box.size = Vector2(page_size.x * 0.28, page_size.y * 0.06)
			ToonGui.style_label(box as Label, Color(0.16, 0.12, 0.3), maxi(int(page_size.y * 0.04), 10), Color(0, 0, 0, 0), 0)


func _place_cream(sheet: Control, label: Label, plate_name: String, at: Vector2, box: Vector2, body_px: int) -> void:
	# dialog_box.png keeps its corners in a 16px margin, so the words sit inside that.
	var pad := Vector2(box.x * 0.1, box.y * 0.16)
	label.position = at + pad
	label.size = Vector2(maxf(box.x - pad.x * 2.0, 1.0), maxf(box.y - pad.y * 2.0, 1.0))
	ToonGui.style_label(label, Color(0.05, 0.14, 0.4), maxi(body_px - 1, 12), Color(0, 0, 0, 0), 0)
	var plate := sheet.get_node_or_null(plate_name) as Control
	if plate != null:
		plate.position = at
		plate.size = box


## A point in the book's own coordinates, in this page's pixels.
func _book_point(book_x: float, book_z: float, page_size: Vector2) -> Vector2:
	var fx := (book_x + 1.0) / 2.0
	var fy := (0.75 - book_z) / 1.5
	return Vector2((fx - 0.0635) / 0.873 * page_size.x, (fy - 0.0118) / 0.873 * page_size.y)


## A point on the map node, in the page's pixels. The map sits at z 0.0775, scale 0.97.
func _map_footer(local_x: float, local_z: float, page_size: Vector2) -> Vector2:
	var book_x := local_x * 0.97
	var book_z := 0.0775 + local_z * 0.97
	var fx := (book_x + 1.0) / 2.0
	var fy := (0.75 - book_z) / 1.5
	return Vector2((fx - 0.0635) / 0.873 * page_size.x, (fy - 0.0118) / 0.873 * page_size.y)


## Width and height in aspect units, turned into page pixels. The map picture is 1.746 by 1.3095.
func _map_span(aspect_w: float, aspect_h: float, page_size: Vector2) -> Vector2:
	return Vector2(aspect_w / 1.746 * page_size.x, aspect_h / 1.3095 * page_size.y)


func _place_pill(button: TextureButton, at: Vector2, box: Vector2, body_px: int) -> void:
	button.position = at
	button.size = box
	ToonGui.pill_fit(button)
	var fit := maxi(int(box.y / 1.45), 8)
	var px := mini(maxi(body_px - 1, 8), fit)
	button.set_meta("caption_px", px)
	_fit_pill(button)


## Shrinks a long caption until it fits between the round ends of its button.
func _fit_pill(button: TextureButton) -> void:
	var caption := button.get_child(0) as Label
	var px := int(button.get_meta("caption_px", 0))
	if caption == null or px <= 0:
		return
	var words := ToonGui.font().get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var room := button.size.x * 0.84
	if words > room:
		px = maxi(int(float(px) * room / words), 8)
	ToonGui.style_label(caption, Color(0.12, 0.12, 0.14), px, Color(0, 0, 0, 0), 0)


func _restore_peek() -> void:
	if _cover == null or _pages.size() <= PAGE_TASKS:
		return
	var origin := _cover.size * Vector2(0.0635, 0.0118)
	for index in [PAGE_GAGS, PAGE_TASKS]:
		var sheet := _pages[index]
		if sheet.get_parent() != _cover:
			sheet.reparent(_cover)
		sheet.position = origin
		if not _open:
			sheet.visible = false
	_gag_back.visible = false
	var title := _pages[PAGE_TASKS].get_node_or_null("Title") as Label
	if title != null:
		title.visible = true


## The gag rows and task posters sit where the book page would, with the book itself hidden.
func _apply_peek() -> void:
	if _peek != "gags" and _peek != "tasks":
		return
	var sheet := _pages[PAGE_GAGS if _peek == "gags" else PAGE_TASKS]
	if sheet.get_parent() != self:
		sheet.reparent(self)
	sheet.position = _cover.position + _cover.size * Vector2(0.0635, 0.0118)
	sheet.visible = true
	if _peek == "gags":
		_gag_back.visible = true
		_refresh_gags()
	else:
		_fill_tasks()
		var title := sheet.get_node_or_null("Title") as Label
		if title != null:
			title.visible = false
	if _button != null:
		move_child(_button, get_child_count() - 1)


func _notification(what: int) -> void:
	if what != NOTIFICATION_RESIZED or _button == null:
		return
	if _open or _peek != "":
		_layout()
	else:
		_place_button()


## Handheld Mode was switched on this book's own Options page.
func resize_screen() -> void:
	_layout()
	get_viewport().size_changed.emit()


func _place_button() -> void:
	if not is_inside_tree():
		return
	var view := get_viewport_rect().size
	if view.x < 1.0:
		return
	var home := closed_rect(view)
	_button.custom_minimum_size = home.size
	_button.size = home.size
	_button.position = home.position


static func closed_rect(view: Vector2) -> Rect2:
	var box := _BUTTON_SIZE * _UI.size_up()
	var home := Vector2(view.x - box.x - 28.0, view.y - box.y - 22.0)
	return Rect2(_UI.moved("book", home, box, view), box)


func screen_rect() -> Rect2:
	return button_rect() if _button.is_visible_in_tree() else Rect2()


func _button_home() -> Vector2:
	return closed_rect(get_viewport_rect().size).position


func _play(player: AudioStreamPlayer) -> void:
	if player != null and player.stream != null:
		player.play()


## A place on the map was clicked.
func _pick_hood(hood: int) -> void:
	if _guided or _tasks == null:
		return
	if posmod(hood, 1000) != 0:
		_go_to_street(hood)
		return
	if _tasks.has_teleport(hood):
		_travel(hood)


## Local Hero. A Toon comes out by the tunnel that leads back to the playground.
func _go_to_street(zone: int) -> void:
	var path := _LINKS.scene_for_zone(zone)
	var hood := _LINKS.hood_of(zone)
	var scene := get_tree().current_scene
	var arrival: Node = scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if path == "" or not _KNOW.hero_hoods(_tasks).has(hood) or arrival == null or not arrival.has_method("teleport_by"):
		return
	close()
	arrival.call("teleport_by", path, hood, func() -> void:
		_ARRIVAL.portal_in = true
		_ARRIVAL.teleport_in = true
	)
