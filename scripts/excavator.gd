extends Node3D
class_name ExcavatorRig

var boom_pivot: Node3D
var arm_pivot: Node3D
var bucket_pivot: Node3D
var boom_input := 0.0
var bucket_input := 0.0
var boom_velocity := 0.0
var bucket_velocity := 0.0
var material_units := 0
var max_material := 5
var bucket_angle := 0.0
var bucket_load_visual: MeshInstance3D
var load_tween: Tween
var track_rollers: Array[MeshInstance3D] = []
var track_roller_rest_heights: Array[float] = []
var suspension_time := 0.0
var suspension_strength := 0.0
var cab_pivot: Node3D
var cab_turn_input := 0.0
var boom_piston_bodies: Array[MeshInstance3D] = []
var boom_piston_rods: Array[MeshInstance3D] = []
var bucket_piston_bodies: Array[MeshInstance3D] = []
var bucket_piston_rods: Array[MeshInstance3D] = []
var boom_hose_segments: Array[MeshInstance3D] = []
var bucket_hose_segments: Array[MeshInstance3D] = []

func _ready() -> void:
    _build_body()
    _build_arm()

func _box(parent: Node3D, pos: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    part.mesh = mesh
    part.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.metallic = 0.12
    mat.roughness = 0.78
    part.material_override = mat
    parent.add_child(part)
    return part

func _build_body() -> void:
    _box(self, Vector3(0, 0.65, 0), Vector3(2.8, 0.8, 3.5), Color(0.13,0.14,0.15))
    # Conjunto traseiro do motor e acabamento externo.
    _box(self, Vector3(0, 1.18, -0.72), Vector3(2.35, 0.42, 1.35), Color(0.88,0.55,0.1))
    _box(self, Vector3(0, 1.4, -0.72), Vector3(1.35, 0.08, 0.95), Color(0.22,0.23,0.23))
    for slat_index in range(7):
        _box(self, Vector3(-0.54 + slat_index * 0.18, 1.42, -0.72), Vector3(0.035,0.035,0.82), Color(0.08,0.09,0.1))
    var exhaust := _make_cylinder(self, 0.09, 0.62, Color(0.18,0.19,0.2))
    exhaust.position = Vector3(-0.78, 1.58, -0.78)
    var exhaust_cap := _make_cylinder(self, 0.12, 0.08, Color(0.08,0.09,0.1))
    exhaust_cap.position = Vector3(-0.78, 1.91, -0.78)
    # Faróis dianteiros e lanternas traseiras com material emissivo.
    _make_lamp(self, Vector3(-0.92, 0.92, 1.72), Color(1.0,0.86,0.55))
    _make_lamp(self, Vector3(0.92, 0.92, 1.72), Color(1.0,0.86,0.55))
    _make_lamp(self, Vector3(-1.12, 0.91, -1.72), Color(0.9,0.12,0.06))
    _make_lamp(self, Vector3(1.12, 0.91, -1.72), Color(0.9,0.12,0.06))
    # Tampas laterais de manutenção.
    for side in [-1.0, 1.0]:
        _box(self, Vector3(side * 1.405, 0.92, -0.72), Vector3(0.045,0.48,0.92), Color(0.78,0.48,0.09))
    for side in [-1.0, 1.0]:
        for z_pos in [-1.15, 0.0, 1.15]:
            var roller := MeshInstance3D.new()
            var roller_mesh := CylinderMesh.new()
            roller_mesh.top_radius = 0.32
            roller_mesh.bottom_radius = 0.32
            roller_mesh.height = 0.42
            roller.mesh = roller_mesh
            roller.position = Vector3(side * 1.43, 0.58, z_pos)
            roller.rotation_degrees.z = 90
            var roller_mat := StandardMaterial3D.new()
            roller_mat.albedo_color = Color(0.3, 0.31, 0.32)
            roller_mat.metallic = 0.28
            roller.material_override = roller_mat
            add_child(roller)
            track_rollers.append(roller)
            track_roller_rest_heights.append(roller.position.y)
    _build_track_links()
    _build_track_guards()
    _build_upper_deck()
    cab_pivot = Node3D.new()
    cab_pivot.position = Vector3(0, 0.85, 0)
    add_child(cab_pivot)
    _box(cab_pivot, Vector3(0, 0.4, 0.1), Vector3(2.1, 0.8, 2.0), Color(0.9,0.58,0.12))
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.25,0.55,0.68,0.42)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.roughness = 0.12
    glass.metallic = 0.18
    # Estrutura da cabine com pilares, deixando o interior visível.
    for x_side in [-1.0, 1.0]:
        for z_side in [-1.0, 1.0]:
            _box(cab_pivot, Vector3(0.35 + x_side * 0.51, 1.0, -0.25 + z_side * 0.51), Vector3(0.09, 1.0, 0.09), Color(0.88,0.56,0.12))
    _box(cab_pivot, Vector3(0.35, 1.52, -0.25), Vector3(1.22, 0.12, 1.22), Color(0.86,0.53,0.1))
    # Faróis de trabalho no teto: dois focos dianteiros e um auxiliar traseiro.
    for x_side in [-1.0, 1.0]:
        _add_work_light(cab_pivot, Vector3(0.35 + x_side * 0.43, 1.61, 0.38), Color(1.0,0.88,0.64), 2.2, 17.0, Vector3(-22.0, 180.0, 0.0))
    _add_work_light(cab_pivot, Vector3(0.35, 1.61, -0.82), Color(1.0,0.88,0.64), 1.6, 12.0, Vector3(-12.0, 0.0, 0.0))
    # Giroflex âmbar de segurança no teto.
    _make_lamp(cab_pivot, Vector3(-0.12, 1.66, -0.18), Color(1.0,0.48,0.06))
    _make_lamp(cab_pivot, Vector3(0.82, 1.66, -0.18), Color(1.0,0.48,0.06))
    var front_glass := _box(cab_pivot, Vector3(0.35, 1.04, -0.78), Vector3(0.91,0.78,0.025), Color(0.25,0.55,0.68))
    front_glass.material_override = glass
    var rear_glass := _box(cab_pivot, Vector3(0.35, 1.04, 0.28), Vector3(0.91,0.78,0.025), Color(0.25,0.55,0.68))
    rear_glass.material_override = glass
    for x_side in [-1.0, 1.0]:
        var side_window := _box(cab_pivot, Vector3(0.35 + x_side * 0.56, 1.04, -0.25), Vector3(0.025,0.76,0.88), Color(0.25,0.55,0.68))
        side_window.material_override = glass
    # Assento, encosto, painel e volante do operador.
    _box(cab_pivot, Vector3(0.35, 0.76, 0.02), Vector3(0.48,0.14,0.46), Color(0.12,0.13,0.14))
    _box(cab_pivot, Vector3(0.35, 1.02, 0.22), Vector3(0.48,0.48,0.14), Color(0.14,0.15,0.16))
    _box(cab_pivot, Vector3(0.35, 1.02, -0.57), Vector3(0.82,0.18,0.22), Color(0.16,0.17,0.18))
    var steering_column := _make_cylinder(cab_pivot, 0.035, 0.34, Color(0.18,0.19,0.2))
    steering_column.position = Vector3(0.35, 0.91, -0.42)
    steering_column.rotation.x = PI * 0.5
    var steering_wheel := MeshInstance3D.new()
    var wheel_mesh := TorusMesh.new()
    wheel_mesh.inner_radius = 0.12
    wheel_mesh.outer_radius = 0.16
    steering_wheel.mesh = wheel_mesh
    steering_wheel.position = Vector3(0.35, 1.02, -0.55)
    steering_wheel.rotation.x = PI * 0.5
    var wheel_material := StandardMaterial3D.new()
    wheel_material.albedo_color = Color(0.08,0.09,0.1)
    wheel_material.metallic = 0.35
    steering_wheel.material_override = wheel_material
    cab_pivot.add_child(steering_wheel)
    _box(cab_pivot, Vector3(0.35, 0.91, -0.69), Vector3(0.52,0.08,0.12), Color(0.12,0.13,0.14))
    for x_side in [-1.0, 1.0]:
        _box(cab_pivot, Vector3(0.35 + x_side * 0.64, 0.72, -0.22), Vector3(0.12,0.12,0.38), Color(0.18,0.19,0.2))
        var mirror_arm := _make_cylinder(cab_pivot, 0.018, 0.34, Color(0.22,0.23,0.24))
        mirror_arm.position = Vector3(0.35 + x_side * 0.68, 1.2, -0.48)
        mirror_arm.rotation.z = PI * 0.5
        _box(cab_pivot, Vector3(0.35 + x_side * 0.82, 1.2, -0.48), Vector3(0.08,0.2,0.28), Color(0.12,0.13,0.14))
    _build_access_details()
    _build_surface_finish()
    # Luzes de segurança traseiras adicionais, voltadas para a área de trabalho.
    _add_work_light(self, Vector3(-0.72, 1.48, -1.62), Color(1.0,0.88,0.64), 1.8, 15.0, Vector3(-18.0, 0.0, 0.0))
    _add_work_light(self, Vector3(0.72, 1.48, -1.62), Color(1.0,0.88,0.64), 1.8, 15.0, Vector3(-18.0, 0.0, 0.0))

