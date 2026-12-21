extends RefCounted
## Reusable view presets. Store flat keys because tuning_store accepts scalar values.
const TITLES := {"quick": "Quick Cast", "push": "Level Push", "charged": "Charged Push"}
# Slider minimum, maximum and resolution. Angles in degrees, travel in cm.
const RANGES := {
	"amount": [0., 2., .05],
	"yaw": [-2., 2., .01], "pitch": [-3., 3., .01], "travel": [0., 12., .1],
	"recovery": [.08, .8, .01], "pull": [0., 12., .1], "burst": [0., 8., .1],
	"tremor": [0., 1., .01], "rate": [1., 25., .5],
	"shake": [0., 2.5, .01], "frequency": [3., 30., .5], "duration": [.05, .6, .01],
	"attack": [0., 50., 1.], "decay": [.5, 5., .1],
	"horizontal": [0., 2., .05], "vertical": [0., 2., .05], "roll": [0., 2., .05],
	"impact": [0., 2., .01], "radius": [1., 30., .5], "boost": [0., 2., .05],
}
const BASE := {
	"yaw": 0., "pitch": .85, "travel": 4., "recovery": .25, "pull": 1.6, "burst": 1.4,
	"tremor": 0., "rate": 11., "shake": .54, "frequency": 17., "duration": .19,
	"attack": 9., "decay": 2., "horizontal": .65, "vertical": 1., "roll": .15,
	"impact": .22, "radius": 10., "boost": 0.,
}
const PRESETS := {
	"quick": {"yaw": .58, "pitch": .16, "travel": .6, "recovery": .17, "pull": 0.,
		"burst": 0., "shake": .06, "duration": .1, "roll": 0., "impact": .04, "radius": 5.},
	"push": {},
	"charged": {"travel": 5., "recovery": .32, "pull": 5., "burst": 1.8, "tremor": .26,
		"shake": .65, "duration": .25, "frequency": 15., "impact": .38, "radius": 16., "boost": .65},
}

static func defaults() -> Dictionary:
	var values := {"amount": 1.}
	for id in PRESETS:
		for key in BASE:
			values[id + "." + key] = PRESETS[id].get(key, BASE[key])
	return values

static func restore(saved: Dictionary) -> Dictionary:
	var values := defaults()
	for key: String in values:
		var value: Variant = saved.get(key)
		var limits: Array = RANGES[key.get_slice(".", key.count("."))]
		if (value is float or value is int) and is_finite(value) and value >= limits[0] and value <= limits[1]:
			values[key] = snappedf(value, limits[2])
	return values
