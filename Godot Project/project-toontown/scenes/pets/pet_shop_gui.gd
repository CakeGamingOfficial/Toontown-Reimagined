extends Control

## PetshopGUI. The clerk sells fish, adopts out today's four doodles and takes a doodle
## back. One bright card with a live
## doodle on the left and the page that is open on the right.

signal finished(reason: String)

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _PORTRAIT := preload("res://scenes/pets/doodle_portrait.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _FISH := preload("res://scenes/fishing/fish_tank.gd")
const _SELL := preload("res://scenes/fishing/fish_sell_gui.gd")
const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _DOODLE := preload("res://scenes/pets/doodle.gd")
const _TRAITS := preload("res://scenes/pets/doodle_traits.gd")
const _WIDE := 740.0
const _TALL := 440.0
const _TITLES := {"menu": "Pet Shop", "choose": "Today's Doodles", "name": "Pick a Name", "confirm": "Adopt a Doodle", "return": "Return your Doodle"}
const _TINTS := {"menu": _LOOK.GREEN, "choose": _LOOK.BLUE, "name": _LOOK.PURPLE, "confirm": _LOOK.ORANGE, "return": _LOOK.RED}
## The right side of the card.
const _LEFT := 262.0
const _ROOM := 456.0

var zone := 2000
## Who is shopping, and what selling their fish brought.
var toon_name := "Toon"
var sale: Dictionary = {}

var _catalog: Dictionary = {}
var _names: Array = []
var _page := ""
var _pets: Array = []
var _index := 0
var _letter := ""
var _picked: Dictionary = {}
var _time := 180.0
var _second := 180
var _card := Control.new()
var _portrait: _PORTRAIT
var _list := ItemList.new()
var _seats: Array[Dictionary] = []
var _offers: Array[Control] = []
var _k := 1.0
var _laid := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = _LOOK.ABOVE
	_catalog = _DOODLE.catalog()
	_names = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pets/names.json"))
	_card.name = "Card"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_paint)
	add_child(_card)
	_portrait = _PORTRAIT.new()
	_card.add_child(_portrait)
	_style_list(_list)
	_list.name = "Names"
	_list.item_selected.connect(_pick_name)
	_card.add_child(_list)
	_roll_pets()
	_show_page("menu")


func _process(delta: float) -> void:
	# Time stands still while fish are sold.
	if get_node_or_null("FishSell") != null:
		return
	_time -= delta
	if maxi(ceili(_time), 0) != _second:
		_second = maxi(ceili(_time), 0)
		_card.queue_redraw()
	if get_viewport_rect().size != _laid:
		_layout()
	if _time <= 0.0 and _page != "":
		_close("timeout")


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _card.visible:
		get_viewport().set_input_as_handled()
		_back()


## Today's four doodles. The date picks them, so every visit today shows the same
## ones. The doodle you already took home is not offered twice.
func _roll_pets() -> void:
	_pets.clear()
	var mine := str(_plain((_KENNEL.current().get("dna", []) as Array).slice(0, 9)))
	for index in 4:
		var offer := {}
		for attempt in 5:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("%s:%d:%d:%d" % [Time.get_date_string_from_system(), zone, index, attempt])
			offer = _roll_pet(rng, index)
			if str(_plain(offer["dna"])) != mine:
				break
		_pets.append(offer)


func _plain(dna: Array) -> Array:
	var numbers: Array = []
	for item in dna:
		numbers.append(int(item))
	return numbers


