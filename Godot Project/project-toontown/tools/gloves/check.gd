extends SceneTree

## Checks the 70 pairs of custom gloves without playing. Run it with a copy of the save folder:
##   godot --headless --path . -s res://tools/gloves/check.gd -- list
## list      the list, the art, where each pair comes from, and that a Toon really can earn the goals
## closet    also buys, earns, wears and deletes. IT WRITES IN THE SAVE FOLDER, so only use it with a copy
## Finished art can replace the pictures at any time, and this says what is wrong with it.

const _FOLDER := "res://assets/toons/gloves/"
const _ART_LIST := "../../docs/glove-assets.md"
const _SHAPE := Vector2i(256, 512)
const _SPROCKETS: Array[int] = [4, 9, 14, 19, 24]
const _BADGES: Array[int] = [5, 10, 15, 20, 25]
const _EMBLEMS: Array[int] = [3, 8, 13, 18, 23]
const _A := 111111111
const _B := 222222222

var _bad := 0
var _went := 0
var _book: GDScript


func _initialize() -> void:
	# It starts the first Toon over, so it never runs on the saves somebody plays with.
	if OS.get_user_data_dir().replace("\\", "/").contains("/AppData/Roaming/"):
		print("STOPPED: this resets the first Toon. Set APPDATA to an empty folder and run it again.")
		quit(1)
		return
	# The game's own scripts need its autoloads, and those are there one frame later.
	await process_frame
	_book = load("res://scenes/toons/glove_book.gd")
	var args := OS.get_cmdline_user_args()
	var what := args[0] if not args.is_empty() else "list"
	_rows()
	_pictures()
	_art_list()
	_sold()
	_goals()
	_style()
	_network()
	await _shaders()
	_npcs()
	if what == "closet":
		_closet()
	print("%s: %d checked, %d problems" % [what, _went, _bad])
	quit(1 if _bad > 0 or _went < 500 else 0)


func _fail(words: String) -> void:
	_bad += 1
	print("PROBLEM ", words)


func _same(what: String, got: Variant, want: Variant) -> void:
	_went += 1
	if str(got) != str(want):
		_fail("%s: got %s, wanted %s" % [what, got, want])


func _ids(test: Callable) -> Array:
	return _book.all().filter(test).map(func(row: Dictionary) -> int: return int(row["id"]))


## 1, 2 and 5. The list itself.
func _rows() -> void:
	var rows: Array = _book.all()
	_same("pairs", rows.size(), 70)
	_same("weekly pairs", _ids(func(row: Dictionary) -> bool: return row["from"] == "weekly"), range(51, 71))
	_same("pairs in their own colors only", _ids(func(row: Dictionary) -> bool: return _book.is_fixed(int(row["id"]))), range(51, 71))
	for key: String in ["id", "design", "name"]:
		var seen := {}
		for row: Dictionary in rows:
			seen[str(row[key]).to_lower()] = true
		_same("no %s twice" % key, seen.size(), rows.size())
	_same("sprocket pairs", _ids(func(row: Dictionary) -> bool: return row["from"] == "sprockets"), _SPROCKETS)
	_same("badge pairs", _ids(func(row: Dictionary) -> bool: return row["from"] == "badges"), _BADGES)
	_same("goal pairs", _ids(func(row: Dictionary) -> bool: return row["from"] == "goal"), range(41, 51))
	_same("Cog pairs in the Catalog", _ids(func(row: Dictionary) -> bool: return row["from"] == "catalog" and row["set"] == "cog").size(), 15)
	_same("Toon pairs in the Catalog", _ids(func(row: Dictionary) -> bool: return row["from"] == "catalog" and row["set"] == "toon").size(), 15)
	_same("emblem pairs", _ids(func(row: Dictionary) -> bool: return bool(row.get("emblem", false))), _EMBLEMS)
	_same("pairs that glow", _ids(func(row: Dictionary) -> bool: return row["effect"] == "glow"), [24])
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		var called := String(row["name"])
		_same("%s is in its place" % called, int(row["id"]), index + 1)
		_same("%s has a plain folder name" % called, String(row["design"]).is_valid_identifier() and String(row["design"]) == String(row["design"]).to_lower(), true)
		_same("%s has a known effect" % called, _book.EFFECTS.has(row["effect"]), true)
		for part: String in ["main", "trim"]:
			_same("%s has a real %s color" % [called, part], int(row[part]) in range(ToonStyle.FUR.size()), true)
		_same("%s says where it comes from" % called, String(_book.how(int(row["id"]))).length() > 10 and not String(_book.how(int(row["id"]))).contains("%"), true)
		_same("%s belongs to one Toon" % called, _book.is_earned(int(row["id"])), not row["from"] in ["catalog", "weekly"])
		if row["from"] == "catalog":
			_same("%s costs" % called, int(row["price"]), 200 if row["set"] == "cog" else 100)
		elif row["from"] == "weekly":
			_same("%s costs" % called, int(row["price"]), 600)
	for wrong: int in [0, -1, 71, 999]:
		_same("pair %d" % wrong, [_book.by_id(wrong), _book.item(wrong), _book.is_earned(wrong), _book.how(wrong)], [{}, {}, false, ""])


