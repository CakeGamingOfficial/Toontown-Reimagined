extends RefCounted

## The bright controls on the Options and Developer pages: icon tabs, sliding
## switches, tube sliders, pickers with an arrow on each side, and glossy buttons.
## They draw themselves, so they stay sharp at any book size.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const INK := Color(0.16, 0.12, 0.3)
const GREEN := Color(0.3, 0.76, 0.3)
const RED := Color(0.93, 0.32, 0.28)
const BLUE := Color(0.22, 0.6, 0.96)
const YELLOW := Color(1.0, 0.8, 0.15)
const GREY := Color(0.66, 0.67, 0.74)

## A photo of the real Sprocket. The drawing below stands in for it when it is missing.
const _SPROCKET := "res://assets/buildings/field_office/sprocket_icon.png"
const _BOUNTY_BADGE := "res://assets/gui/bounty/badge.png"
const _ICONS := {
	"paw": "<g fill='#c98a4a'><ellipse cx='32' cy='41' rx='15' ry='13'/><ellipse cx='11' cy='29' rx='6' ry='8'/><ellipse cx='24' cy='16' rx='6.500' ry='9'/><ellipse cx='40' cy='16' rx='6.500' ry='9'/><ellipse cx='53' cy='29' rx='6' ry='8'/></g>",
	"fireworks": "<g stroke-linecap='round' stroke-width='5'><path d='M32 25V7M32 25l13-13M32 25h18M32 25l13 13M32 25L19 12M32 25H14M32 25L19 38' stroke='#ff5a78'/><path d='M32 34q-3 12 2 24' fill='none' stroke='#ffc525'/></g><circle cx='32' cy='25' r='6' fill='#ffe04a'/><circle cx='10' cy='47' r='4' fill='#4aa3ff' stroke-width='2.500'/><circle cx='53' cy='49' r='4' fill='#4cc04c' stroke-width='2.500'/>",
	"audio": "<path d='M8 24h11l15-13v42L19 40H8z' fill='#fff'/><path d='M42 22q8 10 0 20M49 14q14 18 0 36' fill='none' stroke-linecap='round'/>",
	"controls": "<path d='M18 18h28q12 0 14 18t-7 14q-5-1-10-10H21q-5 9-10 10-9 4-7-14t14-18z' fill='#fff'/><path d='M20 24v12M14 30h12' stroke-linecap='round'/><circle cx='43' cy='26' r='2.4' fill='#ff5a4d'/><circle cx='49' cy='33' r='2.4' fill='#38b54a'/>",
	"video": "<rect x='6' y='11' width='52' height='34' rx='5' fill='#fff'/><rect x='12' y='17' width='40' height='22' rx='2' fill='#7fd4ff'/><path d='M14 39l11-13 8 8 6-6 12 11z' fill='#4cc04c' stroke-width='2'/><path d='M22 55h20M32 45v10' stroke-linecap='round'/>",
	"chat": "<path d='M12 9h40q7 0 7 7v20q0 7-7 7H32L17 56V43h-5q-7 0-7-7V16q0-7 7-7z' fill='#fff'/><circle cx='20' cy='26' r='3' fill='#ff7ab8'/><circle cx='32' cy='26' r='3' fill='#ffc525'/><circle cx='44' cy='26' r='3' fill='#4aa3ff'/>",
	"play": "<path d='M32 5l8 17 19 2-14 13 4 19-17-10-17 10 4-19L5 24l19-2z' fill='#ffe04a'/>",
	"ui": "<rect x='6' y='8' width='52' height='48' rx='6' fill='#fff'/><path d='M6 14q0-6 6-6h40q6 0 6 6v7H6z' fill='#ffc525'/><path d='M14 31h18M14 40h26M14 49h14' stroke-linecap='round'/>",
	"tools": "<path d='M47 7a14 14 0 0 0-18 17L8 45a7.500 7.500 0 0 0 11 11l21-21A14 14 0 0 0 57 17l-9 8-7-2-2-7z' fill='#fff'/><circle cx='14' cy='50' r='2' fill='#ffc525'/>",
	"tasks": "<path d='M14 7h31q6 0 6 6v44H20q-6 0-6-6z' fill='#fff6d0'/><path d='M22 20h21M22 30h21M22 40h13' stroke-linecap='round'/><path d='M8 13q0-6 6-6t6 6v6H8z' fill='#ffc525'/>",
	"cogs": "<path d='M27 5h10l2 8 6 3 7-4 7 8-5 7 2 6 8 2v9l-8 2-3 6 4 7-8 7-7-5-5 2-2 8H27l-2-8-6-3-7 4-7-8 5-7-3-5-7-2v-9l8-2 2-6-4-7 8-7 7 5 5-2z' fill='#c3c9d6' transform='translate(3 3) scale(.9)'/><circle cx='32' cy='33' r='9' fill='#fff'/>",
	"badge": "<path d='M32 6l7.500 16 17.500 2-13 12 3.500 17.500L32 45l-15.500 8.500L20 36 7 24l17.500-2z' fill='#ffc93c'/><g fill='#ffc93c'><circle cx='32' cy='7' r='5'/><circle cx='56' cy='24' r='5'/><circle cx='47' cy='53' r='5'/><circle cx='17' cy='53' r='5'/><circle cx='8' cy='24' r='5'/></g><circle cx='32' cy='32' r='11' fill='#8a5a2a' stroke-width='2'/><g fill='#fff2d0' stroke='none'><ellipse cx='32' cy='35.500' rx='5' ry='4.200'/><ellipse cx='25.500' cy='31.500' rx='1.900' ry='2.600'/><ellipse cx='29.700' cy='28' rx='2' ry='2.800'/><ellipse cx='34.300' cy='28' rx='2' ry='2.800'/><ellipse cx='38.500' cy='31.500' rx='1.900' ry='2.600'/></g>",
	"sprocket": "<path d='M25.9 11.4L28.5 9.8L30.3 3.0L33.7 3.0L35.5 9.8L38.1 11.4L41.1 11.4L46.3 6.7L49.0 8.5L46.9 15.2L48.2 17.9L50.8 19.6L57.6 18.5L59.0 21.5L53.7 25.9L53.3 28.9L54.5 31.7L60.9 34.5L60.4 37.8L53.5 38.6L51.6 40.9L51.1 43.9L55.0 49.7L52.8 52.2L46.5 49.2L43.6 50.1L41.6 52.4L41.7 59.3L38.6 60.2L34.9 54.3L32.0 53.5L29.1 54.3L25.4 60.2L22.3 59.3L22.4 52.4L20.4 50.1L17.5 49.2L11.2 52.2L9.0 49.7L12.9 43.9L12.4 40.9L10.5 38.6L3.6 37.8L3.1 34.5L9.5 31.7L10.7 28.9L10.3 25.9L5.0 21.5L6.4 18.5L13.2 19.6L15.8 17.9L17.1 15.2L15.0 8.5L17.7 6.7L22.9 11.4z' fill='#e2a233'/><circle cx='32' cy='32' r='18.500' fill='#ffd873' stroke='#9a6414' stroke-width='2'/><g fill='#6b430d' stroke='#9a6414' stroke-width='1.500'><circle cx='32.0' cy='18.4' r='3.6'/><circle cx='44.9' cy='27.8' r='3.6'/><circle cx='40.0' cy='43.0' r='3.6'/><circle cx='24.0' cy='43.0' r='3.6'/><circle cx='19.1' cy='27.8' r='3.6'/></g><circle cx='32' cy='32' r='7' fill='#e2a233' stroke='#9a6414' stroke-width='2'/><circle cx='32' cy='32' r='3' fill='#6b430d' stroke='none'/><path d='M17 25q4-8 12-9' fill='none' stroke='#fff' stroke-width='2.500' stroke-linecap='round'/>",
	"toons": "<circle cx='15' cy='15' r='10' fill='#3a3a4a'/><circle cx='49' cy='15' r='10' fill='#3a3a4a'/><circle cx='32' cy='36' r='22' fill='#ffd9a8'/><ellipse cx='25' cy='31' rx='4' ry='6' fill='#fff' stroke-width='2.500'/><ellipse cx='39' cy='31' rx='4' ry='6' fill='#fff' stroke-width='2.500'/><path d='M20 43q12 12 24 0' fill='none' stroke-linecap='round'/><circle cx='32' cy='40' r='3' fill='#3a3a4a'/>",
	"outfits": "<path d='M22 8q10 8 20 0l16 9-7 14-7-3v28H20V28l-7 3-7-14z' fill='#38d0d6'/><path d='M32 24l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z' fill='#ffe04a' stroke-width='2'/>",
	"catalog": "<path d='M6 12q14-6 26 3 12-9 26-3v41q-14-5-26 3-12-8-26-3z' fill='#fff'/><path d='M32 15v41' stroke-width='2.500'/><path d='M12 20q6-4 12 1 2 8-6 9-9-1-6-10zM40 36q8-5 12 1 1 8-6 8-8-1-6-9z' fill='#3a3a4a' stroke-width='1.500'/><path d='M40 22q6-3 12 0M12 41q6-3 12 0' stroke-linecap='round'/>",
	"gags": "<path d='M6 36h52l-7 17H13z' fill='#e0a04a'/><path d='M4 36q2-9 11-8 3-10 13-9 9-10 18 0 10-1 10 9 6 2 5 8z' fill='#fff'/><circle cx='34' cy='14' r='6' fill='#ff4a4a'/>",
	"words": "<path d='M10 58L6 54 36 24l4 4z' fill='#8a5a2a'/><path d='M43 5l4 10 11 1-8 7 3 11-10-6-9 6 2-11-8-7 11-1z' fill='#ffe04a'/>",
	"names": "<rect x='5' y='15' width='54' height='36' rx='7' fill='#ff5a78'/><rect x='10' y='27' width='44' height='18' rx='3' fill='#fff' stroke-width='2.500'/><path d='M16 37q4-9 7 0t7 0 7 0 10-1' fill='none' stroke-linecap='round'/><circle cx='32' cy='12' r='4' fill='#ffc525'/>",
	"console": "<rect x='5' y='9' width='54' height='46' rx='6' fill='#2b2b4a'/><path d='M14 22l9 9-9 9M29 42h17' stroke='#8dff8d' fill='none' stroke-linecap='round'/>",
	"bucket": "<path d='M9 21h46l-7 37H16z' fill='#ffd23c'/><path d='M10 28h44M13 42h38' stroke-width='2.500'/><ellipse cx='32' cy='20' rx='23' ry='8' fill='#6fd0ff'/><path d='M9 20q23 40 46 0' fill='none' stroke-width='4.500'/><path d='M9 20q23 40 46 0' fill='none' stroke='#ff6a5a' stroke-width='1.500'/>",
	"album": "<path d='M8 9h42q7 0 7 7v40H15q-7 0-7-7z' fill='#4aa3ff'/><path d='M15 9v40q-7 0-7 4' fill='none'/><rect x='22' y='17' width='28' height='22' rx='3' fill='#fff'/><path d='M27 28q8-8 15 0l4-4v8l-4-4q-7 8-15 0z' fill='#ffa03c' stroke-width='2'/>",
	"trophy": "<path d='M16 12H6q0 18 14 18M48 12h10q0 18-14 18' fill='none'/><path d='M15 6h34v14q0 18-17 18T15 20z' fill='#ffd23c'/><path d='M28 37h8l3 11H25z' fill='#e8a820'/><rect x='17' y='47' width='30' height='11' rx='3' fill='#b06a34'/><path d='M22 12v9' stroke='#fff' stroke-linecap='round'/>",
	"ticket": "<path d='M6 23l43-13 3 10q-6 3-4 8t8 4l3 9-43 14-3-10q6-3 4-8t-8-4z' fill='#ffd23c'/><path d='M39 15l8 27' stroke-width='2.500' stroke-dasharray='4 4'/><path d='M26 25l3 6 7 0-5 5 2 7-6-3-6 4 1-7-5-5 7-1z' fill='#ff5a78' stroke-width='2.200'/>",
	"basket": "<path d='M13 32q0-26 19-26t19 26' fill='none' stroke-width='7'/><path d='M13 32q0-26 19-26t19 26' fill='none' stroke='#e0a04a' stroke-width='2.500'/><circle cx='22' cy='27' r='8' fill='#ff7ab8'/><circle cx='42' cy='27' r='8' fill='#ffe04a'/><circle cx='32' cy='23' r='8' fill='#ff5a4d'/><path d='M6 31h52l-7 27H13z' fill='#e0a04a'/><path d='M9 41h46M11 50h42M24 32l3 26M40 32l-3 26' stroke-width='2.200'/>",
	"sack": "<path d='M24 20L17 7l9 4 6-5 6 5 9-4-7 13q16 10 16 25 0 13-13 13H21Q8 58 8 45q0-15 16-25z' fill='#e6bd78'/><path d='M22 20h20' stroke-linecap='round'/><circle cx='32' cy='41' r='11' fill='#fff'/><path d='M32 48V38q-6 0-7-6 7 0 7 6 0-6 7-7 0 7-7 7' fill='#4cc04c' stroke-width='2'/>",
	"watch": "<rect x='27' y='3' width='10' height='9' rx='2' fill='#c3c9d6'/><path d='M50 13l5 5' stroke-width='6' stroke-linecap='round'/><circle cx='32' cy='36' r='22' fill='#ff5a4d'/><circle cx='32' cy='36' r='15' fill='#fff'/><path d='M32 27v9l7 4' fill='none' stroke-linecap='round'/>",
	"kart": "<path d='M5 41l7-13h13l5-9h9l3 9 17 5v9z' fill='#ff5a4d'/><path d='M27 28h12' stroke-linecap='round'/><circle cx='17' cy='45' r='10' fill='#3a3a4a'/><circle cx='17' cy='45' r='4' fill='#fff'/><circle cx='48' cy='45' r='10' fill='#3a3a4a'/><circle cx='48' cy='45' r='4' fill='#fff'/>",
	"flag": "<path d='M20 58V7' stroke-width='6' stroke-linecap='round'/><path d='M22 9l32 11-32 13z' fill='#ff5a4d'/><ellipse cx='34' cy='56' rx='25' ry='4' fill='#4cc04c'/><circle cx='43' cy='49' r='6' fill='#fff'/>",
	"calendar": "<rect x='6' y='11' width='52' height='46' rx='6' fill='#fff'/><path d='M6 17q0-6 6-6h40q6 0 6 6v8H6z' fill='#ff5a4d'/><path d='M19 5v11M45 5v11' stroke-width='5' stroke-linecap='round'/><path d='M16 34h6M29 34h6M42 34h6M16 45h6M29 45h6' stroke-width='5'/><path d='M42 45h6' stroke='#38b54a' stroke-width='7'/>",
	"party": "<path d='M21 38q-3 10 5 19M43 38q3 10-5 19' fill='none' stroke-width='2.500'/><ellipse cx='20' cy='22' rx='13' ry='16' fill='#ff5a78'/><ellipse cx='44' cy='22' rx='13' ry='16' fill='#4aa3ff'/><path d='M14 16q2-5 6-5M38 16q2-5 6-5' stroke='#fff' fill='none' stroke-linecap='round'/>",
	"letter": "<rect x='5' y='13' width='54' height='38' rx='5' fill='#fff6d0'/><path d='M7 16l25 21 25-21' fill='none'/><circle cx='32' cy='38' r='8' fill='#ff5a78'/>",
	"cards": "<rect x='9' y='11' width='32' height='44' rx='5' fill='#4aa3ff' transform='rotate(-12 25 33)'/><rect x='23' y='10' width='32' height='44' rx='5' fill='#fff' transform='rotate(8 39 32)'/><path d='M39 20l3.500 8 8.500.6-6.500 5.700 2 8.500-7.500-4.600-7.500 4.600 2-8.500-6.500-5.700 8.500-.6z' fill='#ff5a78' stroke-width='2.500'/>",
	"slip": "<rect x='13' y='8' width='36' height='48' rx='3' fill='#ff9cc8' transform='rotate(9 31 32)'/><rect x='13' y='8' width='36' height='48' rx='3' fill='#ffc4de' transform='rotate(-5 31 32)'/><g transform='rotate(-5 31 32)'><path d='M20 18h22M20 26h22M20 34h13' stroke-linecap='round' stroke-width='3'/><path d='M33 47l12-9M33 38l12 9' stroke='#e0305a' stroke-width='5' stroke-linecap='round'/></g>",
	"shout": "<path d='M8 25h12l27-15v42L20 40H8q-4 0-4-4v-7q0-4 4-4z' fill='#ff5a78'/><path d='M12 40h11l4 17H16z' fill='#fff'/><path d='M20 25v15' fill='none'/><path d='M53 21l7-5M54 31h8M53 41l7 5' stroke-linecap='round'/>",
	"summons": "<path d='M13 6h33q6 0 6 6v36H19q-6 0-6-6z' fill='#fff6d0'/><path d='M13 42q0 13-7 13h36q8 0 8-8' fill='#fff6d0'/><path d='M21 17h22M21 26h15' stroke-linecap='round'/><circle cx='42' cy='38' r='9' fill='#ff5a4d'/><path d='M42 33v10M37 38h10' stroke='#fff' stroke-width='3' stroke-linecap='round'/>",
	"building": "<path d='M13 58V16l19-10 19 10v42z' fill='#8d94a8'/><path d='M20 24h8v8h-8zM36 24h8v8h-8zM20 38h8v8h-8zM36 38h8v8h-8z' fill='#ffe04a' stroke-width='2.500'/><path d='M28 58V50h8v8' fill='#3a3a4a'/><path d='M6 58h52' stroke-linecap='round'/>",
	"invasion": "<g stroke-width='3'><path d='M4 57q0-18 12-18t12 18zM36 57q0-18 12-18t12 18z' fill='#6d7590'/><circle cx='16' cy='30' r='9' fill='#c3c9d6'/><circle cx='48' cy='30' r='9' fill='#c3c9d6'/><path d='M16 59q0-23 16-23t16 23z' fill='#8d94a8'/><circle cx='32' cy='23' r='12' fill='#e3e7f0'/><path d='M27 21h1M36 21h1M27 28h10' stroke-linecap='round'/><path d='M32 37l-4 7 4 13 4-13z' fill='#ff5a4d'/></g>",
	"beans": "<path d='M9 26q3-14 16-12 12 3 8 14-3 7-12 5-13-1-12-7z' fill='#ff5a78'/><path d='M34 22q8-10 18-2 8 9-1 16-7 4-13-2-9-5-4-12z' fill='#4cc04c'/><path d='M17 46q3-13 16-10 13 4 8 14-4 8-13 5-13-2-11-9z' fill='#ffc525'/><path d='M15 23q3-4 8-3M41 23q4-3 7 0M24 43q3-3 8-2' stroke='#fff' fill='none' stroke-linecap='round'/>",
	"ray": "<path d='M6 24h30l8 6-8 8H22l-4 15H8l3-15q-5 0-5-14z' fill='#b06ae0'/><path d='M47 22l9-6M49 31h11M47 39l9 7' stroke='#ff9a2a' stroke-width='5' stroke-linecap='round'/><circle cx='17' cy='31' r='4' fill='#fff'/>",
}

