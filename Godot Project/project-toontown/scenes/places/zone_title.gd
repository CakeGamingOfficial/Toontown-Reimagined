extends Control

## Hood.spawnTitleText. The sign font draws both cases as the same capitals.
## A playground branch's second line is "Playground". Streets and Cog HQ areas
## use TTLocalizer.GlobalStreetNames. Shop doors never load a new outdoor scene,
## so they do not get a title. Cog HQ lobbies and side areas do.

const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _SHOP_DOOR := preload("res://scenes/interiors/shop_door.gd")
const _GUI := preload("res://scenes/toons/toon_gui.gd")

const _HOLD := 6.1
const _FADE := 0.5
const _SCALE := 0.16

const _ZONE: Dictionary = {
	"res://scenes/playgrounds/donalds_dock.tscn": 1000,
	"res://scenes/streets/barnacle_boulevard.tscn": 1100,
	"res://scenes/streets/seaweed_street.tscn": 1200,
	"res://scenes/streets/lighthouse_lane.tscn": 1300,
	"res://scenes/streets/driftwood_drive.tscn": 1400,
	"res://scenes/playgrounds/toontown_central.tscn": 2000,
	"res://scenes/streets/silly_street.tscn": 2100,
	"res://scenes/streets/loopy_lane.tscn": 2200,
	"res://scenes/streets/punchline_place.tscn": 2300,
	"res://scenes/playgrounds/the_burrrgh.tscn": 3000,
	"res://scenes/streets/walrus_way.tscn": 3100,
	"res://scenes/streets/sleet_street.tscn": 3200,
	"res://scenes/streets/polar_place.tscn": 3300,
	"res://scenes/playgrounds/minnies_melodyland.tscn": 4000,
	"res://scenes/streets/alto_avenue.tscn": 4100,
	"res://scenes/streets/baritone_boulevard.tscn": 4200,
	"res://scenes/streets/tenor_terrace.tscn": 4300,
	"res://scenes/playgrounds/daisy_gardens.tscn": 5000,
	"res://scenes/streets/elm_street.tscn": 5100,
	"res://scenes/streets/maple_street.tscn": 5200,
	"res://scenes/streets/oak_street.tscn": 5300,
	"res://scenes/playgrounds/acorn_acres.tscn": 6000,
	"res://scenes/playgrounds/funny_farm.tscn": 7000,
	"res://scenes/streets/barnyard_boulevard.tscn": 7100,
	"res://scenes/streets/haywire_highway.tscn": 7200,
	"res://scenes/streets/pitchfork_place.tscn": 7300,
	"res://scenes/playgrounds/goofy_speedway.tscn": 8000,
	"res://scenes/playgrounds/donalds_dreamland.tscn": 9000,
	"res://scenes/streets/sleep_street.tscn": 9300,
	"res://scenes/streets/lullaby_lane.tscn": 9100,
	"res://scenes/streets/pajama_place.tscn": 9200,
	"res://scenes/cog_hq/bossbot_country_club.tscn": 10000,
	"res://scenes/cog_hq/bossbot_course.tscn": 10500,
	"res://scenes/cog_hq/bossbot_lobby.tscn": 10100,
	"res://scenes/cog_hq/bossbot_ceo.tscn": 10000,
	"res://scenes/cog_hq/sellbot_courtyard.tscn": 11000,
	"res://scenes/cog_hq/sellbot_lobby.tscn": 11100,
	"res://scenes/cog_hq/sellbot_vp.tscn": 11000,
	"res://scenes/cog_hq/sellbot_factory_exterior.tscn": 11200,
	"res://scenes/cog_hq/sellbot_front_factory.tscn": 11200,
	"res://scenes/cog_hq/sellbot_side_factory.tscn": 11500,
	"res://scenes/cog_hq/sellbot_factory.tscn": 11500,
	"res://scenes/cog_hq/cashbot_trainyard.tscn": 12000,
	"res://scenes/cog_hq/cashbot_lobby.tscn": 12100,
	"res://scenes/cog_hq/cashbot_cfo.tscn": 12000,
	"res://scenes/cog_hq/lawbot_courtyard.tscn": 13000,
	"res://scenes/cog_hq/lawbot_lobby.tscn": 13100,
	"res://scenes/cog_hq/lawbot_cj.tscn": 13000,
	"res://scenes/cog_hq/lawbot_da_lobby.tscn": 13200,
	"res://scenes/cog_hq/lawbot_office.tscn": 13300,
	"res://scenes/cog_hq/protobot_yard.tscn": 14000,
	"res://scenes/cog_hq/protobot_lobby.tscn": 14100,
	"res://scenes/cog_hq/protobot_blueprint.tscn": 14200,
	"res://scenes/cog_hq/protobot_works.tscn": 14300,
	"res://scenes/cog_hq/protobot_chamber.tscn": 14400,
	"res://scenes/cog_hq/protobot_crd.tscn": 14500,
	"res://scenes/cog_hq/protobot_concept.tscn": 14600,
	"res://scenes/playgrounds/toon_estate.tscn": 16000,
	"res://scenes/playgrounds/chip_n_dales_minigolf.tscn": 17000,
	"res://scenes/playgrounds/party_grounds.tscn": 18000,
	"res://scenes/playgrounds/acorn_oaks.tscn": 19000,
	"res://scenes/streets/hickory_hollow.tscn": 19100,
	"res://scenes/streets/smore_street.tscn": 19200,
	"res://scenes/streets/pancake_pass.tscn": 19300,
	"res://scenes/cog_nation/hideout.tscn": 20000,
	"res://scenes/cog_nation/pipeline_pass.tscn": 20100,
	"res://scenes/cog_nation/red_tape_row.tscn": 20200,
	"res://scenes/cog_nation/dig_room.tscn": 20300,
	"res://scenes/cog_nation/cog_city.tscn": 20400,
}

