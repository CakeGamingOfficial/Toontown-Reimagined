class_name ShtickerBook
extends Control

## ShtikerBook. The corner button opens the book on a blue field, icon tabs
## sit down the right edge, and the pages are Options, Districts, the map,
## Gags, ToonTasks, Gag Training, the Cog Gallery, Fishing, Karts, Golf, Cog Disguise, SOS Toons, Gardening, Events, and Developer. Harry's reward still opens on the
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
const PAGE_COGS := 6
const PAGE_FISH := 7
const PAGE_KARTS := 8
const PAGE_GOLF := 9
const PAGE_DISGUISE := 10
const PAGE_SOS := 11
const PAGE_GARDEN := 12
const PAGE_EVENTS := 13
const PAGE_DEVELOPER := 14
const _PAGE_NAMES: PackedStringArray = ["Options", "Districts", "Map", "Gags", "ToonTasks", "Gag Training", "Cog Gallery", "Fishing", "Karts", "Golf", "Cog Disguise", "SOS Toons", "Gardening", "Events", "Developer"]
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")

const _BOOK := preload("res://assets/gui/tutorial/book/big_book.png")
const _CLOSED := preload("res://assets/gui/tutorial/book/BookIcon_CLSD.png")
const _OPEN_ICON := preload("res://assets/gui/tutorial/book/BookIcon_OPEN.png")
const _HOVER := preload("res://assets/gui/tutorial/book/BookIcon_RLVR.png")
const _ARROW := preload("res://assets/gui/tutorial/book/arrow_button.png")
const _MAP := preload("res://assets/gui/tutorial/book/toontown_map_farm.png")
const _CLOUD := preload("res://assets/gui/tutorial/book/cloud.png")
const _JAR := preload("res://assets/gui/tutorial/book/jar.png")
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
## One color for each page. Its tab and its title ribbon share it.
const _TAB_TINTS: Array[Color] = [
	Color(0.55, 0.6, 0.72), Color(0.2, 0.68, 0.85), Color(0.35, 0.75, 0.3), Color(0.98, 0.5, 0.2), Color(0.95, 0.75, 0.15),
	Color(0.65, 0.42, 0.9), Color(0.62, 0.45, 0.36), Color(0.2, 0.55, 0.95), Color(0.92, 0.28, 0.25), Color(0.25, 0.7, 0.45),
	Color(0.48, 0.45, 0.55), Color(0.95, 0.45, 0.7), Color(0.5, 0.72, 0.2), Color(0.95, 0.55, 0.35), Color(0.4, 0.5, 0.6),
]
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _BUTTON_SIZE := Vector2(102.0, 102.0)
const _ROW := preload("res://assets/gui/tutorial/InventoryRow.png")
const _TRASH_CLOSED := preload("res://assets/toons/gui/TrashCan_CLSD.png")
const _TRASH_OPEN := preload("res://assets/toons/gui/TrashCan_OPEN.png")
const _TRASH_HOVER := preload("res://assets/toons/gui/TrashCan_RLVR.png")
# InventoryNew places one icon from AvPropsNew on each well of InventoryRow.
const _GAG_ICON: Array[Texture2D] = [
	preload("res://assets/gui/tutorial/gags/inventory_feather.png"),
	preload("res://assets/gui/tutorial/gags/inventory_megaphone.png"),
	preload("res://assets/gui/tutorial/gags/inventory_lipstick.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bamboo_cane.png"),
	preload("res://assets/gui/tutorial/gags/inventory_pixiedust.png"),
	preload("res://assets/gui/tutorial/gags/inventory_juggling_cubes.png"),
	preload("res://assets/gui/tutorial/gags/inventory_ladder.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bannana_peel.png"),
	preload("res://assets/gui/tutorial/gags/inventory_rake.png"),
	preload("res://assets/gui/tutorial/gags/inventory_marbles.png"),
	preload("res://assets/gui/tutorial/gags/inventory_quicksand_icon.png"),
	preload("res://assets/gui/tutorial/gags/inventory_trapdoor.png"),
	preload("res://assets/gui/tutorial/gags/inventory_tnt.png"),
	preload("res://assets/gui/tutorial/gags/inventory_traintracks.png"),
	preload("res://assets/gui/tutorial/gags/inventory_1dollarbill.png"),
	preload("res://assets/gui/tutorial/gags/inventory_small_magnet.png"),
	preload("res://assets/gui/tutorial/gags/inventory_5dollarbill.png"),
	preload("res://assets/gui/tutorial/gags/inventory_big_magnet.png"),
	preload("res://assets/gui/tutorial/gags/inventory_10dollarbill.png"),
	preload("res://assets/gui/tutorial/gags/inventory_hypno_goggles.png"),
	preload("res://assets/gui/tutorial/gags/inventory_screen.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bikehorn.png"),
	preload("res://assets/gui/tutorial/gags/inventory_whistle.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bugle.png"),
	preload("res://assets/gui/tutorial/gags/inventory_aoogah.png"),
	preload("res://assets/gui/tutorial/gags/inventory_elephant.png"),
	preload("res://assets/gui/tutorial/gags/inventory_fog_horn.png"),
	preload("res://assets/gui/tutorial/gags/inventory_opera_singer.png"),
	preload("res://assets/gui/tutorial/gags/inventory_tart.png"),
	preload("res://assets/gui/tutorial/gags/inventory_fruit_pie_slice.png"),
	preload("res://assets/gui/tutorial/gags/inventory_cream_pie_slice.png"),
	preload("res://assets/gui/tutorial/gags/inventory_fruitpie.png"),
	preload("res://assets/gui/tutorial/gags/inventory_creampie.png"),
	preload("res://assets/gui/tutorial/gags/inventory_cake.png"),
	preload("res://assets/gui/tutorial/gags/inventory_wedding.png"),
	preload("res://assets/gui/tutorial/gags/inventory_squirt_flower.png"),
	preload("res://assets/gui/tutorial/gags/inventory_glass_of_water.png"),
	preload("res://assets/gui/tutorial/gags/inventory_water_gun.png"),
	preload("res://assets/gui/tutorial/gags/inventory_seltzer_bottle.png"),
	preload("res://assets/gui/tutorial/gags/inventory_firehose.png"),
	preload("res://assets/gui/tutorial/gags/inventory_storm_cloud.png"),
	preload("res://assets/gui/tutorial/gags/inventory_geyser.png"),
	preload("res://assets/gui/tutorial/gags/inventory_flower_pot.png"),
	preload("res://assets/gui/tutorial/gags/inventory_sandbag.png"),
	preload("res://assets/gui/tutorial/gags/inventory_anvil.png"),
	preload("res://assets/gui/tutorial/gags/inventory_weight.png"),
	preload("res://assets/gui/tutorial/gags/inventory_safe_box.png"),
	preload("res://assets/gui/tutorial/gags/inventory_piano.png"),
	preload("res://assets/gui/tutorial/gags/inventory_ship.png"),
]
# Centers of the seven wells on InventoryRow, measured from the original card.
const _SLOT_CENTER: PackedFloat32Array = [0.2679, 0.3770, 0.4861, 0.5933, 0.7044, 0.8115, 0.9226]
const _TAB_OPTIONS := preload("res://assets/gui/tutorial/book/tab_options.png")
const _TAB_DISTRICT := preload("res://assets/gui/shticker/tab_district.png")
const _TAB_MAP := preload("res://assets/gui/tutorial/book/tab_map.png")
const _TAB_GAGS := preload("res://assets/gui/tutorial/book/tab_gags.png")
const _TAB_TASKS := preload("res://assets/gui/tutorial/book/tab_tasks.png")
const _TAB_FILM := preload("res://assets/gui/shticker/filmstrip.png")
const _TAB_GEAR := preload("res://assets/gui/shticker/gallery/tab_gear.png")
const _TAB_FISH := preload("res://assets/gui/shticker/fishing/tab_fish.png")
const _TAB_KART := preload("res://assets/gui/shticker/tab_kart.png")
const _TAB_GARDEN := preload("res://assets/gui/shticker/tab_garden.png")
const _TAB_EVENTS := preload("res://assets/gui/shticker/tab_events.png")
const _TAB_DISGUISE := preload("res://assets/gui/shticker/disguise/tab_icon.png")
const _FISH_PAGE := preload("res://scenes/shticker/fish_page.gd")
const _KART_PAGE := preload("res://scenes/shticker/kart_page.gd")
const _GOLF_PAGE := preload("res://scenes/shticker/golf_page.gd")
const _GOLF_TAB := preload("res://assets/gui/golf/score_card_icon.png")
const _SOS_PAGE := preload("res://scenes/shticker/sos_page.gd")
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

