extends Node3D

const VehicleScript = preload("res://scripts/vehicle.gd")
const ExcavatorScript = preload("res://scripts/excavator.gd")
const TruckScript = preload("res://scripts/dump_truck.gd")
var machine: ConstructionVehicle
var hud: CanvasLayer
var status_label: Label
var mission_label: Label
var throttle_value := 0.0
var steering_value := 0.0
var delivered := 0
var excavator: ExcavatorRig
var truck: MaterialTruck
var arm_axis := 0.0
var bucket_axis := 0.0

func _ready() -> void:
    _build_world()
    _build_vehicle()
    _build_equipment()
    _build_camera()
    _build_hud()

func _build_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.72, 0.78, 0.85)
    environment.ambient_light_energy = 0.8
    env.environment = environment
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(180, 180)
    ground.mesh = plane
    ground.position.y = -0.15
    var soil := StandardMaterial3D.new()
    soil.albedo_color = Color(0.38, 0.29, 0.19)
    soil.roughness = 1.0
    ground.material_override = soil
    add_child(ground)
    var floor_body := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(180, 0.3, 180)
    collision.shape = shape
    collision.position.y = -0.15
    floor_body.add_child(collision)
    add_child(floor_body)
    _make_box("Workshop", Vector3(0, 2.5, -24), Vector3(24, 5, 12), Color(0.22,0.25,0.28))
    _make_box("FuelTank", Vector3(-17, 1.8, -8), Vector3(4, 3.6, 4), Color(0.85,0.55,0.12))
    _make_box("MaterialPile", Vector3(16, 1.2, 14), Vector3(12, 2.4, 9), Color(0.48,0.36,0.23))
    for i in range(8):
        _make_box("RoadBarrier", Vector3(-12 + i * 3.4, 0.55, 5), Vector3(2.5, 1.1, 0.45), Color(0.9,0.72,0.18))

func _make_box(label: String, pos: Vector3, size: Vector3, tint: Color) -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.roughness = 0.88
    mesh_instance.material_override = mat
    mesh_instance.name = label
    add_child(mesh_instance)

func _build_vehicle() -> void:
    machine = VehicleScript.new()
    machine.name = "Bulldozer"
    machine.position = Vector3(0, 1.1, 4)
    add_child(machine)
    var body_collision := CollisionShape3D.new()
    var body_shape := BoxShape3D.new()
    body_shape.size = Vector3(3.0, 2.2, 4.2)
    body_collision.shape = body_shape
    body_collision.position = Vector3(0, 0.9, 0)
    machine.add_child(body_collision)
    _vehicle_part(machine, Vector3(0, 0.65, 0), Vector3(2.8, 1.0, 4.0), Color(0.82,0.55,0.12))
    _vehicle_part(machine, Vector3(0, 1.55, -0.35), Vector3(1.45, 1.0, 1.65), Color(0.18,0.24,0.28))
    _vehicle_part(machine, Vector3(0, 0.35, -2.0), Vector3(3.2, 0.8, 0.35), Color(0.48,0.5,0.52))
    for side in [-1.0, 1.0]:
        _vehicle_part(machine, Vector3(side * 1.48, 0.35, 0), Vector3(0.42,0.65,3.8), Color(0.12,0.13,0.14))

func _vehicle_part(parent: Node3D, pos: Vector3, size: Vector3, tint: Color) -> void:
    var part := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    part.mesh = mesh
    part.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.metallic = 0.18
    mat.roughness = 0.72
    part.material_override = mat
    parent.add_child(part)

func _build_equipment() -> void:
    excavator = ExcavatorScript.new()
    excavator.name = "Excavator"
    excavator.position = Vector3(10, 0, 8)
    add_child(excavator)
    truck = TruckScript.new()
    truck.name = "DumpTruck"
    truck.position = Vector3(19, 0, 2)
    truck.rotation_degrees.y = 180
    add_child(truck)