static var _pictures := {}
static var _themes := {}


static func icon(id: String) -> Texture2D:
	if id == "sprocket" and not _pictures.has(id) and ResourceLoader.exists(_SPROCKET):
		_pictures[id] = load(_SPROCKET)
	if id == "badge" and not _pictures.has(id) and ResourceLoader.exists(_BOUNTY_BADGE):
		# Kept, since a drawing goes blank once its picture is let go.
		_pictures[id] = load(_BOUNTY_BADGE)
	if not _pictures.has(id):
		var image := Image.new()
		var body := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 64 64' width='96' height='96'><g stroke='#291f4d' stroke-width='3.500' stroke-linejoin='round'>%s</g></svg>" % String(_ICONS.get(id, ""))
		if image.load_svg_from_string(body) != OK:
			return null
		image.generate_mipmaps()
		_pictures[id] = ImageTexture.create_from_image(image)
	return _pictures[id]


## The sign over a page: its name on a ribbon with folded ends.
static func ribbon(on: CanvasItem, words: String, middle: Vector2, px: int, tint: Color) -> void:
	var wide := ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var band := Rect2(middle.x - wide * 0.5 - px * 0.9, middle.y - px * 0.6, wide + px * 1.8, px * 1.22)
	for side: float in [-1.0, 1.0]:
		var near := band.get_center().x + side * (band.size.x * 0.5 - px * 0.3)
		var tip := near + side * px * 1.15
		var top := band.position.y + px * 0.2
		var foot := band.end.y + px * 0.1
		on.draw_colored_polygon(PackedVector2Array([Vector2(near, top), Vector2(tip, top), Vector2(tip - side * px * 0.4, (top + foot) * 0.5), Vector2(tip, foot), Vector2(near, foot)]), tint.darkened(0.35))
	_ART.blob(on, band.grow(px * 0.06), px * 0.36, _ART.INK, _ART.INK)
	_ART.blob(on, band, px * 0.32, tint.lightened(0.35), tint.darkened(0.08))
	_ART.write(on, words, band.get_center(), int(px * 0.9), band.size.x * 0.94, Color.WHITE, _ART.INK, int(px * 0.26))