func _build_surface_finish() -> void:
    # Acabamento de pintura industrial: verniz mais acetinado nas chapas amarelas.
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.86, 0.49, 0.075)
    paint.metallic = 0.34
    paint.roughness = 0.46
    var dark_grime := StandardMaterial3D.new()
    dark_grime.albedo_color = Color(0.19, 0.15, 0.1, 0.62)
    dark_grime.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    dark_grime.roughness = 0.96
    var worn_metal := StandardMaterial3D.new()
    worn_metal.albedo_color = Color(0.48, 0.49, 0.48)
    worn_metal.metallic = 0.72
    worn_metal.roughness = 0.58
    # Faixas inferiores de poeira e lama sobre as laterais do chassi.
    for side in [-1.0, 1.0]:
        var mud_band := _box(self, Vector3(side * 1.414, 0.76, -0.02), Vector3(0.018,0.16,2.65), Color(0.2,0.16,0.11))
        mud_band.material_override = dark_grime
        # Pequenas marcas de abrasão nas bordas das proteções.
        for mark_index in range(4):
            var z_pos := -1.02 + float(mark_index) * 0.66
            var scrape := _box(self, Vector3(side * 1.724, 0.55, z_pos), Vector3(0.012,0.018,0.18), Color(0.48,0.49,0.48))
            scrape.material_override = worn_metal
        # Parafusos de acabamento nos painéis laterais do motor.
        for z_pos in [-1.02, -0.42]:
            var fastener := _make_cylinder(self, 0.028, 0.025, Color(0.7,0.71,0.7))
            fastener.position = Vector3(side * 1.435, 1.0, z_pos)
            fastener.rotation.z = PI * 0.5
    # Pinos e pontos de fixação visíveis na tampa superior do motor.
    for x_pos in [-0.56, 0.56]:
        for z_pos in [-1.08, -0.36]:
            var hatch_bolt := _make_cylinder(self, 0.032, 0.025, Color(0.68,0.7,0.71))
            hatch_bolt.position = Vector3(x_pos, 1.45, z_pos)
