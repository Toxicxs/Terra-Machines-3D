extends Node3D

class VirtualJoystick extends Control:
    signal value_changed(value: Vector2)
    var knob := Vector2.ZERO
    var active := false
    const RADIUS := 70.0

    func _ready() -> void:
        custom_minimum_size = Vector2(160, 160)
        mouse_filter = Control.MOUSE_FILTER_STOP
        queue_redraw()

    func _notification(what: int) -> void:
        if what == NOTIFICATION_RESIZED:
            queue_redraw()

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventScreenTouch:
            active = event.pressed
            if active:
                _update_stick(event.position)
            else:
                knob = Vector2.ZERO
                value_changed.emit(Vector2.ZERO)
                queue_redraw()
        elif event is InputEventScreenDrag and active:
            _update_stick(event.position)
        elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            active = event.pressed
            if active:
                _update_stick(event.position)
            else:
                knob = Vector2.ZERO
                value_changed.emit(Vector2.ZERO)
                queue_redraw()
        elif event is InputEventMouseMotion and active:
            _update_stick(event.position)

    func _update_stick(point: Vector2) -> void:
        var center := size * 0.5
        var offset := point - center
        if offset.length() > RADIUS:
            offset = offset.normalized() * RADIUS
        knob = offset
        value_changed.emit(Vector2(offset.x / RADIUS, offset.y / RADIUS))
        queue_redraw()
        accept_event()

    func _draw() -> void:
        var center := size * 0.5
        draw_circle(center, RADIUS, Color(0.02, 0.035, 0.05, 0.55))
        draw_arc(center, RADIUS, 0.0, TAU, 48, Color(0.95, 0.72, 0.24, 0.9), 3.0)
        draw_circle(center + knob, 28.0, Color(0.95, 0.72, 0.24, 0.9))
        draw_arc(center + knob, 28.0, 0.0, TAU, 32, Color.WHITE, 2.0)


class WorldMapView extends Control:
    var player_position := Vector3.ZERO
    var vehicle_positions: Array[Vector3] = []
    const WORLD_EXTENT := 600.0

    func _point(world: Vector2) -> Vector2:
        var usable := size - Vector2(28.0, 28.0)
        var scale := minf(usable.x, usable.y) / (WORLD_EXTENT * 2.0)
        return size * 0.5 + Vector2(world.x, world.y) * scale

    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.085, 0.105, 0.98), true)
        var usable := size - Vector2(28.0, 28.0)
        var scale := minf(usable.x, usable.y) / (WORLD_EXTENT * 2.0)
        var center := size * 0.5
        for grid in range(-500, 501, 100):
            var x := center.x + float(grid) * scale
            var y := center.y + float(grid) * scale
            draw_line(Vector2(x, 14), Vector2(x, size.y - 14), Color(0.24, 0.31, 0.33, 0.42), 1.0)
            draw_line(Vector2(14, y), Vector2(size.x - 14, y), Color(0.24, 0.31, 0.33, 0.42), 1.0)
        var roads: Array = [
            [Vector2(0, 8), Vector2(0, -112)], [Vector2(0, -112), Vector2(112, -178)],
            [Vector2(0, 8), Vector2(112, 118)], [Vector2(112, 118), Vector2(178, 178)],
            [Vector2(0, 8), Vector2(-118, 118)], [Vector2(-118, 118), Vector2(-180, 178)],
            [Vector2(0, -112), Vector2(-118, -178)], [Vector2(-118, -178), Vector2(-178, -178)],
            [Vector2(178, 178), Vector2(350, 290)], [Vector2(-180, 178), Vector2(-350, 290)],
            [Vector2(112, -178), Vector2(350, -300)], [Vector2(-178, -178), Vector2(-350, -285)],
            [Vector2(-350, -285), Vector2(-390, -80)], [Vector2(350, -300), Vector2(390, -80)],
            [Vector2(350, 290), Vector2(390, 80)], [Vector2(-350, 290), Vector2(-390, 80)],
            [Vector2(-390, -80), Vector2(-390, 80)], [Vector2(390, -80), Vector2(390, 80)]
        ]
        for road in roads:
            draw_line(_point(road[0]), _point(road[1]), Color(0.38, 0.29, 0.20), maxf(2.0, 11.0 * scale))
            draw_line(_point(road[0]), _point(road[1]), Color(0.62, 0.49, 0.32, 0.7), maxf(1.0, 2.0 * scale))
        var font := get_theme_default_font()
        var labels: Array = [
            [Vector2(0, 0), "BASE PRINCIPAL"], [Vector2(145, -155), "PEDREIRA"],
            [Vector2(164, 145), "PÁTIO LOGÍSTICO"], [Vector2(-150, 150), "OBRA"],
            [Vector2(365, 285), "CIDADE"], [Vector2(390, -325), "TERMINAL"],
            [Vector2(-370, 315), "FAZENDA"], [Vector2(-365, -315), "PONTE / RIO"],
            [Vector2(-395, -110), "MINA" ]
        ]
        for entry in labels:
            var p := _point(entry[0])
            draw_circle(p, 5.0, Color(0.96, 0.66, 0.19))
            draw_string(font, p + Vector2(8, -7), entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.91, 0.94, 0.92))
        for vehicle_position in vehicle_positions:
            draw_circle(_point(Vector2(vehicle_position.x, vehicle_position.z)), 3.5, Color(0.28, 0.78, 0.88))
        var player_point := _point(Vector2(player_position.x, player_position.z))
        draw_circle(player_point, 7.0, Color(0.30, 0.95, 0.55))
        draw_arc(player_point, 10.0, 0.0, TAU, 24, Color.WHITE, 1.5)
        draw_string(font, Vector2(18, size.y - 16), "● VOCÊ     ● MÁQUINAS     ● LOCAIS DE TRABALHO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.82, 0.88, 0.88))

const VehicleScript = preload("res://scripts/vehicle.gd")
const ExcavatorScript = preload("res://scripts/excavator.gd")
const TruckScript = preload("res://scripts/dump_truck.gd")
const AudioScript = preload("res://scripts/machine_audio.gd")
var machine: ConstructionVehicle
var hud: CanvasLayer
var settings_panel: PanelContainer
var settings_overlay: ColorRect
var settings_open := false

var camera_close_view := false
var camera_cockpit_view := false
var camera_follow_speed := 5.0
var movement_sensitivity := 1.0
var camera_button: Button
var main_menu_overlay: ColorRect
var graphics_preset_index := 1
var status_label: Label
var mission_label: Label
var throttle_value := 0.0
var steering_value := 0.0
var delivered := 0
var excavator: ExcavatorRig
var truck: MaterialTruck
var machine_audio: MachineAudio
var arm_axis := 0.0
var bucket_axis := 0.0
var smoothed_aux_drive := 0.0
var smoothed_aux_turn := 0.0
var active_machine: Node3D
var follow_camera: Camera3D
var machine_mode := 0
var track_timer := 0.0
var track_marks: Array[MeshInstance3D] = []
var material_pile: MeshInstance3D
var pile_remaining := 20
var excavation_surface: MeshInstance3D
var excavation_depth := 0.0
var excavation_passes := 0
var fill_deposit_units := 0
var fill_grade_passes := 0
var fill_deposit_mesh: MeshInstance3D
var dozer_rollers: Array[MeshInstance3D] = []
var machine_dust_emitters: Array[CPUParticles3D] = []
var scoop_dust_emitter: CPUParticles3D
var dozer_blade_pivot: Node3D
var blade_axis := 0.0
var blade_scrape_emitter: CPUParticles3D
var blade_scrape_marks: Array[MeshInstance3D] = []
var blade_scrape_timer := 0.0
var excavation_marks: Array[MeshInstance3D] = []
var pile_scoop_marks: Array[MeshInstance3D] = []
var player: CharacterBody3D
var on_foot := true
var walk_input := Vector2.ZERO
var movement_joystick: Control
var loader: Node3D
var service_truck: Node3D
var grader: Node3D
var grader_blade: MeshInstance3D
var grader_blade_axis := 0.0
var roller: Node3D
var roller_drum: MeshInstance3D
var roller_compaction_timer := 0.0
var articulated_truck: Node3D
var player_arm_left: Node3D
var player_arm_right: Node3D
var player_leg_left: Node3D
var player_leg_right: Node3D
var player_walk_phase := 0.0
var player_body: Node3D
var loader_boom: Node3D
var loader_bucket: Node3D
var loader_bucket_fill: MeshInstance3D
var loader_bucket_units := 0
var loader_boom_axis := 0.0
var loader_bucket_axis := 0.0
var water_particles: CPUParticles3D
var water_spraying := false
var water_level := 100.0
var water_timer := 0.0
var wet_ground_marks: Array[MeshInstance3D] = []
var backhoe: Node3D
var backhoe_boom: Node3D
var backhoe_stick: Node3D
var backhoe_bucket: Node3D
var backhoe_boom_axis := 0.0
var backhoe_bucket_axis := 0.0
var backhoe_load := 0
var backhoe_fill: MeshInstance3D
var world_environment: WorldEnvironment
var world_sun: DirectionalLight3D
var moon_visual: MeshInstance3D
var cloud_nodes: Array[Node3D] = []
var wind_nodes: Array[Node3D] = []
var climate_time_minutes := 480.0
var wind_clock := 0.0
var wind_strength := 0.38
var weather_label: Label
var mud_patches: Array[Vector3] = []
var rain_particles: CPUParticles3D
var puddle_nodes: Array[MeshInstance3D] = []
var ground_wetness := 0.0
var weather_state := 0 # 0 clear, 1 cloudy, 2 rain
var weather_clock := 0.0
var weather_duration := 80.0
var weather_rng := RandomNumberGenerator.new()
var ground_soil_material: StandardMaterial3D
var exhaust_emitters: Array[CPUParticles3D] = []
var fleet_light_sets: Array[Dictionary] = []
var fleet_light_clock := 0.0
var telemetry_label: Label
var telemetry_clock := 0.0
var drive_panel_hud: PanelContainer
var work_panel_hud: PanelContainer
var work_grid_hud: GridContainer
var task_panel_hud: HBoxContainer
var retro_tasks_hud: HBoxContainer
var vehicle_transitioning := false
var vehicle_fuel: Dictionary = {}
var vehicle_condition: Dictionary = {}
var credits := 500
var mission_deliveries := 0
var fleet_wheels: Array[MeshInstance3D] = []
var fleet_wheel_home_y: Dictionary = {}
var fleet_wheel_clock := 0.0
var grader_grade_timer := 0.0
var fleet_steering_wheels: Array[MeshInstance3D] = []
var fleet_steering_home: Array[Vector3] = []
var save_clock := 0.0
var contract_stage := 0
var contract_progress := 0
var contract_targets: Array[int] = [20, 50, 90]
var contract_bonuses: Array[int] = [250, 500, 900]
var save_status_label: Label
var world_map_overlay: ColorRect
var world_map_view: WorldMapView
var world_map_clock := 0.0

func _ready() -> void:
    _build_world()
    weather_rng.randomize()
    _build_weather_effects()
    _build_vehicle()
    _build_equipment()
    _build_visual_depth_pass()
    _build_tree_depth_pass()
    _load_game()
    _build_exhaust_effects()
    _build_fleet_lighting()
    _build_player()
    _build_machine_effects()
    machine_audio = AudioScript.new()
    machine_audio.name = "MachineAudio"
    add_child(machine_audio)
    active_machine = null
    _build_camera()
    _build_hud()
    _audit_null_meshes(self)

func _audit_null_meshes(node: Node) -> void:
    if node is MeshInstance3D and node.mesh == null:
        push_error("MESH AUDIT: MeshInstance3D sem malha em: " + str(node.get_path()))
    elif node is CPUParticles3D and node.mesh == null:
        push_error("MESH AUDIT: CPUParticles3D sem malha em: " + str(node.get_path()))
    for child in node.get_children():
        _audit_null_meshes(child)

func _build_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    # Direção de arte estilizada: céu azul vivo e horizonte quente.
    sky_material.sky_top_color = Color(0.12, 0.48, 0.88)
    sky_material.sky_horizon_color = Color(0.72, 0.86, 0.98)
    sky_material.ground_bottom_color = Color(0.24, 0.30, 0.34)
    sky_material.ground_horizon_color = Color(0.62, 0.70, 0.72)
    sky.sky_material = sky_material
    environment.sky = sky
    world_environment = env
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.82, 0.88, 1.0)
    environment.ambient_light_energy = 1.08
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.tonemap_exposure = 1.08
    environment.tonemap_white = 1.15
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.67, 0.79, 0.91)
    environment.fog_density = 0.00042
    env.environment = environment
    add_child(env)
    var sun := DirectionalLight3D.new()
    world_sun = sun
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.32
    sun.light_color = Color(1.0, 0.88, 0.68)
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    add_child(sun)
    moon_visual = MeshInstance3D.new()
    moon_visual.name = "NightMoon"
    var moon_mesh := SphereMesh.new()
    moon_mesh.radius = 2.0
    moon_mesh.height = 4.0
    moon_visual.mesh = moon_mesh
    var moon_mat := StandardMaterial3D.new()
    moon_mat.albedo_color = Color(0.76, 0.81, 0.9)
    moon_mat.emission_enabled = true
    moon_mat.emission = Color(0.28, 0.32, 0.42)
    moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    moon_visual.material_override = moon_mat
    add_child(moon_visual)
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(1200, 1200)
    ground.mesh = plane
    ground.position.y = -0.15
    var soil := StandardMaterial3D.new()
    soil.albedo_color = Color(0.53, 0.36, 0.22)
    soil.roughness = 1.0
    soil.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    ground_soil_material = soil
    ground.material_override = soil
    add_child(ground)
    var floor_body := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1200, 0.3, 1200)
    collision.shape = shape
    collision.position.y = -0.15
    floor_body.add_child(collision)
    add_child(floor_body)
    _make_box("Workshop", Vector3(0, 2.5, -24), Vector3(24, 5, 12), Color(0.27,0.34,0.39))
    # Fachada da oficina: portas, janelas e faixas dão escala e quebram o bloco simples.
    _make_box("WorkshopRollupDoor", Vector3(0, 1.62, -30.10), Vector3(8.4, 3.15, 0.14), Color(0.12, 0.19, 0.23))
    _make_box("WorkshopDoorHeader", Vector3(0, 3.28, -30.20), Vector3(9.0, 0.18, 0.20), Color(0.94, 0.62, 0.12))
    _make_box("WorkshopDoorLeftFrame", Vector3(-4.42, 1.62, -30.20), Vector3(0.18, 3.45, 0.20), Color(0.76, 0.82, 0.82))
    _make_box("WorkshopDoorRightFrame", Vector3(4.42, 1.62, -30.20), Vector3(0.18, 3.45, 0.20), Color(0.76, 0.82, 0.82))
    for stripe in range(7):
        _make_box("WorkshopDoorRib", Vector3(0, 0.35 + float(stripe) * 0.40, -30.20), Vector3(8.15, 0.035, 0.025), Color(0.25, 0.34, 0.39))
    for side in [-1.0, 1.0]:
        _make_box("WorkshopWindow", Vector3(side * 8.0, 3.05, -30.10), Vector3(4.0, 1.35, 0.12), Color(0.12, 0.35, 0.46))
        _make_box("WorkshopWindowSill", Vector3(side * 8.0, 2.34, -30.18), Vector3(4.2, 0.12, 0.18), Color(0.82, 0.86, 0.82))
    _make_box("WorkshopRoofTrim", Vector3(0, 5.08, -24), Vector3(24.5, 0.18, 12.5), Color(0.91, 0.59, 0.12))
    _make_box("FuelTank", Vector3(-17, 1.8, -8), Vector3(4, 3.6, 4), Color(0.85,0.55,0.12))
    material_pile = _make_box("MaterialPile", Vector3(16, 1.2, 14), Vector3(12, 2.4, 9), Color(0.48,0.36,0.23))
    _create_fill_deposit()
    _create_excavation_surface()
    _make_box("DeliveryPad", Vector3(-14, 0.03, -17), Vector3(12, 0.08, 10), Color(0.72, 0.58, 0.2))
    _make_box("DeliveryMarker", Vector3(-14, 0.12, -17), Vector3(0.35, 0.12, 8), Color(0.95, 0.82, 0.25))
    for i in range(8):
        _make_box("RoadBarrier", Vector3(-12 + i * 3.4, 0.55, 5), Vector3(2.5, 1.1, 0.45), Color(0.9,0.72,0.18))
    _build_terrain_details()
    _build_compacted_routes()
    _build_site_lighting()
    _build_perimeter_fences()
    _build_vegetation()
    _build_site_signage()
    _build_industrial_props()
    _build_ground_surface_details()
    _build_weather_objects()
    _build_mud_areas()
    _build_expanded_world()
    _build_outer_world()

func _build_outer_world() -> void:
    # Continuação do mundo em escala de simulador de PC, com novos distritos.
    var dirt := Color(0.34, 0.25, 0.17)
    var routes := [
        [Vector3(178, 0, 178), Vector3(350, 0, 290), 13.0],
        [Vector3(-180, 0, 178), Vector3(-350, 0, 290), 13.0],
        [Vector3(112, 0, -178), Vector3(350, 0, -300), 13.0],
        [Vector3(-178, 0, -178), Vector3(-350, 0, -285), 12.0],
        [Vector3(-350, 0, -285), Vector3(-390, 0, -80), 10.0],
        [Vector3(350, 0, -300), Vector3(390, 0, -80), 11.0],
        [Vector3(350, 0, 290), Vector3(390, 0, 80), 11.0],
        [Vector3(-350, 0, 290), Vector3(-390, 0, 80), 11.0],
        [Vector3(-390, 0, -80), Vector3(-390, 0, 80), 9.0],
        [Vector3(390, 0, -80), Vector3(390, 0, 80), 9.0]
    ]
    for route in routes:
        _make_compacted_strip(route[0], route[1], route[2], dirt)
        var heading: Vector3 = (route[1] - route[0]).normalized()
        var side := Vector3(heading.z, 0.0, -heading.x)
        for track_side in [-1.0, 1.0]:
            var track := _make_box("OuterRoadWheelRut", (route[0] + route[1]) * 0.5 + side * track_side * route[2] * 0.24 + Vector3(0, 0.026, 0), Vector3(0.22, 0.018, (route[1] - route[0]).length() * 0.96), Color(0.21, 0.15, 0.095))
            track.rotation.y = atan2(heading.x, heading.z)

    # Pequena cidade industrial: ruas, oficinas, casas, comércio e estacionamento.
    _make_box("TownMainStreet", Vector3(365, 0.015, 285), Vector3(116, 0.08, 15), Color(0.24, 0.25, 0.24))
    _make_box("TownCrossStreet", Vector3(365, 0.02, 285), Vector3(15, 0.09, 112), Color(0.24, 0.25, 0.24))
    for i in range(12):
        var side_x := -1.0 if i % 2 == 0 else 1.0
        var block_x := 325.0 + float(i / 2) * 14.0
        var block_z := 245.0 if side_x < 0.0 else 325.0
        var height := 5.0 + float(i % 4) * 1.8
        var facade: Color = [Color(0.72,0.55,0.37), Color(0.62,0.67,0.65), Color(0.76,0.68,0.51), Color(0.48,0.57,0.62)][i % 4]
        _make_box("TownBuilding", Vector3(block_x, height * 0.5, block_z), Vector3(10.5, height, 12.0), facade)
        _make_box("TownRoof", Vector3(block_x, height + 0.12, block_z), Vector3(11.0, 0.25, 12.5), Color(0.25,0.29,0.31))
        _make_box("TownShopWindow", Vector3(block_x, 1.45, block_z + (0.0 if side_x < 0.0 else -6.08)), Vector3(3.2, 1.5, 0.12), Color(0.16,0.37,0.48))
    _make_box("TownServiceGarage", Vector3(415, 3.0, 285), Vector3(26, 6, 20), Color(0.31,0.38,0.42))
    _make_box("TownGarageRoof", Vector3(415, 6.15, 285), Vector3(27, 0.3, 21), Color(0.88,0.57,0.15))
    _make_box("TownFuelCanopy", Vector3(315, 4.2, 350), Vector3(22, 0.5, 13), Color(0.86,0.58,0.13))
    for pump in range(3):
        _make_box("TownFuelPump", Vector3(308 + float(pump) * 7, 1.1, 350), Vector3(1.2, 2.2, 1.0), Color(0.82,0.84,0.8))
    for lamp_index in range(8):
        var lamp_x := 310.0 + float(lamp_index % 4) * 36.0
        var lamp_z := 225.0 + float(lamp_index / 4) * 120.0
        _make_box("TownStreetLampPole", Vector3(lamp_x, 4.0, lamp_z), Vector3(0.18, 8.0, 0.18), Color(0.18,0.21,0.23))
        _make_box("TownStreetLampHead", Vector3(lamp_x, 8.0, lamp_z - 1.0), Vector3(1.1,0.18,0.5), Color(0.94,0.83,0.56))

    # Terminal de carga e zona industrial a nordeste.
    _make_box("FreightYard", Vector3(390, 0.02, -325), Vector3(150, 0.14, 104), Color(0.38,0.32,0.25))
    for row in range(3):
        for col in range(7):
            var px := 330.0 + float(col) * 18.0
            var pz := -360.0 + float(row) * 22.0
            var tint: Color = [Color(0.18,0.35,0.42), Color(0.65,0.31,0.18), Color(0.35,0.43,0.27)][(row + col) % 3]
            _make_box("FreightContainer", Vector3(px, 1.45, pz), Vector3(15.5,2.9,7.2), tint)
            for rib in range(7):
                _make_box("FreightContainerRib", Vector3(px - 6.5 + float(rib) * 2.0, 1.45, pz - 3.66), Vector3(0.09,2.5,0.08), Color(0.65,0.66,0.62))
    _make_box("FreightWarehouse", Vector3(435, 5.0, -275), Vector3(46,10,24), Color(0.29,0.35,0.38))
    _make_box("FreightWarehouseRoof", Vector3(435, 10.2, -275), Vector3(48,0.4,26), Color(0.84,0.54,0.13))
    for crane in range(2):
        var crane_x := 345.0 + float(crane) * 78.0
        _make_box("YardCraneLeg", Vector3(crane_x, 8.0, -300), Vector3(0.8,16.0,0.8), Color(0.78,0.51,0.12))
        _make_box("YardCraneBeam", Vector3(crane_x + 12.0, 16.0, -300), Vector3(25.0,0.8,0.8), Color(0.78,0.51,0.12))
        _make_box("YardCraneBrace", Vector3(crane_x + 6.0, 12.0, -300), Vector3(0.35,8.0,0.35), Color(0.2,0.23,0.25))

    # Fazenda e área de terraplenagem agrícola no sudoeste.
    _make_box("FarmYard", Vector3(-370,0.02,315), Vector3(142,0.14,110), Color(0.48,0.39,0.25))
    _make_box("FarmBarn", Vector3(-410,4.0,285), Vector3(34,8,24), Color(0.55,0.25,0.19))
    _make_box("FarmBarnRoof", Vector3(-410,8.2,285), Vector3(36,0.5,26), Color(0.24,0.27,0.3))
    for silo in range(3):
        var silo_x := -350.0 + float(silo) * 17.0
        var silo_mesh := MeshInstance3D.new()
        var silo_shape := CylinderMesh.new()
        silo_shape.top_radius = 3.0
        silo_shape.bottom_radius = 3.5
        silo_shape.height = 12.0
        silo_mesh.mesh = silo_shape
        silo_mesh.position = Vector3(silo_x,6.0,280)
        var silo_mat := StandardMaterial3D.new()
        silo_mat.albedo_color = Color(0.65,0.68,0.65)
        silo_mat.metallic = 0.35
        silo_mat.roughness = 0.62
        silo_mesh.material_override = silo_mat
        add_child(silo_mesh)
        _make_box("FarmSiloRoof", Vector3(silo_x,12.2,280), Vector3(6.5,0.5,6.5), Color(0.34,0.39,0.4))
    for field in range(6):
        var field_x := -430.0 + float(field % 3) * 44.0
        var field_z := 350.0 + float(field / 3) * 44.0
        _make_box("PlowedField", Vector3(field_x,0.0,field_z), Vector3(38,0.035,34), Color(0.39,0.29,0.18))
        for furrow in range(12):
            _make_box("FieldFurrow", Vector3(field_x - 17.0 + float(furrow) * 3.0,0.035,field_z), Vector3(0.12,0.025,32), Color(0.25,0.19,0.13))

    # Rio, margens e ponte rodoviária no extremo noroeste.
    var river := MeshInstance3D.new()
    var river_mesh := PlaneMesh.new()
    river_mesh.size = Vector2(190,34)
    river.mesh = river_mesh
    river.position = Vector3(-365,-0.045,-315)
    var water := StandardMaterial3D.new()
    water.albedo_color = Color(0.12,0.37,0.49,0.86)
    water.roughness = 0.18
    water.metallic = 0.12
    water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    water.cull_mode = BaseMaterial3D.CULL_DISABLED
    river.material_override = water
    add_child(river)
    _make_box("RiverBridgeDeck", Vector3(-365,0.75,-315), Vector3(18,1.1,62), Color(0.35,0.36,0.34))
    for bridge_side in [-1.0,1.0]:
        _make_box("RiverBridgeRail", Vector3(-365 + bridge_side * 8.5,2.0,-315), Vector3(0.35,2.5,62), Color(0.2,0.24,0.26))
        for pier in range(4):
            _make_box("RiverBridgePier", Vector3(-365 + bridge_side * 5.5,-1.0,-339 + float(pier) * 16.0), Vector3(1.2,4.0,1.2), Color(0.38,0.4,0.39))

    # Novo polo de extração e madeireira ao noroeste, com trilhas de serviço.
    _make_box("RemoteMinePad", Vector3(-395,0.01,-110), Vector3(112,0.12,92), Color(0.43,0.33,0.23))
    for pile in range(7):
        var mound := MeshInstance3D.new()
        var mound_mesh := SphereMesh.new()
        mound_mesh.radius = 1.0
        mound_mesh.height = 1.1
        mound.mesh = mound_mesh
        mound.position = Vector3(-435.0 + float(pile % 4) * 20.0,1.1,-130.0 + float(pile / 4) * 25.0)
        mound.scale = Vector3(8.0,2.0,6.0)
        var mound_mat := StandardMaterial3D.new()
        mound_mat.albedo_color = Color(0.42,0.34,0.25)
        mound_mat.roughness = 1.0
        mound.material_override = mound_mat
        add_child(mound)
    _make_box("RemoteMineCrusher", Vector3(-360,4.0,-95), Vector3(22,8,18), Color(0.3,0.36,0.38))
    _make_box("RemoteMineRoof", Vector3(-360,8.2,-95), Vector3(24,0.4,20), Color(0.88,0.56,0.12))

    # Novas áreas verdes e estradas secundárias para dar escala sem lotar a cena.
    for i in range(92):
        var angle := float(i) * 2.399
        var radius := 65.0 + float((i * 29) % 135)
        var tree_pos := Vector3(0.0 + cos(angle) * radius,0.0,-430.0 + sin(angle) * radius * 0.55)
        if absf(tree_pos.x) > 540.0 or absf(tree_pos.z) > 540.0:
            continue
        var trunk := MeshInstance3D.new()
        var trunk_mesh := CylinderMesh.new()
        trunk_mesh.top_radius = 0.22
        trunk_mesh.bottom_radius = 0.34
        trunk_mesh.height = 3.8 + float(i % 3) * 0.5
        trunk.mesh = trunk_mesh
        trunk.position = tree_pos + Vector3(0,trunk_mesh.height * 0.5,0)
        var bark := StandardMaterial3D.new()
        bark.albedo_color = Color(0.24,0.16,0.1)
        trunk.material_override = bark
        add_child(trunk)
        var crown := MeshInstance3D.new()
        var crown_mesh := SphereMesh.new()
        crown_mesh.radius = 3.0 + float(i % 3) * 0.4
        crown_mesh.height = 5.6 + float(i % 3) * 0.5
        crown.mesh = crown_mesh
        crown.position = tree_pos + Vector3(0,trunk_mesh.height + 1.5,0)
        var leaf := StandardMaterial3D.new()
        leaf.albedo_color = Color(0.16 + float(i % 3) * 0.04,0.35 + float(i % 4) * 0.04,0.13)
        leaf.roughness = 1.0
        leaf.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        crown.material_override = leaf
        add_child(crown)

    # Limite distante do mundo; a borda não aparece durante a exploração normal.
    var boundary := Color(0.27,0.3,0.31)
    for x in range(-560,561,28):
        _make_box("DistantWorldPost", Vector3(float(x),1.0,-559), Vector3(0.18,2.0,0.18), boundary)
        _make_box("DistantWorldPost", Vector3(float(x),1.0,559), Vector3(0.18,2.0,0.18), boundary)
    for z in range(-532,533,28):
        _make_box("DistantWorldPost", Vector3(-559,1.0,float(z)), Vector3(0.18,2.0,0.18), boundary)
        _make_box("DistantWorldPost", Vector3(559,1.0,float(z)), Vector3(0.18,2.0,0.18), boundary)

