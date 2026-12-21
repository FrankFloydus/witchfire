extends Node
## Isolated F6 test. No input capture, Play saves, unlocks or aim assist.
const Samples := preload("res://lab/performance/measurements.gd")
const Trace := preload("res://lab/performance/trace.gd")
const Bank := preload("res://lab/performance/shatter_bank.gd")
# Pin the hold so spell balance edits cannot move thaw into the benchmark.
const FREEZE_SECONDS := 2.4
enum Phase { IDLE, SETTLE, FROZEN, DEBRIS, CLEANUP }
const BURST_SECONDS := 3.2
@onready var panel = $HUD/Panel
@onready var stage = $Stage
@onready var display = $Display
@onready var _viewport := get_viewport().get_viewport_rid()
@onready var _window := get_window()
@onready var graph := Trace.new()
var records := []
var _traces := {}
var busy: bool:
	get: return phase != Phase.IDLE
var phase := Phase.IDLE
var _remaining := 0.
var _setup := {}
var _plan := []
var _job := {}
var _bank: Bank
var _measure: Samples
var _last_us := 0
var _live_ms := 0.
var _live_frames := 0
var _clock := PackedFloat64Array()
var _gpu := false
var _prior_sync := DisplayServer.VSYNC_ENABLED
var _prior_limit := 0
var _sync_changed := false
var _preview_pending := false

func _ready() -> void:
	panel.get_node("%Graph").add_child(graph)
	graph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.requested.connect(request)
	panel.changed.connect(_settings_changed)
	panel.selected.connect(_show_trace)
	display.adjust(3., 32., .48)
	_gpu = DisplayServer.get_name() != "headless"
	if _gpu:
		RenderingServer.viewport_set_measure_render_time(_viewport, true)
	_window.size_changed.connect(_resize)
	_preview()

func _exit_tree() -> void:
	_restore_pacing()
	if _gpu:
		RenderingServer.viewport_set_measure_render_time(_viewport, false)

func _resize() -> void:
	if busy and _window.size != _setup.size:
		_stop("Stopped · window resized")
	_settings_changed()

func _settings_changed() -> void:
	if busy or _preview_pending:
		return
	_preview_pending = true
	_preview.call_deferred()

func _preview(message := "Ready") -> void:
	_preview_pending = false
	if busy:
		return
	var cfg: Dictionary = panel.settings()
	if display.retro != cfg.retro:
		display.retro = cfg.retro
		display.refresh()
	stage.arrange(cfg.count, cfg.mix, cfg.distance)
	if message == "Ready" and not records.is_empty():
		_status("Last run  ·  %d enemies  ·  %s" % [_setup.count, "Retro" if _setup.retro else "Native"])
		return
	var amount: int = cfg.count * Bank.per_enemy(cfg.count, cfg.budget)
	_status("%s  ·  %d particles" % [message, amount])

func _status(message: String) -> void:
	panel.state(busy, not records.is_empty(), message)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or event.is_command_or_control_pressed() or event.alt_pressed:
		return
	match event.keycode:
		KEY_R: request("run")
		KEY_C: request("compare")
		KEY_ESCAPE: request("stop")
		KEY_V: panel.set_option("retro", not display.retro)
		_: return
	get_viewport().set_input_as_handled()

func request(action: String) -> void:
	if busy:
		if action == "stop":
			_stop("Stopped")
		return
	match action:
		"run", "compare": _start(action == "compare")
		"reset":
			_purge()
			panel.counts(0, 0)
			_clear_results()
			_preview("Reset")
		"export":
			if not records.is_empty():
				var stamp := Time.get_datetime_string_from_system().replace(":", "")
				var path := "user://shatter-%s.csv" % stamp
				var suffix := 1
				while FileAccess.file_exists(path):
					path = "user://shatter-%s-%d.csv" % [stamp, suffix]
					suffix += 1
				var error := Samples.write_csv(path, records, _setup)
				if error != OK:
					_status("Export failed · " + error_string(error))
					return
				_status("Saved · " + path.get_file())
				var absolute := ProjectSettings.globalize_path(path)
				print("Performance Lab CSV ", absolute)
				if _gpu and "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
					OS.shell_show_in_file_manager(absolute)

func _clear_results() -> void:
	records.clear()
	_traces.clear()
	_clock.clear()
	panel.results([])
	graph.plot([], "Live")

func _start(compare: bool) -> void:
	_setup = panel.settings()
	_setup.size = _window.size
	if display.retro != _setup.retro:
		display.retro = _setup.retro
		display.refresh()
	_prior_limit = Engine.max_fps
	Engine.max_fps = 0
	if _gpu:
		_prior_sync = DisplayServer.window_get_vsync_mode()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_setup.vsync = DisplayServer.window_get_vsync_mode() if _gpu else -1
	_setup.limit = Engine.max_fps
	_sync_changed = true
	_clear_results()
	graph.plot([], "Warm-up  ·  excluded" if compare else "Collecting samples…")
	_plan.clear()
	if compare:
		# Two independent pools avoid reallocating particle buffers when changing density.
		_purge()
		_plan.append({"variant": 1, "wave": 0})
		_plan.append({"variant": 3, "wave": 0})
	for i in _setup.repeats:
		var selected := int(_setup.pooling) + 2 * int(_setup.budget)
		var order := [0, 1, 2, 3] if compare else [selected]
		if i % 2:
			order.reverse()
		for variant in order:
			_plan.append({"variant": variant, "wave": i + 1})
	_next_wave()

