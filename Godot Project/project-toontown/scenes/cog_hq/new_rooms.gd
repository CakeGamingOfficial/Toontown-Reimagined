extends RefCounted

## The rooms that were not in the original game, by number. mint_maker.gd and the others
## join them to the old hallways as if they had always been there.

const _FOLDER := "res://scenes/cog_hq/new_rooms/"
## Every number from here up is a new room.
const FIRST := 1000

const _FILES: Dictionary[int, String] = {
	1001: "coin_roll.gd",
	1002: "rolling_press.gd",
	1003: "balance_hall.gd",
	1004: "pump_room.gd",
	1005: "filing_cabinets.gd",
	1006: "the_lineup.gd",
	1007: "the_courtroom.gd",
	1008: "master_lasers.gd",
	1009: "windmill_walk.gd",
	1010: "lily_pads.gd",
	1011: "spotlight_green.gd",
	1012: "mirror_room.gd",
	1013: "tall_grass.gd",
	1014: "clockwork_climb.gd",
	1015: "live_floor.gd",
	1016: "body_racks.gd",
}
## The one new room every run of a building has.
const SIGNATURE: Dictionary[int, int] = {
	10500: 1009,
	10600: 1010,
	10700: 1011,
	10800: 1013,
	12500: 1001,
	12600: 1002,
	12700: 1003,
	12800: 1012,
	13300: 1005,
	13400: 1006,
	13500: 1007,
	13600: 1008,
}


static func is_new(id: int) -> bool:
	return _FILES.has(id)


static func path(id: int) -> String:
	return _FOLDER + _FILES[id]


## What a room's script says about itself.
static func facts(id: int) -> Dictionary:
	return (load(path(id)) as GDScript).get_script_constant_map()


## How many rows of Cogs a room has.
static func rows(id: int) -> int:
	return int(facts(id).get("ROWS", 0)) if is_new(id) else 0


static func make(id: int, version: int) -> Node3D:
	var room := (load(path(id)) as GDScript).new() as Node3D
	room.set("version", version)
	return room