func _build_expanded_world() -> void:
    # Mundo aberto: quatro regiões de trabalho ligadas por estradas largas.
    var road_color := Color(0.32, 0.235, 0.155)
    var road_links := [
        [Vector3(0, 0, 8), Vector3(0, 0, -112), 12.0],
        [Vector3(0, 0, -112), Vector3(112, 0, -178), 11.0],
        [Vector3(0, 0, 8), Vector3(112, 0, 118), 12.0],
        [Vector3(112, 0, 118), Vector3(178, 0, 178), 10.0],
        [Vector3(0, 0, 8), Vector3(-118, 0, 118), 12.0],
        [Vector3(-118, 0, 118), Vector3(-180, 0, 178), 10.0],
        [Vector3(0, 0, -112), Vector3(-118, 0, -178), 11.0],
        [Vector3(-118, 0, -178), Vector3(-178, 0, -178), 10.0]
    ]
    for link in road_links:
        _make_compacted_strip(link[0], link[1], link[2], road_color)
        var direction: Vector3 = (link[1] - link[0]).normalized()
        var side := Vector3(direction.z, 0.0, -direction.x)
        for edge in [-1.0, 1.0]:
            var shoulder := _make_box("OpenWorldRoadShoulder", (link[0] + link[1]) * 0.5 + side * edge * (link[2] * 0.58) + Vector3(0, -0.025, 0), Vector3(1.2, 0.12, (link[1] - link[0]).length()), Color(0.43, 0.31, 0.19))
            shoulder.rotation.y = atan2(direction.x, direction.z)
        for rut_side in [-1.0, 1.0]:
            var rut := _make_box("OpenWorldRoadRut", (link[0] + link[1]) * 0.5 + side * rut_side * link[2] * 0.24 + Vector3(0, 0.028, 0), Vector3(0.24, 0.025, (link[1] - link[0]).length() * 0.94), Color(0.21, 0.15, 0.095))
            rut.rotation.y = atan2(direction.x, direction.z)

    # Pedreira ao norte: cava em níveis, pilhas de brita e área de carga.
    _make_box("QuarryWorkPad", Vector3(145, -0.01, -155), Vector3(118, 0.16, 92), Color(0.42, 0.32, 0.22))
    for level in range(3):
        var radius := 25.0 + float(level) * 11.0
        var terrace := MeshInstance3D.new()
        var terrace_mesh := CylinderMesh.new()
        terrace_mesh.top_radius = radius
        terrace_mesh.bottom_radius = radius + 5.0
        terrace_mesh.height = 1.1
        terrace.mesh = terrace_mesh
        terrace.position = Vector3(145, -0.38 - float(level) * 0.72, -155)
        var terrace_mat := StandardMaterial3D.new()
        terrace_mat.albedo_color = Color(0.48 - float(level) * 0.045, 0.34 - float(level) * 0.035, 0.22 - float(level) * 0.025)
        terrace_mat.roughness = 1.0
        terrace_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        terrace.material_override = terrace_mat
        add_child(terrace)
    for i in range(9):
        var stock := MeshInstance3D.new()
        var stock_mesh := SphereMesh.new()
        stock_mesh.radius = 1.0
        stock_mesh.height = 1.35
        stock.mesh = stock_mesh
        stock.position = Vector3(112.0 + float(i % 3) * 18.0, 0.0, -190.0 + float(i / 3) * 17.0)
        stock.scale = Vector3(7.0 + float(i % 3) * 1.8, 2.1, 5.0 + float(i % 2) * 1.4)
        var stock_mat := StandardMaterial3D.new()
        stock_mat.albedo_color = [Color(0.48,0.43,0.36), Color(0.38,0.35,0.30), Color(0.56,0.46,0.31)][i % 3]
        stock_mat.roughness = 1.0
        stock_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        stock.material_override = stock_mat
        add_child(stock)
    _make_box("QuarryCrusherBuilding", Vector3(192, 4.0, -144), Vector3(20, 8, 17), Color(0.28, 0.34, 0.36))
    _make_box("QuarryCrusherRoof", Vector3(192, 8.15, -144), Vector3(22, 0.5, 19), Color(0.88, 0.55, 0.12))
    _make_box("QuarryConveyor", Vector3(172, 5.0, -158), Vector3(28, 0.65, 2.0), Color(0.19, 0.22, 0.23))

    # Pátio logístico a leste: galpão, contêineres e baias de material.
    _make_box("LogisticsWarehouse", Vector3(164, 3.5, 145), Vector3(48, 7, 30), Color(0.29, 0.36, 0.39))
    _make_box("LogisticsRoof", Vector3(164, 7.1, 145), Vector3(50, 0.35, 32), Color(0.84, 0.55, 0.14))
    for i in range(5):
        var cx := 126.0 + float(i) * 18.0
        _make_box("CargoContainer", Vector3(cx, 1.45, 112), Vector3(15.5, 2.9, 7.0), Color(0.18 + float(i % 2) * 0.08, 0.34, 0.39))
        for rib in range(8):
            _make_box("ContainerRib", Vector3(cx - 7.0 + float(rib) * 2.0, 1.45, 108.38), Vector3(0.10, 2.55, 0.08), Color(0.48, 0.57, 0.58))
    for i in range(4):
        _make_box("StorageBay", Vector3(128 + float(i) * 20.0, 0.45, 180), Vector3(15, 0.9, 12), Color(0.47, 0.37, 0.25))

    # Segunda frente de obras a oeste: fundações, estruturas e solo preparado.
    _make_box("RemoteConstructionPad", Vector3(-150, 0.02, 150), Vector3(100, 0.16, 82), Color(0.46, 0.34, 0.23))
    for i in range(4):
        var fx := -185.0 + float(i) * 22.0
        _make_box("BuildingFoundation", Vector3(fx, 0.34, 145), Vector3(16, 0.65, 19), Color(0.48, 0.49, 0.46))
        for post_x in [-6.5, 6.5]:
            for post_z in [-7.5, 7.5]:
                _make_box("RebarColumn", Vector3(fx + post_x, 2.3, 145 + post_z), Vector3(0.32, 4.0, 0.32), Color(0.35, 0.38, 0.38))
    _make_box("RemoteSiteOffice", Vector3(-178, 1.7, 198), Vector3(20, 3.4, 9), Color(0.76, 0.64, 0.40))
    _make_box("RemoteSiteOfficeRoof", Vector3(-178, 3.48, 198), Vector3(20.8, 0.25, 9.8), Color(0.20, 0.29, 0.33))

    # Área de mata e trilhas ao noroeste para dar escala e exploração ao mapa.
    for i in range(58):
        var angle := float(i) * 2.399
        var radius := 92.0 + float((i * 17) % 88)
        var tree_pos := Vector3(-145.0 + cos(angle) * radius * 0.62, 0.0, -145.0 + sin(angle) * radius * 0.58)
        if absf(tree_pos.x) > 238.0 or absf(tree_pos.z) > 238.0:
            continue
        var trunk := MeshInstance3D.new()
        var trunk_mesh := CylinderMesh.new()
        trunk_mesh.top_radius = 0.28
        trunk_mesh.bottom_radius = 0.42
        trunk_mesh.height = 3.2 + float(i % 4) * 0.35
        trunk.mesh = trunk_mesh
        trunk.position = tree_pos + Vector3(0, trunk_mesh.height * 0.5, 0)
        var bark := StandardMaterial3D.new()
        bark.albedo_color = Color(0.25, 0.17, 0.11)
        bark.roughness = 1.0
        trunk.material_override = bark
        add_child(trunk)
        var crown := MeshInstance3D.new()
        var crown_mesh := SphereMesh.new()
        crown_mesh.radius = 2.8 + float(i % 3) * 0.45
        crown_mesh.height = 5.0 + float(i % 3) * 0.55
        crown.mesh = crown_mesh
        crown.position = tree_pos + Vector3(0, trunk_mesh.height + 1.6, 0)
        crown.scale = Vector3(1.0, 0.9, 1.0)
        var leaves := StandardMaterial3D.new()
        leaves.albedo_color = Color(0.16 + float(i % 3) * 0.035, 0.36 + float(i % 4) * 0.035, 0.14)
        leaves.roughness = 1.0
        leaves.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        crown.material_override = leaves
        add_child(crown)

    # Placas e postes nas estradas distantes.
    for i in range(16):
        var sign_x := -210.0 + float(i % 8) * 60.0
        var sign_z := -218.0 + float(i / 8) * 420.0
        _make_box("OpenWorldRoadSignPost", Vector3(sign_x, 1.5, sign_z), Vector3(0.22, 3.0, 0.22), Color(0.20, 0.23, 0.24))
        _make_box("OpenWorldRoadSign", Vector3(sign_x, 2.65, sign_z), Vector3(2.6, 1.1, 0.14), Color(0.88, 0.61, 0.14))

func _build_perimeter_fences() -> void:
    # Mundo aberto sem uma cerca atravessando as áreas exploráveis.
    # O limite visual distante é construído no perímetro externo do mapa.
    pass

func _build_vegetation() -> void:
    var tree_positions := [Vector3(-34, 0, -29), Vector3(-36, 0, 27), Vector3(34, 0, -31), Vector3(36, 0, 29), Vector3(-25, 0, 35), Vector3(24, 0, 35)]
    for i in range(tree_positions.size()):
        var p: Vector3 = tree_positions[i]
        var trunk := MeshInstance3D.new()
        var trunk_mesh := CylinderMesh.new()
        trunk_mesh.top_radius = 0.18
        trunk_mesh.bottom_radius = 0.28
        trunk_mesh.height = 2.0
        trunk.mesh = trunk_mesh
        trunk.position = p + Vector3(0, 1.0, 0)
        var trunk_mat := StandardMaterial3D.new()
        trunk_mat.albedo_color = Color(0.25, 0.17, 0.10)
        trunk_mat.roughness = 1.0
        trunk.material_override = trunk_mat
        add_child(trunk)
        var crown := MeshInstance3D.new()
        var crown_mesh := SphereMesh.new()
        crown_mesh.radius = 1.45
        crown_mesh.height = 2.7
        crown.mesh = crown_mesh
        crown.position = p + Vector3(0, 2.55, 0)
        crown.scale = Vector3(1.0 + float(i % 2) * 0.18, 1.0, 0.9)
        var leaf_mat := StandardMaterial3D.new()
        leaf_mat.albedo_color = Color(0.20 + float(i % 3) * 0.035, 0.48 + float(i % 2) * 0.07, 0.16)
        leaf_mat.roughness = 1.0
        leaf_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        crown.material_override = leaf_mat
        add_child(crown)
        wind_nodes.append(crown)
    var bush_positions := [Vector3(-30, 0.45, -5), Vector3(-33, 0.4, 4), Vector3(31, 0.4, -4), Vector3(33, 0.4, 8), Vector3(-27, 0.4, 25), Vector3(28, 0.4, 25), Vector3(-18, 0.4, 33), Vector3(17, 0.4, 34)]
    for i in range(bush_positions.size()):
        var bush := MeshInstance3D.new()
        var bush_mesh := SphereMesh.new()
        bush_mesh.radius = 0.8
        bush_mesh.height = 1.2
        bush.mesh = bush_mesh
        bush.position = bush_positions[i]
        bush.scale = Vector3(1.4, 0.7, 1.0)
        var bush_mat := StandardMaterial3D.new()
        bush_mat.albedo_color = Color(0.24, 0.43 + float(i % 3) * 0.045, 0.16)
        bush_mat.roughness = 1.0
        bush_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        bush.material_override = bush_mat
        add_child(bush)
    for i in range(18):
        var gx := float(((i * 19) % 67) - 33)
        var gz := float(((i * 13) % 65) - 32)
        if absf(gx) < 22.0 and absf(gz) < 22.0:
            continue
        var tuft := _make_box("DryGrassTuft", Vector3(gx, 0.16, gz), Vector3(0.07, 0.32, 0.07), Color(0.42, 0.39, 0.20))
        tuft.rotation_degrees.z = float((i * 37) % 35) - 17.0
        tuft.rotation_degrees.y = float((i * 53) % 180)
        wind_nodes.append(tuft)

    # Copas em camadas com volumes menores: silhueta mais cartunesca e menos geométrica.
    for i in range(tree_positions.size()):
        var p: Vector3 = tree_positions[i]
        for lobe in range(3):
            var canopy := MeshInstance3D.new()
            canopy.name = "LayeredTreeCanopy"
            var canopy_mesh := SphereMesh.new()
            canopy_mesh.radius = 0.92 if lobe == 0 else 0.78
            canopy_mesh.height = 1.55 if lobe == 0 else 1.35
            canopy.mesh = canopy_mesh
            var side := -1.0 if lobe == 1 else (1.0 if lobe == 2 else 0.0)
            canopy.position = p + Vector3(side * 0.82, 2.55 + (0.18 if lobe > 0 else 0.0), 0.12 * side)
            canopy.scale = Vector3(1.0, 0.92, 0.95)
            var canopy_mat := StandardMaterial3D.new()
            canopy_mat.albedo_color = Color(0.16 + float((i + lobe) % 3) * 0.025, 0.42 + float((i + lobe) % 2) * 0.055, 0.13)
            canopy_mat.roughness = 1.0
            canopy_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            canopy.material_override = canopy_mat
            add_child(canopy)
            wind_nodes.append(canopy)

    # Touceiras de capim baixo nas bordas do canteiro, evitando as áreas de circulação.
    for i in range(26):
        var gx := float(((i * 17) % 75) - 37)
        var gz := float(((i * 29) % 73) - 36)
        if absf(gx) < 24.0 and absf(gz) < 24.0:
            continue
        var base := Vector3(gx, 0.02, gz)
        for blade in range(3):
            var grass_blade := _make_box("StylizedGrassBlade", base + Vector3((float(blade) - 1.0) * 0.13, 0.22, float((i + blade) % 2) * 0.10), Vector3(0.075, 0.42 + float((i + blade) % 3) * 0.07, 0.055), Color(0.30 + float((i + blade) % 3) * 0.045, 0.43 + float(blade) * 0.035, 0.15))
            grass_blade.rotation_degrees.z = float((i * 13 + blade * 19) % 42) - 21.0
            grass_blade.rotation_degrees.y = float((i * 31 + blade * 57) % 180)
            wind_nodes.append(grass_blade)

func _build_tree_depth_pass() -> void:
    # Galhos estruturais e raízes expostas quebram a aparência de tronco com esfera.
    var tree_positions := [
        Vector3(-34, 0, -29), Vector3(-36, 0, 27), Vector3(34, 0, -31),
        Vector3(36, 0, 29), Vector3(-25, 0, 35), Vector3(24, 0, 35)
    ]
    for tree_index in range(tree_positions.size()):
        var origin: Vector3 = tree_positions[tree_index]
        var bark := StandardMaterial3D.new()
        bark.albedo_color = Color(0.20 + float(tree_index % 3) * 0.025, 0.125, 0.07)
        bark.roughness = 1.0
        var leaf_dark := StandardMaterial3D.new()
        leaf_dark.albedo_color = Color(0.105 + float(tree_index % 3) * 0.025, 0.31 + float(tree_index % 2) * 0.045, 0.09)
        leaf_dark.roughness = 1.0
        leaf_dark.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        var leaf_light := StandardMaterial3D.new()
        leaf_light.albedo_color = Color(0.26, 0.49 + float(tree_index % 2) * 0.04, 0.13)
        leaf_light.roughness = 1.0
        leaf_light.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON

        for branch_index in range(4):
            var side := -1.0 if branch_index % 2 == 0 else 1.0
            var branch_start := origin + Vector3(0, 1.0 + float(branch_index) * 0.22, 0)
            var branch_end := origin + Vector3(side * (0.65 + float(branch_index % 2) * 0.18),
                2.05 + float(branch_index) * 0.16, (0.22 if branch_index < 2 else -0.22))
            var branch_vector := branch_end - branch_start
            var branch := MeshInstance3D.new()
            var branch_mesh := CylinderMesh.new()
            branch_mesh.top_radius = 0.055
            branch_mesh.bottom_radius = 0.105
            branch_mesh.height = branch_vector.length()
            branch.mesh = branch_mesh
            branch.position = (branch_start + branch_end) * 0.5
            branch.quaternion = Quaternion(Vector3.UP, branch_vector.normalized())
            branch.material_override = bark
            add_child(branch)

        # Folhagem em grupos irregulares, com variação de tamanho e dois tons.
        for cluster_index in range(7):
            var angle := TAU * float(cluster_index) / 7.0 + float(tree_index) * 0.37
            var ring := 0.48 + float(cluster_index % 3) * 0.16
            var cluster := MeshInstance3D.new()
            var cluster_mesh := SphereMesh.new()
            cluster_mesh.radius = 0.72 if cluster_index % 2 == 0 else 0.58
            cluster_mesh.height = 1.18 if cluster_index % 2 == 0 else 0.98
            cluster.mesh = cluster_mesh
            cluster.position = origin + Vector3(cos(angle) * ring, 2.78 + float(cluster_index % 3) * 0.22, sin(angle) * ring)
            cluster.scale = Vector3(1.0 + float(cluster_index % 2) * 0.18, 0.92, 0.9)
            cluster.material_override = leaf_light if cluster_index % 3 == 0 else leaf_dark
            add_child(cluster)

        # Raízes grossas saindo do solo, integradas ao tronco.
        for root_index in range(4):
            var root_angle := TAU * float(root_index) / 4.0
            var root_end := origin + Vector3(cos(root_angle) * 0.68, 0.07, sin(root_angle) * 0.68)
            var root_start := origin + Vector3(0, 0.48, 0)
            var root_vector := root_end - root_start
            var root := MeshInstance3D.new()
            var root_mesh := CylinderMesh.new()
            root_mesh.top_radius = 0.035
            root_mesh.bottom_radius = 0.14
            root_mesh.height = root_vector.length()
            root.mesh = root_mesh
            root.position = (root_start + root_end) * 0.5
            root.quaternion = Quaternion(Vector3.UP, root_vector.normalized())
            root.material_override = bark
            add_child(root)


func _build_site_signage() -> void:
    _make_box("WarningSignPost", Vector3(-25, 1.35, -25), Vector3(0.14, 2.7, 0.14), Color(0.24, 0.26, 0.27))
    _make_box("WarningSignBoard", Vector3(-25, 2.45, -25), Vector3(2.5, 1.15, 0.16), Color(0.92, 0.68, 0.12))
    _make_box("WarningSignStripeA", Vector3(-25.55, 2.45, -24.90), Vector3(0.18, 0.85, 0.035), Color(0.12, 0.13, 0.13))
    _make_box("WarningSignStripeB", Vector3(-24.45, 2.45, -24.90), Vector3(0.18, 0.85, 0.035), Color(0.12, 0.13, 0.13))
    _make_box("SiteSignPost", Vector3(24, 1.2, -27), Vector3(0.16, 2.4, 0.16), Color(0.24, 0.26, 0.27))
    _make_box("SiteSignBoard", Vector3(24, 2.15, -27), Vector3(3.2, 0.9, 0.18), Color(0.16, 0.29, 0.34))

    # Letreiros legíveis dão identidade ao canteiro e orientam o jogador.
    var warning_text := Label3D.new()
    warning_text.name = "WarningSignText"
    warning_text.text = "ATENÇÃO\\nOBRA"
    warning_text.font_size = 52
    warning_text.pixel_size = 0.012
    warning_text.outline_size = 8
    warning_text.position = Vector3(-25, 2.45, -24.88)
    warning_text.modulate = Color(0.12, 0.14, 0.15)
    warning_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    warning_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    add_child(warning_text)

    var site_text := Label3D.new()
    site_text.name = "SiteSignText"
    site_text.text = "TERRA MACHINES\\nCANTEIRO 01"
    site_text.font_size = 40
    site_text.pixel_size = 0.009
    site_text.outline_size = 10
    site_text.position = Vector3(24, 2.15, -26.88)
    site_text.modulate = Color(0.96, 0.91, 0.76)
    site_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    site_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    add_child(site_text)

    var workshop_text := Label3D.new()
    workshop_text.name = "WorkshopSignText"
    workshop_text.text = "OFICINA • MANUTENÇÃO"
    workshop_text.font_size = 48
    workshop_text.pixel_size = 0.012
    workshop_text.outline_size = 10
    workshop_text.position = Vector3(0, 4.05, -30.32)
    workshop_text.modulate = Color(1.0, 0.82, 0.34)
    workshop_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(workshop_text)

    # Balizadores de borda para destacar os limites das rotas do canteiro.
    for marker_index in range(8):
        var marker_x := -31.0 + float(marker_index) * 8.8
        var post := MeshInstance3D.new()
        var post_mesh := CylinderMesh.new()
        post_mesh.top_radius = 0.075
        post_mesh.bottom_radius = 0.11
        post_mesh.height = 0.82
        post.mesh = post_mesh
        post.position = Vector3(marker_x, 0.41, 31.0)
        var post_mat := StandardMaterial3D.new()
        post_mat.albedo_color = Color(0.92, 0.62, 0.12)
        post_mat.roughness = 0.82
        post_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        post.material_override = post_mat
        add_child(post)
        _make_box("RouteMarkerReflectiveBand",
            Vector3(marker_x, 0.56, 30.91), Vector3(0.17, 0.13, 0.035),
            Color(0.96, 0.91, 0.72))
        _make_box("RouteMarkerFoot",
            Vector3(marker_x, 0.07, 31.0), Vector3(0.42, 0.14, 0.42),
            Color(0.22, 0.24, 0.24))

    # Barreira baixa listrada para separar a área de serviço da circulação.
    _make_box("SafetyBarrierBase", Vector3(29.0, 0.18, -20.0),
        Vector3(5.8, 0.36, 0.62), Color(0.18, 0.20, 0.20))
    _make_box("SafetyBarrierRail", Vector3(29.0, 0.78, -20.0),
        Vector3(5.8, 0.82, 0.42), Color(0.88, 0.57, 0.10))
    for stripe_index in range(7):
        var stripe_x := 26.55 + float(stripe_index) * 0.82
        var stripe := _make_box("SafetyBarrierReflectiveStripe",
            Vector3(stripe_x, 0.78, -19.77), Vector3(0.30, 0.76, 0.045),
            Color(0.94, 0.91, 0.76))
        stripe.rotation_degrees.z = -22.0

func _build_industrial_props() -> void:
    for i in range(4):
        var x := -11.0 + float(i) * 2.0
        var barrel := MeshInstance3D.new()
        var barrel_mesh := CylinderMesh.new()
        barrel_mesh.top_radius = 0.42
        barrel_mesh.bottom_radius = 0.42
        barrel_mesh.height = 1.15
        barrel.mesh = barrel_mesh
        barrel.position = Vector3(x, 0.58, -29.0)
        var barrel_mat := StandardMaterial3D.new()
        barrel_mat.albedo_color = Color(0.68, 0.30 + float(i % 2) * 0.08, 0.08)
        barrel_mat.metallic = 0.22
        barrel_mat.roughness = 0.82
        barrel_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        barrel.material_override = barrel_mat
        add_child(barrel)
        _make_box("BarrelBand", Vector3(x, 0.38, -29.0), Vector3(0.86, 0.10, 0.86), Color(0.20, 0.22, 0.23))
    for i in range(3):
        var cone_x := -22.0 + float(i) * 2.0
        var cone := MeshInstance3D.new()
        var cone_mesh := CylinderMesh.new()
        cone_mesh.top_radius = 0.04
        cone_mesh.bottom_radius = 0.34
        cone_mesh.height = 0.85
        cone.mesh = cone_mesh
        cone.position = Vector3(cone_x, 0.43, -20.0)
        var cone_mat := StandardMaterial3D.new()
        cone_mat.albedo_color = Color(0.95, 0.32, 0.06)
        cone_mat.roughness = 0.9
        cone_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        cone.material_override = cone_mat
        add_child(cone)


    # Faixas refletivas nos cones para leitura melhor à distância.
    for cone_index in range(3):
        var cone_x := -22.0 + float(cone_index) * 2.0
        for band_index in range(2):
            var reflective_band := MeshInstance3D.new()
            var band_mesh := TorusMesh.new()
            band_mesh.inner_radius = 0.205 - float(band_index) * 0.035
            band_mesh.outer_radius = 0.245 - float(band_index) * 0.035
            reflective_band.mesh = band_mesh
            reflective_band.position = Vector3(cone_x, 0.42 + float(band_index) * 0.19, -20.0)
            var band_mat := StandardMaterial3D.new()
            band_mat.albedo_color = Color(0.94, 0.91, 0.76)
            band_mat.roughness = 0.7
            band_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            reflective_band.material_override = band_mat
            add_child(reflective_band)

    # Área de armazenamento: pallets, caixas de ferramentas e materiais.
    var pallet_positions := [Vector3(-17.0, 0.0, -28.0), Vector3(-13.5, 0.0, -28.0)]
    for pallet_pos in pallet_positions:
        var pallet_base := _make_box("StoragePalletBase", pallet_pos + Vector3(0, 0.12, 0),
            Vector3(2.0, 0.22, 1.35), Color(0.42, 0.25, 0.12))
        for slat in range(4):
            _make_box("PalletTopSlat",
                pallet_pos + Vector3(-0.72 + float(slat) * 0.48, 0.27, 0),
                Vector3(0.12, 0.10, 1.28), Color(0.56, 0.36, 0.19))
        var crate := _make_box("ToolStorageCrate", pallet_pos + Vector3(0, 0.78, 0),
            Vector3(1.25, 0.82, 0.95), Color(0.25, 0.34, 0.36))
        crate.name = "IndustrialToolCrate"
        _make_box("CrateLid", pallet_pos + Vector3(0, 1.21, 0),
            Vector3(1.31, 0.08, 1.01), Color(0.42, 0.46, 0.45))
        for latch_side in [-1.0, 1.0]:
            _make_box("CrateLatch",
                pallet_pos + Vector3(latch_side * 0.48, 0.78, -0.49),
                Vector3(0.12, 0.20, 0.035), Color(0.72, 0.58, 0.25))

    # Pilha organizada de tubos de obra junto à área de armazenamento.
    for pipe_index in range(3):
        var pipe := MeshInstance3D.new()
        var pipe_mesh := CylinderMesh.new()
        pipe_mesh.top_radius = 0.16
        pipe_mesh.bottom_radius = 0.16
        pipe_mesh.height = 2.4
        pipe.mesh = pipe_mesh
        pipe.rotation_degrees.z = 90
        pipe.position = Vector3(-17.0, 0.48 + float(pipe_index) * 0.34, -25.4)
        var pipe_mat := StandardMaterial3D.new()
        pipe_mat.albedo_color = Color(0.34, 0.40, 0.43)
        pipe_mat.metallic = 0.35
        pipe_mat.roughness = 0.62
        pipe_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        pipe.material_override = pipe_mat
        add_child(pipe)

    # Pequena estação de manutenção com pneus sobressalentes e bancada.
    for tire_stack in range(2):
        var tire_x := 15.0 + float(tire_stack) * 2.0
        for tire_level in range(3):
            var tire := MeshInstance3D.new()
            var tire_mesh := TorusMesh.new()
            tire_mesh.inner_radius = 0.31
            tire_mesh.outer_radius = 0.48
            tire.mesh = tire_mesh
            tire.position = Vector3(tire_x, 0.49 + float(tire_level) * 0.24, -29.0)
            var tire_mat := StandardMaterial3D.new()
            tire_mat.albedo_color = Color(0.075, 0.082, 0.085)
            tire_mat.roughness = 0.96
            tire_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            tire.material_override = tire_mat
            add_child(tire)

    _make_box("MaintenanceWorkbench", Vector3(20.0, 0.72, -29.0),
        Vector3(2.8, 0.16, 1.0), Color(0.22, 0.27, 0.29))
    for leg_x in [-1.15, 1.15]:
        for leg_z in [-0.34, 0.34]:
            _make_box("WorkbenchLeg",
                Vector3(20.0 + leg_x, 0.34, -29.0 + leg_z),
                Vector3(0.12, 0.72, 0.12), Color(0.18, 0.20, 0.21))
    _make_box("WorkbenchToolbox", Vector3(19.55, 1.02, -29.0),
        Vector3(0.72, 0.42, 0.62), Color(0.78, 0.28, 0.08))
    _make_box("ToolboxHandle", Vector3(19.55, 1.26, -28.67),
        Vector3(0.32, 0.045, 0.045), Color(0.72, 0.74, 0.72))
    for drawer in range(2):
        _make_box("ToolboxDrawer",
            Vector3(19.55, 0.91 - float(drawer) * 0.15, -28.67),
            Vector3(0.58, 0.055, 0.035), Color(0.20, 0.23, 0.24))
    _make_box("MaintenanceCabinet", Vector3(23.0, 1.0, -29.0),
        Vector3(1.0, 2.0, 0.72), Color(0.20, 0.39, 0.43))
    _make_box("CabinetDoor", Vector3(23.0, 1.0, -28.61),
        Vector3(0.82, 1.78, 0.045), Color(0.27, 0.48, 0.51))
    _make_box("CabinetHandle", Vector3(23.31, 1.0, -28.56),
        Vector3(0.055, 0.28, 0.045), Color(0.82, 0.69, 0.32))


    # Carretéis de cabos elétricos usados na instalação do canteiro.
    for reel_index in range(2):
        var reel_x := -23.5 + float(reel_index) * 3.0
        var reel_center := Vector3(reel_x, 0.66, -27.4)
        var cable_core := MeshInstance3D.new()
        var core_mesh := CylinderMesh.new()
        core_mesh.top_radius = 0.39
        core_mesh.bottom_radius = 0.39
        core_mesh.height = 0.88
        cable_core.mesh = core_mesh
        cable_core.position = reel_center
        cable_core.rotation_degrees.x = 90.0
        var core_mat := StandardMaterial3D.new()
        core_mat.albedo_color = Color(0.25, 0.20, 0.14)
        core_mat.roughness = 0.95
        core_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        cable_core.material_override = core_mat
        add_child(cable_core)

        for side in [-1.0, 1.0]:
            var flange := MeshInstance3D.new()
            var flange_mesh := CylinderMesh.new()
            flange_mesh.top_radius = 0.62
            flange_mesh.bottom_radius = 0.62
            flange_mesh.height = 0.13
            flange.mesh = flange_mesh
            flange.position = reel_center + Vector3(0, 0, side * 0.48)
            flange.rotation_degrees.x = 90.0
            var flange_mat := StandardMaterial3D.new()
            flange_mat.albedo_color = Color(0.48, 0.30, 0.16)
            flange_mat.roughness = 0.9
            flange_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            flange.material_override = flange_mat
            add_child(flange)

        for coil_index in range(4):
            var coil := MeshInstance3D.new()
            var coil_mesh := TorusMesh.new()
            coil_mesh.inner_radius = 0.39
            coil_mesh.outer_radius = 0.47
            coil.mesh = coil_mesh
            coil.position = reel_center + Vector3(0, 0, -0.30 + float(coil_index) * 0.20)
            coil.rotation_degrees.x = 90.0
            var coil_mat := StandardMaterial3D.new()
            coil_mat.albedo_color = Color(0.12, 0.14, 0.15)
            coil_mat.roughness = 0.88
            coil_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            coil.material_override = coil_mat
            add_child(coil)

