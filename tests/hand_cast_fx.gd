extends SceneTree
## Functional and visual proof through the playable trial, never capturing the cursor.
const OUT := "res://proof/hand_axes/glove-study/game/"
var errors := 0
var trial
var game

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		push_error(label)
		errors += 1

func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame

func _shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(OUT + label + ".png") == OK, label)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	trial = game.atelier
	game.player.awakened.disconnect(game._start)
	await _wait(8)
	var left = trial.auras.left
	var right = trial.auras.right
	_check(not left.visible and not right.visible, "Idle must be unlit")
	_check(trial.robe == "ragged", "Missing starting robe")
	trial.toggle_jewelry()
	for id in trial.glove_titles:
		trial.choose_glove(id)
		for pose in trial.paint.ART:
			for side in 2:
				var ink = trial.paint._sprites[side].material
				trial.paint._fit_glove(ink, pose)
				_check(ink.get_shader_parameter("glove_art") != null, id + " " + pose)
				trial.paint._fit_glove(ink, trial.paint._active[side])
		await _wait(2)
		await _shot(id)
	trial.equip("left", 1)
	trial.trigger("left", true)
	await _wait(82)
	_check(left.strength > .9 and not right.visible, "Independent charge")
	await _shot("single-held")
	var t: float = left._clock
	await _wait(65)
	_check(left._clock > t + .8 and left.strength > .9, "Loop stopped at max")
	trial.trigger("left", false)
	await _wait(13)
	await _shot("release")
	trial.cancel()
	_check(not left.visible and not right.visible, "Cancellation")
	trial.playback.press("both", "charge")
	await _wait(88)
	_check(minf(left.strength, right.strength) > .9, "Combined charge")
	await _shot("both")
	trial.toggle_gloves()
	await _wait(2)
	await _shot("both-bare")
	trial.toggle_gloves()
	var retro: bool = game.display.retro
	game.display.retro = not retro
	game.display.post.set_shader_parameter("retro", not retro)
	await _wait(2)
	await _shot("both-alt")
	game.display.retro = retro
	game.display.post.set_shader_parameter("retro", retro)
	trial.cancel()
	for i in trial.KINDS.size():
		trial.equip("left", i)
		trial.equip("right", (i+1) % trial.KINDS.size())
		trial.trigger("left", true)
		trial.trigger("right", true)
		await _wait(9 if trial.KINDS[i] in ["cast", "rime"] else (18 if i == 3 else 32))
		_check(left.visible, trial.KINDS[i] + " should light hand")
		await _shot(trial.KINDS[i])
		trial.trigger("left", false)
		trial.trigger("right", false)
		trial.cancel()
		_check(not left.visible and not right.visible, "Stale effects")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Mouse capture")
	game.queue_free()
	await _wait(12)
	print("Hand effects errors ", errors)
	quit(1 if errors else 0)
