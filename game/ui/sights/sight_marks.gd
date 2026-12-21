@tool
extends RefCounted
## Transparent 512 × 512 vector masters. Keep placement, target feedback and
## the post-process in the display layer. PixelArt samples these same masters.

const NAMES := {
	"A1": "Pinprick",
	"A2": "Crosscut",
	"A3": "Cat's Claw",
	"A4": "Witchlight",
	"B2": "Evil Eye",
	"C2": "New Moon",
	"C4": "Blood Rite",
	"D2": "Black Lace",
	"E1": "Twinflame",
	"E2": "Thornbind",
	"E3": "Eclipse",
	"E4": "Sunder",
	"F1": "Void Rift",
	"F2": "Starfall",
	"F3": "Witchfire",
	"F4": "Ward",
}
const ART := {
	"A1": preload("res://game/ui/sights/art/TEX_Sight_A1.svg"),
	"A2": preload("res://game/ui/sights/art/TEX_Sight_A2.svg"),
	"A3": preload("res://game/ui/sights/art/TEX_Sight_A3.svg"),
	"A4": preload("res://game/ui/sights/art/TEX_Sight_A4.svg"),
	"B2": preload("res://game/ui/sights/art/TEX_Sight_B2.svg"),
	"C2": preload("res://game/ui/sights/art/TEX_Sight_C2.svg"),
	"C4": preload("res://game/ui/sights/art/TEX_Sight_C4.svg"),
	"D2": preload("res://game/ui/sights/art/TEX_Sight_D2.svg"),
	"E1": preload("res://game/ui/sights/art/TEX_Sight_E1.svg"),
	"E2": preload("res://game/ui/sights/art/TEX_Sight_E2.svg"),
	"E3": preload("res://game/ui/sights/art/TEX_Sight_E3.svg"),
	"E4": preload("res://game/ui/sights/art/TEX_Sight_E4.svg"),
	"F1": preload("res://game/ui/sights/art/TEX_Sight_F1.svg"),
	"F2": preload("res://game/ui/sights/art/TEX_Sight_F2.svg"),
	"F3": preload("res://game/ui/sights/art/TEX_Sight_F3.svg"),
	"F4": preload("res://game/ui/sights/art/TEX_Sight_F4.svg"),
}


static func texture(id: String) -> Texture2D:
	return ART.get(id, ART["C2"])