func _build_ground_surface_details() -> void:
    # Manchas achatadas de solo revolvido, posicionadas fora das rotas principais.
    var patch_positions := [
        Vector3(-34, 0.012, -7), Vector3(-29, 0.012, 13), Vector3(-24, 0.012, 29),
        Vector3(-18, 0.012, 35), Vector3(29, 0.012, -18), Vector3(35, 0.012, 12),
        Vector3(25, 0.012, 31), Vector3(12, 0.012, 35), Vector3(-36, 0.012, 22),
        Vector3(34, 0.012, -29), Vector3(-31, 0.012, -30), Vector3(20, 0.012, -34)
    ]
    for i in range(patch_positions.size()):
        var patch := MeshInstance3D.new()
        var patch_mesh := SphereMesh.new()
        patch_mesh.radius = 1.0
        patch_mesh.height = 0.12
        patch.mesh = patch_mesh
        patch.position = patch_positions[i]
        patch.scale = Vector3(2.0 + float(i % 3) * 0.55, 0.22, 1.15 + float(i % 4) * 0.28)
        patch.rotation_degrees.y = float((i * 29) % 180)
        var patch_mat := StandardMaterial3D.new()
        patch_mat.albedo_color = Color(0.25 + float(i % 4) * 0.018, 0.185 + float(i % 3) * 0.018, 0.12)
        patch_mat.roughness = 1.0
        patch_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        patch.material_override = patch_mat
        add_child(patch)

    # Pequenas pedras de tamanhos variados para quebrar a repetição do solo.
    for i in range(32):
        var rock := MeshInstance3D.new()
        var rock_mesh := SphereMesh.new()
        rock_mesh.radius = 0.18
        rock_mesh.height = 0.28
        rock.mesh = rock_mesh
        var rock_x := float(((i * 23) % 73) - 36)
        var rock_z := float(((i * 31) % 71) - 35)
        if absf(rock_x) < 23.0 and absf(rock_z) < 23.0:
            rock_x = 26.0 + float(i % 7) * 1.15
        rock.position = Vector3(rock_x, 0.11, rock_z)
        rock.scale = Vector3(1.0 + float(i % 4) * 0.35, 0.55, 0.8 + float(i % 3) * 0.3)
        rock.rotation_degrees.y = float((i * 41) % 360)
        var rock_mat := StandardMaterial3D.new()
        rock_mat.albedo_color = Color(0.31 + float(i % 4) * 0.035, 0.29 + float(i % 3) * 0.025, 0.24)
        rock_mat.roughness = 1.0
        rock_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        rock.material_override = rock_mat
        add_child(rock)

func _build_terrain_details() -> void:
    var mound_positions := [
        Vector3(-34, 0.0, -18), Vector3(-29, 0.0, -13), Vector3(-36, 0.0, 12),
        Vector3(-31, 0.0, 19), Vector3(31, 0.0, -22), Vector3(36, 0.0, -15),
        Vector3(33, 0.0, 18), Vector3(27, 0.0, 25), Vector3(-22, 0.0, 32),
        Vector3(-12, 0.0, 36), Vector3(8, 0.0, 34), Vector3(21, 0.0, 31)
    ]
    for i in range(mound_positions.size()):
        var mound := MeshInstance3D.new()
        var mound_mesh := SphereMesh.new()
        mound_mesh.radius = 1.0
        mound_mesh.height = 2.0
        mound.mesh = mound_mesh
        var width := 2.2 + float((i * 7) % 5) * 0.45
        var height := 0.18 + float((i * 3) % 4) * 0.09
        mound.scale = Vector3(width, height, width * 0.72)
        mound.position = mound_positions[i] + Vector3(0, -0.06, 0)
        var soil_detail := StandardMaterial3D.new()
        soil_detail.albedo_color = Color(0.34 + float(i % 3) * 0.025, 0.255 + float(i % 2) * 0.025, 0.17)
        soil_detail.roughness = 1.0
        soil_detail.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        mound.material_override = soil_detail
        add_child(mound)

    # Pedras maiores e fragmentos angulosos nas bordas, com escala e rotação variadas.
    for i in range(34):
        var rock := MeshInstance3D.new()
        var rock_mesh := SphereMesh.new()
        rock_mesh.radius = 0.42
        rock_mesh.height = 0.68
        rock.mesh = rock_mesh
        var angle := float(i) * 2.399
        var radius := 25.0 + float((i * 11) % 130) * 0.085
        var px := cos(angle) * radius
        var pz := sin(angle) * radius
        rock.position = Vector3(px, 0.12, pz)
        rock.scale = Vector3(0.55 + float(i % 4) * 0.18,
            0.38 + float(i % 3) * 0.13, 0.48 + float(i % 5) * 0.12)
        rock.rotation_degrees = Vector3(float((i * 17) % 25), float((i * 43) % 180), float((i * 29) % 30) - 15.0)
        var rock_mat := StandardMaterial3D.new()
        rock_mat.albedo_color = Color(0.25 + float(i % 4) * 0.035,
            0.22 + float(i % 3) * 0.028, 0.18 + float(i % 2) * 0.025)
        rock_mat.roughness = 1.0
        rock_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        rock.material_override = rock_mat
        add_child(rock)
    # Fragmentos de terra e cascalho em pequenos agrupamentos fora das rotas.
    for i in range(48):
        var cluster_angle := float(i) * 2.17
        var cluster_radius := 22.5 + float((i * 7) % 145) * 0.09
        var center := Vector3(cos(cluster_angle) * cluster_radius, 0.035,
            sin(cluster_angle) * cluster_radius)
        for piece in range(3):
            var clod := MeshInstance3D.new()
            var clod_mesh := SphereMesh.new()
            clod_mesh.radius = 0.16
            clod_mesh.height = 0.18
            clod.mesh = clod_mesh
            clod.position = center + Vector3(float(piece - 1) * 0.19, 0.0,
                float((i + piece) % 3 - 1) * 0.16)
            clod.scale = Vector3(0.8 + float((i + piece) % 3) * 0.25,
                0.45 + float(piece % 2) * 0.25, 0.75 + float(i % 2) * 0.25)
            var clod_mat := StandardMaterial3D.new()
            clod_mat.albedo_color = Color(0.37 + float((i + piece) % 3) * 0.025, 0.27, 0.18)
            clod_mat.roughness = 1.0
            clod_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            clod.material_override = clod_mat
            add_child(clod)

func _build_compacted_routes() -> void:
    var route_segments := [
        [Vector3(0, 0, 4), Vector3(9, 0, 9), 5.2],
        [Vector3(9, 0, 9), Vector3(16, 0, 14), 5.8],
        [Vector3(9, 0, 9), Vector3(1, 0, -4), 4.8],
        [Vector3(1, 0, -4), Vector3(-14, 0, -17), 5.4],
        [Vector3(0, 0, 4), Vector3(-10, 0, -8), 4.5]
    ]
    for segment in route_segments:
        # Uma única faixa por trecho evita faces coplanares e cintilação (z-fighting).
        _make_compacted_strip(segment[0], segment[1], segment[2], Color(0.34, 0.25, 0.17))
        # Sulcos paralelos deixados pelos pneus, discretos e mais escuros que o solo.
        var route_direction: Vector3 = (segment[1] - segment[0]).normalized()
        var route_side := Vector3(route_direction.z, 0.0, -route_direction.x)
        for rut_side in [-1.0, 1.0]:
            var rut := MeshInstance3D.new()
            var rut_mesh := BoxMesh.new()
            rut_mesh.size = Vector3(0.18, 0.018, (segment[1] - segment[0]).length() * 0.94)
            rut.mesh = rut_mesh
            rut.position = (segment[0] + segment[1]) * 0.5 + route_side * rut_side * segment[2] * 0.27 + Vector3(0, 0.026, 0)
            rut.rotation.y = atan2(route_direction.x, route_direction.z)
            var rut_mat := StandardMaterial3D.new()
            rut_mat.albedo_color = Color(0.22, 0.16, 0.105)
            rut_mat.roughness = 1.0
            rut_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
            rut.material_override = rut_mat
            add_child(rut)
        # Bordas quebradas de terra acumulada nas laterais do caminho.
        for edge_index in range(5):
            var edge_t := 0.12 + float(edge_index) * 0.19
            for edge_side in [-1.0, 1.0]:
                var shoulder := MeshInstance3D.new()
                var shoulder_mesh := SphereMesh.new()
                shoulder_mesh.radius = 0.24
                shoulder_mesh.height = 0.11
                shoulder.mesh = shoulder_mesh
                shoulder.position = segment[0].lerp(segment[1], edge_t) + route_side * edge_side * (segment[2] * 0.53 + float(edge_index % 2) * 0.12) + Vector3(0, 0.045, 0)
                shoulder.scale = Vector3(1.3, 0.45, 0.9)
                var shoulder_mat := StandardMaterial3D.new()
                shoulder_mat.albedo_color = Color(0.31, 0.225, 0.145)
                shoulder_mat.roughness = 1.0
                shoulder_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
                shoulder.material_override = shoulder_mat
                add_child(shoulder)
    for i in range(26):
        var pebble := MeshInstance3D.new()
        var pebble_mesh := SphereMesh.new()
        pebble_mesh.radius = 0.12
        pebble_mesh.height = 0.12
        pebble.mesh = pebble_mesh
        var px := float(((i * 17) % 61) - 30)
        var pz := float(((i * 23) % 57) - 28)
        pebble.position = Vector3(px, 0.035, pz)
        pebble.scale = Vector3(1.0 + float(i % 3) * 0.45, 0.45, 0.8 + float(i % 4) * 0.25)
        var stone_mat := StandardMaterial3D.new()
        stone_mat.albedo_color = Color(0.28 + float(i % 4) * 0.035, 0.25 + float(i % 3) * 0.025, 0.20)
        stone_mat.roughness = 1.0
        stone_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        pebble.material_override = stone_mat
        add_child(pebble)

func _make_compacted_strip(start: Vector3, finish: Vector3, width: float, tint: Color) -> void:
    var direction := finish - start
    var strip := MeshInstance3D.new()
    var strip_mesh := BoxMesh.new()
    strip_mesh.size = Vector3(width, 0.025, direction.length())
    strip.mesh = strip_mesh
    strip.position = (start + finish) * 0.5 + Vector3(0, 0.012, 0)
    strip.rotation.y = atan2(direction.x, direction.z)
    var strip_mat := StandardMaterial3D.new()
    strip_mat.albedo_color = tint
    strip_mat.roughness = 1.0
    strip_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    strip.material_override = strip_mat
    add_child(strip)

func _build_site_lighting() -> void:
    var light_positions := [Vector3(-27, 0, 7), Vector3(27, 0, -8), Vector3(4, 0, 29)]
    for i in range(light_positions.size()):
        var base: Vector3 = light_positions[i]
        _make_box("FloodlightPoleBase", base + Vector3(0, 0.35, 0), Vector3(0.9, 0.7, 0.9), Color(0.16, 0.18, 0.19))
        _make_box("FloodlightMast", base + Vector3(0, 4.0, 0), Vector3(0.22, 7.3, 0.22), Color(0.24, 0.27, 0.29))
        _make_box("FloodlightArm", base + Vector3(0, 7.45, -0.55), Vector3(0.2, 0.2, 1.35), Color(0.24, 0.27, 0.29))
        _make_box("FloodlightHousing", base + Vector3(0, 7.35, -1.12), Vector3(1.15, 0.48, 0.22), Color(0.12, 0.14, 0.16))
        var lamp := SpotLight3D.new()
        lamp.name = "ConstructionFloodlight"
        lamp.position = base + Vector3(0, 7.2, -1.2)
        lamp.rotation_degrees.x = -55.0
        lamp.light_color = Color(1.0, 0.86, 0.68)
        lamp.light_energy = 1.6
        lamp.spot_range = 24.0
        lamp.spot_angle = 52.0
        lamp.shadow_enabled = false
        add_child(lamp)

