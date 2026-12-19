@tool
extends Resource
## Proximal phalanx from the knuckle to the first bend in each painting.
## Coordinates start at the top left of each left-hand cell. Cupped uses
## native pixels on the 1672 by 941 sheet, before viewport scaling.

@export_group("Rest")
@export var rest_base := Vector2(290, 118):
	set(value):
		rest_base = value
		emit_changed()
@export var rest_tip := Vector2(339, 58):
	set(value):
		rest_tip = value
		emit_changed()
@export_range(0, 1, 0.001) var rest_at := 0.234:
	set(value):
		rest_at = value
		emit_changed()
## Shank radius in native pixels, dorsal roll and tilt in degrees.
@export var rest_wrap := Vector3(18.5, -27, 11):
	set(value):
		rest_wrap = value
		emit_changed()

@export_group("Clasp")
@export var clasp_base := Vector2(296, 105):
	set(value):
		clasp_base = value
		emit_changed()
@export var clasp_tip := Vector2(331, 32):
	set(value):
		clasp_tip = value
		emit_changed()
@export_range(0, 1, 0.001) var clasp_at := 0.297:
	set(value):
		clasp_at = value
		emit_changed()
## Shank radius in native pixels, dorsal roll and tilt in degrees.
@export var clasp_wrap := Vector3(17.8, -37.3, 11):
	set(value):
		clasp_wrap = value
		emit_changed()

@export_group("Push")
@export var push_base := Vector2(270, 166):
	set(value):
		push_base = value
		emit_changed()
@export var push_tip := Vector2(284, 84):
	set(value):
		push_tip = value
		emit_changed()
@export_range(0, 1, 0.001) var push_at := 0.453:
	set(value):
		push_at = value
		emit_changed()
## Shank radius in native pixels, dorsal roll and tilt in degrees.
@export var push_wrap := Vector3(18.5, -8.2, 4.5):
	set(value):
		push_wrap = value
		emit_changed()

@export_group("Cupped")
@export var cupped_base := Vector2(352, 335):
	set(value):
		cupped_base = value
		emit_changed()
@export var cupped_tip := Vector2(431, 288):
	set(value):
		cupped_tip = value
		emit_changed()
@export_range(0, 1, 0.001) var cupped_at := 0.57:
	set(value):
		cupped_at = value
		emit_changed()
## Shank radius in native pixels, dorsal roll and tilt in degrees.
@export var cupped_wrap := Vector3(23.8, -44, 15.65):
	set(value):
		cupped_wrap = value
		emit_changed()

## Local X points from the knuckle toward the fingertip. Y crosses the finger.
func frame(i: int) -> Transform2D:
	var base: Vector2 = [rest_base, clasp_base, push_base, cupped_base][i]
	var tip: Vector2 = [rest_tip, clasp_tip, push_tip, cupped_tip][i]
	var at: float = [rest_at, clasp_at, push_at, cupped_at][i]
	var axis := (tip - base).normalized()
	if axis.is_zero_approx():
		axis = Vector2.UP
	return Transform2D(axis, Vector2(-axis.y, axis.x), base.lerp(tip, at))

func wrap(i: int) -> Vector3:
	return [rest_wrap, clasp_wrap, push_wrap, cupped_wrap][i]

## Project the dorsal surface onto the drawing. Roll controls how much
## of the setting faces away. Tilt changes which edge of the band is visible.
func seat(i: int) -> Vector2:
	var bone := frame(i)
	var profile := self.wrap(i)
	var yaw := deg_to_rad(profile.y)
	var pitch := deg_to_rad(profile.z)
	return bone.origin + profile.x * (bone.y * sin(yaw) + bone.x * cos(yaw) * sin(pitch))
