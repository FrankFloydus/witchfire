extends "res://lab/fingers/sustained/caster.gd"
## Mouse buttons follow wrists. Internally bit 1 is Grasp and bit 2 is flame.
var grasp
var _queued := false

func equip_casts(left_grasp: bool, sustain_grip) -> void:
	cancel()
	if left_grasp != _sorcery_on_left:
		var previous := _sorcery.position
		_sorcery.position = _flame.position
		_flame.position = previous
	_sorcery_on_left = left_grasp
	grip = sustain_grip
	stream.bind(self, grip, left_grasp)

func trigger(bit: int, down: bool) -> void:
	var grasp_button := 2 if _sorcery_on_left else 1
	if bit != grasp_button:
		super.trigger(2, down)
	elif down and not (_buttons & 1):
		_buttons |= 1
		_wake()
		_queued = true
		_repeat()
	elif not down and _buttons & 1:
		_buttons &= ~1
		_queued = false
		grasp.let_go()

func _repeat() -> void:
	# Buffer a fresh press during the return. A held press cannot retrigger.
	if _queued and not grasp.active:
		_queued = false
		grasp.begin()

func _keep_grasp_for_tuning() -> void:
	# Stop only the opposite wrist. A full cancel would also drop the victim.
	_queued = false
	_free_look = false
	super.trigger(2, false)
	grip.cancel()
	stream.clear()
	_flame.light_energy = 0.

func cancel() -> void:
	_queued = false
	if grasp:
		grasp.cancel()
	super.cancel()

func recoil() -> void:
	_kick = .54 * kick_scale
	_shock = maxf(_shock, .26 * kick_scale)