## 3 and 4. Red is the main color, green the trim and blue the effect. The files themselves are
## read, since the imported ones have been squeezed.
func _pictures() -> void:
	var folders := Array(DirAccess.get_directories_at(_FOLDER))
	folders.sort()
	# The weekly pairs are one finished picture each, kept with the accessories.
	var painted: Array = _book.all().filter(func(row: Dictionary) -> bool: return not row.has("picture"))
	var designs: Array = painted.map(func(row: Dictionary) -> String: return row["design"])
	designs.sort()
	_same("a folder for each pair and no more", folders, designs)
	for row: Dictionary in _book.all():
		if row.has("picture"):
			_same("%s is imported" % row["name"], _book.files(String(row["design"])).size(), 1)
	for row: Dictionary in painted:
		var called := String(row["name"])
		var names := PackedStringArray(["mask.png", "paint.png"])
		if bool(row.get("emblem", false)):
			names.insert(0, "emblem.png")
		var there := Array(DirAccess.get_files_at(_FOLDER + String(row["design"]))).filter(func(file: String) -> bool: return file.ends_with(".png"))
		there.sort()
		_same("the pictures of %s" % called, there, names)
		_same("%s is imported" % called, _book.files(String(row["design"])).size(), names.size())
		for file: String in there:
			var picture := _picture("%s/%s" % [row["design"], file])
			_same("the size of %s of %s" % [file, called], picture.get_size() if picture != null else Vector2i.ZERO, _SHAPE)
		_mask(called, _picture("%s/mask.png" % row["design"]), String(row["effect"]))


func _picture(path: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(_FOLDER + path))


func _mask(called: String, mask: Image, effect: String) -> void:
	if mask == null:
		return
	var many := [0, 0, 0]
	var both := 0
	for y: int in range(0, mask.get_height(), 2):
		for x: int in range(0, mask.get_width(), 2):
			var spot := mask.get_pixel(x, y)
			many[0] += int(spot.r > 0.5)
			many[1] += int(spot.g > 0.5)
			many[2] += int(spot.b > 0.5)
			both += int(spot.r + spot.g > 1.1)
	_same("%s has a main and a trim color in its mask" % called, many[0] > 50 and many[1] > 50, true)
	_same("%s never has both colors on one spot" % called, both, 0)
	_same("the effect of %s is in its mask" % called, many[2] > 20, effect != "none")


## 5. The colors and effects the artist was told, if the list is on this computer.
func _art_list() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join(_ART_LIST).simplify_path()
	if not FileAccess.file_exists(path):
		print("The art list isn't here, so its colors were not compared.")
		return
	var colors := RegEx.create_from_string("\\((\\d+), (\\d+), (\\d+)\\)")
	var found := 0
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		var cells := line.split("|")
		if cells.size() < 9 or not cells[1].strip_edges().begins_with("H") or not cells[2].contains("**"):
			continue
		var row: Dictionary = _book.by_id(cells[1].strip_edges().trim_prefix("H").to_int())
		if row.is_empty():
			continue
		found += 1
		_same("the name of %s" % cells[1], row["name"], cells[2].strip_edges().trim_prefix("**").trim_suffix("**"))
		var told := colors.search_all(line)
		for index: int in 2:
			var paint: Color = ToonStyle.FUR[int(row["main" if index == 0 else "trim"])]
			var want := [told[index].get_string(1).to_int(), told[index].get_string(2).to_int(), told[index].get_string(3).to_int()]
			var near := absi(paint.r8 - int(want[0])) <= 1 and absi(paint.g8 - int(want[1])) <= 1 and absi(paint.b8 - int(want[2])) <= 1
			_same("color %d of %s is %s" % [index + 1, row["name"], want], near, true)
	_same("rows in the art list", found, 50)


