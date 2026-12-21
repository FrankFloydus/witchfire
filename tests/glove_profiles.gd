extends SceneTree
## Exercise a designer edit on a local copy with the real Atelier and picker.
const ATELIER := preload("res://game/characters/witch/atelier/SCN_Witch_Atelier.tscn")
const DEFAULT := preload("res://data/catalogs/CAT_Gloves.tres")
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _run() -> void:
	var trial = ATELIER.instantiate()
	_check(trial.glove_catalog == DEFAULT, "Atelier default glove catalog")
	var edited := DEFAULT.duplicate(true)
	edited.models.reverse()
	edited.models.resize(2)
	edited.models[0].title = "Test Gloves"
	trial.glove_catalog = edited
	root.add_child(trial)
	var grid: GridContainer = trial.picker.gloves
	_check(grid.get_child_count() == 3 and grid.get_child(1).text == "Test Gloves"
		and grid.get_child(1).name == "chapel", "Edited name, order and model count")
	_check(trial.glove.is_empty(), "Gloves must be off at startup")
	trial.toggle_gloves()
	_check(trial.paint._glove == "chapel", "First toggle uses the edited order")
	trial.cycle_gloves()
	_check(trial.paint._glove == "scale", "Edited second pair")
	trial.toggle_gloves()
	trial.toggle_gloves()
	_check(trial.paint._glove == "scale", "Restore the last pair")
	trial.cycle_gloves()
	_check(trial.paint._glove == "chapel", "Wrap around the edited catalog")
	trial.free()
	_check(DEFAULT.models.size() == 5 and DEFAULT.models.back().title == "Chapel Gloves",
		"Local edits leaked into the shared catalog")
	trial = ATELIER.instantiate()
	edited.models.clear()
	trial.glove_catalog = edited
	root.add_child(trial)
	trial.cycle_gloves()
	trial.toggle_gloves()
	_check(trial.glove.is_empty() and trial.picker.gloves.get_child_count() == 1, "Empty catalog")
	trial.free()
	print("Glove profiles. Errors ", errors)
	quit(1 if errors else 0)
