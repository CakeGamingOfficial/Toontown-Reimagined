extends SceneTree

## Checks the five Sprocket Shops without playing. IT WRITES IN THE SAVE FOLDER, so only run it
## with a copy:
##   godot --headless --path . -s res://tools/sprockets/check.gd

const _A := 111111111
const _B := 222222222
const _TOTAL := 235
## Width, height and depth in a house, as planned.
const _SIZES := {
	20001: Vector3(1.9, 5.9, 1.9), 20002: Vector3(2.8, 5.1, 3.4), 20003: Vector3(5.3, 6.2, 3.5), 20004: Vector3(3.9, 5.3, 0.0),
	20011: Vector3(3.2, 2.8, 4.0), 20012: Vector3(4.0, 4.0, 0.6), 20013: Vector3(6.5, 5.0, 3.5), 20014: Vector3(3.9, 5.3, 0.0),
	20021: Vector3(7.7, 3.3, 7.7), 20022: Vector3(5.0, 4.9, 1.6), 20023: Vector3(7.0, 5.7, 3.2), 20024: Vector3(3.9, 5.3, 0.0),
	20031: Vector3(4.2, 4.2, 1.7), 20032: Vector3(3.9, 4.0, 3.9), 20033: Vector3(3.2, 6.2, 2.7), 20034: Vector3(3.9, 5.3, 0.0),
	20041: Vector3(3.1, 3.2, 3.1), 20042: Vector3(4.3, 7.7, 4.2), 20043: Vector3(2.6, 6.2, 2.7), 20044: Vector3(3.9, 5.3, 0.0),
}

var _bad := 0
var _went := 0
var _items: GDScript
var _shop: GDScript
var _rewards: GDScript
var _house: GDScript
var _model: GDScript
var _layout: GDScript


func _initialize() -> void:
	# It starts the first Toon over, so it never runs on the saves somebody plays with.
	if OS.get_user_data_dir().replace("\\", "/").contains("/AppData/Roaming/"):
		print("STOPPED: this resets the first Toon. Set APPDATA to an empty folder and run it again.")
		quit(1)
		return
	# The game's own scripts need its autoloads, and those are there one frame later.
	await process_frame
	_items = load("res://scenes/catalog/sprocket_items.gd")
	_shop = load("res://scenes/resistance/sprocket_shop.gd")
	_rewards = load("res://scenes/cog_hq/boss_rewards.gd")
	_house = load("res://scenes/interiors/house_furniture.gd")
	_model = load("res://scenes/catalog/item_model.gd")
	_layout = load("res://scenes/interiors/house_layout.gd")
	_stock()
	_pieces()
	_buying()
	_edges()
	_crashes()
	_two_toons()
	_effects()
	_furniture()
	_wearing()
	_kept_out()
	print("O sprockets: %d checked, %d problems" % [_went, _bad])
	quit(1 if _bad > 0 or _went < 700 else 0)


func _fail(words: String) -> void:
	_bad += 1
	print("O PROBLEM ", words)


func _same(what: String, got: Variant, want: Variant) -> void:
	_went += 1
	if str(got) != str(want):
		_fail("%s: got %s, wanted %s" % [what, got, want])


func _everything() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for dept: String in _items.shops():
		found.append_array(_items.shop(dept, false))
	return found


