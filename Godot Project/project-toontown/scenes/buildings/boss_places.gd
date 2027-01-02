extends RefCounted

## The buildings of the taskline's mini-bosses. Each one is a shop on a street that a boss
## has moved into. The shop itself stays, and the Cogs never take it over. Behind the front
## door is a waiting room, and a lift there goes to the room where the fight is.
##
## building_runs.gd runs the visit, the same way it runs a Cog building with two floors.

## The Cog Strongholds are visited the same way, but are not part of any playground's taskline.
const _DEEP := preload("res://scenes/cog_nation/deep_offices.gd")
const GROUNDBREAKER := "groundbreaker"
const METRONOME := "metronome"
const CRITIC := "critic"
const AUDITOR := "night_auditor"
const LAWBOT := "abominable_lawbot"
const MANAGER := "branch_manager"
const MASTERMIND := "mastermind"
## What the Cog Gallery calls them, without its "boss_", where that is not the same.
const _IN_GALLERY: Dictionary = {AUDITOR: "auditor", LAWBOT: "abominable", MANAGER: "branch", BLANKET: "blanket", PRESSURE: "pressure", SWEEP: "sweep", LOCKOUT: "lockout"}
const BLANKET := "wet_blanket"
## The Pressure Point is in Cog Nation, behind a door of Pipeline Pass that says DRAIN & GAIN. See
## steam_door.gd.
const PRESSURE := "pressure_point"
## The Clean Sweep is on the same street, behind the door that says SLUSH FUND. See dust_up.gd.
const SWEEP := "clean_sweep"
## The Lockout is on that street as well, behind the door that says UNDERGROUND ASSETS. See lockdown.gd.
const LOCKOUT := "lockout"
## The Wet Blanket is not on a street. The way to him is a ladder in Toon Hall, and only for Toons
## who are at that ToonTask. See attic_hatch.gd.
const HALL := "toon_hall"
## hood_tier is a reward tier of the playground, so the building is only dressed up once
## that playground's taskline is there. lane is the part of the taskline the boss ends.
## lift is the elevator in both rooms. It has to be the size of the usual one.
## more_hp is health on top of its level, for one Toon and for each friend.
## home is for a boss with a building of its own, which is there before the taskline is.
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
		"slug": "alto_avenue", "block": 49, "zone": 4100, "shop": 4649, "hood_tier": 8, "lane": "mm.finale",
		"title": "Metronome Studios", "street": "Alto Avenue", "track": "p",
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
	CRITIC: {
		"slug": "tenor_terrace", "block": 20, "zone": 4300, "shop": 4820, "hood_tier": 8, "lane": "mm.critic",
		"title": "The Tough Crowd Theater", "street": "Tenor Terrace", "track": "l",
		"boss": {"code": "bw", "name": "The Critic", "level": 9, "outfit": "critic", "more_hp": Vector2i(-35, 95)},
		"crew": Vector2i(1, 7),
		"rooms": {
			"lobby": "res://assets/buildings/boss/critic_lobby.glb",
			"office": "res://assets/buildings/boss/critic_theater.glb",
		},
		"lift": "res://assets/buildings/boss/critic_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/critic.glb", "res://assets/buildings/boss/critic_star.glb", "res://assets/buildings/boss/critic_pen.glb",
			"res://assets/buildings/boss/critic_review.glb", "res://assets/buildings/boss/critic_gavel.glb", "res://assets/buildings/boss/critic_block.glb",
			"res://assets/buildings/boss/critic_paddle_1.glb", "res://assets/buildings/boss/critic_paddle_2.glb", "res://assets/buildings/boss/critic_paddle_3.glb",
			"res://assets/buildings/boss/critic_paddle_4.glb", "res://assets/buildings/boss/critic_paddle_5.glb", "res://assets/buildings/boss/critic.ogg",
		],
		"front": "res://assets/buildings/boss/critic_front.glb",
		"win": [
			"res://assets/buildings/boss/critic_banner.glb",
			"res://assets/buildings/boss/critic_star.glb", "res://assets/buildings/boss/critic_star.glb", "res://assets/buildings/boss/critic_star.glb",
			"res://assets/buildings/boss/critic_star.glb", "res://assets/buildings/boss/critic_star.glb",
			"res://assets/buildings/boss/critic_rose.glb", "res://assets/buildings/boss/critic_rose.glb", "res://assets/buildings/boss/critic_rose.glb",
			"res://assets/buildings/boss/critic_rose.glb", "res://assets/buildings/boss/critic_rose.glb", "res://assets/buildings/boss/critic_rose.glb",
			"res://assets/buildings/boss/critic_rose.glb", "res://assets/buildings/boss/critic_rose.glb", "res://assets/buildings/boss/critic_rose.glb",
		],
		"music": "res://assets/buildings/boss/critic.ogg",
		"locked": "The door is locked. A sign says: \"Sold out! You wouldn't like it. Signed, the Critic.\"",
		"lost": "The Critic didn't like the show. You can try again from the first act.",
	},
	AUDITOR: {
		"slug": "sleep_street", "block": 9, "zone": 9300, "shop": 9809, "hood_tier": 11, "lane": "dl.finale",
		"title": "Rest Assured Insurance", "street": "Sleep Street", "track": "m",
		"boss": {"code": "ls", "name": "The Night Auditor", "level": 10, "outfit": "night_auditor", "more_hp": Vector2i(0, 90)},
		"crew": Vector2i(5, 7),
		"rooms": {
			"lobby": "res://assets/buildings/boss/auditor_lobby.glb",
			"office": "res://assets/buildings/boss/auditor_counting.glb",
		},
		"lift": "res://assets/buildings/boss/auditor_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/night_auditor.glb", "res://assets/buildings/boss/auditor_bill.glb", "res://assets/buildings/boss/auditor_switch.glb",
			"res://assets/buildings/boss/auditor_lever.glb", "res://assets/buildings/boss/auditor_fence.glb", "res://assets/buildings/boss/auditor.ogg",
		],
		"front": "res://assets/buildings/boss/auditor_front.glb",
		"win": [
			"res://assets/buildings/boss/auditor_banner.glb", "res://assets/buildings/boss/auditor_clock.glb", "res://assets/buildings/boss/auditor_ledger.glb",
			"res://assets/buildings/boss/blueprint_piece.glb", "res://assets/buildings/boss/auditor_pens.glb",
			"res://assets/buildings/boss/auditor_sheep.glb", "res://assets/buildings/boss/auditor_sheep.glb", "res://assets/buildings/boss/auditor_sheep.glb",
			"res://assets/buildings/boss/auditor_z.glb", "res://assets/buildings/boss/auditor_z.glb", "res://assets/buildings/boss/auditor_z.glb", "res://assets/buildings/boss/auditor_z.glb",
			"res://assets/buildings/boss/auditor_z.glb", "res://assets/buildings/boss/auditor_z.glb", "res://assets/buildings/boss/auditor_z.glb",
		],
		"music": "res://assets/buildings/boss/auditor.ogg",
		"locked": "The door is locked. A sign says: \"Do not disturb! Counting! Signed, the Night Auditor.\"",
		"lost": "The Night Auditor is still counting. You can try again.",
	},
	LAWBOT: {
		"slug": "sleet_street", "block": 17, "zone": 3200, "shop": 3717, "hood_tier": 14, "lane": "br.finale",
		"title": "Juneau What I Mean?", "street": "Sleet Street", "track": "l",
		"boss": {"code": "bw", "name": "The Abominable Lawbot", "level": 11, "outfit": "abominable_lawbot", "more_hp": Vector2i(0, 100)},
		"crew": Vector2i(6, 8),
		"rooms": {
			"lobby": "res://assets/buildings/boss/abominable_lobby.glb",
			"office": "res://assets/buildings/boss/abominable_court.glb",
		},
		"lift": "res://assets/buildings/boss/abominable_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/abominable_lawbot.glb", "res://assets/buildings/boss/abominable_gavel.glb", "res://assets/buildings/boss/abominable_snowball.glb",
			"res://assets/buildings/boss/abominable.ogg",
		],
		"front": "res://assets/buildings/boss/abominable_front.glb",
		"win": [
			"res://assets/buildings/boss/abominable_banner.glb", "res://assets/buildings/boss/abominable_bark.glb",
			"res://assets/buildings/boss/abominable_gavel_top.glb", "res://assets/buildings/boss/abominable_gavel_grip.glb",
			"res://assets/buildings/boss/abominable_block.glb", "res://assets/buildings/boss/abominable_block.glb", "res://assets/buildings/boss/abominable_block.glb",
			"res://assets/buildings/boss/abominable_joke_0.glb", "res://assets/buildings/boss/abominable_joke_1.glb", "res://assets/buildings/boss/abominable_joke_2.glb",
			"res://assets/buildings/boss/abominable_joke_3.glb", "res://assets/buildings/boss/abominable_joke_4.glb", "res://assets/buildings/boss/abominable_joke_5.glb",
			"res://assets/buildings/boss/abominable_flake.glb", "res://assets/buildings/boss/abominable_flake.glb", "res://assets/buildings/boss/abominable_flake.glb", "res://assets/buildings/boss/abominable_flake.glb", "res://assets/buildings/boss/abominable_flake.glb", "res://assets/buildings/boss/abominable_flake.glb",
		],
		"music": "res://assets/buildings/boss/abominable.ogg",
		"locked": "The door is frozen shut. A sign says: \"Court is in session! No giggling!\"",
		"lost": "The Abominable Lawbot is still holding court. You can try again.",
	},
	MANAGER: {
		"slug": "pancake_pass", "block": 25, "zone": 19300, "shop": 19825, "hood_tier": 18, "lane": "aa.finale", "home": true,
		"title": "The Branch Office", "street": "Pancake Pass", "track": "c",
		"boss": {"code": "cr", "name": "The Branch Manager", "level": 11, "outfit": "branch_manager", "more_hp": Vector2i(20, 110)},
		"crew": Vector2i(7, 9),
		"rooms": {
			"lobby": "res://assets/buildings/boss/branch_lobby.glb",
			"office": "res://assets/buildings/boss/branch_deck.glb",
		},
		"lift": "res://assets/buildings/boss/branch_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/branch_manager.glb", "res://assets/buildings/boss/branch_saw.glb", "res://assets/buildings/boss/branch_timber.glb", "res://assets/buildings/boss/branch_chair.glb",
			"res://assets/buildings/boss/branch_note.glb", "res://assets/buildings/boss/branch_bird.glb", "res://assets/buildings/boss/branch_stump.glb", "res://assets/buildings/boss/branch_leaf.glb",
			"res://assets/buildings/boss/branch_limb_cut.glb", "res://assets/buildings/boss/branch_limb_left.glb", "res://assets/buildings/boss/branch.ogg",
		],
		"front": "",
		"win": [
			"res://assets/buildings/boss/branch_banner.glb", "res://assets/buildings/boss/branch_chair.glb", "res://assets/buildings/boss/branch_sprout.glb", "res://assets/buildings/boss/branch_bird.glb",
			"res://assets/buildings/boss/branch_piece.glb", "res://assets/buildings/boss/branch_case.glb", "res://assets/buildings/boss/branch_saw.glb",
			"res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb",
			"res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb", "res://assets/buildings/boss/branch_acorn.glb",
		],
		"music": "res://assets/buildings/boss/branch.ogg",
		"locked": "The door is locked. A sign says: \"By appointment only. (Don't.)\"",
		"lost": "The Branch Manager is still up in his tree. You can try again.",
	},
	MASTERMIND: {
		"slug": "pitchfork_place", "block": 37, "zone": 7300, "shop": 7837, "hood_tier": 50, "lane": "ff.finale", "home": true,
		"title": "The Think Tank Barn", "street": "Pitchfork Place", "track": "p",
		"boss": {"code": "mt", "name": "The Mastermind", "level": 12, "outfit": "mastermind", "size": 1.35, "more_hp": Vector2i(60, 150)},
		"crew": Vector2i(9, 11),
		"rooms": {
			"lobby": "res://assets/buildings/boss/mastermind_loft.glb",
			"office": "res://assets/buildings/boss/mastermind_cellar.glb",
		},
		"lift": "res://assets/buildings/boss/mastermind_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/mt.glb", "res://assets/buildings/boss/mastermind_crow.glb", "res://assets/buildings/boss/mastermind_crow_head.glb", "res://assets/buildings/boss/mastermind_tube.glb", "res://assets/buildings/boss/mastermind_glass.glb", "res://assets/buildings/boss/mastermind_shard.glb", "res://assets/buildings/boss/mastermind_cloud.glb", "res://assets/buildings/boss/mastermind_bolt.glb", "res://assets/buildings/boss/mastermind_plug.glb", "res://assets/buildings/boss/mastermind_kernel.glb", "res://assets/buildings/boss/mastermind_heap.glb", "res://assets/buildings/boss/mastermind_cob.glb",
			"res://assets/buildings/boss/mastermind_thought.png", "res://assets/buildings/boss/mastermind_zap.ogg", "res://assets/buildings/boss/mastermind_thunder.ogg", "res://assets/buildings/boss/mastermind_machine.ogg", "res://assets/buildings/boss/mastermind_popping.ogg", "res://assets/buildings/boss/mastermind_pop.ogg",
		],
		"front": "",
		"win": [
			"res://assets/buildings/boss/mastermind_banner.glb", "res://assets/buildings/boss/mastermind_piece.glb", "res://assets/buildings/boss/mastermind_crow_head.glb",
			"res://assets/buildings/boss/mastermind_bucket.glb", "res://assets/buildings/boss/mastermind_bucket.glb", "res://assets/buildings/boss/mastermind_bucket.glb", "res://assets/buildings/boss/mastermind_bucket.glb",
			"res://assets/buildings/boss/mastermind_heap.glb", "res://assets/buildings/boss/mastermind_heap.glb", "res://assets/buildings/boss/mastermind_heap.glb",
		],
		"music": "res://assets/buildings/boss/mastermind.ogg", "music_late": "res://assets/buildings/boss/mastermind_storm.ogg",
		"locked": "The door is locked. A sign says: \"I knew that you would try the door.\"",
		"lost": "The Mastermind is still down in his root cellar. You can try again.",
	},
	BLANKET: {
		"slug": "toon_hall", "block": 1, "zone": 2000, "shop": 0, "hood_tier": 4, "lane": "silly.meter", "home": true,
		"title": "The Attic", "street": "Toon Hall", "track": "c",
		"boss": {"code": "cr", "name": "The Wet Blanket", "level": 12, "outfit": "wet_blanket", "size": 1.2, "more_hp": Vector2i(60, 150)},
		"crew": Vector2i(8, 10),
		"rooms": {
			"lobby": "res://assets/buildings/boss/damp_landing.glb",
			"office": "res://assets/buildings/boss/damp_attic.glb",
		},
		"lift": "res://assets/buildings/boss/damp_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/wet_blanket.glb", "res://assets/buildings/boss/damp_bucket_full.glb", "res://assets/buildings/boss/damp_cloud.glb", "res://assets/buildings/boss/damp_puddle.glb",
			"res://assets/buildings/boss/damp_tub.glb", "res://assets/buildings/boss/damp_tub_empty.glb", "res://assets/buildings/boss/damp_drop.glb",
		],
		"front": "",
		"win": [
			"res://assets/buildings/boss/damp_banner.glb", "res://assets/buildings/boss/damp_plug.glb", "res://assets/buildings/boss/damp_duck.glb", "res://assets/buildings/boss/damp_fish.glb",
			"res://assets/buildings/boss/damp_bucket.glb", "res://assets/buildings/boss/damp_bucket.glb", "res://assets/buildings/boss/damp_bucket.glb",
			"res://assets/buildings/boss/damp_fish.glb", "res://assets/buildings/boss/damp_fish.glb", "res://assets/buildings/boss/damp_fish.glb",
			"res://assets/buildings/boss/damp_mop.glb", "res://assets/buildings/boss/damp_duck.glb", "res://assets/buildings/boss/damp_duck.glb",
		],
		"music": "res://assets/buildings/boss/damp.ogg",
		"locked": "The hatch is shut. A sign says: \"Closed. (It leaks.)\"",
		"lost": "The Wet Blanket is still up in the attic. You can try again.",
	},
	PRESSURE: {
		"slug": "pipeline_pass", "block": 32, "zone": 20100, "shop": -1, "hood_tier": 7, "lane": "chair.closet", "home": true,
		"title": "Drain & Gain", "street": "Pipeline Pass", "track": "m",
		"boss": {"code": "rb", "name": "The Pressure Point", "level": 13, "outfit": "pressure_point", "size": 1.2, "more_hp": Vector2i(80, 170)},
		"crew": Vector2i(9, 11), "waiting": 2,
		"rooms": {
			"lobby": "res://assets/cog_nation/steam_lobby.glb",
			"office": "res://assets/cog_nation/steam_office.glb",
		},
		"lift": "res://assets/cog_nation/steam_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/pressure_point.glb", "res://assets/cog_nation/steam_gauge.glb", "res://assets/cog_nation/steam_hat.glb",
			"res://assets/cog_nation/steam_hiss.ogg", "res://assets/cog_nation/steam_whistle.ogg", "res://assets/cog_nation/steam_flat.ogg", "res://assets/cog_nation/steam_late.ogg",
		],
		"front": "",
		"win": [
			"res://assets/cog_nation/steam_banner.glb", "res://assets/cog_nation/steam_rose.glb", "res://assets/cog_nation/steam_hat.glb", "res://assets/cog_nation/steam_key.glb",
			"res://assets/cog_nation/steam_umbrella.glb", "res://assets/cog_nation/steam_umbrella_b.glb", "res://assets/cog_nation/steam_umbrella.glb",
			"res://assets/cog_nation/steam_duck.glb", "res://assets/cog_nation/steam_duck.glb", "res://assets/cog_nation/steam_duck.glb", "res://assets/cog_nation/steam_duck.glb",
		],
		"music": "res://assets/cog_nation/steam.ogg", "music_late": "res://assets/cog_nation/steam_late.ogg",
		"locked": "The door is locked, and it's very warm. A sign says: \"Go away. I'm CALM.\"",
		"lost": "The Pressure Point is still down in his boiler room. You can try again.",
	},
	SWEEP: {
		"slug": "pipeline_pass", "block": 33, "zone": 20100, "shop": -1, "hood_tier": 7, "lane": "chair.closet", "home": true,
		"title": "Slush Fund", "street": "Pipeline Pass", "track": "c",
		"boss": {"code": "hh", "name": "The Clean Sweep", "level": 14, "outfit": "clean_sweep", "size": 1.28, "more_hp": Vector2i(80, 170)},
		"crew": Vector2i(10, 12), "waiting": 10,
		"rooms": {
			"lobby": "res://assets/cog_nation/sweep_lobby.glb",
			"office": "res://assets/cog_nation/sweep_office.glb",
		},
		"lift": "res://assets/cog_nation/sweep_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/clean_sweep.glb", "res://assets/cog_nation/sweep_vacuum.glb", "res://assets/cog_nation/sweep_broom_held.glb",
			"res://assets/cog_nation/sweep_broom_wide.glb", "res://assets/cog_nation/sweep_pile.glb", "res://assets/cog_nation/sweep_print.glb", "res://assets/cog_nation/sweep_fluff.glb",
			"res://assets/cog_nation/sweep_achoo.ogg", "res://assets/cog_nation/sweep_vacuum.ogg", "res://assets/cog_nation/sweep_late.ogg",
		],
		"front": "",
		"win": [
			"res://assets/cog_nation/sweep_banner.glb", "res://assets/cog_nation/sweep_vacuum.glb", "res://assets/cog_nation/sweep_key.glb",
			"res://assets/cog_nation/sweep_cushion.glb", "res://assets/cog_nation/sweep_cushion.glb", "res://assets/cog_nation/sweep_cushion.glb",
			"res://assets/cog_nation/sweep_book.glb", "res://assets/cog_nation/sweep_book.glb", "res://assets/cog_nation/sweep_book.glb", "res://assets/cog_nation/sweep_book.glb",
		],
		"music": "res://assets/cog_nation/sweep.ogg", "music_late": "res://assets/cog_nation/sweep_late.ogg",
		"locked": "The door is locked. A sign says: \"Floor is wet. Go around. All the way around.\"",
		"lost": "The Clean Sweep is still mopping up in there. You can try again.",
	},
	LOCKOUT: {
		"slug": "pipeline_pass", "block": 34, "zone": 20100, "shop": -1, "hood_tier": 7, "lane": "chair.closet", "home": true,
		"title": "Underground Assets", "street": "Pipeline Pass", "track": "l",
		"boss": {"code": "bw", "name": "The Lockout", "level": 15, "outfit": "lockout", "size": 1.28, "more_hp": Vector2i(80, 180)},
		"crew": Vector2i(11, 12), "waiting": 0,
		"rooms": {
			"lobby": "res://assets/cog_nation/lock_lobby.glb",
			"office": "res://assets/cog_nation/lock_office.glb",
		},
		"lift": "res://assets/cog_nation/lock_lift.glb",
		"ahead": [
			"res://assets/cogs/heads/lockout.glb", "res://assets/cog_nation/lock_keyring.glb", "res://assets/cog_nation/lock_padlock.glb", "res://assets/cog_nation/lock_padlock_open.glb",
			"res://assets/cog_nation/lock_chain.glb", "res://assets/cog_nation/lock_bolt.glb", "res://assets/cog_nation/lock_loop.glb",
			"res://assets/cog_nation/lock_click.ogg", "res://assets/cog_nation/lock_slam.ogg", "res://assets/cog_nation/lock_jingle.ogg", "res://assets/cog_nation/lock_pop.ogg",
			"res://assets/cog_nation/lock_creak.ogg", "res://assets/cog_nation/lock_swell.ogg", "res://assets/cog_nation/lock_late.ogg",
		],
		"front": "",
		"win": [
			"res://assets/cog_nation/lock_banner.glb", "res://assets/cog_nation/lock_key.glb", "res://assets/cog_nation/lock_mat.glb",
			"res://assets/cog_nation/lock_robot_1.glb", "res://assets/cog_nation/lock_robot_2.glb", "res://assets/cog_nation/lock_robot_3.glb",
			"res://assets/cog_nation/lock_pie.glb", "res://assets/cog_nation/lock_pie.glb", "res://assets/cog_nation/lock_pie.glb",
			"res://assets/cog_nation/lock_teddy.glb", "res://assets/cog_nation/lock_duck.glb", "res://assets/cog_nation/lock_disco.glb",
		],
		"music": "res://assets/cog_nation/lock.ogg", "music_late": "res://assets/cog_nation/lock_late.ogg",
		"locked": "The door has eleven padlocks. A note says: \"Back in 5 minutes. Lost key.\"",
		"lost": "The Lockout has locked up behind you. Twice. You can try again.",
	},
}
## The Critic's theater has three rows of eight seats on the right, each a step higher. The places are
## from the middle of the room, and the headings are where a Cog looks.
const SEATS := 24
const SEAT_FACES := 90.0
const DESK := Vector3(24.6, 4.0, -20.6)
const DESK_FACES := 130.0
## How long he takes to push himself up, and how fast he walks over after that.
const _GETS_UP := 0.8
const _STROLL := 5.6
const _FIRST_ROW := Vector3(20.8, 0.0, 29.2)
const _NEXT_ROW := Vector3(6.0, 2.2, 0.0)
## The waiting room is this far from its middle to either door.
const LOBBY_HALF := 16.0
## Visits at the same time each get their own rooms, this far above the last.
const _APART := 70.0
## Where the Branch Manager sits, on the deck, and where he stands once he has gotten up.
const CHAIR := Vector3(-27.2, 0.45, -23.8)
const CHAIR_STANDS := Vector3(-19.4, 0.45, -16.2)
const CHAIR_FACES := 229.0
## The Mastermind's scarecrow, and where he stands behind it.
const CROW := Vector3(10.0, 0.0, -25.0)
const CROW_STANDS := Vector3(10.9, 0.0, -28.2)
const CROW_FACES := 164.0
## The Pressure Point's furnace, the way it looks, and where he stands once he has popped out of it.
## The Lockout's vault is in the same place.
const FURNACE := Vector3(-25.0, 0.0, -20.0)
const FURNACE_TURN := 52.0
const FURNACE_STANDS := Vector3(-17.5, 0.0, -14.15)
const FURNACE_FACES := 232.0
## Where The Clean Sweep stops, right in front of the Toons.
const SWEEP_STANDS := Vector3(0.0, 0.0, 0.6)
const _SPOTS := 8


