extends RefCounted

## The buildings of the taskline's mini-bosses. Each one is a shop on a street that a boss
## has moved into. The shop itself stays, and the Cogs never take it over. Behind the front
## door is a waiting room, and a lift there goes to the room where the fight is.
##
## building_runs.gd runs the visit, the same way it runs a Cog building with two floors.

const GROUNDBREAKER := "groundbreaker"
const METRONOME := "metronome"
## hood_tier is a reward tier of the playground, so the building is only dressed up once
## that playground's taskline is there. lane is the part of the taskline the boss ends.
## lift is the elevator in both rooms. It has to be the size of the usual one.
## more_hp is health on top of its level, for one Toon and for each friend.
const PLACES: Dictionary = {
	GROUNDBREAKER: {
		"slug": "oak_street", "block": 15, "zone": 5300, "shop": 5815, "hood_tier": 7, "lane": "dg.finale",
		"title": "Breaking Ground Realty", "street": "Oak Street", "track": "s",
		"boss": {"code": "gh", "name": "The Groundbreaker", "level": 7, "outfit": "groundbreaker"},
		"crew": Vector2i(4, 5),
		"rooms": {
			"lobby": "res://assets/buildings/boss/groundbreaker_office.glb",
			"office": "res://assets/buildings/boss/groundbreaker_dig.glb",
		},
		"lift": "res://assets/buildings/boss/groundbreaker_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/groundbreaker.glb", "res://assets/buildings/boss/trench.glb", "res://assets/buildings/boss/mud.glb",
			"res://assets/buildings/boss/groundbreaker_ball.glb", "res://assets/buildings/boss/groundbreaker.ogg",
		],
		"front": "res://assets/buildings/boss/groundbreaker_site.glb",
		"win": [
			"res://assets/buildings/boss/ink.glb", "res://assets/buildings/boss/stamp.glb", "res://assets/buildings/boss/crack.glb",
			"res://assets/buildings/boss/flowers.glb", "res://assets/buildings/boss/flowers.glb", "res://assets/buildings/boss/flowers.glb",
			"res://assets/buildings/boss/flowers.glb", "res://assets/buildings/boss/flowers.glb", "res://assets/buildings/boss/flowers.glb",
		],
		"music": "res://assets/buildings/boss/groundbreaker.ogg",
		"locked": "The door is locked. A sign says: \"Go away! Signed, the Groundbreaker.\"",
		"lost": "The Groundbreaker is still digging. You can try again.",
	},
	METRONOME: {
		"slug": "tenor_terrace", "block": 20, "zone": 4300, "shop": 4820, "hood_tier": 8, "lane": "mm.finale",
		"title": "Metronome Studios", "street": "Tenor Terrace", "track": "p",
		"boss": {"code": "cl", "name": "The Metronome", "level": 8, "outfit": "metronome", "more_hp": Vector2i(20, 70)},
		"crew": Vector2i(5, 6),
		"rooms": {
			"lobby": "res://assets/buildings/boss/metronome_lobby.glb",
			"office": "res://assets/buildings/boss/metronome_studio.glb",
		},
		"lift": "res://assets/buildings/boss/metronome_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/metronome.glb", "res://assets/cogs/heads/metronome_arm.glb", "res://assets/buildings/boss/loud_speaker.glb",
			"res://assets/buildings/boss/loud_note.glb", "res://assets/buildings/boss/metronome.ogg",
		],
		"front": "res://assets/buildings/boss/metronome_front.glb",
		"win": [
			"res://assets/buildings/boss/tape_reel.glb", "res://assets/buildings/boss/tape_reel_mint.glb", "res://assets/buildings/boss/off_beat_sign.glb",
			"res://assets/buildings/boss/laugh_ha.glb", "res://assets/buildings/boss/laugh_hee.glb", "res://assets/buildings/boss/laugh_ho.glb",
			"res://assets/buildings/boss/laugh_ha.glb", "res://assets/buildings/boss/laugh_hee.glb", "res://assets/buildings/boss/laugh_ho.glb",
			"res://assets/buildings/boss/laugh_ha.glb", "res://assets/buildings/boss/laugh_hee.glb", "res://assets/buildings/boss/laugh_ho.glb",
		],
		"music": "res://assets/buildings/boss/metronome.ogg",
		"locked": "The door is locked. A sign says: \"Quiet! Recording! Signed, the Metronome.\"",
		"lost": "The Metronome is still recording. You can try again.",
	},
}
## The waiting room is this far from its middle to either door.
const LOBBY_HALF := 16.0
## Visits at the same time each get their own rooms, this far above the last.
const _APART := 70.0
const _SPOTS := 8


static func at(slug: String, block: int) -> String:
	for id: String in PLACES:
		if String(PLACES[id]["slug"]) == slug and int(PLACES[id]["block"]) == block:
			return id
	return ""


static func for_shop(shop_zone: int) -> String:
	for id: String in PLACES:
		if int(PLACES[id]["shop"]) == shop_zone:
			return id
	return ""


static func of(id: String) -> Dictionary:
	return PLACES.get(id, {})


## The shops on a street without the ones a boss lives in, so no Cog building lands there.
static func free_blocks(slug: String, blocks: Array) -> Array:
	return blocks.filter(func(item: Variant) -> bool: return not item is Dictionary or at(slug, int((item as Dictionary).get("block", 0))) == "")


static func lift(run: Dictionary) -> Vector3:
	if String(run.get("place", "")) == "":
		return Vector3.ZERO
	return Vector3(0.0, _APART * float(1 + posmod(int(run.get("spot", 0)), _SPOTS)), 0.0)