func _roll_pet(rng: RandomNumberGenerator, index: int) -> Dictionary:
	var key := str(zone)
	var weights: Dictionary = _catalog["body_weights"].get(key, _catalog["body_weights"]["2000"])
	var costs: Array = _catalog["zone_cost"].get(key, _catalog["zone_cost"]["2000"])
	var body_name := _weighted(rng, weights)
	var body := (_catalog["bodies"] as Array).find(body_name)
	var specific: Array = _catalog["specific_bodies"]
	var palette: Array = _catalog["specific_colors"] if specific.has(body_name) else _catalog["generic_colors"]
	var color := int(palette[rng.randi_range(0, palette.size() - 1)])
	var rolled: Dictionary = _TRAITS.roll(rng, zone)
	var dna := [
		rng.randi_range(-1, (_catalog["heads"] as Array).size() - 1),
		rng.randi_range(-1, (_catalog["ears"] as Array).size() - 1),
		rng.randi_range(-1, (_catalog["noses"] as Array).size() - 1),
		rng.randi_range(-1, (_catalog["tails"] as Array).size() - 1),
		body,
		color,
		rng.randi_range(0, (_catalog["scales"] as Array).size() - 1),
		rng.randi_range(0, (_catalog["eye_colors"] as Array).size() - 1),
		index % 2,
	]
	var adjusted := maxf(float(rolled["overall"]) - 0.3, 0.0)
	var rarity := float((_catalog["body_rarity"] as Array)[body]) * (1.0 - adjusted)
	rarity = pow(0.001, rarity) - 0.001
	var cost := int(rarity * (int(costs[1]) - int(costs[0])) + int(costs[0]))
	# The strongest traits come first. Four of them fit the window.
	var lines := PackedStringArray()
	for line in rolled["lines"]:
		if lines.size() < 4:
			lines.append(String(line))
	var blurb := "Standard" if lines.is_empty() else ", ".join(lines)
	return {"dna": dna, "cost": maxi(cost, 1), "gender": index % 2, "traits": rolled["rows"], "blurb": blurb}


func _show_page(page: String) -> void:
	_page = page
	if page in ["menu", "choose", "name"]:
		_picked = {}
	for seat: Dictionary in _seats:
		(seat["what"] as Control).queue_free()
	_seats.clear()
	_offers.clear()
	_list.visible = page == "name"
	var record := _KENNEL.current()
	_portrait.visible = true
	match page:
		"menu":
			var fish := _FISH.value()
			var sell := _add("Sell Fish", "", _LOOK.ORANGE, Rect2(_LEFT + 20.0, 84.0, 416.0, 70.0), _sell_fish, fish <= 0)
			_add("Adopt a Doodle", "", _LOOK.BLUE, Rect2(_LEFT + 20.0, 174.0, 416.0, 70.0), _show_page.bind("choose"))
			_add("Return your Doodle", "", _LOOK.RED, Rect2(_LEFT + 20.0, 264.0, 416.0, 70.0), _show_page.bind("return"), record.is_empty())
			sell.tooltip_text = "No fish in your bucket." if fish <= 0 else "Worth %d jellybeans." % fish
			_portrait.show_pet(_mine() if not record.is_empty() else _pets[_index]["dna"])
		"choose":
			for at: int in _pets.size():
				_add_offer(at)
			_add("Back", "", _LOOK.GREY, Rect2(_LEFT, 376.0, 120.0, 44.0), _back)
			_add("Adopt", "", _LOOK.GREEN, Rect2(_LEFT + 132.0, 376.0, _ROOM - 132.0, 44.0), _to_names).name = "Adopt"
			_show_offer()
		"name":
			_fill_letters()
			_add("Back", "", _LOOK.GREY, Rect2(_LEFT, 376.0, 120.0, 44.0), _back)
			_add("Random", "", _LOOK.BLUE, Rect2(_LEFT + 132.0, 376.0, 140.0, 44.0), _random_name)
			_add("Next", "", _LOOK.GREEN, Rect2(_LEFT + 284.0, 376.0, _ROOM - 284.0, 44.0), _to_confirm, true).name = "Submit"
			_portrait.show_pet(_pets[_index]["dna"])
		"confirm":
			_add("Back", "", _LOOK.GREY, Rect2(_LEFT, 376.0, 120.0, 44.0), _back)
			_add("Adopt %s" % String(_picked.get("name", "Doodle")), "yes", _LOOK.GREEN, Rect2(_LEFT + 132.0, 376.0, _ROOM - 132.0, 44.0), _adopt)
		"return":
			_add("Keep %s" % String(record.get("name", "my Doodle")), "heart", _LOOK.GREEN, Rect2(_LEFT, 376.0, 222.0, 44.0), _back)
			_add("Return", "", _LOOK.RED, Rect2(_LEFT + 234.0, 376.0, 222.0, 44.0), _return_pet)
			_portrait.show_pet(_mine())
	_add("", "no", _LOOK.RED, Rect2(_WIDE - 28.0, -14.0, 34.0, 34.0), _close.bind("canceled")).name = "Close"
	_layout()


