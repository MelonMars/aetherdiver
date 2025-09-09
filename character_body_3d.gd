extends CharacterBody3D

@export_group("Movement")
@export var speed = 5.0
@export var vertical_speed = 4.0

@export_group("Look")
@export var mouse_sensitivity = 0.002

@onready var camera: Camera3D = $Camera3D 

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, -deg_to_rad(90), deg_to_rad(90))

	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


	if event.is_action_pressed("print_position"):
		print("Player Position: ", global_position)


func _physics_process(delta):
	var input_dir = Input.get_vector("left", "right", "forward", "backward")
	
	var direction = (camera.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	velocity = direction * speed
	
	var vertical_movement = Input.get_axis("down", "up")
	velocity.y += vertical_movement * vertical_speed
	
	move_and_slide()