## Typing lines, lists, menus and scroll bars to match, in one color and size.
static func dress(tint: Color, px: int) -> Theme:
	var key := "%s %d" % [tint.to_html(false), px]
	if _themes.has(key):
		return _themes[key]
	var theme := Theme.new()
	theme.default_font = ToonGui.font()
	theme.default_font_size = px
	var sides := Vector2(px * 0.5, px * 0.2)
	var plain := _BOX.make(Color.WHITE, _ART.PAPER, tint.lerp(GREY, 0.45), 2.0, 8.0, sides, false)
	var lit := _BOX.make(Color.WHITE, Color.WHITE, YELLOW.darkened(0.05), 2.5, 8.0, sides, false)
	for kind: String in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", kind, plain)
		theme.set_stylebox("read_only", kind, plain)
		theme.set_stylebox("focus", kind, lit)
		theme.set_color("font_color", kind, INK)
		theme.set_color("font_readonly_color", kind, INK)
		theme.set_color("font_uneditable_color", kind, INK)
		theme.set_color("font_placeholder_color", kind, Color(INK, 0.45))
		theme.set_color("caret_color", kind, INK)
		theme.set_color("selection_color", kind, Color(tint.lightened(0.3), 0.6))
		theme.set_color("font_selected_color", kind, INK)
	theme.set_stylebox("normal", "RichTextLabel", plain)
	theme.set_color("default_color", "RichTextLabel", INK)
	for state: String in ["normal_font", "bold_font", "mono_font"]:
		theme.set_font(state, "RichTextLabel", ToonGui.font())
	theme.set_font_size("normal_font_size", "RichTextLabel", px)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var face := tint.lightened(0.55 if state != "hover" else 0.75)
		theme.set_stylebox(state, "OptionButton", _BOX.make(face.lightened(0.5), face, tint.darkened(0.1), 2.0, 8.0, sides, false, true))
		theme.set_stylebox(state, "Button", _BOX.button(tint.lightened(0.15 if state == "hover" else 0.0), sides, 8.0))
		theme.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	theme.set_stylebox("hover_pressed", "CheckButton", StyleBoxEmpty.new())
	theme.set_icon("arrow", "OptionButton", _drawn("arrow", tint))
	theme.set_constant("arrow_margin", "OptionButton", int(px * 0.5))
	theme.set_icon("checked", "CheckButton", _drawn("on", GREEN))
	theme.set_icon("unchecked", "CheckButton", _drawn("off", GREY))
	for kind: String in ["OptionButton", "CheckButton", "Button"]:
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			theme.set_color(state, kind, INK)
	theme.set_stylebox("panel", "ItemList", _BOX.make(Color.WHITE, _ART.PAPER, tint, 3.0, 12.0, Vector2(6.0, 6.0), false))
	theme.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	for state: String in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		theme.set_stylebox(state, "ItemList", _BOX.make(tint.lightened(0.45), tint.lightened(0.1), tint.darkened(0.3), 1.5, 7.0, Vector2(4.0, 1.0), false))
	theme.set_stylebox("hovered", "ItemList", _BOX.make(tint.lightened(0.8), tint.lightened(0.7), Color.TRANSPARENT, 0.0, 7.0, Vector2(4.0, 1.0), false))
	theme.set_color("font_color", "ItemList", INK)
	theme.set_color("font_hovered_color", "ItemList", INK)
	theme.set_color("font_selected_color", "ItemList", INK)
	theme.set_color("font_hovered_selected_color", "ItemList", INK)
	theme.set_color("guide_color", "ItemList", Color(tint, 0.18))
	theme.set_constant("v_separation", "ItemList", int(px * 0.35))
	theme.set_color("font_color", "Label", INK)
	theme.set_stylebox("panel", "PopupMenu", _BOX.make(Color.WHITE, _ART.PAPER, tint, 3.0, 10.0, Vector2(8.0, 8.0), false))
	theme.set_stylebox("hover", "PopupMenu", _BOX.make(YELLOW.lightened(0.5), YELLOW.lightened(0.2), Color.TRANSPARENT, 0.0, 6.0, Vector2(4.0, 1.0), false))
	theme.set_color("font_color", "PopupMenu", INK)
	theme.set_color("font_hover_color", "PopupMenu", INK)
	theme.set_stylebox("panel", "TooltipPanel", _BOX.make(Color.WHITE, _ART.PAPER, YELLOW.darkened(0.1), 2.5, 9.0, Vector2(9.0, 6.0), false))
	theme.set_color("font_color", "TooltipLabel", INK)
	theme.set_font_size("font_size", "TooltipLabel", maxi(px - 2, 11))
	for bar: String in ["VScrollBar", "HScrollBar"]:
		var room := Vector2(5.0, 0.0) if bar == "VScrollBar" else Vector2(0.0, 5.0)
		theme.set_stylebox("scroll", bar, _BOX.make(Color(INK, 0.1), Color(INK, 0.1), Color.TRANSPARENT, 0.0, 6.0, room, false))
		theme.set_stylebox("scroll_focus", bar, theme.get_stylebox("scroll", bar))
		theme.set_stylebox("grabber", bar, _BOX.make(tint.lightened(0.3), tint, INK, 1.5, 6.0, room, false))
		theme.set_stylebox("grabber_highlight", bar, _BOX.make(YELLOW.lightened(0.4), YELLOW, INK, 1.5, 6.0, room, false))
		theme.set_stylebox("grabber_pressed", bar, theme.get_stylebox("grabber_highlight", bar))
	_themes[key] = theme
	return theme


