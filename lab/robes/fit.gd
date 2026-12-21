extends RefCounted
## Pixel registration for the left Rest pose. Derive relief coordinates at 1:2.
const REST := Rect2i(0,0,512,490)
const ARM := Rect2i(0,200,320,290)
const WRIST := Rect2i(96,200,180,168)
const SLOTS := [Rect2i(254,58,70,110), Rect2i(324,58,60,110), Rect2i(324,168,68,76)]

static func scaled(rect: Rect2i, divisor: int) -> Rect2i:
	return Rect2i(rect.position/divisor,rect.size/divisor)
