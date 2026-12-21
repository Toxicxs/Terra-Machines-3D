extends Node3D
## Height-field terrain tuned for mobile mining.
## A denser grid and deterministic noise create a more natural surface while
## keeping mesh and collision rebuilds small enough for touch-driven digging.

const GRID_CELLS := 40
const TERRAIN_SIZE := 36.0
const DIG_RADIUS := 2.35
const MIN_HEIGHT := -2.4

var heights: Array[PackedFloat32Array] = []
var terrain_mesh: MeshInstance3D
var collision_shape: CollisionShape3D
var removed_soil := 0.0
var terrain_noise := FastNoiseLite.new()

func _ready() -> void:
	terrain_noise.seed = 7319
	terrain_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	terrain_noise.frequency = 0.055
	terrain_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	terrain_noise.fractal_octaves = 3
	terrain_noise.fractal_lacunarity = 2.0
	terrain_noise.fractal_gain = 0.5
	_initialize_heightfield()
	_rebuild_surface()

func _initialize_heightfield() -> void:
	heights.clear()
	var spacing := TERRAIN_SIZE / GRID_CELLS
	for z in range(GRID_CELLS + 1):
		var row := PackedFloat32Array()
		for x in range(GRID_CELLS + 1):
			var px := -TERRAIN_SIZE * 0.5 + float(x) * spacing
			var pz := -TERRAIN_SIZE * 0.5 + float(z) * spacing
			var broad_shape := terrain_noise.get_noise_2d(px, pz) * 0.48
			var small_ridge := sin(float(x) * 0.19) * cos(float(z) * 0.16) * 0.07
			row.append(broad_shape + small_ridge)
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

func _add_surface_vertex(surface: SurfaceTool, vertex: Vector3) -> void:
	var elevation := clampf((vertex.y + 0.42) / 1.05, 0.0, 1.0)
	var base_color := Color("#765235").lerp(Color("#b18a58"), elevation)
	var variation := terrain_noise.get_noise_2d(vertex.x * 2.1 + 91.0, vertex.z * 2.1 - 47.0) * 0.055
	var tint := Color(1.0 + variation, 1.0 + variation * 0.72, 1.0 + variation * 0.38, 1.0)
	surface.set_color(base_color * tint)
	surface.set_uv(Vector2(vertex.x / 5.0, vertex.z / 5.0))
	surface.add_vertex(vertex)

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
			_add_surface_vertex(surface, p00)
			_add_surface_vertex(surface, p01)
			_add_surface_vertex(surface, p10)
			_add_surface_vertex(surface, p10)
			_add_surface_vertex(surface, p01)
			_add_surface_vertex(surface, p11)
	surface.generate_normals()
	var generated_mesh := surface.commit()
	if terrain_mesh == null:
		terrain_mesh = MeshInstance3D.new()
		terrain_mesh.name = "DeformableSoil"
		var soil_material := StandardMaterial3D.new()
		soil_material.vertex_color_use_as_albedo = true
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
