extends SceneTree
# Standardized art direction viewports in native UV space.
const DORSUMS = [Vector2(271,179),Vector2(278,177),Vector2(257,225),Vector2(294,444)]
func _initialize():
	run.call_deferred()

func run():
	var study := Control.new()
	var hands := load("res://lab/ring/art/skin.png") as Texture2D
	var charged := load("res://lab/ring/art/skin-channel.png") as Texture2D
	var moon := load("res://lab/ring/marks/moons.png") as Texture2D
	root.add_child(study)
	study.draw.connect(func():
		for n in 4:
			var size := 320. if n==3 else 196.
			var src := Rect2(DORSUMS[n]+Vector2(0,0 if n==3 else n*500)-Vector2.ONE*size*.5,Vector2.ONE*size)
			var panel := Rect2(Vector2(n%2,n>>1)*640.,Vector2(640,640))
			study.draw_texture_rect_region(charged if n==3 else hands,panel,src)
	)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://proof/skin-study.png")
	var mark := Control.new()
	root.add_child(mark)
	mark.draw.connect(func():
		mark.draw_rect(Rect2(0,0,1280,1280),Color.WHITE)
		mark.draw_texture_rect_region(moon,Rect2(0,0,1280,1280),Rect2(832,464,372,372))
	)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://proof/mark-A6.png")
	quit()