## The list, its files and its numbers.
func _stock() -> void:
	_same("five shops", _items.shops().size(), 5)
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/estate/furniture/house_catalog.json"))
	var board: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/catalog/board_items.json"))
	var issue: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/catalog/issue.json"))
	var taken := {}
	for row: Dictionary in (issue["clothes"] as Array) + (board["clothes"] as Array):
		taken[int(row["id"])] = true
	for dept: String in _items.shops():
		_same(dept + " has a Ranger with a look", _shop._look_of(_items.ranger(dept)).is_empty(), false)
		for skirts: bool in [false, true]:
			var rows: Array = _items.shop(dept, skirts)
			_same(dept + " sells eight things", rows.size(), 8)
			_same(dept + " costs the same as the others", rows.reduce(func(sum: int, row: Dictionary) -> int: return sum + int(row["sprockets"]), 0), _TOTAL)
			for item: Dictionary in rows:
				_same("%s has a name" % item, String(item["name"]) != "", true)
				if String(item["kind"]) == "effect":
					continue
				var wants := 1 if String(item["kind"]) != "clothing" else (3 if String(item["piece"]) == "shirt" else 2)
				_same("%s has its files" % item["name"], _model.files(item).size() >= wants, true)
				if String(item["kind"]) == "clothing":
					_same("%s has a number of its own" % item["name"], taken.has(int(item["id"])), false)
					_same("%s fits the Toon" % item["name"], String(item["piece"]) == "shirt" or bool(item["skirt"]) == skirts, true)
		for path: String in _shop.files(dept):
			_same(path + " is there", ResourceLoader.exists(path), true)
	for id: String in _items.furniture():
		_same("furniture %s is new" % id, (catalog["furniture"] as Dictionary).has(id), false)


## Every piece stands on the floor in the middle of its holder, and is as big as planned.
func _pieces() -> void:
	for id: String in _items.furniture():
		var name := String(_items.furniture()[id]["name"])
		var piece: Node3D = _house.make(id)
		_same(name + " can be made", piece != null, true)
		if piece == null:
			continue
		piece.set_meta("token", "furniture:%s:0" % id)
		root.add_child(piece)
		var box := _box(piece)
		var want: Vector3 = _SIZES[int(id)]
		var flat: bool = _house.is_painting(id)
		if flat:
			_same(name + " hangs by its middle", absf(box.get_center().y) < 0.2, true)
			_same(name + " is thin", box.size.z < 0.6, true)
		else:
			_same("%s stands on the floor, not at %.3f" % [name, box.position.y], absf(box.position.y) < 0.03, true)
			_same(name + " is this deep: %.2f" % box.size.z, absf(box.size.z - want.z) < 0.4, true)
		_same("%s is in the middle, not at %s" % [name, box.get_center()], Vector2(box.get_center().x, box.get_center().z).length() < 0.25, true)
		_same("%s is this big: %s" % [name, box.size], absf(box.size.x - want.x) < 0.4 and absf(box.size.y - want.y) < 0.4, true)
		_house.make_solid(piece)
		_same(name + " is solid", piece.has_node("Solid"), not flat)
		piece.free()


