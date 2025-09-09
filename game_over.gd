extends CanvasLayer

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_restart_button_pressed():
	print("RESTARTING")
	get_tree().change_scene_to_file('res://node_3d.tscn')
