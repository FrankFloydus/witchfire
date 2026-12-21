extends "res://tests/channel_tuning.gd"
## Use --fixed-fps 60 --test-no-mouse-capture. All events stay in this viewport.
const TRIAL := preload("res://lab/robes/play.tscn")
var fitting
var wardrobe
var right_texture

func _capture(label:String) -> void:
	await _wait(3)
	_check(hero.hands.ink[1].get_shader_parameter("illustration")==right_texture,"Trial changed the right hand")
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var filename := "res://proof/robes-%s-%d.png" % [label,root.size.x]
	var frame := root.get_texture().get_image()
	_check(frame.save_png(filename)==OK, "Could not capture "+filename)

func _mode(retro:bool) -> void:
	if game.display.retro!=retro:
		_key(KEY_V)
	await _wait(2)
	_check(game.display.retro==retro,"V failed")
	_check(paused==wardrobe.comparing,"Retro changed pause state")

func _tap(control: Control) -> void:
	_click(control)
	await _wait(3)

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	root.unfocusable = true
	game = TRIAL.instantiate()
	root.add_child(game)
	current_scene = game
	hero = game.player
	hero.awakened.disconnect(game._start)
	fitting = game.get_node("Fitting")
	wardrobe = fitting.get_node("Wardrobe")
	right_texture = hero.hands.ink[1].get_shader_parameter("illustration")
	await _wait(20)
	_check(fitting.in_idle and fitting.skin.visible and fitting.elapsed>0., "Missing live Expressive")
	_check(wardrobe.robe==2 and wardrobe.rings==0 and not wardrobe.bracelet,"Expected crimson without jewelry")
	await _mode(false)
	await _capture("play")
	var clock: float = fitting.elapsed
	_key(KEY_Q)
	await _wait(4)
	_check(wardrobe.robe==1 and fitting.elapsed>clock,"Swap interrupted Idle")
	await _capture("live-violet")
	_key(KEY_Q)
	_key(KEY_C)
	await _wait(8)
	_check(wardrobe.comparing and paused and not game.hud.visible, "Comparison failed")
	_key(KEY_SPACE)
	var t:float = wardrobe.elapsed
	await _capture("crimson")
	_check(wardrobe.frozen and t==wardrobe.elapsed,"Freeze failed")
	_check(is_equal_approx(wardrobe.original.player.current_animation_position,wardrobe.layered.player.current_animation_position),"Different poses")
	_key(KEY_0)
	await _capture("skin")
	_key(KEY_1)
	await _capture("violet")
	_key(KEY_B)
	_key(KEY_K)
	await _capture("match")
	_check(wardrobe.bracelet and wardrobe.rings==7 and wardrobe.robe==1,"Full set")
	await _mode(true)
	await _capture("match-retro")
	_key(KEY_K)
	_key(KEY_B)
	for n in [0,1,2]:
		_key(KEY_0+n)
		await _capture(["skin-retro","violet-retro","crimson-bare-retro"][n])
	_key(KEY_K)
	_key(KEY_B)
	await _capture("crimson-retro")
	await _mode(false)
	await _capture("crimson-full")
	_key(KEY_K)
	for key in [KEY_3,KEY_4,KEY_5]:
		_key(key)
	_check(wardrobe.rings==7,"Individual ring toggles")
	_key(KEY_C)
	await _wait(12)
	_check(not paused and game.hud.visible and not wardrobe.comparing, "Game stayed paused")
	await _tap(wardrobe.rail.get_node("Violet"))
	_check(wardrobe.robe==1 and fitting.in_idle and not hero.awake, "Mouse swap triggered a cast or failed")
	_key(KEY_Q)
	_key(KEY_H)
	await _mode(true)
	await _capture("in-game")
	var root_mid := root.get_visible_rect().get_center()
	_mouse(root_mid,MOUSE_BUTTON_RIGHT,true)
	await _wait(6)
	_check(not fitting.in_idle and not fitting.skin.visible,"Rest covered a cast")
	_mouse(root_mid,MOUSE_BUTTON_RIGHT,false)
	await _wait(40)
	_check(fitting.skin.visible and fitting.in_idle and wardrobe.robe==2,"Lost outfit after cast")
	_key(KEY_B)
	_key(KEY_K)
	await _capture("in-game-empty")
	paused=false
	game.queue_free()
	for _tick in 10:
		OS.delay_msec(10)
		await process_frame
	print("Robe trial errors ",failures)
	quit(1 if failures else 0)