func _build_access_details() -> void:
    # Degraus metálicos com superfície antiderrapante junto ao lado de acesso.
    var step_material := Color(0.16,0.18,0.2)
    var tread_material := Color(0.58,0.6,0.61)
    for step_index in range(3):
        var step_y := 0.34 + float(step_index) * 0.22
        var step_z := 0.55 - float(step_index) * 0.28
        _box(self, Vector3(-1.18, step_y, step_z), Vector3(0.52,0.09,0.32), step_material)
        for rib in range(5):
            _box(self, Vector3(-1.18, step_y + 0.052, step_z - 0.12 + float(rib) * 0.06), Vector3(0.44,0.018,0.018), tread_material)
    # Corrimão tubular de acesso, com montantes e travessa superior.
    for z_pos in [-0.05, 0.62]:
        var post := _make_cylinder(self, 0.035, 0.82, Color(0.72,0.74,0.75))
        post.position = Vector3(-1.32, 0.92, z_pos)
    var rail := _make_cylinder(self, 0.04, 0.72, Color(0.78,0.8,0.81))
    rail.position = Vector3(-1.32, 1.34, 0.285)
    rail.rotation.x = PI * 0.5




func _build_upper_deck() -> void:
    # Plataforma giratória em camadas, com aro de rolamento e parafusos periféricos.
    var lower_ring := _make_cylinder(self, 0.98, 0.12, Color(0.12,0.14,0.16))
    lower_ring.position = Vector3(0, 1.08, 0)
    var bearing_band := _make_cylinder(self, 0.91, 0.07, Color(0.48,0.5,0.52))
    bearing_band.position = Vector3(0, 1.17, 0)
    var upper_plate := _make_cylinder(self, 0.84, 0.09, Color(0.78,0.49,0.1))
    upper_plate.position = Vector3(0, 1.23, 0)
    for bolt_index in range(12):
        var angle := TAU * float(bolt_index) / 12.0
        var bolt := _make_cylinder(self, 0.035, 0.035, Color(0.72,0.74,0.75))
        bolt.position = Vector3(cos(angle) * 0.93, 1.16, sin(angle) * 0.93)
    # Grades adicionais e painéis de ventilação no compartimento traseiro.
    for side in [-1.0, 1.0]:
        _box(self, Vector3(side * 1.19, 1.2, -0.78), Vector3(0.035,0.28,0.82), Color(0.18,0.2,0.21))
        for vent_index in range(5):
            _box(self, Vector3(side * 1.215, 1.2, -1.08 + float(vent_index) * 0.15), Vector3(0.025,0.035,0.09), Color(0.68,0.7,0.71))
        # Alças de manutenção junto às tampas laterais.
        for z_pos in [-1.1, -0.38]:
            var handle := _make_cylinder(self, 0.022, 0.22, Color(0.72,0.74,0.75))
            handle.position = Vector3(side * 1.44, 1.08, z_pos)
            handle.rotation.z = PI * 0.5
    # Chapas de acabamento ao redor da plataforma superior.
    for side in [-1.0, 1.0]:
        var deck_guard := _box(self, Vector3(side * 1.12, 1.32, -0.05), Vector3(0.08,0.12,1.45), Color(0.82,0.51,0.1))
        deck_guard.material_override.metallic = 0.32

