extends RefCounted
## The five rooms Inflation can be played in, as tables. Places are measured from the middle
## of the vault: x to the east, z toward the elevator. The walls Toons, coins, balls and Cogs
## meet are worked out from the same rows that build the models, so they always agree.

const FIRST := 1
const LAST := 5

const _VAULT := "res://assets/buildings/field_office/cashbot/penthouse_props.glb"
const _ROOM_ART := "res://assets/buildings/field_office/cashbot/vault_room_cash_room.jpg"
const _TILE := "res://assets/catalog/surfaces/flooring_tile_neutral.png"
const _CARPET := "res://assets/catalog/surfaces/flooring_carpetA_neutral.png"
const _PLANKS := "res://assets/catalog/surfaces/floor_wood_neutral.png"
const _PARQUET := "res://assets/catalog/surfaces/floor_woodtile_neutral.png"
const _PANELS := "res://assets/catalog/surfaces/wainscotings_neutral.png"
const _MARBLE := "res://assets/cog_hq/cashbot_lobby_7.png"
const _COPPER := "res://assets/cog_hq/cashbot_lobby_0.png"
const _RIVETS := "res://assets/cog_hq/mint/hd/room_0_1.png"
const _STONE := "res://assets/cog_hq/cashbot_trainyard_4.png"
const _COINS := "res://assets/buildings/field_office/cashbot/giant_coin_giant_coin.jpg"
## The face of the vault's own coin.
const _FACE := Rect2(0.02, 0.02, 0.84, 0.84)
## One plain cream tile of the vault's own floor.
const _CREAM := Rect2(0.383, 0.355, 0.06, 0.06)

const GOLD := Color("f0b429")

## Things that stand about: file, the part of it ("" for all, "flat" lies down), scale, and half
## of what it takes up. No half means nobody can bump into it.
const THINGS: Dictionary = {
	"cash": ["res://assets/cog_hq/mint/mintProduct_12600.glb", "", 0.8, Vector2(3.2, 2.7)],
	"bars": ["res://assets/cog_hq/mint/mintProduct_12700.glb", "", 0.85, Vector2(3.4, 2.4)],
	"gold": [_VAULT, "prop1", 0.8, Vector2(3.0, 2.4)],
	"ticker": [_VAULT, "prop2", 0.9, Vector2(1.6, 1.6)],
	"safe": [_VAULT, "prop3", 0.85, Vector2(2.6, 1.9)],
	"bag": ["res://assets/interiors/bank/props/money_bag.glb", "", 0.8, Vector2(2.0, 1.6)],
	"shelf_bars": ["res://assets/cog_hq/mint/mintShelf_12700.glb", "", 0.55, Vector2(5.0, 1.8)],
	"shelf_cash": ["res://assets/cog_hq/mint/mintShelf_12600.glb", "", 0.55, Vector2(5.0, 1.8)],
	"shelf_bags": ["res://assets/cog_hq/mint/mintShelf_12500.glb", "", 0.55, Vector2(5.0, 1.8)],
	"register": ["res://assets/interiors/bank/props/cash_register.glb", "", 0.4, Vector2(2.1, 1.8)],
	"black_safe": ["res://assets/cog_hq/cfo_safe.glb", "", 0.55, Vector2(2.3, 2.3)],
	"desk": ["res://assets/estate/furniture/desk_only_wo_phone.glb", "", 1.35, Vector2(2.8, 1.8)],
	"stack": ["res://assets/interiors/bank/props/money_stack.glb", "", 0.8, Vector2.ZERO],
	"note": ["res://assets/battle/props/10dollar.glb", "flat", 2.2, Vector2.ZERO],
}

## Half as thick, how high, whether it can be seen through, how far its top sticks out.
const WALLS: Dictionary = {
	"wall": [0.8, 5.0, false],
	"counter": [1.1, 3.0, false],
	"bars": [0.5, 6.2, true],
	"rack": [1.7, 4.4, false],
}

