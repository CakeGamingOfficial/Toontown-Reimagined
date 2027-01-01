extends RefCounted

## The Sellbot maze's layouts 2 to 5, as tables. Layout 1 is the original nine rooms and
## stays in field_maze.json. Everything is counted in cells of 3: x 1 to 50 from west to
## east, y 1 to 50 from the elevator to the exit. The walls the Toons bump into are worked
## out from the same rows that place the models, so they always agree.

const FIRST := 1
const LAST := 5
const SPAN := 52
const NAMES: Array[String] = ["", "The Cubicles", "The Sales Floor", "The Stock Room", "The Winners' Hall", "The Corner Offices"]

## Cut from the original rooms by tools/cut_maze_parts.gd, so those need not be loaded.
const PARTS := "res://assets/buildings/field_office/"
const STAND := PARTS + "maze_cooler_stand.res"
const LITTER := PARTS + "maze_litter.res"
const WALL_ART := "res://assets/buildings/field_office/field_maze_quadrant1_0.png"

## Cells each thing takes: [wide, deep], or its rows from north to south.
const SHAPES: Dictionary = {
	"desks_a": ["##....###", ".######.."],
	"desks_b": ["#####...", "########", "#.....##"],
	"desks_c": ["#######", "######.", "....##.", "....##.", "....##."],
	"desks_d": ["###", ".##", "..#"],
	"desks_e": ["....#", "#####", "#..##"],
	"chart": [2, 1],
	"horn": [2, 2],
	"cup": [2, 2],
	"cabinets": [3, 1],
	"rack": [6, 2],
	"boxes": [2, 2],
	"box_pile": [1, 1],
	"cart": [2, 2],
	"case": [1, 1],
	"big_cup": [4, 4],
	"gear": [2, 2],
	"desk": [3, 2],
	"books": [2, 1],
	"globe": [2, 2],
	"couch": [3, 1],
	"table": [4, 4],
	"plant": [1, 1],
	"coats": [1, 1],
	"counter": [6, 1],
	"screen": [3, 1],
	"case_cup": [1, 1],
	"case_gear": [1, 1],
}

