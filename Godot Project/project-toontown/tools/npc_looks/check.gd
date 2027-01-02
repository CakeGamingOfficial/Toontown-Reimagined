extends SceneTree

## Checks what the Toons who live in Toontown wear, without playing. Run it with a copy of the save folder:
##   godot --headless --path . -s res://tools/npc_looks/check.gd -- all
## looks    every outfit goes on a ToonStyle and stays there, and all its pictures and models exist
## places   every script that shows one of these Toons asks scenes/toons/npc_looks.gd what they wear
## all      both
## tools/npc_looks/build.py checks the outfits themselves: that they fit, and that nobody is left out.

## These came after the new clothes and wear their own, so they aren't on the list.
const _CAME_DRESSED: PackedStringArray = ["resistance.doug_tunnels", "resistance.rhea_lentless", "resistance.wanda_off", "resistance.cole_mines"]
const _LIST := "res://assets/toons/npc_looks.json"
const _ACCESSORIES := "res://assets/toons/accessories/catalog.json"
const _ASKS := "npc_looks.gd"
## Scripts that show an NPC. One that leaves the dressing to another script has that one beside it.
const _PLACES: Dictionary[String, String] = {
	"interiors/shop_interior.gd": "", "interiors/toon_hq.gd": "", "interiors/toon_hall.gd": "",
	"interiors/silly_meter.gd": "interiors/silly_scientists.gd", "interiors/bank.gd": "", "interiors/library.gd": "",
	"interiors/gag_shop.gd": "", "interiors/pet_shop.gd": "", "interiors/kart_shop.gd": "",
	"interiors/toontorial.gd": "", "interiors/tutorial_reward.gd": "", "interiors/tutorial_flippy.gd": "",
	"interiors/tutorial_hq.gd": "", "interiors/tutorial_harry.gd": "", "interiors/tutorial_briefing.gd": "",
	"playgrounds/fishermen.gd": "", "playgrounds/party_people.gd": "", "streets/street_clerk.gd": "",
	"resistance/resistance_toon.gd": "", "guilds/guild_toon.gd": "resistance/resistance_toon.gd",
	"quests/quest_poster.gd": "", "shticker/sos_page.gd": "", "buildings/field_card.gd": "",
	"battle/gag_movie.gd": "", "battle/theater_show.gd": "", "buildings/cog_building.gd": "",
	"cog_hq/vp_show.gd": "", "cog_hq/boss_rounds.gd": "", "cog_hq/crd_ranger.gd": "resistance/resistance_toon.gd",
	"ending/ending_party.gd": "", "ending/last_laugh.gd": "ending/ending_party.gd", "ending/silly_day.gd": "ending/ending_party.gd",
	"quests/taskline/task_events.gd": "interiors/silly_scientists.gd",
}
## Scripts that build a Toon who is not an NPC: players, their other Toons, and strangers made up on the
## spot. tutorial_book_look draws whoever it is given.
const _OTHERS: PackedStringArray = [
	"resistance/sprocket_shop.gd",
	"catalog/wardrobe.gd", "estate/estate_family.gd", "friends/friend_faces.gd", "golf/minigolf_golfer.gd",
	"interiors/tutorial_book_look.gd", "parties/party_tug.gd", "playgrounds/playground_toon.gd",
	"playgrounds/teleport_acts_rare.gd",
	"racing/kart_race.gd", "racing/speedway_racing.gd", "shticker/dev_parts.gd", "shticker/track_page.gd",
	"toons/make_a_toon.gd", "toons/npc_looks.gd", "toons/pick_a_toon.gd", "toons/remote_toons.gd",
	"trolley/game_cannon.gd", "trolley/game_photo.gd", "trolley/game_race.gd", "trolley/game_tag.gd",
	"trolley/game_tracks.gd", "trolley/game_tug.gd", "trolley/game_vine.gd", "trolley/trolley_minigame.gd",
	"trolley/trolley_purchase.gd",
]

var _bad := 0
var _went := 0
var _looks: GDScript
var _gloves: GDScript


func _initialize() -> void:
	# The game's own scripts need its autoloads, and those are there one frame later.
	await process_frame
	var args := OS.get_cmdline_user_args()
	var what := args[0] if not args.is_empty() else "all"
	if what in ["looks", "all"]:
		_check_looks()
	if what in ["places", "all"]:
		_check_places()
	if _went == 0:
		_fail("nothing was checked")
	print("%s: %d checked, %d problems" % [what, _went, _bad])
	quit(1 if _bad > 0 else 0)


