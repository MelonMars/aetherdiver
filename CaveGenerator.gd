@tool
extends Node3D

@export_group("Cave Dimensions")
@export var size := Vector3i(50, 20, 50)

@export_group("Generation Parameters")
@export_range(0, 100, 1) var fill_percentage : int = 45
@export_range(0, 10) var simulation_steps : int = 5
@export_range(0, 26) var birth_threshold : int = 13
@export_range(0, 26) var survival_threshold : int = 12
@export_range(0, 25) var central_open_radius : int = 3

@export_group("Visualization")
@export var block_mesh : Mesh = BoxMesh.new()
@export var block_material : Material = StandardMaterial3D.new()

@export_group("Game Objects")
@export var artifact_scene : PackedScene

@export_group("Actions")
@export var generate_in_editor := false:
	set(value):
		if value:
			generate_cave()
			generate_in_editor = false

var _grid: Array = []
var _old_grid: Array = []
var _mmi: MultiMeshInstance3D

func _ready():
	if not Engine.is_editor_hint():
		generate_cave()

func generate_cave():
	_clear_existing_blocks()

	if not _mmi or not is_instance_valid(_mmi):
		_mmi = MultiMeshInstance3D.new()
		add_child(_mmi)

	_initialize_grid()
	_run_simulation()
	_draw_cave()
	_spawn_artifact()

	print("Cave generation complete.")


func _initialize_grid():
	_grid.clear()
	_grid.resize(size.x)

	var rng = RandomNumberGenerator.new()
	var center = size / 2

	for x in range(size.x):
		_grid[x] = []
		_grid[x].resize(size.y)
		for y in range(size.y):
			_grid[x][y] = []
			_grid[x][y].resize(size.z)
			for z in range(size.z):
				var distance_to_center = Vector3i(x, y, z).distance_to(center)
				if distance_to_center < central_open_radius:
					_grid[x][y][z] = 0
				elif x == 0 or x == size.x - 1 or y == 0 or y == size.y - 1 or z == 0 or z == size.z - 1:
					_grid[x][y][z] = 1
				else:
					if rng.randi_range(0, 100) < fill_percentage:
						_grid[x][y][z] = 1
					else:
						_grid[x][y][z] = 0

func _run_simulation():
	_old_grid = var_to_bytes(_grid)
	_old_grid = bytes_to_var(_old_grid)

	for i in range(simulation_steps):
		var new_grid = []
		new_grid.resize(size.x)
		for x in range(size.x):
			new_grid[x] = []
			new_grid[x].resize(size.y)
			for y in range(size.y):
				new_grid[x][y] = []
				new_grid[x][y].resize(size.z)
				for z in range(size.z):
					var neighbor_walls = _get_neighbor_wall_count(x, y, z, _grid)
					var old_state = _grid[x][y][z]

					if old_state == 0:
						if neighbor_walls > birth_threshold:
							new_grid[x][y][z] = 1
						else:
							new_grid[x][y][z] = 0
					else:
						if neighbor_walls < survival_threshold:
							new_grid[x][y][z] = 0
						else:
							new_grid[x][y][z] = 1
		_grid = new_grid


func _get_neighbor_wall_count(x: int, y: int, z: int, read_grid: Array) -> int:
	var wall_count = 0
	for nx in range(x - 1, x + 2):
		for ny in range(y - 1, y + 2):
			for nz in range(z - 1, z + 2):
				if nx >= 0 and nx < size.x and ny >= 0 and ny < size.y and nz >= 0 and nz < size.z:
					if not (nx == x and ny == y and nz == z):
						wall_count += read_grid[nx][ny][nz]
				else:
					wall_count += 1
	return wall_count

func _draw_cave():
	var wall_count = 0
	for x in range(size.x):
		for y in range(size.y):
			for z in range(size.z):
				if _grid[x][y][z] == 1:
					wall_count += 1

	var multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = block_mesh
	multimesh.instance_count = wall_count

	_mmi.multimesh = multimesh
	if block_material:
		_mmi.material_override = block_material

	var instance_idx = 0
	var offset = Vector3(size) / 2.0
	for x in range(size.x):
		for y in range(size.y):
			for z in range(size.z):
				if _grid[x][y][z] == 1:
					var position = Vector3(x, y, z) - offset
					var transform = Transform3D(Basis(), position)
					multimesh.set_instance_transform(instance_idx, transform)
					instance_idx += 1

	_create_cave_collision()

func _create_cave_collision():
	var static_body = StaticBody3D.new()
	add_child(static_body)
	var offset = Vector3(size) / 2.0

	for x in range(size.x):
		for y in range(size.y):
			for z in range(size.z):
				if _grid[x][y][z] == 1:
					var collision_shape = CollisionShape3D.new()
					collision_shape.shape = BoxShape3D.new()
					collision_shape.position = Vector3(x, y, z) - offset
					static_body.add_child(collision_shape)

func _spawn_artifact():
	if not artifact_scene:
		print("Artifact scene not set. Cannot spawn artifact.")
		return

	var spawn_location = _find_valid_spawn_location()
	if spawn_location == Vector3.INF:
		print("Could not find a valid spawn location for the artifact.")
		return

	var artifact = artifact_scene.instantiate()
	var offset = Vector3(size) / 2.0
	artifact.position = spawn_location - offset
	add_child(artifact)
	print("Artifact spawned at: ", artifact.position)

func _find_valid_spawn_location() -> Vector3:
	var valid_locations = []
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			for z in range(1, size.z - 1):
				if _grid[x][y][z] == 1 and _grid[x][y + 1][z] == 0:
					valid_locations.append(Vector3(x, y + 1, z))
	
	if not valid_locations.is_empty():
		return valid_locations[randi() % valid_locations.size()]
	
	return Vector3.INF


func _clear_existing_blocks():
	if _mmi and is_instance_valid(_mmi):
		if _mmi.multimesh:
			_mmi.multimesh.instance_count = 0

	for child in get_children():
		if child is StaticBody3D or (child.get("is_artifact") and child.is_artifact):
			child.queue_free()
