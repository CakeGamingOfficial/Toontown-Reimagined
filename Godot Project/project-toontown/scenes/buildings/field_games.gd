extends RefCounted
## Which minigame each department's Field Office has. Sellbot's maze came first and its server
## half is in building_runs.gd. The others each have a rules file with begin() and take().

const _CLIENTS := {
	"s": "res://scenes/buildings/field_maze.gd",
	"m": "res://scenes/buildings/field_coins.gd",
	"l": "res://scenes/buildings/field_flight.gd",
	"c": "res://scenes/buildings/field_ladder.gd",
	"p": "res://scenes/buildings/field_trials.gd",
}
const _SERVERS := {
	"m": "res://scenes/buildings/field_coins_rules.gd",
	"l": "res://scenes/buildings/field_flight_rules.gd",
	"c": "res://scenes/buildings/field_ladder_rules.gd",
	"p": "res://scenes/buildings/field_trials_rules.gd",
}


## The part each player runs. They all have the same functions: see cog_building.gd.
static func client(track: String) -> GDScript:
	return load(String(_CLIENTS.get(track, _CLIENTS["s"]))) as GDScript


## The server's part, or null for Sellbot.
static func rules(track: String) -> GDScript:
	return load(String(_SERVERS[track])) as GDScript if _SERVERS.has(track) else null