func _add(said: String, picture: String, tint: Color, area: Rect2, action: Callable, off := false) -> Button:
	var made := _BUTTON.make(_card, picture, said, tint, action)
	made.set("letters", 24.0 if area.size.y > 50.0 else 18.0)
	made.disabled = off
	if said != "":
		made.name = said.replace(" ", "")
	_seats.append({"what": made, "area": area})
	return made


## The doodle you have, in its clothes.
func _mine() -> Array:
	return (_KENNEL.current().get("dna", []) as Array).slice(0, 9) + _KENNEL.worn()


func _add_offer(at: int) -> void:
	var tile := Button.new()
	tile.name = "Offer%d" % at
	tile.focus_mode = Control.FOCUS_NONE
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		tile.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	ToonGui.button_sounds(tile)
	tile.pressed.connect(_step.bind(at))
	tile.draw.connect(_paint_offer.bind(tile, at))
	_card.add_child(tile)
	var face := _PORTRAIT.new()
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.anchor_bottom = 0.74
	tile.add_child(face)
	face.show_pet(_pets[at]["dna"])
	_offers.append(tile)
	_seats.append({"what": tile, "area": Rect2(_LEFT + at * 115.0, 62.0, 110.0, 146.0)})


func _step(at: int) -> void:
	_index = at
	_show_offer()


func _show_offer() -> void:
	var offer: Dictionary = _pets[_index]
	_portrait.show_pet(offer["dna"])
	(_card.get_node("Adopt") as Button).call("change", "", "Adopt for %d" % int(offer["cost"]), _LOOK.GREEN, int(offer["cost"]) > _BEANS.spendable())
	for tile: Control in _offers:
		tile.queue_redraw()
	_card.queue_redraw()


func _to_names() -> void:
	if int((_pets[_index] as Dictionary)["cost"]) <= _BEANS.spendable():
		_show_page("name")


func _fill_letters() -> void:
	var letters: PackedStringArray = []
	for row: Dictionary in _name_rows():
		var letter := String(row["name"]).substr(0, 1)
		if not letter.is_empty() and not letters.has(letter):
			letters.append(letter)
	var wide := 9
	for at: int in letters.size():
		var made := _add(letters[at], "", _LOOK.PURPLE, Rect2(_LEFT + (at % wide) * 51.0, 62.0 + floorf(at / float(wide)) * 36.0, 47.0, 32.0), _fill_name_list.bind(letters[at]))
		made.name = "Letter" + letters[at]
	if not letters.is_empty():
		_fill_name_list(letters[0])


func _fill_name_list(letter: String) -> void:
	_letter = letter
	_list.clear()
	for row: Dictionary in _name_rows():
		if String(row["name"]).begins_with(letter):
			_list.add_item(String(row["name"]))
			_list.set_item_metadata(_list.item_count - 1, int(row["id"]))
	for seat: Dictionary in _seats:
		var made := seat["what"] as Button
		if String(made.name).begins_with("Letter"):
			made.set("faded", made.name != "Letter" + letter)
			made.queue_redraw()