const _HOODS: Array[int] = [
	1000, 2000, 3000, 4000, 5000, 6000, 8000, 9000, 10000, 11000, 12000, 13000, 7000, 14000,
]
const _HOOD_NAMES: PackedStringArray = [
	"Donald's Dock", "Toontown Central", "The Brrrgh", "Minnie's Melodyland",
	"Daisy Gardens", "Chip 'n Dale's Acorn Acres", "Goofy Speedway", "Donald's Dreamland",
	"Bossbot HQ", "Sellbot HQ", "Cashbot HQ", "Lawbot HQ", "Funny Farm", "Protobot HQ",
]
# Fractions of the map picture. MapPage leaves the name blank until the pointer
# is over that playground.
const _HOOD_HIT: Array[Rect2] = [
	Rect2(0.78, 0.46, 0.18, 0.15),
	Rect2(0.36, 0.46, 0.28, 0.20),
	Rect2(0.55, 0.16, 0.32, 0.28),
	Rect2(0.36, 0.28, 0.24, 0.16),
	Rect2(0.16, 0.72, 0.26, 0.20),
	Rect2(0.46, 0.72, 0.26, 0.22),
	Rect2(0.02, 0.36, 0.24, 0.22),
	Rect2(0.24, 0.04, 0.30, 0.18),
	Rect2(0.78, 0.68, 0.18, 0.26),
	Rect2(0.02, 0.68, 0.16, 0.26),
	Rect2(0.02, 0.04, 0.22, 0.22),
	Rect2(0.78, 0.04, 0.18, 0.20),
	Rect2(0.13, 0.245, 0.23, 0.13),
	Rect2(0.03, 0.23, 0.135, 0.165),
]

