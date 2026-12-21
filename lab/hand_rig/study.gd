extends Control
## Reference on the left, live GLB under the same key on the right.
@export var clay: Material
@onready var lens := $Stage/Sculpt/Lens
@onready var model := $Stage/Sculpt/Lens/Studio/Turntable/LeftHand
@onready var spin := $Stage/Sculpt/Lens/Studio/Turntable
@onready var arm := $Stage/Sculpt/Lens/Studio/Turntable/LeftHand/Sorceress/Skeleton3D
@onready var clip: AnimationPlayer = model.get_node("AnimationPlayer")
@onready var ring := $Stage/Sculpt/Lens/Studio/Turntable/LeftHand/Sorceress/Skeleton3D/Emerald
@onready var timeline := $Desk/Timeline
@onready var help: String = $Desk/Hint.text
var _turning := false
var sprites
@onready var cam: Camera3D = $Stage/Sculpt/Lens/Studio/Camera
@onready var camera_origin := cam.position
@onready var camera_size := cam.size
@onready var pivot: Vector3 = spin.position

func _ready() -> void:
	sprites = load("res://lab/hand_rig/sprites.tscn").instantiate()
	sprites.autoplay = false
	sprites.visible = false
	$Stage/Sculpt.add_child(sprites)
	var src: ShaderMaterial = $Stage/Paint/Illustration.material
	var mat: ShaderMaterial = arm.get_node("Dorsum").get_active_material(0)
	var points := PackedVector4Array()
	var colors := PackedVector3Array()
	points.resize(23)
	colors.resize(23)
	var key: Vector3 = mat.get_shader_parameter("key")
	points[3] = Vector4(key.x, key.y, key.z, mat.get_shader_parameter("reach"))
	colors[3] = mat.get_shader_parameter("radiance")
	src.set_shader_parameter("points",points)
	src.set_shader_parameter("radiance",colors)
	clip.play("Gather")
	clip.advance(0)
	timeline.max_value = clip.current_animation_length
	timeline.value_changed.connect(seek)
	timeline.drag_started.connect(func(): set_playing(false))
	$Desk/Play.pressed.connect(func(): set_playing(not clip.is_playing()))
	$Desk/Ring.toggled.connect(func(on):
		ring.visible = on
		sprites.equipped = on
	)
	$Desk/Slow.toggled.connect(func(on): clip.speed_scale = 0.25 if on else 1.0)
	$Desk/Retro.toggled.connect(func(on): $Display.material.set_shader_parameter("retro", on))
	$Desk/Clay.toggled.connect(func(_on):
		$Desk/Bind.set_pressed_no_signal(false)
		$Desk/Baked.set_pressed_no_signal(false)
		_display_mode()
	)
	$Desk/Bind.toggled.connect(func(on):
		$Desk/Clay.set_pressed_no_signal(on)
		$Desk/Baked.set_pressed_no_signal(false)
		_display_mode()
	)
	$Desk/Baked.toggled.connect(func(_on):
		$Desk/Bind.set_pressed_no_signal(false)
		$Desk/Clay.set_pressed_no_signal(false)
		_display_mode()
	)
	lens.gui_input.connect(_spin)
	lens.get_node("Studio").gui_disable_input = true
	lens.mouse_target = true
	_update_readout()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE:
			if not arm.show_rest_only:
				set_playing(not clip.is_playing())
		KEY_B: $Desk/Bind.button_pressed = not $Desk/Bind.button_pressed
		KEY_S: $Desk/Baked.button_pressed = not $Desk/Baked.button_pressed
		KEY_C: $Desk/Clay.button_pressed = not $Desk/Clay.button_pressed
		KEY_R: $Desk/Retro.button_pressed = not $Desk/Retro.button_pressed
		KEY_E: $Desk/Ring.button_pressed = not $Desk/Ring.button_pressed
		KEY_HOME: seek(0.0)
		KEY_LEFT, KEY_RIGHT:
			var rate := 12.0 if sprites.visible else 30.0
			var frame := mini(floori(clip.current_animation_position * rate + 0.0001), 35 if sprites.visible else 90)
			seek(float(frame + (1 if event.keycode == KEY_RIGHT else -1)) / rate)
		_: return
	get_viewport().set_input_as_handled()

func _display_mode() -> void:
	var inspect: bool = $Desk/Clay.button_pressed
	var neutral: bool = $Desk/Bind.button_pressed
	var baked: bool = $Desk/Baked.button_pressed
	sprites.visible = baked
	lens.visible = not baked
	arm.show_rest_only = neutral
	for part in arm.get_children():
		if part is MeshInstance3D and part != ring:
			part.material_override = clay if inspect else null
			if part.name in [&"Cuff", &"Sleeve"]:
				part.visible = not inspect
	_turning = false
	spin.rotation = Vector3.ZERO
	spin.position = Vector3(-.018,.052,0) if neutral else pivot
	model.position = -spin.position
	cam.position = Vector3(-.018,.051,.72) if neutral else camera_origin
	cam.size = .322 if neutral else (.279 if inspect else camera_size)
	lens.mouse_default_cursor_shape = Control.CURSOR_DRAG if inspect else Control.CURSOR_ARROW
	$Desk/Hint.text = help
	$Desk/Model.text = "Blender    ·    Rigged hand"
	if inspect:
		$Desk/Model.text = "Rest position    ·    Open bind" if neutral else "Blender    ·    Clay inspection"
		$Desk/Hint.text = "Drag the sculpt to rotate    ·    Right click to reset view    ·    C    Return to painted view"
	if baked:
		$Desk/Model.text = "2D    ·    Baked sprites    /    12 fps"
		$Desk/Hint.text = "E    Equip emerald       ·       S    Return to rig       ·       Space    Play / Pause       ·       Left / Right    Step"
	if neutral:
		set_playing(false)
	$Desk/Play.disabled = neutral
	$Desk/Slow.disabled = neutral
	timeline.editable = not neutral
	_update_readout()

func _spin(event: InputEvent) -> void:
	if not $Desk/Clay.button_pressed:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_turning = event.pressed
		if event.button_index == MOUSE_BUTTON_RIGHT:
			spin.rotation = Vector3.ZERO
	elif event is InputEventMouseMotion and _turning and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		spin.rotation.y += event.relative.x * .009
		spin.rotation.x = clampf(spin.rotation.x + event.relative.y * .009, -1.35, 1.35)

func _process(_delta: float) -> void:
	if clip.is_playing():
		_update_readout()

func _update_readout() -> void:
	var t := clip.current_animation_position
	timeline.set_value_no_signal(t)
	sprites.seek(minf(t, float(sprites.COUNT - 1) / sprites.FPS))
	if arm.show_rest_only:
		$Desk/Time.text = "Bind"
		return
	if sprites.visible:
		$Desk/Time.text = "%02d / 36" % (1 + sprites.get_node("Hand").frame)
		return
	$Desk/Time.text = "%02d / 91" % (1 + roundi(t * 30))

func set_playing(on: bool) -> void:
	if on:
		clip.play()
	else:
		clip.pause()
	$Desk/Play.text = "Pause" if on else "Play"

func seek(t: float) -> void:
	if arm.show_rest_only:
		return
	set_playing(false)
	# AnimationPlayer wraps a looping clip at exactly length. Keep the final
	# manual sample on the last exposed cel, independent of autoplay.
	clip.seek(clampf(t,0.0,timeline.max_value - 0.0001),true)
	_update_readout()