func _pick_name(index: int) -> void:
	_call_it({"name": _list.get_item_text(index), "id": int(_list.get_item_metadata(index))})


func _random_name() -> void:
	var row: Dictionary = _name_rows().pick_random()
	_fill_name_list(String(row["name"]).substr(0, 1))
	for at: int in _list.item_count:
		if int(_list.get_item_metadata(at)) == int(row["id"]):
			_list.select(at)
			_list.ensure_current_is_visible()
	_call_it({"name": String(row["name"]), "id": int(row["id"])})


func _call_it(picked: Dictionary) -> void:
	_picked = picked
	var submit := _card.get_node("Submit") as Button
	submit.disabled = false
	submit.queue_redraw()
	_card.queue_redraw()


func _to_confirm() -> void:
	if not _picked.is_empty():
		_show_page("confirm")


func _adopt() -> void:
	var offer: Dictionary = _pets[_index]
	if not _BEANS.take_beans(int(offer["cost"]), true):
		return
	_KENNEL.save_pet(String(_picked.get("name", "Doodle")), offer["dna"], zone, offer.get("traits", []))
	_close("adopted")


func _return_pet() -> void:
	if not _KENNEL.has_pet():
		_show_page("menu")
		return
	_KENNEL.clear()
	_close("returned")


func _sell_fish() -> void:
	if _FISH.value() <= 0:
		return
	# The same card the fishermen use. Keeping the fish goes back to the clerk's menu.
	if get_node_or_null("FishSell") != null:
		return
	var card := _SELL.new()
	card.name = "FishSell"
	card.toon_name = toon_name
	_card.visible = false
	add_child(card)
	var reason: String = await card.finished
	if not is_inside_tree() or _page == "":
		return
	if reason == "sold":
		sale = _FISH.sell()
		_close("fish")
		return
	_card.visible = true
	_time = maxf(_time, 60.0)
	_show_page("menu")


func _back() -> void:
	match _page:
		"name":
			_show_page("choose")
		"confirm":
			_show_page("name")
		"menu":
			_close("canceled")
		_:
			_show_page("menu")


func _close(reason: String) -> void:
	if _page == "":
		return
	_page = ""
	finished.emit(reason)
	queue_free()


func _name_rows() -> Array:
	var gender := int((_pets[_index] as Dictionary)["gender"])
	var want := 0 if gender == 1 else 1
	var rows: Array = []
	for row in _names:
		var kind := int((row as Dictionary)["gender"])
		if kind == 2 or kind == want:
			rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["name"]) < String(b["name"]))
	return rows


func _weighted(rng: RandomNumberGenerator, weights: Dictionary) -> String:
	var total := 0
	for value in weights.values():
		total += int(value)
	var roll := rng.randi_range(1, maxi(total, 1))
	var cursor := 0
	var last := ""
	for body_name in weights.keys():
		last = String(body_name)
		cursor += int(weights[body_name])
		if roll <= cursor:
			return last
	return last


func _style_list(list: ItemList) -> void:
	list.focus_mode = Control.FOCUS_NONE
	list.max_columns = 2
	list.same_column_width = true
	list.add_theme_font_override("font", ToonGui.font())
	list.add_theme_color_override("font_color", _LOOK.INK)
	list.add_theme_color_override("font_hovered_color", _LOOK.PURPLE)
	list.add_theme_color_override("font_selected_color", _LOOK.INK)
	var picked := StyleBoxFlat.new()
	picked.bg_color = _LOOK.YELLOW
	picked.set_corner_radius_all(6)
	for part: String in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		list.add_theme_stylebox_override(part, picked)
	for part: String in ["panel", "focus", "hovered", "cursor", "cursor_unfocused"]:
		list.add_theme_stylebox_override(part, StyleBoxEmpty.new())


