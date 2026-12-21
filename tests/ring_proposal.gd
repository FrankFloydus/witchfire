extends RefCounted
## Rejected six-slot fitting retained for comparison only. Never copy into Atelier.
## Each row stores local band centre, proximal angle, radius, roll and depth.
const PHASES := ["rest","clasp","push","cupped"]
const FINGERS := ["index_fit","middle_fit","thumb_fit"]
const PROFILES := [
	[
		[[340,121,-35.8,19.5,-15,11],[354,117,-28.2,19,-18,13],[335,161,-55,18,-10,7],[360,296,-57,32,-27,9]],
		[[305,108,-50.8,18,-24,11],[309,85,-64,18.3,-26,11],[278,130,-80,17.8,-7,4],null],
		# The two traced thumb axes in tests/painted_comparison.gd take priority over the bent nail.
		[[361,199,-19.99,18.8,-3,-5],[386,225,-8.30,19,13,-4],[384,273,-16.11,19.2,0,4],[457,499.3,-31.52,32.4,0,10]]
	],
	[
		[[324,127,-44,19.7,-18,12],[346,151,-30.9,19.6,-19,9],[319,173,-60.5,19.6,-10,9],[381,327,-59.5,35,-24,8]],
		[[292,101,-59.7,21,-24,9],[305,100,-67.7,18.5,-26,10],[277,143,-78.3,19.3,-13,10],null],
		[[337,220,-30.3,18.5,0,-8],[350,264,-6.5,20,7,-5],[355,282,-18.8,20.2,-2,7],[465,544,-26.2,35,-3,10]]
	]
]
static func apply(kits: Array) -> void:
	for side in 2:
		for finger in 3:
			var field: String = FINGERS[finger]
			var fit: Resource = kits[side].get(field).duplicate()
			kits[side].set(field,fit)
			for i in 4:
				var p = PROFILES[side][finger][i]
				if p == null:
					continue # middle is mostly occluded in Channel
				var name: String = PHASES[i]
				var axis := Vector2.from_angle(deg_to_rad(p[2]))
				var origin := Vector2(p[0],p[1])
				var at: float = fit.get(name+"_at")
				var size := (fit.get(name+"_tip") as Vector2).distance_to(fit.get(name+"_base"))
				fit.set(name+"_base",origin-axis*size*at)
				fit.set(name+"_tip",origin+axis*size*(1.-at))
				fit.set(name+"_wrap",Vector3(p[3],p[4],p[5]))
