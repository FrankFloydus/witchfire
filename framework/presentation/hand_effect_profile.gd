extends Resource
## Relative amounts, shared by any gesture. The wrist supplies hue and power.
@export_range(0, 2, .01) var flames := 1.0
@export_range(0, 2, .01) var bloom := 1.0
@export_range(0, 2, .01) var reflected_light := 1.0
@export_range(0, 24) var motes := 12
@export_range(0, 2, .01) var burst := 1.0
@export_range(0, 1, .01) var sustain := .55