func _fail(words: String) -> void:
	_bad += 1
	if _bad <= 60:
		print("PROBLEM ", words)
	elif _bad == 61:
		print("More problems than fit here. Fix these first.")


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _check_looks() -> void:
	_looks = load("res://scenes/toons/npc_looks.gd")
	_gloves = load("res://scenes/toons/glove_book.gd")
	if _looks == null or not _looks.can_instantiate():
		_fail("npc_looks.gd does not load. Does ToonStyle have put_on_gloves yet?")
		return
	var book := _json(_LIST)
	var npcs: Dictionary = book.get("npcs", {})
	var items: Dictionary = _json(_ACCESSORIES).get("items", {})
	if npcs.is_empty() or items.is_empty():
		_fail("the list of outfits or of accessories is empty")
		return
	var bare := {}
	for key: String in npcs:
		_went += 1
		_look(key, npcs[key], book["clothes"], items, bare)
	if not bare.is_empty():
		_fail("no pictures yet for the gloves %s" % ", ".join(PackedStringArray(bare.keys())))
	_check_stranger()
	_check_keys(npcs)
	_check_reused(npcs)
	print("%d outfits" % npcs.size())


func _look(key: String, row: Dictionary, clothes: Dictionary, items: Dictionary, bare: Dictionary) -> void:
	var plain := ToonStyle.new()
	var style := ToonStyle.new()
	_looks.call("dress", style, key)
	if key == "2001":
		plain.dress_as_flippy()
	var want := plain.to_dict()
	if row.has("top"):
		var shirt: Dictionary = clothes[str(int(row["top"][0]))]
		want.merge({"top_tex": int(shirt["tex"]), "top_color": int(row["top"][1]), "top_map": shirt["map"], "sleeve_map": shirt["sleeve"]}, true)
	if row.has("bottom"):
		var piece: Dictionary = clothes[str(int(row["bottom"][0]))]
		want.merge({"bot_tex": int(piece["tex"]), "bot_color": int(row["bottom"][1]), "bottom_map": piece["map"]}, true)
	# Someone who crosses to another scene is saved and built again, so this is what has to be right.
	var got := ToonStyle.from_dict(style.to_dict()).to_dict()
	for field: String in want:
		if not field.begins_with("glove") and got.get(field) != want[field]:
			_fail("%s: %s is %s and should be %s" % [key, field, got.get(field), want[field]])
	var glove: Array = row.get("glove", ["classic", 0, 0])
	var pair: Dictionary = _gloves.call("by_design", String(glove[0]))
	var hands: Dictionary = ToonStyle.from_dict(style.to_dict()).call("gloves")
	if int(hands.get("id", -1)) != int(pair.get("id", 0)) or int(hands.get("main", -1)) != int(glove[1]):
		_fail("%s: the gloves are %s and should be %s" % [key, hands, glove])
	if not pair.is_empty():
		if int(hands.get("trim", -1)) != int(glove[2]):
			_fail("%s: the glove trim is %s and should be %d" % [key, hands.get("trim"), int(glove[2])])
		if (_gloves.call("files", String(glove[0])) as PackedStringArray).is_empty():
			bare[String(glove[0])] = true
	var worn: Dictionary = _looks.call("worn", key, {"hat": 101})
	var listed: Dictionary = row.get("worn", {})
	if worn.size() != listed.size():
		_fail("%s: wears %s and should wear %s" % [key, worn, listed])
	for slot: String in worn:
		var item: Dictionary = items.get(str(worn[slot]), {})
		if typeof(worn[slot]) != TYPE_INT or String(item.get("slot", "")) != slot:
			_fail("%s: %s is no %s" % [key, worn[slot], slot])
	var files: PackedStringArray = _looks.call("files", key)
	if files.is_empty() and (row.has("top") or row.has("bottom") or row.has("worn")):
		_fail("%s: lists no files to load ahead" % key)
	for path in files:
		if not ResourceLoader.exists(path):
			_fail("%s: %s is missing" % [key, path])
	# The caller may change what it gets.
	worn["hat"] = -1
	if int((_looks.call("worn", key) as Dictionary).get("hat", 0)) == -1:
		_fail("%s: worn() hands out its own list and not a copy" % key)


## Somebody who isn't on the list keeps everything.
func _check_stranger() -> void:
	_went += 1
	var style := ToonStyle.new()
	style.glove_color = 5
	style.top_map = "res://assets/toons/clothes/catalog/desat_shirt_4.png"
	var before := style.to_dict()
	_looks.call("dress", style, "nobody.at.all")
	if style.to_dict() != before:
		_fail("somebody who isn't on the list got other clothes")
	if (_looks.call("worn", "nobody.at.all", {"hat": 110}) as Dictionary) != {"hat": 110}:
		_fail("somebody who isn't on the list lost their hat")
	if not (_looks.call("files", "nobody.at.all") as PackedStringArray).is_empty():
		_fail("somebody who isn't on the list has files")


