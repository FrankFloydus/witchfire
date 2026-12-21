extends SceneTree
## Exercise receiver dispatch without loading a level, a cast or the resolver.
const Status := preload("res://framework/combat/statuses/status_definition.gd")
const FROZEN: Status = preload("res://data/combat/statuses/STS_Frozen.tres")
const POINT := Vector3(.3, 1.2, -2.)
var errors := 0

class Post extends Node:
	var calls := []

	func apply_freeze(point: Vector3, right: bool, duration: float) -> void:
		calls.append([point, right, duration])

class Enemy extends Post:
	func take_rime_hit(damage: int, point: Vector3, right: bool, duration: float) -> void:
		calls.append([damage, point, right, duration])

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _validate() -> void:
	_check(FROZEN.problem().is_empty() and FROZEN.id == &"frozen" and FROZEN.default_duration == 2.4,
		"Frozen identity or default duration")
	var copy: Status = FROZEN.duplicate()
	copy.id = &""
	_check(not copy.problem().is_empty(), "Missing status ID")
	copy.id = FROZEN.id
	for duration in [0., -1., INF, NAN]:
		copy.default_duration = duration
		_check(not copy.problem().is_empty(), "Invalid duration accepted")
	copy.default_duration = .5
	_check(copy.problem().is_empty() and FROZEN.default_duration == 2.4, "Shared definition changed")

func _dispatch() -> void:
	var wall := Node.new()
	var post := Post.new()
	var enemy := Enemy.new()
	_check(not FROZEN.supports(null) and not FROZEN.supports(wall), "Unsupported receiver")
	FROZEN.apply(wall, POINT, false, 1.)
	_check(not FROZEN.apply_with_damage(wall, POINT, false, 1., 2), "Wall consumed damage")
	_check(FROZEN.supports(post) and FROZEN.supports(enemy), "Missing receiver")
	_check(not FROZEN.apply_with_damage(post, POINT, true, .5, 2) and post.calls.is_empty(),
		"Separate receiver must leave damage and status to the caller")
	FROZEN.apply(post, POINT, true, .5)
	_check(post.calls == [[POINT, true, .5]], "Standalone freeze changed its arguments")
	FROZEN.apply(enemy, POINT, true, NAN)
	_check(not FROZEN.apply_with_damage(enemy, POINT, true, 0., 3) and enemy.calls.is_empty(),
		"Invalid duration consumed a hit")
	_check(not FROZEN.apply_with_damage(enemy, POINT, true, 1., 0), "Status-only hit consumed damage")
	_check(FROZEN.apply_with_damage(enemy, POINT, false, 1.25, 3)
		and enemy.calls == [[3, POINT, false, 1.25]], "Combined hit must dispatch once")
	FROZEN.apply(enemy, POINT, true, FROZEN.default_duration)
	_check(enemy.calls.size() == 2 and enemy.calls.back() == [POINT, true, 2.4],
		"Standalone freeze on a combined receiver")
	wall.free()
	post.free()
	enemy.queue_free()
	FROZEN.apply(enemy, POINT, true, 1.)
	_check(not FROZEN.apply_with_damage(enemy, POINT, true, 1., 1) and enemy.calls.size() == 2,
		"Queued target accepted a new hit")

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_validate()
	_dispatch()
	print("Status definition errors ", errors)
	quit(1 if errors else 0)
