extends RefCounted

## Rain, fog and snow. Which place has what is worked out from the game's shared clock and the
## place alone, so everyone in the same place sees the same weather and nothing has to be sent.
## Every playground shares its weather with its streets. weather_show.gd draws it, and
## day_cycle.gd turns the sky and the air gray.

const _DISPLAY := preload("res://scenes/shticker/display_settings.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")

## Seconds before a place may change its weather, and how long a change takes.
const SPELL := 600.0
const _CHANGE := 50.0
## How likely rain, fog and snow are in each place. The rest of the time it is clear.
const _ODDS: Dictionary[int, Array] = {
	1000: [0.2, 0.2, 0.0],
	2000: [0.16, 0.05, 0.0],
	3000: [0.0, 0.08, 0.42],
	4000: [0.16, 0.06, 0.0],
	5000: [0.24, 0.05, 0.0],
	6000: [0.16, 0.12, 0.0],
	7000: [0.18, 0.1, 0.0],
	9000: [0.1, 0.24, 0.0],
	16000: [0.14, 0.06, 0.0],
	17000: [0.1, 0.08, 0.0],
	19000: [0.16, 0.12, 0.0],
}

## ~weather puts one of these here.
static var forced := ""

static var _paths: Dictionary[String, int] = {}


## What it is doing in a scene: "kind" is "", "rain", "fog" or "snow", and "much" goes from 0 to 1.
static func over(host: Node3D) -> Dictionary:
	if forced != "":
		return {"kind": "" if forced == "clear" else forced, "much": 0.0 if forced == "clear" else 1.0}
	# Nobody should have to race in the fog.
	if not _DISPLAY.weather_on() or host.has_meta("night_town"):
		return {"kind": "", "much": 0.0}
	var path := host.scene_file_path
	if not _paths.has(path):
		_paths[path] = 16000 if _PLACES.is_estate(path) else _PLACES.hood_of(_PLACES.hood_for_scene(path))
	return at(_paths[path], ToonNet.now())


static func at(hood: int, clock: float) -> Dictionary:
	var spell := int(floor(clock / SPELL))
	var since := clock - spell * SPELL
	var now := _roll(hood, spell)
	var kind := String(now["kind"])
	if kind == "":
		return now
	var much := float(now["much"])
	var before := _roll(hood, spell - 1)
	var after := _roll(hood, spell + 1)
	var from := float(before["much"]) if before["kind"] == kind else 0.0
	var part := smoothstep(0.0, _CHANGE, since)
	if after["kind"] != kind:
		part = minf(part, smoothstep(SPELL, SPELL - _CHANGE, since))
		if since > SPELL * 0.5:
			from = 0.0
	return {"kind": kind, "much": lerpf(from, much, part)}


static func _roll(hood: int, spell: int) -> Dictionary:
	if not _ODDS.has(hood):
		return {"kind": "", "much": 0.0}
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("%d in %d" % [spell, hood])
	var pick := dice.randf()
	var odds := _ODDS[hood]
	var kinds: Array[String] = ["rain", "fog", "snow"]
	for index: int in 3:
		pick -= float(odds[index])
		if pick < 0.0:
			var kind := kinds[index]
			# It snows all over Toontown in December.
			if kind == "rain" and int(Time.get_date_dict_from_unix_time(int(spell * SPELL))["month"]) == 12:
				kind = "snow"
			return {"kind": kind, "much": dice.randf_range(0.5, 1.0)}
	return {"kind": "", "much": 0.0}
