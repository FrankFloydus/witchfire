extends Panel
## The host owns the flat dictionary. Choosing a profile only changes which keys we edit.
signal changed

const Profile := preload("res://game/characters/witch/camera/camera_profile.gd")
const ButtonScene := preload("res://game/ui/hud/UI_Button.tscn")
const SliderScene := preload("res://game/ui/hud/UI_Slider.tscn")
const GROUPS := {
	"Kick": ["yaw", "pitch", "travel", "recovery"],
	"Lens": ["pull", "burst", "tremor", "rate", "boost"],
	"Shake": ["shake", "frequency", "duration", "attack", "decay"],
	"Axes": ["horizontal", "vertical", "roll"],
	"Hit": ["impact", "radius"],
}
const LABELS := {
	"amount": ["Global amount", "%"],
	"yaw": ["Shoulder turn", "°"],
	"pitch": ["Vertical kick", "°"],
	"travel": ["Forward travel", " cm"],
	"recovery": ["Recovery", " s"],
	"pull": ["Draw · FoV reduction", "°"],
	"burst": ["Release · FoV gain", "°"],
	"tremor": ["Hold tremor", "°"],
	"rate": ["Tremor frequency", " Hz"],
	"boost": ["Full charge bonus", "%"],
	"shake": ["Launch shake", "°"],
	"frequency": ["Frequency", " Hz"],
	"duration": ["Duration", " s"],
	"attack": ["Time to peak", " ms"],
	"decay": ["Decay exponent", ""],
	"horizontal": ["Horizontal shake", "%"],
	"vertical": ["Vertical shake", "%"],
	"roll": ["Roll shake", "%"],
	"impact": ["Impact shake", "°"],
	"radius": ["Impact range", " m"],
}
const NOTES := {
	"Kick": "Shoulder turn · − right / + left",
	"Lens": "Field of view in degrees",
	"Shake": "Higher decay fades faster",
	"Axes": "Affects launch and impact shake",
	"Hit": "Shake fades to zero at this range",
}

var fields := {}
var profile := "quick"
var _group := "Kick"
var _values: Dictionary

func _ready() -> void:
	var row := 0
	for id in Profile.TITLES:
		var button = _button(id, Profile.TITLES[id])
		button.position = Vector2(20, 46 + 44 * row)
		row += 1
		button.size.x = 224
		button.icon = preload("res://game/ui/icons/TEX_Icon_Diamond.svg")
		button.active_icon = preload("res://game/ui/icons/TEX_Icon_Lit.svg")
		button.pressed.connect(select_profile.bind(id))
		$Profiles.add_child(button)
	$Reset.pressed.connect(_reset)
	for group in GROUPS:
		var button = _button(group, group)
		button.custom_minimum_size.x = 0
		button.theme_type_variation = &"Preset"
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(select_group.bind(group))
		$Groups.add_child(button)
	for key in LABELS:
		var slider = SliderScene.instantiate()
		slider.set_script(preload("res://game/ui/hud/camera_motion_slider.gd"))
		slider.name = key
		slider.caption = LABELS[key][0]
		slider.suffix = LABELS[key][1]
		var limits: Array = Profile.RANGES[key]
		slider.min_value = limits[0]
		slider.max_value = limits[1]
		slider.step = limits[2]
		slider.position = Vector2(21, 33)
		slider.size = Vector2(262, 18)
		slider.value_changed.connect(_adjust.bind(key))
		fields[key] = slider
		add_child(slider)
	fields.amount.tooltip_text = "Scale all three motion profiles together. Set to 0% to disable them."
	fields.boost.tooltip_text = "Extra kick, FoV gain and shake at full charge."
	fields.attack.tooltip_text = "Time to reach full shake, up to half its duration."
	restore(Profile.defaults())

func _button(id: String, title: String):
	var button = ButtonScene.instantiate()
	button.name = id
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.key_text = ""
	button.toggle_mode = true
	return button

func restore(values: Dictionary) -> void:
	_values = values
	select_profile(profile)

func select_profile(id: String) -> void:
	profile = id
	for name_id in Profile.TITLES:
		$Profiles.get_node(name_id).set_active(name_id == profile)
	for key in fields:
		fields[key].set_value_no_signal(_values[_key(key)])
		fields[key]._update_label()
	select_group(_group)

func select_group(group: String) -> void:
	_group = group
	for button in $Groups.get_children():
		button.set_active(button.name == group)
	for key in fields:
		var row: int = GROUPS[group].find(key)
		var charged_only: bool = key in ["tremor", "rate", "boost"]
		fields[key].visible = key == "amount" or (row >= 0 and (profile == "charged" or not charged_only))
		if row >= 0:
			fields[key].position.y = 126 + 43 * row
	$Note.text = NOTES[group]
	if group == "Kick" and profile == "quick":
		$Note.text = "Positive turns left · mirrored on RMB"

func _key(key: String) -> String:
	return key if key == "amount" else profile + "." + key

func _adjust(value: float, key: String) -> void:
	_values[_key(key)] = value
	changed.emit()

func _reset() -> void:
	var defaults := Profile.defaults()
	for key in Profile.BASE:
		_values[_key(key)] = defaults[_key(key)]
	select_profile(profile)
	changed.emit()
