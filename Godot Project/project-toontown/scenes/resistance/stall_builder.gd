extends Node

## Puts up a Ranger's Sprocket stall once the Toon is in the yard. It reads the files in the
## background and then adds one part in each frame, so the yard loads as fast as it does without
## the stall. It goes away when it is done.

const _AHEAD := preload("res://scenes/battle/load_ahead.gd")

## The files the parts need, and what puts up each part.
var files: Array[String] = []
var parts: Array[Callable] = []

var _next := 0
var _here := 0
## Kept until the last part is up.
var _read: Array[Resource] = []


func _process(_delta: float) -> void:
	if _here < files.size():
		for path: String in files.slice(_next, _next + 2):
			_AHEAD.ask(path)
		_next = mini(_next + 2, files.size())
		while _here < _next and ResourceLoader.load_threaded_get_status(files[_here]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_read.append(_AHEAD.take(files[_here]))
			_here += 1
		return
	if parts.is_empty():
		queue_free()
		return
	var part: Callable = parts.pop_front()
	part.call()


## Somebody left before it was done.
func _exit_tree() -> void:
	for path: String in files.slice(_here, _next):
		if _AHEAD._asked.has(path):
			_AHEAD.take(path)
	_here = files.size()
