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
	"A1": preload("res://lab/fingers/sustained/sights/art/A1.svg"),
	"A2": preload("res://lab/fingers/sustained/sights/art/A2.svg"),
	"A3": preload("res://lab/fingers/sustained/sights/art/A3.svg"),
	"A4": preload("res://lab/fingers/sustained/sights/art/A4.svg"),
	"B2": preload("res://lab/fingers/sustained/sights/art/B2.svg"),
	"C2": preload("res://lab/fingers/sustained/sights/art/C2.svg"),
	"C4": preload("res://lab/fingers/sustained/sights/art/C4.svg"),
	"D2": preload("res://lab/fingers/sustained/sights/art/D2.svg"),
	"E1": preload("res://lab/fingers/sustained/sights/art/E1.svg"),
	"E2": preload("res://lab/fingers/sustained/sights/art/E2.svg"),
	"E3": preload("res://lab/fingers/sustained/sights/art/E3.svg"),
	"E4": preload("res://lab/fingers/sustained/sights/art/E4.svg"),
	"F1": preload("res://lab/fingers/sustained/sights/art/F1.svg"),
	"F2": preload("res://lab/fingers/sustained/sights/art/F2.svg"),
	"F3": preload("res://lab/fingers/sustained/sights/art/F3.svg"),
	"F4": preload("res://lab/fingers/sustained/sights/art/F4.svg"),
}


static func texture(id: String) -> Texture2D:
	return ART.get(id, ART["C2"])