static func _drawn(what: String, tint: Color) -> Texture2D:
	var hue := "#" + tint.to_html(false)
	var body := "<path d='M3 6l9 10 9-10z' fill='%s' stroke='#291f4d' stroke-width='2' stroke-linejoin='round'/>" % hue
	var wide := 24
	if what != "arrow":
		wide = 46
		body = "<rect x='1.500' y='1.500' width='43' height='21' rx='10.500' fill='%s' stroke='#291f4d' stroke-width='2'/><circle cx='%d' cy='12' r='8' fill='#fff' stroke='#291f4d' stroke-width='2'/>" % [hue, 33 if what == "on" else 13]
	var image := Image.new()
	image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='24'>%s</svg>" % [wide, body])
	return ImageTexture.create_from_image(image)


## Something to press. The parts below only change how it looks.
class Press extends TextureButton:
	var caption := ""
	var tint := YELLOW
	var px := 16

	func _init(words := "", color := YELLOW) -> void:
		caption = words
		tint = color
		ignore_texture_size = true
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ToonGui.button_sounds(self)

	func say(words: String) -> void:
		if caption != words:
			caption = words
			queue_redraw()

	func recolor(color: Color) -> void:
		if tint != color:
			tint = color
			queue_redraw()

	func put(area: Rect2, letters: int) -> void:
		position = area.position
		size = area.size
		px = letters
		queue_redraw()

	func sunk() -> bool:
		return get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED

	func lit() -> bool:
		return is_hovered() and not disabled