func _check_keys(npcs: Dictionary) -> void:
	_went += 1
	if String(_looks.call("resistance_key", "Al E. Bye")) != "resistance.al_e_bye":
		_fail("Al E. Bye has the wrong key")
	var officers: Dictionary = (load("res://scenes/interiors/toon_hq.gd") as GDScript).get_script_constant_map()["_OFFICERS"]
	for zone: int in officers:
		for index in (officers[zone] as Array).size():
			var key := String(_looks.call("officer_key", zone, index))
			if not npcs.has(key):
				_fail("officer %d of zone %d is %s, and that isn't on the list" % [index, zone, key])
	for key in _keys_in_the_game():
		_went += 1
		if not npcs.has(key) and not key in _CAME_DRESSED:
			_fail("%s stands somewhere in the game and isn't on the list" % key)


## The key every place asks with, apart from the officers' keys.
func _keys_in_the_game() -> PackedStringArray:
	var found := PackedStringArray()
	var fishermen := load("res://scenes/playgrounds/fishermen.gd") as GDScript
	for file: String in fishermen.get_script_constant_map()["_CREW"]:
		found.append(String(fishermen.call("look_key", file)))
	var planners := load("res://scenes/playgrounds/party_people.gd") as GDScript
	for file: String in planners.get_script_constant_map()["_CREW"]:
		for side: String in ["left", "right"]:
			found.append(String(planners.call("look_key", file, side)))
	for file: String in (load("res://scenes/streets/street_clerk.gd") as GDScript).get_script_constant_map()["_CREW"]:
		found.append("street_clerk." + file.get_basename())
	for shop: String in ["gag_shop", "pet_shop"]:
		var clerks: Dictionary = (load("res://scenes/interiors/%s.gd" % shop) as GDScript).get_script_constant_map()["_CLERK_IDS"]
		for hood: int in clerks:
			for id: int in clerks[hood]:
				found.append(str(id))
	for id: int in (load("res://scenes/interiors/kart_shop.gd") as GDScript).get_script_constant_map()["_CLERK_IDS"]:
		found.append(str(id))
	var sites: Dictionary = (load("res://scenes/resistance/resistance.gd") as GDScript).get_script_constant_map()["_SITES"]
	for site: String in sites:
		for row: Array in sites[site]["crew"]:
			found.append(String(_looks.call("resistance_key", String(row[2]))))
	var shops := _json("res://assets/interiors/shops/shops.json")
	for zone: String in shops:
		for keeper: Dictionary in shops[zone].get("npcs", []):
			found.append(str(int(keeper.get("id", 0))))
	found.append_array(["2001", "2002", "2005", "2018", "2019", "2020", "20000", "tutorial.harry", "guild.quill", "guild.patty"])
	return found


## An actor who was somebody else before must not keep their hat.
func _check_reused(npcs: Dictionary) -> void:
	_went += 1
	var dressed := ""
	var bare := ""
	for key: String in npcs:
		var row: Dictionary = npcs[key]
		if row.has("worn") and dressed == "":
			dressed = key
		elif not row.has("worn") and bare == "":
			bare = key
	var actor := (load("res://scenes/toons/toon_actor.gd") as GDScript).new() as Node3D
	actor.set("load_extra_clips", false)
	root.add_child(actor)
	for key: String in [dressed, bare]:
		if key == "":
			continue
		_looks.call("show", actor, ToonStyle.new(), key)
		var on: Dictionary = actor.get_meta("accessories", {})
		if on != (_looks.call("worn", key) as Dictionary):
			_fail("%s has %s on" % [key, on])
	if not actor.find_children("catalog_*", "", true, false).is_empty():
		_fail("%s wears nothing extra, but something is still there" % bare)
	actor.free()


func _check_places() -> void:
	var missing: PackedStringArray = []
	for place: String in _PLACES:
		_went += 1
		var path := "res://scenes/" + place
		if not FileAccess.file_exists(path):
			_fail("%s is gone. Take it off the list in this check" % place)
		elif not _uses(place) and not (_PLACES[place] != "" and _uses(_PLACES[place])):
			missing.append(place)
	print("%d of %d scripts that show an NPC ask npc_looks.gd" % [_PLACES.size() - missing.size(), _PLACES.size()])
	for place in missing:
		_fail("%s shows an NPC in the old clothes: it does not use npc_looks.gd" % place)
	# A new script with a Toon in it has to be on one of the two lists.
	for path in _scripts("res://scenes"):
		var place := path.trim_prefix("res://scenes/")
		if _PLACES.has(place) or _OTHERS.has(place):
			continue
		var code := FileAccess.get_file_as_string(path)
		if code.contains("ToonActor.new()") or code.contains(".make_actor("):
			_fail("%s builds a Toon. Put it on one of the lists in this check" % place)


func _uses(place: String) -> bool:
	for line in FileAccess.get_file_as_string("res://scenes/" + place).split("\n"):
		if line.contains(_ASKS) and not line.strip_edges().begins_with("#"):
			return true
	return false


func _scripts(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	for called in DirAccess.get_files_at(folder):
		if called.ends_with(".gd"):
			found.append(folder.path_join(called))
	for called in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(called)))
	return found