func _build_track_links() -> void:
    # Esteiras em formato de cápsula: elos individuais leves, com sapatas em relevo.
    var link_count := 24
    var straight_length := 2.3
    var radius := 0.39
    var center_y := 0.58
    var half_straight := straight_length * 0.5
    var straight_run := straight_length
    var arc_length := PI * radius
    var loop_length := straight_run * 2.0 + arc_length * 2.0
    var link_material := StandardMaterial3D.new()
    link_material.albedo_color = Color(0.12, 0.14, 0.16)
    link_material.metallic = 0.72
    link_material.roughness = 0.48
    var pad_material := StandardMaterial3D.new()
    pad_material.albedo_color = Color(0.28, 0.3, 0.31)
    pad_material.metallic = 0.78
    pad_material.roughness = 0.38
    for side in [-1.0, 1.0]:
        for link_index in range(link_count):
            var distance := float(link_index) * loop_length / float(link_count)
            var next_distance := fposmod(distance + 0.015, loop_length)
            var point := _track_loop_point(distance, half_straight, radius, center_y, straight_run, arc_length)
            var next_point := _track_loop_point(next_distance, half_straight, radius, center_y, straight_run, arc_length)
            var tangent := next_point - point
            var link := MeshInstance3D.new()
            var link_mesh := BoxMesh.new()
            link_mesh.size = Vector3(0.13, 0.13, 0.25)
            link.mesh = link_mesh
            link.position = Vector3(side * 1.49, point.x, point.y)
            link.rotation.x = atan2(-tangent.x, tangent.y)
            link.material_override = link_material
            add_child(link)
            var pad := MeshInstance3D.new()
            var pad_mesh := BoxMesh.new()
            pad_mesh.size = Vector3(0.14, 0.055, 0.13)
            pad.mesh = pad_mesh
            pad.position = Vector3(0, 0.085, 0)
            pad.material_override = pad_material
            link.add_child(pad)
        # Cubos centrais e anéis externos nas rodas de tração e tensoras.
        for z_pos in [-half_straight, half_straight]:
            var hub := _make_cylinder(self, 0.19, 0.48, Color(0.19, 0.21, 0.23))
            hub.position = Vector3(side * 1.49, center_y, z_pos)
            hub.rotation_degrees.z = 90
            var cap := _make_cylinder(self, 0.105, 0.5, Color(0.55, 0.57, 0.58))
            cap.position = Vector3(side * 1.49, center_y, z_pos)
            cap.rotation_degrees.z = 90


func _build_track_guards() -> void:
    # Proteções laterais segmentadas, sem cobrir os elos da esteira.
    var armor_color := Color(0.72, 0.45, 0.09)
    var dark_metal := Color(0.16, 0.18, 0.2)
    var bolt_metal := Color(0.62, 0.64, 0.65)
    for side in [-1.0, 1.0]:
        for section in range(3):
            var z_pos := -0.72 + float(section) * 0.72
            var plate := _box(self, Vector3(side * 1.67, 0.62, z_pos), Vector3(0.09, 0.22, 0.64), armor_color)
            plate.material_override.metallic = 0.42
            plate.material_override.roughness = 0.58
            # Reforço escuro na borda inferior de cada proteção.
            _box(self, Vector3(side * 1.675, 0.49, z_pos), Vector3(0.095, 0.045, 0.58), dark_metal)
            for bolt_z in [-0.23, 0.23]:
                var bolt := _make_cylinder(self, 0.035, 0.035, bolt_metal)
                bolt.position = Vector3(side * 1.725, 0.65, z_pos + bolt_z)
                bolt.rotation.z = PI * 0.5
        # Travessas e suportes aparentes do conjunto de roletes.
        for z_pos in [-1.12, -0.38, 0.38, 1.12]:
            _box(self, Vector3(side * 1.43, 0.88, z_pos), Vector3(0.12, 0.12, 0.22), dark_metal)
        # Parafusos de fixação nas extremidades das proteções.
        for z_pos in [-1.48, 0.04, 1.48]:
            var fastener := _make_cylinder(self, 0.045, 0.04, bolt_metal)
            fastener.position = Vector3(side * 1.73, 0.62, z_pos)
            fastener.rotation.z = PI * 0.5