## A glossy button with words on it. The marked one of a pair keeps a gold rim.
class Push extends Press:
	var marked := false

	func mark(on: bool) -> void:
		if marked != on:
			marked = on
			queue_redraw()

	func _draw() -> void:
		var face := tint
		if disabled:
			face = GREY.lightened(0.3)
		elif lit():
			face = tint.lightened(0.2)
		var drop := size.y * 0.07
		var area := Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0 - drop)
		if sunk():
			area.position.y += drop * 0.8
			face = tint.darkened(0.08)
		else:
			_ART.shape(self, Rect2(area.position + Vector2(0.0, drop), area.size), area.size.y * 0.42, tint.darkened(0.4), tint.darkened(0.4), Color(INK, 0.9), 1.5)
		var rim := maxf(size.y * 0.06, 1.8)
		_ART.shape(self, area, area.size.y * 0.42, face.lightened(0.42), face, INK, rim)
		if marked:
			_ART.shape(self, area.grow(-rim), area.size.y * 0.38, Color.TRANSPARENT, Color.TRANSPARENT, Color.WHITE, rim * 0.9)
		var shine := Color(1.0, 1.0, 1.0, 0.45)
		_ART.blob(self, Rect2(area.position + Vector2(area.size.y * 0.4, area.size.y * 0.13), Vector2(maxf(area.size.x - area.size.y * 0.8, 3.0), area.size.y * 0.2)), area.size.y * 0.1, shine, Color(1.0, 1.0, 1.0, 0.1))
		_ART.fit(self, caption, area.get_center(), mini(px, int(area.size.y / 1.45)), area.size.x - area.size.y * 0.5, Color(INK, 0.5 if disabled else 1.0))


