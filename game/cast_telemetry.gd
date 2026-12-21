extends RefCounted
## Unpaused gameplay seconds. Count HP lost, or full damage on the practice post.
const WINDOW := 10.0
const SIDES := ["left", "right", "both"]
var enabled := false
var mode := "independent"
var session := 0
var _profile := {}
var _time := 0.0
var _history: Array[Dictionary] = []
var _last_cycle := {}

func configure(settings: Dictionary) -> void:
	if settings == _profile:
		return
	_profile = settings.duplicate()
	enabled = settings.overlay
	mode = settings.mode
	reset()

func reset() -> void:
	session += 1
	_time = 0.
	_history.clear()
	_last_cycle.clear()

func advance(delta: float) -> void:
	if not enabled or _history.is_empty():
		return
	_time += delta
	while not _history.is_empty() and _time - _history.front().time >= WINDOW - 0.000001:
		_history.pop_front()
	if _history.is_empty():
		_time = 0.

func record_cast(ctx) -> void:
	# A volley is one cycle, a stream one cast with many possible damage ticks.
	if not enabled or ctx.action not in ["projectile", "stream", "guard", "catch"]:
		return
	if _last_cycle.get(ctx.side) == ctx.instance_id:
		return
	_last_cycle[ctx.side] = ctx.instance_id
	_history.append({"time": _time, "side": ctx.side, "damage": 0})

func record_damage(amount: int, side: String, launch_session := -1) -> void:
	# In-flight shots keep their original measurement session across an R reset.
	if launch_session >= 0 and launch_session != session:
		return
	if enabled and amount > 0 and side in SIDES:
		_history.append({"time": _time, "side": side, "damage": amount})

func snapshot() -> Dictionary:
	# During warm-up, use at least one second to keep the first frame finite.
	var elapsed := minf(_time, WINDOW)
	var divisor := maxf(1., elapsed)
	var stats := {"mode": mode, "elapsed": elapsed, "events": []}
	for key in SIDES + ["total"]:
		stats[key] = {"casts": 0, "hits": 0, "damage": 0}
	for event in _history:
		if event.damage == 0 and _time - event.time <= 2.:
			stats.events.append({"side": event.side, "age": _time - event.time})
		for key in [event.side, "total"]:
			var row: Dictionary = stats[key]
			if event.damage > 0:
				row.hits += 1
				row.damage += event.damage
			else:
				row.casts += 1
	for key in SIDES + ["total"]:
		var row: Dictionary = stats[key]
		row.dps = row.damage / divisor
		row.rate = row.casts / divisor
	return stats