func _track_loop_point(distance: float, half_straight: float, radius: float, center_y: float, straight_run: float, arc_length: float) -> Vector2:
    var d := fposmod(distance, straight_run * 2.0 + arc_length * 2.0)
    if d < straight_run:
        return Vector2(center_y + radius, -half_straight + d)
    d -= straight_run
    if d < arc_length:
        var angle := PI * 0.5 - d / radius
        return Vector2(center_y + radius * sin(angle), half_straight + radius * cos(angle))
    d -= arc_length
    if d < straight_run:
        return Vector2(center_y - radius, half_straight - d)
    d -= straight_run
    var angle := -PI * 0.5 - d / radius
    return Vector2(center_y + radius * sin(angle), -half_straight - radius * cos(angle))

func _make_lamp(parent: Node3D, pos: Vector3, tint: Color) -> void:
    var lamp := MeshInstance3D.new()
    var lamp_mesh := SphereMesh.new()
    lamp_mesh.radius = 0.14
    lamp_mesh.height = 0.18
    lamp.mesh = lamp_mesh
    lamp.position = pos
    var lamp_material := StandardMaterial3D.new()
    lamp_material.albedo_color = tint
    lamp_material.emission_enabled = true
    lamp_material.emission = tint
    lamp_material.emission_energy_multiplier = 1.6
    lamp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    lamp.material_override = lamp_material
    parent.add_child(lamp)

func _add_work_light(parent: Node3D, pos: Vector3, tint: Color, energy: float, range_value: float, angles: Vector3) -> void:
    var housing := _box(parent, pos + Vector3(0, -0.08, 0), Vector3(0.28,0.16,0.22), Color(0.12,0.13,0.14))
    housing.material_override.metallic = 0.48
    _make_lamp(parent, pos, tint)
    var beam := SpotLight3D.new()
    beam.position = pos
    beam.rotation_degrees = angles
    beam.light_color = tint
    beam.light_energy = energy
    beam.spot_range = range_value
    beam.spot_angle = 38.0
    beam.shadow_enabled = false
    parent.add_child(beam)