func _make_box(label: String, pos: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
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
    return mesh_instance


func _build_exhaust_effects() -> void:
    # Saídas de escapamento e fumaça volumétrica leve, otimizada para dispositivos móveis.
    var outlets := [
        [machine, Vector3(0.72, 1.30, 1.72)],
        [excavator, Vector3(-0.72, 1.85, 1.12)],
        [truck, Vector3(-0.82, 1.65, 1.38)],
        [loader, Vector3(0.72, 1.42, 1.22)],
        [service_truck, Vector3(-0.72, 1.48, 1.62)],
        [grader, Vector3(0.72, 1.52, 1.02)],
        [roller, Vector3(-0.62, 1.42, 0.98)],
        [articulated_truck, Vector3(-0.78, 1.68, 1.72)],
        [backhoe, Vector3(0.72, 1.48, 1.32)]
    ]
    for outlet in outlets:
        var vehicle_node: Node3D = outlet[0]
        var local_position: Vector3 = outlet[1]
        if vehicle_node == null:
            continue
        var exhaust_pipe := MeshInstance3D.new()
        exhaust_pipe.name = "ExhaustPipe"
        var pipe_mesh := CylinderMesh.new()
        pipe_mesh.top_radius = 0.075
        pipe_mesh.bottom_radius = 0.095
        pipe_mesh.height = 0.48
        exhaust_pipe.mesh = pipe_mesh
        exhaust_pipe.position = local_position + Vector3(0, 0.12, 0)
        var pipe_material := StandardMaterial3D.new()
        pipe_material.albedo_color = Color(0.095, 0.105, 0.11)
        pipe_material.metallic = 0.68
        pipe_material.roughness = 0.48
        exhaust_pipe.material_override = pipe_material
        vehicle_node.add_child(exhaust_pipe)
        var smoke := CPUParticles3D.new()
        smoke.name = "DieselExhaustSmoke"
        smoke.amount = 26
        smoke.lifetime = 2.0
        smoke.emitting = false
        smoke.local_coords = true
        smoke.position = local_position + Vector3(0, 0.38, 0)
        smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
        smoke.emission_sphere_radius = 0.065
        smoke.direction = Vector3(0.04, 1.0, 0.02)
        smoke.spread = 18.0
        smoke.gravity = Vector3(0.0, 0.62, 0.0)
        smoke.initial_velocity_min = 0.42
        smoke.initial_velocity_max = 0.95
        smoke.angular_velocity_min = -18.0
        smoke.angular_velocity_max = 18.0
        smoke.scale_amount_min = 0.12
        smoke.scale_amount_max = 0.30
        smoke.color = Color(0.29, 0.30, 0.31, 0.28)
        var smoke_mesh := SphereMesh.new()
        smoke_mesh.radius = 0.20
        smoke_mesh.height = 0.38
        smoke.mesh = smoke_mesh
        var smoke_material := StandardMaterial3D.new()
        smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        smoke_material.albedo_color = Color(0.38, 0.40, 0.42, 0.26)
        smoke_material.roughness = 1.0
        smoke.material_override = smoke_material
        vehicle_node.add_child(smoke)
        exhaust_emitters.append(smoke)

func _update_exhaust_effects(engine_running: bool, throttle_amount: float) -> void:
    var load := clampf(absf(throttle_amount), 0.0, 1.0)
    for emitter in exhaust_emitters:
        emitter.emitting = engine_running
        if engine_running:
            # Fumaça discreta em marcha lenta e mais densa quando o motor trabalha sob carga.
            emitter.amount = int(round(24.0 + load * 40.0))
            emitter.initial_velocity_max = 0.95 + load * 0.72
            emitter.scale_amount_max = 0.26 + load * 0.16
            emitter.color = Color(0.34, 0.35, 0.36, 0.24 + load * 0.13)
            emitter.direction = Vector3(wind_strength * 0.18, 1.0, 0.025)


func _build_fleet_lighting() -> void:
    # Lanternas e indicadores emissivos em toda a frota, sem luzes dinâmicas caras.
    var vehicles: Array[Node3D] = [machine, excavator, truck, loader, service_truck, grader, roller, articulated_truck, backhoe]
    for vehicle in vehicles:
        if vehicle == null:
            continue
        var front: Array[StandardMaterial3D] = []
        var rear: Array[StandardMaterial3D] = []
        var indicators: Array[StandardMaterial3D] = []
        for side in [-1.0, 1.0]:
            var head := _make_vehicle_lamp(vehicle, Vector3(side * 0.92, 1.28, -1.88), Color(1.0, 0.88, 0.62), 0.0)
            front.append(head)
            var tail := _make_vehicle_lamp(vehicle, Vector3(side * 0.92, 1.02, 1.86), Color(0.85, 0.035, 0.018), 0.22)
            rear.append(tail)
            var signal_lamp := _make_vehicle_lamp(vehicle, Vector3(side * 1.02, 1.20, 1.92), Color(1.0, 0.48, 0.035), 0.0)
            indicators.append(signal_lamp)
        fleet_light_sets.append({"front": front, "rear": rear, "indicators": indicators})

func _make_vehicle_lamp(vehicle: Node3D, local_pos: Vector3, tint: Color, glow: float) -> StandardMaterial3D:
    var lamp := MeshInstance3D.new()
    lamp.name = "FleetSignalLamp"
    var sphere := SphereMesh.new()
    sphere.radius = 0.105
    sphere.height = 0.21
    lamp.mesh = sphere
    lamp.position = local_pos
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.emission_enabled = true
    material.emission = tint
    material.emission_energy_multiplier = glow
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    lamp.material_override = material
    vehicle.add_child(lamp)
    return material

func _update_fleet_lighting(delta: float, steering: float) -> void:
    fleet_light_clock += delta
    var is_night := climate_time_minutes < 360.0 or climate_time_minutes > 1080.0
    var blink := fposmod(fleet_light_clock, 0.9) < 0.45
    for light_set in fleet_light_sets:
        var front: Array = light_set["front"]
        var rear: Array = light_set["rear"]
        var indicators: Array = light_set["indicators"]
        for material in front:
            material.emission_energy_multiplier = 1.8 if is_night else 0.0
            material.albedo_color = Color(1.0, 0.88, 0.62) if is_night else Color(0.28, 0.27, 0.23)
        for material in rear:
            material.emission_energy_multiplier = 0.48
        for i in range(indicators.size()):
            var active_side := (steering < -0.12 and i == 0) or (steering > 0.12 and i == 1)
            indicators[i].emission_energy_multiplier = 1.7 if active_side and blink else 0.0
            indicators[i].albedo_color = Color(1.0, 0.48, 0.035) if active_side and blink else Color(0.24, 0.15, 0.055)

func _build_visual_depth_pass() -> void:
    # Rodas deixam de parecer cilindros lisos: banda de rodagem, aro, cubo e parafusos.
    var wheel_nodes: Array[MeshInstance3D] = []
    var seen: Dictionary = {}
    for wheel in fleet_wheels:
        if is_instance_valid(wheel) and not seen.has(wheel.get_instance_id()):
            seen[wheel.get_instance_id()] = true
            wheel_nodes.append(wheel)
    if truck != null:
        for wheel in truck.wheel_nodes:
            if is_instance_valid(wheel) and not seen.has(wheel.get_instance_id()):
                seen[wheel.get_instance_id()] = true
                wheel_nodes.append(wheel)
    for wheel in wheel_nodes:
        _add_tire_visual_detail(wheel)

    # Pequenos elementos de manutenção e identificação no canteiro.
    _build_visual_site_props()


func _add_tire_visual_detail(wheel: MeshInstance3D) -> void:
    if wheel.mesh == null or not (wheel.mesh is CylinderMesh):
        return
    var tire_mesh := wheel.mesh as CylinderMesh
    var radius := maxf(tire_mesh.top_radius, tire_mesh.bottom_radius)
    if radius < 0.30:
        return
    var sidewall_mat := StandardMaterial3D.new()
    sidewall_mat.albedo_color = Color(0.035, 0.042, 0.045)
    sidewall_mat.roughness = 0.98
    var rubber_tread := StandardMaterial3D.new()
    rubber_tread.albedo_color = Color(0.055, 0.063, 0.065)
    rubber_tread.roughness = 0.94
    var rim_mat := StandardMaterial3D.new()
    rim_mat.albedo_color = Color(0.43, 0.47, 0.49)
    rim_mat.metallic = 0.72
    rim_mat.roughness = 0.34
    var hub_mat := StandardMaterial3D.new()
    hub_mat.albedo_color = Color(0.18, 0.21, 0.23)
    hub_mat.metallic = 0.62
    hub_mat.roughness = 0.42
    var bolt_mat := StandardMaterial3D.new()
    bolt_mat.albedo_color = Color(0.72, 0.75, 0.76)
    bolt_mat.metallic = 0.82
    bolt_mat.roughness = 0.28

    # Ombro lateral e aro central ficam alinhados ao eixo original da roda.
    var side_ring := MeshInstance3D.new()
    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = radius * 0.53
    ring_mesh.outer_radius = radius * 0.60
    side_ring.mesh = ring_mesh
    side_ring.position.y = tire_mesh.height * 0.52
    side_ring.material_override = rim_mat
    wheel.add_child(side_ring)

    var rim_face := MeshInstance3D.new()
    var rim_face_mesh := CylinderMesh.new()
    rim_face_mesh.top_radius = radius * 0.48
    rim_face_mesh.bottom_radius = radius * 0.48
    rim_face_mesh.height = 0.045
    rim_face.mesh = rim_face_mesh
    rim_face.position.y = tire_mesh.height * 0.54
    rim_face.material_override = rim_mat
    wheel.add_child(rim_face)

    var hub := MeshInstance3D.new()
    var hub_mesh := CylinderMesh.new()
    hub_mesh.top_radius = radius * 0.22
    hub_mesh.bottom_radius = radius * 0.22
    hub_mesh.height = 0.075
    hub.mesh = hub_mesh
    hub.position.y = tire_mesh.height * 0.64
    hub.material_override = hub_mat
    wheel.add_child(hub)

    # Dezesseis blocos baixos formam sulcos visíveis sem pesar muito no Android.
    for tread_index in range(16):
        var angle := TAU * float(tread_index) / 16.0
        var tread := MeshInstance3D.new()
        var tread_mesh := BoxMesh.new()
        tread_mesh.size = Vector3(radius * 0.34, tire_mesh.height * 0.82, 0.075)
        tread.mesh = tread_mesh
        tread.position = Vector3(cos(angle) * radius * 0.91, 0.0, sin(angle) * radius * 0.91)
        tread.rotation.y = -angle
        tread.material_override = rubber_tread
        wheel.add_child(tread)

    for bolt_index in range(6):
        var bolt_angle := TAU * float(bolt_index) / 6.0
        var bolt := MeshInstance3D.new()
        var bolt_mesh := SphereMesh.new()
        bolt_mesh.radius = maxf(0.018, radius * 0.045)
        bolt_mesh.height = bolt_mesh.radius * 2.0
        bolt.mesh = bolt_mesh
        bolt.position = Vector3(cos(bolt_angle) * radius * 0.34,
            tire_mesh.height * 0.72,
            sin(bolt_angle) * radius * 0.34)
        bolt.material_override = bolt_mat
        wheel.add_child(bolt)


func _build_visual_site_props() -> void:
    # Pilhas de pneus, paletes e peças de reposição dão escala à oficina.
    var rubber := StandardMaterial3D.new()
    rubber.albedo_color = Color(0.045, 0.052, 0.055)
    rubber.roughness = 0.98
    var steel := StandardMaterial3D.new()
    steel.albedo_color = Color(0.34, 0.39, 0.41)
    steel.metallic = 0.58
    steel.roughness = 0.62
    var wood := StandardMaterial3D.new()
    wood.albedo_color = Color(0.39, 0.25, 0.13)
    wood.roughness = 0.96
    for stack_index in range(2):
        var stack_x := -13.0 + float(stack_index) * 4.0
        for tire_index in range(3):
            var spare := MeshInstance3D.new()
            var spare_mesh := TorusMesh.new()
            spare_mesh.inner_radius = 0.34
            spare_mesh.outer_radius = 0.52
            spare.mesh = spare_mesh
            spare.position = Vector3(stack_x, 0.54 + float(tire_index) * 0.18, -25.0)
            spare.rotation_degrees.x = 90.0
            spare.material_override = rubber
            add_child(spare)
    for pallet_index in range(3):
        var px := 12.0 + float(pallet_index % 2) * 2.0
        var pz := -27.0 + float(pallet_index / 2) * 2.0
        _make_box("WorkshopPalletBase", Vector3(px, 0.12, pz),
            Vector3(1.5, 0.18, 1.1), Color(0.39, 0.25, 0.13))
        for slat_index in range(4):
            _make_box("WorkshopPalletSlat",
                Vector3(px - 0.58 + float(slat_index) * 0.38, 0.24, pz),
                Vector3(0.12, 0.08, 1.0), Color(0.55, 0.37, 0.20))
    # Bobinas metálicas e caixas de ferramentas junto à parede lateral.
    for prop_index in range(3):
        var coil := MeshInstance3D.new()
        var coil_mesh := TorusMesh.new()
        coil_mesh.inner_radius = 0.22
        coil_mesh.outer_radius = 0.34
        coil.mesh = coil_mesh
        coil.position = Vector3(15.0 + float(prop_index) * 1.35, 0.38, -22.0)
        coil.rotation_degrees.x = 90.0
        coil.material_override = steel
        add_child(coil)
        _make_box("WorkshopToolChest",
            Vector3(20.0 + float(prop_index) * 1.15, 0.48, -25.0),
            Vector3(0.9, 0.85, 0.72), Color(0.16, 0.25, 0.29))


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
    dozer_blade_pivot = Node3D.new()
    dozer_blade_pivot.name = "MovableDozerBlade"
    dozer_blade_pivot.position = Vector3(0, 0.48, -1.82)
    machine.add_child(dozer_blade_pivot)
    _vehicle_part(dozer_blade_pivot, Vector3(0, -0.10, -0.36), Vector3(3.2, 0.8, 0.35), Color(0.48,0.5,0.52))
    _vehicle_part(dozer_blade_pivot, Vector3(0, -0.52, -0.36), Vector3(3.15, 0.12, 0.40), Color(0.32,0.34,0.35))
    for side in [-1.0, 1.0]:
        _vehicle_part(machine, Vector3(side * 1.48, 0.35, 0), Vector3(0.42,0.65,3.8), Color(0.12,0.13,0.14))
        for z_pos in [-1.25, 0.0, 1.25]:
            var roller := MeshInstance3D.new()
            var roller_mesh := CylinderMesh.new()
            roller_mesh.top_radius = 0.34
            roller_mesh.bottom_radius = 0.34
            roller_mesh.height = 0.5
            roller.mesh = roller_mesh
            roller.position = Vector3(side * 1.53, 0.35, z_pos)
            roller.rotation_degrees.z = 90
            var roller_mat := StandardMaterial3D.new()
            roller_mat.albedo_color = Color(0.32, 0.34, 0.35)
            roller_mat.metallic = 0.35
            roller.material_override = roller_mat
            machine.add_child(roller)
            dozer_rollers.append(roller)
    _decorate_heavy_vehicle(machine, 2.8, 4.0, 1.55)

func _vehicle_part(parent: Node3D, pos: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    part.mesh = mesh
    part.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    # Materiais estilizados: cores limpas e resposta de luz toon em toda a frota.
    mat.metallic = 0.06
    mat.roughness = 0.88
    mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    part.material_override = mat
    parent.add_child(part)
    return part

func _decorate_heavy_vehicle(vehicle: Node3D, width: float, length: float, cab_height: float = 2.0) -> void:
    if vehicle == null:
        return
    var dark_metal := StandardMaterial3D.new()
    dark_metal.albedo_color = Color(0.075, 0.09, 0.10)
    dark_metal.metallic = 0.12
    dark_metal.roughness = 0.82
    dark_metal.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.075, 0.20, 0.27, 0.68)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.metallic = 0.08
    glass.roughness = 0.38
    glass.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    var lamp := StandardMaterial3D.new()
    lamp.albedo_color = Color(1.0, 0.82, 0.42)
    lamp.emission_enabled = true
    lamp.emission = Color(0.55, 0.32, 0.10)
    lamp.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    var red_lamp := StandardMaterial3D.new()
    red_lamp.albedo_color = Color(0.72, 0.055, 0.025)
    red_lamp.emission_enabled = true
    red_lamp.emission = Color(0.22, 0.015, 0.008)
    red_lamp.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    var silver := StandardMaterial3D.new()
    silver.albedo_color = Color(0.48, 0.52, 0.54)
    silver.metallic = 0.22
    silver.roughness = 0.72
    silver.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON

    # Grade frontal com aletas, faróis protegidos e para-choque.
    _vehicle_part(vehicle, Vector3(0, 0.78, -length * 0.51), Vector3(width * 0.42, 0.38, 0.10), Color(0.16, 0.18, 0.19))
    for i in range(5):
        _vehicle_part(vehicle, Vector3((float(i) - 2.0) * width * 0.075, 0.78, -length * 0.54), Vector3(0.035, 0.24, 0.025), Color(0.43, 0.46, 0.47))
    for side in [-1.0, 1.0]:
        var headlight := MeshInstance3D.new()
        var head_mesh := BoxMesh.new()
        head_mesh.size = Vector3(0.24, 0.17, 0.10)
        headlight.mesh = head_mesh
        headlight.position = Vector3(side * width * 0.37, 1.02, -length * 0.52)
        headlight.material_override = lamp
        vehicle.add_child(headlight)
        var tail := MeshInstance3D.new()
        var tail_mesh := BoxMesh.new()
        tail_mesh.size = Vector3(0.20, 0.14, 0.08)
        tail.mesh = tail_mesh
        tail.position = Vector3(side * width * 0.38, 0.92, length * 0.50)
        tail.material_override = red_lamp
        vehicle.add_child(tail)

        # Espelhos externos com haste metálica.
        _vehicle_part(vehicle, Vector3(side * width * 0.52, cab_height + 0.18, -length * 0.22), Vector3(0.045, 0.42, 0.045), Color(0.19, 0.21, 0.22))
        _vehicle_part(vehicle, Vector3(side * width * 0.57, cab_height + 0.38, -length * 0.22), Vector3(0.12, 0.20, 0.08), dark_metal.albedo_color)

        # Degraus de acesso e guarda-corpo junto à cabine.
        _vehicle_part(vehicle, Vector3(side * width * 0.48, 0.48, -length * 0.12), Vector3(0.32, 0.09, 0.62), silver.albedo_color)
        _vehicle_part(vehicle, Vector3(side * width * 0.48, 0.95, -length * 0.12), Vector3(0.055, 0.82, 0.055), silver.albedo_color)
        _vehicle_part(vehicle, Vector3(side * width * 0.48, 1.36, -length * 0.12), Vector3(0.055, 0.055, 0.58), silver.albedo_color)

    # Interior visível da cabine: painel, volante e banco do operador.
    var dashboard := _vehicle_part(vehicle,
        Vector3(0, cab_height - 0.13, -length * 0.31),
        Vector3(width * 0.48, 0.20, 0.30), Color(0.12, 0.15, 0.16))
    dashboard.name = "OperatorDashboard"
    _vehicle_part(vehicle,
        Vector3(0, cab_height - 0.34, length * 0.02),
        Vector3(width * 0.34, 0.16, 0.34), Color(0.16, 0.18, 0.19))
    _vehicle_part(vehicle,
        Vector3(0, cab_height + 0.02, length * 0.16),
        Vector3(width * 0.30, 0.12, 0.16), Color(0.13, 0.15, 0.16))
    _vehicle_part(vehicle,
        Vector3(0, cab_height + 0.34, length * 0.20),
        Vector3(width * 0.30, 0.62, 0.14), Color(0.20, 0.23, 0.24))
    var steering_column := MeshInstance3D.new()
    var column_mesh := CylinderMesh.new()
    column_mesh.top_radius = 0.045
    column_mesh.bottom_radius = 0.065
    column_mesh.height = 0.38
    steering_column.mesh = column_mesh
    steering_column.position = Vector3(0, cab_height + 0.02, -length * 0.13)
    steering_column.rotation_degrees.x = -24.0
    steering_column.material_override = silver
    vehicle.add_child(steering_column)
    var steering_wheel := MeshInstance3D.new()
    var steering_mesh := TorusMesh.new()
    steering_mesh.inner_radius = 0.16
    steering_mesh.outer_radius = 0.205
    steering_wheel.mesh = steering_mesh
    steering_wheel.position = Vector3(0, cab_height + 0.20, -length * 0.16)
    steering_wheel.rotation_degrees.x = 90.0
    steering_wheel.material_override = dark_metal
    vehicle.add_child(steering_wheel)
    fleet_steering_wheels.append(steering_wheel)
    fleet_steering_home.append(steering_wheel.rotation)
    for gauge_index in range(3):
        var gauge := MeshInstance3D.new()
        var gauge_mesh := CylinderMesh.new()
        gauge_mesh.top_radius = 0.045
        gauge_mesh.bottom_radius = 0.045
        gauge_mesh.height = 0.025
        gauge.mesh = gauge_mesh
        gauge.position = Vector3((float(gauge_index) - 1.0) * 0.18,
            cab_height - 0.13, -length * 0.145)
        gauge.rotation_degrees.x = 90.0
        gauge.material_override = lamp
        vehicle.add_child(gauge)


    # Console lateral, alavancas hidráulicas, pedais e cinto do operador.
    for side in [-1.0, 1.0]:
        var control_console := _vehicle_part(vehicle,
            Vector3(side * width * 0.25, cab_height - 0.12, -length * 0.005),
            Vector3(width * 0.16, 0.16, 0.46), Color(0.10, 0.13, 0.14))
        control_console.name = "OperatorControlConsole"
        for lever_index in range(2):
            var lever := MeshInstance3D.new()
            var lever_mesh := CylinderMesh.new()
            lever_mesh.top_radius = 0.025
            lever_mesh.bottom_radius = 0.035
            lever_mesh.height = 0.34
            lever.mesh = lever_mesh
            lever.position = Vector3(side * width * (0.22 + float(lever_index) * 0.075),
                cab_height + 0.10, -length * 0.015 + float(lever_index) * 0.18)
            lever.rotation_degrees.z = side * -9.0
            lever.material_override = silver
            vehicle.add_child(lever)
            var lever_knob := MeshInstance3D.new()
            var knob_mesh := SphereMesh.new()
            knob_mesh.radius = 0.075
            knob_mesh.height = 0.12
            lever_knob.mesh = knob_mesh
            lever_knob.position = lever.position + Vector3(side * -0.025, 0.18, 0)
            lever_knob.material_override = dark_metal
            vehicle.add_child(lever_knob)

    for pedal_index in range(2):
        var pedal := _vehicle_part(vehicle,
            Vector3((float(pedal_index) - 0.5) * 0.24, cab_height - 0.36,
                -length * 0.24),
            Vector3(0.16, 0.045, 0.22), silver.albedo_color)
        pedal.rotation_degrees.x = -12.0
        pedal.name = "OperatorPedal"

    var seat_belt := _vehicle_part(vehicle,
        Vector3(width * 0.12, cab_height + 0.10, length * 0.13),
        Vector3(0.045, 0.48, 0.055), Color(0.82, 0.62, 0.12))
    seat_belt.name = "OperatorSeatBelt"

    # Vidros laterais e para-brisa com moldura escura.
    for side in [-1.0, 1.0]:
        var side_window := MeshInstance3D.new()
        var side_mesh := BoxMesh.new()
        side_mesh.size = Vector3(0.035, 0.58, 0.72)
        side_window.mesh = side_mesh
        side_window.position = Vector3(side * width * 0.34, cab_height + 0.18, -length * 0.22)
        side_window.material_override = glass
        vehicle.add_child(side_window)
    var windscreen := MeshInstance3D.new()
    var windscreen_mesh := BoxMesh.new()
    windscreen_mesh.size = Vector3(width * 0.58, 0.58, 0.035)
    windscreen.mesh = windscreen_mesh
    windscreen.position = Vector3(0, cab_height + 0.18, -length * 0.38)
    windscreen.material_override = glass
    vehicle.add_child(windscreen)

    # Pontos de fixação, tampas e proteção do conjunto mecânico.
    for side in [-1.0, 1.0]:
        for z_pos in [-length * 0.28, length * 0.22]:
            var bolt := MeshInstance3D.new()
            var bolt_mesh := SphereMesh.new()
            bolt_mesh.radius = 0.055
            bolt_mesh.height = 0.055
            bolt.mesh = bolt_mesh
            bolt.position = Vector3(side * width * 0.49, 0.72, z_pos)
            bolt.material_override = silver
            vehicle.add_child(bolt)


    # Escapamento vertical com base, tubo e ponteira metálica.
    for side in [-1.0, 1.0]:
        var exhaust_base := MeshInstance3D.new()
        var base_mesh := CylinderMesh.new()
        base_mesh.top_radius = 0.13
        base_mesh.bottom_radius = 0.15
        base_mesh.height = 0.12
        exhaust_base.mesh = base_mesh
        exhaust_base.position = Vector3(side * width * 0.34, cab_height + 0.02, length * 0.34)
        exhaust_base.material_override = dark_metal
        vehicle.add_child(exhaust_base)

        var exhaust_pipe := MeshInstance3D.new()
        var pipe_mesh := CylinderMesh.new()
        pipe_mesh.top_radius = 0.065
        pipe_mesh.bottom_radius = 0.075
        pipe_mesh.height = 0.58
        exhaust_pipe.mesh = pipe_mesh
        exhaust_pipe.position = Vector3(side * width * 0.34, cab_height + 0.34, length * 0.34)
        exhaust_pipe.material_override = silver
        vehicle.add_child(exhaust_pipe)

        var exhaust_tip := MeshInstance3D.new()
        var tip_mesh := CylinderMesh.new()
        tip_mesh.top_radius = 0.085
        tip_mesh.bottom_radius = 0.065
        tip_mesh.height = 0.08
        exhaust_tip.mesh = tip_mesh
        exhaust_tip.position = Vector3(side * width * 0.34, cab_height + 0.66, length * 0.34)
        exhaust_tip.material_override = dark_metal
        vehicle.add_child(exhaust_tip)

    # Tampa de combustível e painéis laterais de manutenção.
    var fuel_cap := MeshInstance3D.new()
    var cap_mesh := CylinderMesh.new()
    cap_mesh.top_radius = 0.12
    cap_mesh.bottom_radius = 0.12
    cap_mesh.height = 0.045
    fuel_cap.mesh = cap_mesh
    fuel_cap.position = Vector3(width * 0.39, 1.22, length * 0.20)
    fuel_cap.rotation_degrees.z = 90
    fuel_cap.material_override = silver
    vehicle.add_child(fuel_cap)

    for side in [-1.0, 1.0]:
        var service_panel := _vehicle_part(vehicle,
            Vector3(side * width * 0.505, 0.98, length * 0.12),
            Vector3(0.035, 0.42, 0.72), dark_metal.albedo_color)
        service_panel.name = "SideServicePanel"
        for vent_index in range(4):
            var vent := _vehicle_part(vehicle,
                Vector3(side * width * 0.53, 1.02 + float(vent_index) * 0.075, length * 0.12),
                Vector3(0.025, 0.025, 0.48), silver.albedo_color)
            vent.name = "CoolingVent"

    # Giroflex de segurança no teto da cabine.
    var beacon_base := MeshInstance3D.new()
    var beacon_base_mesh := CylinderMesh.new()
    beacon_base_mesh.top_radius = 0.12
    beacon_base_mesh.bottom_radius = 0.12
    beacon_base_mesh.height = 0.07
    beacon_base.mesh = beacon_base_mesh
    beacon_base.position = Vector3(0, cab_height + 0.50, -length * 0.20)
    beacon_base.material_override = dark_metal
    vehicle.add_child(beacon_base)

    var beacon := MeshInstance3D.new()
    var beacon_mesh := SphereMesh.new()
    beacon_mesh.radius = 0.12
    beacon_mesh.height = 0.20
    beacon.mesh = beacon_mesh
    beacon.position = Vector3(0, cab_height + 0.63, -length * 0.20)
    var beacon_mat := StandardMaterial3D.new()
    beacon_mat.albedo_color = Color(1.0, 0.48, 0.035)
    beacon_mat.emission_enabled = true
    beacon_mat.emission = Color(0.65, 0.18, 0.01)
    beacon_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    beacon.material_override = beacon_mat
    vehicle.add_child(beacon)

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
    loader = _build_extra_vehicle("WheelLoader", Vector3(-18, 0, 12), Color(0.88, 0.58, 0.10), false)
    service_truck = _build_extra_vehicle("WaterTanker", Vector3(25, 0, -4), Color(0.16, 0.38, 0.55), true)
    grader = _build_fleet_vehicle("MotorGrader", Vector3(-27, 0, -10), 0)
    roller = _build_fleet_vehicle("RoadRoller", Vector3(29, 0, 15), 1)
    articulated_truck = _build_fleet_vehicle("ArticulatedHauler", Vector3(-27, 0, 20), 2)
    _build_loader_tools()
    _build_water_spray()
    backhoe = _build_backhoe()
    _decorate_heavy_vehicle(loader, 2.15, 3.5, 2.0)
    _decorate_heavy_vehicle(service_truck, 2.2, 4.2, 2.05)
    _decorate_heavy_vehicle(grader, 2.25, 3.0, 2.08)
    _decorate_heavy_vehicle(roller, 2.15, 3.5, 2.0)
    _decorate_heavy_vehicle(articulated_truck, 2.7, 4.3, 2.55)
    _decorate_heavy_vehicle(backhoe, 2.35, 3.9, 2.12)

func _build_fleet_vehicle(label: String, pos: Vector3, kind: int) -> Node3D:
    var vehicle := Node3D.new()
    vehicle.name = label
    vehicle.position = pos
    add_child(vehicle)
    var yellow := Color(0.82, 0.57, 0.12)
    var dark := Color(0.13, 0.16, 0.18)
    if kind == 0:
        _vehicle_part(vehicle, Vector3(0, 0.72, 0.35), Vector3(2.25, 0.72, 3.0), yellow)
        _vehicle_part(vehicle, Vector3(0, 1.55, -0.72), Vector3(1.65, 1.35, 1.55), dark)
        _vehicle_part(vehicle, Vector3(0, 2.08, -0.72), Vector3(1.38, 0.72, 1.28), Color(0.24, 0.43, 0.52))
        _vehicle_part(vehicle, Vector3(0, 0.55, 1.55), Vector3(2.7, 0.18, 0.22), Color(0.48, 0.50, 0.51))
        var blade := _vehicle_part(vehicle, Vector3(0, 0.62, 0.15), Vector3(2.15, 0.20, 1.15), Color(0.55, 0.57, 0.58))
        blade.rotation_degrees.y = -12.0
        grader_blade = blade
        # Chassi articulado longo e conjunto de direção frontal da motoniveladora.
        _vehicle_part(vehicle, Vector3(0, 0.88, 0.95), Vector3(0.72, 0.34, 2.25), Color(0.22, 0.25, 0.26))
        _vehicle_part(vehicle, Vector3(0, 0.78, -1.42), Vector3(0.82, 0.30, 1.25), Color(0.25, 0.28, 0.29))
        _vehicle_part(vehicle, Vector3(0, 0.55, 0.05), Vector3(0.20, 0.18, 1.85), Color(0.48, 0.50, 0.51))
        for side in [-1.0, 1.0]:
            for z in [-1.25, 0.0, 1.25]:
                var wheel := MeshInstance3D.new()
                var wm := CylinderMesh.new()
                wm.top_radius = 0.48
                wm.bottom_radius = 0.48
                wm.height = 0.28
                wheel.mesh = wm
                wheel.position = Vector3(side * 1.13, 0.48, z)
                wheel.rotation_degrees.z = 90
                var rubber := StandardMaterial3D.new()
                rubber.albedo_color = Color(0.045, 0.05, 0.05)
                wheel.material_override = rubber
                vehicle.add_child(wheel)
                fleet_wheels.append(wheel)
                fleet_wheel_home_y[wheel.get_instance_id()] = wheel.position.y
            # Braços diagonais que sustentam a lâmina central.
            var blade_arm := _vehicle_part(vehicle, Vector3(side * 0.72, 0.68, 0.42),
                Vector3(0.16, 0.16, 1.55), Color(0.34, 0.37, 0.38))
            blade_arm.rotation_degrees.y = side * -18.0
            _vehicle_part(vehicle, Vector3(side * 1.13, 1.12, -1.48),
                Vector3(0.12, 0.78, 0.12), Color(0.34, 0.37, 0.38))
        # Cilindros hidráulicos visíveis da articulação da lâmina.
        for side in [-1.0, 1.0]:
            var ram := MeshInstance3D.new()
            var ram_mesh := CylinderMesh.new()
            ram_mesh.top_radius = 0.055
            ram_mesh.bottom_radius = 0.055
            ram_mesh.height = 0.82
            ram.mesh = ram_mesh
            ram.position = Vector3(side * 0.54, 0.91, 0.58)
            ram.rotation_degrees.x = -28.0
            var ram_mat := StandardMaterial3D.new()
            ram_mat.albedo_color = Color(0.66, 0.69, 0.70)
            ram_mat.metallic = 0.72
            ram.material_override = ram_mat
            vehicle.add_child(ram)
    elif kind == 1:
        _vehicle_part(vehicle, Vector3(0, 0.85, 0), Vector3(2.15, 0.75, 3.5), yellow)
        _vehicle_part(vehicle, Vector3(0, 1.55, -1.0), Vector3(1.55, 1.15, 1.45), dark)
        _vehicle_part(vehicle, Vector3(0, 2.0, -1.0), Vector3(1.28, 0.62, 1.18), Color(0.25, 0.43, 0.52))
        var drum := MeshInstance3D.new()
        var drum_mesh := CylinderMesh.new()
        drum_mesh.top_radius = 0.88
        drum_mesh.bottom_radius = 0.88
        drum_mesh.height = 2.0
        drum.mesh = drum_mesh
        drum.position = Vector3(0, 0.82, 1.45)
        drum.rotation_degrees.z = 90
        var steel := StandardMaterial3D.new()
        steel.albedo_color = Color(0.48, 0.51, 0.53)
        steel.metallic = 0.62
        steel.roughness = 0.38
        drum.material_override = steel
        vehicle.add_child(drum)
        roller_drum = drum
        # Tanque de água, proteção superior e raspador do tambor.
        var water_tank := MeshInstance3D.new()
        var tank_mesh := CylinderMesh.new()
        tank_mesh.top_radius = 0.57
        tank_mesh.bottom_radius = 0.57
        tank_mesh.height = 1.42
        water_tank.mesh = tank_mesh
        water_tank.position = Vector3(0, 1.52, -0.92)
        water_tank.rotation_degrees.z = 90
        var tank_mat := StandardMaterial3D.new()
        tank_mat.albedo_color = Color(0.22, 0.48, 0.60)
        tank_mat.metallic = 0.18
        tank_mat.roughness = 0.48
        water_tank.material_override = tank_mat
        vehicle.add_child(water_tank)
        _vehicle_part(vehicle, Vector3(0, 0.18, 1.48), Vector3(2.18, 0.12, 0.18), Color(0.22, 0.24, 0.25))
        for side in [-1.0, 1.0]:
            for z_pos in [-1.48, -0.35]:
                var post := _vehicle_part(vehicle, Vector3(side * 0.88, 2.02, z_pos),
                    Vector3(0.10, 1.55, 0.10), Color(0.16, 0.19, 0.20))
                post.name = "RollerROPSPost"
            var guard := _vehicle_part(vehicle, Vector3(side * 0.88, 2.80, -0.92),
                Vector3(0.10, 0.10, 1.22), Color(0.16, 0.19, 0.20))
        _vehicle_part(vehicle, Vector3(0, 2.80, -1.48), Vector3(1.86, 0.10, 0.10), Color(0.16, 0.19, 0.20))
        for side in [-1.0, 1.0]:
            var rear_wheel := MeshInstance3D.new()
            var rw := CylinderMesh.new()
            rw.top_radius = 0.52
            rw.bottom_radius = 0.52
            rw.height = 0.28
            rear_wheel.mesh = rw
            rear_wheel.position = Vector3(side * 1.08, 0.52, -1.15)
            rear_wheel.rotation_degrees.z = 90
            var roller_wheel_mat := StandardMaterial3D.new()
            roller_wheel_mat.albedo_color = Color(0.16, 0.18, 0.19)
            roller_wheel_mat.metallic = 0.68
            roller_wheel_mat.roughness = 0.42
            rear_wheel.material_override = roller_wheel_mat
            vehicle.add_child(rear_wheel)
            fleet_wheels.append(rear_wheel)
            fleet_wheel_home_y[rear_wheel.get_instance_id()] = rear_wheel.position.y
    else:
        _vehicle_part(vehicle, Vector3(0, 1.05, 0.35), Vector3(2.7, 1.0, 4.3), Color(0.72, 0.28, 0.12))
        _vehicle_part(vehicle, Vector3(0, 2.0, -1.15), Vector3(1.9, 1.45, 1.7), dark)
        _vehicle_part(vehicle, Vector3(0, 2.55, -1.15), Vector3(1.55, 0.72, 1.38), Color(0.27, 0.45, 0.54))
        _vehicle_part(vehicle, Vector3(0, 1.85, 1.75), Vector3(2.55, 0.22, 1.75), Color(0.31, 0.33, 0.34))
        # Caçamba profunda com laterais inclinadas, nervuras e tampa traseira.
        _vehicle_part(vehicle, Vector3(0, 2.02, 1.72), Vector3(2.58, 0.16, 1.78), Color(0.42, 0.44, 0.45))
        for side in [-1.0, 1.0]:
            var bed_wall := _vehicle_part(vehicle, Vector3(side * 1.27, 2.48, 1.72),
                Vector3(0.14, 0.92, 1.92), Color(0.64, 0.29, 0.13))
            bed_wall.rotation_degrees.z = side * -5.0
            for rib_index in range(4):
                _vehicle_part(vehicle, Vector3(side * 1.35, 2.47, 0.98 + float(rib_index) * 0.48),
                    Vector3(0.07, 0.72, 0.09), Color(0.37, 0.19, 0.12))
        _vehicle_part(vehicle, Vector3(0, 2.47, 2.66), Vector3(2.58, 0.88, 0.14), Color(0.57, 0.25, 0.12))
        _vehicle_part(vehicle, Vector3(0, 2.94, 1.72), Vector3(2.70, 0.10, 1.98), Color(0.47, 0.22, 0.12))
        # Dobradiças, travessas do chassi e articulação central do caminhão.
        _vehicle_part(vehicle, Vector3(0, 0.78, 0.05), Vector3(0.82, 0.34, 3.45), Color(0.18, 0.20, 0.21))
        var hitch := MeshInstance3D.new()
        var hitch_mesh := SphereMesh.new()
        hitch_mesh.radius = 0.30
        hitch_mesh.height = 0.42
        hitch.mesh = hitch_mesh
        hitch.position = Vector3(0, 1.10, -0.18)
        var hitch_material := StandardMaterial3D.new()
        hitch_material.albedo_color = Color(0.42, 0.45, 0.47)
        hitch_material.metallic = 0.78
        hitch_material.roughness = 0.34
        hitch.material_override = hitch_material
        vehicle.add_child(hitch)
        for side in [-1.0, 1.0]:
            _vehicle_part(vehicle, Vector3(side * 1.12, 0.95, 0.18),
                Vector3(0.12, 0.22, 2.85), Color(0.30, 0.32, 0.33))
            for z in [-1.45, 1.65]:
                var wheel := MeshInstance3D.new()
                var wm := CylinderMesh.new()
                wm.top_radius = 0.78
                wm.bottom_radius = 0.78
                wm.height = 0.42
                wheel.mesh = wm
                wheel.position = Vector3(side * 1.42, 0.78, z)
                wheel.rotation_degrees.z = 90
                var rubber := StandardMaterial3D.new()
                rubber.albedo_color = Color(0.045, 0.05, 0.05)
                wheel.material_override = rubber
                vehicle.add_child(wheel)
                fleet_wheels.append(wheel)
                fleet_wheel_home_y[wheel.get_instance_id()] = wheel.position.y
    return vehicle


func _make_limb(parent: Node3D, limb_name: String, length: float, radius: float, tint: Color) -> MeshInstance3D:
    var limb := MeshInstance3D.new()
    limb.name = limb_name
    var capsule := CapsuleMesh.new()
    capsule.radius = radius
    capsule.height = length
    limb.mesh = capsule
    limb.position.y = -length * 0.5
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.82
    limb.material_override = material
    parent.add_child(limb)
    return limb

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "PlayerCharacter"
    player.position = Vector3(2.5, 0.15, 8.0)
    player_body = Node3D.new()
    player_body.name = "DetailedOperatorRig"
    player.add_child(player_body)

    var workwear := StandardMaterial3D.new()
    workwear.albedo_color = Color(0.96, 0.38, 0.045)
    workwear.roughness = 0.88
    workwear.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.66, 0.43, 0.30)
    skin.roughness = 0.9
    skin.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    var helmet_mat := StandardMaterial3D.new()
    helmet_mat.albedo_color = Color(1.0, 0.72, 0.06)
    helmet_mat.roughness = 0.62
    helmet_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    var reflective := StandardMaterial3D.new()
    reflective.albedo_color = Color(0.95, 0.83, 0.24)
    reflective.emission_enabled = true
    reflective.emission = Color(0.18, 0.12, 0.025)
    reflective.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    var boot_mat := StandardMaterial3D.new()
    boot_mat.albedo_color = Color(0.045, 0.055, 0.06)
    boot_mat.roughness = 0.95
    boot_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON

    var torso := MeshInstance3D.new()
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.30
    torso_mesh.height = 0.88
    torso.mesh = torso_mesh
    torso.position = Vector3(0, 1.20, 0)
    torso.material_override = workwear
    player_body.add_child(torso)

    var vest := MeshInstance3D.new()
    var vest_mesh := BoxMesh.new()
    vest_mesh.size = Vector3(0.58, 0.58, 0.31)
    vest.mesh = vest_mesh
    vest.position = Vector3(0, 1.22, -0.015)
    var vest_mat := StandardMaterial3D.new()
    vest_mat.albedo_color = Color(0.98, 0.57, 0.035)
    vest_mat.roughness = 0.82
    vest_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    vest.material_override = vest_mat
    player_body.add_child(vest)
    for side in [-1.0, 1.0]:
        var stripe := MeshInstance3D.new()
        var stripe_mesh := BoxMesh.new()
        stripe_mesh.size = Vector3(0.075, 0.52, 0.012)
        stripe.mesh = stripe_mesh
        stripe.position = Vector3(side * 0.19, 1.22, -0.176)
        stripe.material_override = reflective
        player_body.add_child(stripe)
    var vest_band := MeshInstance3D.new()
    var band_mesh := BoxMesh.new()
    band_mesh.size = Vector3(0.59, 0.075, 0.018)
    vest_band.mesh = band_mesh
    vest_band.position = Vector3(0, 1.02, -0.18)
    vest_band.material_override = reflective
    player_body.add_child(vest_band)
    var chest_pocket := MeshInstance3D.new()
    var pocket_mesh := BoxMesh.new()
    pocket_mesh.size = Vector3(0.15, 0.16, 0.025)
    chest_pocket.mesh = pocket_mesh
    chest_pocket.position = Vector3(0.13, 1.34, -0.18)
    var pocket_mat := StandardMaterial3D.new()
    pocket_mat.albedo_color = Color(0.78, 0.34, 0.035)
    pocket_mat.roughness = 0.9
    pocket_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    chest_pocket.material_override = pocket_mat
    player_body.add_child(chest_pocket)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.215
    head_mesh.height = 0.43
    head.mesh = head_mesh
    head.position = Vector3(0, 1.88, 0)
    head.material_override = skin
    player_body.add_child(head)

    # Rosto legível em estilo cartoon, com olhos, sobrancelhas e sorriso discreto.
    var eye_white := StandardMaterial3D.new()
    eye_white.albedo_color = Color(0.96, 0.94, 0.86)
    eye_white.roughness = 0.8
    var eye_dark := StandardMaterial3D.new()
    eye_dark.albedo_color = Color(0.075, 0.055, 0.04)
    eye_dark.roughness = 0.75
    var face_detail := StandardMaterial3D.new()
    face_detail.albedo_color = Color(0.22, 0.105, 0.075)
    face_detail.roughness = 0.9
    for side in [-1.0, 1.0]:
        var eye := MeshInstance3D.new()
        var eye_mesh := SphereMesh.new()
        eye_mesh.radius = 0.047
        eye_mesh.height = 0.075
        eye.mesh = eye_mesh
        eye.position = Vector3(side * 0.078, 1.925, -0.181)
        eye.material_override = eye_white
        player_body.add_child(eye)
        var pupil := MeshInstance3D.new()
        var pupil_mesh := SphereMesh.new()
        pupil_mesh.radius = 0.022
        pupil_mesh.height = 0.04
        pupil.mesh = pupil_mesh
        pupil.position = Vector3(side * 0.078, 1.925, -0.219)
        pupil.material_override = eye_dark
        player_body.add_child(pupil)
        var brow := MeshInstance3D.new()
        var brow_mesh := BoxMesh.new()
        brow_mesh.size = Vector3(0.105, 0.025, 0.025)
        brow.mesh = brow_mesh
        brow.position = Vector3(side * 0.078, 1.985, -0.19)
        brow.rotation_degrees.z = -side * 7.0
        brow.material_override = face_detail
        player_body.add_child(brow)
    var smile := MeshInstance3D.new()
    var smile_mesh := BoxMesh.new()
    smile_mesh.size = Vector3(0.085, 0.018, 0.018)
    smile.mesh = smile_mesh
    smile.position = Vector3(0, 1.795, -0.196)
    smile.material_override = face_detail
    player_body.add_child(smile)

    var nose := MeshInstance3D.new()
    var nose_mesh := SphereMesh.new()
    nose_mesh.radius = 0.055
    nose_mesh.height = 0.11
    nose.mesh = nose_mesh
    nose.scale = Vector3(0.7, 0.9, 0.7)
    nose.position = Vector3(0, 1.86, -0.205)
    nose.material_override = skin
    player_body.add_child(nose)
    for side in [-1.0, 1.0]:
        var ear := MeshInstance3D.new()
        var ear_mesh := SphereMesh.new()
        ear_mesh.radius = 0.065
        ear_mesh.height = 0.12
        ear.mesh = ear_mesh
        ear.position = Vector3(side * 0.205, 1.87, 0)
        ear.material_override = skin
        player_body.add_child(ear)

    var helmet_shell := MeshInstance3D.new()
    var shell_mesh := SphereMesh.new()
    shell_mesh.radius = 0.245
    shell_mesh.height = 0.20
    helmet_shell.mesh = shell_mesh
    helmet_shell.position = Vector3(0, 2.075, 0.005)
    helmet_shell.material_override = helmet_mat
    player_body.add_child(helmet_shell)
    var helmet_brim := MeshInstance3D.new()
    var brim_mesh := CylinderMesh.new()
    brim_mesh.top_radius = 0.265
    brim_mesh.bottom_radius = 0.29
    brim_mesh.height = 0.035
    helmet_brim.mesh = brim_mesh
    helmet_brim.position = Vector3(0, 2.025, -0.015)
    helmet_brim.material_override = helmet_mat
    player_body.add_child(helmet_brim)
    var helmet_ridge := MeshInstance3D.new()
    var ridge_mesh := BoxMesh.new()
    ridge_mesh.size = Vector3(0.055, 0.055, 0.32)
    helmet_ridge.mesh = ridge_mesh
    helmet_ridge.position = Vector3(0, 2.14, 0)
    helmet_ridge.material_override = helmet_mat
    player_body.add_child(helmet_ridge)

    player_leg_left = Node3D.new()
    player_leg_left.position = Vector3(-0.17, 0.78, 0)
    player_leg_left.name = "LeftLegPivot"
    player_body.add_child(player_leg_left)
    _make_limb(player_leg_left, "LeftTrouserLeg", 0.76, 0.145, Color(0.105, 0.16, 0.21))
    player_leg_right = Node3D.new()
    player_leg_right.position = Vector3(0.17, 0.78, 0)
    player_leg_right.name = "RightLegPivot"
    player_body.add_child(player_leg_right)
    _make_limb(player_leg_right, "RightTrouserLeg", 0.76, 0.145, Color(0.105, 0.16, 0.21))
    for side in [-1.0, 1.0]:
        var boot_leg_pivot: Node3D = player_leg_left if side < 0.0 else player_leg_right
        var boot := MeshInstance3D.new()
        var boot_mesh := BoxMesh.new()
        boot_mesh.size = Vector3(0.27, 0.17, 0.38)
        boot.mesh = boot_mesh
        boot.position = Vector3(0, -0.67, -0.07)
        boot.material_override = boot_mat
        boot_leg_pivot.add_child(boot)

    player_arm_left = Node3D.new()
    player_arm_left.position = Vector3(-0.39, 1.50, 0)
    player_arm_left.name = "LeftArmPivot"
    player_body.add_child(player_arm_left)
    _make_limb(player_arm_left, "LeftWorkwearSleeve", 0.68, 0.115, workwear.albedo_color)
    player_arm_right = Node3D.new()
    player_arm_right.position = Vector3(0.39, 1.50, 0)
    player_arm_right.name = "RightArmPivot"
    player_body.add_child(player_arm_right)
    _make_limb(player_arm_right, "RightWorkwearSleeve", 0.68, 0.115, workwear.albedo_color)
    for side in [-1.0, 1.0]:
        var glove := MeshInstance3D.new()
        var glove_mesh := SphereMesh.new()
        glove_mesh.radius = 0.105
        glove_mesh.height = 0.18
        glove.mesh = glove_mesh
        glove.position = Vector3(side * 0.39, 0.78, -0.015)
        glove.material_override = boot_mat
        player_body.add_child(glove)
        var shoulder := MeshInstance3D.new()
        var shoulder_mesh := SphereMesh.new()
        shoulder_mesh.radius = 0.15
        shoulder_mesh.height = 0.24
        shoulder.mesh = shoulder_mesh
        shoulder.position = Vector3(side * 0.38, 1.48, 0)
        shoulder.material_override = workwear
        player_body.add_child(shoulder)

    # Acabamento de uniforme: gola, cinto, joelheiras, costuras e acessórios de segurança.
    var dark_fabric := StandardMaterial3D.new()
    dark_fabric.albedo_color = Color(0.075, 0.105, 0.13)
    dark_fabric.roughness = 0.94
    dark_fabric.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    var seam_mat := StandardMaterial3D.new()
    seam_mat.albedo_color = Color(0.98, 0.69, 0.16)
    seam_mat.roughness = 0.8
    for side in [-1.0, 1.0]:
        # Joelheiras e faixas refletivas nas pernas.
        var knee_pad := MeshInstance3D.new()
        var knee_mesh := SphereMesh.new()
        knee_mesh.radius = 0.17
        knee_mesh.height = 0.19
        knee_pad.mesh = knee_mesh
        knee_pad.scale = Vector3(1.0, 0.72, 0.55)
        var detail_leg_pivot: Node3D = player_leg_left if side < 0.0 else player_leg_right
        knee_pad.position = Vector3(0, -0.34, -0.12)
        knee_pad.material_override = dark_fabric
        detail_leg_pivot.add_child(knee_pad)
        var trouser_band := MeshInstance3D.new()
        var band_shape := BoxMesh.new()
        band_shape.size = Vector3(0.25, 0.045, 0.035)
        trouser_band.mesh = band_shape
        trouser_band.position = Vector3(0, -0.49, -0.13)
        trouser_band.material_override = reflective
        detail_leg_pivot.add_child(trouser_band)
        # Solas robustas e biqueiras dos calçados.
        var sole := MeshInstance3D.new()
        var sole_mesh := BoxMesh.new()
        sole_mesh.size = Vector3(0.29, 0.055, 0.40)
        sole.mesh = sole_mesh
        sole.position = Vector3(0, -0.74, -0.07)
        sole.material_override = dark_fabric
        detail_leg_pivot.add_child(sole)
        var toe_cap := MeshInstance3D.new()
        var toe_mesh := SphereMesh.new()
        toe_mesh.radius = 0.12
        toe_mesh.height = 0.12
        toe_cap.mesh = toe_mesh
        toe_cap.scale = Vector3(1.12, 0.72, 0.72)
        toe_cap.position = Vector3(0, -0.64, -0.22)
        toe_cap.material_override = boot_mat
        detail_leg_pivot.add_child(toe_cap)
        # Reforço de cotovelo e faixa de identificação no ombro.
        var shoulder_patch := MeshInstance3D.new()
        var patch_mesh := BoxMesh.new()
        patch_mesh.size = Vector3(0.035, 0.16, 0.13)
        shoulder_patch.mesh = patch_mesh
        shoulder_patch.position = Vector3(side * 0.49, 1.50, -0.085)
        shoulder_patch.material_override = reflective
        player_body.add_child(shoulder_patch)
        var glove_cuff := MeshInstance3D.new()
        var cuff_mesh := CylinderMesh.new()
        cuff_mesh.top_radius = 0.095
        cuff_mesh.bottom_radius = 0.095
        cuff_mesh.height = 0.075
        glove_cuff.mesh = cuff_mesh
        glove_cuff.position = Vector3(side * 0.39, 0.84, -0.015)
        glove_cuff.material_override = seam_mat
        player_body.add_child(glove_cuff)
    # Cinto de ferramentas e fivela frontal.
    var belt := MeshInstance3D.new()
    var belt_mesh := BoxMesh.new()
    belt_mesh.size = Vector3(0.57, 0.10, 0.34)
    belt.mesh = belt_mesh
    belt.position = Vector3(0, 0.91, -0.015)
    belt.material_override = dark_fabric
    player_body.add_child(belt)
    var buckle := MeshInstance3D.new()
    var buckle_mesh := BoxMesh.new()
    buckle_mesh.size = Vector3(0.105, 0.075, 0.025)
    buckle.mesh = buckle_mesh
    buckle.position = Vector3(0, 0.92, -0.19)
    buckle.material_override = seam_mat
    player_body.add_child(buckle)
    # Gola, costuras do colete e rádio preso ao peito.
    var collar := MeshInstance3D.new()
    var collar_mesh := CylinderMesh.new()
    collar_mesh.top_radius = 0.115
    collar_mesh.bottom_radius = 0.17
    collar_mesh.height = 0.12
    collar.mesh = collar_mesh
    collar.position = Vector3(0, 1.61, 0)
    collar.material_override = dark_fabric
    player_body.add_child(collar)
    var radio := MeshInstance3D.new()
    var radio_mesh := BoxMesh.new()
    radio_mesh.size = Vector3(0.095, 0.18, 0.055)
    radio.mesh = radio_mesh
    radio.position = Vector3(-0.20, 1.36, -0.19)
    radio.material_override = dark_fabric
    player_body.add_child(radio)
    var radio_antenna := MeshInstance3D.new()
    var antenna_mesh := CylinderMesh.new()
    antenna_mesh.top_radius = 0.008
    antenna_mesh.bottom_radius = 0.012
    antenna_mesh.height = 0.12
    radio_antenna.mesh = antenna_mesh
    radio_antenna.position = Vector3(-0.22, 1.51, -0.19)
    radio_antenna.material_override = dark_fabric
    player_body.add_child(radio_antenna)
    # Jugular simples para o capacete, mantendo o visual cartunesco.
    var helmet_strap := MeshInstance3D.new()
    var strap_mesh := BoxMesh.new()
    strap_mesh.size = Vector3(0.025, 0.20, 0.025)
    helmet_strap.mesh = strap_mesh
    helmet_strap.position = Vector3(0.16, 1.91, -0.02)
    helmet_strap.rotation_degrees.z = -24.0
    helmet_strap.material_override = dark_fabric
    player_body.add_child(helmet_strap)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.32
    shape.height = 1.85
    collision.shape = shape
    collision.position.y = 0.94
    player.add_child(collision)
    add_child(player)

