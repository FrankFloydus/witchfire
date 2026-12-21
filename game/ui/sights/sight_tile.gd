@tool
extends "res://game/ui/hud/button.gd"
## A collectible sight in the active display style. Node names correspond to the IDs in sight_marks.gd.
const Marks = preload("res://game/ui/sights/sight_marks.gd")


func _ready() -> void:
	super()
	if not Marks.NAMES.has(String(name)):
		return
	$Index.text = name
	$Caption.text = Marks.NAMES[name]
	$Glyph.texture = Marks.texture(name)
	accessibility_name = "%s  %s" % [name, $Caption.text]


func show_art(art: Texture2D, pixels: bool) -> void:
	var glyph: TextureRect = $Glyph
	glyph.texture = art
	glyph.texture_filter = TEXTURE_FILTER_NEAREST if pixels else TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Keep the preview on whole device pixels, including at fractional UI scales.
	var density := maxf(.01, get_viewport().get_stretch_transform().x.length())
	var native := float(art.get_width())
	var side := native * maxf(1., floorf(84. * density / native)) / density if pixels else 84.
	glyph.size = Vector2.ONE * side
	glyph.position = Vector2(size.x * .5, 48.) - glyph.size * .5


func mark(current: bool, owned: bool) -> void:
	set_pressed_no_signal(current)
	$Equipped.visible = current
	$Locked.visible = not owned
	accessibility_description = "Equipped" if current else ("Equip" if owned else "Try for 15 seconds")
	$Caption.modulate = Color("#adffd6") if current else Color.WHITE