func _build_arm() -> void:
    boom_pivot = Node3D.new()
    boom_pivot.position = Vector3(0, 0.85, 0.85)
    cab_pivot.add_child(boom_pivot)
    _box(boom_pivot, Vector3(0,0.55,1.0), Vector3(0.65,0.7,2.3), Color(0.92,0.61,0.13))
    # Faróis compactos montados na lança, acompanhando sua articulação.
    for side in [-1.0, 1.0]:
        _box(boom_pivot, Vector3(side * 0.34, 0.9, 1.62), Vector3(0.16,0.13,0.2), Color(0.16,0.17,0.18))
        _make_lamp(boom_pivot, Vector3(side * 0.34, 0.91, 1.73), Color(1.0,0.9,0.68))
    _add_work_light(boom_pivot, Vector3(0, 0.92, 1.76), Color(1.0,0.9,0.68), 2.4, 20.0, Vector3(-32.0, 180.0, 0.0))
    # Reforços soldados e conjunto de pino/buchas na articulação principal.
    for side in [-1.0, 1.0]:
        var boom_gusset := _box(boom_pivot, Vector3(side * 0.34, 0.38, 1.48), Vector3(0.12, 0.42, 0.72), Color(0.72,0.45,0.09))
        boom_gusset.rotation.x = -0.18
    _add_arm_joint(boom_pivot, Vector3(0, 0.75, 2.05), 0.14, 0.92)
    arm_pivot = Node3D.new()
    arm_pivot.position = Vector3(0,0.75,2.05)
    boom_pivot.add_child(arm_pivot)
    # Chapas laterais chanfradas e reforços longitudinais da lança principal.
    for side in [-1.0, 1.0]:
        var boom_side_plate := _box(boom_pivot, Vector3(side * 0.34, 0.52, 1.04),
            Vector3(0.10, 0.48, 1.82), Color(0.78, 0.48, 0.095))
        boom_side_plate.rotation.x = -0.12
        var boom_lower_rib := _box(boom_pivot, Vector3(side * 0.37, 0.24, 1.02),
            Vector3(0.10, 0.12, 1.65), Color(0.55, 0.36, 0.10))
        boom_lower_rib.rotation.x = -0.12
        # Tampas de inspeção e parafusos próximos às articulações.
        for z_pos in [0.42, 1.62]:
            var inspection := _box(boom_pivot, Vector3(side * 0.397, 0.55, z_pos),
                Vector3(0.018, 0.22, 0.30), Color(0.9, 0.63, 0.16))
            for bolt_y in [-0.07, 0.07]:
                var bolt := _make_cylinder(boom_pivot, 0.025, 0.025, Color(0.72, 0.74, 0.75))
                bolt.position = Vector3(side * 0.412, 0.55 + bolt_y, z_pos)
                bolt.rotation.z = PI * 0.5
    for side in [-1.0, 1.0]:
        var hose_mat := Color(0.075, 0.085, 0.09)
        for segment_index in range(6):
            boom_hose_segments.append(_make_cylinder(boom_pivot, 0.026, 1.0, hose_mat))
        var piston_body := _make_cylinder(boom_pivot, 0.105, 1.0, Color(0.22, 0.24, 0.26))
        var piston_rod := _make_cylinder(boom_pivot, 0.052, 1.0, Color(0.72, 0.75, 0.77))
        piston_body.position.x = side * 0.3
        piston_rod.position.x = side * 0.3
        boom_piston_bodies.append(piston_body)
        boom_piston_rods.append(piston_rod)
    _box(arm_pivot, Vector3(0,0.05,0.9), Vector3(0.48,0.5,1.9), Color(0.83,0.52,0.1))
    # Chapas de reforço laterais e articulação do pé da caçamba.
    for side in [-1.0, 1.0]:
        var arm_gusset := _box(arm_pivot, Vector3(side * 0.255, 0.02, 1.12), Vector3(0.075, 0.3, 0.62), Color(0.68,0.43,0.09))
        arm_gusset.rotation.x = 0.12
    _add_arm_joint(arm_pivot, Vector3(0, 0.0, 1.8), 0.11, 0.78)
    bucket_pivot = Node3D.new()
    bucket_pivot.position = Vector3(0,0.0,1.8)
    arm_pivot.add_child(bucket_pivot)
    _box(bucket_pivot, Vector3(0,-0.28,0.35), Vector3(0.95,0.45,0.85), Color(0.28,0.3,0.31))
    _box(bucket_pivot, Vector3(0,-0.55,0.72), Vector3(0.95,0.16,0.35), Color(0.2,0.22,0.23))
    # Lâmina de desgaste metálica na borda de corte da caçamba.
    var cutting_edge := _box(bucket_pivot, Vector3(0,-0.59,0.86), Vector3(0.98,0.07,0.12), Color(0.48,0.49,0.48))
    cutting_edge.material_override.metallic = 0.78
    cutting_edge.material_override.roughness = 0.54
    for side in [-1.0, 1.0]:
        # Chapas laterais reforçadas, com borda superior inclinada e pivô externo.
        var cheek := _box(bucket_pivot, Vector3(side * 0.49, -0.22, 0.28),
            Vector3(0.12, 0.55, 0.72), Color(0.24,0.26,0.27))
        cheek.rotation.x = -0.10
        var cheek_rib := _box(bucket_pivot, Vector3(side * 0.555, -0.20, 0.34),
            Vector3(0.025, 0.42, 0.50), Color(0.43,0.45,0.46))
        cheek_rib.rotation.x = -0.10
        var pivot_boss := _make_cylinder(bucket_pivot, 0.17, 0.19, Color(0.18,0.20,0.21))
        pivot_boss.position = Vector3(side * 0.55, -0.02, -0.02)
        pivot_boss.rotation.z = PI * 0.5
        var pivot_cap := _make_cylinder(bucket_pivot, 0.105, 0.22, Color(0.62,0.64,0.65))
        pivot_cap.position = Vector3(side * 0.56, -0.02, -0.02)
        pivot_cap.rotation.z = PI * 0.5
    # Fundo interno segmentado e nervuras externas de desgaste da caçamba.
    for panel_index in range(3):
        var floor_rib := _box(bucket_pivot, Vector3(-0.30 + float(panel_index) * 0.30, -0.47, 0.43),
            Vector3(0.045, 0.055, 0.56), Color(0.39,0.41,0.42))
        floor_rib.rotation.x = -0.18
    for side in [-1.0, 1.0]:
        for rib_index in range(3):
            var wear_rib := _box(bucket_pivot, Vector3(side * 0.57, -0.24, 0.18 + float(rib_index) * 0.19),
                Vector3(0.035, 0.38, 0.055), Color(0.49,0.50,0.49))
            wear_rib.rotation.x = -0.10
    for tooth_index in range(5):
        var tooth := MeshInstance3D.new()
        var tooth_mesh := BoxMesh.new()
        tooth_mesh.size = Vector3(0.13, 0.12, 0.32)
        tooth.mesh = tooth_mesh
        tooth.position = Vector3(-0.38 + tooth_index * 0.19, -0.59, 0.91)
        var tooth_material := StandardMaterial3D.new()
        tooth_material.albedo_color = Color(0.58, 0.59, 0.6)
        tooth_material.metallic = 0.82
        tooth_material.roughness = 0.28
        tooth.material_override = tooth_material
        bucket_pivot.add_child(tooth)
    for side in [-1.0, 1.0]:
        for segment_index in range(4):
            bucket_hose_segments.append(_make_cylinder(arm_pivot, 0.022, 1.0, Color(0.07, 0.08, 0.085)))
        var piston_body := _make_cylinder(arm_pivot, 0.075, 1.0, Color(0.2, 0.22, 0.24))
        var piston_rod := _make_cylinder(arm_pivot, 0.038, 1.0, Color(0.78, 0.8, 0.82))
        piston_body.position.x = side * 0.32
        piston_rod.position.x = side * 0.32
        bucket_piston_bodies.append(piston_body)
        bucket_piston_rods.append(piston_rod)
    bucket_load_visual = MeshInstance3D.new()
    var load_mesh := SphereMesh.new()
    load_mesh.radius = 0.34
    load_mesh.height = 0.28
    bucket_load_visual.mesh = load_mesh
    bucket_load_visual.position = Vector3(0, -0.2, 0.38)
    var load_material := StandardMaterial3D.new()
    load_material.albedo_color = Color(0.43, 0.29, 0.16)
    load_material.roughness = 1.0
    bucket_load_visual.material_override = load_material
    bucket_load_visual.visible = false
    bucket_load_visual.scale = Vector3(1.0, 0.01, 1.0)
    bucket_pivot.add_child(bucket_load_visual)
    # Cordões discretos de solda sobre as chapas de reforço do braço.
    for side in [-1.0, 1.0]:
        for weld_index in range(4):
            var weld := _box(arm_pivot, Vector3(side * 0.258, 0.18, 0.9 + float(weld_index) * 0.13), Vector3(0.012,0.035,0.07), Color(0.9,0.67,0.28))
            weld.material_override.metallic = 0.55


