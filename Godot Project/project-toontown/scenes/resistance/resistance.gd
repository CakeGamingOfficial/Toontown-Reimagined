extends RefCounted

## Puts the Toon Resistance where it belongs: Lord Lowden Clear's booth in Toon
## Hall, and an outpost at each Cog HQ with its leader, two Rangers, a gag seller,
## and a third Ranger with a stall that takes Sprockets. The original game has none
## of these. No Cog path comes near them, so each one is a safe place to stop. The
## models come from tools/resistance.

const _TOON := preload("res://scenes/resistance/resistance_toon.gd")
const _BUILDER := preload("res://scenes/resistance/stall_builder.gd")
const _MODELS := "res://assets/resistance/"
const _GAGS := "res://assets/battle/gags/"
const _OFFICE := "res://assets/buildings/field_office/"
const _FONT := "res://assets/toons/fonts/ImpressBT.ttf"
const _CREAM := Color(1.0, 0.95, 0.8)
const _INK := Color(0.2, 0.12, 0.1)
const _RED := Color(0.86, 0.16, 0.13)
const _NO_INK := Color(1.0, 1.0, 1.0, 0.0)
const _NAME := "ToonResistance"

## By scene file. "at" and "yaw" place the model. Each toon is where they stand
## on it, how far they turn from straight ahead, and their look in the order
## resistance_toon.gd takes it. A sign is its words, place, tilt, size and colors.
## The rows that start with "shop" are the Sprocket stall: its box is its size and
## middle, front is how far out its counter ends, gear is where the Sprocket hangs,
## and goods are the model, which part of it, the place and the size. Each ranger
## stays on one line, because tools/npc_looks/build.py reads them.
const _SITES: Dictionary = {
	"toon_hall.tscn": {
		"model": "booth", "at": Vector3(-21.0, 0.0, 20.0), "yaw": 133.6,
		"crew": [
			[Vector3(0.0, 2.05, 3.9), 0.0, "Lord Lowden Clear", "dss", "ms", "m", "m", 2, "clear", "navy_shorts", {"hat": 110, "glasses": 220}],
		],
		"signs": [],
	},
	"sellbot_courtyard.tscn": {
		"model": "sellbot", "at": Vector3(12.0, -19.6, 40.0), "yaw": -24.0,
		"crew": [
			[Vector3(-2.6, 0.3, 6.4), 0.0, "Noah Sale", "dll", "ls", "l", "m", 18, "sellL", "navy_shorts", {"hat": 140}],
			[Vector3(-7.0, 0.3, 4.4), 14.0, "Rusty Hinges", "bss", "ms", "s", "m", 9, "sell", "khaki_shorts", {"hat": 155}],
			[Vector3(3.6, 0.3, 5.0), -14.0, "Sue Pervise", "csl", "ld", "m", "f", 23, "sell", "khaki_skirt", {"glasses": 207, "hat": 107}],
		],
		"signs": [["NO SALE!", Vector3(-16.65, 6.72, 7.88), Vector3(0.0, 14.0, -7.0), 90, _RED, _NO_INK]],
		"stand": "gs_sell", "stand_at": Vector3(22.5, 0.05, 12.0), "stand_yaw": -14.0,
		"seller": [Vector3(-6.6, 0.0, 3.2), 0.0, "Clerk Rhea Bate", "rsl", "sd", "m", "f", 24, "sellC", "sellC_skirt", {"hat": 169, "glasses": 201}],
		"stand_sign": ["GAG SHOP", Vector3(0.0, 7.7, 4.45), Vector3(0.0, 0.0, -4.0), 74, _CREAM, _INK],
		"gags": [["creampie", Vector3(-3.2, 3.8, 0.6), 1.5], ["bikehorn", Vector3(-1.2, 3.8, 0.9), 1.7], ["seashell", Vector3(0.6, 3.8, 0.8), 1.3], ["flowerpot", Vector3(2.2, 3.8, 0.0), 1.7], ["fruitpie", Vector3(3.7, 3.8, 0.6), 1.5]],
		"shop": "sp_sell", "shop_at": Vector3(-29.0, 0.0, 29.0), "shop_yaw": 165.0, "shop_front": 4.52,
		"shop_box": [Vector3(13.71, 12.0, 8.42), Vector3(0.10, 6.0, 0.31)], "shop_gear": Vector3(6.45, 7.49, 2.9),
		"shop_sign": ["SPROCKET SHOP", Vector3(0.0, 11.78, 1.12), Vector3(0.0, 0.0, 1.5), 74, _CREAM, _INK],
		"shop_goods": [["field_maze_cabinet", "", Vector3(-3.0, 3.8, 1.2), 2.4], ["sellbot/penthouse_props", "prop1", Vector3(2.6, 3.8, 1.4), 2.4]],
		"ranger": [Vector3(-9.0, 0.0, 2.0), 14.0, "Marge Inn", "ssl", "ld", "s", "f", 16, "sellS", "sellS_skirt", {"hat": 135, "glasses": 204, "shoes": 416}],
	},
	"cashbot_trainyard.tscn": {
		"model": "cashbot", "at": Vector3(-262.0, -63.3, 246.0), "yaw": 0.0,
		"crew": [
			[Vector3(0.0, 4.8, 3.2), 0.0, "Loosie Change", "sls", "sd", "m", "f", 1, "cashL", "navy_skirt", {"hat": 130, "backpack": 305}],
			[Vector3(-4.6, 4.8, 0.6), 14.0, "Penny Wise", "mss", "md", "l", "f", 8, "cash", "khaki_skirt", {"hat": 136, "glasses": 201}],
			[Vector3(4.8, 4.8, 1.6), -14.0, "Bill Fold", "fsl", "ms", "m", "m", 13, "cash", "khaki_shorts", {"hat": 158}],
		],
		"signs": [["LOOSE CHANGE", Vector3(1.65, 18.5, 7.35), Vector3(0.0, 0.0, -2.0), 106, _CREAM, _INK]],
		"stand": "gs_cash", "stand_at": Vector3(-25.0, 0.05, 12.5), "stand_yaw": 16.0,
		"seller": [Vector3(7.8, 0.0, 5.4), 0.0, "Clerk Dimes", "dsl", "ms", "s", "m", 10, "cashC", "cashC_shorts", {"hat": 137}],
		"stand_sign": ["GAG SHOP", Vector3(0.0, 8.6, -0.1), Vector3.ZERO, 74, _RED, _NO_INK],
		"gags": [["creampie", Vector3(-3.0, 2.9, 3.1), 1.5], ["fruitpie", Vector3(-1.0, 2.9, 3.1), 1.5], ["birthday-cake", Vector3(1.0, 2.9, 3.1), 1.5], ["tart", Vector3(3.0, 2.9, 3.1), 1.4]],
		"shop": "sp_cash", "shop_at": Vector3(32.0, 0.0, 18.0), "shop_yaw": 30.0, "shop_front": 4.52,
		"shop_box": [Vector3(14.68, 12.0, 8.47), Vector3(-0.12, 6.0, 0.28)], "shop_gear": Vector3(6.45, 6.59, 3.0),
		"shop_sign": ["SPROCKET SHOP", Vector3(0.0, 11.64, 1.77), Vector3(0.0, 0.0, -2.6), 70, _CREAM, _INK],
		"shop_goods": [["cashbot/piggy_bank", "", Vector3(-3.0, 3.8, 1.8), 2.3], ["cashbot/giant_coin", "", Vector3(2.6, 3.8, 1.8), 2.0]],
		"ranger": [Vector3(-9.5, 0.0, 2.0), 14.0, "Robin Banks", "css", "sd", "l", "f", 26, "cashS", "cashS_skirt", {"hat": 174, "glasses": 216, "shoes": 409}],
	},
	"lawbot_courtyard.tscn": {
		# The empty corner behind the courthouse steps.
		"model": "lawbot", "at": Vector3(441.0, -68.4, -118.0), "yaw": -90.0,
		"crew": [
			[Vector3(0.4, 0.3, 4.6), 0.0, "Justin Case", "hls", "ms", "l", "m", 7, "lawL", "navy_shorts", {"hat": 102, "backpack": 313}],
			[Vector3(-4.6, 0.3, 1.6), 14.0, "Paige Turner", "rll", "md", "m", "f", 11, "law", "khaki_skirt", {"glasses": 208, "hat": 103}],
			[Vector3(4.6, 0.3, 1.0), -14.0, "Al E. Bye", "pls", "ss", "m", "m", 14, "law", "khaki_shorts", {"hat": 138, "glasses": 215}],
		],
		"signs": [],
		"stand": "gs_law", "stand_at": Vector3(-25.5, 0.05, 1.0), "stand_yaw": 14.0,
		"seller": [Vector3(-6.4, 0.0, 3.8), 0.0, "Clerk Dee Fence", "fll", "md", "l", "f", 19, "lawC", "lawC_skirt", {"glasses": 207, "hat": 130}],
		"stand_sign": ["GAG SHOP", Vector3(0.0, 11.6, -0.05), Vector3(0.0, 0.0, 3.0), 74, _CREAM, _INK],
		"gags": [["creampie", Vector3(-3.0, 3.7, 1.9), 1.5], ["squirting-flower", Vector3(-1.0, 3.7, 1.9), 1.5], ["whistle", Vector3(0.7, 3.7, 1.9), 1.3], ["fruitpie", Vector3(2.9, 3.7, 1.9), 1.5], ["bikehorn", Vector3(-4.3, 6.8, -0.4), 1.8], ["flowerpot", Vector3(4.3, 6.8, -0.4), 2.0], ["megaphone", Vector3(4.3, 3.7, -0.4), 2.0], ["magnet", Vector3(-4.3, 3.7, -0.4), 2.0]],
		"shop": "sp_law", "shop_at": Vector3(16.5, 0.0, 22.0), "shop_yaw": -84.0, "shop_front": 3.84,
		"shop_box": [Vector3(14.30, 12.0, 7.74), Vector3(0.0, 6.0, -0.03)], "shop_gear": Vector3(4.0, 5.29, 3.7),
		"shop_sign": ["SPROCKET SHOP", Vector3(0.0, 7.98, -0.23), Vector3(0.0, 0.0, 1.0), 46, _CREAM, _INK],
		"shop_goods": [["lawbot/wall_fan", "", Vector3(-3.0, 3.8, 2.0), 2.0], ["lawbot/eagle_nest", "", Vector3(0.6, 3.8, 2.1), 2.4]],
		"ranger": [Vector3(9.0, 0.0, 2.0), -14.0, "Barry Stir", "wss", "ls", "m", "m", 0, "lawS", "lawS_shorts", {"glasses": 203, "shoes": 448}],
	},
	"bossbot_country_club.tscn": {
		"model": "bossbot", "at": Vector3(-62.0, 0.0, 70.0), "yaw": 25.0,
		"crew": [
			[Vector3(0.0, 0.4, 7.4), 0.0, "Birdie Fore", "fls", "md", "m", "f", 10, "bossL", "navy_skirt", {"hat": 117}],
			[Vector3(-2.9, 0.3, 3.0), 14.0, "Chip Shott", "bsl", "ls", "s", "m", 19, "boss", "khaki_shorts", {"hat": 161}],
			[Vector3(3.0, 0.3, 2.0), -14.0, "Sandy Trapp", "cls", "md", "m", "f", 7, "boss", "khaki_skirt", {"hat": 129}],
		],
		"signs": [["KEEP OFF\nTHE SAND", Vector3(17.95, 6.15, 8.35), Vector3(0.0, 0.0, 5.0), 58, _CREAM, _INK]],
		"stand": "gs_boss", "stand_at": Vector3(-22.0, 0.05, 17.0), "stand_yaw": 24.0,
		"seller": [Vector3(7.6, 0.0, 3.0), 0.0, "Clerk Mulligan", "sll", "ls", "s", "m", 9, "bossC", "bossC_shorts", {"hat": 128}],
		"stand_sign": ["GAG SHOP", Vector3(0.0, 12.0, 2.75), Vector3(0.0, 0.0, -3.0), 74, _CREAM, _INK],
		"gags": [["creampie", Vector3(-4.0, 4.0, 1.2), 1.5], ["fruitpie", Vector3(-2.4, 4.0, 1.4), 1.3], ["bottle", Vector3(-1.0, 4.0, 0.6), 2.0], ["bugle", Vector3(0.6, 4.0, 1.2), 1.8], ["anvil", Vector3(-2.8, 4.0, -1.0), 2.0]],
		"shop": "sp_boss", "shop_at": Vector3(28.0, 0.0, 18.0), "shop_yaw": -24.0, "shop_front": 4.08,
		"shop_box": [Vector3(14.42, 12.0, 8.36), Vector3(-0.02, 6.0, -0.10)], "shop_gear": Vector3(6.3, 7.09, 3.7),
		"shop_sign": ["SPROCKET SHOP", Vector3(0.0, 11.79, 2.02), Vector3(0.0, 0.0, -2.6), 70, _CREAM, _INK],
		"shop_goods": [["bossbot/cheese_wheel", "", Vector3(-2.6, 3.8, 2.8), 2.0], ["bossbot/penthouse_props", "prop1", Vector3(2.4, 3.8, 2.8), 2.6]],
		"ranger": [Vector3(-9.0, 0.0, 2.0), 14.0, "Ty Kuhn", "dss", "ss", "s", "m", 22, "bossS", "bossS_shorts", {"hat": 120, "shoes": 429}],
	},
	"protobot_yard.tscn": {
		"model": "protobot", "at": Vector3(146.0, 0.0, -4.0), "yaw": -90.0,
		"crew": [
			[Vector3(-0.4, 0.6, 7.4), 0.0, "Tess Tube", "mls", "ms", "m", "f", 17, "protoL", "navy_shorts", {"glasses": 201, "backpack": 317}],
			[Vector3(-6.6, 0.6, 0.5), 14.0, "Mal Function", "sss", "ms", "s", "m", 24, "proto", "khaki_shorts", {"hat": 134}],
			[Vector3(4.6, 0.6, 2.2), -14.0, "Polly Graff", "hss", "ld", "m", "f", 16, "proto", "khaki_skirt", {"glasses": 222, "hat": 106}],
		],
		"signs": [["DEFECTIVE", Vector3(2.15, 15.0, 12.1), Vector3(0.0, 0.0, -5.0), 190, _RED, _NO_INK]],
		"stand": "gs_proto", "stand_at": Vector3(25.0, 0.05, 9.0), "stand_yaw": -18.0,
		"seller": [Vector3(6.6, 0.0, 3.4), 0.0, "Clerk Fizzle", "pls", "ms", "m", "m", 22, "protoC", "protoC_shorts", {"hat": 125}],
		"stand_sign": ["GAG SHOP", Vector3(0.0, 1.9, 3.3), Vector3(0.0, 0.0, -2.0), 44, _CREAM, _INK],
		"gags": [["fruitpie", Vector3(-1.6, 3.9, 2.4), 1.4], ["aoogah", Vector3(0.2, 3.9, 2.4), 1.4], ["glass", Vector3(1.6, 3.9, 2.4), 1.3], ["magnet", Vector3(3.2, 3.9, 2.4), 1.6]],
		"shop": "sp_proto", "shop_at": Vector3(-29.0, 0.0, 20.5), "shop_yaw": 0.0, "shop_front": 4.25,
		"shop_box": [Vector3(13.21, 12.0, 7.93), Vector3(-0.10, 6.0, 0.29)], "shop_gear": Vector3(-6.6, 5.49, 3.8),
		"shop_sign": ["SPROCKET SHOP", Vector3(0.0, 11.84, 3.32), Vector3(0.0, 0.0, 1.5), 64, _CREAM, _INK],
		"shop_goods": [["protobot/wrong_button", "", Vector3(-2.8, 3.8, 0.8), 1.9], ["protobot/gravity_coil", "", Vector3(2.8, 3.8, 0.6), 2.8]],
		"ranger": [Vector3(9.0, 0.0, 2.0), -14.0, "Patton Pending", "fsl", "ls", "l", "m", 10, "protoS", "protoS_shorts", {"hat": 156, "glasses": 205, "shoes": 437}],
	},
	"pipeline_pass.tscn": {
		# Behind the broom closet. There is only room for the gag stand.
		"model": "", "at": Vector3(105.0, 0.05, -210.0), "yaw": 0.0,
		"crew": [
			[Vector3(-12.5, 0.0, 3.0), -40.0, "Doug Tunnels", "bls", "ms", "s", "m", 5, "sell", "khaki_shorts", {"hat": 134, "backpack": 305}],
			[Vector3(12.5, 0.0, 1.0), 50.0, "Wanda Off", "hsl", "md", "l", "f", 12, "sell", "khaki_skirt", {"hat": 106, "glasses": 204}],
			[Vector3(-15.0, 0.0, -8.0), -60.0, "Cole Mines", "pss", "ss", "s", "m", 17, "sell", "khaki_shorts", {"hat": 138, "backpack": 313}],
		],
		"signs": [["TOON RESISTANCE", Vector3(-19.4, 11.0, 0.0), Vector3(0.0, 90.0, 0.0), 130, _CREAM, _INK]],
		"stand": "gs_sell", "stand_at": Vector3(1.0, 0.0, -8.6), "stand_yaw": 0.0,
		"seller": [Vector3(-6.6, 0.0, 3.2), 0.0, "Clerk Mina Shaft", "fls", "md", "m", "f", 20, "sellC", "sellC_skirt", {"hat": 125}],
		"stand_sign": ["GAG SHOP", Vector3(0.0, 7.7, 4.45), Vector3(0.0, 0.0, -4.0), 74, _CREAM, _INK],
		"gags": [["creampie", Vector3(-3.2, 3.8, 0.6), 1.5], ["bikehorn", Vector3(-1.2, 3.8, 0.9), 1.7], ["glass", Vector3(0.6, 3.8, 0.8), 1.3], ["flowerpot", Vector3(2.2, 3.8, 0.0), 1.7], ["fruitpie", Vector3(3.7, 3.8, 0.6), 1.5]],
	},
	"red_tape_row.tscn": {
		# Behind the supply closet, where the Cogs keep what they never hand out.
		"model": "", "at": Vector3(-85.0, 0.05, -200.0), "yaw": 0.0,
		"crew": [
			[Vector3(-12.5, 0.0, 3.0), -40.0, "Rhea Lentless", "rls", "ms", "m", "f", 9, "law", "khaki_skirt", {"glasses": 207, "backpack": 305}],
		],
		"signs": [["TOON RESISTANCE", Vector3(-19.4, 11.0, 0.0), Vector3(0.0, 90.0, 0.0), 130, _CREAM, _INK]],
		"stand": "gs_law", "stand_at": Vector3(1.0, 0.0, -8.6), "stand_yaw": 0.0,
		"seller": [Vector3(-6.6, 0.0, 3.2), 0.0, "Clerk Stan Pede", "hls", "ms", "m", "m", 15, "lawC", "lawC_shorts", {"hat": 130}],
		"stand_sign": ["GAG SHOP", Vector3(0.0, 11.6, -0.05), Vector3(0.0, 0.0, 3.0), 74, _CREAM, _INK],
		"gags": [["creampie", Vector3(-3.0, 3.7, 1.9), 1.5], ["squirting-flower", Vector3(-1.0, 3.7, 1.9), 1.5], ["whistle", Vector3(0.7, 3.7, 1.9), 1.3], ["fruitpie", Vector3(2.9, 3.7, 1.9), 1.5], ["bikehorn", Vector3(-4.3, 6.8, -0.4), 1.8], ["flowerpot", Vector3(4.3, 6.8, -0.4), 2.0], ["megaphone", Vector3(4.3, 3.7, -0.4), 2.0], ["magnet", Vector3(-4.3, 3.7, -0.4), 2.0]],
	},
	"hideout.tscn": {
		# Inside the Lost and Found. The leaders of the HQs take turns here.
		"model": "", "at": Vector3.ZERO, "yaw": 0.0,
		"crew": [
			[Vector3(15.0, 0.02, 44.0), 24.0, "Miss Placed", "dll", "md", "l", "f", 23, "boss", "khaki_skirt", {"hat": 134, "backpack": 305}],
		],
		"signs": [],
		"leader": [Vector3(0.0, 0.32, -24.0), 0.0],
		"stand": "", "stand_at": Vector3(66.0, 0.0, -10.0), "stand_yaw": -90.0,
		"seller": [Vector3(-7.0, 0.1, 10.4), 0.0, "Clerk Finn Ders", "sls", "ls", "m", "m", 16, "bossC", "bossC_shorts", {"glasses": 201}],
		"stand_sign": ["FRESH PIES DAILY", Vector3(0.0, 20.2, -2.1), Vector3.ZERO, 120, _CREAM, _INK],
		"gags": [["creampie", Vector3(-11.0, 3.15, 4.6), 2.0], ["bikehorn", Vector3(-7.2, 3.15, 4.4), 2.2], ["glass", Vector3(-3.6, 3.15, 4.6), 1.8], ["flowerpot", Vector3(0.0, 3.15, 4.0), 2.2], ["fruitpie", Vector3(3.6, 3.15, 4.6), 2.0], ["bugle", Vector3(7.4, 3.15, 4.4), 2.0], ["tart", Vector3(11.2, 3.15, 4.6), 1.6], ["birthday-cake", Vector3(-8.0, 11.1, -1.0), 3.4], ["megaphone", Vector3(0.0, 11.1, -1.0), 3.2], ["magnet", Vector3(8.0, 11.1, -1.0), 3.4]],
	},
}
## The leaders who take turns in the Hideout, by where the rest of their crew is.
const _TAKE_TURNS: Array[String] = ["sellbot_courtyard.tscn", "cashbot_trainyard.tscn", "lawbot_courtyard.tscn", "bossbot_country_club.tscn", "protobot_yard.tscn"]
const _A_DAY := 86400.0
## The stairs down into the Sellbot pit, from the edge nearest the HQ.
const _STAIRS_AT := Vector3(-17.0, 0.04, 5.2)


