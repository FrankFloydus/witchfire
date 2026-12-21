extends SceneTree
## Losslessly package the captured Godot windup in an offline Hand Atelier.
## Share the frozen room within each render mode. If any pixels outside the
## casting hand changed, store the full frame. Never repair a capture here.
const OUT := "res://proof/hand_axes/windup/"
const TIMES := [0,14,15,32,50,66,75]

func _initialize() -> void:
	var clips := {}
	for mode in ["native","retro"]:
		for loadout in ["clean","gear"]:
			var variant: String = mode+"-"+loadout
			var idle: Image
			for side in ["left","right"]:
				var clip: Array = []
				for t in TIMES:
					var id := "%s-%s-%d" % [side,variant,t]
					var frame := Image.load_from_file(OUT+id+".png")
					if frame == null or frame.get_size()!=Vector2i(1280,720):
						push_error("Missing or invalid frame "+id)
						quit(1)
						return
					frame.convert(Image.FORMAT_RGB8)
					var area := Rect2i(0,0,1280,720)
					if idle == null:
						idle = frame
					elif t==0 and idle.get_data()==frame.get_data():
						clip.append(null)
						continue
					else:
						var wrist := Rect2i(0 if side=="left" else 768,384,512,336)
						var check := idle.duplicate() as Image
						check.blit_rect(frame,wrist,wrist.position)
						if check.get_data()==frame.get_data():
							area = wrist
					var bytes := frame.get_region(area).save_webp_to_buffer(false)
					var decoded := Image.new()
					if decoded.load_webp_from_buffer(bytes)!=OK:
						push_error("WebP encode failed for "+id)
						quit(1)
						return
					decoded.convert(Image.FORMAT_RGB8)
					var rebuilt := idle.duplicate() as Image
					rebuilt.blit_rect(decoded,Rect2i(Vector2i.ZERO,area.size),area.position)
					if rebuilt.get_data()!=frame.get_data():
						push_error("Lossy frame "+id)
						quit(1)
						return
					clip.append([area.position.x, area.position.y, Marshalls.raw_to_base64(bytes)])
				clips[side+"-"+variant] = clip
	var f := FileAccess.open(OUT+"windup.json",FileAccess.WRITE)
	if not f:
		push_error("Cannot write windup.json")
		quit(1)
		return
	f.store_string(JSON.stringify({"times":TIMES,"clips":clips}))
	print("Windup verified ",clips.size()*TIMES.size()," frames. Pack size ",f.get_position()," bytes")
	f.close()
	quit()