## 6. What Clarabelle, the codes and the Badge Shop have.
func _sold() -> void:
	var always: Array = (load("res://scenes/catalog/catalog_book.gd") as GDScript).standing()
	var ids := always.filter(func(item: Dictionary) -> bool: return item["kind"] == "gloves").map(func(item: Dictionary) -> int: return item["id"])
	_same("Clarabelle always has", ids, _ids(func(row: Dictionary) -> bool: return row["from"] == "catalog"))
	var issue := CatalogCloset.issue()
	var pages: Array = (issue.get("weeks", []) as Array).duplicate()
	for month: Dictionary in issue.get("months", []):
		pages.append(month.get("items", []))
	var turns := {}
	for page: Array in pages:
		for item: Dictionary in page:
			if item["kind"] == "gloves":
				turns[int(item["id"])] = true
				_same("only weekly pairs take turns", _book.by_id(int(item["id"])).get("from"), "weekly")
				_same("the price of pair %d" % item["id"], int(item["price"]), int(_book.by_id(int(item["id"]))["price"]))
	_same("every weekly pair gets a turn", turns.size(), 20)
	var goods: Array = (load("res://scenes/shticker/dev_catalog.gd") as GDScript).everything()
	var coded := goods.filter(func(row: Dictionary) -> bool: return row["item"]["kind"] == "gloves").map(func(row: Dictionary) -> int: return int(row["item"]["id"]))
	_same("no earned pair in codes or the developer's shop", coded.any(_book.is_earned), false)
	_same("every other pair is there", coded.size(), 50)
	var shelf: Array = (load("res://scenes/catalog/board_items.gd") as GDScript).shelf("mega", false)
	_same("the Badge Shop has", shelf.filter(func(item: Dictionary) -> bool: return item["kind"] == "gloves").map(func(item: Dictionary) -> int: return item["id"]), _BADGES)


## Each goal is an achievement, and one a Toon can get without a magic word.
func _goals() -> void:
	var list: GDScript = load("res://scenes/achievements/achievements.gd")
	var prizes: GDScript = load("res://scenes/achievements/glove_prizes.gd")
	var levels: GDScript = load("res://scenes/activities/activity_levels.gd")
	var garden: GDScript = load("res://scenes/estate/garden.gd")
	var tank: GDScript = load("res://scenes/fishing/fish_tank.gd")
	var places: GDScript = load("res://scenes/shticker/map_places.gd")
	# The most a Toon who only plays can have of what each goal counts.
	var most := {
		"gag_all": 2 + _tracks_to_train(), "fish_all": tank.TOTAL, "golf_20": levels.level_at(levels.need(levels.TOP)),
		"race_20": levels.level_at(levels.need(levels.TOP)), "garden_all": garden.variety_total(),
		"visit_all": places.AREAS.size() - 5, "laff_max": ToonLoadout.MAX_LAFF, "gallery_all": 5,
		"tasks_all": list.DAILIES + list.WEEKLIES, "ending": 1,
	}
	var seen := {}
	for row: Dictionary in list.rows():
		_same("achievement %s is only there once" % row["id"], seen.has(row["id"]), false)
		seen[row["id"]] = true
		_same("a picture for %s" % row["id"], not String(row["art"]).begins_with("res://") or ResourceLoader.exists(row["art"]), true)
	var known: Dictionary = list.facts(ToonTasks.new(), ToonLoadout.new())
	for id: int in range(41, 51):
		var pair: Dictionary = _book.by_id(id)
		var goal := String(pair["earn"])
		var row: Dictionary = list.by_id(goal)
		_same("%s has an achievement" % pair["name"], row.is_empty(), false)
		_same("somebody worked out how far %s can go" % goal, most.has(goal), true)
		if row.is_empty() or not most.has(goal):
			continue
		_same("%s can be reached: %d of %d" % [goal, most[goal], row["goal"]], int(most[goal]) >= int(row["goal"]) and int(row["goal"]) > 0, true)
		_same("%s is counted" % goal, known.has(row["fact"]), true)
		var said: String = prizes.progress(id)
		_same("words for %s: %s" % [goal, said], said.contains("%") or (said == "") != (int(row["goal"]) == 1), false)
	_same("a new Toon has none of them", range(41, 51).any(func(id: int) -> bool: return list.have(list.by_id(_book.by_id(id)["earn"]), known) >= int(list.by_id(_book.by_id(id)["earn"])["goal"])), false)
	_same("no goal for the others", [prizes.progress(0), prizes.progress(1), prizes.progress(5), prizes.progress(99)], ["", "", "", ""])
	_same("the most tracks a Toon can have", ToonTasks.ALL_TRACKS, 2 + _tracks_to_train())


