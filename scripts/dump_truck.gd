extends Node3D
class_name MaterialTruck

var load_units := 0
var capacity := 12
var cargo_visual: MeshInstance3D

func _ready() -> void:
    cargo_visual = MeshInstance3D.new()
    var cargo_mesh := BoxMesh.new()
    cargo_mesh.size = Vector3(1.95, 0.25, 2.0)
    cargo_visual.mesh = cargo_mesh
    cargo_visual.position = Vector3(0, 1.95, 0.65)
    var cargo_mat := StandardMaterial3D.new()
    cargo_mat.albedo_color = Color(0.42, 0.29, 0.17)
    cargo_mat.roughness = 1.0
    cargo_visual.material_override = cargo_mat
    add_child(cargo_visual)
    cargo_visual.visible = false
    _part(Vector3(0,0.75,0), Vector3(2.5,0.8,4.2), Color(0.16,0.32,0.48))
    _part(Vector3(0,1.45,0.65), Vector3(2.35,0.9,2.5), Color(0.18,0.38,0.56))
    _part(Vector3(0,1.25,-1.25), Vector3(2.45,0.5,1.3), Color(0.55,0.34,0.16))
    for side in [-1.0,1.0]:
        for z in [-1.35,1.35]:
            var wheel := MeshInstance3D.new()
            var mesh := CylinderMesh.new()
            mesh.top_radius = 0.48
            mesh.bottom_radius = 0.48
            mesh.height = 0.32
            wheel.mesh = mesh
            wheel.position = Vector3(side*1.3,0.48,z)
            wheel.rotation_degrees.z = 90
            var mat := StandardMaterial3D.new()
            mat.albedo_color = Color(0.08,0.08,0.08)
            wheel.material_override = mat
            add_child(wheel)

func _part(pos: Vector3, size: Vector3, tint: Color) -> void:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.roughness = 0.8
    node.material_override = mat
    add_child(node)

func receive_material(amount: int) -> int:
    var accepted := mini(amount, capacity - load_units)
    load_units += accepted
    cargo_visual.visible = load_units > 0
    cargo_visual.scale.y = 1.0 + float(load_units) / float(capacity) * 2.0
    cargo_visual.position.y = 1.95 + float(load_units) / float(capacity) * 0.2
    return accepted