## walls: [x, y, wide, deep]. props: [thing, x, y, quarter turns to the left], from its south-west
## corner. coolers: [x, y, quarter turns], 0 facing the elevator. lamps: [x, y, how far it reaches].
const LAYOUTS: Dictionary = {
	2: {
		"floors": [{
	"art": "res://assets/catalog/surfaces/flooring_carpetA_neutral.png",
	"inks": [Color("a8323f"), Color("9c2b39")],
	"check": 3,
	"tiles": 2,
}, {
	"art": "res://assets/catalog/surfaces/flooring_carpetA_neutral.png",
	"inks": [Color("e2c98a"), Color("d8bd7c")],
	"check": 3,
	"tiles": 2,
	"rects": [[24, 1, 4, 50], [1, 25, 50, 3]],
}, {
	"art": "res://assets/catalog/surfaces/flooring_carpetA_neutral.png",
	"inks": [Color("7d1f2d")],
	"tiles": 2,
	"rects": [[22, 23, 8, 7]],
}],
		"lines": [
			[24, 1, 24, 23, 0.5, Color("e8b92e")], [28, 1, 28, 23, 0.5, Color("e8b92e")], [24, 30, 24, 51, 0.5, Color("e8b92e")],
			[28, 30, 28, 51, 0.5, Color("e8b92e")], [1, 25, 22, 25, 0.5, Color("e8b92e")], [1, 28, 22, 28, 0.5, Color("e8b92e")],
			[30, 25, 51, 25, 0.5, Color("e8b92e")], [30, 28, 51, 28, 0.5, Color("e8b92e")], [22, 23, 30, 23, 0.5, Color("e8b92e")],
			[22, 30, 30, 30, 0.5, Color("e8b92e")], [22, 23, 22, 30, 0.5, Color("e8b92e")], [30, 23, 30, 30, 0.5, Color("e8b92e")],
		],
		"dark": 0.5,
		"lamps": [[13.5, 12, 13], [37, 12, 13], [13.5, 25, 12], [37, 25, 12], [13.5, 40, 13], [37, 40, 13], [25.5, 4, 10], [25.5, 47, 10]],
		"wall_ink": Color("ffffff"),
		"litter": true,
		"walls": [],
		"props": [
			["desks_a", 4, 8, 0], ["desks_b", 15, 8, 0], ["desks_e", 6, 15, 2], ["desks_a", 15, 15, 2], ["desks_c", 3, 20, 1], ["desks_b", 15, 21, 2],
			["desks_b", 28, 8, 2], ["desks_e", 41, 7, 0], ["desks_a", 28, 15, 0], ["desks_d", 44, 14, 0], ["desks_b", 39, 18, 0], ["desks_e", 29, 21, 0],
			["desks_b", 4, 30, 2], ["desks_a", 15, 30, 0], ["desks_e", 5, 37, 0], ["desks_c", 15, 36, 0], ["desks_a", 4, 44, 0], ["desks_d", 19, 44, 2],
			["desks_a", 28, 30, 2], ["desks_c", 40, 28, 2], ["desks_b", 28, 37, 0], ["desks_a", 39, 37, 2], ["desks_e", 30, 44, 2], ["desks_b", 39, 43, 2],
			["chart", 13, 4, 0], ["chart", 37, 4, 0], ["chart", 12, 12, 0], ["chart", 38, 12, 1], ["chart", 11, 41, 0], ["chart", 38, 48, 2],
			["chart", 2, 35, 1], ["chart", 37, 33, 1], ["horn", 10, 18, 0], ["horn", 34, 19, 0], ["horn", 12, 34, 1], ["horn", 36, 41, 1], ["cup", 21, 26, 0],
			["cup", 29, 26, 0], ["cabinets", 4, 50, 0], ["cabinets", 10, 50, 0], ["cabinets", 37, 50, 0], ["cabinets", 44, 50, 0], ["cabinets", 1, 16, 1],
			["cabinets", 50, 22, 3], ["cabinets", 50, 32, 3], ["cabinets", 1, 42, 1], ["cabinets", 6, 1, 2], ["cabinets", 42, 1, 2], ["box_pile", 1, 1, 0],
			["box_pile", 50, 1, 0], ["box_pile", 1, 2, 1], ["box_pile", 50, 50, 0], ["box_pile", 1, 50, 0], ["desks_e", 4, 3, 0], ["desks_e", 43, 3, 2],
			["screen", 23, 11, 1], ["screen", 23, 18, 1], ["screen", 23, 32, 1], ["screen", 23, 41, 1], ["screen", 28, 11, 1], ["screen", 28, 17, 1],
			["screen", 28, 33, 1], ["screen", 28, 40, 1],
		],
		"coolers": [[1, 9, 1], [15, 1, 2], [36, 1, 2], [50, 9, 3], [1, 29, 1], [50, 28, 3], [16, 50, 0], [34, 50, 0], [50, 45, 3]],
	},
	3: {
		"floors": [{
	"art": "res://assets/buildings/field_office/field_maze_quadrant1_3.png",
	"inks": [Color("c2c6cc"), Color("b6bac2")],
	"check": 4,
	"tiles": 4,
	"region": Rect2(0.268, 0.268, 0.21, 0.056),
}, {
	"art": "res://assets/buildings/field_office/field_maze_quadrant1_3.png",
	"inks": [Color("8f97a4"), Color("868e9c")],
	"check": 2,
	"tiles": 4,
	"region": Rect2(0.268, 0.268, 0.21, 0.056),
	"rects": [[24, 1, 4, 50], [1, 24, 50, 4]],
}],
		"lines": [
			[24, 1, 24, 24, 0.6, Color("e8b92e")], [28, 1, 28, 24, 0.6, Color("e8b92e")], [24, 28, 24, 51, 0.6, Color("e8b92e")],
			[28, 28, 28, 51, 0.6, Color("e8b92e")], [1, 24, 24, 24, 0.6, Color("e8b92e")], [28, 24, 51, 24, 0.6, Color("e8b92e")],
			[1, 28, 24, 28, 0.6, Color("e8b92e")], [28, 28, 51, 28, 0.6, Color("e8b92e")], [26, 6, 26, 9, 0.7, Color("efe6cf")],
			[26, 9.1, 25, 8, 0.7, Color("efe6cf")], [26, 9.1, 27, 8, 0.7, Color("efe6cf")], [26, 13, 26, 16, 0.7, Color("efe6cf")],
			[26, 16.1, 25, 15, 0.7, Color("efe6cf")], [26, 16.1, 27, 15, 0.7, Color("efe6cf")], [26, 32, 26, 35, 0.7, Color("efe6cf")],
			[26, 35.1, 25, 34, 0.7, Color("efe6cf")], [26, 35.1, 27, 34, 0.7, Color("efe6cf")], [26, 45, 26, 48, 0.7, Color("efe6cf")],
			[26, 48.1, 25, 47, 0.7, Color("efe6cf")], [26, 48.1, 27, 47, 0.7, Color("efe6cf")], [2.0, 1, 2, 7, 0.35, Color("e8b92e")],
			[17, 1, 17, 7, 0.35, Color("e8b92e")], [2, 7, 17, 7, 0.35, Color("e8b92e")], [30, 45, 49, 45, 0.35, Color("e8b92e")],
			[30, 45, 30, 50, 0.35, Color("e8b92e")], [49, 45, 49, 50, 0.35, Color("e8b92e")],
		],
		"dark": 0.42,
		"lamps": [[12, 12.5, 12], [12, 24, 10], [12, 40, 13], [38, 12, 13], [38, 24, 10], [40, 36, 13], [25.5, 6, 11], [25.5, 26, 11], [25.5, 45, 12]],
		"wall_ink": Color("b4bcc8"),
		"litter": false,
		"walls": [],
		"props": [
			["rack", 3, 8, 1], ["rack", 8, 8, 1], ["rack", 13, 8, 1], ["rack", 18, 8, 1], ["rack", 3, 14, 1], ["rack", 8, 14, 1], ["rack", 13, 14, 1],
			["rack", 18, 14, 1], ["rack", 32, 31, 1], ["rack", 37, 31, 1], ["rack", 42, 31, 1], ["rack", 47, 31, 1], ["rack", 32, 37, 1], ["rack", 37, 37, 1],
			["rack", 42, 37, 1], ["rack", 47, 37, 1], ["rack", 31, 9, 0], ["rack", 31, 14, 0], ["rack", 31, 19, 0], ["rack", 37, 9, 0], ["rack", 37, 14, 0],
			["rack", 37, 19, 0], ["rack", 9, 29, 0], ["rack", 9, 34, 0], ["rack", 9, 39, 0], ["rack", 9, 44, 0], ["rack", 15, 29, 0], ["rack", 15, 34, 0],
			["rack", 15, 39, 0], ["rack", 15, 44, 0], ["boxes", 3, 2, 0], ["boxes", 8, 2, 1], ["boxes", 13, 2, 0], ["cart", 43, 3, 1], ["boxes", 37, 2, 1],
			["boxes", 48, 2, 0], ["box_pile", 1, 25, 0], ["box_pile", 2, 25, 1], ["boxes", 23, 10, 0], ["boxes", 26, 18, 1], ["boxes", 44, 8, 0],
			["boxes", 45, 18, 1], ["boxes", 5, 34, 0], ["boxes", 5, 43, 1], ["cart", 47, 21, 0], ["cart", 47, 14, 2], ["cart", 23, 21, 0],
			["boxes", 8, 25, 0], ["boxes", 14, 25, 1], ["cart", 35, 25, 1], ["boxes", 41, 25, 0], ["cart", 2, 30, 0], ["boxes", 2, 38, 1],
			["cart", 27, 31, 2], ["boxes", 27, 37, 0], ["boxes", 24, 41, 1], ["cart", 32, 46, 1], ["boxes", 38, 47, 0], ["boxes", 44, 47, 1],
			["box_pile", 50, 50, 0], ["box_pile", 49, 50, 1], ["box_pile", 1, 50, 0], ["box_pile", 4, 48, 1], ["box_pile", 12, 48, 0],
			["box_pile", 20, 48, 0], ["box_pile", 24, 31, 0], ["box_pile", 30, 17, 0], ["box_pile", 43, 12, 1], ["cabinets", 30, 1, 2],
			["cabinets", 19, 50, 0],
		],
		"coolers": [[1, 14, 1], [18, 1, 2], [34, 1, 2], [50, 17, 3], [1, 35, 1], [50, 36, 3], [50, 45, 3], [10, 50, 0], [30, 50, 0]],
	},
	4: {
		"floors": [{
	"art": "res://assets/buildings/field_office/field_maze_quadrant1_3.png",
	"inks": [Color("e8e6ea"), Color("3a4a7c")],
	"check": 2,
	"tiles": 2,
	"region": Rect2(0.268, 0.268, 0.21, 0.056),
}, {
	"art": "res://assets/buildings/field_office/field_maze_quadrant1_3.png",
	"inks": [Color("34436f"), Color("2e3c66")],
	"check": 1,
	"tiles": 2,
	"region": Rect2(0.268, 0.268, 0.21, 0.056),
	"ring": [15.6, 18.6],
}, {
	"art": "res://assets/buildings/field_office/field_maze_quadrant1_3.png",
	"inks": [Color("d9a93a")],
	"tiles": 2,
	"region": Rect2(0.268, 0.268, 0.21, 0.056),
	"ring": [18.6, 19.6],
}, {
	"art": "res://assets/buildings/field_office/field_maze_quadrant1_3.png",
	"inks": [Color("34436f"), Color("2e3c66")],
	"check": 1,
	"tiles": 2,
	"region": Rect2(0.268, 0.268, 0.21, 0.056),
	"ring": [7.6, 10.6],
}, {
	"art": "res://assets/buildings/field_office/field_maze_quadrant1_3.png",
	"inks": [Color("d9a93a")],
	"tiles": 2,
	"region": Rect2(0.268, 0.268, 0.21, 0.056),
	"ring": [5, 6],
}, {
	"art": "res://assets/catalog/surfaces/flooring_carpetA_neutral.png",
	"inks": [Color("8e2438")],
	"tiles": 2,
	"ring": [0, 5],
}, {
	"art": "res://assets/catalog/surfaces/flooring_carpetA_neutral.png",
	"inks": [Color("8e2438"), Color("852034")],
	"check": 2,
	"tiles": 2,
	"rects": [[24, 1, 4, 15], [24, 36, 4, 15]],
}],
		"lines": [
			[24, 1, 24, 16, 0.5, Color("e8b92e")], [28, 1, 28, 16, 0.5, Color("e8b92e")], [24, 36, 24, 51, 0.5, Color("e8b92e")],
			[28, 36, 28, 51, 0.5, Color("e8b92e")],
		],
		"dark": 0.55,
		"lamps": [[25.5, 25.5, 17], [8, 8, 12], [44, 8, 12], [8, 44, 12], [44, 44, 12], [25.5, 6, 10], [25.5, 46, 10], [6, 25.5, 10], [45, 25.5, 10]],
		"wall_ink": Color("8f9fd0"),
		"litter": false,
		"walls": [],
		"props": [
			["big_cup", 24, 24, 0], ["case_gear", 4, 15, 0], ["case", 4, 36, 0], ["case", 5, 13, 0], ["case_gear", 5, 14, 0], ["case", 5, 15, 0],
			["case_cup", 5, 36, 0], ["case", 5, 37, 0], ["case_gear", 5, 38, 0], ["case", 6, 12, 0], ["case_gear", 6, 13, 0], ["case", 6, 38, 0],
			["case_cup", 6, 39, 0], ["case", 9, 21, 0], ["case_gear", 9, 22, 0], ["case", 9, 29, 0], ["case_gear", 9, 30, 0], ["case_cup", 10, 19, 0],
			["case", 10, 20, 0], ["case_gear", 10, 21, 0], ["case", 10, 22, 0], ["case_gear", 10, 29, 0], ["case", 10, 30, 0], ["case_cup", 10, 31, 0],
			["case", 10, 32, 0], ["case", 11, 17, 0], ["case_cup", 11, 18, 0], ["case", 11, 19, 0], ["case_gear", 11, 32, 0], ["case", 11, 33, 0],
			["case_cup", 11, 34, 0], ["case", 12, 6, 0], ["case", 12, 16, 0], ["case_cup", 12, 17, 0], ["case", 12, 34, 0], ["case_gear", 12, 35, 0],
			["case_cup", 12, 45, 0], ["case", 13, 5, 0], ["case_gear", 13, 6, 0], ["case", 13, 45, 0], ["case_gear", 13, 46, 0], ["case_gear", 14, 5, 0],
			["case", 14, 46, 0], ["case_gear", 15, 4, 0], ["case", 15, 5, 0], ["case_cup", 15, 46, 0], ["case", 15, 47, 0], ["case", 16, 12, 0],
			["case_gear", 16, 39, 0], ["case", 17, 11, 0], ["case_cup", 17, 12, 0], ["case", 17, 21, 0], ["case_gear", 17, 22, 0], ["case", 17, 29, 0],
			["case_gear", 17, 30, 0], ["case", 17, 39, 0], ["case_cup", 17, 40, 0], ["case_cup", 18, 11, 0], ["case", 18, 20, 0], ["case_gear", 18, 21, 0],
			["case", 18, 30, 0], ["case_cup", 18, 31, 0], ["case", 18, 40, 0], ["case_cup", 19, 10, 0], ["case", 19, 11, 0], ["case", 19, 19, 0],
			["case_gear", 19, 20, 0], ["case", 19, 31, 0], ["case_gear", 19, 32, 0], ["case_gear", 19, 40, 0], ["case", 19, 41, 0], ["case", 20, 10, 0],
			["case", 20, 18, 0], ["case_gear", 20, 19, 0], ["case", 20, 32, 0], ["case_cup", 20, 33, 0], ["case_cup", 20, 41, 0], ["case", 21, 9, 0],
			["case_gear", 21, 10, 0], ["case", 21, 17, 0], ["case_gear", 21, 18, 0], ["case", 21, 33, 0], ["case_gear", 21, 34, 0], ["case", 21, 41, 0],
			["case_gear", 21, 42, 0], ["case_gear", 22, 9, 0], ["case", 22, 10, 0], ["case_gear", 22, 17, 0], ["case", 22, 34, 0], ["case_gear", 22, 41, 0],
			["case", 22, 42, 0], ["case", 29, 9, 0], ["case_gear", 29, 10, 0], ["case", 29, 17, 0], ["case_gear", 29, 34, 0], ["case", 29, 41, 0],
			["case_gear", 29, 42, 0], ["case_gear", 30, 9, 0], ["case", 30, 10, 0], ["case_gear", 30, 17, 0], ["case", 30, 18, 0], ["case_gear", 30, 33, 0],
			["case", 30, 34, 0], ["case_gear", 30, 41, 0], ["case", 30, 42, 0], ["case_cup", 31, 10, 0], ["case_cup", 31, 18, 0], ["case", 31, 19, 0],
			["case_gear", 31, 32, 0], ["case", 31, 33, 0], ["case", 31, 41, 0], ["case", 32, 10, 0], ["case_gear", 32, 11, 0], ["case_gear", 32, 19, 0],
			["case", 32, 20, 0], ["case_gear", 32, 31, 0], ["case", 32, 32, 0], ["case", 32, 40, 0], ["case_cup", 32, 41, 0], ["case", 33, 11, 0],
			["case_cup", 33, 20, 0], ["case", 33, 21, 0], ["case_gear", 33, 30, 0], ["case", 33, 31, 0], ["case_cup", 33, 40, 0], ["case_cup", 34, 11, 0],
			["case", 34, 12, 0], ["case_gear", 34, 21, 0], ["case", 34, 22, 0], ["case_gear", 34, 29, 0], ["case", 34, 30, 0], ["case_cup", 34, 39, 0],
			["case", 34, 40, 0], ["case_gear", 35, 12, 0], ["case", 35, 39, 0], ["case", 36, 4, 0], ["case_cup", 36, 5, 0], ["case", 36, 46, 0],
			["case_gear", 36, 47, 0], ["case", 37, 5, 0], ["case_gear", 37, 46, 0], ["case_gear", 38, 5, 0], ["case", 38, 6, 0], ["case_gear", 38, 45, 0],
			["case", 38, 46, 0], ["case_cup", 39, 6, 0], ["case_gear", 39, 16, 0], ["case", 39, 17, 0], ["case_cup", 39, 34, 0], ["case", 39, 35, 0],
			["case", 39, 45, 0], ["case_cup", 40, 17, 0], ["case", 40, 18, 0], ["case_gear", 40, 19, 0], ["case", 40, 32, 0], ["case_cup", 40, 33, 0],
			["case", 40, 34, 0], ["case", 41, 19, 0], ["case_cup", 41, 20, 0], ["case", 41, 21, 0], ["case_gear", 41, 22, 0], ["case", 41, 29, 0],
			["case_gear", 41, 30, 0], ["case", 41, 31, 0], ["case_cup", 41, 32, 0], ["case_gear", 42, 21, 0], ["case", 42, 22, 0], ["case_gear", 42, 29, 0],
			["case", 42, 30, 0], ["case_cup", 45, 12, 0], ["case", 45, 13, 0], ["case_gear", 45, 38, 0], ["case", 45, 39, 0], ["case_gear", 46, 13, 0],
			["case", 46, 14, 0], ["case_cup", 46, 15, 0], ["case", 46, 36, 0], ["case_gear", 46, 37, 0], ["case", 46, 38, 0], ["case", 47, 15, 0],
			["case_gear", 47, 36, 0], ["cup", 3, 3, 0], ["cup", 47, 3, 0], ["horn", 7, 2, 0], ["horn", 43, 2, 0], ["chart", 2, 8, 1], ["chart", 49, 8, 3],
			["gear", 3, 47, 0], ["gear", 47, 47, 0], ["chart", 8, 49, 0], ["chart", 42, 49, 0], ["horn", 2, 42, 1], ["horn", 48, 42, 3], ["gear", 13, 12, 0],
			["gear", 37, 12, 0], ["cup", 13, 38, 0], ["cup", 37, 38, 0], ["chart", 7, 19, 1], ["chart", 44, 19, 3], ["chart", 7, 31, 1], ["chart", 44, 31, 3],
			["plant", 22, 1, 0], ["plant", 29, 1, 0], ["plant", 22, 50, 0], ["plant", 29, 50, 0], ["plant", 1, 23, 0], ["plant", 50, 23, 0],
			["plant", 1, 28, 0], ["plant", 50, 28, 0],
		],
		"coolers": [[1, 12, 1], [6, 1, 2], [44, 1, 2], [50, 12, 3], [1, 39, 1], [50, 39, 3], [20, 25, 3], [4, 50, 0], [45, 50, 0]],
	},
	5: {
		"floors": [{
	"art": "res://assets/catalog/surfaces/floor_woodtile_neutral.png",
	"inks": [Color("b98352"), Color("ad7848")],
	"check": 2,
	"tiles": 2,
}, {
	"art": "res://assets/catalog/surfaces/flooring_carpetA_neutral.png",
	"inks": [Color("2f6b52"), Color("2a624b")],
	"check": 3,
	"tiles": 2,
	"rects": [[1, 1, 15, 14], [36, 1, 15, 14], [1, 37, 15, 14], [36, 37, 15, 14]],
}, {
	"art": "res://assets/catalog/surfaces/flooring_carpetA_neutral.png",
	"inks": [Color("8e2438"), Color("852034")],
	"check": 3,
	"tiles": 2,
	"rects": [[21, 21, 10, 10]],
}, {
	"art": "res://assets/catalog/surfaces/flooring_carpetA_neutral.png",
	"inks": [Color("3b5a86"), Color("365380")],
	"check": 3,
	"tiles": 2,
	"rects": [[1, 19, 14, 14], [37, 19, 14, 14]],
}],
		"lines": [
			[2, 2, 15, 2, 0.4, Color("d9b25a")], [2, 14, 15, 14, 0.4, Color("d9b25a")], [2, 2, 2, 14, 0.4, Color("d9b25a")],
			[15, 2, 15, 14, 0.4, Color("d9b25a")], [37, 2, 50, 2, 0.4, Color("d9b25a")], [37, 14, 50, 14, 0.4, Color("d9b25a")],
			[37, 2, 37, 14, 0.4, Color("d9b25a")], [50, 2, 50, 14, 0.4, Color("d9b25a")], [2, 38, 15, 38, 0.4, Color("d9b25a")],
			[2, 50, 15, 50, 0.4, Color("d9b25a")], [2, 38, 2, 50, 0.4, Color("d9b25a")], [15, 38, 15, 50, 0.4, Color("d9b25a")],
			[37, 38, 50, 38, 0.4, Color("d9b25a")], [37, 50, 50, 50, 0.4, Color("d9b25a")], [37, 38, 37, 50, 0.4, Color("d9b25a")],
			[50, 38, 50, 50, 0.4, Color("d9b25a")], [2, 20, 14, 20, 0.4, Color("d9b25a")], [2, 32, 14, 32, 0.4, Color("d9b25a")],
			[2, 20, 2, 32, 0.4, Color("d9b25a")], [14, 20, 14, 32, 0.4, Color("d9b25a")], [38, 20, 50, 20, 0.4, Color("d9b25a")],
			[38, 32, 50, 32, 0.4, Color("d9b25a")], [38, 20, 38, 32, 0.4, Color("d9b25a")], [50, 20, 50, 32, 0.4, Color("d9b25a")],
		],
		"dark": 0.5,
		"lamps": [[8, 8, 11], [44, 8, 11], [8, 44, 11], [44, 44, 11], [26, 26, 9], [8, 26, 10], [44, 26, 10], [26, 8, 12], [26, 42, 12]],
		"wall_ink": Color("d8b48c"),
		"litter": false,
		"walls": [
			[16, 1, 1, 5], [16, 10, 1, 6], [16, 36, 1, 6], [16, 46, 1, 5], [35, 1, 1, 5], [35, 10, 1, 6], [35, 36, 1, 6], [35, 46, 1, 5], [1, 15, 5, 1],
			[10, 15, 6, 1], [1, 36, 5, 1], [10, 36, 6, 1], [36, 15, 6, 1], [46, 15, 5, 1], [36, 36, 6, 1], [46, 36, 5, 1], [20, 20, 3, 1], [29, 20, 3, 1],
			[20, 31, 3, 1], [29, 31, 3, 1], [20, 21, 1, 2], [20, 29, 1, 2], [31, 21, 1, 2], [31, 29, 1, 2],
		],
		"props": [
			["table", 24, 24, 0], ["desk", 6, 8, 2], ["desk", 43, 8, 2], ["books", 2, 1, 2], ["books", 48, 1, 2], ["books", 5, 1, 2], ["books", 45, 1, 2],
			["plant", 1, 1, 0], ["plant", 50, 1, 0], ["couch", 10, 1, 2], ["couch", 39, 1, 2], ["globe", 12, 12, 0], ["globe", 38, 12, 0],
			["cabinets", 1, 10, 1], ["cabinets", 50, 10, 3], ["coats", 15, 1, 0], ["coats", 36, 1, 0], ["chart", 11, 5, 1], ["chart", 40, 5, 3],
			["desk", 6, 41, 0], ["desk", 43, 41, 0], ["books", 2, 50, 0], ["books", 48, 50, 0], ["books", 5, 50, 0], ["books", 45, 50, 0],
			["plant", 1, 50, 0], ["plant", 50, 50, 0], ["couch", 9, 50, 0], ["couch", 40, 50, 0], ["cup", 12, 38, 0], ["cup", 38, 38, 0],
			["cabinets", 1, 38, 1], ["cabinets", 50, 38, 3], ["coats", 15, 50, 0], ["coats", 36, 50, 0], ["chart", 11, 45, 3], ["chart", 40, 45, 1],
			["couch", 1, 22, 1], ["couch", 50, 22, 3], ["couch", 1, 27, 1], ["couch", 50, 27, 3], ["plant", 1, 20, 0], ["plant", 50, 20, 0],
			["plant", 1, 31, 0], ["plant", 50, 31, 0], ["books", 8, 17, 2], ["books", 42, 17, 2], ["books", 8, 34, 0], ["books", 42, 34, 0],
			["couch", 8, 25, 0], ["couch", 41, 25, 0], ["couch", 8, 22, 2], ["couch", 41, 22, 2], ["plant", 13, 23, 0], ["plant", 38, 23, 0],
			["globe", 12, 28, 0], ["globe", 38, 28, 0], ["plant", 17, 1, 0], ["plant", 34, 1, 0], ["plant", 17, 50, 0], ["plant", 34, 50, 0],
			["cabinets", 17, 12, 1], ["cabinets", 34, 12, 3], ["cabinets", 17, 37, 1], ["cabinets", 34, 37, 3], ["horn", 21, 37, 0], ["horn", 29, 37, 0],
			["plant", 21, 29, 0], ["plant", 30, 29, 0], ["plant", 21, 22, 0], ["plant", 30, 22, 0], ["chart", 21, 15, 0], ["chart", 29, 15, 0],
			["desk", 2, 12, 2], ["desk", 47, 12, 2], ["desk", 2, 46, 0], ["desk", 47, 46, 0], ["desk", 20, 44, 2], ["desk", 29, 44, 2], ["couch", 17, 33, 1],
			["couch", 34, 33, 3], ["cabinets", 17, 40, 1], ["cabinets", 34, 40, 3], ["desk", 8, 29, 0], ["desk", 41, 29, 0], ["screen", 18, 9, 1],
			["screen", 33, 9, 3], ["screen", 21, 16, 0], ["screen", 28, 16, 0], ["counter", 23, 10, 0], ["cup", 25, 43, 0],
		],
		"coolers": [[1, 5, 1], [20, 1, 2], [31, 1, 2], [50, 5, 3], [1, 25, 1], [50, 25, 3], [1, 46, 1], [50, 46, 3], [21, 50, 0]],
	},
}


