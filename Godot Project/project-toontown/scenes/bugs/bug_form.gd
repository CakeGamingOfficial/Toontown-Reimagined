extends "res://scenes/gui/bright_screen.gd"

## "Report a Bug", from the Options page. The player says what is wrong, sees the picture that
## goes along and can leave it out. bug_mail.gd sends it.

const _MAIL := preload("res://scenes/bugs/bug_mail.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _SHORTEST := 8
const _ASK := "What went wrong, and what were you doing?"
const _WITH := "Goes along with it: your Toon's name, where you are, your ToonTasks, the game's last errors, and what computer you have. No passwords or addresses."

var _picture: Image
var _shown: ImageTexture
var _info: Dictionary = {}
var _words := TextEdit.new()
var _keep: Button
var _send: Button
var _close: Button
var _with_picture := true
var _done := ""
var _note := ""


## Takes the picture without the book in it, then opens the form over the book.
static func open(host: Control) -> void:
	var tree := host.get_tree()
	host.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	var form := (load("res://scenes/bugs/bug_form.gd") as GDScript).new() as CanvasLayer
	form.name = "BugForm"
	form.set("_picture", tree.root.get_texture().get_image())
	form.set("_info", _MAIL.gather(tree))
	host.visible = true
	host.add_child(form)


func _build() -> void:
	wide = 800.0
	tall = 470.0
	dim = 0.5
	_words.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_words.placeholder_text = "For example: I walked into the gag shop and the door closed on me. Now I can't move."
	_words.context_menu_enabled = false
	_words.text_changed.connect(_on_typed)
	card.add_child(_words)
	_keep = BUTTON.make(card, "", "", LOOK.BLUE, _on_keep)
	_send = BUTTON.make(card, "", "Send", LOOK.GREEN, _on_send)
	_close = BUTTON.make(card, "no", "", LOOK.RED, _escape)
	if _picture != null and not _picture.is_empty():
		_shown = ImageTexture.create_from_image(_picture)
	else:
		_with_picture = false
	_words.grab_focus.call_deferred()


func _seat() -> void:
	var writing := _done == ""
	_words.visible = writing
	_words.theme = _FORM.dress(LOOK.BLUE, maxi(int(17.0 * k), 9))
	_words.position = Vector2(26.0, 104.0) * k
	_words.size = Vector2(430.0, 218.0) * k
	_keep.visible = writing and _shown != null
	_keep.call("change", "", "Leave Out the Picture" if _with_picture else "Add the Picture", LOOK.BLUE, false)
	_keep.call("seat", 500.0, 284.0, 250.0, 38.0, k)
	_send.call("change", "", "Send" if writing else "Done", LOOK.GREEN, writing and _words.text.strip_edges().length() < _SHORTEST)
	_send.call("seat", wide * 0.5 - 100.0, tall - 68.0, 200.0, 46.0, k)
	_close.call("seat", wide - 46.0, 12.0, 34.0, 34.0, k)


func _on_typed() -> void:
	if _words.text.length() > _MAIL.MOST_LETTERS:
		var line := _words.get_caret_line()
		var column := _words.get_caret_column()
		_words.text = _words.text.left(_MAIL.MOST_LETTERS)
		_words.set_caret_line(line)
		_words.set_caret_column(column)
	_seat()
	card.queue_redraw()


func _on_keep() -> void:
	_with_picture = not _with_picture
	_seat()
	card.queue_redraw()


func _on_send() -> void:
	if _done != "":
		_escape()
		return
	if not _MAIL.add(_words.text, _info, _picture if _with_picture else null):
		_note = "The report could not be saved. Is your disk full?"
		card.queue_redraw()
		return
	var online := ToonNet.networked() and not ToonNet.is_authority()
	_done = "Thank you! Your report is on its way." if online else "Thank you! Your report goes out the next time you play online."
	_seat()
	card.queue_redraw()


func _escape() -> void:
	queue_free()


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Report a Bug", LOOK.RED, k)
	if _done != "":
		SHEET.wrap(card, _done, box(80.0, 150.0, wide - 160.0, 120.0), int(28.0 * k), LOOK.INK)
		return
	put(_ASK, 26.0, 84.0, 20.0, 430.0, LOOK.INK, 0.0)
	put("%d of %d" % [_words.text.length(), _MAIL.MOST_LETTERS], 456.0, 334.0, 12.0, 120.0, LOOK.INK, 1.0)
	put("The picture", 625.0, 84.0, 20.0, 290.0, LOOK.INK)
	var area := Rect2(480.0, 104.0, 290.0, 170.0)
	SHEET.slot(card, box(area.position.x, area.position.y, area.size.x, area.size.y), LOOK.BLUE, k)
	if _shown != null and _with_picture:
		var room := area.grow(-8.0)
		var by := minf(room.size.x / _shown.get_width(), room.size.y / _shown.get_height())
		var size := _shown.get_size() * by
		var at := room.get_center() - size * 0.5
		card.draw_texture_rect(_shown, box(at.x, at.y, size.x, size.y), false)
	else:
		put("No picture", 625.0, 189.0, 20.0, 260.0, LOOK.INK)
	SHEET.wrap(card, _note if _note != "" else _WITH, box(40.0, 346.0, wide - 80.0, 48.0), int(14.0 * k), LOOK.RED if _note != "" else LOOK.INK)
