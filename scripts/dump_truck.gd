extends Node3D
class_name MaterialTruck

var load_units := 0
var capacity := 20
var cargo_visual: MeshInstance3D
var cargo_tween: Tween
var wheel_nodes: Array[MeshInstance3D] = []
var wheel_rest_heights: Array[float] = []
var suspension_time := 0.0
var suspension_strength := 0.0
var front_wheels: Array[MeshInstance3D] = []
var dump_bed_pivot: Node3D
var dump_tween: Tween
var dump_dust: CPUParticles3D
var cargo_clumps: Array[MeshInstance3D] = []
var cargo_rest_rotations: Array[Vector3] = []
var cargo_rest_positions: Array[Vector3] = []
var cargo_motion_time := 0.0
var cargo_motion_strength := 0.0
var cargo_steering := 0.0

func _ready() -> void:
    _build_dump_bed()
    cargo_visual = MeshInstance3D.new()
    var cargo_mesh := BoxMesh.new()
    cargo_mesh.size = Vector3(1.95, 0.25, 2.0)
    cargo_visual.mesh = cargo_mesh
    cargo_visual.position = Vector3(0, 0.68, 0.12)
    dump_bed_pivot.add_child(cargo_visual)
    var cargo_mat := StandardMaterial3D.new()
    cargo_mat.albedo_color = Color(0.42, 0.29, 0.17)
    cargo_mat.roughness = 1.0
    cargo_visual.material_override = cargo_mat
    cargo_visual.visible = false
    cargo_visual.scale = Vector3(1.0, 0.01, 1.0)
    _build_cargo_clumps()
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
            wheel_nodes.append(wheel)
            wheel_rest_heights.append(wheel.position.y)
            if z < 0.0:
                front_wheels.append(wheel)
    _build_truck_details()