func _layout() -> void:
	_laid = get_viewport_rect().size
	if _laid.y < 1.0:
		return
	_k = minf(_LOOK.step(_laid, _TALL + 44.0), _laid.x * 0.97 / _WIDE)
	_card.size = Vector2(_WIDE, _TALL) * _k
	_card.position = (_laid - _card.size) * 0.5 + Vector2(0.0, 8.0 * _k)
	for seat: Dictionary in _seats:
		var area: Rect2 = seat["area"]
		var what := seat["what"] as Control
		if what.has_method("seat"):
			what.call("seat", area.position.x, area.position.y, area.size.x, area.size.y, _k)
		else:
			what.position = area.position * _k
			what.size = area.size * _k
			what.queue_redraw()
	_portrait.position = Vector2(16.0, 60.0) * _k
	_portrait.size = Vector2.ONE * 228.0 * _k
	_list.position = Vector2(_LEFT + 10.0, 178.0) * _k
	_list.size = Vector2(_ROOM - 20.0, 182.0) * _k
	_list.fixed_column_width = int((_ROOM - 50.0) * 0.5 * _k)
	_list.add_theme_font_size_override("font_size", int(17.0 * _k))
	_card.queue_redraw()


func _say(words: String, at: Vector2, px: float, room: float, ink := _LOOK.INK) -> void:
	_LOOK.ART.write(_card, words, at * _k, int(px * _k), room * _k, ink)