func _build_loader_tools() -> void:
    loader_boom = Node3D.new()
    loader_boom.name = "LoaderLiftArms"
    loader_boom.position = Vector3(0, 1.0, -1.45)
    loader.add_child(loader_boom)
    _vehicle_part(loader_boom, Vector3(-0.78, 0.12, -0.72), Vector3(0.22, 0.24, 2.0), Color(0.24, 0.27, 0.28))
    _vehicle_part(loader_boom, Vector3(0.78, 0.12, -0.72), Vector3(0.22, 0.24, 2.0), Color(0.24, 0.27, 0.28))
    loader_bucket = Node3D.new()
    loader_bucket.name = "LoaderBucketPivot"
    loader_bucket.position = Vector3(0, -0.48, -1.72)
    loader_boom.add_child(loader_bucket)
    _vehicle_part(loader_bucket, Vector3(0, -0.12, -0.12), Vector3(1.72, 0.42, 0.9), Color(0.48, 0.51, 0.52))
    _vehicle_part(loader_bucket, Vector3(0, 0.12, 0.25), Vector3(1.78, 0.12, 0.12), Color(0.32, 0.34, 0.35))
    for side in [-1.0, 1.0]:
        _vehicle_part(loader_bucket, Vector3(side * 0.82, 0.02, -0.1), Vector3(0.12, 0.55, 0.88), Color(0.42, 0.45, 0.46))
    loader_bucket_fill = _vehicle_part(loader_bucket, Vector3(0, 0.16, -0.12), Vector3(1.35, 0.08, 0.56), Color(0.40, 0.27, 0.14))
    loader_bucket_fill.visible = false

func _build_water_spray() -> void:
    water_particles = CPUParticles3D.new()
    water_particles.name = "WaterSpray"
    water_particles.position = Vector3(0, 0.85, 2.45)
    water_particles.amount = 72
    water_particles.lifetime = 0.85
    water_particles.emitting = false
    water_particles.direction = Vector3(0, -0.35, 1)
    water_particles.spread = 24.0
    water_particles.gravity = Vector3(0, -4.5, 0)
    water_particles.initial_velocity_min = 5.0
    water_particles.initial_velocity_max = 8.0
    water_particles.scale_amount_min = 0.035
    water_particles.scale_amount_max = 0.075
    var water_mat := StandardMaterial3D.new()
    water_mat.albedo_color = Color(0.48, 0.72, 0.88, 0.72)
    water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    water_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var droplet_mesh := SphereMesh.new()
    droplet_mesh.radius = 0.045
    droplet_mesh.height = 0.09
    droplet_mesh.material = water_mat
    water_particles.mesh = droplet_mesh
    service_truck.add_child(water_particles)

func _animate_player_rig(delta: float, moving: bool) -> void:
    var speed := Vector2(player.velocity.x, player.velocity.z).length()
    if moving and speed > 0.15:
        player_walk_phase += delta * (5.5 + speed * 1.35)
        var swing := sin(player_walk_phase) * 0.62
        player_leg_left.rotation.x = swing
        player_leg_right.rotation.x = -swing
        player_arm_left.rotation.x = -swing * 0.72
        player_arm_right.rotation.x = swing * 0.72
        player_body.position.y = absf(cos(player_walk_phase * 2.0)) * 0.035
        player_body.rotation.z = sin(player_walk_phase) * 0.025
    else:
        player_leg_left.rotation.x = move_toward(player_leg_left.rotation.x, 0.0, delta * 5.0)
        player_leg_right.rotation.x = move_toward(player_leg_right.rotation.x, 0.0, delta * 5.0)
        player_arm_left.rotation.x = move_toward(player_arm_left.rotation.x, 0.0, delta * 5.0)
        player_arm_right.rotation.x = move_toward(player_arm_right.rotation.x, 0.0, delta * 5.0)
        player_body.position.y = move_toward(player_body.position.y, 0.0, delta * 0.2)
        player_body.rotation.z = move_toward(player_body.rotation.z, 0.0, delta * 0.15)

func _build_extra_vehicle(label: String, pos: Vector3, tint: Color, tanker: bool) -> Node3D:
    var vehicle := Node3D.new()
    vehicle.name = label
    vehicle.position = pos
    add_child(vehicle)
    _vehicle_part(vehicle, Vector3(0, 0.72, 0), Vector3(2.35, 0.75, 4.2), tint)
    _vehicle_part(vehicle, Vector3(0, 1.58, -0.72), Vector3(1.85, 1.25, 1.75), Color(0.16, 0.21, 0.24))
    _vehicle_part(vehicle, Vector3(0, 2.05, -0.72), Vector3(1.58, 0.72, 1.48), Color(0.22, 0.38, 0.48))
    for side in [-1.0, 1.0]:
        for z in [-1.35, 1.35]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.48
            wheel_mesh.bottom_radius = 0.48
            wheel_mesh.height = 0.3
            wheel.mesh = wheel_mesh
            wheel.position = Vector3(side * 1.22, 0.48, z)
            wheel.rotation_degrees.z = 90
            var rubber := StandardMaterial3D.new()
            rubber.albedo_color = Color(0.055, 0.06, 0.06)
            wheel.material_override = rubber
            vehicle.add_child(wheel)
            fleet_wheels.append(wheel)
            fleet_wheel_home_y[wheel.get_instance_id()] = wheel.position.y
    if tanker:
        var tank := MeshInstance3D.new()
        var tank_mesh := CylinderMesh.new()
        tank_mesh.top_radius = 0.78
        tank_mesh.bottom_radius = 0.78
        tank_mesh.height = 2.55
        tank.mesh = tank_mesh
        tank.position = Vector3(0, 1.55, 1.05)
        tank.rotation_degrees.x = 90
        var tank_mat := StandardMaterial3D.new()
        tank_mat.albedo_color = Color(0.72, 0.76, 0.78)
        tank_mat.metallic = 0.48
        tank_mat.roughness = 0.42
        tank.material_override = tank_mat
        vehicle.add_child(tank)
    else:
        _vehicle_part(vehicle, Vector3(0, 0.78, -2.28), Vector3(1.9, 0.22, 1.05), Color(0.34, 0.36, 0.37))
        _vehicle_part(vehicle, Vector3(0, 0.42, -2.66), Vector3(2.0, 0.68, 0.22), Color(0.45, 0.48, 0.49))
    return vehicle

func _build_machine_effects() -> void:
    # Poeira leve atrás de cada máquina durante o deslocamento.
    for vehicle_node in [machine, excavator, truck]:
        var dust := CPUParticles3D.new()
        dust.name = "MovementDust"
        dust.position = Vector3(0, 0.22, 1.45)
        dust.amount = 14
        # CPUParticles3D precisa de uma malha explícita para cada partícula.
        var dust_mesh := SphereMesh.new()
        dust_mesh.radius = 0.18
        dust_mesh.height = 0.30
        dust.mesh = dust_mesh
        dust.lifetime = 0.75
        dust.explosiveness = 0.0
        dust.emitting = false
        dust.direction = Vector3(0, 0.65, 0)
        dust.spread = 38.0
        dust.gravity = Vector3(0, 1.4, 0)
        dust.initial_velocity_min = 0.35
        dust.initial_velocity_min = 0.35
        dust.initial_velocity_max = 1.15
        dust.scale_amount_min = 0.35
        dust.scale_amount_max = 0.85
        dust.color = Color(0.42, 0.36, 0.29, 0.48)
        vehicle_node.add_child(dust)
        machine_dust_emitters.append(dust)

func _build_camera() -> void:
    # Câmera inicial explícita: sem uma Camera3D ativa, o Android mostra apenas a cor de fundo.
    follow_camera = Camera3D.new()
    follow_camera.name = "FollowCamera"
    follow_camera.current = true
    follow_camera.fov = 68.0
    follow_camera.near = 0.1
    follow_camera.far = 1450.0
    add_child(follow_camera)
    if player != null:
        follow_camera.global_position = player.global_position + Vector3(0, 2.8, 5.2)
        follow_camera.look_at(player.global_position + Vector3(0, 1.35, 0), Vector3.UP)
    else:
        follow_camera.position = Vector3(2.5, 3.0, 13.2)
        follow_camera.look_at(Vector3(2.5, 1.35, 8.0), Vector3.UP)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    hud.layer = 10
    add_child(hud)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.process_mode = Node.PROCESS_MODE_ALWAYS
    hud.add_child(root)

    var top_panel := PanelContainer.new()
    top_panel.anchor_left = 0.0
    top_panel.anchor_top = 0.0
    top_panel.anchor_right = 0.62
    top_panel.anchor_bottom = 0.0
    top_panel.offset_left = 18
    top_panel.offset_top = 16
    top_panel.offset_right = -8
    top_panel.offset_bottom = 120
    top_panel.custom_minimum_size = Vector2(0, 104)
    top_panel.add_theme_stylebox_override("panel", _hud_panel_style())
    root.add_child(top_panel)
    var info := VBoxContainer.new()
    info.add_theme_constant_override("separation", 3)
    top_panel.add_child(info)
    var title := Label.new()
    title.text = "TERRA MACHINES 3D"
    title.add_theme_font_size_override("font_size", 16)
    title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.24))
    info.add_child(title)
    status_label = Label.new()
    status_label.text = "A PÉ  •  Explore o canteiro"
    status_label.add_theme_font_size_override("font_size", 13)
    info.add_child(status_label)
    mission_label = Label.new()
    mission_label.text = "Aproxime-se de uma máquina para operar"
    mission_label.add_theme_font_size_override("font_size", 11)
    mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.add_child(mission_label)

    weather_label = Label.new()
    weather_label.anchor_left = 1.0
    weather_label.anchor_top = 0.0
    weather_label.anchor_right = 1.0
    weather_label.anchor_bottom = 0.0
    weather_label.offset_left = -226
    weather_label.offset_top = 22
    weather_label.offset_right = -18
    weather_label.offset_bottom = 82
    weather_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    weather_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    weather_label.add_theme_color_override("font_color", Color.WHITE)
    weather_label.add_theme_font_size_override("font_size", 13)
    root.add_child(weather_label)

    var telemetry_panel := PanelContainer.new()
    telemetry_panel.name = "VehicleTelemetryPanel"
    telemetry_panel.anchor_left = 0.5
    telemetry_panel.anchor_top = 1.0
    telemetry_panel.anchor_right = 0.5
    telemetry_panel.anchor_bottom = 1.0
    telemetry_panel.offset_left = -150
    telemetry_panel.offset_top = -78
    telemetry_panel.offset_right = 150
    telemetry_panel.offset_bottom = -18
    telemetry_panel.add_theme_stylebox_override("panel", _hud_panel_style())
    root.add_child(telemetry_panel)
    telemetry_label = Label.new()
    telemetry_label.name = "VehicleTelemetry"
    telemetry_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    telemetry_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    telemetry_label.add_theme_font_size_override("font_size", 14)
    telemetry_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.98))
    telemetry_label.text = "A PÉ  •  VEÍCULO NÃO OPERADO"
    telemetry_panel.add_child(telemetry_label)

    var vehicle_menu := OptionButton.new()
    vehicle_menu.anchor_left = 0.0
    vehicle_menu.anchor_top = 0.0
    vehicle_menu.anchor_right = 0.48
    vehicle_menu.anchor_bottom = 0.0
    vehicle_menu.offset_left = 18
    vehicle_menu.offset_top = 132
    vehicle_menu.offset_right = -6
    vehicle_menu.offset_bottom = 176
    vehicle_menu.custom_minimum_size = Vector2(0, 44)
    vehicle_menu.add_theme_font_size_override("font_size", 14)
    for vehicle_name in ["A PÉ", "TRATOR DE ESTEIRA", "ESCAVADEIRA", "CAMINHÃO BASCULANTE", "PÁ-CARREGADEIRA", "CAMINHÃO-PIPA", "MOTONIVELADORA", "ROLO COMPACTADOR", "CAMINHÃO ARTICULADO", "RETROESCAVADEIRA"]:
        vehicle_menu.add_item(vehicle_name)
    vehicle_menu.select(0)
    _style_hud_button(vehicle_menu)
    vehicle_menu.item_selected.connect(func(index: int):
        if index == 0:
            if not on_foot:
                _toggle_vehicle_entry()
        else:
            if on_foot:
                _select_machine(index - 1)
            else:
                _select_machine(index - 1)
    )
    root.add_child(vehicle_menu)

    var enter_button := Button.new()
    enter_button.text = "ENTRAR / SAIR"
    enter_button.anchor_left = 1.0
    enter_button.anchor_top = 0.0
    enter_button.anchor_right = 1.0
    enter_button.anchor_bottom = 0.0
    enter_button.offset_left = -174
    enter_button.offset_top = 132
    enter_button.offset_right = -18
    enter_button.offset_bottom = 176
    enter_button.custom_minimum_size = Vector2(156, 44)
    enter_button.pressed.connect(_toggle_vehicle_entry)
    _style_hud_button(enter_button)
    root.add_child(enter_button)

    camera_button = Button.new()
    camera_button.text = "CÂMERA: CABINE" if camera_cockpit_view else ("CÂMERA: PRÓXIMA" if camera_close_view else "CÂMERA: EXTERNA")
    camera_button.anchor_left = 1.0
    camera_button.anchor_top = 0.0
    camera_button.anchor_right = 1.0
    camera_button.anchor_bottom = 0.0
    camera_button.offset_left = -174
    camera_button.offset_top = 180
    camera_button.offset_right = -18
    camera_button.offset_bottom = 222
    camera_button.custom_minimum_size = Vector2(156, 42)
    camera_button.pressed.connect(_toggle_camera_view)
    _style_hud_button(camera_button)
    root.add_child(camera_button)

    var settings_button := Button.new()
    settings_button.text = "⚙ CONFIG."
    settings_button.anchor_left = 1.0
    settings_button.anchor_top = 0.0
    settings_button.anchor_right = 1.0
    settings_button.anchor_bottom = 0.0
    settings_button.offset_left = -142
    settings_button.offset_top = 92
    settings_button.offset_right = -18
    settings_button.offset_bottom = 132
    settings_button.custom_minimum_size = Vector2(124, 40)
    settings_button.pressed.connect(_toggle_settings)
    _style_hud_button(settings_button)
    root.add_child(settings_button)
    _build_settings_panel(root)

    var map_button := Button.new()
    map_button.text = "MAPA"
    map_button.anchor_left = 1.0
    map_button.anchor_top = 0.0
    map_button.anchor_right = 1.0
    map_button.anchor_bottom = 0.0
    map_button.offset_left = -270
    map_button.offset_top = 92
    map_button.offset_right = -150
    map_button.offset_bottom = 132
    map_button.custom_minimum_size = Vector2(120, 40)
    map_button.pressed.connect(_toggle_world_map)
    _style_hud_button(map_button)
    root.add_child(map_button)

    var joystick := VirtualJoystick.new()
    joystick.name = "MoveJoystick"
    joystick.anchor_left = 0.0
    joystick.anchor_top = 1.0
    joystick.anchor_right = 0.0
    joystick.anchor_bottom = 1.0
    joystick.offset_left = 24
    joystick.offset_top = -196
    joystick.offset_right = 184
    joystick.offset_bottom = -36
    joystick.value_changed.connect(func(value: Vector2): walk_input = value * movement_sensitivity)
    root.add_child(joystick)
    movement_joystick = joystick

    drive_panel_hud = PanelContainer.new()
    drive_panel_hud.anchor_left = 1.0
    drive_panel_hud.anchor_top = 1.0
    drive_panel_hud.anchor_right = 1.0
    drive_panel_hud.anchor_bottom = 1.0
    drive_panel_hud.offset_left = -190
    drive_panel_hud.offset_top = -174
    drive_panel_hud.offset_right = -18
    drive_panel_hud.offset_bottom = -18
    drive_panel_hud.add_theme_stylebox_override("panel", _hud_panel_style())
    root.add_child(drive_panel_hud)
    var drive_grid := GridContainer.new()
    drive_grid.columns = 2
    drive_grid.add_theme_constant_override("h_separation", 6)
    drive_grid.add_theme_constant_override("v_separation", 6)
    drive_panel_hud.add_child(drive_grid)
    _add_hud_action(drive_grid, "ACELERAR", "accelerate")
    _add_hud_action(drive_grid, "RÉ", "reverse")
    _add_hud_action(drive_grid, "VIRAR ◀", "steer_left")
    _add_hud_action(drive_grid, "VIRAR ▶", "steer_right")
    _add_hud_action(drive_grid, "BUZINA", "horn")

    work_panel_hud = PanelContainer.new()
    work_panel_hud.anchor_left = 1.0
    work_panel_hud.anchor_top = 0.0
    work_panel_hud.anchor_right = 1.0
    work_panel_hud.anchor_bottom = 0.0
    work_panel_hud.offset_left = -190
    work_panel_hud.offset_top = 18
    work_panel_hud.offset_right = -18
    work_panel_hud.offset_bottom = 168
    work_panel_hud.add_theme_stylebox_override("panel", _hud_panel_style())
    root.add_child(work_panel_hud)
    work_grid_hud = GridContainer.new()
    work_grid_hud.columns = 2
    work_grid_hud.add_theme_constant_override("h_separation", 6)
    work_grid_hud.add_theme_constant_override("v_separation", 6)
    work_panel_hud.add_child(work_grid_hud)
    _add_hud_action(work_grid_hud, "BRAÇO ▲", "arm_raise")
    _add_hud_action(work_grid_hud, "BRAÇO ▼", "arm_lower")
    _add_hud_action(work_grid_hud, "CAÇAMBA +", "bucket_curl")
    _add_hud_action(work_grid_hud, "CAÇAMBA -", "bucket_open")
    _add_hud_action(work_grid_hud, "LANÇA PÁ ▲", "loader_raise")
    _add_hud_action(work_grid_hud, "LANÇA PÁ ▼", "loader_lower")
    _add_hud_action(work_grid_hud, "CAÇAMBA PÁ +", "loader_curl")
    _add_hud_action(work_grid_hud, "CAÇAMBA PÁ -", "loader_open")
    _add_hud_action(work_grid_hud, "LÂMINA ▲", "blade_raise")
    _add_hud_action(work_grid_hud, "LÂMINA ▼", "blade_lower")
    _add_hud_action(work_grid_hud, "NIVELADORA ▲", "grader_raise")
    _add_hud_action(work_grid_hud, "NIVELADORA ▼", "grader_lower")
    _add_hud_action(work_grid_hud, "RETRO ▲", "backhoe_raise")
    _add_hud_action(work_grid_hud, "RETRO ▼", "backhoe_lower")
    _add_hud_action(work_grid_hud, "RETRO FECHAR", "backhoe_curl")
    _add_hud_action(work_grid_hud, "RETRO ABRIR", "backhoe_open")

    task_panel_hud = HBoxContainer.new()
    task_panel_hud.anchor_left = 0.5
    task_panel_hud.anchor_top = 1.0
    task_panel_hud.anchor_right = 0.5
    task_panel_hud.anchor_bottom = 1.0
    task_panel_hud.offset_left = -190
    task_panel_hud.offset_top = -72
    task_panel_hud.offset_right = 190
    task_panel_hud.offset_bottom = -18
    task_panel_hud.add_theme_constant_override("separation", 6)
    root.add_child(task_panel_hud)
    _add_task_button(task_panel_hud, "ESCAVAR", _scoop_material)
    _add_task_button(task_panel_hud, "DESCARREGAR", _unload_truck_cargo)
    _add_task_button(task_panel_hud, "PÁ: RECOLHER", _loader_scoop)
    _add_task_button(task_panel_hud, "ÁGUA", _toggle_water_spray)
    _add_task_button(task_panel_hud, "ABASTECER", _refuel_active_vehicle)
    _add_task_button(task_panel_hud, "REVISAR", _repair_active_vehicle)

    retro_tasks_hud = HBoxContainer.new()
    retro_tasks_hud.anchor_left = 0.5
    retro_tasks_hud.anchor_top = 1.0
    retro_tasks_hud.anchor_right = 0.5
    retro_tasks_hud.anchor_bottom = 1.0
    retro_tasks_hud.offset_left = -190
    retro_tasks_hud.offset_top = -130
    retro_tasks_hud.offset_right = 190
    retro_tasks_hud.offset_bottom = -78
    root.add_child(retro_tasks_hud)
    _add_task_button(retro_tasks_hud, "RETRO: RECOLHER", _backhoe_scoop)
    _add_task_button(retro_tasks_hud, "RETRO: DESCARREGAR", _backhoe_dump)
    _add_task_button(retro_tasks_hud, "PÁ: DESCARREGAR", _loader_dump)
    _add_task_button(retro_tasks_hud, "DESCARREGAR NO CAMINHÃO", _unload_material)
    _add_task_button(retro_tasks_hud, "FORMAR ATERRO", _unload_truck_to_fill)
    _add_task_button(retro_tasks_hud, "NIVELAR ATERRO", _grade_fill_area)
    _build_main_menu(root)
    _build_world_map(root)