## How many times the taskline lets a Toon choose a new gag track.
func _tracks_to_train() -> int:
	var many := 0
	for file: String in DirAccess.get_files_at("res://scenes/quests/taskline"):
		if file.ends_with(".json"):
			many += FileAccess.get_file_as_string("res://scenes/quests/taskline/" + file).count("\"pay\": 400")
	return many


## 7. Through a save file and back, and junk from a file or another player.
func _style() -> void:
	for row: Dictionary in _book.all():
		var style := ToonStyle.new()
		style.put_on_gloves({"id": int(row["id"]), "main": 3, "main_hex": "", "trim": 26, "trim_hex": "ff8800"})
		var again := ToonStyle.from_dict(JSON.parse_string(JSON.stringify(style.to_dict())))
		var want := {"id": int(row["id"]), "main": 3, "main_hex": "", "trim": 26, "trim_hex": "ff8800"}
		if _book.is_fixed(int(row["id"])):
			want.merge({"main": 0, "trim": 0, "trim_hex": ""}, true)
		_same("%s after a save" % row["name"], again.gloves(), want)
	var plain := ToonStyle.fresh_gloves(0)
	var old := ToonStyle.new().to_dict()
	for key: String in ["glove", "glove_hex", "glove_trim", "glove_trim_hex"]:
		_same("plain gloves add no %s" % key, old.has(key), false)
	old.erase("glove_color")
	_same("a Toon from before gloves", ToonStyle.from_dict(old).gloves(), plain)
	for junk: Variant in ["../x", "zzz", "", "Cowpoke", -5, 999, null, [1], {}]:
		_same("gloves called %s" % [junk], ToonStyle.from_dict({"glove": junk}).gloves()["id"], 0)
	for junk: Variant in [-5, 999, "x", null, [], {}]:
		var style := ToonStyle.from_dict({"glove": "cowpoke", "glove_color": junk, "glove_trim": junk, "glove_hex": junk, "glove_trim_hex": junk})
		_same("colors of %s" % [junk], int(style.gloves()["main"]) in range(27) and int(style.gloves()["trim"]) in range(27) and style.gloves()["main_hex"] == "", true)


## 8. Other players see each change, and the street keeps all of it.
func _network() -> void:
	var others: Node = (load("res://scenes/toons/remote_toons.gd") as GDScript).new()
	var platoon: GDScript = load("res://scenes/streets/toon_platoon.gd")
	var look := ToonStyle.new().to_dict()
	var before := str(others._style_key(look)) + str(others._glove_key(look))
	for change: Dictionary in [{"glove": "cowpoke"}, {"glove_color": 4}, {"glove_hex": "ff8800"}, {"glove_trim": 4}, {"glove_trim_hex": "ff8800"}]:
		var other := look.duplicate()
		other.merge(change, true)
		_same("others see %s" % change, str(others._style_key(other)) + str(others._glove_key(other)) == before, false)
		_same("without building the Toon again", others._style_key(other), others._style_key(look))
		look.merge(change, true)
	_same("the street keeps every part", ToonStyle.from_dict(platoon._plain(look)).gloves(), ToonStyle.from_dict(look).gloves())
	others.free()


## 10. Every way a Toon's body changes its shader keeps the gloves, and Classic clears them.
func _shaders() -> void:
	var cheesy: GDScript = load("res://scenes/toons/cheesy.gd")
	var style := ToonStyle.random_named("m")
	style.put_on_gloves(ToonStyle.fresh_gloves(3))
	var actor := ToonActor.new()
	root.add_child(actor)
	actor.show_style(style)
	await process_frame
	for how: String in ["plain", "virtual", "plain", "ghost", "plain"]:
		actor.set_effect(cheesy.VIRTUAL if how == "virtual" else 0)
		actor.set_ghost_mode(how == "ghost", true)
		await process_frame
		_hands(actor, how, style, true)
	style.put_on_gloves(ToonStyle.fresh_gloves(0))
	actor.change_gloves(style)
	_hands(actor, "Classic", style, false)
	actor.queue_free()


