extends Resource
## A missing response leaves delivery damage flat. Zero at either endpoint
## inherits that payload's damage, allowing a shared curve on different bolts.
@export_enum("linear", "stepped") var response := "linear"
@export_range(0, 200) var low_damage := 0
@export_range(0, 200) var full_damage := 0
@export_range(0.001, 1., 0.001) var full_power := 1.
@export_group("Stepped only")
@export_range(0., 1., 0.001) var half_power := .5
@export_range(1, 200) var half_damage := 1

func resolve(base: int, power: float) -> int:
	var low := low_damage if low_damage > 0 else base
	var full := full_damage if full_damage > 0 else base
	if power >= full_power:
		return full
	if response == "stepped":
		return half_damage if power >= half_power else low
	return roundi(lerpf(low, full, clampf(power / full_power, 0., 1.)))