## Where a Cog sits in the theater. The seats of a row come in pairs.
## The way from his desk to his place in the line: up, down the steps behind the desk, around it,
## and across the floor.
static func _way_down(desk: Vector3, place: Vector3) -> Curve3D:
	var ground := desk.y - DESK.y
	var ahead := Vector3(-DESK.x, 0.0, -DESK.z).normalized()
	var side := Vector3(ahead.z, 0.0, -ahead.x)
	if side.z > 0.0:
		side = -side
	var spots: Array[Vector3] = [desk + Vector3.UP * 1.1, desk + side * 7.8, desk + side * 9.4 + ahead * 8.5, place]
	spots[1].y = ground + 1.0
	spots[2].y = ground
	var way := Curve3D.new()
	for index: int in spots.size():
		var turn := (spots[mini(index + 1, spots.size() - 1)] - spots[maxi(index - 1, 0)]) / 6.0
		turn.y = 0.0
		way.add_point(spots[index], -turn, turn)
	return way


static func leave_seconds(desk: Vector3, place: Vector3) -> float:
	return _GETS_UP + _way_down(desk, place).get_baked_length() / _STROLL


## Where he is on that way: [the spot, his turn, whether he is walking].
static func leave_desk(desk: Vector3, place: Vector3, faces: float, age: float) -> Array:
	var way := _way_down(desk, place)
	var long := way.get_baked_length()
	var gone := clampf((age - _GETS_UP) * _STROLL, 0.0, long)
	var from := deg_to_rad(DESK_FACES)
	if age < _GETS_UP:
		return [desk + Vector3.UP * 1.1 * smoothstep(0.0, _GETS_UP, age), from, false]
	var ahead := way.sample_baked(minf(gone + 0.6, long)) - way.sample_baked(maxf(gone - 0.6, 0.0))
	var turn := lerp_angle(from, atan2(-ahead.x, -ahead.z), smoothstep(0.0, 2.0, gone))
	return [way.sample_baked(gone), lerp_angle(turn, faces, smoothstep(long - 3.0, long, gone)), gone < long]


