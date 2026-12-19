extends SceneTree
## Optional offline rebuild after replacing base art. Run with --headless --script.
## Only writes the two derived folders. Never runs as part of gameplay.
func _initialize() -> void:
	for dir in ["res://world/architecture/textures", "res://world/props/maps", "res://enemies/cantor", "res://enemies/warden"]:
		var size := Vector2i(1024, 512) if dir.begins_with("res://enemies/") else Vector2i(256, 256)
		for file in DirAccess.get_files_at(dir):
			if file.get_extension() != "png":
				continue
			var src := Image.new()
			var input_error := src.load_png_from_buffer(FileAccess.get_file_as_bytes(dir.path_join(file)))
			if input_error != OK:
				push_error(file)
				quit(1)
				return
			for variant in ["small", "point"]:
				var folder: String = dir.path_join(variant)
				DirAccess.make_dir_recursive_absolute(folder)
				var result := src.duplicate() as Image
				var sample := Image.INTERPOLATE_NEAREST if variant == "point" or src.get_width() <= size.x else Image.INTERPOLATE_LANCZOS
				if src.get_size() != size:
					result.resize(size.x, size.y, sample)
				if result.save_png(folder.path_join(file)) != OK:
					push_error("Failed to bake " + folder.path_join(file))
					quit(1)
					return
	quit()