var _tasks: ToonTasks
var _cogs: CogGallery
var _tracks_page: TrackPage
var _fish: Control
var _karts: Control
var _golf: Control
var _garden: Control
var _disguise: DisguisePage
var _sos: Control
var _events: Control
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
var _gag_rows: Array[TextureRect] = []
var _gag_names: Array[Label] = []
var _gag_slots: Array[Control] = []
var _gag_icons: Array[TextureRect] = []
var _gag_counts: Array[Label] = []
var _gag_meters: Array[ColorRect] = []
var _gag_fills: Array[ColorRect] = []
var _gag_exps: Array[Label] = []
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
const _QUEST_SLOT: Array[Vector2] = [
	Vector2(-0.45, 0.25),
	Vector2(-0.45, -0.34),
	Vector2(0.45, 0.25),
	Vector2(0.45, -0.34),
]
var _here: Label
var _go_home: TextureButton
var _go_back: TextureButton
var _options: OptionsPanel
var _exit_dialog: Control
var _exit_accept: Callable
var _map_picture: TextureRect
var _hood_labels: Array[Label] = []
var _hood_clouds: Array[TextureRect] = []
var _hood_hits: Array[Control] = []
var _page := 0
var _open := false
var _presented := false
var _peek := ""
var _gag_peek_at := -10.0
var _task_peek_at := -10.0
var _guided := false
var _open_armed := false
var _next_armed := false
var _close_armed := false
var _pulse: Tween
var _open_sound: AudioStreamPlayer
var _turn_sound: AudioStreamPlayer
var _close_sound: AudioStreamPlayer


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
	if _tasks != null and _tasks.book_ready():
		_button.visible = true
		call_deferred("_place_button")