## Who stands at one HQ's outpost: the leader first, then the Rangers.
static func crew(yard: String) -> Array:
	return (_SITES[yard] as Dictionary)["crew"]


## Whose turn it is in the Hideout. It goes by the server's day, so everybody meets the same one.
static func leader_today() -> Array:
	return crew(_TAKE_TURNS[int(ToonNet.now() / _A_DAY) % _TAKE_TURNS.size()])[0]


static func place(host: Node) -> void:
	if host == null or Engine.is_editor_hint() or host.get_node_or_null(_NAME) != null:
		return
	var file := host.scene_file_path.get_file()
	if not _SITES.has(file):
		return
	var site: Dictionary = _SITES[file]
	var root := Node3D.new()
	root.name = _NAME
	host.add_child(root)
	var outpost := _model(root, String(site["model"]), site["at"] as Vector3, float(site["yaw"]))
	if outpost == null:
		return
	for sign_row: Array in site["signs"]:
		_sign(outpost, sign_row)
	for row: Array in site["crew"]:
		_stand(host, root, outpost, row, false)
	if site.has("leader"):
		_stand(host, root, outpost, (site["leader"] as Array) + leader_today().slice(2), false)
	if String(site["model"]) == "booth":
		_ribbon(outpost, "TOON RESISTANCE")
	if String(site["model"]) == "sellbot":
		_model(root, "ramp", _STAIRS_AT, 0.0)
	if site.has("shop"):
		_open_shop(host, root, outpost, site)
	if not site.has("stand"):
		return
	var stall := _model(root, String(site["stand"]), outpost.to_global(site["stand_at"] as Vector3), float(site["yaw"]) + float(site["stand_yaw"]))
	if stall == null:
		return
	_sign(stall, site["stand_sign"] as Array)
	for gag_row: Array in site["gags"]:
		_gag(stall, String(gag_row[0]), gag_row[1] as Vector3, float(gag_row[2]))
	_stand(host, root, stall, site["seller"] as Array, true)