const _HOOD: Dictionary = {
	1000: "Donald's Dock",
	2000: "Toontown Central",
	3000: "The Brrrgh",
	4000: "Minnie's Melodyland",
	5000: "Daisy Gardens",
	6000: "Chip 'n Dale's Park",
	7000: "Funny Farm",
	8000: "Goofy Speedway",
	9000: "Donald's Dreamland",
	10000: "Bossbot HQ",
	11000: "Sellbot HQ",
	12000: "Cashbot HQ",
	13000: "Lawbot HQ",
	14000: "Protobot HQ",
	16000: "your house",
	17000: "Chip 'n Dale's MiniGolf",
	18000: "Party Grounds",
	19000: "Acorn Acres",
	20000: "Cog Nation",
}

const _PLACE: Dictionary = {
	1000: "Playground",
	1100: "Barnacle Boulevard",
	1200: "Seaweed Street",
	1300: "Lighthouse Lane",
	1400: "Driftwood Drive",
	2000: "Playground",
	2100: "Silly Street",
	2200: "Loopy Lane",
	2300: "Punchline Place",
	3000: "Playground",
	3100: "Walrus Way",
	3200: "Sleet Street",
	3300: "Polar Place",
	4000: "Playground",
	4100: "Alto Avenue",
	4200: "Baritone Boulevard",
	4300: "Tenor Terrace",
	5000: "Playground",
	5100: "Elm Street",
	5200: "Maple Street",
	5300: "Oak Street",
	7000: "Playground",
	7100: "Barnyard Boulevard",
	7200: "Haywire Highway",
	7300: "Pitchfork Place",
	9000: "Playground",
	9100: "Lullaby Lane",
	9200: "Pajama Place",
	9300: "Sleep Street",
	19000: "Playground",
	19100: "Hickory Hollow",
	19200: "S'more Street",
	19300: "Pancake Pass",
	20000: "The Hideout",
	20100: "Pipeline Pass",
	20200: "Red Tape Row",
	20300: "Under the Cabin",
	20400: "Chairman Plaza",
	10000: "Bossbot HQ Country Club",
	10100: "Bossbot HQ Lobby",
	10500: "The Front Two",
	10600: "The Middle Four",
	10700: "The Back Eight",
	10800: "Side Six",
	11000: "Sellbot HQ Courtyard",
	11100: "Sellbot HQ Lobby",
	11200: "Sellbot Factories",
	11500: "Oil Factory",
	11600: "Gear Factory",
	11700: "Wire Factory",
	11800: "Body Factory",
	12000: "Cashbot Train Yard",
	12100: "Cashbot HQ Lobby",
	13000: "Lawbot HQ Courtyard",
	13100: "Courthouse Lobby",
	13200: "DA's Office Lobby",
	13300: "Lawbot A Office",
	13400: "Lawbot B Office",
	13500: "Lawbot C Office",
	13600: "Lawbot D Office",
	14000: "Testing Grounds",
	14100: "Protobot HQ Lobby",
	14200: "Blueprint Hall",
	14300: "Prototype Works",
	14400: "Test Chamber",
	14600: "Concept Lab",
	14500: "The Testing Floor",
}