func _build_world_map(root: Control) -> void:
    world_map_overlay = ColorRect.new()
    world_map_overlay.name = "WorldMapOverlay"
    world_map_overlay.color = Color(0.015, 0.025, 0.035, 0.92)
    world_map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    world_map_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    world_map_overlay.visible = false
    root.add_child(world_map_overlay)
    var panel := PanelContainer.new()
    panel.anchor_left = 0.06
    panel.anchor_top = 0.08
    panel.anchor_right = 0.94
    panel.anchor_bottom = 0.92
    panel.add_theme_stylebox_override("panel", _hud_panel_style())
    world_map_overlay.add_child(panel)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 8)
    panel.add_child(layout)
    var header := HBoxContainer.new()
    layout.add_child(header)
    var title := Label.new()
    title.text = "MAPA DO MUNDO • 1,2 KM × 1,2 KM"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 17)
    title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.24))
    header.add_child(title)
    var close_button := Button.new()
    close_button.text = "FECHAR"
    close_button.custom_minimum_size = Vector2(94, 42)
    close_button.pressed.connect(_toggle_world_map)
    _style_hud_button(close_button)
    header.add_child(close_button)
    world_map_view = WorldMapView.new()
    world_map_view.name = "WorldMapDrawing"
    world_map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    world_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
    world_map_view.custom_minimum_size = Vector2(260, 280)
    layout.add_child(world_map_view)

func _toggle_world_map() -> void:
    if world_map_overlay == null:
        return
    world_map_overlay.visible = not world_map_overlay.visible
    if world_map_overlay.visible:
        _update_world_map(0.0)
        if settings_panel != null:
            settings_panel.visible = false
        if main_menu_overlay != null and main_menu_overlay.visible:
            world_map_overlay.visible = false

func _update_world_map(delta: float) -> void:
    if world_map_view == null or not world_map_overlay.visible:
        return
    world_map_clock += delta
    if world_map_clock < 0.25 and delta > 0.0:
        return
    world_map_clock = 0.0
    if on_foot and player != null:
        world_map_view.player_position = player.global_position
    elif active_machine != null:
        world_map_view.player_position = active_machine.global_position
    world_map_view.vehicle_positions.clear()
    var fleet: Array[Node3D] = [machine, excavator, truck, loader, service_truck, grader, roller, articulated_truck, backhoe]
    for vehicle_node in fleet:
        if vehicle_node != null and vehicle_node != active_machine:
            world_map_view.vehicle_positions.append(vehicle_node.global_position)
    world_map_view.queue_redraw()

func _save_game(show_feedback: bool = true) -> void:
    var config := ConfigFile.new()
    config.set_value("progress", "credits", credits)
    config.set_value("progress", "delivered", delivered)
    config.set_value("progress", "mission_deliveries", mission_deliveries)
    config.set_value("progress", "contract_stage", contract_stage)
    config.set_value("progress", "contract_progress", contract_progress)
    config.set_value("progress", "pile_remaining", pile_remaining)
    config.set_value("progress", "fill_deposit_units", fill_deposit_units)
    config.set_value("progress", "fill_grade_passes", fill_grade_passes)
    config.set_value("progress", "water_level", water_level)
    config.set_value("progress", "truck_load", truck.load_units if truck != null else 0)
    config.set_value("progress", "excavator_load", excavator.material_units if excavator != null else 0)
    config.set_value("progress", "loader_load", loader_bucket_units)
    config.set_value("progress", "backhoe_load", backhoe_load)
    config.set_value("settings", "graphics_preset", graphics_preset_index)
    config.set_value("settings", "camera_follow_speed", camera_follow_speed)
    config.set_value("settings", "movement_sensitivity", movement_sensitivity)
    config.set_value("settings", "camera_close_view", camera_close_view)
    config.set_value("settings", "camera_cockpit_view", camera_cockpit_view)
    var fleet: Array[Node3D] = [machine, excavator, truck, loader, service_truck, grader, roller, articulated_truck, backhoe]
    for i in range(fleet.size()):
        var vehicle_node := fleet[i]
        if vehicle_node == null:
            continue
        config.set_value("fleet", "position_%d" % i, vehicle_node.position)
        config.set_value("fleet", "rotation_%d" % i, vehicle_node.rotation.y)
        var key := vehicle_node.get_instance_id()
        config.set_value("fleet", "fuel_%d" % i, float(vehicle_fuel.get(key, 100.0)))
        config.set_value("fleet", "condition_%d" % i, float(vehicle_condition.get(key, 100.0)))
    var error := config.save("user://terra_machines_save.cfg")
    if error == OK:
        if show_feedback and save_status_label != null:
            save_status_label.text = "PROGRESSO SALVO • Créditos, máquinas, cargas e contratos guardados."
        elif show_feedback and mission_label != null:
            mission_label.text = "PROGRESSO SALVO COM SUCESSO"
    elif show_feedback and mission_label != null:
        mission_label.text = "ERRO AO SALVAR • Código %d" % error

func _load_game(show_feedback: bool = false) -> void:
    var config := ConfigFile.new()
    var error := config.load("user://terra_machines_save.cfg")
    if error != OK:
        if show_feedback and mission_label != null:
            mission_label.text = "NENHUM PROGRESSO SALVO ENCONTRADO"
        return
    credits = int(config.get_value("progress", "credits", credits))
    delivered = int(config.get_value("progress", "delivered", delivered))
    mission_deliveries = int(config.get_value("progress", "mission_deliveries", mission_deliveries))
    contract_stage = clampi(int(config.get_value("progress", "contract_stage", contract_stage)), 0, contract_targets.size())
    contract_progress = maxi(0, int(config.get_value("progress", "contract_progress", contract_progress)))
    pile_remaining = clampi(int(config.get_value("progress", "pile_remaining", pile_remaining)), 0, 20)
    fill_deposit_units = maxi(0, int(config.get_value("progress", "fill_deposit_units", fill_deposit_units)))
    fill_grade_passes = maxi(0, int(config.get_value("progress", "fill_grade_passes", fill_grade_passes)))
    _update_fill_deposit_visual()
    water_level = clampf(float(config.get_value("progress", "water_level", water_level)), 0.0, 100.0)
    if truck != null:
        truck.load_units = clampi(int(config.get_value("progress", "truck_load", truck.load_units)), 0, truck.capacity)
        truck.receive_material(0)
    if excavator != null:
        excavator.material_units = clampi(int(config.get_value("progress", "excavator_load", excavator.material_units)), 0, excavator.max_material)
        excavator._update_bucket_load_visual()
    loader_bucket_units = clampi(int(config.get_value("progress", "loader_load", loader_bucket_units)), 0, 8)
    backhoe_load = clampi(int(config.get_value("progress", "backhoe_load", backhoe_load)), 0, 6)
    if loader_bucket_fill != null:
        loader_bucket_fill.visible = loader_bucket_units > 0
        loader_bucket_fill.scale.y = 1.0 + float(loader_bucket_units) * 0.18
    if backhoe_fill != null:
        backhoe_fill.visible = backhoe_load > 0
        backhoe_fill.scale.y = 1.0 + float(backhoe_load) * 0.12
    if material_pile != null:
        var ratio := float(pile_remaining) / 20.0
        material_pile.scale.y = maxf(ratio, 0.04)
        material_pile.position.y = 1.2 * material_pile.scale.y
        material_pile.visible = pile_remaining > 0
    var fleet: Array[Node3D] = [machine, excavator, truck, loader, service_truck, grader, roller, articulated_truck, backhoe]
    for i in range(fleet.size()):
        var vehicle_node := fleet[i]
        if vehicle_node == null:
            continue
        vehicle_node.position = config.get_value("fleet", "position_%d" % i, vehicle_node.position)
        vehicle_node.rotation.y = float(config.get_value("fleet", "rotation_%d" % i, vehicle_node.rotation.y))
        var key := vehicle_node.get_instance_id()
        vehicle_fuel[key] = clampf(float(config.get_value("fleet", "fuel_%d" % i, 100.0)), 0.0, 100.0)
        vehicle_condition[key] = clampf(float(config.get_value("fleet", "condition_%d" % i, 100.0)), 0.0, 100.0)
    graphics_preset_index = clampi(int(config.get_value("settings", "graphics_preset", graphics_preset_index)), 0, 2)
    camera_follow_speed = clampf(float(config.get_value("settings", "camera_follow_speed", camera_follow_speed)), 2.0, 10.0)
    movement_sensitivity = clampf(float(config.get_value("settings", "movement_sensitivity", movement_sensitivity)), 0.5, 1.8)
    camera_close_view = bool(config.get_value("settings", "camera_close_view", camera_close_view))
    camera_cockpit_view = bool(config.get_value("settings", "camera_cockpit_view", camera_cockpit_view))
    _apply_graphics_preset(graphics_preset_index)
    if camera_button != null:
        camera_button.text = "CÂMERA: CABINE" if camera_cockpit_view else ("CÂMERA: PRÓXIMA" if camera_close_view else "CÂMERA: EXTERNA")
    if show_feedback and mission_label != null:
        mission_label.text = "PROGRESSO CARREGADO • $%d • %d entregas" % [credits, mission_deliveries]

func _build_main_menu(root: Control) -> void:
    main_menu_overlay = ColorRect.new()
    main_menu_overlay.name = "MainMenuOverlay"
    main_menu_overlay.color = Color(0.012, 0.025, 0.04, 0.94)
    main_menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    main_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    main_menu_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
    root.add_child(main_menu_overlay)
    var menu_panel := PanelContainer.new()
    menu_panel.anchor_left = 0.1
    menu_panel.anchor_top = 0.18
    menu_panel.anchor_right = 0.9
    menu_panel.anchor_bottom = 0.82
    menu_panel.add_theme_stylebox_override("panel", _hud_panel_style())
    main_menu_overlay.add_child(menu_panel)
    var layout := VBoxContainer.new()
    layout.alignment = BoxContainer.ALIGNMENT_CENTER
    layout.add_theme_constant_override("separation", 16)
    menu_panel.add_child(layout)
    var title := Label.new()
    title.text = "TERRA MACHINES 3D"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    title.add_theme_color_override("font_color", Color(1.0, 0.76, 0.22))
    layout.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "CONSTRUA • OPERE • TRANSFORME O TERRENO"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    subtitle.add_theme_font_size_override("font_size", 13)
    subtitle.add_theme_color_override("font_color", Color(0.78, 0.86, 0.93))
    layout.add_child(subtitle)
    var start := Button.new()
    start.text = "JOGAR"
    start.custom_minimum_size = Vector2(0, 58)
    start.add_theme_font_size_override("font_size", 20)
    start.pressed.connect(func(): main_menu_overlay.visible = false)
    layout.add_child(start)
    var menu_settings := Button.new()
    menu_settings.text = "CONFIGURAÇÕES"
    menu_settings.custom_minimum_size = Vector2(0, 48)
    menu_settings.pressed.connect(func():
        main_menu_overlay.visible = false
        _toggle_settings()
    )
    layout.add_child(menu_settings)
    var footer := Label.new()
    footer.text = "MODO LIVRE • CANTEIRO DE OBRAS"
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    footer.add_theme_font_size_override("font_size", 11)
    footer.add_theme_color_override("font_color", Color(0.62, 0.71, 0.78))
    layout.add_child(footer)

func _build_settings_panel(root: Control) -> void:
    settings_overlay = ColorRect.new()
    settings_overlay.color = Color(0.008, 0.018, 0.03, 0.78)
    settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    settings_overlay.visible = false
    root.add_child(settings_overlay)

    settings_panel = PanelContainer.new()
    settings_panel.anchor_left = 0.04
    settings_panel.anchor_top = 0.08
    settings_panel.anchor_right = 0.96
    settings_panel.anchor_bottom = 0.92
    settings_panel.offset_left = 0
    settings_panel.offset_top = 0
    settings_panel.offset_right = 0
    settings_panel.offset_bottom = 0
    settings_panel.custom_minimum_size = Vector2(0, 0)
    settings_panel.add_theme_stylebox_override("panel", _hud_panel_style())
    settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
    settings_panel.visible = false
    root.add_child(settings_panel)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 12)
    settings_panel.add_child(content)

    var heading := Label.new()
    heading.text = "CONFIGURAÇÕES"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 22)
    heading.add_theme_color_override("font_color", Color(1.0, 0.78, 0.24))
    content.add_child(heading)

    var preset_label := Label.new()
    preset_label.text = "Qualidade gráfica"
    content.add_child(preset_label)
    var preset_picker := OptionButton.new()
    preset_picker.add_item("Econômico • melhor desempenho", 0)
    preset_picker.add_item("Equilibrado • recomendado", 1)
    preset_picker.add_item("Alto • melhor qualidade", 2)
    preset_picker.select(graphics_preset_index)
    preset_picker.item_selected.connect(_apply_graphics_preset)
    content.add_child(preset_picker)

    var camera_speed_label := Label.new()
    camera_speed_label.text = "Velocidade de acompanhamento da câmera"
    content.add_child(camera_speed_label)
    var camera_speed_slider := HSlider.new()
    camera_speed_slider.min_value = 2.0
    camera_speed_slider.max_value = 10.0
    camera_speed_slider.step = 0.5
    camera_speed_slider.value = camera_follow_speed
    camera_speed_slider.custom_minimum_size = Vector2(0, 30)
    camera_speed_slider.value_changed.connect(func(value: float): camera_follow_speed = value)
    content.add_child(camera_speed_slider)

    var movement_label := Label.new()
    movement_label.text = "Sensibilidade do joystick de caminhada"
    content.add_child(movement_label)
    var movement_slider := HSlider.new()
    movement_slider.min_value = 0.5
    movement_slider.max_value = 1.8
    movement_slider.step = 0.05
    movement_slider.value = movement_sensitivity
    movement_slider.custom_minimum_size = Vector2(0, 30)
    movement_slider.value_changed.connect(func(value: float): movement_sensitivity = value)
    content.add_child(movement_slider)

    var volume_label := Label.new()
    volume_label.text = "Volume geral"
    content.add_child(volume_label)
    var volume_slider := HSlider.new()
    volume_slider.min_value = 0.0
    volume_slider.max_value = 100.0
    volume_slider.step = 1.0
    volume_slider.value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))) * 100.0
    volume_slider.custom_minimum_size = Vector2(0, 30)
    volume_slider.value_changed.connect(func(value: float):
        var bus := AudioServer.get_bus_index("Master")
        AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value / 100.0, 0.0001)))
    )
    content.add_child(volume_slider)

    var shadows := CheckButton.new()
    shadows.text = "Sombras dinâmicas"
    shadows.button_pressed = world_sun.shadow_enabled if world_sun != null else false
    shadows.toggled.connect(func(enabled: bool):
        if world_sun != null:
            world_sun.shadow_enabled = enabled
    )
    content.add_child(shadows)

    var fog := CheckButton.new()
    fog.text = "Névoa e distância do cenário"
    fog.button_pressed = world_environment.environment.fog_enabled if world_environment != null else true
    fog.toggled.connect(func(enabled: bool):
        if world_environment != null:
            world_environment.environment.fog_enabled = enabled
    )
    content.add_child(fog)

    var save_button := Button.new()
    save_button.text = "SALVAR PROGRESSO"
    save_button.custom_minimum_size = Vector2(0, 44)
    save_button.pressed.connect(func(): _save_game(true))
    content.add_child(save_button)

    var load_button := Button.new()
    load_button.text = "CARREGAR PROGRESSO SALVO"
    load_button.custom_minimum_size = Vector2(0, 44)
    load_button.pressed.connect(func(): _load_game(true))
    content.add_child(load_button)

    save_status_label = Label.new()
    save_status_label.text = "Progresso salvo automaticamente a cada 25 segundos."
    save_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    save_status_label.add_theme_font_size_override("font_size", 11)
    content.add_child(save_status_label)

    var note := Label.new()
    note.text = "As opções gráficas ajudam a ajustar o desempenho do celular."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_font_size_override("font_size", 12)
    note.add_theme_color_override("font_color", Color(0.78, 0.83, 0.88))
    content.add_child(note)

    var resume := Button.new()
    resume.text = "VOLTAR AO JOGO"
    resume.custom_minimum_size = Vector2(0, 48)
    resume.pressed.connect(_toggle_settings)
    content.add_child(resume)

func _apply_graphics_preset(index: int) -> void:
    graphics_preset_index = clampi(index, 0, 2)
    var viewport := get_viewport()
    match graphics_preset_index:
        0:
            viewport.scaling_3d_scale = 0.72
            viewport.msaa_3d = Viewport.MSAA_DISABLED
            if world_sun != null:
                world_sun.shadow_enabled = false
            if world_environment != null:
                world_environment.environment.fog_enabled = false
        1:
            viewport.scaling_3d_scale = 0.85
            viewport.msaa_3d = Viewport.MSAA_2X
            if world_sun != null:
                world_sun.shadow_enabled = true
            if world_environment != null:
                world_environment.environment.fog_enabled = true
        2:
            viewport.scaling_3d_scale = 1.0
            viewport.msaa_3d = Viewport.MSAA_4X
            if world_sun != null:
                world_sun.shadow_enabled = true
            if world_environment != null:
                world_environment.environment.fog_enabled = true

func _toggle_settings() -> void:
    settings_open = not settings_open
    if settings_overlay != null:
        settings_overlay.visible = settings_open
    if settings_panel != null:
        settings_panel.visible = settings_open
    if settings_open:
        walk_input = Vector2.ZERO
        throttle_value = 0.0
        steering_value = 0.0
        arm_axis = 0.0
        bucket_axis = 0.0
        get_tree().paused = true
    else:
        get_tree().paused = false

func _hud_panel_style() -> StyleBox:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.055, 0.075, 0.82)
    style.border_color = Color(0.95, 0.68, 0.16, 0.75)
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style

func _style_hud_button(button: Button) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.045, 0.075, 0.095, 0.94)
    normal.border_color = Color(0.88, 0.62, 0.18, 0.9)
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(9)
    normal.content_margin_left = 7
    normal.content_margin_right = 7
    normal.content_margin_top = 5
    normal.content_margin_bottom = 5
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color(0.12, 0.17, 0.19, 0.98)
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color(0.28, 0.19, 0.07, 1.0)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("focus", hover)
    button.add_theme_color_override("font_color", Color(0.94, 0.96, 0.98))
    button.add_theme_color_override("font_hover_color", Color(1.0, 0.82, 0.35))
    button.add_theme_font_size_override("font_size", 12)

func _update_contextual_hud() -> void:
    if drive_panel_hud == null or work_panel_hud == null:
        return
    drive_panel_hud.visible = not on_foot
    if movement_joystick != null:
        movement_joystick.visible = on_foot
    var has_work_controls := false
    for control in work_grid_hud.get_children():
        if not control is Button:
            continue
        var action := str(control.get_meta("vehicle_action", ""))
        var available := false
        match action:
            "arm_raise", "arm_lower", "bucket_curl", "bucket_open":
                available = active_machine == excavator
            "loader_raise", "loader_lower", "loader_curl", "loader_open":
                available = active_machine == loader
            "blade_raise", "blade_lower":
                available = active_machine == machine
            "grader_raise", "grader_lower":
                available = active_machine == grader
            "backhoe_raise", "backhoe_lower", "backhoe_curl", "backhoe_open":
                available = active_machine == backhoe
        control.visible = not on_foot and available
        has_work_controls = has_work_controls or control.visible
    work_panel_hud.visible = has_work_controls
    var task_visible := false
    for control in task_panel_hud.get_children():
        var caption := str(control.get_meta("task_caption", ""))
        var available := false
        match caption:
            "ESCAVAR":
                available = active_machine == excavator
            "DESCARREGAR":
                available = active_machine == truck
            "PÁ: RECOLHER":
                available = active_machine == loader
            "ÁGUA":
                available = active_machine == service_truck
            "ABASTECER", "REVISAR":
                available = active_machine != null
        control.visible = not on_foot and available
        task_visible = task_visible or control.visible
    task_panel_hud.visible = task_visible
    var retro_visible := false
    for control in retro_tasks_hud.get_children():
        var caption := str(control.get_meta("task_caption", ""))
        var available := false
        if caption == "RETRO: RECOLHER" or caption == "RETRO: DESCARREGAR":
            available = active_machine == backhoe
        elif caption == "PÁ: DESCARREGAR":
            available = active_machine == loader
        elif caption == "FORMAR ATERRO":
            available = active_machine == truck
        elif caption == "NIVELAR ATERRO":
            available = active_machine == machine or active_machine == grader
        elif caption == "DESCARREGAR NO CAMINHÃO":
            available = active_machine == excavator
        control.visible = not on_foot and available
        retro_visible = retro_visible or control.visible
    retro_tasks_hud.visible = retro_visible