func _build_truck_details() -> void:
    # Cabine com para-brisa, vidros laterais, pilares e acabamento interno.
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.12, 0.31, 0.39, 0.72)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.roughness = 0.28
    glass.metallic = 0.08
    var frame := Color(0.09, 0.12, 0.14)
    _detail_part(Vector3(0, 1.48, -0.63), Vector3(1.72, 0.62, 0.035), Color(0.12, 0.29, 0.36), glass)
    for side in [-1.0, 1.0]:
        _detail_part(Vector3(side * 1.19, 1.48, 0.48), Vector3(0.035, 0.58, 0.94), Color(0.12, 0.29, 0.36), glass)
        _detail_part(Vector3(side * 1.19, 1.48, -0.02), Vector3(0.09, 0.78, 0.09), frame)
        _detail_part(Vector3(side * 1.19, 1.48, 0.96), Vector3(0.09, 0.78, 0.09), frame)
        _detail_part(Vector3(side * 1.29, 1.12, -0.48), Vector3(0.28, 0.10, 0.42), Color(0.13, 0.15, 0.16))
        _detail_cylinder(Vector3(side * 1.40, 1.82, -0.42), 0.045, 0.42, Color(0.22, 0.24, 0.25), Vector3(0, 0, 90))
        _detail_part(Vector3(side * 1.48, 2.04, -0.42), Vector3(0.10, 0.24, 0.34), frame)
        # Degraus antiderrapantes e tanque de combustível.
        _detail_part(Vector3(side * 1.31, 0.50, -0.20), Vector3(0.34, 0.10, 0.52), Color(0.28, 0.30, 0.31))
        _detail_cylinder(Vector3(side * 1.31, 0.78, -0.05), 0.20, 0.62, Color(0.19, 0.22, 0.24), Vector3(0, 0, 90))

    # Frente do caminhão: grade, faróis, setas e para-choque reforçado.
    _detail_part(Vector3(0, 1.02, -0.70), Vector3(1.05, 0.34, 0.07), frame)
    for i in range(7):
        _detail_part(Vector3(-0.42 + float(i) * 0.14, 1.02, -0.75), Vector3(0.035, 0.25, 0.025), Color(0.48, 0.52, 0.54))
    for side in [-1.0, 1.0]:
        _detail_part(Vector3(side * 0.91, 1.05, -0.72), Vector3(0.25, 0.20, 0.10), Color(1.0, 0.78, 0.35))
        _detail_part(Vector3(side * 0.91, 0.82, -0.72), Vector3(0.12, 0.09, 0.08), Color(0.9, 0.12, 0.045))
    _detail_part(Vector3(0, 0.66, -0.83), Vector3(2.62, 0.20, 0.22), Color(0.20, 0.23, 0.25))
    _detail_part(Vector3(0, 0.55, -0.94), Vector3(0.72, 0.06, 0.08), Color(0.58, 0.60, 0.61))

    # Rodas com cubos centrais, porcas e blocos de banda de rodagem.
    for side in [-1.0, 1.0]:
        for axle_z in [-1.35, 1.35]:
            _detail_cylinder(Vector3(side * 1.49, 0.48, axle_z), 0.24, 0.08, Color(0.48, 0.52, 0.54), Vector3(0, 0, 90))
            for lug in range(8):
                var angle := TAU * float(lug) / 8.0
                var nut := MeshInstance3D.new()
                var nut_mesh := CylinderMesh.new()
                nut_mesh.top_radius = 0.035
                nut_mesh.bottom_radius = 0.035
                nut_mesh.height = 0.035
                nut.mesh = nut_mesh
                nut.position = Vector3(side * 1.55, 0.48 + cos(angle) * 0.16, axle_z + sin(angle) * 0.16)
                nut.rotation_degrees.z = 90
                var nut_mat := StandardMaterial3D.new()
                nut_mat.albedo_color = Color(0.72, 0.74, 0.75)
                nut_mat.metallic = 0.72
                nut.material_override = nut_mat
                add_child(nut)
            for tread in range(12):
                var angle := TAU * float(tread) / 12.0
                var pad := MeshInstance3D.new()
                var pad_mesh := BoxMesh.new()
                pad_mesh.size = Vector3(0.34, 0.10, 0.13)
                pad.mesh = pad_mesh
                pad.position = Vector3(side * 1.31, 0.48 + cos(angle) * 0.47, axle_z + sin(angle) * 0.47)
                pad.rotation.x = angle
                var pad_mat := StandardMaterial3D.new()
                pad_mat.albedo_color = Color(0.045, 0.05, 0.052)
                pad.material_override = pad_mat
                add_child(pad)

    # Nervuras e travessas internas da caçamba basculante.
    for side in [-1.0, 1.0]:
        for rib in range(5):
            _bed_part(Vector3(side * 1.00, 0.29, -0.88 + float(rib) * 0.46), Vector3(0.055, 0.16, 0.055), Color(0.12, 0.22, 0.29))
        _bed_part(Vector3(side * 1.10, 0.58, 0.0), Vector3(0.045, 0.08, 2.30), Color(0.42, 0.46, 0.48))
    for rib in range(6):
        _bed_part(Vector3(0, 0.30, -0.98 + float(rib) * 0.39), Vector3(1.92, 0.045, 0.045), Color(0.15, 0.18, 0.20))
    # Dobradiças traseiras e placas refletivas.
    for side in [-1.0, 1.0]:
        _detail_cylinder(Vector3(side * 0.92, 0.82, 2.22), 0.13, 0.18, Color(0.46, 0.49, 0.50), Vector3(0, 0, 90))
        _detail_part(Vector3(side * 1.18, 0.92, 2.30), Vector3(0.08, 0.16, 0.26), Color(0.92, 0.18, 0.045))

func _detail_part(pos: Vector3, size: Vector3, tint: Color, material_override: Material = null) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = pos
    if material_override != null:
        node.material_override = material_override
    else:
        var mat := StandardMaterial3D.new()
        mat.albedo_color = tint
        mat.roughness = 0.78
        node.material_override = mat
    add_child(node)
    return node