const _PLACE_BY_SCENE: Dictionary = {
	"res://scenes/cog_hq/sellbot_vp.tscn": "Senior V.P. Battle",
	"res://scenes/cog_hq/sellbot_front_factory.tscn": "Front Entrance",
	"res://scenes/cog_hq/sellbot_side_factory.tscn": "Side Entrance",
	"res://scenes/interiors/gag_shop.tscn": "Gag Shop",
	"res://scenes/interiors/pet_shop.tscn": "Pet Shop",
	"res://scenes/interiors/kart_shop.tscn": "Kart Shop",
	"res://scenes/racing/kart_race.tscn": "Goofy Speedway",
	"res://scenes/interiors/toon_hall.tscn": "Toon Hall",
	"res://scenes/interiors/library.tscn": "Toontown Library",
	"res://scenes/interiors/bank.tscn": "Toontown Bank",
	"res://scenes/interiors/toon_hq.tscn": "Toon HQ",
}

var _label: Label
var _tint := Color(1.0, 0.5, 0.4)


static func zone_of(scene_path: String) -> int:
	return _zone(scene_path)


static func caption(scene_path: String) -> Dictionary:
	if scene_path.ends_with("minigolf_round.tscn"):
		return {"text": "Chip 'n Dale's MiniGolf\nOn the Course", "color": Color(0.2, 0.55, 0.28)}
	if scene_path.ends_with("shop_interior.tscn"):
		var shop_title := String(_SHOP_DOOR.title)
		if shop_title.is_empty():
			shop_title = "Shop"
		var the_hood := _SHOP_DOOR.hood_id()
		var hood_name := String(_HOOD.get(the_hood, "Toontown Central"))
		return {"text": hood_name + "\n" + shop_title, "color": _tint_for(the_hood)}
	var zone := _zone(scene_path)
	if zone == 0:
		return {}
	var hood := _LINKS.hood_of(zone)
	if not _HOOD.has(hood):
		return {}
	var text := String(_HOOD[hood])
	var place := ""
	if _PLACE_BY_SCENE.has(scene_path):
		place = String(_PLACE_BY_SCENE[scene_path])
	elif _PLACE.has(zone):
		place = String(_PLACE[zone])
	if not place.is_empty():
		text += "\n" + place
	return {"text": text, "color": _tint_for(hood)}


static func _zone(scene_path: String) -> int:
	if scene_path.ends_with("lawbot_office.tscn"):
		return preload("res://scenes/cog_hq/office_run.gd").zone()
	if scene_path.ends_with("bossbot_course.tscn"):
		return preload("res://scenes/cog_hq/course_run.gd").zone()
	if scene_path.ends_with("sellbot_factory.tscn"):
		return preload("res://scenes/cog_hq/factory_elevator.gd").zone()
	if scene_path.ends_with("cashbot_mint.tscn"):
		return int((load("res://scenes/cog_hq/mint_elevator.gd") as GDScript).get("mint_id"))
	if _ZONE.has(scene_path):
		return int(_ZONE[scene_path])
	var linked := _LINKS.zone_for_scene(scene_path)
	if linked != 0:
		return linked
	return _PLACES.hood_for_scene(scene_path)


static func _tint_for(hood: int) -> Color:
	match hood:
		1000:
			return Color(0.8, 0.6, 0.5)
		3000:
			return Color(0.3, 0.6, 1.0)
		4000:
			return Color(1.0, 0.5, 0.5)
		5000:
			return Color(0.8, 0.6, 1.0)
		9000:
			return Color(1.0, 0.9, 0.5)
		19000:
			return Color(1.0, 0.68, 0.3)
		10000, 11000, 12000, 13000, 14000, 20000:
			return Color(0.5, 0.5, 0.5)
		_:
			return Color(1.0, 0.5, 0.4)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = -1


func open(text: String, tint: Color) -> void:
	_tint = tint
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.text = text
	add_child(_label)
	_layout()
	if not get_viewport().size_changed.is_connected(_layout):
		get_viewport().size_changed.connect(_layout)
	var tween := create_tween()
	tween.tween_interval(_HOLD)
	tween.tween_property(self, "modulate:a", 0.0, _FADE)
	tween.finished.connect(queue_free)


func _layout() -> void:
	if _label == null:
		return
	var view := get_viewport().get_visible_rect().size
	var unit := view.y * 0.5
	var px := maxi(int(round(_SCALE * unit)), 8)
	_GUI.style_title(_label, _tint, px)
	_label.add_theme_constant_override("line_spacing", int(round(float(px) * -0.12)))
	var box := Vector2(view.x, float(px) * 2.6)
	var center := Vector2(view.x * 0.5, view.y * 0.5 - (-0.5) * unit)
	var wide := ToonGui.sign_font().get_multiline_string_size(_label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, px).x
	var words := Rect2(center - Vector2(wide, box.y) * 0.5, Vector2(wide, box.y))
	_label.position = center - box * 0.5 + preload("res://scenes/shticker/ui_settings.gd").shift("zone_title", words, view)
	_label.size = box