func _add_hud_action(parent: GridContainer, caption: String, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(78, 42)
    _style_hud_button(button)
    button.set_meta("vehicle_action", action)
    button.button_down.connect(func(): _set_action(action, true))
    button.button_up.connect(func(): _set_action(action, false))
    parent.add_child(button)

func _add_task_button(parent: HBoxContainer, caption: String, callback: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.custom_minimum_size = Vector2(0, 46)
    button.add_theme_font_size_override("font_size", 12)
    _style_hud_button(button)
    button.pressed.connect(callback)
    button.set_meta("task_caption", caption)
    parent.add_child(button)

func _add_control_button(caption: String, offset: Vector2, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(78, 52)
    button.anchor_left = 1.0
    button.anchor_right = 1.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.set_meta("vehicle_action", action)
    button.button_down.connect(func(): _set_action(action, true))
    button.button_up.connect(func(): _set_action(action, false))
    hud.add_child(button)

func _set_action(action: String, pressed: bool) -> void:
    match action:
        "accelerate": throttle_value = 1.0 if pressed else 0.0
        "reverse": throttle_value = -1.0 if pressed else 0.0
        "steer_left": steering_value = -1.0 if pressed else 0.0
        "steer_right": steering_value = 1.0 if pressed else 0.0
        "horn":
            if machine_audio != null:
                machine_audio.set_horn(pressed and not on_foot)
        "arm_raise": arm_axis = -1.0 if pressed else 0.0
        "arm_lower": arm_axis = 1.0 if pressed else 0.0
        "bucket_curl": bucket_axis = 1.0 if pressed else 0.0
        "bucket_open": bucket_axis = -1.0 if pressed else 0.0
        "blade_raise": blade_axis = -1.0 if pressed else 0.0
        "blade_lower": blade_axis = 1.0 if pressed else 0.0
        "grader_raise": grader_blade_axis = -1.0 if pressed else 0.0
        "grader_lower": grader_blade_axis = 1.0 if pressed else 0.0
        "loader_raise": loader_boom_axis = -1.0 if pressed else 0.0
        "loader_lower": loader_boom_axis = 1.0 if pressed else 0.0
        "loader_curl": loader_bucket_axis = 1.0 if pressed else 0.0
        "loader_open": loader_bucket_axis = -1.0 if pressed else 0.0
        "backhoe_raise": backhoe_boom_axis = -1.0 if pressed else 0.0
        "backhoe_lower": backhoe_boom_axis = 1.0 if pressed else 0.0
        "backhoe_curl": backhoe_bucket_axis = 1.0 if pressed else 0.0
        "backhoe_open": backhoe_bucket_axis = -1.0 if pressed else 0.0
        "walk_forward": walk_input.y = -1.0 if pressed else 0.0
        "walk_back": walk_input.y = 1.0 if pressed else 0.0
        "walk_left": walk_input.x = -1.0 if pressed else 0.0
        "walk_right": walk_input.x = 1.0 if pressed else 0.0

func _refuel_active_vehicle() -> void:
    if on_foot or active_machine == null:
        mission_label.text = "Entre em uma máquina para abastecer"
        return
    var pump := Vector3(-17.0, 0.0, -8.0)
    if active_machine.global_position.distance_to(pump) > 7.0:
        mission_label.text = "ABASTECIMENTO • Aproxime-se do tanque amarelo na oficina"
        return
    var key := active_machine.get_instance_id()
    var current := float(vehicle_fuel.get(key, 100.0))
    var needed := 100.0 - current
    if needed <= 0.5:
        mission_label.text = "TANQUE CHEIO • Não é necessário abastecer"
        return
    var cost := int(ceil(needed * 2.0))
    if credits < cost:
        mission_label.text = "CRÉDITOS INSUFICIENTES • Necessário: $%d" % cost
        return
    credits -= cost
    vehicle_fuel[key] = 100.0
    mission_label.text = "ABASTECIMENTO CONCLUÍDO • -$%d | Saldo: $%d" % [cost, credits]

func _repair_active_vehicle() -> void:
    if on_foot or active_machine == null:
        mission_label.text = "Entre em uma máquina para fazer a manutenção"
        return
    var workshop := Vector3(20.0, 0.0, -29.0)
    if active_machine.global_position.distance_to(workshop) > 8.0:
        mission_label.text = "OFICINA • Leve a máquina até a bancada de manutenção"
        return
    var key := active_machine.get_instance_id()
    var current := float(vehicle_condition.get(key, 100.0))
    if current >= 99.5:
        mission_label.text = "MÁQUINA EM ÓTIMO ESTADO • Revisão desnecessária"
        return
    var cost := int(ceil((100.0 - current) * 3.0))
    if credits < cost:
        mission_label.text = "CRÉDITOS INSUFICIENTES • Revisão custa $%d" % cost
        return
    credits -= cost
    vehicle_condition[key] = 100.0
    mission_label.text = "MANUTENÇÃO CONCLUÍDA • -$%d | Máquina restaurada" % cost

func _update_vehicle_telemetry(delta: float, drive: float) -> void:
    if telemetry_label == null:
        return
    telemetry_clock += delta
    if telemetry_clock < 0.12:
        return
    telemetry_clock = 0.0
    if on_foot or active_machine == null:
        telemetry_label.text = "A PÉ  •  ENTRE EM UMA MÁQUINA PARA VER OS INSTRUMENTOS"
        return
    var speed_kmh := absf(drive) * 32.0
    var rpm := 720 + int(absf(drive) * 1680.0)
    if active_machine == excavator:
        rpm += int(maxf(absf(arm_axis), absf(bucket_axis)) * 260.0)
    elif active_machine == loader:
        rpm += int(maxf(absf(loader_boom_axis), absf(loader_bucket_axis)) * 260.0)
    elif active_machine == backhoe:
        rpm += int(maxf(absf(backhoe_boom_axis), absf(backhoe_bucket_axis)) * 260.0)
    var gear := "R" if drive < -0.08 else ("N" if absf(drive) <= 0.08 else ("2" if speed_kmh > 18.0 else "1"))
    var detail := "MOTOR %d RPM  •  %s  •  %.0f KM/H" % [rpm, gear, speed_kmh]
    if active_machine == truck:
        detail += "  •  CARGA %d/%d" % [truck.load_units, truck.capacity]
    elif active_machine == service_truck:
        detail += "  •  ÁGUA %d%%" % int(water_level)
    elif active_machine == excavator:
        detail += "  •  CAÇAMBA %d/%d" % [excavator.material_units, excavator.max_material]
    elif active_machine == loader:
        detail += "  •  CAÇAMBA %d/8" % loader_bucket_units
    elif active_machine == backhoe:
        detail += "  •  CAÇAMBA %d/6" % backhoe_load
    var key := active_machine.get_instance_id()
    var fuel := float(vehicle_fuel.get(key, 100.0))
    var condition := float(vehicle_condition.get(key, 100.0))
    detail += "  •  COMB. %.0f%%  •  ESTADO %.0f%%  •  $%d" % [fuel, condition, credits]
    telemetry_label.text = detail

func _process(delta: float) -> void:
    save_clock += delta
    if save_clock >= 25.0:
        save_clock = 0.0
        _save_game(false)
    _update_contextual_hud()
    _update_climate(delta)
    _update_weather(delta)
    _update_world_map(delta)
    if vehicle_transitioning:
        _update_camera(delta)
        return
    if on_foot:
        _update_vehicle_telemetry(delta, 0.0)
    if on_foot:
        _update_fleet_lighting(delta, 0.0)
        _update_exhaust_effects(false, 0.0)
        machine_audio.set_engine_state(machine_mode, 0.0, player.global_position, false)
        _process_player_walk(delta)
        _update_camera(delta)
        return
    if active_machine == null:
        return
    var key_throttle := 0.0
    var key_steer := 0.0
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        key_throttle += 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        key_throttle -= 1.0
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        key_steer -= 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        key_steer += 1.0
    var drive := throttle_value if absf(throttle_value) > 0.01 else key_throttle
    var turn := steering_value if absf(steering_value) > 0.01 else key_steer
    var applied_drive := drive
    var applied_turn := turn
    var resource_key := active_machine.get_instance_id()
    var fuel_now := float(vehicle_fuel.get(resource_key, 100.0))
    var condition_now := float(vehicle_condition.get(resource_key, 100.0))
    if fuel_now <= 0.0:
        applied_drive *= 0.38
        mission_label.text = "SEM COMBUSTÍVEL • Vá até o tanque de abastecimento"
    elif condition_now < 25.0:
        applied_drive *= 0.68
        mission_label.text = "MÁQUINA COM DEFEITO • Faça a manutenção na oficina"
    if _is_in_mud(active_machine.global_position):
        applied_drive *= lerpf(0.42, 0.22, ground_wetness)
        mission_label.text = "ATOLHEIRO • Rodas perdendo tração, recue devagar"
    var blade_input := blade_axis
    if absf(blade_input) < 0.01:
        if Input.is_key_pressed(KEY_Q):
            blade_input = -1.0
        elif Input.is_key_pressed(KEY_E):
            blade_input = 1.0
    if active_machine == machine:
        smoothed_aux_drive = move_toward(smoothed_aux_drive, 0.0, delta * 3.5)
        smoothed_aux_turn = move_toward(smoothed_aux_turn, 0.0, delta * 4.0)
        machine.throttle = applied_drive
        machine.steering = turn
    else:
        smoothed_aux_drive = move_toward(smoothed_aux_drive, drive, delta * (1.8 if absf(drive) > 0.01 else 2.8))
        smoothed_aux_turn = move_toward(smoothed_aux_turn, turn, delta * (3.0 if absf(turn) > 0.01 else 4.5))
        applied_drive = smoothed_aux_drive
        applied_turn = smoothed_aux_turn
        if active_machine != excavator:
            active_machine.rotate_y(-applied_turn * 1.15 * delta * (1.0 if applied_drive >= 0.0 else -1.0))
        active_machine.translate(Vector3(0, 0, -applied_drive * 7.0 * delta))
    var hydraulic_activity := 0.0
    if active_machine == excavator:
        hydraulic_activity = maxf(absf(arm_axis), absf(bucket_axis))
    elif active_machine == loader:
        hydraulic_activity = maxf(absf(loader_boom_axis), absf(loader_bucket_axis))
    elif active_machine == backhoe:
        hydraulic_activity = maxf(absf(backhoe_boom_axis), absf(backhoe_bucket_axis))
    _update_vehicle_telemetry(delta, applied_drive)
    machine_audio.set_engine_state(machine_mode, applied_drive, active_machine.global_position, true)
    _update_fleet_lighting(delta, applied_turn)
    _update_exhaust_effects(true, applied_drive)
    var fuel_use := delta * (0.004 + absf(applied_drive) * 0.052 + hydraulic_activity * 0.018)
    vehicle_fuel[resource_key] = maxf(0.0, fuel_now - fuel_use)
    var wear := delta * (absf(applied_drive) * 0.0018 + hydraulic_activity * 0.0012)
    if _is_in_mud(active_machine.global_position):
        wear += delta * 0.0015
    vehicle_condition[resource_key] = maxf(0.0, condition_now - wear)
    if hydraulic_activity > 0.05:
        machine_audio.play_hydraulic()
    _animate_loader_tools(delta)
    _animate_backhoe(delta)
    _animate_grader_and_roller(delta, applied_drive)
    _animate_fleet_steering(delta, applied_turn)
    if active_machine == service_truck and water_spraying and water_level > 0.0:
        water_particles.emitting = true
        water_level = maxf(0.0, water_level - delta * 2.2)
        if absf(applied_drive) > 0.08:
            water_timer += delta
            if water_timer >= 0.65:
                water_timer = 0.0
                _leave_wet_patch()
    else:
        water_particles.emitting = false
    if water_level <= 0.0:
        water_spraying = false
    for emitter_index in range(machine_dust_emitters.size()):
        var emitter: CPUParticles3D = machine_dust_emitters[emitter_index]
        emitter.emitting = emitter_index == machine_mode and absf(applied_drive) > 0.22
    if active_machine == truck:
        truck.animate_drive(applied_drive, applied_turn, delta)
    elif active_machine == excavator:
        excavator.animate_drive(applied_drive, delta)
    elif active_machine == machine:
        _animate_dozer_tracks(applied_drive, delta)
        _animate_dozer_blade(blade_input, applied_drive, delta)
    if active_machine != machine:
        _animate_dozer_blade(0.0, 0.0, delta)
    excavator.cab_turn_input = applied_turn if active_machine == excavator else 0.0
    excavator.boom_input = arm_axis if active_machine == excavator else 0.0
    excavator.bucket_input = bucket_axis if active_machine == excavator else 0.0
    if active_machine != backhoe:
        backhoe_boom_axis = 0.0
        backhoe_bucket_axis = 0.0
    _update_camera(delta)
    if absf(applied_drive) > 0.12:
        track_timer += delta
        if track_timer >= 0.18:
            track_timer = 0.0
            _leave_tracks()
    else:
        track_timer = 0.0
    var active_names := ["TRATOR DE ESTEIRA", "ESCAVADEIRA", "CAMINHÃO BASCULANTE", "PÁ-CARREGADEIRA", "CAMINHÃO-PIPA", "MOTONIVELADORA", "ROLO COMPACTADOR", "CAMINHÃO ARTICULADO", "RETROESCAVADEIRA"]
    var active_name: String = active_names[clampi(machine_mode, 0, active_names.size() - 1)]
    status_label.text = "%s | Escavadeira: %d/%d | Caminhão: %d/%d | $%d" % [active_name, excavator.material_units, excavator.max_material, truck.load_units, truck.capacity, credits]
    if contract_stage < contract_targets.size():
        var target := contract_targets[contract_stage]
        mission_label.text = "CONTRATO %d/3 • Entregue %d/%d unidades no estoque • Bônus: $%d" % [contract_stage + 1, contract_progress, target, contract_bonuses[contract_stage]]
    else:
        mission_label.text = "CONTRATOS CONCLUÍDOS • MODO LIVRE • Continue operando e ganhando por entrega"


func _animate_grader_and_roller(delta: float, drive: float) -> void:
    if grader_blade != null:
        var grader_target := 0.0
        if active_machine == grader:
            grader_target = 0.20 if grader_blade_axis > 0.1 else (-0.14 if grader_blade_axis < -0.1 else 0.0)
        grader_blade.rotation.x = move_toward(grader_blade.rotation.x, grader_target, delta * 0.8)
    if roller_drum != null and active_machine == roller and absf(drive) > 0.04:
        roller_drum.rotate_object_local(Vector3.RIGHT, -drive * delta * 3.2)
        roller_compaction_timer += delta
        if roller_compaction_timer >= 0.32:
            roller_compaction_timer = 0.0
            _leave_compaction_mark()
    else:
        roller_compaction_timer = 0.0
    if active_machine == grader and grader_blade != null and grader_blade.rotation.x > 0.12 and absf(drive) > 0.12:
        grader_grade_timer += delta
        if grader_grade_timer >= 0.38:
            grader_grade_timer = 0.0
            _leave_grader_grade_mark()
    else:
        grader_grade_timer = 0.0
    fleet_wheel_clock += delta
    for index in range(fleet_wheels.size()):
        var wheel := fleet_wheels[index]
        if not is_instance_valid(wheel):
            continue
        if wheel.get_parent() == grader or wheel.get_parent() == roller or wheel.get_parent() == articulated_truck or wheel.get_parent() == loader or wheel.get_parent() == service_truck or wheel.get_parent() == backhoe:
            if absf(drive) > 0.025 and active_machine == wheel.get_parent():
                wheel.rotate_object_local(Vector3.RIGHT, -drive * delta * 4.2)
                var home_y := float(fleet_wheel_home_y.get(wheel.get_instance_id(), wheel.position.y))
                wheel.position.y = home_y + sin(fleet_wheel_clock * 13.0 + float(index)) * 0.018
            else:
                wheel.position.y = move_toward(wheel.position.y, float(fleet_wheel_home_y.get(wheel.get_instance_id(), wheel.position.y)), delta * 0.08)

func _animate_fleet_steering(delta: float, steering: float) -> void:
    for i in range(fleet_steering_wheels.size()):
        var wheel := fleet_steering_wheels[i]
        if not is_instance_valid(wheel):
            continue
        var rest: Vector3 = fleet_steering_home[i]
        var target := rest + Vector3(0, 0, -steering * 0.72)
        wheel.rotation = wheel.rotation.lerp(target, clampf(delta * 7.0, 0.0, 1.0))

func _leave_grader_grade_mark() -> void:
    if grader == null:
        return
    var mark := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.8, 0.012, 1.25)
    mark.mesh = mesh
    mark.global_position = grader.global_position + grader.global_transform.basis.z * 1.9 + Vector3(0, 0.009, 0)
    mark.global_rotation.y = grader.global_rotation.y
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.39, 0.30, 0.21, 0.94)
    mat.roughness = 1.0
    mark.material_override = mat
    add_child(mark)
    track_marks.append(mark)
    while track_marks.size() > 160:
        var oldest: Node3D = track_marks.pop_front()
        oldest.queue_free()

func _leave_compaction_mark() -> void:
    if roller == null:
        return
    var mark := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(1.55, 0.018, 1.05)
    mark.mesh = mesh
    mark.global_position = roller.global_position + roller.global_transform.basis.z * 1.9 + Vector3(0, 0.012, 0)
    mark.global_rotation.y = roller.global_rotation.y
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.34, 0.29, 0.22, 0.9)
    mat.roughness = 1.0
    mark.material_override = mat
    add_child(mark)
    track_marks.append(mark)
    while track_marks.size() > 160:
        var oldest: Node3D = track_marks.pop_front()
        oldest.queue_free()

func _animate_loader_tools(delta: float) -> void:
    if loader_boom == null:
        return
    var boom_target := -0.55 if active_machine == loader and loader_boom_axis < -0.1 else (0.18 if active_machine == loader and loader_boom_axis > 0.1 else 0.0)
    var bucket_target := -0.55 if active_machine == loader and loader_bucket_axis > 0.1 else (0.45 if active_machine == loader and loader_bucket_axis < -0.1 else 0.0)
    loader_boom.rotation.x = move_toward(loader_boom.rotation.x, boom_target, delta * 0.85)
    loader_bucket.rotation.x = move_toward(loader_bucket.rotation.x, bucket_target, delta * 1.15)

func _loader_scoop() -> void:
    if active_machine != loader:
        mission_label.text = "Entre na PÁ-CARREGADEIRA para recolher material"
        return
    if loader.global_position.distance_to(Vector3(16, 0, 14)) > 13.0:
        mission_label.text = "Aproxime a pá-carregadeira da pilha de terra"
        return
    if loader_bucket_units >= 8:
        mission_label.text = "CAÇAMBA DA PÁ CHEIA • Descarregue no caminhão"
        return
    if pile_remaining <= 0:
        mission_label.text = "A pilha de material acabou"
        return
    var collected := mini(2, mini(8 - loader_bucket_units, pile_remaining))
    loader_bucket_units += collected
    pile_remaining = maxi(pile_remaining - collected, 0)
    _deform_soil_at(Vector3(16, 0, 14), collected)
    loader_bucket_fill.visible = loader_bucket_units > 0
    loader_bucket_fill.scale.y = 1.0 + float(loader_bucket_units) * 0.18
    var ratio := float(pile_remaining) / 20.0
    material_pile.scale.y = maxf(ratio, 0.04)
    material_pile.position.y = 1.2 * material_pile.scale.y
    material_pile.visible = pile_remaining > 0
    _add_pile_surface_scar()
    mission_label.text = "PÁ-CARREGADEIRA: %d/8 unidades na caçamba" % loader_bucket_units

func _loader_dump() -> void:
    if active_machine != loader:
        mission_label.text = "Entre na PÁ-CARREGADEIRA para descarregar"
        return
    if loader_bucket_units <= 0:
        mission_label.text = "A caçamba da pá está vazia"
        return
    if loader.global_position.distance_to(truck.global_position) > 9.0:
        mission_label.text = "Aproxime a pá-carregadeira do caminhão basculante"
        return
    var accepted := truck.receive_material(loader_bucket_units)
    loader_bucket_units -= accepted
    loader_bucket_fill.visible = loader_bucket_units > 0
    loader_bucket_fill.scale.y = 1.0 + float(loader_bucket_units) * 0.18
    if accepted > 0:
        machine_audio.play_load()
    mission_label.text = "PÁ-CARREGADEIRA descarregou %d unidades • restante %d" % [accepted, loader_bucket_units]

func _toggle_water_spray() -> void:
    if active_machine != service_truck:
        mission_label.text = "Entre no CAMINHÃO-PIPA para usar a água"
        return
    if water_level <= 0.0:
        mission_label.text = "TANQUE VAZIO • Reabastecimento ainda será implementado"
        return
    water_spraying = not water_spraying
    water_particles.emitting = water_spraying
    mission_label.text = "ASPERSÃO DE ÁGUA LIGADA • Tanque: %d%%" % int(water_level) if water_spraying else "ASPERSÃO DE ÁGUA DESLIGADA"

func _leave_wet_patch() -> void:
    if service_truck == null:
        return
    var patch := MeshInstance3D.new()
    var patch_mesh := SphereMesh.new()
    patch_mesh.radius = 0.8
    patch_mesh.height = 0.035
    patch.mesh = patch_mesh
    patch.scale = Vector3(1.7, 0.18, 0.8)
    var behind := service_truck.global_position + service_truck.global_transform.basis.z * 2.6
    patch.global_position = Vector3(behind.x, 0.018, behind.z)
    patch.global_rotation.y = service_truck.global_rotation.y
    var wet_mat := StandardMaterial3D.new()
    wet_mat.albedo_color = Color(0.16, 0.24, 0.25, 0.62)
    wet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    wet_mat.roughness = 0.28
    patch.material_override = wet_mat
    add_child(patch)
    wet_ground_marks.append(patch)
    while wet_ground_marks.size() > 36:
        var oldest: Node3D = wet_ground_marks.pop_front()
        oldest.queue_free()

func _process_player_walk(delta: float) -> void:
    var keyboard := Vector2.ZERO
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        keyboard.y -= 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        keyboard.y += 1.0
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        keyboard.x -= 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        keyboard.x += 1.0
    var direction_input := walk_input if walk_input.length() > 0.05 else keyboard
    if direction_input.length() > 1.0:
        direction_input = direction_input.normalized()
    var movement := player.global_transform.basis.x * direction_input.x - player.global_transform.basis.z * direction_input.y
    if movement.length() > 0.05:
        movement = movement.normalized()
        var walk_speed := 4.2 * clampf(direction_input.length(), 0.0, 1.0)
        player.velocity.x = movement.x * walk_speed
        player.velocity.z = movement.z * walk_speed
        player.rotation.y = lerp_angle(player.rotation.y, atan2(-movement.x, -movement.z), delta * 8.0)
    else:
        player.velocity.x = move_toward(player.velocity.x, 0.0, delta * 12.0)
        player.velocity.z = move_toward(player.velocity.z, 0.0, delta * 12.0)
    player.velocity.y = -0.2
    player.move_and_slide()
    _animate_player_rig(delta, direction_input.length() > 0.05)
    status_label.text = "A PÉ | Explorando o canteiro • $%d" % credits
    if vehicle_transitioning:
        return
    var nearest := _nearest_vehicle()
    if nearest != null and player.global_position.distance_to(nearest.global_position) < 4.2:
        mission_label.text = "VEÍCULO PRÓXIMO • Toque em ENTRAR / SAIR para operar"
    else:
        mission_label.text = "EXPLORAÇÃO • Caminhe pelo canteiro e visite as máquinas"

func _nearest_vehicle() -> Node3D:
    var vehicles: Array[Node3D] = [machine, excavator, truck, loader, service_truck, grader, roller, articulated_truck, backhoe]
    var nearest: Node3D
    var nearest_distance := 99999.0
    for vehicle_node in vehicles:
        var distance := player.global_position.distance_to(vehicle_node.global_position)
        if distance < nearest_distance:
            nearest_distance = distance
            nearest = vehicle_node
    return nearest

func _toggle_vehicle_entry() -> void:
    if vehicle_transitioning:
        return
    vehicle_transitioning = true
    walk_input = Vector2.ZERO
    player.velocity = Vector3.ZERO
    if on_foot:
        var nearest := _nearest_vehicle()
        if nearest == null or player.global_position.distance_to(nearest.global_position) > 4.2:
            vehicle_transitioning = false
            mission_label.text = "Aproxime-se de uma máquina para entrar"
            return
        if nearest == machine:
            _select_machine(0)
        elif nearest == excavator:
            _select_machine(1)
        elif nearest == truck:
            _select_machine(2)
        elif nearest == loader:
            _select_machine(3)
        elif nearest == service_truck:
            _select_machine(4)
        elif nearest == grader:
            _select_machine(5)
        elif nearest == roller:
            _select_machine(6)
        elif nearest == articulated_truck:
            _select_machine(7)
        elif nearest == backhoe:
            _select_machine(8)
        var entry_side := -1.0 if nearest == excavator or nearest == loader else 1.0
        var entry_offset := nearest.global_transform.basis.x * entry_side * 1.45 + nearest.global_transform.basis.z * 0.45
        var entry_target := nearest.global_position + entry_offset + Vector3(0, 0.08, 0)
        player.rotation.y = nearest.global_rotation.y + (PI * 0.5 * entry_side)
        var tween := create_tween()
        tween.set_trans(Tween.TRANS_CUBIC)
        tween.set_ease(Tween.EASE_OUT)
        tween.tween_property(player, "global_position", entry_target, 0.48)
        tween.tween_property(player_body, "scale", Vector3(0.82, 0.82, 0.82), 0.12)
        tween.tween_callback(func():
            player.visible = false
            player_body.scale = Vector3.ONE
            on_foot = false
            vehicle_transitioning = false
            mission_label.text = "CABINE OCUPADA • Dirija e toque novamente para sair"
        )
    else:
        if active_machine == null:
            vehicle_transitioning = false
            return
        var exit_offset := active_machine.global_transform.basis.x * 2.35 + active_machine.global_transform.basis.z * 0.4 + Vector3(0, 0.12, 0)
        var exit_target := active_machine.global_position + exit_offset
        player.global_position = active_machine.global_position + Vector3(0, 0.18, 0)
        player.rotation.y = active_machine.global_rotation.y
        player.visible = true
        player_body.scale = Vector3(0.78, 0.78, 0.78)
        var tween := create_tween()
        tween.set_trans(Tween.TRANS_BACK)
        tween.set_ease(Tween.EASE_OUT)
        tween.tween_property(player, "global_position", exit_target, 0.52)
        tween.parallel().tween_property(player_body, "scale", Vector3.ONE, 0.36)
        tween.tween_callback(func():
            player.velocity = Vector3.ZERO
            on_foot = true
            water_spraying = false
            water_particles.emitting = false
            backhoe_boom_axis = 0.0
            backhoe_bucket_axis = 0.0
            active_machine = null
            throttle_value = 0.0
            steering_value = 0.0
            smoothed_aux_drive = 0.0
            smoothed_aux_turn = 0.0
            vehicle_transitioning = false
            mission_label.text = "VOCÊ SAIU DO VEÍCULO • Explore o canteiro a pé"
        )
func _animate_dozer_blade(input_axis: float, drive: float, delta: float) -> void:
    if dozer_blade_pivot == null:
        return
    var target_angle := 0.0
    if input_axis < -0.1:
        target_angle = -0.18
    elif input_axis > 0.1:
        target_angle = 0.24
    dozer_blade_pivot.rotation.x = move_toward(dozer_blade_pivot.rotation.x, target_angle, delta * 1.15)
    var blade_is_lowered := dozer_blade_pivot.rotation.x > 0.16
    blade_scrape_emitter.emitting = blade_is_lowered and absf(drive) > 0.16
    if blade_is_lowered and absf(drive) > 0.18:
        blade_scrape_timer += delta
        if blade_scrape_timer >= 0.42:
            blade_scrape_timer = 0.0
            _leave_blade_scrape()
    else:
        blade_scrape_timer = 0.0

func _leave_blade_scrape() -> void:
    var scrape := MeshInstance3D.new()
    scrape.name = "FreshBladeScrape"
    var scrape_mesh := BoxMesh.new()
    scrape_mesh.size = Vector3(2.25, 0.025, 0.82)
    scrape.mesh = scrape_mesh
    var forward := -machine.global_transform.basis.z
    var blade_world := dozer_blade_pivot.global_position + forward * 0.42
    scrape.global_position = Vector3(blade_world.x, 0.025, blade_world.z)
    scrape.global_rotation.y = machine.global_rotation.y
    var scrape_material := StandardMaterial3D.new()
    scrape_material.albedo_color = Color(0.29, 0.205, 0.125, 0.92)
    scrape_material.roughness = 1.0
    scrape.material_override = scrape_material
    add_child(scrape)
    blade_scrape_marks.append(scrape)
    while blade_scrape_marks.size() > 48:
        var oldest: Node3D = blade_scrape_marks.pop_front()
        oldest.queue_free()

func _animate_dozer_tracks(drive: float, delta: float) -> void:
    var rotation_amount := -drive * 5.0 * delta
    for roller in dozer_rollers:
        roller.rotate_object_local(Vector3.RIGHT, rotation_amount)

func _leave_tracks() -> void:
    if active_machine == null:
        return
    var is_truck := active_machine == truck
    var spacing := 1.18 if is_truck else 1.55
    var length := 0.95 if is_truck else 1.35
    for side in [-1.0, 1.0]:
        var mark := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(0.24 if is_truck else 0.48, 0.025, length)
        mark.mesh = mesh
        mark.global_position = active_machine.global_position + active_machine.global_transform.basis.x * side * spacing + Vector3(0, 0.015, 0) + active_machine.global_transform.basis.z * 1.0
        mark.global_rotation.y = active_machine.global_rotation.y
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.16, 0.12, 0.085, 0.82)
        material.roughness = 1.0
        mark.material_override = material
        add_child(mark)
        track_marks.append(mark)
    while track_marks.size() > 160:
        var oldest: Node3D = track_marks.pop_front()
        oldest.queue_free()

func _select_machine(index: int) -> void:
    machine_mode = clampi(index, 0, 8)
    match machine_mode:
        0:
            active_machine = machine
            mission_label.text = "TRATOR SELECIONADO • Prepare-se para nivelar o terreno"
        1:
            active_machine = excavator
            mission_label.text = "ESCAVADEIRA SELECIONADA • Use os controles da lança"
        2:
            active_machine = truck
            mission_label.text = "CAMINHÃO SELECIONADO • Dirija até a área de carga"
        3:
            active_machine = loader
            mission_label.text = "PÁ-CARREGADEIRA SELECIONADA • Transporte material pelo canteiro"
        4:
            active_machine = service_truck
            mission_label.text = "CAMINHÃO-PIPA SELECIONADO • Explore o canteiro"
        5:
            active_machine = grader
            mission_label.text = "MOTONIVELADORA SELECIONADA • Prepare o acabamento do terreno"
        6:
            active_machine = roller
            mission_label.text = "ROLO COMPACTADOR SELECIONADO • Compacte as vias"
        7:
            active_machine = articulated_truck
            mission_label.text = "CAMINHÃO ARTICULADO SELECIONADO • Transporte cargas pesadas"
        8:
            active_machine = backhoe
            mission_label.text = "RETROESCAVADEIRA • Use a lança traseira para escavar e carregar"
    _update_camera(0.0)

func _toggle_camera_view() -> void:
    if not camera_close_view and not camera_cockpit_view:
        camera_close_view = true
        camera_cockpit_view = false
        camera_button.text = "CÂMERA: PRÓXIMA"
    elif camera_close_view:
        camera_close_view = false
        camera_cockpit_view = true
        camera_button.text = "CÂMERA: CABINE"
    else:
        camera_close_view = false
        camera_cockpit_view = false
        camera_button.text = "CÂMERA: EXTERNA"
    _update_camera(0.0)

func _update_camera(delta: float) -> void:
    if follow_camera == null:
        return
    var target: Vector3
    var desired: Vector3
    if on_foot and player != null:
        follow_camera.fov = 68.0
        target = player.global_position + Vector3(0, 1.35, 0)
        desired = player.global_position + player.global_transform.basis.z * 5.2 + Vector3(0, 2.8, 0)
    elif active_machine != null:
        if camera_cockpit_view:
            # Ponto de vista interno aproximado, alinhado à direção frontal da máquina.
            follow_camera.fov = 76.0
            desired = active_machine.to_global(Vector3(0, 2.05, 0.28))
            target = active_machine.to_global(Vector3(0, 2.0, -9.0))
        else:
            follow_camera.fov = 68.0
            target = active_machine.global_position + Vector3(0, 1.4, 0)
            desired = active_machine.global_position + active_machine.global_transform.basis.z * (5.4 if camera_close_view else 10.0) + Vector3(0, 2.6 if camera_close_view else 6.5, 0)
    else:
        return
    follow_camera.global_position = follow_camera.global_position.lerp(desired, clampf(delta * camera_follow_speed, 0.0, 1.0))
    follow_camera.look_at(target, Vector3.UP)


func _scoop_material() -> void:
    if active_machine != excavator:
        mission_label.text = "Selecione a ESCAVADEIRA para recolher material"
        return
    if excavator.global_position.distance_to(Vector3(16, 0, 14)) > 12.0:
        mission_label.text = "Aproxime a escavadeira da pilha de terra"
        return
    if pile_remaining <= 0:
        mission_label.text = "A pilha de material acabou. Continue com a carga disponível."
        return
    if excavator.scoop():
        pile_remaining -= 1
        _deform_soil_at(Vector3(16, 0, 14), 1)
        machine_audio.play_scoop()
        scoop_dust_emitter.restart()
        scoop_dust_emitter.emitting = true
        _add_excavation_footprint()
        var remaining_ratio := float(pile_remaining) / 20.0
        material_pile.scale.y = maxf(remaining_ratio, 0.04)
        material_pile.position.y = 1.2 * material_pile.scale.y
        material_pile.visible = pile_remaining > 0
        _add_pile_surface_scar()
        mission_label.text = "MATERIAL RECOLHIDO • Pilha restante: %d/20" % pile_remaining
    else:
        mission_label.text = "Abaixe a lança e feche a caçamba para recolher"

func _add_pile_surface_scar() -> void:
    if material_pile == null or not material_pile.visible:
        return
    # Marca rasa no topo visível, acompanhando a redução da pilha.
    var pile_top := material_pile.global_position.y + 1.2 * material_pile.scale.y
    var scar := MeshInstance3D.new()
    scar.name = "FreshPileScoopMark"
    var scar_mesh := SphereMesh.new()
    scar_mesh.radius = 0.78
    scar_mesh.height = 0.10
    scar.mesh = scar_mesh
    scar.scale = Vector3(1.15, 0.18, 0.72)
    var index := pile_scoop_marks.size()
    var angle := float(index) * 2.399
    var radius := 1.0 + float(index % 3) * 0.42
    scar.position = Vector3(16.0 + cos(angle) * radius, pile_top + 0.035, 14.0 + sin(angle) * radius)
    scar.rotation.y = angle
    var scar_material := StandardMaterial3D.new()
    scar_material.albedo_color = Color(0.24, 0.17, 0.105)
    scar_material.roughness = 1.0
    scar.material_override = scar_material
    add_child(scar)
    pile_scoop_marks.append(scar)
    for existing_mark in pile_scoop_marks:
        existing_mark.position.y = pile_top + 0.035
    while pile_scoop_marks.size() > 20:
        var oldest: Node3D = pile_scoop_marks.pop_front()
        oldest.queue_free()

func _add_excavation_footprint() -> void:
    if excavator == null:
        return
    var bucket_world := excavator.bucket_pivot.global_position
    var side := excavator.global_transform.basis.x.normalized()
    var forward := -excavator.global_transform.basis.z.normalized()

    # Mancha central achatada que representa a área recém-revolvida.
    var footprint := MeshInstance3D.new()
    footprint.name = "ExcavationFootprint"
    var footprint_mesh := SphereMesh.new()
    footprint_mesh.radius = 0.82
    footprint_mesh.height = 0.12
    footprint.mesh = footprint_mesh
    footprint.scale = Vector3(1.0, 0.12, 0.72)
    footprint.position = Vector3(bucket_world.x, 0.022, bucket_world.z)
    footprint.rotation.y = excavator.global_rotation.y
    var soil_material := StandardMaterial3D.new()
    soil_material.albedo_color = Color(0.22, 0.155, 0.095, 0.96)
    soil_material.roughness = 1.0
    footprint.material_override = soil_material
    add_child(footprint)
    excavation_marks.append(footprint)

    # Dois sulcos laterais e pequenos torrões acompanham a orientação da máquina.
    for clump_index in range(4):
        var offset := side * ((float(clump_index % 2) - 0.5) * 0.92)
        var depth_offset := forward * (0.28 + float(clump_index / 2) * 0.34)
        var clump := MeshInstance3D.new()
        clump.name = "LooseSoilClump"
        var clump_mesh := SphereMesh.new()
        clump_mesh.radius = 0.18 if clump_index < 2 else 0.13
        clump_mesh.height = 0.14
        clump.mesh = clump_mesh
        clump.position = Vector3(bucket_world.x + offset.x + depth_offset.x, 0.075, bucket_world.z + offset.z + depth_offset.z)
        clump.scale = Vector3(1.0, 0.5, 0.78)
        clump.rotation.y = excavator.global_rotation.y + float(clump_index) * 0.42
        var clump_material := StandardMaterial3D.new()
        clump_material.albedo_color = Color(0.39 + float(clump_index % 2) * 0.045, 0.27, 0.155)
        clump_material.roughness = 1.0
        clump.material_override = clump_material
        add_child(clump)
        excavation_marks.append(clump)

    # Mantém apenas os detalhes mais recentes para controlar o custo no Android.
    while excavation_marks.size() > 72:
        var oldest: Node3D = excavation_marks.pop_front()
        oldest.queue_free()