## A tab with a picture over its name. The open one is bigger and joins the page.
class Tab extends Press:
	var picture: Texture2D
	var open := false

	func _enter_tree() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func choose(on: bool) -> void:
		if open != on:
			open = on
			queue_redraw()

	func _draw() -> void:
		var lift := 0.0 if open or lit() else size.y * 0.1
		var area := Rect2(1.5, 1.5 + lift, size.x - 3.0, size.y - 3.0 + size.y * 0.3)
		var top := tint.lightened(0.45 if open else 0.62)
		var foot := tint if open else tint.lightened(0.3)
		if lit() and not open:
			top = tint.lightened(0.55)
			foot = tint.lightened(0.12)
		_ART.shape(self, area, size.y * 0.2, top, foot, INK, 2.4)
		if open:
			_ART.shape(self, area.grow(-2.6), size.y * 0.17, Color.TRANSPARENT, Color.TRANSPARENT, _ART.GOLD, 2.4)
		var side := size.y * 0.5
		var hub := Vector2(size.x * 0.5, lift * 0.7 + size.y * 0.33)
		if picture != null:
			draw_texture_rect(picture, Rect2(hub - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
		var letters := int(size.y * 0.27)
		_ART.fit(self, caption, Vector2(size.x * 0.5, size.y * (0.79 if lift <= 0.0 else 0.8)), mini(px, letters), size.x - 8.0, Color.WHITE, 0.5, INK, maxi(int(letters * 0.34), 3))


## Slides to green when it is on.
class Switch extends Press:
	var on := false
	var _slide := 0.0
	var _glide: Tween

	func turn(to: bool, glide := true) -> void:
		var goal := 1.0 if to else 0.0
		if on == to and is_equal_approx(_slide, goal):
			return
		on = to
		if _glide != null:
			_glide.kill()
		if glide and is_visible_in_tree():
			_glide = create_tween()
			_glide.tween_method(_slip, _slide, goal, 0.14).set_trans(Tween.TRANS_SINE)
		else:
			_slip(goal)

	func _slip(to: float) -> void:
		_slide = to
		queue_redraw()

	func _draw() -> void:
		var area := Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0)
		var face := GREY.lerp(GREEN, _slide)
		if lit():
			face = face.lightened(0.15)
		var line := maxf(size.y * 0.07, 1.8)
		_ART.shape(self, area, area.size.y * 0.5, face.darkened(0.12), face.lightened(0.25), INK, line)
		var by := area.size.y * 0.5
		var room := area.size.x - by * 2.0
		var letters := int(size.y * 0.5)
		if _slide > 0.5:
			_ART.fit(self, "On", Vector2(area.position.x + room * 0.5 + by * 0.15, area.get_center().y), letters, room, Color.WHITE, 0.5, INK, maxi(int(letters * 0.3), 3))
		else:
			_ART.fit(self, "Off", Vector2(area.end.x - room * 0.5 - by * 0.15, area.get_center().y), letters, room, Color.WHITE, 0.5, INK, maxi(int(letters * 0.3), 3))
		var knob := Vector2(area.position.x + by + room * _slide, area.get_center().y)
		draw_circle(knob, by * 0.98, INK, true, -1.0, true)
		draw_circle(knob, by * 0.98 - line, _ART.GOLD, true, -1.0, true)
		draw_circle(knob - Vector2(0.0, by * 0.1), by * 0.62, _ART.GOLD.lightened(0.5), true, -1.0, true)


## One arrow of a picker.
class Arrow extends Press:
	var left := false

	func _draw() -> void:
		var hub := size * 0.5 + (Vector2(0.0, 1.0) if sunk() else Vector2.ZERO)
		var by := minf(size.x, size.y) * 0.5 - 1.5
		var face := tint.lightened(0.25) if lit() else tint
		var fade := 0.35 if disabled else 1.0
		draw_circle(hub, by, Color(INK, fade), true, -1.0, true)
		draw_circle(hub, by * 0.86, Color(face, fade), true, -1.0, true)
		draw_circle(hub - Vector2(0.0, by * 0.22), by * 0.56, Color(face.lightened(0.35), fade * 0.8), true, -1.0, true)
		var way := -1.0 if left else 1.0
		draw_colored_polygon(PackedVector2Array([hub + Vector2(way * by * 0.52, 0.0), hub + Vector2(-way * by * 0.3, -by * 0.52), hub + Vector2(-way * by * 0.3, by * 0.52)]), Color(1.0, 1.0, 1.0, fade))


## The middle of a picker, or one key on the Controls page.
class Face extends Press:
	var fill := Color.WHITE
	var live := false

	func color(to: Color) -> void:
		if fill != to:
			fill = to
			queue_redraw()

	func listen(to: bool) -> void:
		if live != to:
			live = to
			queue_redraw()

	func _draw() -> void:
		var shown := BLUE.lightened(0.45) if live else fill
		if lit():
			shown = shown.lerp(YELLOW.lightened(0.35), 0.55)
		var area := Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0)
		_ART.shape(self, area, size.y * 0.28, shown.lightened(0.3), shown, tint.darkened(0.35), maxf(size.y * 0.06, 1.8))
		var bright := shown.get_luminance()
		_ART.fit(self, caption, area.get_center(), mini(px, int(size.y / 1.45)), area.size.x - size.y * 0.35, INK if bright > 0.35 else Color.WHITE)


