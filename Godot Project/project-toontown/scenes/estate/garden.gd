extends RefCounted

## GardenGlobals plus the plot record. Flowers spend one jellybean per bean in
## the recipe. Gag trees are planted on tree plots. A ripe tree sets that
## track's organic level, and checkGagBonus covers every gag at or below it.
## Once a day, counted from when it was planted, a plant drinks one unit of
## water and grows by one. A day without water it does not grow, and a few of
## those in a row and it wilts.

const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _SAVES := preload("res://scenes/toons/toon_saves.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _DATA := "res://scenes/estate/garden_data.json"
const _FILE := "user://garden.json"
## Seconds between one drink and the next.
const _DRAIN := 86400.0
## A can never fills a plant past this many days.
const WATER_MAX := 20
const _SHOVEL_SKILL: Array[int] = [80, 160, 320, 640]
const _CAN_SKILL: Array[int] = [100, 200, 400, 1000]
const _SHOVEL_NAME: PackedStringArray = ["Tin Shovel", "Bronze Shovel", "Silver Shovel", "Gold Shovel"]
const _CAN_NAME: PackedStringArray = ["Small Watering Can", "Medium Watering Can", "Large Watering Can", "Huge Watering Can"]
const _GAGS: PackedStringArray = ["Toon-Up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop"]
## Each kind of flower's own name, in the order its recipes are listed.
const _DAISY: PackedStringArray = ["School Daisy", "Lazy Daisy", "Midsummer Daisy", "Freshasa Daisy", "Whoopsie Daisy", "Upsy Daisy", "Crazy Daisy", "Hazy Dazy"]
const _TULIP: PackedStringArray = ["Onelip", "Twolip", "Threelip"]
const _CARNATION: PackedStringArray = ["What-in Carnation", "Instant Carnation", "Hybrid Carnation", "Side Carnation", "Model Carnation"]
const _LILY: PackedStringArray = ["Lily-of-the-Alley", "Lily Pad", "Tiger Lily", "Livered Lily", "Chili Lily", "Silly Lily", "Indubitab Lily", "Dilly Lilly"]
const _DAFFODIL: PackedStringArray = ["Laff-o-dil", "Daffy Dill", "Giraff-o-dil", "Time and a half-o-dil"]
const _PANSY: PackedStringArray = ["Dandy Pansy", "Chim Pansy", "Potsen Pansy", "Marzi Pansy", "Smarty Pansy"]
const _PETUNIA: PackedStringArray = ["Car Petunia", "Platoonia"]
const _ROSE: PackedStringArray = ["Summer's Last Rose", "Corn Rose", "Tinted Rose", "Stinking Rose", "Istilla Rose"]
const PER_TROPHY := 10
const TROPHY_NAME: PackedStringArray = ["Green Thumb", "Flower Friend", "Garden Star", "Master Gardener"]
const _LEVELS: PackedStringArray = ["1", "2", "3", "4", "5", "6", "7"]
## GardenGlobals.Specials. The fertilizer is the one that is used from the book.
const FERTILIZER := 102
const SPECIALS := {
	FERTILIZER: {
		"name": "Insta-Grow Fertilizer",
		"price": 7500,
		"about": "Your whole garden grows a day older at once. Make sure all your plants are watered first.",
	},
	# Sold in season only. These stand on the statue spot.
	130: {
		"name": "Melting Snowman",
		"price": 25,
		"about": "Stand it on the statue spot in your garden. It melts a little more each day.",
		"statue": true,
	},
	131: {
		"name": "Melting SnowDoodle",
		"price": 50,
		"about": "Stand it on the statue spot in your garden. It melts a little more each day.",
		"statue": true,
	},
	135: {
		"name": "Flappy Cog",
		"price": 50,
		"about": "Stand it on the statue spot in your garden, and it will wave at everyone.",
		"statue": true,
	},
}

static var _book: Dictionary = {}
static var _rows: Array = []
static var _loaded := false


static func flower_name(species: int, variety: int) -> String:
	var tables: Array[PackedStringArray] = [_DAISY, _TULIP, _CARNATION, _LILY, _DAFFODIL, _PANSY, _PETUNIA, _ROSE]
	var index := species - 49
	if index < 0 or index >= tables.size() or variety < 0 or variety >= tables[index].size():
		return "Flower"
	return tables[index][variety]


## What to call a plant that is in the ground.
static func title(plant: Dictionary) -> String:
	if int(plant.get("kind", 1)) == 1 and plant.has("species"):
		return flower_name(int(plant.get("species", 0)), int(plant.get("variety", 0)))
	return String(plant.get("name", "Plant"))


static func _a(thing: String) -> String:
	return ("an " if thing.left(1) in "AEIOU" else "a ") + thing


static func trophies() -> int:
	return mini(int(collected() / PER_TROPHY), TROPHY_NAME.size())


## The toon who is walking around has a set of pockets of their own. Anything
## won in the garden goes there first, or their next save would undo it.
static func _pockets() -> ToonLoadout:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.current_scene != null:
		var toon := tree.current_scene.get_node_or_null("PlaygroundToon")
		if toon != null and toon.has_method("battle_loadout"):
			var live: Variant = toon.call("battle_loadout")
			if live is ToonLoadout:
				return live
	return ToonLoadout.for_selected()


## Digs up whatever is on the plot. Nothing comes back for it.
static func dig_up(estate: int, plot: int) -> String:
	var spots := plots(estate)
	if plot < 0 or plot >= spots.size() or not (spots[plot] is Dictionary) or (spots[plot] as Dictionary).is_empty():
		return "Nothing is planted here."
	var name := title(spots[plot])
	spots[plot] = {}
	_save()
	return "You dug up the %s." % name


## What Clarabelle has delivered, by its number in SPECIALS.
static func special_count(id: int) -> int:
	return int(_specials().get(str(id), 0))


static func add_special(id: int, amount: int = 1) -> void:
	if not SPECIALS.has(id):
		return
	var owned := _specials()
	owned[str(id)] = maxi(int(owned.get(str(id), 0)) + amount, 0)
	_record()["specials"] = owned
	_save()


static func _specials() -> Dictionary:
	var owned: Variant = _record().get("specials", {})
	return owned as Dictionary if owned is Dictionary else {}


static func is_statue(id: int) -> bool:
	return bool((SPECIALS.get(id, {}) as Dictionary).get("statue", false))


## The statues this Toon has been sent and has not put up yet.
static func statues() -> Array[int]:
	var owned: Array[int] = []
	for id: int in SPECIALS:
		if is_statue(id) and special_count(id) > 0:
			owned.append(id)
	return owned


## How far a snow statue has melted. GardenGlobals changes it after one day and after two.
static func melted(plant: Dictionary) -> int:
	if not int(plant.get("special", 0)) in [130, 131]:
		return 0
	var now := Time.get_unix_time_from_system()
	return clampi(int((now - float(plant.get("at", now))) / _DRAIN), 0, 2)


## DistributedToonAI.tryToUseSpecial. The whole garden gets a day older at once,
## so a dry plant gets thirstier while a watered one grows.
static func use_special(id: int) -> String:
	if is_statue(id) and special_count(id) > 0:
		return "Walk up to the statue spot in your garden to place it."
	if id != FERTILIZER or special_count(id) < 1:
		return "You do not have any of that."
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null or _VISIT.visiting() or tree.current_scene.get_node_or_null("GardenPlots%d" % _seat()) == null:
		return "You can only use that in your garden."
	_tick(_seat())
	var growing := 0
	for spot: Variant in _record().get("plots", []):
		if spot is Dictionary and _grows(spot):
			_pass_day(spot)
			growing += 1
	if growing == 0:
		return "Nothing is growing in your garden yet."
	add_special(id, -1)
	return "Success! Your watered plants just grew."


static func shovel_name() -> String:
	return _SHOVEL_NAME[shovel()]


static func can_name() -> String:
	return _CAN_NAME[can()]


static func shovel() -> int:
	return int(_record().get("shovel", 0))


static func can() -> int:
	return int(_record().get("can", 0))


static func shovel_skill() -> int:
	return int(_record().get("shovel_skill", 0))


static func can_skill() -> int:
	return int(_record().get("can_skill", 0))


static func shovel_power() -> int:
	return _tool_power(shovel(), shovel_skill(), _SHOVEL_SKILL, false)


static func can_power() -> int:
	return _tool_power(can(), can_skill(), _CAN_SKILL, true)


static func organic(track: int, level: int) -> bool:
	var row: Array = _record().get("organic", [])
	if track < 0 or track >= row.size():
		return false
	return int(row[track]) >= level


static func organic_level(track: int) -> int:
	var row: Array = _record().get("organic", [])
	if track < 0 or track >= row.size():
		return -1
	return int(row[track])


## Each house on the estate has a garden, by its Toon's seat.
static func plots(estate: int) -> Array:
	if _VISIT.visiting() or not _VISIT.lived_in(estate):
		var theirs: Array = _VISIT.resident(estate).get("plots", []) if _VISIT.visiting() else []
		while theirs.size() < _layout(estate).size():
			theirs.append({})
		return theirs
	_tick(estate)
	var record := _record_of(estate)
	var saved: Array = record.get("plots", [])
	var the_layout: Array = _layout(estate)
	while saved.size() < the_layout.size():
		saved.append({})
	record["plots"] = saved
	return saved


static func layout(estate: int) -> Array:
	return _layout(estate)


static func flower_choices() -> Array:
	var rows: Array = []
	var slots := shovel_power()
	var book := _load_book()
	var recipes: Dictionary = book.get("recipes", {})
	var species: Dictionary = book.get("species", {})
	for spec_key in species.keys():
		var spec: Dictionary = species[spec_key]
		var index := 0
		for item in spec.get("varieties", []):
			if not (item is Dictionary):
				index += 1
				continue
			var variety: Dictionary = item
			var recipe: Dictionary = recipes.get(str(int(variety.get("recipe", -1))), {})
			var beans := String(recipe.get("beans", ""))
			if beans.is_empty() or beans.length() > slots:
				index += 1
				continue
			rows.append({
				"species": int(spec_key),
				"variety": index,
				"name": "%s" % String(spec.get("name", "Flower")),
				"beans": beans,
				"value": int(variety.get("value", 1)),
				"color": String(variety.get("color", "")),
			})
			index += 1
	return rows


static func plant_recipe(estate: int, plot: int, beans: String) -> String:
	if beans.is_empty():
		return "Choose the jellybeans you want to plant."
	if beans.length() > shovel_power():
		return "Your shovel cannot plant a recipe that long yet."
	var found := _match_recipe(beans)
	if found.is_empty():
		if not _BEANS.take_beans(beans.length(), true):
			return "You do not have enough jellybeans."
		return "That didn't work.  Please try a different combination of jellybeans."
	return plant_flower(estate, plot, int(found.get("species", 0)), int(found.get("variety", 0)), beans)


static func plant_flower(estate: int, plot: int, species: int, variety: int, beans: String) -> String:
	var spots := plots(estate)
	if plot < 0 or plot >= spots.size():
		return "That plot is not in this garden."
	if not (spots[plot] is Dictionary) or not (spots[plot] as Dictionary).is_empty():
		return "Something is already planted here."
	if beans.length() > shovel_power():
		return "Your shovel cannot plant a recipe that long yet."
	if not _BEANS.take_beans(beans.length(), true):
		return "You do not have enough jellybeans."
	spots[plot] = {
		"kind": 1,
		"species": species,
		"variety": variety,
		"name": flower_name(species, variety),
		"water": 0,
		"growth": 0,
		"stage": 0,
		"at": Time.get_unix_time_from_system(),
		"value": _flower_value(species, variety),
	}
	_gain_shovel(2)
	_save()
	return "You planted %s." % _a(flower_name(species, variety))


static func plant_tree(estate: int, plot: int, track: int, level: int) -> String:
	var spots := plots(estate)
	if plot < 0 or plot >= spots.size() or int(_layout(estate)[plot].get("kind", 1)) != 0:
		return "Gag trees are planted on tree plots."
	if not (spots[plot] as Dictionary).is_empty():
		return "Something is already planted here."
	if track < 0 or track > 6 or level < 0 or level > 6:
		return "That is not a gag."
	if level + 1 > shovel_power():
		return "Your shovel is not strong enough for that gag tree yet."
	spots[plot] = {
		"kind": 0,
		"track": track,
		"level": level,
		"name": "%s %s Tree" % [_GAGS[track], _LEVELS[level]],
		"water": 0,
		"growth": 0,
		"stage": 0,
		"at": Time.get_unix_time_from_system(),
	}
	_gain_shovel(2)
	_save()
	return "You planted %s." % _a(title(spots[plot]))


static func place_statue(estate: int, plot: int) -> String:
	var spots := plots(estate)
	if plot < 0 or plot >= spots.size():
		return "That plot is not in this garden."
	if spots[plot] is Dictionary and not (spots[plot] as Dictionary).is_empty():
		return "Something is already planted here."
	if not _BEANS.take_beans(125, true):
		return "You do not have 125 jellybeans."
	spots[plot] = {"kind": 2, "name": "Garden Statue", "stage": 3, "water": 1, "growth": 0, "at": Time.get_unix_time_from_system()}
	_gain_shovel(2)
	_save()
	return "You placed a garden statue."


## Puts up a statue that came from Clarabelle.
static func place_special(estate: int, plot: int, id: int) -> String:
	var spots := plots(estate)
	if plot < 0 or plot >= spots.size():
		return "That plot is not in this garden."
	if spots[plot] is Dictionary and not (spots[plot] as Dictionary).is_empty():
		return "Something is already planted here."
	if not is_statue(id) or special_count(id) < 1:
		return "You do not have any of that."
	var called := String(SPECIALS[id]["name"])
	spots[plot] = {"kind": 2, "name": called, "special": id, "stage": 3, "water": 1, "growth": 0, "at": Time.get_unix_time_from_system()}
	add_special(id, -1)
	_gain_shovel(2)
	_save()
	return "You placed the %s." % called


static func water(estate: int, plot: int) -> String:
	var spots := plots(estate)
	if plot < 0 or plot >= spots.size():
		return "That plot is empty."
	var plant: Dictionary = spots[plot]
	if plant.is_empty() or bool(plant.get("wilted", false)):
		return "There is nothing here to water."
	var before := maxi(int(plant.get("water", 0)), 0)
	if before >= WATER_MAX:
		return "The %s has all the water it can hold." % title(plant)
	plant["water"] = mini(before + can_power(), WATER_MAX)
	spots[plot] = plant
	_gain_can(1)
	_save()
	return "You watered the %s." % title(plant)


## Gives every plant that has room one watering. Returns how many got some.
static func water_all(estate: int) -> int:
	var spots := plots(estate)
	var count := 0
	for plot: int in spots.size():
		var plant: Dictionary = spots[plot]
		if not _grows(plant) or maxi(int(plant.get("water", 0)), 0) >= WATER_MAX:
			continue
		plant["water"] = mini(maxi(int(plant.get("water", 0)), 0) + can_power(), WATER_MAX)
		_gain_can(1)
		count += 1
	if count > 0:
		_save()
	return count


## The plots of another Toon's garden that a guest could water now.
static func thirsty(estate: int) -> Array[int]:
	var found: Array[int] = []
	var spots := plots(estate)
	for plot: int in spots.size():
		if _grows(spots[plot]) and int((spots[plot] as Dictionary).get("water", 0)) < WATER_MAX:
			found.append(plot)
	return found


## Watering another Toon's plant. It is practice for the guest, and their game asks
## the owner's to do the watering.
static func water_for(plant: Dictionary) -> String:
	if int(plant.get("water", 0)) >= WATER_MAX:
		return "The %s has all the water it can hold." % title(plant)
	_gain_can(1)
	_save()
	return "You watered the %s." % title(plant)


static func guest_water(estate: int, plot: int, power: int) -> void:
	var spots := plots(estate)
	if _VISIT.visiting() or plot < 0 or plot >= spots.size() or not _grows(spots[plot]):
		return
	var plant: Dictionary = spots[plot]
	plant["water"] = mini(maxi(int(plant.get("water", 0)), 0) + clampi(power, 1, WATER_MAX), WATER_MAX)
	_save()


static func harvest(estate: int, plot: int) -> String:
	var spots := plots(estate)
	if plot < 0 or plot >= spots.size():
		return "That plot is empty."
	var plant: Dictionary = spots[plot]
	if plant.is_empty():
		return "Nothing is planted here."
	if bool(plant.get("wilted", false)):
		spots[plot] = {}
		_save()
		return "The plant had wilted, so you cleared the plot."
	if int(plant.get("stage", 0)) < 3 and int(plant.get("kind", 1)) != 2:
		return "It is not ready to pick."
	if int(plant.get("kind", 1)) == 2:
		return "The statue stays in the garden."
	if int(plant.get("kind", 1)) == 0:
		var track := int(plant.get("track", 0))
		var level := int(plant.get("level", 0))
		var organic_row: Array = _record().get("organic", [])
		organic_row[track] = maxi(int(organic_row[track]), level)
		_record()["organic"] = organic_row
		var pockets := _pockets()
		pockets.raise_organic(track, level)
		plant["stage"] = 2
		plant["growth"] = int(_thresholds(plant)[1])
		plant["at"] = Time.get_unix_time_from_system()
		spots[plot] = plant
		_gain_shovel(4)
		_save()
		return "Your organic %s is now level %s." % [_GAGS[track], _LEVELS[level]]
	var basket: Array = _record().get("basket", [])
	if basket.size() >= BASKET_MAX:
		return "Your flower basket is full. Sell your flowers at the wheelbarrow first."
	basket.append({"name": plant.get("name", "Flower"), "value": int(plant.get("value", 1)), "species": plant.get("species", 0), "variety": plant.get("variety", 0)})
	_record()["basket"] = basket
	var before := trophies()
	var laff := _pockets().max_hp
	_note_collection(int(plant.get("species", 0)), int(plant.get("variety", 0)))
	var won := trophies() > before
	var raised := _pockets().max_hp > laff
	spots[plot] = {}
	_gain_shovel(4)
	_save()
	var line := "You picked %s." % _a(title(plant))
	if won:
		line += " You have now picked %d kinds of flower and won the %s trophy!" % [collected(), TROPHY_NAME[trophies() - 1]]
		if raised:
			line += " Your laff limit went up by one."
	return line


static func sell_basket() -> int:
	var record := _record()
	var basket: Array = record.get("basket", [])
	var total := 0
	for item in basket:
		if item is Dictionary:
			total += int((item as Dictionary).get("value", 0))
	if total > 0:
		total *= int(preload("res://scenes/shticker/calendar_holidays.gd").bean_scale("garden"))
		total = _BEANS.earn(total)
	record["basket"] = []
	_save()
	return total


## What the wheelbarrow pays today, with a holiday's extra beans and a boost counted in.
static func basket_worth() -> int:
	return _BEANS.boosted(basket_value() * int(preload("res://scenes/shticker/calendar_holidays.gd").bean_scale("garden")))


static func basket_value() -> int:
	var total := 0
	for item in _record().get("basket", []):
		if item is Dictionary:
			total += int((item as Dictionary).get("value", 0))
	return total


# setMaxFlowerBasket defaults to 20.
const BASKET_MAX := 20


static func basket_max() -> int:
	return BASKET_MAX


static func basket_items() -> Array:
	return _record().get("basket", [])


static func collected_keys() -> PackedStringArray:
	var keys := PackedStringArray()
	for item in _record().get("collected", []):
		keys.append(str(item))
	return keys


static func shovel_goal() -> int:
	var tool := shovel()
	var goal := _SHOVEL_SKILL[tool]
	if tool >= _SHOVEL_SKILL.size() - 1:
		goal -= 1
	return goal


static func can_goal() -> int:
	var tool := can()
	var goal := _CAN_SKILL[tool]
	if tool >= _CAN_SKILL.size() - 1:
		goal -= 1
	return goal


static func species_catalog() -> Array:
	var rows: Array = []
	var book := _load_book()
	var species: Dictionary = book.get("species", {})
	var recipes: Dictionary = book.get("recipes", {})
	var keys: PackedStringArray = PackedStringArray()
	for key in species.keys():
		keys.append(str(key))
	keys.sort()
	for spec_key in keys:
		var spec: Dictionary = species[spec_key]
		var varieties: Array = []
		for item in spec.get("varieties", []):
			if not (item is Dictionary):
				continue
			var variety: Dictionary = item
			var recipe: Dictionary = recipes.get(str(int(variety.get("recipe", -1))), {})
			varieties.append({
				"beans": String(recipe.get("beans", "")),
				"value": int(variety.get("value", 1)),
			})
		rows.append({
			"id": int(spec_key),
			"name": String(spec.get("name", "Flower")),
			"varieties": varieties,
		})
	return rows


static func collected() -> int:
	return int(_record().get("collected", []).size())


static func variety_total() -> int:
	var count := 0
	for spec in _load_book().get("species", {}).values():
		if spec is Dictionary:
			count += (spec as Dictionary).get("varieties", []).size()
	return count


static func _tick(seat: int) -> void:
	var record := _record_of(seat)
	var spots: Array = record.get("plots", [])
	var now := Time.get_unix_time_from_system()
	var changed := false
	for index in spots.size():
		if not (spots[index] is Dictionary):
			continue
		var plant: Dictionary = spots[index]
		if int(plant.get("kind", 1)) == 2 and bool(plant.get("wilted", false)):
			# Statues used to dry out like plants, and then could not be dug up.
			plant.erase("wilted")
			changed = true
		if not _grows(plant):
			continue
		var steps := int((now - float(plant.get("at", now))) / _DRAIN)
		if steps <= 0:
			continue
		plant["at"] = float(plant.get("at", now)) + float(steps) * _DRAIN
		for _step in mini(steps, 200):
			if bool(plant.get("wilted", false)):
				break
			_pass_day(plant)
		spots[index] = plant
		changed = true
	if changed:
		record["plots"] = spots
		_save()


## A statue is not a plant. It never gets thirsty.
static func _grows(plant: Dictionary) -> bool:
	return not plant.is_empty() and int(plant.get("kind", 1)) != 2 and not bool(plant.get("wilted", false))


static func _pass_day(plant: Dictionary) -> void:
	var the_water := int(plant.get("water", 0))
	plant["water"] = the_water - 1
	if the_water > 0:
		plant["growth"] = int(plant.get("growth", 0)) + 1
		_advance(plant)
		return
	var the_floor := -2 if int(plant.get("kind", 1)) == 1 else -1
	if int(plant["water"]) < the_floor:
		plant["wilted"] = true


static func _advance(plant: Dictionary) -> void:
	var need := _thresholds(plant)
	var growth := int(plant.get("growth", 0))
	var stage := 0
	for point in need:
		if growth >= int(point):
			stage += 1
	plant["stage"] = mini(stage, 3)


## How many watered days a plant needs before it can be picked.
static func days_to_grow(plant: Dictionary) -> int:
	return maxi(int(_thresholds(plant)[2]), 1)


static func _thresholds(plant: Dictionary) -> Array:
	if int(plant.get("kind", 1)) == 0:
		var level := int(plant.get("level", 0))
		return [level + 1, (level + 1) * 2, (level + 1) * 3]
	return [1, 1, 1]


static func _tool_power(tool: int, skill: int, bands: Array[int], doubled: bool) -> int:
	var boxes := 0
	for index in tool + 1:
		var band := bands[index]
		var pair := 2
		if index == tool:
			var per := maxi(int(band / pair), 1)
			var progress := mini(skill, band - 1)
			boxes += 1 + int(progress / per)
		else:
			boxes += pair
	return boxes * (2 if doubled else 1)


static func _gain_shovel(amount: int) -> void:
	var record := _record()
	var skill := int(record.get("shovel_skill", 0)) + amount
	var tool := int(record.get("shovel", 0))
	while tool < 3 and skill >= _SHOVEL_SKILL[tool]:
		skill -= _SHOVEL_SKILL[tool]
		tool += 1
	record["shovel"] = tool
	record["shovel_skill"] = skill


static func _gain_can(amount: int) -> void:
	var record := _record()
	var skill := int(record.get("can_skill", 0)) + amount
	var tool := int(record.get("can", 0))
	while tool < 3 and skill >= _CAN_SKILL[tool]:
		skill -= _CAN_SKILL[tool]
		tool += 1
	record["can"] = tool
	record["can_skill"] = skill


static func _note_collection(species: int, variety: int) -> void:
	var key := "%d:%d" % [species, variety]
	var owned: Array = _record().get("collected", [])
	if not owned.has(key):
		owned.append(key)
		_record()["collected"] = owned
		if owned.size() % PER_TROPHY == 0:
			var loadout := _pockets()
			if loadout != null and loadout.max_hp < loadout.most_laff():
				loadout.set_hp(loadout.hp + 1, loadout.max_hp + 1)
				loadout.save()


static func _match_recipe(beans: String) -> Dictionary:
	var book := _load_book()
	var recipes: Dictionary = book.get("recipes", {})
	var species: Dictionary = book.get("species", {})
	for spec_key in species.keys():
		var spec: Dictionary = species[spec_key]
		var index := 0
		for item in spec.get("varieties", []):
			if item is Dictionary:
				var recipe: Dictionary = recipes.get(str(int((item as Dictionary).get("recipe", -1))), {})
				if String(recipe.get("beans", "")) == beans:
					return {"species": int(spec_key), "variety": index}
			index += 1
	return {}


static func flower_color(species: int, variety: int) -> String:
	var spec: Dictionary = _load_book().get("species", {}).get(str(species), {})
	var rows: Array = spec.get("varieties", [])
	if variety >= 0 and variety < rows.size() and rows[variety] is Dictionary:
		return String((rows[variety] as Dictionary).get("color", "red"))
	return "red"


static func _species_name(species: int) -> String:
	var spec: Dictionary = _load_book().get("species", {}).get(str(species), {})
	return String(spec.get("name", "Flower"))


static func _flower_value(species: int, variety: int) -> int:
	var spec: Dictionary = _load_book().get("species", {}).get(str(species), {})
	var rows: Array = spec.get("varieties", [])
	if variety >= 0 and variety < rows.size() and rows[variety] is Dictionary:
		return int((rows[variety] as Dictionary).get("value", 1))
	return 1


static func _layout(estate: int) -> Array:
	var the_plots: Array = _load_book().get("plots", [])
	var index := clampi(estate, 0, maxi(the_plots.size() - 1, 0))
	if index < the_plots.size() and the_plots[index] is Array:
		return the_plots[index]
	return []


static func _seat() -> int:
	return maxi(ToonRoster.selected_index(), 0)


static func _record() -> Dictionary:
	return _record_of(_seat())


static func _record_of(slot: int) -> Dictionary:
	_ensure()
	while _rows.size() <= slot:
		_rows.append({})
	_fresh_owner(slot)
	if not (_rows[slot] is Dictionary) or (_rows[slot] as Dictionary).is_empty():
		_rows[slot] = {
			"shovel": 0, "shovel_skill": 0, "can": 0, "can_skill": 0,
			"organic": [-1, -1, -1, -1, -1, -1, -1],
			"plots": [], "basket": [], "collected": [],
		}
	return _rows[slot]


static func _fresh_owner(slot: int) -> void:
	# The garden belongs to the toon, not to the seat. A new toon in an old
	# seat starts with bare ground.
	var style := ToonRoster.get_slot(slot)
	var owner := style.av_id if style != null else 0
	if owner <= 0 or not (_rows[slot] is Dictionary):
		return
	var row: Dictionary = _rows[slot]
	var was := int(row.get("owner", 0))
	if was > 0 and was != owner:
		_rows[slot] = {}
	elif was == 0 and not row.is_empty():
		row["owner"] = owner


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_rows = []
	_rows.append_array(_SAVES.rows(_FILE))


static func _save() -> void:
	var rows := {}
	for slot: int in _rows.size():
		if _rows[slot] is Dictionary:
			rows[slot] = _rows[slot]
	_SAVES.keep_all(_FILE, rows, false)


static func _load_book() -> Dictionary:
	if not _book.is_empty():
		return _book
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_DATA))
	if parsed is Dictionary:
		_book = parsed
	return _book