func _hands(actor: ToonActor, how: String, style: ToonStyle, custom: bool) -> void:
	var many := 0
	for mesh: MeshInstance3D in actor.painted_meshes():
		var paint := mesh.material_override as ShaderMaterial
		if paint == null or not String(mesh.name).to_lower().contains("hands"):
			continue
		many += 1
		_same("%s: custom gloves" % how, float(paint.get_shader_parameter("glove")) > 0.5, custom)
		_same("%s: mask and emblem" % how, [paint.get_shader_parameter("glove_mask") != null, paint.get_shader_parameter("glove_emblem") != null], [custom, custom])
		_same("%s: main color" % how, paint.get_shader_parameter("albedo_color"), style.painted_color("glove"))
		_same("%s: trim color" % how, paint.get_shader_parameter("glove_trim"), style.painted_color("glove_trim") if custom else Color.WHITE)
	_same("%s: hands" % how, many > 0, true)


## 11. tools/npc_looks/check.gd has the rest of it.
func _npcs() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/toons/npc_looks.json"))
	var people: Dictionary = (parsed as Dictionary).get("npcs", {}) if parsed is Dictionary else {}
	_same("NPCs with a look of their own", people.size() > 900, true)
	for key: String in people:
		var worn: Array = (people[key] as Dictionary).get("glove", [])
		var design := String(worn[0]) if not worn.is_empty() else ""
		if design != "" and design != "classic":
			_same("the gloves of %s" % key, String((_book.by_design(design) as Dictionary).get("from", "")) in ["catalog", "weekly"], true)


## 9. Two Toons on one account.
func _closet() -> void:
	_start()
	var bought: Dictionary = _book.item(1)
	var other := {"kind": "gloves", "id": 6}
	CatalogCloset.order(bought)
	CatalogCloset.order(other)
	_same("a pair on its way can't be bought again", CatalogCloset.owns(bought), true)
	for row: Dictionary in CatalogCloset._mail[str(_A)]:
		row["due"] = 0
	CatalogCloset.take_mail(ToonRoster.selected_style())
	_same("they came", [CatalogCloset.owns(bought), CatalogCloset.may_wear(other)], [true, true])
	_same("the last pair is on", CatalogCloset.gloves()["id"] in [1, 6], true)
	CatalogCloset.earn(_book.item(41))
	_same("earned once", CatalogCloset.earn(_book.item(41)), false)
	CatalogCloset.order(_book.item(2))
	var colors := {"id": 1, "main": 7, "main_hex": "", "trim": 3, "trim_hex": "ff8800"}
	var outfits := CatalogCloset.outfits()
	outfits.append({"name": "New", "shirt": {}, "bottom": {}, "worn": {}, "gloves": colors})
	CatalogCloset.keep_outfits(outfits)
	CatalogCloset._loaded = false
	_same("an outfit keeps its gloves", CatalogCloset.outfits()[-1]["gloves"], colors)
	CatalogCloset.reset_slot(0)
	ToonRoster.select_slot(1)
	_same("a deleted Toon's bought gloves stay, even from the mail", [CatalogCloset.may_wear(bought), CatalogCloset.may_wear(_book.item(2))], [true, true])
	_same("the earned pair doesn't", [CatalogCloset.may_wear(_book.item(41)), CatalogCloset.wear_gloves(ToonStyle.fresh_gloves(41))], [false, false])
	_same("the other Toon wears a bought pair", CatalogCloset.wear_gloves(colors), true)
	CatalogCloset.own_everything()
	_same("everything is the 50 that are sold", [CatalogCloset.glove_ids().size(), CatalogCloset.glove_ids().any(_book.is_earned)], [50, false])


func _start() -> void:
	var slots: Array = []
	slots.resize(ToonRoster.SLOT_COUNT)
	for index: int in 2:
		var style := ToonStyle.random_named("m")
		style.av_id = [_A, _B][index]
		slots[index] = style.to_dict()
	CatalogCloset._SAFE.write("user://toons.json", JSON.stringify({"selected": 0, "slots": slots}))
	CatalogCloset._SAFE.write("user://catalog.json", "{}")
	CatalogCloset._SAFE.write("user://mailbox.json", "{}")
	ToonRoster._loaded = false
	CatalogCloset._loaded = false
	CatalogCloset._mail_loaded = false
	CatalogCloset._book = {}
	CatalogCloset._mail = {}
