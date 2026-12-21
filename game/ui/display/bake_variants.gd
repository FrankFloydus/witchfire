extends SceneTree
## Optional offline rebuild after replacing base art. Run with --headless --script.
## Only writes the two derived folders. Never runs as part of gameplay.
const Display := preload("res://game/ui/display/display.gd")
const SOURCES := {
	"res://game/environments/catacombs/architecture/textures": Vector2i(256, 256),
	"res://game/environments/catacombs/props/maps": Vector2i(256, 256),
	"res://game/characters/enemies/cantor": Vector2i(1024, 512),
	"res://game/characters/enemies/warden": Vector2i(1024, 512),
}

func _initialize() -> void:
	for dir: String in SOURCES:
		var size: Vector2i = SOURCES[dir]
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
				var output := Display.variant_path(dir.path_join(file), variant == "point")
				DirAccess.make_dir_recursive_absolute(output.get_base_dir())
				var result := src.duplicate() as Image
				var sample := Image.INTERPOLATE_NEAREST if variant == "point" or src.get_width() <= size.x else Image.INTERPOLATE_LANCZOS
				if src.get_size() != size:
					result.resize(size.x, size.y, sample)
				if result.save_png(output) != OK:
					push_error("Failed to bake " + output)
					quit(1)
					return
	quit()