## The stall where a Ranger trades for Sprockets. Its model has nothing solid in it, so a box goes round
## it. The rest goes up once the Toon is here.
static func _open_shop(host: Node, root: Node3D, outpost: Node3D, site: Dictionary) -> void:
	var stall := Node3D.new()
	stall.name = "SprocketStall"
	root.add_child(stall)
	stall.global_position = outpost.to_global(site["shop_at"] as Vector3)
	stall.rotation_degrees.y = float(site["yaw"]) + float(site["shop_yaw"])
	var body := StaticBody3D.new()
	body.name = "Counter"
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = (site["shop_box"] as Array)[0] as Vector3
	shape.shape = box
	shape.position = (site["shop_box"] as Array)[1] as Vector3
	body.add_child(shape)
	stall.add_child(body)
	var builder := _BUILDER.new()
	builder.files = [_MODELS + String(site["shop"]) + ".glb", _OFFICE + "sprocket.glb"]
	builder.parts = [
		func() -> void: _model(stall, String(site["shop"]), stall.global_position, 0.0),
		func() -> void: _hang(stall, site),
	]
	for row: Array in site["shop_goods"]:
		builder.files.append(_OFFICE + String(row[0]) + ".glb")
		builder.parts.append(func() -> void: _shelve(stall, _prop(_OFFICE + String(row[0]) + ".glb", String(row[1])), row[2] as Vector3, float(row[3])))
	var ranger: Array = site["ranger"]
	builder.files.append_array(_TOON.files(ranger.slice(2)))
	builder.parts.append(func() -> void: _stand(host, root, stall, ranger, false).call("keep_shop", String(site["model"]), stall, float(site["shop_front"])))
	root.add_child(builder)