## walls: [kind, x, z, x, z], from the middle of one end to the middle of the other.
## machines: [x, z, 1 to print toward the east or -1 toward the west]. pigs: [x, z, turn].
## props: [thing, x, z, turn, how high up]. homes: where each Money Bags walks about.
## floors: the last zone that covers a place wins. rects are x, z, wide, deep.
const LAYOUTS: Dictionary = {
	1: {
		"name": "The Vault Bays",
		"walls": [
			["wall", -17, -49.4, -17, -38], ["wall", -17, -26, -17, -12], ["wall", 17, -49.4, 17, -38], ["wall", 17, -26, 17, -12],
			["wall", -17, 12, -17, 26], ["wall", -17, 38, -17, 49.4], ["wall", 17, 12, 17, 26], ["wall", 17, 38, 17, 49.4],
			["wall", -22, -12, -16.2, -12], ["wall", -49.4, -12, -30, -12], ["wall", 16.2, -12, 22, -12], ["wall", 30, -12, 49.4, -12],
			["wall", -22, 12, -16.2, 12], ["wall", -49.4, 12, -30, 12], ["wall", 16.2, 12, 22, 12], ["wall", 30, 12, 49.4, 12],
			# A nook at the back of each bay.
			["wall", -36.5, -49.4, -36.5, -40.6], ["wall", 36.5, -49.4, 36.5, -40.6], ["wall", -36.5, 40.6, -36.5, 49.4], ["wall", 36.5, 40.6, 36.5, 49.4],
		],
		"machines": [[-3.1, 0, -1], [3.1, 0, 1]],
		"spots": [Vector2(-12.5, -7.5), Vector2(-12.5, 0), Vector2(-12.5, 7.5), Vector2(12.5, -7.5), Vector2(12.5, 0), Vector2(12.5, 7.5)],
		"slots": [Vector2(-49.2, -27), Vector2(49.2, -27), Vector2(-49.2, 27), Vector2(49.2, 27)],
		"homes": [Rect2(-39, -36, 16, 17), Rect2(23, -36, 16, 17), Rect2(-39, 19, 16, 17), Rect2(23, 19, 16, 17)],
		"pigs": [[-45.5, 0, 90], [45.5, 0, -90], [-12.6, -45.5, 0], [12.6, -45.5, 0]],
		"holes": [Vector2(-41, -41), Vector2(41, 41), Vector2(41, -41), Vector2(-41, 41)],
		"loop": [Vector2(12, 7.8), Vector2(12, -7.8), Vector2(-12, -7.8), Vector2(-12, 7.8)],
		"wall_look": "boxes",
		"shell": Color("ffffff"),
		"floors": [
			{"art": _ROOM_ART, "region": _CREAM, "inks": [Color("3f9a66"), Color("fff4d6")], "check": 2, "tiles": 4.0},
			{"art": _CARPET, "inks": [Color("1f6b46"), Color("1b6240")], "check": 2, "tiles": 2.0, "rects": [[-48, -48, 30, 34], [18, -48, 30, 34], [-48, 14, 30, 34], [18, 14, 30, 34]]},
			{"art": _COINS, "region": _FACE, "inks": [Color("d9b878")], "tiles": 2.0, "rects": [[-10, -8, 20, 16], [-38, -36, 10, 12], [28, -36, 10, 12], [-38, 24, 10, 12], [28, 24, 10, 12]]},
		],
		"lines": [
			[-46, -46, -20, -46, 0.5, GOLD], [-20, -46, -20, -15, 0.5, GOLD], [-20, -15, -46, -15, 0.5, GOLD], [-46, -15, -46, -46, 0.5, GOLD],
			[20, -46, 46, -46, 0.5, GOLD], [46, -46, 46, -15, 0.5, GOLD], [46, -15, 20, -15, 0.5, GOLD], [20, -15, 20, -46, 0.5, GOLD],
			[-46, 15, -20, 15, 0.5, GOLD], [-20, 15, -20, 46, 0.5, GOLD], [-20, 46, -46, 46, 0.5, GOLD], [-46, 46, -46, 15, 0.5, GOLD],
			[20, 15, 46, 15, 0.5, GOLD], [46, 15, 46, 46, 0.5, GOLD], [46, 46, 20, 46, 0.5, GOLD], [20, 46, 20, 15, 0.5, GOLD],
			[-38, -36, -28, -36, 0.5, GOLD], [-28, -36, -28, -24, 0.5, GOLD], [-28, -24, -38, -24, 0.5, GOLD], [-38, -24, -38, -36, 0.5, GOLD],
			[-38, 24, -28, 24, 0.5, GOLD], [-28, 24, -28, 36, 0.5, GOLD], [-28, 36, -38, 36, 0.5, GOLD], [-38, 36, -38, 24, 0.5, GOLD],
			[28, -36, 38, -36, 0.5, GOLD], [38, -36, 38, -24, 0.5, GOLD], [38, -24, 28, -24, 0.5, GOLD], [28, -24, 28, -36, 0.5, GOLD],
			[28, 24, 38, 24, 0.5, GOLD], [38, 24, 38, 36, 0.5, GOLD], [38, 36, 28, 36, 0.5, GOLD], [28, 36, 28, 24, 0.5, GOLD],
			[-10, -8, 10, -8, 0.5, GOLD], [10, -8, 10, 8, 0.5, GOLD], [10, 8, -10, 8, 0.5, GOLD], [-10, 8, -10, -8, 0.5, GOLD],
		],
		"lamps": [[-33, -31, 25], [33, -31, 25], [-33, 31, 25], [33, 31, 25], [0, 0, 24], [0, -36, 22], [0, 34, 22], [-36, 0, 17], [36, 0, 17]],
		"dark": 0.74,
		"props": [
			["shelf_cash", -30, -47.2, 0], ["safe", -22.5, -46.6, 0], ["shelf_bars", 30, -47.2, 0], ["safe", 21.2, -46.6, 0],
			["gold", -46.4, -16, 90], ["bag", 46.2, -15.2, 0], ["cash", -46.3, 16.2, 90], ["gold", 46.4, 16, -90],
			["bag", -21.2, 45.8, 200], ["bag", 36, 9.4, 10], ["cash", 22, 45.2, 0], ["bars", -37, 8.6, 0], ["bag", -36, -9.4, 0], ["bars", 37, -8.6, 180],
			["ticker", -14, 42, 0], ["ticker", 14, 42, 0],
			["note", -8, 26, 30], ["note", 6, 20, -50], ["note", -5, -28, 100], ["note", 30, -8, 20], ["note", -28, 6, 70], ["note", 24, 32, 10], ["note", -36, -24, -25],
			["shelf_cash", 43.9, 9.2, 180], ["gold", -43.3, -8.6, 0], ["safe", -43.7, 9.1, 180], ["bag", 47.3, -9.4, 0], ["safe", -31.2, 47.2, 180], ["bag", 29.1, 47.5, 180], ["safe", -14, 46.7, 90],
			["bag", 14.3, 20, -90], ["bag", -14.3, 18.8, 90], ["safe", -47.2, 36.6, 90], ["bag", 14.3, -18.4, -90], ["bag", 14.3, 45.9, -90], ["note", -43, -27.3, 72], ["note", 41.4, -16, 71],
			["note", -29.5, -19.9, 25], ["note", 15.4, 30.5, 276], ["note", 30.3, -18.4, 248], ["note", -7.8, -31.3, 62], ["note", 24.7, -23.8, 324], ["note", -6.4, -24.3, 190], ["note", 26.8, 17.2, 23],
			["note", -6.2, 24.9, 259], ["note", 14.9, -33.7, 114], ["note", -34, -5.4, 327], ["note", -44.2, -4.3, 90], ["note", 38.6, 20, 297], ["note", 41.4, 41.4, 202], ["note", 17.9, 36.1, 310],
			["note", -34.5, -14.5, 198], ["note", 13.2, 5.6, 232], ["note", -13.9, 24.3, 313], ["note", 7.8, -27.1, 112], ["note", -4.9, -13.4, 89], ["note", -8.4, -42.8, 351], ["note", -25.3, -30.9, 329],
			["note", -2.6, 12, 93], ["note", 35.4, -24.2, 116], ["note", 25.3, 7.5, 156],
		],
	},
	2: {
		"name": "The Teller Hall",
		"walls": [
			["counter", -49.4, 15, -28, 15], ["counter", -16, 15, -6, 15], ["counter", 6, 15, 16, 15], ["counter", 28, 15, 49.4, 15],
			["wall", -49.4, -15, -35, -15], ["wall", -23, -15, -6, -15], ["wall", 6, -15, 23, -15], ["wall", 35, -15, 49.4, -15],
			["wall", -13, -49.4, -13, -15.8], ["wall", 13, -49.4, 13, -15.8],
			["wall", -13, 34, -13, 49.4], ["wall", 13, 34, 13, 49.4], ["wall", -31, 40.6, -31, 49.4], ["wall", 31, 40.6, 31, 49.4],
			["counter", 0, -5, 0, 5],
		],
		"machines": [[-27, 0, 1], [27, 0, -1]],
		"spots": [Vector2(-15, -8), Vector2(-15, 0), Vector2(-15, 8), Vector2(15, -8), Vector2(15, 0), Vector2(15, 8)],
		"slots": [Vector2(-49.2, -28), Vector2(49.2, -28), Vector2(-49.2, 28), Vector2(49.2, 28)],
		"homes": [Rect2(-39, -36, 19, 14), Rect2(20, -36, 19, 14), Rect2(-39, 22, 19, 14), Rect2(20, 22, 19, 14)],
		"pigs": [[-45.5, 0, 90], [45.5, 0, -90], [-9.4, -26, 90], [9.4, -26, -90]],
		"holes": [Vector2(-41, -42), Vector2(41, 42), Vector2(41, -42), Vector2(-41, 42)],
		"loop": [Vector2(8, 9), Vector2(8, -9), Vector2(-8, -9), Vector2(-8, 9)],
		"wall_look": "wood",
		"shell": Color("fff0d8"),
		"floors": [
			{"art": _TILE, "inks": [Color("fbeecb"), Color("f1dfb4")], "check": 4, "tiles": 4.0},
			{"art": _CARPET, "inks": [Color("a3262f"), Color("972129")], "check": 2, "tiles": 2.0, "rects": [[-6, -50, 12, 100], [-48, 24, 96, 8]]},
			{"art": _PLANKS, "inks": [Color("b9793f"), Color("ad6f38")], "check": 2, "tiles": 4.0, "rects": [[-50, -14, 100, 28]]},
			{"art": _CARPET, "inks": [Color("28485f"), Color("244257")], "check": 2, "tiles": 2.0, "rects": [[-50, -50, 36, 34], [14, -50, 36, 34]]},
		],
		"lines": [
			[-6, 14, -6, 50, 0.5, GOLD], [6, 14, 6, 50, 0.5, GOLD], [-6, -50, -6, -14, 0.5, GOLD], [6, -50, 6, -14, 0.5, GOLD],
			[-48, 24, -6, 24, 0.5, GOLD], [-48, 32, -6, 32, 0.5, GOLD], [6, 24, 48, 24, 0.5, GOLD], [6, 32, 48, 32, 0.5, GOLD],
			[-46, -47, -16, -47, 0.5, GOLD], [-46, -18, -16, -18, 0.5, GOLD], [-46, -47, -46, -18, 0.5, GOLD], [-16, -47, -16, -18, 0.5, GOLD],
			[16, -47, 46, -47, 0.5, GOLD], [16, -18, 46, -18, 0.5, GOLD], [46, -47, 46, -18, 0.5, GOLD], [16, -47, 16, -18, 0.5, GOLD],
		],
		"lamps": [[-31, -32, 24], [31, -32, 24], [0, -34, 20], [-20, 0, 20], [20, 0, 20], [-42, 2, 16], [42, 2, 16], [-32, 32, 24], [32, 32, 24], [0, 34, 22]],
		"dark": 0.74,
		"props": [
			["shelf_cash", -30, -47.2, 0], ["shelf_cash", 30, -47.2, 0], ["black_safe", -17, -46.2, 0], ["black_safe", 17, -46.2, 0], ["bag", -46, -18, 0], ["bag", 46, -18, 0],
			["desk", -44, -11.4, 0], ["desk", 44, -11.4, 0], ["register", -38, -11.6, 0], ["register", 38, -11.6, 0], ["ticker", -46.2, 10.6, 0], ["ticker", 46.2, 10.6, 0],
			["register", -40, 15, 0, 3.0], ["register", -33, 15, 0, 3.0], ["register", 40, 15, 0, 3.0], ["register", 33, 15, 0, 3.0], ["register", -11, 15, 0, 3.0], ["register", 11, 15, 0, 3.0], ["stack", 0, 3, 90, 3.0], ["stack", 0, -2.4, 80, 3.0], ["stack", 0.1, -2.4, 100, 3.9],
			["gold", -17, 46, 0], ["cash", 17.6, 45.6, 0], ["bag", -41.7, 46.6, 0], ["bag", 41.7, 46.6, 0], ["bag", -45.9, 19.2, 80], ["bag", 45.9, 19.2, -80],
			["note", -3, 24, 30], ["note", 2, 8, -40], ["note", -24, 28, 75], ["note", 28, 34, 10], ["note", -20, -10, 15], ["note", 24, 9, -20], ["note", 26, -26, 60],
			["desk", 37.8, 11.9, 180], ["bag", -10.4, 46.1, 90], ["shelf_bags", -38.1, 11.9, 180], ["ticker", 23.8, 47.5, 180], ["desk", -47.3, -37.9, 90], ["bag", 3, -0.1, 90], ["ticker", 47.5, 40.3, -90],
			["bag", -3, -0.2, -90], ["ticker", 10.4, 44.2, -90], ["desk", -24.8, 47.3, 180], ["bag", 10.4, 40.2, -90], ["ticker", 21.6, -47.5, 0], ["bag", 47.5, -40.5, -90], ["ticker", -47.5, 41, 90],
			["bag", 35, 47.5, 180], ["ticker", -10.4, 41, 90], ["ticker", -10.4, -34.1, 90], ["ticker", 42.7, 12.1, 180], ["note", 31.5, -15.6, 51], ["note", 15.4, 28.8, 271], ["note", -29.6, -9.5, 300],
			["note", 15.6, 2.9, 351], ["note", -3.2, -35.9, 339], ["note", 29.5, -7.1, 162], ["note", 44.9, 30.7, 42], ["note", 5.4, -19.7, 115], ["note", -16.5, 1.4, 243], ["note", 23.8, -39.6, 192],
			["note", 39.5, 23.1, 254], ["note", -20.7, 40.2, 3], ["note", -5.7, -19.5, 136], ["note", -36.8, -31.5, 257], ["note", -1.6, 45.8, 293], ["note", -37.6, 18.5, 234], ["note", -13.3, 11.1, 127],
			["note", -19.3, 26.5, 178], ["note", 25.2, -21.6, 160], ["note", -39.9, -5.7, 251], ["note", -14.1, -9.9, 267], ["note", -23.9, -25.5, 322], ["note", 13.7, 11.8, 254], ["note", -29.4, 28.2, 111],
			["note", -39.6, -21.4, 204], ["note", 42.3, -24.3, 234],
		],
	},
	3: {
		"name": "The Mint Works",
		"walls": [
			["rack", -27, -49.4, -27, -36], ["rack", -27, -24, -27, -9], ["rack", 27, -49.4, 27, -36], ["rack", 27, -24, 27, -9],
			["rack", -27, 9, -27, 22], ["rack", -27, 34, -27, 49.4], ["rack", 27, 9, 27, 22], ["rack", 27, 34, 27, 49.4],
			["rack", -10, -38, -10, -13], ["rack", 10, -38, 10, -13], ["rack", -10, 13, -10, 30], ["rack", 10, 13, 10, 30],
			["bars", -49.4, 0, -37, 0], ["bars", 37, 0, 49.4, 0],
		],
		"machines": [[-3.1, 0, -1], [3.1, 0, 1]],
		"spots": [Vector2(-14.5, -8), Vector2(-14.5, 0), Vector2(-14.5, 8), Vector2(14.5, -8), Vector2(14.5, 0), Vector2(14.5, 8)],
		"slots": [Vector2(-49.2, -28), Vector2(49.2, -28), Vector2(-49.2, 28), Vector2(49.2, 28)],
		"homes": [Rect2(-41, -36, 7.5, 24.5), Rect2(33.5, -36, 7.5, 24.5), Rect2(-41, 11.5, 7.5, 24.5), Rect2(33.5, 11.5, 7.5, 24.5)],
		"pigs": [[-18.5, -45.5, 0], [18.5, -45.5, 0], [-18.5, 41, 0], [18.5, 41, 0]],
		"holes": [Vector2(-41, -43), Vector2(41, 43), Vector2(41, -43), Vector2(-41, 43)],
		"loop": [Vector2(18, 9), Vector2(18, -9), Vector2(-18, -9), Vector2(-18, 9)],
		"wall_look": "steel",
		"shell": Color("e2e8ea"),
		"floors": [
			{"art": _RIVETS, "inks": [Color("cfd6da"), Color("c0c8cd")], "check": 4, "tiles": 8.0, "glow": Color(2.5, 2.7, 2.9)},
			{"art": _STONE, "inks": [Color("9aa4ab"), Color("929ca3")], "check": 2, "tiles": 8.0, "glow": Color(2.7, 2.9, 3.2), "rects": [[-8, -50, 16, 100], [-26, -6, 52, 12]]},
			{"art": _STONE, "inks": [Color("7f8f86"), Color("788880")], "check": 2, "tiles": 8.0, "glow": Color(1.9, 2.9, 2.5), "rects": [[-50, -50, 22, 100], [28, -50, 22, 100]]},
		],
		"lines": [
			[-8, 13, -8, 50, 0.6, GOLD], [8, 13, 8, 50, 0.6, GOLD], [-8, -50, -8, -13, 0.6, GOLD], [8, -50, 8, -13, 0.6, GOLD],
			[-29.4, -36, -29.4, -24, 0.6, GOLD], [-24.6, -36, -24.6, -24, 0.6, GOLD], [29.4, -36, 29.4, -24, 0.6, GOLD], [24.6, -36, 24.6, -24, 0.6, GOLD],
			[-29.4, 22, -29.4, 34, 0.6, GOLD], [-24.6, 22, -24.6, 34, 0.6, GOLD], [29.4, 22, 29.4, 34, 0.6, GOLD], [24.6, 22, 24.6, 34, 0.6, GOLD],
			[-48, -34, -30, -34, 0.4, GOLD], [-48, -22, -30, -22, 0.4, GOLD], [30, -34, 48, -34, 0.4, GOLD], [30, -22, 48, -22, 0.4, GOLD],
			[-48, 34, -30, 34, 0.4, GOLD], [-48, 22, -30, 22, 0.4, GOLD], [30, 34, 48, 34, 0.4, GOLD], [30, 22, 48, 22, 0.4, GOLD],
			[0, 27, 0, 19, 0.7, Color("f4ead0")], [0, 18.8, -2.4, 21.6, 0.7, Color("f4ead0")], [0, 18.8, 2.4, 21.6, 0.7, Color("f4ead0")],
			[0, -19, 0, -27, 0.7, Color("f4ead0")], [0, -27.2, -2.4, -24.4, 0.7, Color("f4ead0")], [0, -27.2, 2.4, -24.4, 0.7, Color("f4ead0")],
		],
		"lamps": [[-38, -26, 22], [38, -26, 22], [-38, 26, 22], [38, 26, 22], [0, -30, 17], [0, 30, 17], [-18, -28, 18], [18, -28, 18], [-18, 26, 18], [18, 26, 18], [0, 0, 24], [-38, 0, 14], [38, 0, 14]],
		"dark": 0.74,
		"props": [
			["bars", -45.4, -4.4, 0], ["bars", 45.4, -4.4, 0], ["cash", -45.6, 4.8, 0], ["cash", 45.6, 4.8, 0],
			["bag", -31.4, -46, 0], ["bag", 31.4, -46, 30], ["gold", -32, 46.2, 0], ["gold", 32, 46.2, 180],
			["cash", -22.5, 9.2, 90], ["bars", 22.4, -13, 90],
			["ticker", -13.6, -46.6, 0], ["ticker", 13.6, -46.6, 0], ["bag", -13.4, 44.8, 0], ["bag", 13.4, 44.8, 60],
			["note", -20, 20, 30], ["note", 17, -22, 80], ["note", 3, 34, -30], ["note", 36, 14, 10], ["note", -36, -14, 55], ["note", -4, -40, 20],
			["cash", -14.7, -28, -90], ["shelf_bars", 13.8, -26.1, 90], ["bag", -13.6, 20, -90], ["bag", -13.6, 24.4, -90], ["shelf_bars", 47.3, 13.5, -90], ["shelf_bags", -47.3, 15.6, 90], ["bag", -47.5, -17.7, 90],
			["bag", 13.6, 24.4, 90], ["bag", -13.6, -20.7, -90], ["bag", -47.5, -12, 90], ["bag", 47.5, 40.7, -90], ["note", -36.1, -17, 11], ["note", -15.5, -4.9, 281], ["note", 41.3, 24.3, 51],
			["note", 42.8, 33, 312], ["note", -26.7, 29, 218], ["note", 34.4, -6.3, 132], ["note", 25.2, -2.6, 203], ["note", 0.1, -38.1, 165], ["note", 16.9, 25.1, 143], ["note", 10.8, 32.8, 312],
			["note", 37.5, 17.1, 47], ["note", -44.6, -23.3, 169], ["note", -43.2, 16.1, 165], ["note", -40.7, -43.4, 104], ["note", -32.6, -34.3, 237], ["note", 5.2, -11.1, 190], ["note", 30.4, -34.1, 268],
			["note", -21.5, -1, 281], ["note", 20.7, -28.3, 45], ["note", 34.8, -19.7, 17], ["note", -20.9, -43.1, 321], ["note", -33.4, 26.5, 99], ["note", -19.5, 24.5, 101], ["note", 26.9, -27.6, 358],
			["note", 44.9, -11.1, 78], ["note", -42.3, 44, 13],
		],
	},
	4: {
		"name": "The Counting House",
		"walls": [
			# The middle court. The rooms turn round it like a pinwheel.
			["wall", -49.4, -14, -44, -14], ["wall", -32, -14, 5, -14], ["wall", 13, -14, 17.8, -14],
			["wall", 17, -49.4, 17, -42], ["wall", 17, -30, 17, 4.6], ["wall", 17, 12.6, 17, 14.8],
			["wall", -17.8, 14, -13, 14], ["wall", -5, 14, 32, 14], ["wall", 44, 14, 49.4, 14],
			["wall", -17, -14.8, -17, -12.6], ["wall", -17, -4.6, -17, 28], ["wall", -17, 40, -17, 49.4],
			# A nook or a hall in each room.
			["wall", -14, -49.4, -14, -34], ["wall", 36, -26, 49.4, -26], ["wall", 14, 34, 14, 49.4], ["wall", -49.4, 28, -36, 28],
		],
		"machines": [[-3.1, 0, -1], [3.1, 0, 1]],
		"spots": [Vector2(-12.5, -8.5), Vector2(-11.5, 0), Vector2(-12.5, 8.5), Vector2(12.5, -8.5), Vector2(11.5, 0), Vector2(12.5, 8.5)],
		"slots": [Vector2(-49.2, -28), Vector2(49.2, -8), Vector2(-49.2, 8), Vector2(49.2, 29)],
		"homes": [Rect2(-39, -36, 19, 15), Rect2(23.5, -20, 15.5, 24), Rect2(-39, -4, 15.5, 24), Rect2(20, 21, 18.5, 15)],
		"pigs": [[12, -45.5, 0], [45.5, -38, -90], [-45.5, 36, 90], [45.5, 18.6, -90]],
		"holes": [Vector2(-41, -43), Vector2(41, 43), Vector2(30, -43), Vector2(-30, 43)],
		"loop": [Vector2(11, 8.8), Vector2(11, -8.8), Vector2(-11, -8.8), Vector2(-11, 8.8)],
		"wall_look": "panel",
		"shell": Color("ffe9d6"),
		"floors": [
			{"art": _PARQUET, "inks": [Color("d49a5c"), Color("c98f53")], "check": 2, "tiles": 4.0},
			{"art": _CARPET, "inks": [Color("35598c"), Color("315383")], "check": 2, "tiles": 2.0, "rects": [[-46, -46, 28, 28]]},
			{"art": _CARPET, "inks": [Color("8d2f3f"), Color("842b3a")], "check": 2, "tiles": 2.0, "rects": [[22, -24, 24, 34]]},
			{"art": _CARPET, "inks": [Color("5b3f7d"), Color("543a74")], "check": 2, "tiles": 2.0, "rects": [[-46, -10, 24, 34]]},
			{"art": _CARPET, "inks": [Color("2f7150"), Color("2b694a")], "check": 2, "tiles": 2.0, "rects": [[18, 18, 28, 28]]},
			{"art": _ROOM_ART, "region": _CREAM, "inks": [Color("fff4d6"), Color("6b4a2f")], "check": 1, "tiles": 2.0, "rects": [[-16, -12, 32, 24]]},
		],
		"lines": [
			[-46, -46, -18, -46, 0.5, GOLD], [-18, -46, -18, -18, 0.5, GOLD], [-18, -18, -46, -18, 0.5, GOLD], [-46, -18, -46, -46, 0.5, GOLD],
			[22, -24, 46, -24, 0.5, GOLD], [46, -24, 46, 10, 0.5, GOLD], [46, 10, 22, 10, 0.5, GOLD], [22, 10, 22, -24, 0.5, GOLD],
			[-46, -10, -22, -10, 0.5, GOLD], [-22, -10, -22, 24, 0.5, GOLD], [-22, 24, -46, 24, 0.5, GOLD], [-46, 24, -46, -10, 0.5, GOLD],
			[18, 18, 46, 18, 0.5, GOLD], [46, 18, 46, 46, 0.5, GOLD], [46, 46, 18, 46, 0.5, GOLD], [18, 46, 18, 18, 0.5, GOLD],
		],
		"lamps": [[-31, -31, 23], [2, -32, 20], [33, -8, 23], [33, -38, 16], [-33, 8, 23], [-33, 39, 16], [32, 32, 23], [-1, 33, 20], [0, 0, 21]],
		"dark": 0.74,
		"props": [
			["shelf_cash", -34, -47.2, 0], ["desk", -21, -45.6, 0], ["register", -45.6, -18.4, 90], ["desk", 26.6, 11.2, 180], ["shelf_bags", 47.2, 7.6, -90],
			["desk", -26.2, -10.2, 0], ["shelf_bars", -47.2, -5, 90], ["register", -45.8, 25.2, 90], ["desk", 22.6, 45.4, 180], ["shelf_cash", 33.6, 47, 180], ["register", 46.4, 41.6, -90],
			["black_safe", 21, -46, 0], ["safe", 39, -46.6, 0], ["bag", 46, -29.6, 0], ["bag", -46, 31, 20], ["gold", -21.2, 45, 0], ["cash", -40.5, 46.4, 0],
			["ticker", -46.8, -11.8, 0], ["ticker", 46.9, 0.6, 0], ["black_safe", -10.4, 45.6, 180], ["bag", 10.6, 45.6, 0],
			["note", 3, 24, 30], ["note", -6, 30, -40], ["note", 30, -34, 20], ["note", -28, 34, 60], ["note", 0, -26, 100], ["note", -30, -26, 10], ["note", 34, 0, 45], ["note", -31, 12, -10],
			["desk", -47.3, 18.9, 90], ["black_safe", -46.8, -37.2, 90], ["bag", -14.3, 20.3, 90], ["ticker", -4.7, -16.6, 180], ["black_safe", 2.2, 17.4, 0], ["desk", 47.3, -18.6, -90], ["desk", -34, 47.3, 180],
			["bag", 11.4, 41.5, -90], ["ticker", 42.1, -28.7, 180], ["black_safe", 13.6, -22.3, -90], ["note", 41.7, 0.7, 86], ["note", -19.7, 4, 59], ["note", -35.1, 30.6, 36], ["note", 24.8, 2.6, 160],
			["note", -8, 18.4, 213], ["note", 8.5, -15.3, 196], ["note", -12.8, 9.3, 347], ["note", -33.2, 41, 6], ["note", -13.8, -22.9, 190], ["note", -42.8, -8.3, 62], ["note", 36.3, -9.4, 113],
			["note", 42.2, 42.2, 288], ["note", 8.5, 31.8, 317], ["note", -23.6, -27.6, 300], ["note", 3.5, -34.4, 230], ["note", 30.8, -14.7, 151], ["note", -25.9, 15.1, 66], ["note", 21.9, -8.2, 227],
			["note", 35.1, 30.1, 349], ["note", 24, 16.8, 205], ["note", -2.3, 34, 319], ["note", -30.9, -6.5, 269], ["note", 34.9, 9, 75], ["note", -38.8, -16.7, 207], ["note", -38, -27.6, 115],
			["note", 22.8, -38.2, 139],
		],
	},
	5: {
		"name": "The Big Safe",
		"walls": [
			# A safe with eight sides, open to the north and the south and with a gate on each slant.
			["wall", -8.6, -20, -6, -20], ["wall", 6, -20, 8.6, -20], ["wall", -8.6, 20, -6, 20], ["wall", 6, 20, 8.6, 20],
			["wall", -20, -8.6, -20, 8.6], ["wall", 20, -8.6, 20, 8.6],
			["wall", 8.284, -20, 10.4, -17.884], ["bars", 10.4, -17.884, 17.884, -10.4], ["wall", 17.884, -10.4, 20, -8.284], ["wall", -8.284, -20, -11.31, -16.97], ["wall", -16.97, -11.31, -20, -8.284],
			["wall", 8.284, 20, 11.31, 16.97], ["wall", 16.97, 11.31, 20, 8.284], ["wall", -8.284, 20, -10.4, 17.884], ["bars", -10.4, 17.884, -17.884, 10.4], ["wall", -17.884, 10.4, -20, 8.284],
			# Round it, a wall between every two corners.
			["wall", -31, 0, -20.8, 0], ["wall", 20.8, 0, 31, 0], ["bars", -49.4, 0, -43, 0], ["bars", 43, 0, 49.4, 0],
			["wall", -16, -49.4, -16, -35], ["wall", 16, -49.4, 16, -35], ["wall", -16, 35, -16, 49.4], ["wall", 16, 35, 16, 49.4],
			["wall", -36.5, -49.4, -36.5, -40.6], ["wall", 36.5, -49.4, 36.5, -40.6], ["wall", -36.5, 40.6, -36.5, 49.4], ["wall", 36.5, 40.6, 36.5, 49.4],
		],
		"machines": [[-3.1, 0, -1], [3.1, 0, 1]],
		"spots": [Vector2(-11, -8.5), Vector2(-13.5, 0), Vector2(-11, 8.5), Vector2(11, -8.5), Vector2(13.5, 0), Vector2(11, 8.5)],
		"slots": [Vector2(-49.2, -26), Vector2(49.2, -26), Vector2(-49.2, 26), Vector2(49.2, 26)],
		"homes": [Rect2(-39, -36, 16, 18), Rect2(23, -36, 16, 18), Rect2(-39, 18, 16, 18), Rect2(23, 18, 16, 18)],
		"pigs": [[-45.5, -5, 90], [45.5, -5, -90], [-12.2, -45.5, 0], [12.2, -45.5, 0]],
		"holes": [Vector2(-41, -42), Vector2(41, 42), Vector2(41, -42), Vector2(-41, 42)],
		"loop": [Vector2(10, 9), Vector2(10, -9), Vector2(-10, -9), Vector2(-10, 9)],
		"wall_look": "copper",
		"shell": Color("d9d2e0"),
		"floors": [
			{"art": _MARBLE, "inks": [Color("ffffff"), Color("d8d2e4")], "check": 4, "tiles": 12.0, "glow": Color(2.6, 2.4, 3.3)},
			{"art": _ROOM_ART, "region": _CREAM, "inks": [Color("5b4a86"), Color("524279")], "check": 2, "tiles": 4.0, "ring": [27.0, 33.0]},
			{"art": _CARPET, "inks": [Color("7a2436"), Color("712132")], "check": 2, "tiles": 2.0, "rects": [[-4, -50, 8, 100]]},
			{"art": _ROOM_ART, "region": _CREAM, "inks": [Color("fff4d6"), Color("5b4a86")], "check": 2, "tiles": 4.0, "octagon": 20.0},
			{"art": _COINS, "region": _FACE, "inks": [Color("d9b878")], "tiles": 2.0, "octagon": 10.0},
		],
		"lines": [
			[-4, 20, -4, 50, 0.5, GOLD], [4, 20, 4, 50, 0.5, GOLD], [-4, -50, -4, -20, 0.5, GOLD], [4, -50, 4, -20, 0.5, GOLD],
			[-4.14, -10, 4.14, -10, 0.6, GOLD], [4.14, -10, 10, -4.14, 0.6, GOLD], [10, -4.14, 10, 4.14, 0.6, GOLD], [10, 4.14, 4.14, 10, 0.6, GOLD],
			[4.14, 10, -4.14, 10, 0.6, GOLD], [-4.14, 10, -10, 4.14, 0.6, GOLD], [-10, 4.14, -10, -4.14, 0.6, GOLD], [-10, -4.14, -4.14, -10, 0.6, GOLD],
		],
		"rings": [[27.0, 0.6, GOLD], [33.0, 0.6, GOLD]],
		"lamps": [[-32, -30, 24], [32, -30, 24], [-32, 30, 24], [32, 30, 24], [0, 0, 25], [0, -38, 19], [0, 36, 19], [-38, 0, 14], [38, 0, 14]],
		"dark": 0.74,
		"props": [
			["gold", -24.6, -3.6, 0], ["gold", 25, 4, 180], ["bars", -24.8, 3.8, 0], ["bars", 24.8, -3.8, 0],
			["black_safe", -19.6, -46, 0], ["black_safe", 19.6, -46, 0], ["shelf_bars", -30, -47.2, 0], ["shelf_bars", 30, -47.2, 0],
			["bag", -45.8, 4, 70], ["bag", 45.8, 4, -70], ["safe", -20.4, 45.8, 180], ["safe", 20, 45.8, 180], ["cash", -29, 45.8, 0], ["cash", 30, 45.8, 0],
			["ticker", -13, 44, 0], ["ticker", 13, 44, 0], ["bag", -41.7, 46.6, 0], ["bag", 41.7, 46.6, 0],
			["note", -7, 28, 30], ["note", 8, -28, -50], ["note", -28, -24, 100], ["note", 30, 25, 20], ["note", -34, 33, 70], ["note", 2, 15, 15],
			["safe", -47.2, -16.1, 90], ["bag", -47.5, 12.8, 90], ["safe", 47.2, 11.6, -90], ["bag", 47.5, -15.2, -90], ["bag", 47.5, -35.5, -90], ["bag", -47.5, 34.8, 90], ["bag", 13.4, 40, -90],
			["note", 3.1, 11.3, 256], ["note", 24.9, -10, 187], ["note", 38, -5.4, 66], ["note", 35.5, 34.3, 235], ["note", -11.7, -3.8, 280], ["note", -20.9, -33.3, 284], ["note", -14.5, -16.6, 226],
			["note", 26.7, 18.2, 264], ["note", 14.2, -18.5, 86], ["note", -4.5, -12.3, 74], ["note", 10.8, -40.3, 191], ["note", 34.1, -19.1, 108], ["note", 18.8, 29.1, 300], ["note", 2.8, -35.4, 146],
			["note", -30.6, 26, 218], ["note", 41.6, 37.6, 320], ["note", -22.3, 25.2, 240], ["note", -34.8, -35.2, 73], ["note", -5, 25.2, 260], ["note", 28.4, -23.5, 356], ["note", -39.5, 2.4, 242],
			["note", -35.8, -29.1, 334], ["note", 3.8, 35.4, 97], ["note", 43.3, -9.5, 276], ["note", 37.5, 7.3, 20], ["note", -8.1, -36.5, 57],
		],
	},
}


## A missing or bad number means the first one.
static func clean(layout: int) -> int:
	return layout if LAYOUTS.has(layout) else FIRST


## The models of one layout, for reading ahead of time.
static func files(layout: int) -> PackedStringArray:
	var found := PackedStringArray()
	for row: Array in LAYOUTS[clean(layout)]["props"]:
		var path := String(THINGS[row[0]][0])
		if not found.has(path):
			found.append(path)
	return found