## A choice with an arrow on each side. Pressing the words moves on one too.
class Picker extends Control:
	signal stepped(by: int)

	var back := Arrow.new()
	var next := Arrow.new()
	var face := Face.new()

	func _init(tint := BLUE) -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		back.left = true
		for part: Press in [back, face, next]:
			part.tint = tint
			add_child(part)
		back.pressed.connect(func() -> void: stepped.emit(-1))
		next.pressed.connect(func() -> void: stepped.emit(1))
		face.pressed.connect(func() -> void: stepped.emit(1))

	func put(area: Rect2, letters: int) -> void:
		position = area.position
		size = area.size
		var tall := area.size.y
		back.put(Rect2(0.0, 0.0, tall, tall), letters)
		next.put(Rect2(area.size.x - tall, 0.0, tall, tall), letters)
		face.put(Rect2(tall + 4.0, 0.0, area.size.x - tall * 2.0 - 8.0, tall), letters)

	func say(words: String) -> void:
		face.say(words)

	func ends(at_start: bool, at_end: bool) -> void:
		back.disabled = at_start
		next.disabled = at_end
		back.queue_redraw()
		next.queue_redraw()


## A slider that fills like the bars on the other pages.
class Tube extends HSlider:
	static var _blank: Texture2D
	var tint := YELLOW

	func _init(least := 0.0, most := 100.0, by := 1.0) -> void:
		min_value = least
		max_value = most
		step = by
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		# The wheel belongs to the page under it.
		scrollable = false
		if _blank == null:
			_blank = ImageTexture.create_from_image(Image.create(18, 18, false, Image.FORMAT_RGBA8))
		for part: String in ["slider", "grabber_area", "grabber_area_highlight"]:
			add_theme_stylebox_override(part, StyleBoxEmpty.new())
		for part: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
			add_theme_icon_override(part, _blank)
		value_changed.connect(func(_to: float) -> void: queue_redraw())

	func _draw() -> void:
		var tall := size.y * 0.42
		var knob := 9.0 + (size.x - 18.0) * float(ratio)
		_ART.bar(self, Rect2(4.0, (size.y - tall) * 0.5, size.x - 8.0, tall), knob / size.x, 0.0, tint)
		var by := size.y * 0.42
		var hub := Vector2(clampf(knob, by, size.x - by), size.y * 0.5)
		draw_circle(hub, by, INK, true, -1.0, true)
		draw_circle(hub, by * 0.8, _ART.GOLD, true, -1.0, true)
		draw_circle(hub - Vector2(0.0, by * 0.14), by * 0.5, _ART.GOLD.lightened(0.5), true, -1.0, true)