func _paint() -> void:
	if _page == "":
		return
	var tint: Color = _TINTS[_page]
	_LOOK.ART.card(_card, Rect2(Vector2.ZERO, _card.size), 22.0 * _k, tint, 5.0 * _k)
	_LOOK.banner(_card, String(_TITLES[_page]), Rect2(Vector2(200.0, -18.0) * _k, Vector2(340.0, 40.0) * _k), tint, _k)
	_LOOK.ART.medal(_card, Vector2(130.0, 174.0) * _k, 112.0 * _k, tint.lightened(0.6), null, 0.0)
	_say("Jellybeans: %s" % String.num_int64(_BEANS.spendable()), Vector2(130.0, 42.0), 16.0, 220.0)
	_LOOK.ART.shape(_card, Rect2(Vector2(654.0, 26.0) * _k, Vector2(58.0, 26.0) * _k), 12.0 * _k, Color.WHITE, Color(1.0, 0.95, 0.85), _LOOK.RED, 2.0 * _k)
	_say("%d:%02d" % [_second / 60, _second % 60], Vector2(683.0, 39.0), 16.0, 54.0, _LOOK.RED if _second < 30 else _LOOK.INK)
	var offer: Dictionary = _pets[_index]
	var record := _KENNEL.current()
	var middle := _LEFT + _ROOM * 0.5
	match _page:
		"menu":
			_say("What can I do for you?", Vector2(middle - 30.0, 46.0), 20.0, 360.0)
			_say(String(record.get("name", "Your doodle")) if not record.is_empty() else "Ready for a new home!", Vector2(130.0, 312.0), 22.0, 224.0)
			_say("loves visiting!" if not record.is_empty() else "New doodles come in every day.", Vector2(130.0, 336.0), 14.0, 224.0)
			var fish := _FISH.value()
			_say("Your fish are worth %d jellybeans." % fish if fish > 0 else "You have no fish to sell.", Vector2(middle, 388.0), 15.0, _ROOM)
		"choose":
			_say("A Boy" if int(offer["gender"]) == 1 else "A Girl", Vector2(130.0, 308.0), 21.0, 224.0)
			_say("Costs %d jellybeans" % int(offer["cost"]), Vector2(130.0, 332.0), 15.0, 224.0)
			_LOOK.ART.shape(_card, Rect2(Vector2(_LEFT, 220.0) * _k, Vector2(_ROOM, 144.0) * _k), 14.0 * _k, Color.WHITE, _LOOK.BLUE.lightened(0.85), _LOOK.BLUE.lightened(0.4), 1.5 * _k)
			_say("What it's like", Vector2(middle, 238.0), 16.0, _ROOM, _LOOK.BLUE.darkened(0.3))
			var lines := String(offer.get("blurb", "Standard")).split(", ")
			for at: int in lines.size():
				_say(lines[at] if lines[at] != "Standard" else "A regular, easygoing doodle", Vector2(middle, 264.0 + at * 24.0), 17.0, _ROOM - 20.0)
			if int(offer["cost"]) > _BEANS.spendable():
				_say("You need more jellybeans.", Vector2(130.0, 354.0), 14.0, 224.0, _LOOK.RED.darkened(0.15))
		"name":
			_LOOK.ART.shape(_card, Rect2(Vector2(_LEFT, 172.0) * _k, Vector2(_ROOM, 194.0) * _k), 14.0 * _k, Color.WHITE, _LOOK.PURPLE.lightened(0.88), _LOOK.PURPLE.lightened(0.4), 1.5 * _k)
			_say(String(_picked.get("name", "???")), Vector2(130.0, 314.0), 26.0, 224.0, _LOOK.PURPLE.darkened(0.3))
			_say("is a lovely name!" if not _picked.is_empty() else "What will you call it?", Vector2(130.0, 340.0), 14.0, 224.0)
		"confirm":
			_say(String(_picked.get("name", "Doodle")), Vector2(130.0, 314.0), 26.0, 224.0)
			_say("Adopt %s?" % String(_picked.get("name", "Doodle")), Vector2(middle, 130.0), 28.0, _ROOM - 20.0)
			_say("It costs %d jellybeans." % int(offer["cost"]), Vector2(middle, 166.0), 19.0, _ROOM - 20.0)
			if not record.is_empty():
				_LOOK.ART.shape(_card, Rect2(Vector2(_LEFT + 20.0, 206.0) * _k, Vector2(_ROOM - 40.0, 88.0) * _k), 14.0 * _k, Color(1.0, 0.95, 0.8), Color(1.0, 0.88, 0.7), _LOOK.RED, 2.0 * _k)
				_say("You'll lose %s for good!" % String(record.get("name", "your Doodle")), Vector2(middle, 234.0), 20.0, _ROOM - 60.0, _LOOK.RED.darkened(0.3))
				_say("Its outfits stay with you.", Vector2(middle, 264.0), 15.0, _ROOM - 60.0)
		"return":
			_say(String(record.get("name", "Your Doodle")), Vector2(130.0, 314.0), 26.0, 224.0)
			_say("Return %s for good?" % String(record.get("name", "your Doodle")), Vector2(middle, 150.0), 26.0, _ROOM - 20.0)
			_say("You can't get the same doodle back.", Vector2(middle, 190.0), 17.0, _ROOM - 20.0)
			_say("Outfits you bought stay with you.", Vector2(middle, 216.0), 15.0, _ROOM - 20.0)


func _paint_offer(tile: Button, at: int) -> void:
	var offer: Dictionary = _pets[at]
	var chosen := at == _index
	var tint := _LOOK.BLUE if int(offer["gender"]) == 1 else _LOOK.PINK
	var area := Rect2(Vector2.ZERO, tile.size).grow(-2.0 * _k)
	_LOOK.ART.shape(tile, area, 14.0 * _k, tint.lightened(0.6 if chosen or tile.is_hovered() else 0.85), tint.lightened(0.35 if chosen else 0.6), _LOOK.INK if chosen else tint, (3.0 if chosen else 1.5) * _k)
	_LOOK.ART.write(tile, "Boy" if int(offer["gender"]) == 1 else "Girl", Vector2(55.0, 114.0) * _k, int(15.0 * _k), 100.0 * _k, _LOOK.INK)
	_LOOK.ART.write(tile, "%d beans" % int(offer["cost"]), Vector2(55.0, 131.0) * _k, int(13.0 * _k), 100.0 * _k, _LOOK.ORANGE.darkened(0.45))
