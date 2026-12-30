extends SceneTree

## Photographs the head of every boss in the Cog Gallery for the ToonTask icons, and saves them
## in assets/gui/quests/icons/bosses. Run it again after adding a boss or changing how one looks.
## It needs a window, so leave out --headless:
## godot --path . -s res://tools/taskicons/bosses.gd -- --solo

const _FACES := preload("res://scenes/cogs/cog_faces.gd")


func _init() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute((_FACES.SAVED % "x").get_base_dir())
	for about: Dictionary in CogGallery._BOSSES:
		var who := String(about["id"])
		var room := Node.new()
		root.add_child(room)
		var shot := CogGallery.boss_picture(room, about, true)
		for frame in 3:
			await process_frame
		var image := shot.get_image()
		image = image.get_region(image.get_used_rect())
		image.save_png(_FACES.SAVED % who)
		print(who, " ", image.get_size())
		room.queue_free()
	quit()