func _restore_pacing() -> void:
	if not _sync_changed:
		return
	Engine.max_fps = _prior_limit
	if _gpu:
		DisplayServer.window_set_vsync_mode(_prior_sync)
	_sync_changed = false

func _purge() -> void:
	$Full.purge()
	$Limited.purge()

func _stop(message: String) -> void:
	_plan.clear()
	_purge()
	_restore_pacing()
	phase = Phase.IDLE
	_measure = null
	_report()
	_preview(message)

func _next_wave() -> void:
	_job = _plan.pop_front()
	var id: int = _job.variant
	_bank = $Limited if id & 2 else $Full
	_bank.begin_wave(_setup.count, bool(id & 1), bool(id & 2), _setup.sound, _setup.lights)
	stage.arrange(_setup.count, _setup.mix, _setup.distance)
	for actor in stage.actors:
		actor.died.connect(_bank.burst.bind(actor))
	_measure = Samples.new()
	phase = Phase.SETTLE
	_remaining = .45
	_status(_label() + "  ·  Settle")

func _label() -> String:
	if _job.wave == 0:
		return "Warm-up %d/2  ·  %s" % [1 if _job.variant == 1 else 2, Samples.NAMES[_job.variant]]
	return "%s %d/%d" % [Samples.NAMES[_job.variant], _job.wave, _setup.repeats]

func _freeze() -> void:
	for actor in stage.actors:
		actor.apply_freeze(actor.get_node("Chest").global_position, actor.ranged, FREEZE_SECONDS)
	phase = Phase.FROZEN
	_remaining = .90
	_status(_label() + "  ·  Frozen")

func _shatter() -> void:
	for actor in stage.actors:
		if not actor.frozen:
			_stop("Invalid freeze")
			return
	var start := Time.get_ticks_usec()
	for actor in stage.actors:
		actor.take_hit(actor.hp, actor.get_node("Chest").global_position)
	_measure.dispatch_ms = (Time.get_ticks_usec() - start) * .001
	stage.actors.clear()
	if _bank.active_count != _setup.count:
		_stop("Missing death")
		return
	phase = Phase.DEBRIS
	_remaining = BURST_SECONDS

func _show_trace(variant: int) -> void:
	var trace: Dictionary = _traces[variant]
	graph.plot(trace.frames, trace.label)

func _report() -> void:
	# Keep the rendered HUD constant across modes, including its draw calls.
	panel.counts(0, $Full.idle_count + $Limited.idle_count)
	if records.is_empty():
		graph.plot([], "Live")
		return
	var latest: int = records.back().variant
	panel.results(Samples.summarize(records), latest)
	_show_trace(latest)

func _finish_wave() -> void:
	if _job.wave > 0:
		records.append(_measure.finish(_job.variant, _job.wave, _bank))
		_traces[_job.variant] = {"frames": _measure.frames, "label": _label() + "  ·  Shatter"}
	elif _job.variant == 3:
		graph.plot([], "Collecting samples…")
	_measure = null
	if not _plan.is_empty():
		_next_wave()
		return
	_restore_pacing()
	phase = Phase.IDLE
	_report()
	stage.arrange(_setup.count, _setup.mix, _setup.distance)
	_status("Complete  ·  %d measured" % records.size())

func _physics_process(delta: float) -> void:
	# Binding frost writes interpolated MultiMesh transforms.
	if phase == Phase.SETTLE:
		_remaining -= delta
		if _remaining <= 0.:
			_freeze()

func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last_us) * .001 if _last_us else 0.
	_last_us = now
	var cpu := RenderingServer.viewport_get_measured_render_time_cpu(_viewport) if _gpu else -1.
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_viewport) if _gpu else -1.
	var draws := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_live(ms, gpu, draws)
	if not busy or phase == Phase.SETTLE:
		return
	_remaining -= delta
	match phase:
		Phase.FROZEN:
			# Let the frost fully develop before sampling the stationary crowd.
			if _remaining < .44:
				_measure.frozen.append(ms)
			if _remaining <= 0.:
				_shatter()
		Phase.DEBRIS, Phase.CLEANUP:
			_measure.sample(ms, cpu, gpu, draws, phase == Phase.CLEANUP)
			if _measure.frames.size() == 1:
				_status(_label() + "  ·  Shatter")
			if _remaining <= 0.:
				if phase == Phase.DEBRIS:
					_bank.clear_wave()
					phase = Phase.CLEANUP
					_remaining = .20
				else:
					_finish_wave()

func _live(ms: float, gpu: float, draws: int) -> void:
	if ms <= 0.:
		return
	_live_ms += ms
	_live_frames += 1
	if records.is_empty() and not busy:
		_clock.append(ms)
	if _live_ms < 220. and not (phase == Phase.DEBRIS and _measure.frames.is_empty()):
		return
	var mean := _live_ms / _live_frames
	panel.live({"frame": mean, "fps": 1000. / mean, "gpu": gpu if gpu > 0. else -1.,
		"draws": draws, "memory": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.,
		"active": $Full.active_count + $Limited.active_count, "idle": $Full.idle_count + $Limited.idle_count})
	if records.is_empty() and not busy:
		_clock = _clock.slice(maxi(0, _clock.size() - 150))
		graph.plot(_clock, "Live")
	_live_ms = 0.
	_live_frames = 0
