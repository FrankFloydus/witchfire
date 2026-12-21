extends Control
## Thin gold rule and leaf tips. Type stays outside the retro pass.
func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	var bronze := Color("#725338")
	var light := Color("#e6bc7e")
	var w := size.x
	var x := roundf(w*.5)
	for y in [86.,size.y-114.]:
		draw_line(Vector2(24,y),Vector2(w-24,y),bronze,1.)
		for dx in [24.,x-11.,x,x+11.,w-24.]:
			var r := 5. if dx==x else 2.5
			var p := Vector2(dx,y)
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r*.74,0),p+Vector2(0,r),p-Vector2(r*.74,0)]), light)
	draw_line(Vector2(x,96.),Vector2(x,size.y-124.),Color("#493526"),1.)
