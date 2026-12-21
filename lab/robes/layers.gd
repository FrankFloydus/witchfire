extends RefCounted
## Assemble the two texture inputs only on an equipment change. Idle deformation,
## lighting and the retro pass run exactly once, on the same pixels as in the game.
const Fit := preload("res://lab/robes/fit.gd")
const Sleeve := preload("res://lab/robes/sleeve.gd")
const ORIGINAL := preload("res://game/characters/witch/hands/art/TEX_LegacyHand_Art_Hands.png")
const DETAIL := preload("res://game/characters/witch/hands/art/TEX_LegacyHand_Art_HandsRelief.png")
const SKIN := preload("res://lab/robes/art/skin.png")
const SKIN_DETAIL := preload("res://lab/robes/art/skin_relief.png")
const SILVER := preload("res://lab/robes/art/silver.png")
const SILVER_DETAIL := preload("res://lab/robes/art/silver_relief.png")
const MIDDLE := 1
const INDEX := 2
const THUMB := 4
const ALL := MIDDLE | INDEX | THUMB

class SurfaceMap:
	var divisor: int
	var stock: Image
	var skin: Image
	var silver: Image
	var atlas: Image
	var texture: ImageTexture

	func _init(source: Texture2D, bare: Texture2D, scale: int) -> void:
		divisor = scale
		stock = source.get_image().duplicate()
		stock.clear_mipmaps()
		stock.convert(Image.FORMAT_RGBA8)
		skin = bare.get_image().duplicate()
		skin.convert(Image.FORMAT_RGBA8)
		silver = (SILVER if divisor==1 else SILVER_DETAIL).get_image()
		# Preserve the existing game shader's atlas layout and off-pose gutters.
		atlas = stock.duplicate()

	func dress(sleeve: Sleeve, bracelet: bool, rings: int) -> void:
		atlas.clear_mipmaps()
		atlas.blit_rect(skin,Rect2i(Vector2i.ZERO,skin.get_size()),Vector2i.ZERO)
		if sleeve:
			var tile: Image = (sleeve.cloth if divisor==1 else sleeve.relief).get_image().duplicate()
			var arm := Fit.scaled(Fit.ARM,divisor)
			assert(tile.get_size()==arm.size)
			tile.convert(Image.FORMAT_RGBA8)
			atlas.blit_rect(tile,Rect2i(Vector2i.ZERO,arm.size),arm.position)
		if bracelet:
			var wrist := Fit.scaled(Fit.WRIST,divisor)
			if sleeve and sleeve.original_backing:
				atlas.blit_rect(stock,wrist,wrist.position)
			else:
				atlas.blend_rect(silver,Rect2i(Vector2i.ZERO,wrist.size),wrist.position)
		for index in Fit.SLOTS.size():
			if rings & (1 << index):
				var seat := Fit.scaled(Fit.SLOTS[index],divisor)
				atlas.blit_rect(stock,seat,seat.position)
		atlas.generate_mipmaps()
		if texture:
			texture.update(atlas)
		else:
			texture = ImageTexture.create_from_image(atlas)

var paint := SurfaceMap.new(ORIGINAL,SKIN,1)
var detail := SurfaceMap.new(DETAIL,SKIN_DETAIL,2)

func equip(sleeve: Sleeve, bracelet: bool, rings: int) -> void:
	paint.dress(sleeve,bracelet,rings)
	detail.dress(sleeve,bracelet,rings)

func bind(ink: ShaderMaterial, reference := false) -> void:
	ink.set_shader_parameter(&"illustration",ORIGINAL if reference else paint.texture)
	ink.set_shader_parameter(&"relief",DETAIL if reference else detail.texture)
