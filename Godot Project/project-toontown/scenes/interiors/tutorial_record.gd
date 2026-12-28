extends RefCounted

## Remembers that someone on this computer has finished the Toontorial, and gives a toon
## who skips it everything the lesson hands out.

const _FILE := "user://toontorial.json"
const _FLUNKY_TASK := 101


static func note_finished() -> void:
	var file := FileAccess.open(_FILE, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"finished": true}))


## Toons made before this file existed count too, once they have reached a playground.
static func finished_before() -> bool:
	if FileAccess.file_exists(_FILE):
		var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FILE))
		if kept is Dictionary and bool((kept as Dictionary).get("finished", false)):
			return true
	for index in ToonRoster.SLOT_COUNT:
		if ToonRoster.get_slot(index) != null and ToonTasks.for_slot(index).in_playground:
			note_finished()
			return true
	return false


## The first ToonTask, the Shticker Book, SpeedChat, the Laff meter and the two gags.
static func grant(tasks: ToonTasks, loadout: ToonLoadout) -> void:
	tasks.assign(_FLUNKY_TASK)
	tasks.finish_active(_FLUNKY_TASK)
	tasks.grant_book()
	tasks.turn_in(_FLUNKY_TASK)
	tasks.grant_speedchat()
	loadout.set_gag(ToonLoadout.THROW, 0, 1, true)
	loadout.set_gag(ToonLoadout.SQUIRT, 0, 1, true)
	for track: int in [ToonLoadout.THROW, ToonLoadout.SQUIRT]:
		if loadout.experience_of(track) == 0:
			loadout.add_experience(track, 1)
	loadout.set_hp(loadout.max_hp, loadout.max_hp)
	loadout.save()