func _build_camera() -> void:
    var camera := Camera3D.new()
    camera.name = "FollowCamera"
    camera.position = Vector3(0, 6.5, 10)
    camera.rotation_degrees = Vector3(-24, 0, 0)
    machine.add_child(camera)
    camera.current = true

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := PanelContainer.new()
    panel.position = Vector2(20, 18)
    panel.custom_minimum_size = Vector2(330, 104)
    hud.add_child(panel)
    var column := VBoxContainer.new()
    panel.add_child(column)
    var title := Label.new()
    title.text = "TERRA MACHINES 3D  |  PROTÓTIPO"
    title.add_theme_font_size_override("font_size", 18)
    column.add_child(title)
    mission_label = Label.new()
    mission_label.text = "MISSÃO 01 • Explore o canteiro de obras"
    column.add_child(mission_label)
    status_label = Label.new()
    status_label.text = "Trator de esteira • Pronto para operar"
    column.add_child(status_label)
    _add_control_button("▲ ACELERAR", Vector2(-190, -150), "accelerate")
    _add_control_button("▼ RÉ", Vector2(-190, -92), "reverse")
    _add_control_button("◀", Vector2(-100, -150), "steer_left")
    _add_control_button("▶", Vector2(-12, -150), "steer_right")
    _add_control_button("LANÇA ▲", Vector2(20, -150), "arm_raise")
    _add_control_button("LANÇA ▼", Vector2(20, -92), "arm_lower")
    _add_control_button("CAÇAMBA +", Vector2(112, -150), "bucket_curl")
    _add_control_button("CAÇAMBA -", Vector2(112, -92), "bucket_open")
    var scoop_button := Button.new()
    scoop_button.text = "RECOLHER MATERIAL"
    scoop_button.position = Vector2(20, 180)
    scoop_button.custom_minimum_size = Vector2(190, 48)
    scoop_button.pressed.connect(_scoop_material)
    hud.add_child(scoop_button)
    var unload_button := Button.new()
    unload_button.text = "DESCARREGAR NO CAMINHÃO"
    unload_button.position = Vector2(220, 180)
    unload_button.custom_minimum_size = Vector2(230, 48)
    unload_button.pressed.connect(_unload_material)
    hud.add_child(unload_button)
    var help := Label.new()
    help.text = "W/S: acelerar e ré   •   A/D: virar"
    help.position = Vector2(20, 130)
    help.add_theme_color_override("font_color", Color.WHITE)
    hud.add_child(help)

func _add_control_button(caption: String, offset: Vector2, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(78, 52)
    button.anchor_left = 1.0
    button.anchor_right = 1.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.button_down.connect(func(): _set_action(action, true))
    button.button_up.connect(func(): _set_action(action, false))
    hud.add_child(button)

func _set_action(action: String, pressed: bool) -> void:
    match action:
        "accelerate": throttle_value = 1.0 if pressed else 0.0
        "reverse": throttle_value = -1.0 if pressed else 0.0
        "steer_left": steering_value = -1.0 if pressed else 0.0
        "steer_right": steering_value = 1.0 if pressed else 0.0
        "arm_raise": arm_axis = -1.0 if pressed else 0.0
        "arm_lower": arm_axis = 1.0 if pressed else 0.0
        "bucket_curl": bucket_axis = 1.0 if pressed else 0.0
        "bucket_open": bucket_axis = -1.0 if pressed else 0.0

func _process(_delta: float) -> void:
    if machine == null:
        return
    var keyboard_throttle := Input.get_axis("reverse", "accelerate")
    var keyboard_steer := Input.get_axis("steer_left", "steer_right")
    machine.throttle = throttle_value if absf(throttle_value) > 0.01 else keyboard_throttle
    machine.steering = steering_value if absf(steering_value) > 0.01 else keyboard_steer
    if excavator != null:
        excavator.boom_input = arm_axis
        excavator.bucket_input = bucket_axis
    status_label.text = "Trator: %d km/h | Escavadeira: %d/%d | Caminhão: %d/%d" % [int(machine.velocity.length() * 2.2), excavator.material_units, excavator.max_material, truck.load_units, truck.capacity]
    if machine.global_position.distance_to(Vector3(16, 0, 14)) < 8.0:
        mission_label.text = "MISSÃO 01 • Área de materiais alcançada!"
    else:
        mission_label.text = "MISSÃO 01 • Dirija até a pilha de materiais"


func _scoop_material() -> void:
    if excavator.scoop():
        mission_label.text = "MATERIAL RECOLHIDO • %d/%d" % [excavator.material_units, excavator.max_material]
    else:
        mission_label.text = "Abaixe a lança e feche a caçamba para recolher"

func _unload_material() -> void:
    if excavator.global_position.distance_to(truck.global_position) > 12.0:
        mission_label.text = "Aproxime a escavadeira do caminhão para descarregar"
        return
    var amount := excavator.unload()
    if amount <= 0:
        mission_label.text = "A caçamba está vazia"
        return
    var accepted := truck.receive_material(amount)
    delivered += accepted
    mission_label.text = "DESCARGA: %d unidades | Total entregue: %d" % [accepted, delivered]