func _add_arm_joint(parent: Node3D, center: Vector3, pin_radius: float, pin_width: float) -> void:
    # Buchas escuras, pino transversal metálico e tampas de retenção.
    var bushing_radius := pin_radius * 1.28
    for side in [-1.0, 1.0]:
        var bushing := _make_cylinder(parent, bushing_radius, 0.16, Color(0.16,0.18,0.2))
        bushing.position = center + Vector3(side * (pin_width * 0.34), 0, 0)
        bushing.rotation.z = PI * 0.5
        var retainer := _make_cylinder(parent, bushing_radius * 1.12, 0.045, Color(0.62,0.64,0.65))
        retainer.position = center + Vector3(side * (pin_width * 0.43), 0, 0)
        retainer.rotation.z = PI * 0.5
    var pin := _make_cylinder(parent, pin_radius, pin_width, Color(0.72,0.75,0.77))
    pin.position = center
    pin.rotation.z = PI * 0.5
    for side in [-1.0, 1.0]:
        var cap := _make_cylinder(parent, pin_radius * 0.72, 0.035, Color(0.24,0.26,0.28))
        cap.position = center + Vector3(side * (pin_width * 0.51), 0, 0)
        cap.rotation.z = PI * 0.5
        var bolt := _make_cylinder(parent, pin_radius * 0.22, 0.04, Color(0.78,0.8,0.82))
        bolt.position = center + Vector3(side * (pin_width * 0.535), 0, 0)
        bolt.rotation.z = PI * 0.5

func _make_cylinder(parent: Node3D, radius: float, height: float, tint: Color) -> MeshInstance3D:
    var piston := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = radius
    cylinder.bottom_radius = radius
    cylinder.height = height
    piston.mesh = cylinder
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.metallic = 0.72
    material.roughness = 0.32
    piston.material_override = material
    parent.add_child(piston)
    return piston

func _align_piston(piston: MeshInstance3D, start: Vector3, finish: Vector3) -> void:
    var axis := finish - start
    piston.position = (start + finish) * 0.5
    piston.scale = Vector3.ONE
    piston.scale.y = maxf(axis.length(), 0.05)
    piston.quaternion = Quaternion(Vector3.UP, axis.normalized())

