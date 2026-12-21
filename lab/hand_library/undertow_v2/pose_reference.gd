extends SceneTree
# Isolate the exact on-screen crop the owner identified. No previous
# generated poses or forearms are fed back as anatomy references.
func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var file := "res://docs/images/undertow-pose.png"
	if FileAccess.get_sha256(file)!="9e1217b69e809a291def952425668266a0c402a2c6ab1aa451958c9000a27697":
		quit(1)
		return
	var img:=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(file))!=OK:
		quit(1)
		return
	var crop:=img.get_region(Rect2i(992,536,380,250))
	crop.resize(1140,750,Image.INTERPOLATE_CUBIC)
	quit(crop.save_png("res://proof/hand_axes/right-reference.png"))