func _detail_cylinder(pos: Vector3, radius: float, height: float, tint: Color, rotation_degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    node.mesh = mesh
    node.position = pos
    node.rotation_degrees = rotation_degrees
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.metallic = 0.24
    mat.roughness = 0.72
    node.material_override = mat
    add_child(node)
    return node

func animate_drive(throttle_input: float, steering_input: float, delta: float) -> void:
    var rolling_speed := -throttle_input * 5.5 * delta
    for wheel in wheel_nodes:
        wheel.rotate_object_local(Vector3.RIGHT, rolling_speed)
    for wheel in front_wheels:
        wheel.rotation.y = lerpf(wheel.rotation.y, steering_input * 0.32, clampf(delta * 7.0, 0.0, 1.0))
    suspension_strength = move_toward(suspension_strength, absf(throttle_input), delta * 2.4)
    cargo_motion_strength = move_toward(cargo_motion_strength, absf(throttle_input) * 0.75, delta * 1.8)
    cargo_steering = move_toward(cargo_steering, steering_input, delta * 3.0)
    cargo_motion_time += delta * (1.5 + absf(throttle_input) * 3.5)
    if dump_tween == null or not dump_tween.is_running():
        for i in range(cargo_clumps.size()):
            var clump := cargo_clumps[i]
            if not clump.visible:
                continue
            var phase := cargo_motion_time * 1.7 + float(i) * 0.83
            var rest_rotation: Vector3 = cargo_rest_rotations[i]
            var rest_position: Vector3 = cargo_rest_positions[i]
            var target_rotation := rest_rotation + Vector3(
                sin(phase) * cargo_motion_strength * 0.025,
                0.0,
                -cargo_steering * cargo_motion_strength * 0.035 + cos(phase * 0.7) * cargo_motion_strength * 0.018
            )
            clump.rotation = clump.rotation.lerp(target_rotation, clampf(delta * 5.0, 0.0, 1.0))
            var target_position := rest_position + Vector3(
                cargo_steering * cargo_motion_strength * 0.018,
                sin(phase) * cargo_motion_strength * 0.012,
                0.0
            )
            clump.position = clump.position.lerp(target_position, clampf(delta * 4.0, 0.0, 1.0))
    suspension_time += delta * (2.0 + absf(throttle_input) * 8.0)
    for i in range(wheel_nodes.size()):
        var wheel_phase := suspension_time + float(i) * PI * 0.5
        wheel_nodes[i].position.y = wheel_rest_heights[i] + sin(wheel_phase) * suspension_strength * 0.045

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

func unload_cargo() -> int:
    var unloaded := load_units
    if unloaded <= 0:
        return 0
    load_units = 0
    if cargo_tween != null and cargo_tween.is_running():
        cargo_tween.kill()
    if dump_tween != null and dump_tween.is_running():
        dump_tween.kill()
    dump_tween = create_tween()
    dump_tween.set_trans(Tween.TRANS_CUBIC)
    dump_tween.set_ease(Tween.EASE_IN_OUT)
    dump_tween.tween_property(dump_bed_pivot, "rotation:x", deg_to_rad(34.0), 0.65)
    dump_tween.parallel().tween_property(cargo_visual, "scale", Vector3(1.0, 0.01, 1.0), 0.85).set_delay(0.25)
    dump_tween.tween_property(dump_bed_pivot, "rotation:x", 0.0, 0.7)
    for clump in cargo_clumps:
        dump_tween.parallel().tween_property(clump, "scale", Vector3.ZERO, 0.65).set_delay(0.2)
    dump_tween.tween_callback(func():
        cargo_visual.visible = false
        for clump in cargo_clumps:
            clump.visible = false
    )
    if dump_dust != null:
        dump_dust.restart()
        dump_dust.emitting = true
    return unloaded

func receive_material(amount: int) -> int:
    var accepted := mini(amount, capacity - load_units)
    load_units += accepted
    cargo_visual.visible = load_units > 0
    var fill_ratio := float(load_units) / float(capacity)
    var target_scale := Vector3(1.0, 0.01 + fill_ratio * 3.0, 1.0)
    var target_position := Vector3(0, 0.68 + fill_ratio * 0.2, 0.12)
    if cargo_tween != null and cargo_tween.is_running():
        cargo_tween.kill()
    cargo_tween = create_tween()
    cargo_tween.set_parallel(true)
    cargo_tween.set_trans(Tween.TRANS_BACK)
    cargo_tween.set_ease(Tween.EASE_OUT)
    cargo_tween.tween_property(cargo_visual, "scale", target_scale, 0.32)
    cargo_tween.tween_property(cargo_visual, "position", target_position, 0.32)
    var visible_clumps := int(ceil(fill_ratio * float(cargo_clumps.size())))
    var cargo_top := target_position.y + 0.125 * target_scale.y
    for i in range(cargo_clumps.size()):
        var clump := cargo_clumps[i]
        var should_show := i < visible_clumps
        clump.visible = should_show
        if should_show:
            var target_clump_scale: Vector3 = clump.get_meta("full_scale")
            var target_clump_position: Vector3 = clump.get_meta("bed_position")
            target_clump_position.y = cargo_top + 0.045 + float(i % 3) * 0.025
            clump.position = target_clump_position
            cargo_rest_positions[i] = target_clump_position
            clump.scale = Vector3.ZERO
            cargo_tween.tween_property(clump, "scale", target_clump_scale, 0.28)
    return accepted


func _build_cargo_clumps() -> void:
    var clump_material := StandardMaterial3D.new()
    clump_material.albedo_color = Color(0.38, 0.25, 0.14)
    clump_material.roughness = 1.0
    var positions: Array[Vector2] = [
        Vector2(-0.68, -0.72), Vector2(-0.2, -0.78), Vector2(0.35, -0.68),
        Vector2(0.7, -0.35), Vector2(-0.72, -0.2), Vector2(-0.28, -0.22),
        Vector2(0.22, -0.18), Vector2(0.62, 0.12), Vector2(-0.62, 0.3),
        Vector2(-0.18, 0.28), Vector2(0.28, 0.42), Vector2(0.68, 0.62),
        Vector2(-0.48, 0.72), Vector2(0.0, 0.72), Vector2(0.42, -0.45),
        Vector2(-0.02, -0.48), Vector2(0.48, 0.02), Vector2(-0.42, 0.02)
    ]
    for i in range(positions.size()):
        var clump := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.18
        sphere.height = 0.27
        clump.mesh = sphere
        clump.material_override = clump_material
        var sx := 0.65 + float((i * 7) % 5) * 0.1
        var sy := 0.45 + float((i * 3) % 4) * 0.09
        var sz := 0.7 + float((i * 11) % 4) * 0.1
        var full_scale := Vector3(sx, sy, sz)
        clump.set_meta("full_scale", full_scale)
        clump.set_meta("bed_position", Vector3(positions[i].x, 0.9, positions[i].y))
        clump.position = Vector3(positions[i].x, 0.9, positions[i].y)
        var rest_rotation := Vector3(float(i % 3) * 0.08, float(i % 5) * 0.19, float(i % 4) * 0.07)
        clump.rotation = rest_rotation
        cargo_rest_rotations.append(rest_rotation)
        cargo_rest_positions.append(clump.position)
        clump.scale = Vector3.ZERO
        clump.visible = false
        dump_bed_pivot.add_child(clump)
        cargo_clumps.append(clump)

func _build_dump_bed() -> void:
    dump_bed_pivot = Node3D.new()
    dump_bed_pivot.position = Vector3(0, 1.0, 1.05)
    add_child(dump_bed_pivot)
    _bed_part(Vector3(0, 0.22, 0), Vector3(2.18, 0.12, 2.45), Color(0.24, 0.27, 0.29))
    for side in [-1.0, 1.0]:
        _bed_part(Vector3(side * 1.06, 0.55, 0), Vector3(0.09, 0.58, 2.45), Color(0.18, 0.34, 0.47))
    _bed_part(Vector3(0, 0.55, 1.19), Vector3(2.18, 0.58, 0.09), Color(0.18, 0.34, 0.47))
    _bed_part(Vector3(0, 0.55, -1.19), Vector3(2.18, 0.58, 0.09), Color(0.18, 0.34, 0.47))
    dump_dust = CPUParticles3D.new()
    dump_dust.amount = 24
    dump_dust.lifetime = 1.0
    dump_dust.one_shot = true
    dump_dust.explosiveness = 0.9
    dump_dust.direction = Vector3(0, 1, 0)
    dump_dust.spread = 38.0
    dump_dust.gravity = Vector3(0, -2.2, 0)
    dump_dust.initial_velocity_min = 1.0
    dump_dust.initial_velocity_max = 2.4
    dump_dust.scale_amount_min = 0.08
    dump_dust.scale_amount_max = 0.2
    dump_dust.color = Color(0.48, 0.35, 0.22, 0.65)
    dump_dust.mesh = SphereMesh.new()
    dump_dust.position = Vector3(0, 0.1, 1.35)
    dump_bed_pivot.add_child(dump_dust)

func _bed_part(pos: Vector3, size: Vector3, tint: Color) -> void:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.roughness = 0.82
    node.material_override = mat
    dump_bed_pivot.add_child(node)