## The words on the sign, and the Sprocket on its hook.
static func _hang(stall: Node3D, site: Dictionary) -> void:
	_sign(stall, site["shop_sign"] as Array)
	var gear := _prop(_OFFICE + "sprocket.glb")
	if gear != null:
		stall.add_child(gear)
		gear.position = site["shop_gear"] as Vector3


static func _model(root: Node3D, model: String, at: Vector3, yaw: float) -> Node3D:
	if model == "":
		var spot := Node3D.new()
		root.add_child(spot)
		spot.global_position = at
		spot.rotation_degrees.y = yaw
		return spot
	var packed := load(_MODELS + model + ".glb") as PackedScene
	if packed == null:
		push_error("The Resistance model %s is missing" % model)
		return null
	var node := packed.instantiate() as Node3D
	root.add_child(node)
	node.global_position = at
	node.rotation_degrees.y = yaw
	for item: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := (item as MeshInstance3D).mesh
		(item as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index in mesh.get_surface_count():
			var paint := mesh.surface_get_material(index) as BaseMaterial3D
			if paint != null:
				# The shading is painted into the corners of the model.
				paint.vertex_color_use_as_albedo = true
				paint.vertex_color_is_srgb = true
	return node


static func _stand(host: Node, root: Node3D, place_on: Node3D, row: Array, seller: bool) -> StaticBody3D:
	var body := _TOON.new() as StaticBody3D
	body.name = String(row[2]).replace(" ", "").replace(".", "")
	body.set_meta("host", host)
	root.add_child(body)
	body.global_position = place_on.to_global(row[0] as Vector3)
	body.call("dress", row.slice(2), place_on.global_rotation_degrees.y + 180.0 + float(row[1]), seller)
	return body


static func _sign(on: Node3D, row: Array) -> Label3D:
	var words := Label3D.new()
	words.text = String(row[0])
	words.font = load(_FONT) as Font
	words.font_size = int(row[3])
	words.pixel_size = 0.016
	words.outline_size = 18
	words.modulate = row[4] as Color
	words.outline_modulate = row[5] as Color
	words.double_sided = false
	on.add_child(words)
	words.position = row[1] as Vector3
	words.rotation_degrees = row[2] as Vector3
	return words


## The booth's sign is a waving ribbon, so each letter sits on it by itself.
static func _ribbon(booth: Node3D, text: String) -> void:
	const PX := 0.0134
	var font := load(_FONT) as Font
	var hold := Node3D.new()
	hold.name = "Ribbon"
	booth.add_child(hold)
	hold.position = Vector3(0.0, 14.0, 7.55)
	hold.rotation_degrees.x = -8.0
	var total := 0.0
	for letter in text:
		total += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x * PX
	var x := -total * 0.5
	for letter in text:
		var wide := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x * PX
		var at := x + wide * 0.5
		x += wide
		var tile := Node3D.new()
		hold.add_child(tile)
		tile.position = Vector3(at, 0.45 * sin(at * 0.42), -0.02 * at * at)
		tile.rotation = Vector3(0.0, atan(0.04 * at), atan(0.19 * cos(at * 0.42)))
		_sign(tile, [letter, Vector3(0.0, 0.0, 0.1), Vector3.ZERO, 86, _CREAM, _INK])


## One of the game's own gags on a shelf, standing on its base at the size asked for.
static func _gag(stall: Node3D, gag: String, at: Vector3, tall: float) -> void:
	_shelve(stall, _prop(_GAGS + gag + ".glb"), at, tall)


## A model from another part of the game. With part, only that one thing out of it.
static func _prop(path: String, part := "") -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var whole := packed.instantiate() as Node3D
	if part == "":
		return whole
	var piece := whole.find_child(part, true, false) as Node3D
	if piece != null:
		piece.owner = null
		piece.get_parent().remove_child(piece)
	whole.free()
	return piece


static func _shelve(stall: Node3D, prop: Node3D, at: Vector3, tall: float) -> void:
	if prop == null:
		return
	var hold := Node3D.new()
	stall.add_child(hold)
	hold.add_child(prop)
	var box := AABB()
	var found := false
	for item: Node in hold.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var space := hold.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = box.merge(space) if found else space
		found = true
	if not found:
		hold.queue_free()
		return
	var middle := box.get_center()
	prop.position -= Vector3(middle.x, box.position.y, middle.z)
	hold.scale = Vector3.ONE * (tall / maxf(box.get_longest_axis_size(), 0.001))
	hold.position = at
	hold.rotation_degrees.y = 15.0