## One line of a page: its name on the left and its controls on the right.
class Row extends Control:
	signal pointed(at: Row, over: bool)

	var caption := ""
	var hint := ""
	var tint := YELLOW
	var px := 16
	var half := false
	var tall := 1.0
	var striped := false
	var heading := false
	## Where the controls start, as a part of the line.
	var split := 0.48
	## Shows what the setting is now.
	var paint := Callable()
	## Puts the controls in the box it is given.
	var seat := Callable()
	var _over := false

	func _init(words := "", tip := "") -> void:
		caption = words
		hint = tip
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_entered.connect(_point.bind(true))
		mouse_exited.connect(_point.bind(false))

	func _point(over: bool) -> void:
		_over = over
		queue_redraw()
		pointed.emit(self, over)

	func put(area: Rect2, letters: int) -> void:
		position = area.position
		size = area.size
		px = letters
		if seat.is_valid():
			var gap := size.y * 0.13
			seat.call(Rect2(size.x * split, gap, size.x * (1.0 - split) - size.y * 0.25, size.y - gap * 2.0))
		queue_redraw()

	func dim(on: bool) -> void:
		modulate.a = 0.45 if on else 1.0

	func _draw() -> void:
		if heading:
			var wide := ToonGui.font().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var line_y := size.y * 0.6
			_ART.fit(self, caption, Vector2(size.y * 0.3, line_y), px, size.x * 0.8, tint.darkened(0.35), 0.0)
			draw_line(Vector2(size.y * 0.55 + wide, line_y), Vector2(size.x - size.y * 0.2, line_y), Color(tint, 0.6), 2.0, true)
			return
		var face := Color(tint.lightened(0.72), 0.9) if _over else Color(tint.lightened(0.8), 0.65 if striped else 0.25)
		_ART.blob(self, Rect2(0.0, 1.0, size.x, size.y - 2.0), size.y * 0.26, face, face)
		if caption != "":
			_ART.fit(self, caption, Vector2(size.y * 0.35, size.y * 0.5), px, size.x * split - size.y * 0.45, INK, 0.0)


## A scrolling sheet of rows. Half rows sit two to a line.
class Sheet extends ScrollContainer:
	signal pointed(at: Row, over: bool)

	var tint := YELLOW
	var rows: Array[Row] = []
	var _bed := Control.new()

	func _init(color := YELLOW) -> void:
		tint = color
		horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_bed.mouse_filter = Control.MOUSE_FILTER_PASS
		_bed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(_bed)

	func add(row: Row) -> Row:
		row.tint = tint
		rows.append(row)
		_bed.add_child(row)
		row.pointed.connect(func(at: Row, over: bool) -> void: pointed.emit(at, over))
		return row

	func head(words: String) -> void:
		var row := Row.new(words)
		row.heading = true
		row.tall = 0.82
		add(row)

	func paint() -> void:
		for row in rows:
			if row.paint.is_valid():
				row.paint.call()

	func put(area: Rect2, letters: int, line: float) -> void:
		position = area.position
		size = area.size
		var wide := area.size.x - 18.0
		var y := 0.0
		var odd := false
		var right := false
		for row in rows:
			if not row.visible:
				continue
			var deep := line * row.tall
			if row.half and right:
				row.striped = not odd
				row.put(Rect2(wide * 0.5 + 4.0, y, wide * 0.5 - 4.0, deep), letters)
				y += deep
				right = false
				continue
			if right:
				y += line
				right = false
			odd = false if row.heading else not odd
			row.striped = odd
			if row.half:
				row.put(Rect2(0.0, y, wide * 0.5 - 4.0, deep), letters)
				right = true
			else:
				row.put(Rect2(0.0, y, wide, deep), letters)
				y += deep
		if right:
			y += line
		_bed.custom_minimum_size = Vector2(0.0, y + 4.0)

	func switch_line(words: String, tip: String, read: Callable, write: Callable, half := false) -> Row:
		var row := Row.new(words, tip)
		var toggle := Switch.new()
		row.add_child(toggle)
		row.half = half
		row.split = 0.6 if half else 0.5
		toggle.pressed.connect(func() -> void:
			write.call(not bool(read.call()))
			paint()
		)
		row.paint = func() -> void: toggle.turn(bool(read.call()))
		row.seat = func(box: Rect2) -> void:
			var wide := box.size.y * 2.5
			toggle.put(Rect2(box.end.x - wide, box.position.y, wide, box.size.y), row.px)
		return add(row)

	func pick_line(words: String, tip: String, read: Callable, step: Callable) -> Row:
		var row := Row.new(words, tip)
		var picker := Picker.new(tint)
		row.add_child(picker)
		picker.stepped.connect(func(by: int) -> void:
			step.call(by)
			paint()
		)
		row.paint = func() -> void: picker.say(String(read.call()))
		row.seat = func(box: Rect2) -> void: picker.put(box, row.px)
		return add(row)

	func press_line(words: String, tip: String, names: PackedStringArray, calls: Array[Callable]) -> Row:
		var row := Row.new(words, tip)
		var buttons: Array[Push] = []
		for index in names.size():
			var button := Push.new(names[index], YELLOW)
			button.pressed.connect(calls[index])
			row.add_child(button)
			buttons.append(button)
		row.seat = func(box: Rect2) -> void:
			var wide := (box.size.x - 8.0 * float(buttons.size() - 1)) / float(buttons.size())
			for index in buttons.size():
				buttons[index].put(Rect2(box.position.x + float(index) * (wide + 8.0), box.position.y, wide, box.size.y), row.px)
		return add(row)

	## `read` and `write` use the slider's own numbers. `shown` turns one into words.
	func slide_line(words: String, tip: String, least: float, most: float, by: float, read: Callable, write: Callable, shown: Callable) -> Row:
		var row := Row.new(words, tip)
		var tube := Tube.new(least, most, by)
		tube.tint = tint
		var label := Face.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.tint = tint
		row.add_child(tube)
		row.add_child(label)
		tube.value_changed.connect(func(to: float) -> void:
			write.call(to)
			label.say(String(shown.call(to)))
		)
		row.paint = func() -> void:
			tube.set_value_no_signal(float(read.call()))
			tube.queue_redraw()
			label.say(String(shown.call(tube.value)))
		row.seat = func(box: Rect2) -> void:
			var side := box.size.y * 2.4
			tube.position = box.position
			tube.size = Vector2(box.size.x - side - 8.0, box.size.y)
			label.put(Rect2(box.end.x - side, box.position.y, side, box.size.y), row.px)
		return add(row)