static func seat_at(seat: int) -> Vector3:
	var row := floori(seat / 8.0)
	var place := seat % 8
	var pair := floori(place / 2.0)
	return _FIRST_ROW + _NEXT_ROW * row - Vector3(0.0, 0.0, pair * 10.0 + (-2.39 if place % 2 == 0 else 2.39))


static func at(slug: String, block: int) -> String:
	for id: String in PLACES:
		if String(PLACES[id]["slug"]) == slug and int(PLACES[id]["block"]) == block:
			return id
	return _DEEP.at(slug, block) if _DEEP.has(slug) else ""


static func for_shop(shop_zone: int) -> String:
	for id: String in PLACES:
		if int(PLACES[id]["shop"]) == shop_zone:
			return id
	return ""


## The Cog Gallery's id of the boss who lives here. Any other id stays as it is.
static func gallery_id(id: String) -> String:
	return String(_IN_GALLERY.get(id, id))


## The building of a boss from the Cog Gallery, or nothing when he has none of his own.
static func place_of(in_gallery: String) -> String:
	for id: String in PLACES:
		if gallery_id(id) == in_gallery:
			return id
	return ""


static func of(id: String) -> Dictionary:
	return PLACES[id] if PLACES.has(id) else _DEEP.of(id)


## The shops on a street without the ones a boss lives in, so no Cog building lands there.
static func free_blocks(slug: String, blocks: Array) -> Array:
	return blocks.filter(func(item: Variant) -> bool: return not item is Dictionary or at(slug, int((item as Dictionary).get("block", 0))) == "")


## The extra jellybeans for beating a boss in Hard Mode. The later ones give more.
static func hard_beans(id: String) -> int:
	return 300 + 75 * maxi(PLACES.keys().find(id), 0)


static func lift(run: Dictionary) -> Vector3:
	if String(run.get("place", "")) == "":
		return Vector3.ZERO
	return Vector3(0.0, _APART * float(1 + posmod(int(run.get("spot", 0)), _SPOTS)), 0.0)
