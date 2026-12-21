extends SceneTree
## Exercise Tab independently of the dungeon with a changing spell catalog.
const PICKER := preload("res://game/characters/witch/atelier/SCN_Witch_Picker.tscn")
const TITLES := ["Quick Cast", "Charged Cast", "Invocation", "Quick Fist", "Ward", "Sustained", "Grasp", "Undertow", "Rimebind"]
var failures := 0
var picks := []

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _run() -> void:
	var picker = PICKER.instantiate()
	root.add_child(picker)
	paused = true
	picker.menu(true)
	picker.selected.connect(func(side, index): picks.append([side, index]))
	var panel: Control = picker.get_node("Shade/Panel")
	var hands := panel.get_node("Body/Hands")
	var left := hands.get_node("Left")
	var right := hands.get_node("Right")
	for column in [left, right]:
		_check(not column.has_node("Snap") and column.has_node("QuickFist"), "Retired gesture in the picker preview")
	var names := TITLES.duplicate()
	var hints := names.map(func(title): return "Use " + title)
	picker.refresh(3, 8, names, hints)
	await process_frame
	for column in [left, right]:
		for i in TITLES.size():
			var button: Button = column.get_node(TITLES[i].replace(" ", ""))
			_check(button.get_index() == i + 1 and button.visible and button.text == TITLES[i], "Spell order")
			_check(not button.disabled and button.tooltip_text == hints[i], "Default availability")
	_check(left.get_node("QuickFist").button_pressed and right.get_node("Rimebind").button_pressed, "Initial pair")
	_check(not hands.get_node("LeftScroll").visible, "Unexpected scrollbar")

	for i in 16:
		names.append("Trial %d" % i)
		hints.append("Hint %d" % i)
	var restrictions := []
	restrictions.resize(names.size())
	restrictions.fill("either")
	restrictions[0] = "left"
	restrictions[1] = "right"
	restrictions[-1] = "right"
	picker.refresh(0, 24, names, hints, restrictions)
	await process_frame
	await process_frame
	_check(panel.get_global_rect().encloses(panel.get_node("Body/Resume").get_global_rect()), "Spellbook overflow")
	_check(left.get_node("QuickCast").visible and not right.get_node("QuickCast").visible, "Independent scrolling")
	_check(right.get_node("Trial15").visible and right.get_node("Trial15").button_pressed, "Last selection")
	_check(right.get_node("Hint").text == "Hint 15", "Stale hint")
	_check(left.get_node("Trial15").disabled and right.get_node("QuickCast").disabled, "Hand restrictions")
	_check("Right hand only" in left.get_node("ChargedCast").tooltip_text, "Missing requirement")
	left.get_node("Trial15").pressed.emit()
	right.get_node("Trial15").pressed.emit()
	_check(picks == [["right", 24]], "Disabled or duplicate selection")
	var wheel := InputEventMouseButton.new()
	wheel.position = left.get_node("QuickCast").get_global_rect().get_center()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	root.push_input(wheel, true)
	await process_frame
	_check(not left.get_node("QuickCast").visible and left.get_node("Trial0").visible, "Wheel over spell")
	picker.refresh(24, 0, names, hints)
	_check(left.get_node("Trial15").button_pressed and not right.get_node("QuickCast").disabled, "Restrictions did not reset")

	picker.refresh(1, 0, ["A", "B"], ["First", "Second"], ["right", "left"])
	picker.refresh(1, 0, ["B", "A"], ["Second", "First"])
	_check(left.get_child_count() == 4 and not hands.get_node("LeftScroll").visible, "Stale rows")
	left.get_node("A").pressed.emit()
	_check(picks.back() == ["left", 1] and left.get_node("A").button_pressed, "Reordered selection")
	picker.refresh(-1, -1, [], [])
	_check(left.get_child_count() == 2 and right.get_node("Hint").text.is_empty(), "Empty catalog")
	picker.refresh(0, 8, TITLES, hints)
	right.get_node("Rimebind").pressed.emit()
	_check(picks == [["right", 24], ["left", 1], ["right", 8]], "Restored selection")
	print("Spell picker errors: ", failures)
	quit(1 if failures else 0)
