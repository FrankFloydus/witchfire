extends SceneTree
## Historical pose reference for the first paint pass only. Rest uses the original paint through each palm. Only the garment region
## receives the new bare forearm. Keep the two hand registrations independent.
const ROOT := "res://lab/hand_library/"
const TEMP := "res://proof/hand_library/"
const SOURCE := "res://game/characters/witch/hands/art/bare/TEX_LegacyHand_Bare_Hands.png"
const SIZE := Vector2i(512,490)
const SIDES := ["left","right"]

func _texture(path: String) -> Image:
	var tex := Image.new()
	if tex.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Missing hand layer "+path)
	tex.convert(Image.FORMAT_RGBA8)
	return tex

func _register(fingers: Image, arms: Image, right: bool) -> Image:
	var w := arms.get_width()/2
	var donor := arms.get_region(Rect2i(w if right else 0,0,w,arms.get_height()))
	if right:
		donor.flip_x()
	var ratio := 1.10 if right else 1.04
	var dx := -42 if right else 1
	var dy := 30 if right else 15
	donor.resize(roundi(512*ratio),SIZE.y, Image.INTERPOLATE_LANCZOS)
	var top := fingers.get_region(Rect2i(SIZE.x if right else 0,0,SIZE.x,SIZE.y))
	if right:
		top.flip_x()
	for y in range(238,SIZE.y):
		var weight := smoothstep(238.,268.,float(y))
		for x in SIZE.x:
			var u := clampi(x-dx,0,donor.get_width()-1)
			var sample := donor.get_pixel(u,y-dy)
			sample.a = smoothstep(.16,.88,sample.a)
			var src := top.get_pixel(x,y)
			# Preserve fractional coverage when the silhouettes meet.
			var a := lerpf(src.a, sample.a, weight)
			var mix_weight := weight * sample.a / maxf(a,.0001)
			var ink := src.lerp(sample,mix_weight)
			ink.a = a
			top.set_pixel(x,y,ink)
	if right:
		top.flip_x()
	return top

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP))
	var native := _texture(SOURCE)
	var ref := _texture(ROOT+"source/rest.png")
	if native.get_size()!=Vector2i(1024,1536) or ref.get_size()!=Vector2i(1812,868):
		push_error("Check the two wrist registrations before rebuilding.")
		quit(1)
		return
	var board := Image.create_empty(1024,490,false,Image.FORMAT_RGBA8)
	board.fill(Color("#211e28"))
	var pair := Image.create_empty(1024,490,false,Image.FORMAT_RGBA8)
	for i in 2:
		var hand := _register(native,ref,i==1)
		var tile := Rect2i(Vector2i.ZERO,SIZE)
		if hand.get_region(Rect2i(0,0,512,238)).get_data() != native.get_region(Rect2i(i*512,0,512,238)).get_data():
			push_error("Finger registration changed")
			quit(1)
			return
		# Export coverage once so references match what is shown in the game.
		for y in SIZE.y:
			for x in SIZE.x:
				var p := hand.get_pixel(x,y)
				p.a = lerpf(smoothstep(.04,.87,p.a),p.a,smoothstep(238.,268.,y))
				hand.set_pixel(x,y,Color.TRANSPARENT if p.a < .004 else p)
		var pos := Vector2i(i*512,0)
		pair.blit_rect(hand,tile,pos)
		board.blend_rect(hand,tile,pos)
		if hand.save_png(TEMP+"reference_rest_"+SIDES[i]+".png") != OK:
			quit(1)
			return
	if pair.save_png(TEMP+"reference_rest_pair.png") != OK:
		quit(1)
		return
	board.save_png(TEMP+"reference_review.png")
	print("Two wrist registrations. Original Rest fingers retained.")
	quit()
