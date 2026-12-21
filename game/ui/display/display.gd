extends CanvasLayer
## Stored texture variants are ordinary PNG assets beside the sources.
## Never touch a base material until a comparison is explicitly requested.
@export var targets: Array[Material]
@export var retro := false
@export var low := false
@export var nearest := false
@onready var post: ShaderMaterial = $Finish.material
var _defaults := {}
var _hurt := 0.0

const SLOTS := [&"albedo_texture", &"emission_texture", &"normal_texture", &"roughness_texture", &"metallic_texture", &"ao_texture"]

func _ready() -> void:
	for mat in targets:
		var props := {}
		if mat is BaseMaterial3D:
			props[&"texture_filter"] = mat.texture_filter
			for key in SLOTS:
				if mat.get(key):
					props[key] = mat.get(key)
		elif mat is ShaderMaterial:
			for param in [&"atlas", &"detail", &"orm_map"]:
				var source = mat.get_shader_parameter(param)
				if source is Texture2D:
					props["shader_parameter/" + param] = source
		_defaults[mat] = props
	refresh()

func _exit_tree() -> void:
	# The same material can stay cached while another descent is loaded.
	for mat in _defaults:
		for key in _defaults[mat]:
			mat.set(key, _defaults[mat][key])
		if mat is ShaderMaterial:
			mat.set_shader_parameter("use_point", false)

## Keep the runtime lookup and offline texture bake on the same naming rule.
static func variant_path(path: String, point: bool) -> String:
	var folder := path.get_base_dir().path_join("point" if point else "small")
	var prefix := "TEX_Point_" if point else "TEX_Small_"
	return folder.path_join(prefix + path.get_file().trim_prefix("TEX_"))

func refresh() -> void:
	post.set_shader_parameter("retro", retro)
	for mat in _defaults:
		if mat is ShaderMaterial:
			mat.set_shader_parameter("use_point", nearest)
		for key in _defaults[mat]:
			var original: Variant = _defaults[mat][key]
			if key == &"texture_filter":
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if nearest else original
			elif original is Texture2D:
				var path: String = original.resource_path
				var variant := variant_path(path, nearest)
				mat.set(key, load(variant) if low and ResourceLoader.exists(variant) else original)

func adjust(pixels: float, levels: float, dither: float) -> void:
	post.set_shader_parameter(&"pixels", pixels)
	post.set_shader_parameter(&"levels", levels)
	post.set_shader_parameter(&"dither", dither)

func wound() -> void:
	_hurt = 1.0

func _process(delta: float) -> void:
	if _hurt > 0.0:
		_hurt = move_toward(_hurt, 0.0, delta * 2.5)
		post.set_shader_parameter(&"trauma", _hurt)
