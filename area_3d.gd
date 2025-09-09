extends Area3D

var is_artifact = true

func _ready():
	connect("body_entered", Callable(self, "_on_body_entered"))

func _on_body_entered(body):
	if "player" in body.name.to_lower():
		print("Artifact found! Game Over.")
		get_tree().change_scene_to_file("res://game_over.tscn")
  
