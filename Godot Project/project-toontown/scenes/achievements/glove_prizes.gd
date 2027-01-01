extends RefCounted

## The ten pairs of gloves that a goal gives. Each one goes with an achievement, the "earn" of
## its row in glove_book.gd, and a Toon gets the pair when they have that achievement.
##
## Nothing is written down about who was paid. `settle` looks at what the Toon has earned and
## what is in the wardrobe, so a Toon who reached a goal long ago gets their gloves too, and a
## game that closed at a bad moment sorts itself out.

const _LIST := preload("res://scenes/achievements/achievements.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
## What each goal counts, for the Wardrobe. A goal that is only done once has nothing to count.
const _WORDS: Dictionary[String, String] = {
	"gag_all": "%d of %d gag tracks",
	"fish_all": "%d of %d kinds of fish",
	"golf_20": "Level %d of %d",
	"race_20": "Level %d of %d",
	"garden_all": "%d of %d kinds of flowers",
	"visit_all": "%d of %d playgrounds",
	"laff_max": "%d of %d Laff",
	"gallery_all": "%d of %d departments",
}
## The Wardrobe asks for every pair at once, and all of them are answered from one reading.
const _FRESH_MSEC := 3000

## How many goals the Toon had reached the last time, so nothing happens until there is a new one.
static var _reached := -1
static var _reached_by := 0
static var _known := {}
static var _known_by := 0
static var _known_at := 0


## Gives the Toon being played every pair whose goal is reached and that they do not have, and
## gives back the new ones. It is safe to call again and again.
static func settle() -> Array[Dictionary]:
	var given: Array[Dictionary] = []
	var av_id := ToonRoster.avatar_id()
	if av_id <= 0:
		return given
	var owed: Array[Dictionary] = []
	for row: Dictionary in _GLOVE_BOOK.all():
		if String(row["from"]) == "goal" and _LIST.earned(String(row["earn"])) > 0:
			owed.append(_GLOVE_BOOK.item(int(row["id"])))
	if av_id == _reached_by and owed.size() == _reached:
		return given
	_reached_by = av_id
	_reached = owed.size()
	# The closet leaves out what the Toon has already, and saves once for all of them.
	return CatalogCloset.earn_all(owed)


## How far along the Toon being played is, such as "37 of 50 Daily, 4 of 10 Weekly". Empty for
## a pair that no goal gives, and for a goal that is only done once.
static func progress(id: int) -> String:
	var pair := _GLOVE_BOOK.by_id(id)
	if String(pair.get("from", "")) != "goal":
		return ""
	var goal := String(pair["earn"])
	if goal == "tasks_all":
		var known := _facts()
		return "%d of %d Daily, %d of %d Weekly" % [
			mini(int(known.get("did:task_daily", 0)), _LIST.DAILIES), _LIST.DAILIES,
			mini(int(known.get("did:task_weekly", 0)), _LIST.WEEKLIES), _LIST.WEEKLIES]
	if not _WORDS.has(goal):
		return ""
	var row := _LIST.by_id(goal)
	return "" if row.is_empty() else _WORDS[goal] % [_LIST.have(row, _facts()), int(row["goal"])]


## The achievement that gives a pair, or nothing.
static func goal_of(id: int) -> String:
	return String(_GLOVE_BOOK.by_id(id).get("earn", ""))


static func _facts() -> Dictionary:
	var now := Time.get_ticks_msec()
	var av_id := ToonRoster.avatar_id()
	if _known.is_empty() or av_id != _known_by or now - _known_at > _FRESH_MSEC:
		_known = _LIST.facts(ToonTasks.live(), ToonLoadout.in_play()) if av_id > 0 else {}
		_known_by = av_id
		_known_at = now
	return _known