func present_button() -> void:
	if _tasks != null:
		_tasks.grant_book()
	_guided = true
	_open_armed = false
	_close_armed = false
	_next_armed = false
	_lock_button(true)
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	_button.visible = true
	_button.modulate = Color(1, 1, 1, 0)
	_button.scale = Vector2(1.64, 1.64)
	_button.pivot_offset = _button.size * 0.5
	var view := get_viewport_rect().size
	_button.position = view * 0.5 - _button.size * 0.5
	var home := _button_home()
	var fade := create_tween()
	fade.tween_property(_button, "modulate:a", 1.0, 0.5)
	fade.tween_interval(1.5)
	await fade.finished
	var fly := create_tween()
	fly.set_parallel(true)
	fly.tween_property(_button, "position", home, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	fly.tween_property(_button, "scale", Vector2.ONE, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await fly.finished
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
	_sos.connect("tab_ready", _set_sos_tab)
	_cover.add_child(_sos)
	_pages.append(_sos)
	_garden = _GARDEN_PAGE.new()
	_cover.add_child(_garden)
	_pages.append(_garden)
	_events = _EVENTS_PAGE.new()
	_events.name = "EventsPage"
	_cover.add_child(_events)
	_pages.append(_events)
	_developer = _DEVELOPER_PAGE.new()
	_developer.name = "DeveloperPage"
	_cover.add_child(_developer)
	_pages.append(_developer)
	var icons: Array[Texture2D] = [_TAB_OPTIONS, _TAB_DISTRICT, _TAB_MAP, _TAB_GAGS, _TAB_TASKS, _TAB_FILM, _TAB_GEAR, _TAB_FISH, _TAB_KART, _GOLF_TAB, _TAB_DISGUISE, _TAB_GARDEN, _TAB_EVENTS, _TAB_OPTIONS]
	for index in _PAGE_NAMES.size():
		var tab := Button.new()
		tab.focus_mode = Control.FOCUS_NONE
		# The SOS tab is the playing-card back. Its picture arrives once that page has drawn it.
		if index != PAGE_SOS:
			var icon_index := index
			if index > PAGE_SOS:
				icon_index = index - 1
			tab.icon = icons[icon_index]
		tab.expand_icon = true
		tab.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.add_theme_stylebox_override("normal", _tab_style(index, false))
		tab.add_theme_stylebox_override("hover", _tab_style(index, false))
		tab.add_theme_stylebox_override("pressed", _tab_style(index, true))
		# The training tab is the filmstrip tinted grey, the same as the book icon.
		if index == PAGE_TRACKS or index == PAGE_DISGUISE:
			tab.modulate = Color(0.7, 0.7, 0.7, 1.0)
		tab.pressed.connect(_on_tab.bind(index))
		tab.mouse_entered.connect(_show_tab_name.bind(index))
		tab.mouse_exited.connect(_hide_tab_name)
		_cover.add_child(tab)
		_tabs.append(tab)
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
	_map_picture = TextureRect.new()
	_map_picture.texture = _MAP
	_map_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_map_picture.mouse_filter = MOUSE_FILTER_IGNORE
	_map_picture.name = "Picture"
	sheet.add_child(_map_picture)
	var name_bg := StyleBoxFlat.new()
	name_bg.bg_color = Color(1, 1, 1, 0.4)
	name_bg.set_content_margin_all(4)
	for index in _HOODS.size():
		var cloud := TextureRect.new()
		cloud.texture = _CLOUD
		cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cloud.stretch_mode = TextureRect.STRETCH_SCALE
		cloud.mouse_filter = MOUSE_FILTER_IGNORE
		cloud.visible = false
		_map_picture.add_child(cloud)
		_hood_clouds.append(cloud)
		var hit := Control.new()
		hit.mouse_filter = MOUSE_FILTER_STOP
		hit.mouse_entered.connect(_hover_hood.bind(index, true))
		hit.mouse_exited.connect(_hover_hood.bind(index, false))
		hit.gui_input.connect(_click_hood.bind(index))
		_map_picture.add_child(hit)
		_hood_hits.append(hit)
		var label := Label.new()
		label.text = _HOOD_NAMES[index]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.clip_text = true
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.visible = false
		label.add_theme_stylebox_override("normal", name_bg)
		_map_picture.add_child(label)
		_hood_labels.append(label)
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
	for track in ToonLoadout.TRACK_COUNT:
		var row := TextureRect.new()
		row.texture = _ROW
		row.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		row.stretch_mode = TextureRect.STRETCH_SCALE
		row.mouse_filter = MOUSE_FILTER_IGNORE
		row.modulate = ToonLoadout.TRACK_COLORS[track]
		sheet.add_child(row)
		_gag_rows.append(row)
		var name := Label.new()
		name.text = ToonLoadout.TRACK_NAMES[track].to_upper()
		name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name.mouse_filter = MOUSE_FILTER_IGNORE
		name.clip_text = true
		sheet.add_child(name)
		_gag_names.append(name)
		var meter := ColorRect.new()
		meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter.color = Color(0, 0, 0, 0.45)
		meter.visible = false
		sheet.add_child(meter)
		var fill := ColorRect.new()
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill.color = ToonLoadout.TRACK_COLORS[track]
		fill.visible = false
		sheet.add_child(fill)
		var exp_label := Label.new()
		exp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		exp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		exp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		exp_label.visible = false
		sheet.add_child(exp_label)
		_gag_meters.append(meter)
		_gag_fills.append(fill)
		_gag_exps.append(exp_label)
		for level in ToonLoadout.LEVEL_COUNT:
			var slot := Control.new()
			slot.mouse_filter = MOUSE_FILTER_STOP
			slot.mouse_entered.connect(_on_gag.bind(track, level))
			slot.mouse_exited.connect(_clear_gag)
			slot.gui_input.connect(_click_gag.bind(track, level))
			sheet.add_child(slot)
			var icon := TextureRect.new()
			icon.texture = _GAG_ICON[track * ToonLoadout.LEVEL_COUNT + level]
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = MOUSE_FILTER_IGNORE
			icon.visible = false
			sheet.add_child(icon)
			var count := Label.new()
			count.mouse_filter = MOUSE_FILTER_IGNORE
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			count.clip_text = true
			count.visible = false
			sheet.add_child(count)
			_gag_slots.append(slot)
			_gag_icons.append(icon)
			_gag_counts.append(count)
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
	jar.texture = _JAR
	jar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	jar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	jar.mouse_filter = MOUSE_FILTER_IGNORE
	jar.name = "Jar"
	sheet.add_child(jar)
	_beans = Label.new()
	_beans.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_beans.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_beans.mouse_filter = MOUSE_FILTER_IGNORE
	_beans.text = "%d\n/ %d" % [_BEANS.pouch(), _BEANS.pouch_limit()]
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
	var wide := ToonGui.font().get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var middle := title.get_global_rect().get_center() - _cover.global_position
	middle.y = minf(middle.y, sheet.position.y + px * 0.78)
	var band := Rect2(middle.x - wide * 0.5 - px * 0.9, middle.y - px * 0.6, wide + px * 1.8, px * 1.22)
	var tint := _TAB_TINTS[_page % _TAB_TINTS.size()]
	for side: float in [-1.0, 1.0]:
		var near := band.get_center().x + side * (band.size.x * 0.5 - px * 0.3)
		var tip := near + side * px * 1.15
		var top := band.position.y + px * 0.2
		var foot := band.end.y + px * 0.1
		_ribbon.draw_colored_polygon(PackedVector2Array([Vector2(near, top), Vector2(tip, top), Vector2(tip - side * px * 0.4, (top + foot) * 0.5), Vector2(tip, foot), Vector2(near, foot)]), tint.darkened(0.35))
	_ART.blob(_ribbon, band.grow(px * 0.06), px * 0.36, _ART.INK, _ART.INK)
	_ART.blob(_ribbon, band, px * 0.32, tint.lightened(0.35), tint.darkened(0.08))
	_ART.write(_ribbon, title.text, band.get_center(), int(px * 0.9), band.size.x * 0.94, Color.WHITE, _ART.INK, int(px * 0.26))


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
		await actor.shticker_opened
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
	return null


func close() -> void:
	if _open:
		_close()


func _close() -> void:
	_set_deleting(false)
	_close_exit()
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


func _set_sos_tab(icon: Texture2D) -> void:
	if icon == null or PAGE_SOS >= _tabs.size():
		return
	_tabs[PAGE_SOS].icon = icon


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


func refresh_tasks() -> void:
	_fill_tasks()
	if _tracks_page != null:
		_tracks_page.refresh()


func refresh_jar() -> void:
	if _beans == null:
		return
	_beans.text = "%d\n/ %d" % [_BEANS.pouch(), _BEANS.pouch_limit()]
	if _saved != null:
		_saved.text = _saved_beans()


func _saved_beans() -> String:
	var vault_cap := _BEANS.vault_limit()
	return "Bank %d/%d\nVault %d/%d" % [_BEANS.bank(), _BEANS.BANK_MAX, _BEANS.vault(), vault_cap]


func refresh_gags() -> void:
	if _gag_icons.is_empty():
		return
	_refresh_gags()


func _refresh_gags() -> void:
	refresh_jar()
	_clear_gag()
	var carried := 0
	var limit := ToonLoadout.CARRY
	if _loadout != null:
		carried = _loadout.gag_count()
		limit = _loadout.max_carry
	if _gag_hover.x < 0:
		_show_carry(carried, limit)
	if _loadout == null:
		return
	for track in ToonLoadout.TRACK_COUNT:
		for level in ToonLoadout.LEVEL_COUNT:
			var slot_index := track * ToonLoadout.LEVEL_COUNT + level
			var owned := _loadout.unlocked(track, level)
			var icon := _gag_icons[slot_index]
			var count := _gag_counts[slot_index]
			icon.visible = owned
			count.visible = owned
			if owned:
				var held := _loadout.count_of(track, level)
				count.text = str(held)
				var outline := Color.WHITE if _loadout.is_organic(track, level) else Color(0.05, 0.12, 0.28)
				count.add_theme_color_override("font_outline_color", outline)
				if _deleting and held > 0:
					icon.modulate = Color(1.0, 0.35, 0.35)
				elif _deleting:
					icon.modulate = Color(1, 1, 1, 0.35)
				else:
					icon.modulate = Color.WHITE
	for track in ToonLoadout.TRACK_COUNT:
		_paint_exp_bar(track)


func _paint_exp_bar(track: int) -> void:
	if track < 0 or track >= _gag_meters.size():
		return
	var owned := false
	if _loadout != null:
		for level in ToonLoadout.LEVEL_COUNT:
			if _loadout.unlocked(track, level):
				owned = true
				break
	_gag_meters[track].visible = owned
	_gag_fills[track].visible = owned
	_gag_exps[track].visible = owned
	if not owned or _loadout == null:
		return
	var exp := _loadout.experience_of(track)
	var next := maxi(_loadout.next_skill(track), 1)
	var meter := _gag_meters[track]
	var ratio := clampf(float(exp) / float(next), 0.0, 1.0)
	var fill := _gag_fills[track]
	fill.position = meter.position
	fill.size = Vector2(meter.size.x * ratio, meter.size.y)
	var label := _gag_exps[track]
	label.position = meter.position
	label.size = meter.size
	label.text = "%d/%d" % [exp, next]


func _on_gag(track: int, level: int) -> void:
	if _loadout == null or not _loadout.unlocked(track, level):
		_clear_gag()
		return
	_gag_hover = Vector2i(track, level)
	if _deleting:
		if _loadout.count_of(track, level) <= 0:
			_show_on_totals("Click on a gag to DELETE it.", true)
		else:
			_show_on_totals("%s\n\nClick to delete." % _loadout.gag_name(track, level), true)
		return
	var grown := _loadout.is_organic(track, level)
	var damage := ToonLoadout.gag_damage(track, level, _loadout.experience_of(track))
	var extra := ToonLoadout.damage_bonus(damage) if grown else 0
	var bonus := " (+%d)" % extra if extra > 0 else ""
	var accuracy := ToonLoadout.accuracy_label(track, level, grown)
	var credit := _HOLIDAYS.gag_credit(ToonNet.district_id(), false, 0)
	_show_on_totals("%s\n\nDamage: %d%s\nAccuracy: %s\n%s\n%s" % [
		_loadout.gag_name(track, level),
		damage,
		bonus,
		accuracy,
		ToonLoadout.affects_label(track),
		ToonLoadout.experience_line(level, credit),
	], true)


func _clear_gag() -> void:
	_gag_hover = Vector2i(-1, -1)
	if _totals == null:
		return
	var carried := 0
	var limit := ToonLoadout.CARRY
	if _loadout != null:
		carried = _loadout.gag_count()
		limit = _loadout.max_carry
	_show_carry(carried, limit)


func _show_carry(carried: int, limit: int) -> void:
	_show_on_totals("Total gags\n%d / %d\n\nDamage Rate: 100%%" % [carried, limit], false)


## InventoryNew.showDetail hides the carry line and uses that same card.
## The words stay inside the dialog plate.
func _show_on_totals(text: String, detail: bool) -> void:
	if _totals == null:
		return
	_totals.text = text
	_totals.clip_text = true
	_totals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_totals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_totals.vertical_alignment = VERTICAL_ALIGNMENT_TOP if detail else VERTICAL_ALIGNMENT_CENTER
	var px := _totals_px
	if detail and _totals.size.y > 8.0:
		var lines := maxi(text.split("\n").size(), 1)
		var fit := int(_totals.size.y / float(lines) * 0.78)
		px = clampi(fit, 10, _totals_px)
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
	if _gag_icons.is_empty():
		return
	_refresh_gags()


func _click_gag(event: InputEvent, track: int, level: int) -> void:
	if not _deleting or not (event is InputEventMouseButton):
		return
	var click := event as InputEventMouseButton
	if not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if _loadout == null or not _loadout.toss_gag(track, level):
		return
	get_viewport().set_input_as_handled()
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
	for index in _HOODS.size():
		var seen := _HOODS[index] == 2000 or (_tasks != null and _tasks.has_visited(_HOODS[index]))
		_hood_labels[index].visible = false
		_hood_labels[index].set_meta("seen", 1 if seen else 0)
		_hood_clouds[index].visible = not seen
		_hood_clouds[index].modulate = Color.WHITE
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


func _fill_tasks() -> void:
	var sheet := _pages[PAGE_TASKS]
	for child in sheet.get_children():
		if child is QuestPoster:
			sheet.remove_child(child)
			child.queue_free()
	var cards: Array[Dictionary] = []
	if _tasks != null:
		cards = _tasks.entries()
	if cards.is_empty():
		var blank := QuestPoster.new()
		sheet.add_child(blank)
		blank.for_journal()
		blank.show_task({})
	else:
		for index in cards.size():
			var task: Dictionary = cards[index]
			# The red circle is this task's place in the book, starting at 1.
			task["task_number"] = index + 1
			var poster := QuestPoster.new()
			sheet.add_child(poster)
			poster.for_journal()
			poster.show_task(task)
			poster.allow_track()
			poster.track_pressed.connect(_pick_task)
			poster.show_tracked(int(task.get("id", 0)) == _tracked_id(cards))
			_offer_trip(poster, task)
	_layout_tasks(sheet.size)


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
	_ask_confirm("Teleport to %s for %d jellybeans?" % [String(trip["place"]), cost], _take_trip.bind(trip))


func _take_trip(trip: Dictionary) -> void:
	var scene := get_tree().current_scene
	var arrival: Node = scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if arrival == null or not arrival.has_method("teleport_to_task"):
		return
	close()
	arrival.call("teleport_to_task", trip)


func _tracked_id(cards: Array[Dictionary]) -> int:
	if _tasks == null or cards.is_empty():
		return 0
	var chosen := _tasks.tracked()
	if chosen != 0:
		for card in cards:
			if int(card.get("id", 0)) == chosen:
				return chosen
	return int(cards[0].get("id", 0))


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
	get_tree().quit()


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
	_tab_name.position = _cover.position + tab.position + Vector2(tab.size.x + 8.0, tab.size.y * 0.2)
	_tab_name.size = Vector2(180, tab.size.y)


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
	# Handheld Mode opens it as tall as the screen has room for.
	var book_h := view.y * (0.9 if _UI.handheld_on() else 0.75)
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
	if _developer != null:
		_developer.call("layout", page_size)
	# pageTabFrame scale 1.25, each tab scale 0.06, frame ±0.575, step 0.07.
	var tab_size := Vector2(_cover.size.x * 0.058, _cover.size.y * 0.0565)
	for tab_index in _tabs.size():
		var tab := _tabs[tab_index]
		var center := Vector2(_cover.size.x * 0.974, _cover.size.y * (0.1167 + float(tab_index) * 0.05833))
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


func _layout_map(page_size: Vector2, body_px: int) -> void:
	var side := minf(page_size.x, page_size.y)
	_map_picture.position = Vector2((page_size.x - side) * 0.5, (page_size.y - side) * 0.5)
	_map_picture.size = Vector2(side, side)
	var map_size := _map_picture.size
	var name_px := maxi(int(map_size.y * 0.04), 12)
	for index in _HOOD_HIT.size():
		var spot := _HOOD_HIT[index]
		var rect := Rect2(spot.position * map_size, spot.size * map_size)
		var cloud := _hood_clouds[index]
		cloud.position = rect.position
		cloud.size = rect.size
		var hit := _hood_hits[index]
		hit.position = rect.position
		hit.size = rect.size
		var label := _hood_labels[index]
		# A short, slim spot has no third line, so its name gets more room across.
		var wide := rect.size.x
		if spot.size.x < 0.2 and spot.size.y < 0.18:
			wide = map_size.x * 0.26
		label.position = Vector2(clampf(rect.get_center().x - wide * 0.5, 0.0, map_size.x - wide), rect.position.y)
		label.size = Vector2(wide, rect.size.y)
		ToonGui.style_label(label, Color(0, 0, 0, 1), name_px, Color(0, 0, 0, 0), 0)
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
	# InventoryNew book mode. Rows are 1.6667 by 0.1252, pitched 0.12, from z 0.52.
	# The page rect is the map, 1.746 by 1.3095, whose top is book z 0.73225.
	var row_w := page_size.x * (1.6667 / 1.746)
	var row_h := row_w * (0.1252 / 1.6667)
	var pitch := page_size.y * (0.12 / 1.3095)
	var row_x := (page_size.x - row_w) * 0.5
	var first_center := page_size.y * ((0.73225 - 0.52) / 1.3095)
	var name_px := mini(body_px, maxi(int(row_h * 0.38), 8))
	var count_px := maxi(int(row_h * 0.28), 8)
	for track in ToonLoadout.TRACK_COUNT:
		var row_y := first_center + float(track) * pitch - row_h * 0.5
		var row := _gag_rows[track]
		row.position = Vector2(row_x, row_y)
		row.size = Vector2(row_w, row_h)
		var name := _gag_names[track]
		name.position = Vector2(row_x + row_w * 0.02, row_y)
		name.size = Vector2(row_w * 0.17, row_h * 0.52)
		ToonGui.style_label(name, Color(0.2, 0.2, 0.2), name_px, Color(0, 0, 0, 0), 0)
		var meter := _gag_meters[track]
		meter.position = Vector2(row_x + row_w * 0.02, row_y + row_h * 0.58)
		meter.size = Vector2(row_w * 0.16, row_h * 0.32)
		_paint_exp_bar(track)
		ToonGui.style_label(_gag_exps[track], Color(0, 0, 0, 0.8), maxi(int(row_h * 0.22), 8), Color(0, 0, 0, 0), 0)
		for level in ToonLoadout.LEVEL_COUNT:
			var index := track * ToonLoadout.LEVEL_COUNT + level
			var center := Vector2(row_x + _SLOT_CENTER[level] * row_w, row_y + row_h * 0.5)
			var well := row_w * 0.10
			var slot := _gag_slots[index]
			slot.position = center - Vector2(well, row_h * 0.84) * 0.5
			slot.size = Vector2(well, row_h * 0.84)
			var icon_size := well * 0.78
			var icon := _gag_icons[index]
			icon.position = center - Vector2(icon_size, icon_size) * 0.5
			icon.size = Vector2(icon_size, icon_size)
			var count := _gag_counts[index]
			count.position = center - Vector2(well, row_h * 0.84) * 0.5
			count.size = Vector2(well, row_h * 0.84) - Vector2(well * 0.06, row_h * 0.04)
			ToonGui.style_label(count, Color.WHITE, count_px, Color(0.05, 0.12, 0.28), 2)
	var footer_y := first_center + float(ToonLoadout.TRACK_COUNT - 1) * pitch + row_h * 0.5 + 4.0
	var box := Vector2(page_size.x * 0.24, maxf(page_size.y - footer_y - 4.0, row_h))
	_totals_px = maxi(body_px - 1, 12)
	_place_cream(sheet, _totals, "TotalsPlate", Vector2(page_size.x * 0.27, footer_y), box, _totals_px)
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
	_beans.position = jar.position
	_beans.size = jar.size
	ToonGui.style_title(_beans, Color(0.95, 0.88, 0.1), maxi(int(box.y * 0.22), 14))
	var note_h := page_size.y * 0.075
	var note_x := jar.position.x - page_size.x * 0.06
	var note_w := page_size.x * 0.93 - note_x
	_saved.position = Vector2(note_x, page_size.y + 2.0)
	_saved.size = Vector2(note_w, note_h)
	_saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_saved.clip_text = true
	ToonGui.style_label(_saved, Color(0.05, 0.14, 0.4), maxi(int(note_h * 0.42), 18), Color(0, 0, 0, 0), 0)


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
	# QuestPage places each poster at scale 1.06. The card itself is 0.8 by 0.58.
	var card := _map_span(0.8 * 1.03, 0.58, page_size)
	var index := 0
	for child in sheet.get_children():
		var poster := child as QuestPoster
		if poster == null or index >= _QUEST_SLOT.size():
			continue
		var spot := _QUEST_SLOT[index]
		var center := _book_point(spot.x, spot.y, page_size)
		poster.position = center - card * 0.5
		poster.layout(card)
		index += 1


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
	var caption := button.get_child(0) as Label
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


func _click_hood(event: InputEvent, index: int) -> void:
	if _guided or _tasks == null or index < 0 or index >= _HOODS.size():
		return
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	var hood := _HOODS[index]
	if not _tasks.has_teleport(hood):
		return
	get_viewport().set_input_as_handled()
	_travel(hood)


func _hover_hood(index: int, inside: bool) -> void:
	var label := _hood_labels[index]
	label.visible = inside
	if not inside:
		return
	var hood := _HOODS[index]
	var seen := int(label.get_meta("seen", 0)) == 1
	var going := _tasks != null and _tasks.has_teleport(hood)
	label.text = "Go To\n%s" % _HOOD_NAMES[index] if going else _HOOD_NAMES[index]
	label.add_theme_color_override("font_color", Color(0, 0, 0, 1.0 if seen else 0.65))
	var cloud := _hood_clouds[index]
	if cloud.visible:
		cloud.modulate = Color(1, 1, 1, 0.25 if inside else 1.0)