func _create_excavation_surface() -> void:
    excavation_surface = MeshInstance3D.new()
    excavation_surface.name = "DeformableExcavationSurface"
    var soil := StandardMaterial3D.new()
    soil.albedo_color = Color(0.255, 0.176, 0.105)
    soil.roughness = 1.0
    soil.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    soil.cull_mode = BaseMaterial3D.CULL_DISABLED
    excavation_surface.material_override = soil
    add_child(excavation_surface)
    _rebuild_excavation_surface()


func _deform_soil_at(world_center: Vector3, units: int) -> void:
    if excavation_surface == null or units <= 0:
        return
    excavation_passes += units
    excavation_depth = minf(float(excavation_passes) * 0.012, 0.22)
    _rebuild_excavation_surface()


func _rebuild_excavation_surface() -> void:
    if excavation_surface == null:
        return
    # Malha local de solo com depressão progressiva e uma pequena borda de material solto.
    # O patch fica ligeiramente acima do terreno-base para permanecer visível no Android.
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var segments := 28
    var half_x := 10.0
    var half_z := 8.0
    for z in range(segments):
        for x in range(segments):
            var x0 := -half_x + (float(x) / float(segments)) * half_x * 2.0
            var x1 := -half_x + (float(x + 1) / float(segments)) * half_x * 2.0
            var z0 := -half_z + (float(z) / float(segments)) * half_z * 2.0
            var z1 := -half_z + (float(z + 1) / float(segments)) * half_z * 2.0
            var a := Vector3(x0, _excavation_height(x0, z0), z0)
            var b := Vector3(x1, _excavation_height(x1, z0), z0)
            var c := Vector3(x0, _excavation_height(x0, z1), z1)
            var d := Vector3(x1, _excavation_height(x1, z1), z1)
            tool.add_vertex(a)
            tool.add_vertex(c)
            tool.add_vertex(b)
            tool.add_vertex(b)
            tool.add_vertex(c)
            tool.add_vertex(d)
    tool.generate_normals()
    excavation_surface.mesh = tool.commit()
    excavation_surface.position = Vector3(16.0, 0.018, 14.0)


func _excavation_height(x: float, z: float) -> float:
    var distance_ratio := sqrt((x * x) / 64.0 + (z * z) / 42.25)
    var bowl := pow(maxf(1.0 - distance_ratio, 0.0), 1.65) * excavation_depth
    var berm := exp(-pow((distance_ratio - 0.88) * 10.0, 2.0)) * minf(excavation_depth * 0.30, 0.055)
    return -bowl + berm


func _create_fill_deposit() -> void:
    fill_deposit_mesh = MeshInstance3D.new()
    fill_deposit_mesh.name = "ConstructionFillDeposit"
    var mound := SphereMesh.new()
    mound.radius = 1.0
    mound.height = 2.0
    fill_deposit_mesh.mesh = mound
    var soil := StandardMaterial3D.new()
    soil.albedo_color = Color(0.43, 0.30, 0.18)
    soil.roughness = 1.0
    soil.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    fill_deposit_mesh.material_override = soil
    add_child(fill_deposit_mesh)
    _update_fill_deposit_visual()
    _make_box("FillZoneMarker", Vector3(46, 0.035, 15), Vector3(17, 0.07, 14), Color(0.56, 0.43, 0.27, 0.42))


func _update_fill_deposit_visual() -> void:
    if fill_deposit_mesh == null:
        return
    var units := float(fill_deposit_units)
    fill_deposit_mesh.visible = fill_deposit_units > 0
    fill_deposit_mesh.position = Vector3(46.0, 0.06 + minf(units * 0.018, 1.05), 15.0)
    var grade_ratio := clampf(float(fill_grade_passes) * 0.12, 0.0, 0.72)
    fill_deposit_mesh.scale = Vector3(2.0 + minf(units * 0.075, 3.2) + grade_ratio * 2.2,
        maxf(0.025, 0.08 + minf(units * 0.018, 1.05) * (1.0 - grade_ratio)),
        1.65 + minf(units * 0.06, 2.7) + grade_ratio * 1.8)


func _grade_fill_area() -> void:
    if active_machine != machine and active_machine != grader:
        mission_label.text = "USE O TRATOR DE ESTEIRAS OU A MOTONIVELADORA"
        return
    if active_machine.global_position.distance_to(Vector3(46.0, 0.0, 15.0)) > 16.0:
        mission_label.text = "LEVE A MÁQUINA ATÉ A ÁREA DE ATERRO"
        return
    var blade_is_down := false
    if active_machine == machine:
        blade_is_down = dozer_blade_pivot != null and dozer_blade_pivot.rotation.x > 0.16
    else:
        blade_is_down = grader_blade != null and grader_blade.rotation.x > 0.12
    if not blade_is_down:
        mission_label.text = "ABAIXE A LÂMINA ANTES DE NIVELAR O ATERRO"
        return
    if fill_deposit_units <= 0:
        mission_label.text = "NÃO HÁ MAIS TERRA SOLTA • ATERRO NIVELADO"
        return
    var processed := mini(fill_deposit_units, 3)
    fill_deposit_units -= processed
    fill_grade_passes += 1
    _update_fill_deposit_visual()
    machine_audio.play_load()
    mission_label.text = "NIVELAMENTO • %d unidades espalhadas | Restam %d | Passadas: %d" % [processed, fill_deposit_units, fill_grade_passes]
    _save_game(false)


func _unload_truck_to_fill() -> void:
    if active_machine != truck:
        mission_label.text = "Selecione o CAMINHÃO para formar o aterro"
        return
    if truck.global_position.distance_to(Vector3(46, 0, 15)) > 13.0:
        mission_label.text = "Leve o caminhão até a área de ATERRO marcada no mapa"
        return
    var unloaded := truck.unload_cargo()
    if unloaded <= 0:
        mission_label.text = "CAÇAMBA VAZIA • Carregue terra antes de formar o aterro"
        return
    fill_deposit_units += unloaded
    _update_fill_deposit_visual()
    machine_audio.play_dump()
    for i in range(mini(unloaded * 2, 16)):
        var clod := MeshInstance3D.new()
        var clod_mesh := SphereMesh.new()
        clod_mesh.radius = 0.19 + float(i % 3) * 0.035
        clod_mesh.height = 0.17
        clod.mesh = clod_mesh
        var clod_mat := StandardMaterial3D.new()
        clod_mat.albedo_color = Color(0.39 + float(i % 3) * 0.025, 0.27, 0.16)
        clod_mat.roughness = 1.0
        clod.material_override = clod_mat
        add_child(clod)
        clod.global_position = truck.dump_bed_pivot.global_position + Vector3(
            cos(float(i) * 2.4) * 0.45, 0.45 + float(i % 3) * 0.12, sin(float(i) * 2.4) * 0.45)
        var target := Vector3(46.0 + cos(float(i) * 2.4) * 1.6,
            0.25 + minf(float(fill_deposit_units) * 0.018, 1.0),
            15.0 + sin(float(i) * 2.4) * 1.4)
        var tween := create_tween()
        tween.set_trans(Tween.TRANS_QUAD)
        tween.set_ease(Tween.EASE_IN)
        tween.tween_property(clod, "global_position", target, 0.48).set_delay(float(i % 4) * 0.04)
        tween.tween_callback(clod.queue_free)
    mission_label.text = "ATERRO FORMADO • +%d unidades • Total acumulado: %d" % [unloaded, fill_deposit_units]
    _save_game(false)

func _unload_truck_cargo() -> void:
    if active_machine != truck:
        mission_label.text = "Selecione o CAMINHÃO para descarregar a carga"
        return
    if truck.global_position.distance_to(Vector3(-14, 0, -17)) > 9.0:
        mission_label.text = "Leve o caminhão até a área de entrega marcada"
        return
    var unloaded := truck.unload_cargo()
    if unloaded <= 0:
        mission_label.text = "O caminhão está vazio • Carregue-o na escavadeira"
        return
    machine_audio.play_dump()
    var reward := unloaded * 18
    credits += reward
    mission_deliveries += 1
    contract_progress += unloaded
    var contract_bonus := 0
    while contract_stage < contract_targets.size() and contract_progress >= contract_targets[contract_stage]:
        contract_progress -= contract_targets[contract_stage]
        contract_bonus += contract_bonuses[contract_stage]
        contract_stage += 1
    credits += contract_bonus
    var contract_text := "CONTRATO %d/%d" % [mini(contract_stage + 1, contract_targets.size()), contract_targets.size()] if contract_stage < contract_targets.size() else "TODOS OS CONTRATOS CONCLUÍDOS"
    mission_label.text = "ENTREGA • %d un. • +$%d" % [unloaded, reward]
    if contract_bonus > 0:
        mission_label.text += " | BÔNUS +$%d" % contract_bonus
    mission_label.text += " | %s • Saldo $%d" % [contract_text, credits]
    _save_game(false)

func _animate_material_transfer(amount: int) -> void:
    if excavator == null or truck == null or amount <= 0:
        return
    var source := excavator.bucket_pivot.global_transform * Vector3(0, -0.22, 0.48)
    var target := truck.dump_bed_pivot.global_transform * Vector3(0, 0.82, 0.0)
    var chunk_count := mini(amount * 3, 12)
    for i in range(chunk_count):
        var chunk := MeshInstance3D.new()
        chunk.name = "FallingSoilChunk"
        var chunk_mesh := SphereMesh.new()
        chunk_mesh.radius = 0.16 + float(i % 3) * 0.035
        chunk_mesh.height = 0.18 + float(i % 2) * 0.04
        chunk.mesh = chunk_mesh
        var soil_material := StandardMaterial3D.new()
        soil_material.albedo_color = Color(0.40 + float(i % 3) * 0.025, 0.27, 0.15)
        soil_material.roughness = 1.0
        chunk.material_override = soil_material
        add_child(chunk)
        var spread := Vector3(cos(float(i) * 2.4) * 0.28, float(i % 3) * 0.12, sin(float(i) * 2.4) * 0.28)
        chunk.global_position = source + spread
        chunk.scale = Vector3.ONE * (0.75 + float(i % 3) * 0.16)
        var tween := create_tween()
        tween.set_trans(Tween.TRANS_QUAD)
        tween.set_ease(Tween.EASE_IN)
        tween.tween_property(chunk, "global_position", target + spread * 0.55, 0.42).set_delay(float(i % 4) * 0.055)
        tween.parallel().tween_property(chunk, "rotation", Vector3(float(i) * 0.7, float(i) * 1.1, float(i) * 0.45), 0.42).set_delay(float(i % 4) * 0.055)
        tween.parallel().tween_property(chunk, "scale", Vector3.ONE * 0.18, 0.42).set_delay(float(i % 4) * 0.055)
        tween.tween_callback(chunk.queue_free)

func _unload_material() -> void:
    if active_machine != excavator:
        mission_label.text = "Selecione a ESCAVADEIRA para descarregar"
        return
    if excavator.global_position.distance_to(truck.global_position) > 12.0:
        mission_label.text = "Aproxime a escavadeira do caminhão para descarregar"
        return
    var available_capacity := truck.capacity - truck.load_units
    if available_capacity <= 0:
        mission_label.text = "CAMINHÃO CHEIO • Libere espaço antes de descarregar"
        return
    var amount := excavator.unload_amount(available_capacity)
    if amount <= 0:
        mission_label.text = "A caçamba está vazia"
        return
    var accepted := truck.receive_material(amount)
    if accepted > 0:
        _animate_material_transfer(accepted)
        machine_audio.play_load()
    delivered += accepted
    mission_label.text = "DESCARGA: %d unidades | Total entregue: %d" % [accepted, delivered]


func _build_weather_objects() -> void:
    for i in range(7):
        var cloud := Node3D.new()
        cloud.name = "DriftingCloud_%d" % i
        cloud.position = Vector3(-48.0 + float(i) * 16.0, 23.0 + float(i % 3) * 2.0, -28.0 + float((i * 11) % 56))
        for j in range(4):
            var puff := MeshInstance3D.new()
            var puff_mesh := SphereMesh.new()
            puff_mesh.radius = 2.2 + float((i + j) % 3) * 0.55
            puff_mesh.height = 2.1
            puff.mesh = puff_mesh
            puff.position = Vector3(float(j) * 2.0 - 3.0, float(j % 2) * 0.45, 0)
            var cloud_mat := StandardMaterial3D.new()
            cloud_mat.albedo_color = Color(0.82, 0.86, 0.9, 0.82)
            cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            cloud_mat.roughness = 1.0
            puff.material_override = cloud_mat
            cloud.add_child(puff)
        add_child(cloud)
        cloud_nodes.append(cloud)

func _build_mud_areas() -> void:
    mud_patches = [Vector3(29, 0, 25), Vector3(-30, 0, 17), Vector3(5, 0, 31), Vector3(33, 0, -18)]
    for i in range(mud_patches.size()):
        # Borda irregular de barro acumulado, ligeiramente mais clara que o centro.
        var bank := MeshInstance3D.new()
        bank.name = "MudRaisedBank"
        var bank_mesh := SphereMesh.new()
        bank_mesh.radius = 1.0
        bank_mesh.height = 0.20
        bank.mesh = bank_mesh
        bank.position = mud_patches[i] + Vector3(0, 0.012, 0)
        bank.scale = Vector3(4.45 + float(i % 2), 0.24, 2.9)
        bank.rotation.y = float(i) * 0.73
        var bank_mat := StandardMaterial3D.new()
        bank_mat.albedo_color = Color(0.25, 0.18, 0.11)
        bank_mat.roughness = 1.0
        bank_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        bank.material_override = bank_mat
        add_child(bank)

        var mud := MeshInstance3D.new()
        mud.name = "DeepMudPatch"
        var mud_mesh := SphereMesh.new()
        mud_mesh.radius = 1.0
        mud_mesh.height = 0.12
        mud.mesh = mud_mesh
        mud.position = mud_patches[i] + Vector3(0, 0.025, 0)
        mud.scale = Vector3(4.0 + float(i % 2), 0.22, 2.5)
        mud.rotation.y = float(i) * 0.73
        var mud_mat := StandardMaterial3D.new()
        mud_mat.albedo_color = Color(0.12, 0.095, 0.065)
        mud_mat.roughness = 0.96
        mud.material_override = mud_mat
        add_child(mud)

        # Poças rasas sobre o barro: pequenas superfícies azuladas com brilho suave.
        for puddle_index in range(2):
            var water := MeshInstance3D.new()
            water.name = "MudWaterPuddle"
            var water_mesh := SphereMesh.new()
            water_mesh.radius = 1.0
            water_mesh.height = 0.035
            water.mesh = water_mesh
            var side_offset := -0.85 if puddle_index == 0 else 0.95
            water.position = mud_patches[i] + Vector3(side_offset, 0.085, -0.18 + float(i % 2) * 0.42)
            water.scale = Vector3(0.72 + float(i % 2) * 0.18, 0.10, 0.38 + float(puddle_index) * 0.12)
            water.rotation.y = mud.rotation.y + float(puddle_index) * 0.42
            var water_mat := StandardMaterial3D.new()
            water_mat.albedo_color = Color(0.12, 0.19, 0.20, 0.78)
            water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            water_mat.roughness = 0.22
            water_mat.metallic = 0.08
            water.material_override = water_mat
            add_child(water)

        for rut in [-1.0, 1.0]:
            var rut_mark := MeshInstance3D.new()
            var rut_mesh := BoxMesh.new()
            rut_mesh.size = Vector3(0.32, 0.035, 3.0)
            rut_mark.mesh = rut_mesh
            rut_mark.position = mud_patches[i] + Vector3(rut * 1.0, 0.045, 0)
            rut_mark.rotation.y = mud.rotation.y
            var rut_mat := StandardMaterial3D.new()
            rut_mat.albedo_color = Color(0.075, 0.06, 0.045)
            rut_mat.roughness = 1.0
            rut_mark.material_override = rut_mat
            add_child(rut_mark)

func _is_in_mud(position: Vector3) -> bool:
    for patch_position in mud_patches:
        var offset := position - patch_position
        if Vector2(offset.x, offset.z).length() < 4.2:
            return true
    return false

func _update_climate(delta: float) -> void:
    climate_time_minutes = fposmod(climate_time_minutes + delta * 2.0, 1440.0)
    wind_clock += delta
    var hour := climate_time_minutes / 60.0
    var minute := int(fposmod(climate_time_minutes, 60.0))
    var hour_text := "%02d:%02d" % [int(hour), minute]
    var daylight := clampf(sin((hour - 6.0) * PI / 12.0), 0.0, 1.0)
    var afternoon_glow := clampf(1.0 - absf(hour - 16.0) / 4.5, 0.0, 1.0)
    world_sun.light_energy = 0.12 + daylight * 1.35
    world_sun.light_color = Color(1.0, 0.66 + daylight * 0.28, 0.48 + daylight * 0.42).lerp(Color(1.0, 0.96, 0.86), daylight)
    world_sun.rotation_degrees = Vector3(-maxf(daylight, 0.02) * 78.0, (hour - 12.0) * 15.0, 0)
    var env := world_environment.environment
    env.ambient_light_energy = 0.22 + daylight * 0.72
    env.ambient_light_color = Color(0.16, 0.20, 0.32).lerp(Color(0.72, 0.78, 0.85), daylight)
    var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
    if sky_mat != null:
        sky_mat.sky_top_color = Color(0.018, 0.028, 0.09).lerp(Color(0.18, 0.38, 0.68), daylight)
        sky_mat.sky_horizon_color = Color(0.08, 0.10, 0.18).lerp(Color(0.72, 0.78, 0.84), daylight)
        sky_mat.ground_horizon_color = Color(0.08, 0.09, 0.12).lerp(Color(0.42, 0.46, 0.48), daylight)
    moon_visual.visible = daylight < 0.32
    var moon_angle := (hour - 18.0) * PI / 12.0
    moon_visual.position = Vector3(cos(moon_angle) * 48.0, 22.0 + sin(moon_angle) * 18.0, -38.0)
    wind_strength = 0.18 + (0.5 + 0.5 * sin(wind_clock * 0.19)) * 0.72
    for cloud in cloud_nodes:
        cloud.position.x += delta * (0.28 + wind_strength * 0.72)
        if cloud.position.x > 55.0:
            cloud.position.x = -55.0
    for i in range(wind_nodes.size()):
        var node := wind_nodes[i]
        var phase := wind_clock * (0.8 + wind_strength) + float(i) * 0.71
        node.rotation.z = sin(phase) * 0.035 * wind_strength
        node.rotation.x = cos(phase * 0.7) * 0.018 * wind_strength
    var period := "MANHÃ" if hour < 12.0 else ("TARDE" if hour < 18.0 else ("NOITE" if hour >= 19.0 or hour < 5.0 else "ENTARDECER"))
    var climate := "céu claro" if daylight > 0.62 else ("crepúsculo" if daylight > 0.08 else "noite")
    weather_label.text = "%s  |  %s  |  Vento: %d%%  |  %s" % [hour_text, period, int(wind_strength * 100.0), climate]
    if afternoon_glow > 0.0 and daylight > 0.0:
        env.ambient_light_color = env.ambient_light_color.lerp(Color(0.92, 0.60, 0.38), afternoon_glow * 0.16)
    if daylight < 0.08:
        world_sun.light_energy = 0.035
    if weather_state == 2:
        world_sun.light_energy *= 0.72

func _build_backhoe() -> Node3D:
    var vehicle := Node3D.new()
    vehicle.name = "BackhoeLoader"
    vehicle.position = Vector3(-8, 0, 27)
    add_child(vehicle)
    _vehicle_part(vehicle, Vector3(0, 0.78, 0.15), Vector3(2.35, 0.78, 3.9), Color(0.88, 0.58, 0.10))
    _vehicle_part(vehicle, Vector3(0, 1.62, -0.65), Vector3(1.75, 1.35, 1.7), Color(0.16, 0.20, 0.22))
    _vehicle_part(vehicle, Vector3(0, 2.12, -0.65), Vector3(1.48, 0.78, 1.42), Color(0.24, 0.43, 0.52))
    _vehicle_part(vehicle, Vector3(0, 0.68, -2.05), Vector3(2.0, 0.18, 0.62), Color(0.47, 0.49, 0.50))
    for side in [-1.0, 1.0]:
        for z in [-1.25, 1.35]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.58
            wheel_mesh.bottom_radius = 0.58
            wheel_mesh.height = 0.34
            wheel.mesh = wheel_mesh
            wheel.position = Vector3(side * 1.22, 0.58, z)
            wheel.rotation_degrees.z = 90
            var rubber := StandardMaterial3D.new()
            rubber.albedo_color = Color(0.045, 0.05, 0.05)
            wheel.material_override = rubber
            vehicle.add_child(wheel)
            fleet_wheels.append(wheel)
            fleet_wheel_home_y[wheel.get_instance_id()] = wheel.position.y
    backhoe_boom = Node3D.new()
    backhoe_boom.name = "BackhoeRearBoom"
    backhoe_boom.position = Vector3(0, 1.65, 1.65)
    vehicle.add_child(backhoe_boom)
    _vehicle_part(backhoe_boom, Vector3(0, 0.18, 0.68), Vector3(0.38, 0.42, 1.75), Color(0.84, 0.54, 0.10))
    backhoe_stick = Node3D.new()
    backhoe_stick.name = "BackhoeDipperStick"
    backhoe_stick.position = Vector3(0, 0.20, 1.42)
    backhoe_boom.add_child(backhoe_stick)
    _vehicle_part(backhoe_stick, Vector3(0, -0.06, 0.62), Vector3(0.26, 0.30, 1.45), Color(0.80, 0.51, 0.09))
    backhoe_bucket = Node3D.new()
    backhoe_bucket.name = "BackhoeBucketPivot"
    backhoe_bucket.position = Vector3(0, -0.12, 1.28)
    backhoe_stick.add_child(backhoe_bucket)
    _vehicle_part(backhoe_bucket, Vector3(0, -0.18, 0.22), Vector3(0.95, 0.36, 0.62), Color(0.42, 0.45, 0.46))
    _vehicle_part(backhoe_bucket, Vector3(0, -0.38, 0.45), Vector3(0.88, 0.12, 0.20), Color(0.30, 0.32, 0.33))
    backhoe_fill = _vehicle_part(backhoe_bucket, Vector3(0, 0.02, 0.18), Vector3(0.68, 0.08, 0.35), Color(0.40, 0.26, 0.14))
    backhoe_fill.visible = false
    _vehicle_part(vehicle, Vector3(-1.35, 0.55, 0.05), Vector3(0.28, 0.9, 0.3), Color(0.34, 0.36, 0.37))
    _vehicle_part(vehicle, Vector3(1.35, 0.55, 0.05), Vector3(0.28, 0.9, 0.3), Color(0.34, 0.36, 0.37))
    return vehicle

func _animate_backhoe(delta: float) -> void:
    if backhoe_boom == null:
        return
    var boom_target := -0.52 if active_machine == backhoe and backhoe_boom_axis < -0.1 else (0.28 if active_machine == backhoe and backhoe_boom_axis > 0.1 else 0.0)
    var bucket_target := -0.48 if active_machine == backhoe and backhoe_bucket_axis > 0.1 else (0.42 if active_machine == backhoe and backhoe_bucket_axis < -0.1 else 0.0)
    backhoe_boom.rotation.x = move_toward(backhoe_boom.rotation.x, boom_target, delta * 0.75)
    backhoe_stick.rotation.x = move_toward(backhoe_stick.rotation.x, -boom_target * 0.72, delta * 0.85)
    backhoe_bucket.rotation.x = move_toward(backhoe_bucket.rotation.x, bucket_target, delta * 1.0)

func _backhoe_scoop() -> void:
    if active_machine != backhoe:
        mission_label.text = "Entre na RETROESCAVADEIRA para escavar"
        return
    if backhoe.global_position.distance_to(Vector3(16, 0, 14)) > 18.0:
        mission_label.text = "Aproxime a retroescavadeira da pilha de terra"
        return
    if backhoe_load >= 6 or pile_remaining <= 0:
        mission_label.text = "Caçamba cheia ou pilha vazia • descarregue a carga"
        return
    if backhoe_boom.rotation.x < -0.12:
        mission_label.text = "Abaixe a lança traseira antes de recolher"
        return
    if backhoe_bucket.rotation.x > -0.10:
        mission_label.text = "Recolha a caçamba traseira antes de escavar"
        return
    var amount := mini(2, mini(6 - backhoe_load, pile_remaining))
    backhoe_load += amount
    pile_remaining -= amount
    _deform_soil_at(Vector3(16, 0, 14), amount)
    backhoe_fill.visible = backhoe_load > 0
    backhoe_fill.scale.y = 1.0 + float(backhoe_load) * 0.12
    var ratio := float(pile_remaining) / 20.0
    material_pile.scale.y = maxf(ratio, 0.04)
    material_pile.position.y = 1.2 * material_pile.scale.y
    material_pile.visible = pile_remaining > 0
    _add_pile_surface_scar()
    scoop_dust_emitter.restart()
    scoop_dust_emitter.emitting = true
    mission_label.text = "RETROESCAVADEIRA • Carga: %d/6 unidades" % backhoe_load

func _backhoe_dump() -> void:
    if active_machine != backhoe:
        mission_label.text = "Entre na RETROESCAVADEIRA para descarregar"
        return
    if backhoe_load <= 0:
        mission_label.text = "Caçamba traseira vazia"
        return
    if backhoe.global_position.distance_to(truck.global_position) > 11.0:
        mission_label.text = "Aproxime a retroescavadeira do caminhão"
        return
    var accepted := truck.receive_material(backhoe_load)
    backhoe_load -= accepted
    backhoe_fill.visible = backhoe_load > 0
    backhoe_fill.scale.y = 1.0 + float(backhoe_load) * 0.12
    if accepted > 0:
        machine_audio.play_load()
    mission_label.text = "RETROESCAVADEIRA descarregou %d unidades • restante %d" % [accepted, backhoe_load]


func _build_weather_effects() -> void:
    rain_particles = CPUParticles3D.new()
    rain_particles.name = "Rainfall"
    rain_particles.amount = 520
    rain_particles.lifetime = 1.15
    rain_particles.emitting = false
    rain_particles.local_coords = true
    rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    rain_particles.emission_box_extents = Vector3(25, 1, 25)
    rain_particles.direction = Vector3(0.0, -1.0, 0.0)
    rain_particles.spread = 5.0
    rain_particles.gravity = Vector3(0.0, -24.0, 0.0)
    rain_particles.initial_velocity_min = 17.0
    rain_particles.initial_velocity_max = 23.0
    rain_particles.scale_amount_min = 0.035
    rain_particles.scale_amount_max = 0.055
    var rain_mesh := BoxMesh.new()
    rain_mesh.size = Vector3(0.025, 0.42, 0.025)
    rain_particles.mesh = rain_mesh
    var rain_material := StandardMaterial3D.new()
    rain_material.albedo_color = Color(0.56, 0.72, 0.86, 0.72)
    rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    rain_particles.material_override = rain_material
    add_child(rain_particles)
    var puddle_positions := [Vector3(29, 0.035, 25), Vector3(-30, 0.035, 17), Vector3(5, 0.035, 31), Vector3(33, 0.035, -18), Vector3(-18, 0.035, -9), Vector3(13, 0.035, -26)]
    for i in range(puddle_positions.size()):
        var puddle := MeshInstance3D.new()
        puddle.name = "RainwaterPuddle"
        var puddle_mesh := SphereMesh.new()
        puddle_mesh.radius = 1.0
        puddle_mesh.height = 0.06
        puddle.mesh = puddle_mesh
        puddle.position = puddle_positions[i]
        puddle.scale = Vector3(0.08, 0.16, 0.08)
        var puddle_material := StandardMaterial3D.new()
        puddle_material.albedo_color = Color(0.10, 0.16, 0.19, 0.58)
        puddle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        puddle_material.roughness = 0.18
        puddle.material_override = puddle_material
        add_child(puddle)
        puddle_nodes.append(puddle)

func _update_weather(delta: float) -> void:
    weather_clock += delta
    if weather_clock >= weather_duration:
        weather_clock = 0.0
        weather_duration = weather_rng.randf_range(75.0, 135.0)
        var roll := weather_rng.randf()
        weather_state = 2 if roll < 0.34 else (1 if roll < 0.67 else 0)
    var raining := weather_state == 2
    rain_particles.emitting = raining
    if active_machine != null:
        rain_particles.global_position = active_machine.global_position + Vector3(0, 17, 0)
    elif player != null:
        rain_particles.global_position = player.global_position + Vector3(0, 17, 0)
    if raining:
        ground_wetness = minf(1.0, ground_wetness + delta * 0.018)
    else:
        ground_wetness = maxf(0.0, ground_wetness - delta * 0.0018)
    for i in range(puddle_nodes.size()):
        var puddle := puddle_nodes[i]
        var growth := 0.08 + ground_wetness * (0.78 + float(i % 3) * 0.08)
        puddle.scale = Vector3(growth * (1.0 + float(i % 2) * 0.28), 0.16, growth * (0.72 + float(i % 3) * 0.12))
        var material := puddle.material_override as StandardMaterial3D
        material.albedo_color.a = 0.12 + ground_wetness * 0.52
        material.roughness = 0.55 - ground_wetness * 0.38
    ground_soil_material.albedo_color = Color(0.38, 0.29, 0.19).lerp(Color(0.19, 0.16, 0.13), ground_wetness * 0.72)
    ground_soil_material.roughness = 1.0 - ground_wetness * 0.24
    var weather_text := "CHUVA" if raining else ("NUBLADO" if weather_state == 1 else "TEMPO ABERTO")
    weather_label.text += "  |  %s  |  SOLO MOLHADO: %d%%" % [weather_text, int(ground_wetness * 100.0)]