func _update_hose(segments: Array[MeshInstance3D], offset: int, count: int, start: Vector3, finish: Vector3, arch_height: float) -> void:
    var control := (start + finish) * 0.5 + Vector3.UP * arch_height
    for i in range(count):
        var t0 := float(i) / float(count)
        var t1 := float(i + 1) / float(count)
        var point0 := start.lerp(control, t0).lerp(control.lerp(finish, t0), t0)
        var point1 := start.lerp(control, t1).lerp(control.lerp(finish, t1), t1)
        _align_piston(segments[offset + i], point0, point1)

func animate_drive(throttle_input: float, delta: float) -> void:
    var rotation_amount := -throttle_input * 5.0 * delta
    for i in range(track_rollers.size()):
        var roller := track_rollers[i]
        roller.rotate_object_local(Vector3.RIGHT, rotation_amount)
        var phase := suspension_time + float(i) * 0.7
        roller.position.y = track_roller_rest_heights[i] + sin(phase) * suspension_strength * 0.035
    suspension_strength = move_toward(suspension_strength, absf(throttle_input), delta * 2.0)
    suspension_time += delta * (2.0 + absf(throttle_input) * 7.0)

func _process(delta: float) -> void:
    cab_pivot.rotation.y += cab_turn_input * delta * 0.85
    boom_velocity = move_toward(boom_velocity, boom_input * 0.65, delta * 1.8)
    bucket_velocity = move_toward(bucket_velocity, bucket_input * 1.0, delta * 2.8)
    boom_pivot.rotation.x = clampf(boom_pivot.rotation.x + boom_velocity * delta, -0.65, 0.55)
    bucket_pivot.rotation.x = clampf(bucket_pivot.rotation.x + bucket_velocity * delta, -0.9, 0.9)
    for i in range(boom_piston_bodies.size()):
        var side := -1.0 if i == 0 else 1.0
        var base_point := Vector3(side * 0.3, -0.05, 0.25)
        var arm_point := arm_pivot.position + arm_pivot.transform.basis * Vector3(side * 0.3, 0.15, 0.55)
        var midpoint := base_point.lerp(arm_point, 0.58)
        _align_piston(boom_piston_bodies[i], base_point, midpoint)
        _align_piston(boom_piston_rods[i], midpoint, arm_point)
    for i in range(2):
        var side := -1.0 if i == 0 else 1.0
        var boom_hose_start := Vector3(side * 0.38, 0.25, 0.35)
        var boom_hose_end := arm_pivot.position + arm_pivot.transform.basis * Vector3(side * 0.38, 0.25, 0.55)
        _update_hose(boom_hose_segments, i * 6, 6, boom_hose_start, boom_hose_end, 0.2)
        var bucket_hose_start := Vector3(side * 0.32, 0.32, 1.0)
        var bucket_hose_end := bucket_pivot.position + bucket_pivot.transform.basis * Vector3(side * 0.32, 0.15, 0.2)
        _update_hose(bucket_hose_segments, i * 4, 4, bucket_hose_start, bucket_hose_end, 0.12)
    for i in range(bucket_piston_bodies.size()):
        var side := -1.0 if i == 0 else 1.0
        var bucket_base := Vector3(side * 0.32, 0.38, 1.15)
        var bucket_link := bucket_pivot.position + bucket_pivot.transform.basis * Vector3(side * 0.32, 0.2, 0.12)
        var bucket_midpoint := bucket_base.lerp(bucket_link, 0.62)
        _align_piston(bucket_piston_bodies[i], bucket_base, bucket_midpoint)
        _align_piston(bucket_piston_rods[i], bucket_midpoint, bucket_link)
    bucket_angle = bucket_pivot.rotation.x

func scoop() -> bool:
    if material_units >= max_material:
        return false
    if boom_pivot.rotation.x > 0.12 and bucket_angle > 0.25:
        material_units += 1
        _update_bucket_load_visual()
        return true
    return false

func unload_amount(requested: int) -> int:
    var amount := mini(maxi(requested, 0), material_units)
    material_units -= amount
    _update_bucket_load_visual()
    return amount

func unload() -> int:
    return unload_amount(material_units)

func _update_bucket_load_visual() -> void:
    if bucket_load_visual == null:
        return
    bucket_load_visual.visible = material_units > 0
    var ratio := float(material_units) / float(max_material)
    var target_scale := Vector3(0.35 + ratio * 0.65, maxf(ratio, 0.01), 0.35 + ratio * 0.65)
    if load_tween != null and load_tween.is_running():
        load_tween.kill()
    load_tween = create_tween()
    load_tween.set_trans(Tween.TRANS_BACK)
    load_tween.set_ease(Tween.EASE_OUT)
    load_tween.tween_property(bucket_load_visual, "scale", target_scale, 0.22)
