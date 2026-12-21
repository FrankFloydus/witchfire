extends RefCounted
## One timed wave. A sample runs from one process callback to the next.
## The first interval includes synchronous killing blows, plus rendering.
const NAMES := ["Base", "Pool", "Budget", "Both"]
const CSV := ["variant", "wave", "count", "mix", "distance", "pool", "budget", "retro", "sound",
	"lights", "particles", "created", "reused", "frozen_ms", "dispatch_ms", "kill_ms",
	"follow_p95_ms", "peak_ms", "cleanup_peak_ms", "frames", "over_60hz", "cpu_render_p95_ms",
	"gpu_p95_ms", "draws_max", "width", "height", "vsync_mode", "fps_limit", "gpu", "godot"]
var frozen := PackedFloat64Array()
var frames := PackedFloat64Array()
var render_cpu := PackedFloat64Array()
var render_gpu := PackedFloat64Array()
var dispatch_ms := 0.
var peak := 0.
var cleanup_peak := 0.
var draws := 0
var over := 0

func sample(ms: float, cpu: float, gpu: float, calls: int, cleanup: bool) -> void:
	frames.append(ms)
	peak = maxf(peak, ms)
	if cpu > 0.:
		render_cpu.append(cpu)
	if gpu > 0.:
		render_gpu.append(gpu)
	draws = maxi(draws, calls)
	if ms > 1000. / 60.:
		over += 1
	if cleanup:
		cleanup_peak = maxf(cleanup_peak, ms)

static func median(samples: PackedFloat64Array) -> float:
	if samples.is_empty():
		return -1.
	var ordered := samples.duplicate()
	ordered.sort()
	var n := ordered.size()
	return .5 * (ordered[(n - 1) / 2] + ordered[n / 2])

static func p95(samples: PackedFloat64Array) -> float:
	if samples.is_empty():
		return -1.
	var ordered := samples.duplicate()
	ordered.sort()
	return ordered[ceili(.95 * ordered.size()) - 1]

func finish(variant: int, wave: int, bank: Node) -> Dictionary:
	return {
		"variant": variant, "wave": wave, "label": NAMES[variant],
		"particles": bank.particles, "created": bank.created, "reused": bank.reused,
		"frozen": median(frozen), "dispatch": dispatch_ms, "kill": frames[0],
		"p95": p95(frames.slice(1)), "peak": peak, "cleanup": cleanup_peak,
		"frames": frames.size(), "over": over, "cpu": p95(render_cpu),
		"gpu": p95(render_gpu), "draws": draws
	}

static func summarize(records: Array) -> Array:
	var rows := []
	for id in NAMES.size():
		var series := records.filter(func(r): return r.variant == id)
		if series.is_empty():
			continue
		var row: Dictionary = series.back().duplicate()
		row.n = series.size()
		for key in ["kill", "p95", "peak"]:
			var values := PackedFloat64Array()
			for item in series:
				values.append(item[key])
			row[key] = median(values)
		rows.append(row)
	return rows

static func _ms(value: float) -> String:
	return "%.3f" % value if value >= 0. else ""

static func write_csv(path: String, records: Array, setup: Dictionary) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_csv_line(CSV)
	for r in records:
		file.store_csv_line(PackedStringArray([r.label, r.wave, setup.count,
			["mixed", "wardens", "cantors"][setup.mix], ["standard", "close", "far"][setup.distance],
			bool(r.variant & 1), bool(r.variant & 2), setup.retro, setup.sound, setup.lights,
			r.particles, r.created, r.reused, _ms(r.frozen), _ms(r.dispatch), _ms(r.kill), _ms(r.p95),
			_ms(r.peak), _ms(r.cleanup), r.frames, r.over, _ms(r.cpu), _ms(r.gpu), r.draws,
			setup.size.x, setup.size.y, setup.vsync, setup.limit, RenderingServer.get_video_adapter_name(),
			Engine.get_version_info().string]))
	file.flush()
	var error := file.get_error()
	file.close()
	return error
