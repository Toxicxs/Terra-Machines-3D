extends Node3D
## Lightweight height-field terrain for mobile mining gameplay.
## The grid is deliberately small so rebuilding its mesh remains affordable on phones.

const GRID_CELLS := 24
const TERRAIN_SIZE := 36.0
const DIG_RADIUS := 2.35
const MIN_HEIGHT := -2.4

var heights: Array[PackedFloat32Array] = []
var terrain_mesh: MeshInstance3D
var collision_shape: CollisionShape3D
var removed_soil := 0.0

func _ready() -> void:
	_initialize_heightfield()
	_rebuild_surface()

func _initialize_heightfield() -> void:
	heights.clear()
	for z in range(GRID_CELLS + 1):
		var row := PackedFloat32Array()
		for x in range(GRID_CELLS + 1):
			var px := float(x) / GRID_CELLS
			var pz := float(z) / GRID_CELLS
			var gentle_ridge := sin(px * PI * 2.0) * cos(pz * PI * 1.5) * 0.12
			row.append(gentle_ridge)
		heights.append(row)

func dig(world_position: Vector3, radius: float = DIG_RADIUS, depth: float = 0.28) -> float:
	var local_position := to_local(world_position)
	var spacing := TERRAIN_SIZE / GRID_CELLS
	var center_x := local_position.x / spacing + GRID_CELLS * 0.5
	var center_z := local_position.z / spacing + GRID_CELLS * 0.5
	var changed := false
	var soil_volume := 0.0
	var reach := int(ceil(radius / spacing))
	for z in range(maxi(0, int(center_z) - reach), mini(GRID_CELLS + 1, int(center_z) + reach + 1)):
		for x in range(maxi(0, int(center_x) - reach), mini(GRID_CELLS + 1, int(center_x) + reach + 1)):
			var distance := Vector2(float(x) - center_x, float(z) - center_z).length() * spacing
			if distance > radius:
				continue
			var falloff := 1.0 - smoothstep(0.0, radius, distance)
			var amount := depth * falloff
			var next_height := maxf(MIN_HEIGHT, heights[z][x] - amount)
			var removed := heights[z][x] - next_height
			if removed > 0.0001:
				heights[z][x] = next_height
				soil_volume += removed * spacing * spacing * 0.35
				changed = true
	if changed:
		removed_soil += soil_volume
		_rebuild_surface()
	return soil_volume

func get_removed_soil() -> float:
	return removed_soil

func _rebuild_surface() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spacing := TERRAIN_SIZE / GRID_CELLS
	for z in range(GRID_CELLS):
		for x in range(GRID_CELLS):
			var x0 := -TERRAIN_SIZE * 0.5 + float(x) * spacing
			var z0 := -TERRAIN_SIZE * 0.5 + float(z) * spacing
			var p00 := Vector3(x0, heights[z][x], z0)
			var p01 := Vector3(x0, heights[z + 1][x], z0 + spacing)
			var p10 := Vector3(x0 + spacing, heights[z][x + 1], z0)
			var p11 := Vector3(x0 + spacing, heights[z + 1][x + 1], z0 + spacing)
			surface.add_vertex(p00)
			surface.add_vertex(p01)
			surface.add_vertex(p10)
			surface.add_vertex(p10)
			surface.add_vertex(p01)
			surface.add_vertex(p11)
	surface.generate_normals()
	var generated_mesh := surface.commit()
	if terrain_mesh == null:
		terrain_mesh = MeshInstance3D.new()
		terrain_mesh.name = "DeformableSoil"
		var soil_material := StandardMaterial3D.new()
		soil_material.albedo_color = Color("#987047")
		soil_material.roughness = 1.0
		terrain_mesh.material_override = soil_material
		add_child(terrain_mesh)
		var body := StaticBody3D.new()
		body.name = "SoilCollision"
		collision_shape = CollisionShape3D.new()
		body.add_child(collision_shape)
		add_child(body)
	terrain_mesh.mesh = generated_mesh
	collision_shape.shape = generated_mesh.create_trimesh_shape()