## The run's layout. Anything missing or wrong is layout 1.
static func of(run: Dictionary) -> int:
	var picked: Variant = run.get("layout", FIRST)
	if not (picked is int or picked is float):
		return FIRST
	var number := int(picked)
	return number if number >= FIRST and number <= LAST else FIRST


## How many cells a thing takes: [wide, deep, the cells from its own south-west corner].
static func shape(thing: String, quarter_turns: int) -> Array:
	var plan: Array = SHAPES[thing]
	var wide := 0
	var deep := 0
	var cells: Array[Vector2i] = []
	if plan[0] is String:
		wide = (plan[0] as String).length()
		deep = plan.size()
		for row in deep:
			for x in wide:
				if (plan[row] as String)[x] == "#":
					cells.append(Vector2i(x, deep - 1 - row))
	else:
		wide = int(plan[0])
		deep = int(plan[1])
		for y in deep:
			for x in wide:
				cells.append(Vector2i(x, y))
	for _turn in posmod(quarter_turns, 4):
		for index in cells.size():
			cells[index] = Vector2i(deep - 1 - cells[index].y, cells[index].x)
		var kept := wide
		wide = deep
		deep = kept
	return [wide, deep, cells]


## One layout for one seed: the walls for the grid, and everything to build. Every second
## seed is the same office the other way round.
static func plan(layout: int, maze_seed: int) -> Dictionary:
	var table: Dictionary = LAYOUTS[layout]
	var mirrored := posmod(maze_seed, 2) == 1
	var cells := PackedByteArray()
	cells.resize(SPAN * SPAN)
	for index in SPAN:
		for edge in [0, SPAN - 1]:
			cells[edge * SPAN + index] = 1
			cells[index * SPAN + edge] = 1
	var walls: Array[Rect2i] = []
	for row: Array in table["walls"]:
		var wall := Rect2i(int(row[0]), int(row[1]), int(row[2]), int(row[3]))
		if mirrored:
			wall.position.x = SPAN - wall.position.x - wall.size.x
		walls.append(wall)
		for y in range(wall.position.y, wall.end.y):
			for x in range(wall.position.x, wall.end.x):
				cells[y * SPAN + x] = 1
	var props: Array[Dictionary] = []
	for row: Array in table["props"]:
		var turns := posmod(-int(row[3]), 4) if mirrored else int(row[3])
		var taken := shape(String(row[0]), turns)
		var left := SPAN - int(row[1]) - int(taken[0]) if mirrored else int(row[1])
		for cell: Vector2i in taken[2]:
			cells[(int(row[2]) + cell.y) * SPAN + left + cell.x] = 1
		props.append({"thing": String(row[0]), "turns": turns, "at": spot(float(left) + float(taken[0]) * 0.5, float(row[2]) + float(taken[1]) * 0.5)})
	var coolers: Array[Dictionary] = []
	for row: Array in table["coolers"]:
		var turns := posmod(-int(row[2]), 4) if mirrored else int(row[2])
		var x := SPAN - 1 - int(row[0]) if mirrored else int(row[0])
		cells[int(row[1]) * SPAN + x] = 1
		coolers.append({"at": spot(float(x) + 0.5, float(row[1]) + 0.5), "h": float(turns) * 90.0})
	# As in the original: Cogs keep out of the elevator's end and stay in their own quarter.
	for y in range(1, 7):
		for x in range(18, 34):
			cells[y * SPAN + x] = maxi(cells[y * SPAN + x], 2) if cells[y * SPAN + x] == 0 else 1
	for index in SPAN:
		for at: int in [26 * SPAN + index, index * SPAN + 26]:
			if cells[at] == 0:
				cells[at] = 2
	return {"layout": layout, "mirrored": mirrored, "cells": cells, "walls": walls, "props": props, "coolers": coolers}


## A place counted in cells, in the maze's own space.
static func spot(x: float, y: float) -> Vector3:
	return Vector3((x - 26.0) * 3.0, 0.0, (26.0 - y) * 3.0)


## The models and pictures only this layout needs.
static func files(layout: int) -> PackedStringArray:
	var found := PackedStringArray()
	if not LAYOUTS.has(layout):
		return found
	var table: Dictionary = LAYOUTS[layout]
	found.append(WALL_ART)
	found.append(STAND)
	if table.get("litter", false) == true:
		found.append(LITTER)
	for zone: Dictionary in table["floors"]:
		if not found.has(String(zone["art"])):
			found.append(String(zone["art"]))
	for row: Array in table["props"]:
		if not found.has(model(String(row[0]))):
			found.append(model(String(row[0])))
	return found


static func model(thing: String) -> String:
	return PARTS + "maze_%s.res" % thing