func _box(piece: Node3D) -> AABB:
	var box := AABB()
	var found := false
	for node: Node in piece.find_children("*", "MeshInstance3D", true, false):
		var part := (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
		box = box.merge(part) if found else part
		found = true
	return box


## Two new Toons with nothing.
func _start() -> void:
	var slots: Array = []
	slots.resize(ToonRoster.SLOT_COUNT)
	for index: int in 2:
		var style := ToonStyle.random_named("m")
		style.av_id = [_A, _B][index]
		slots[index] = style.to_dict()
	_layout._SAFE.finish()
	_layout._SAFE.write("user://toons.json", JSON.stringify({"selected": 0, "slots": slots}))
	for file: String in ["catalog", "mailbox", "boss_rewards", "toon_tasks", "toon_tasks_by_id", "house_layout"]:
		for ending: String in ["", ".new", ".bak"]:
			DirAccess.remove_absolute("user://%s.json%s" % [file, ending])
	ToonRoster._loaded = false
	_relog()
	ToonTasks.live().effect = {}


## Reads everything from the disk again, as a new game would.
func _relog() -> void:
	CatalogCloset._loaded = false
	CatalogCloset._mail_loaded = false
	CatalogCloset._book = {}
	CatalogCloset._mail = {}
	_rewards._kept = {}
	ToonTasks._live = ToonTasks.for_selected()


## Every item: too poor, bought, bought again, and still there afterwards.
func _buying() -> void:
	_start()
	for item in _everything():
		var name := String(item["name"])
		var price := int(item["sprockets"])
		var effect := String(item["kind"]) == "effect"
		_rewards.set_sprockets(price - 1)
		_same(name + " with one too few", [_shop.purchase(item), _rewards.sprockets()], [false, price - 1])
		_same(name + " is not theirs yet", _has(item), false)
		_rewards.set_sprockets(price * 2 + 7)
		_same(name + " is bought", [_shop.purchase(item), _rewards.sprockets()], [true, price + 7])
		_same(name + " is theirs", _has(item), true)
		if effect:
			continue
		_same(name + " can't be bought twice", [_shop.purchase(item), _rewards.sprockets()], [false, price + 7])
		_relog()
		_same(name + " is still theirs later", [_has(item), _rewards.sprockets()], [true, price + 7])
		_same(name + " belongs to one Toon", String(item["kind"]) == "furniture" or CatalogCloset.toon_bound(item), true)


func _has(item: Dictionary) -> bool:
	if String(item["kind"]) == "effect":
		return ToonTasks.live().effect_now() == int(item["id"])
	return CatalogCloset.owns(item)


## Things that must not take or give anything.
func _edges() -> void:
	_start()
	_rewards.set_sprockets(500)
	var piece: Dictionary = _items.shop("sellbot", false)[0]
	for wrong: Dictionary in [
		piece.merged({"sprockets": 0}, true), piece.merged({"sprockets": -5}, true),
		{"kind": "gloves", "id": 9999, "sprockets": 20}, {"kind": "effect", "id": 99, "minutes": 60, "sprockets": 10},
		{"kind": "clothing", "id": -1, "piece": "shirt", "sprockets": 20},
	]:
		_same("nothing happens with %s" % wrong, [_shop.purchase(wrong), _rewards.sprockets(), _rewards.sprocket_slip()], [false, 500, {}])
	_same("and nothing was given", CatalogCloset.catalog_tokens().size(), 0)
	_same("other things are no furniture", CatalogCloset.earn_furniture({"kind": "clothing", "id": 32001}), false)
	# A very full attic.
	for number: int in 600:
		CatalogCloset._row().get_or_add("catalog", []).append("furniture:%d:0" % (90000 + number))
	_same("a full attic takes one more", [_shop.purchase(piece), CatalogCloset.owns(piece), _rewards.sprockets()], [true, true, 475])
	ToonRoster.select_slot(4)
	_same("nobody is picked", [ToonRoster.avatar_id() > 0, _shop.purchase(_items.shop("sellbot", false)[1])], [false, false])
	ToonRoster.select_slot(0)


## The game stops right after the Sprockets are gone, or right after the item came.
func _crashes() -> void:
	for item in _everything():
		var name := String(item["name"])
		var price := int(item["sprockets"])
		for given: bool in [false, true]:
			_start()
			_rewards.set_sprockets(100)
			var worn := ToonTasks.live().effect
			_rewards.take_sprockets(price, {"kind": item["kind"], "id": item["id"], "cost": price, "was": int(worn.get("id", 0)), "until": int(worn.get("until", 0))})
			if given:
				_shop._give(item)
			_relog()
			_shop.settle()
			_same("%s after a crash, %s" % [name, "given" if given else "not given"], [_rewards.sprockets(), _has(item)], [100 - price if given else 100, given])
			_shop.settle()
			_same(name + " is only settled once", _rewards.sprockets(), 100 - price if given else 100)


func _two_toons() -> void:
	_start()
	var all := _everything().filter(func(item: Dictionary) -> bool: return String(item["kind"]) != "effect")
	_rewards.set_sprockets(5000)
	for item: Dictionary in all:
		_shop.purchase(item)
	ToonRoster.select_slot(1)
	_rewards.set_sprockets(5000)
	for item: Dictionary in all:
		_same("the other Toon has no " + String(item["name"]), CatalogCloset.owns(item), false)
		_same("the other Toon can buy " + String(item["name"]), _shop.purchase(item), true)
	ToonRoster.select_slot(0)
	_rewards.reset_slot(0)
	CatalogCloset.reset_slot(0)
	_same("a deleted Toon has nothing", [_rewards.sprockets(), all.any(CatalogCloset.owns)], [0, false])
	ToonRoster.select_slot(1)
	_same("the other Toon keeps it all", all.all(CatalogCloset.owns), true)


func _effects() -> void:
	_start()
	_rewards.set_sprockets(100000)
	var tasks := ToonTasks.live()
	var first: Dictionary = _items.shop("sellbot", false)[7]
	var second: Dictionary = _items.shop("bossbot", false)[7]
	_shop.purchase(first)
	_shop.purchase(first)
	_same("twice is two hours", absi(tasks.effect_left() - 7200) < 5, true)
	_same("the question says what is lost", _shop._question(second).contains("It takes the place of Big Head."), true)
	_same("and not when it is the same one", _shop._question(first).contains("takes the place"), false)
	_shop.purchase(second)
	_same("another one takes its place", [tasks.effect_now(), absi(tasks.effect_left() - 3600) < 5], [5, true])
	tasks.give_effect(5, 43200)
	var held: int = _rewards.sprockets()
	_same("no more than 30 days", [_shop.can_have(second), _shop.purchase(second), _rewards.sprockets()], [false, false, held])


## Out of the attic, away again, in the trash, gone, and bought again.
func _furniture() -> void:
	_start()
	_rewards.set_sprockets(5000)
	for id: String in _items.furniture():
		var name := String(_items.furniture()[id]["name"])
		var item := {"kind": "furniture", "id": int(id), "sprockets": 25}
		var token := "furniture:%s:0" % id
		_shop.purchase(item)
		_same(name + " is in the attic", _layout.in_attic(CatalogCloset.catalog_tokens()).has(token), true)
		_layout.remember(token, Vector3(1.0, 0.0, 2.0), 90.0)
		_same(name + " is in the room", [_layout.in_attic(CatalogCloset.catalog_tokens()).has(token), _layout.spot(token).is_empty()], [false, false])
		_same(name + " has its name", _house.shop_name(id), name)
		_layout.trash(token)
		_same(name + " in the trash is still theirs", _shop.purchase(item), false)
		CatalogCloset.drop_catalog(token)
		_same(name + " can be bought again", [_shop.purchase(item), CatalogCloset.owns(item)], [true, true])


func _wearing() -> void:
	_start()
	_rewards.set_sprockets(5000)
	var style := ToonRoster.selected_style()
	for skirts: bool in [false, true]:
		for dept: String in _items.shops():
			for item: Dictionary in _items.shop(dept, skirts):
				if not String(item["kind"]) in ["clothing", "gloves"]:
					continue
				_shop.purchase(item)
				CatalogCloset.put_on(item)
				_relog()
				CatalogCloset.dress(style)
				var name := String(item["name"])
				if String(item["kind"]) == "gloves":
					_same(name + " is on", CatalogCloset.gloves()["id"], item["id"])
				elif String(item["piece"]) == "shirt":
					_same(name + " is on", [style.top_map, style.sleeve_map], [item["map"], item["sleeve"]])
				else:
					_same(name + " is on", [style.bottom_map, style.wears_skirt()], [item["map"], skirts])
				if String(item["kind"]) == "clothing":
					_same(name + " has no price on it", CatalogCloset.piece_on(String(item["piece"])).has("sprockets"), false)
	_same("nothing of it is a starter", (CatalogCloset.starters("shirt") + CatalogCloset.starters("bottom")).any(func(row: Dictionary) -> bool: return String(row["map"]).contains("sprocket_")), false)


## What no Toon may get any other way.
func _kept_out() -> void:
	_start()
	CatalogCloset.own_everything()
	for item in _everything():
		if String(item["kind"]) != "effect":
			_same("nobody has %s for free" % item["name"], CatalogCloset.owns(item), false)
	var listed := {}
	for row: Dictionary in (load("res://scenes/shticker/dev_catalog.gd") as GDScript)._gather():
		listed["%s/%d" % [row["item"]["kind"], int(row["item"]["id"])]] = true
	for item in _everything():
		_same("%s is not on the Developer page" % item["name"], listed.has("%s/%d" % [item["kind"], int(item["id"])]) and String(item["kind"]) != "gloves", false)
