extends Node3D

const ZOMBIE_SCENE = preload("res://scenes/Zombie.tscn")

var killed := 0
var total_zombies := 5
var lights: Array[OmniLight3D] = []
var flicker_timers: Array[float] = []
var exit_unlocked := false
var completed := false
var flicker_clock := 0.0

func _ready():
    add_to_group("game")
    _build_hospital()
    _spawn_zombies()
    call_deferred("_refresh_objective")

func _process(delta):
    flicker_clock += delta
    for i in range(lights.size()):
        flicker_timers[i] -= delta
        if flicker_timers[i] <= 0.0:
            flicker_timers[i] = randf_range(0.08, 0.55)
            lights[i].light_energy = randf_range(0.18, 1.15) if randf() > 0.16 else 0.025
    if exit_unlocked and not completed:
        var player = get_tree().get_first_node_in_group("player")
        if is_instance_valid(player) and player.global_position.z < -35.0:
            completed = true
            get_tree().call_group("hud", "show_message", "HOSPITAL CONCLUÍDO — VOCÊ CONSEGUIU ESCAPAR!")

func _build_hospital():
    var environment = Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.008, 0.012, 0.016)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.23, 0.27, 0.30)
    environment.ambient_light_energy = 0.28
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.12, 0.16, 0.18)
    environment.fog_density = 0.018
    var world = WorldEnvironment.new()
    world.environment = environment
    add_child(world)

    var floor_mat = _material(Color(0.16, 0.18, 0.18), 0.92)
    var wall_mat = _material(Color(0.31, 0.34, 0.32), 0.95)
    var dark_mat = _material(Color(0.055, 0.065, 0.068), 0.9)
    var stained_mat = _material(Color(0.22, 0.12, 0.105), 0.95)
    var light_mat = _material(Color(0.68, 0.75, 0.72), 0.35, true)

    _make_box("Piso do hospital", Vector3(0, -0.3, -9), Vector3(13, 0.6, 62), floor_mat)
    _make_box("Teto", Vector3(0, 4.25, -9), Vector3(13, 0.35, 62), dark_mat)
    _make_box("Parede esquerda", Vector3(-6.65, 2, -9), Vector3(0.35, 4.2, 62), wall_mat)
    _make_box("Parede direita", Vector3(6.65, 2, -9), Vector3(0.35, 4.2, 62), wall_mat)
    _make_box("Parede do fundo", Vector3(0, 2, -40), Vector3(13, 4.2, 0.35), wall_mat)

    # Divisórias e entradas de quartos nas laterais do corredor.
    for z in [-25.0, -12.0, 1.0]:
        _make_box("Divisória ala esquerda", Vector3(-5.25, 1.8, z), Vector3(2.8, 3.6, 0.22), wall_mat)
        _make_box("Divisória ala direita", Vector3(5.25, 1.8, z - 5.0), Vector3(2.8, 3.6, 0.22), wall_mat)
    for z in [-31.0, -18.0, -5.0, 8.0]:
        _make_box("Porta de quarto esquerda", Vector3(-6.35, 1.35, z), Vector3(0.12, 2.7, 1.35), dark_mat, false)
        _make_box("Porta de quarto direita", Vector3(6.35, 1.35, z - 3.0), Vector3(0.12, 2.7, 1.35), dark_mat, false)

    # Macas e balcão da recepção como cobertura visual.
    _make_box("Balcão da recepção", Vector3(-3.9, 0.65, 13), Vector3(3.0, 1.3, 1.1), dark_mat)
    for z in [-20.0, -7.0, 6.0]:
        _make_box("Maca abandonada", Vector3(4.0, 0.65, z), Vector3(1.3, 0.22, 2.5), stained_mat, false)
        _make_box("Colchão da maca", Vector3(4.0, 0.82, z), Vector3(1.18, 0.16, 2.3), floor_mat, false)

    for z in [14.0, 4.0, -6.0, -16.0, -26.0, -36.0]:
        _make_box("Luminária fluorescente", Vector3(0, 4.02, z), Vector3(2.1, 0.08, 0.55), light_mat, false)
        var lamp = OmniLight3D.new()
        lamp.position = Vector3(0, 3.55, z)
        lamp.light_color = Color(0.66, 0.78, 0.75)
        lamp.light_energy = 0.8
        lamp.omni_range = 10.0
        lamp.shadow_enabled = true
        add_child(lamp)
        lights.append(lamp)
        flicker_timers.append(randf_range(0.1, 0.5))

    _make_box("Placa SAÍDA", Vector3(0, 3.0, -38.9), Vector3(2.6, 0.55, 0.12), stained_mat, false)
    _make_box("Porta de saída", Vector3(0, 1.55, -39.6), Vector3(2.4, 3.1, 0.18), dark_mat, false)

func _spawn_zombies():
    var positions = [
        Vector3(-2.0, 0, -5.0),
        Vector3(2.2, 0, -11.0),
        Vector3(-1.5, 0, -19.0),
        Vector3(2.0, 0, -27.0),
        Vector3(0.0, 0, -33.0)
    ]
    for p in positions:
        var zombie = ZOMBIE_SCENE.instantiate()
        zombie.position = p
        add_child(zombie)

func _material(color: Color, roughness: float, emission := false) -> StandardMaterial3D:
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    if emission:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = 0.7
    return mat

func _make_box(label: String, pos: Vector3, dimensions: Vector3, mat: Material, solid := true):
    var body: Node3D
    if solid:
        body = StaticBody3D.new()
    else:
        body = Node3D.new()
    body.name = label
    body.position = pos
    add_child(body)

    var mesh_instance = MeshInstance3D.new()
    var mesh = BoxMesh.new()
    mesh.size = dimensions
    mesh_instance.mesh = mesh
    mesh_instance.material_override = mat
    body.add_child(mesh_instance)

    if solid:
        var collision = CollisionShape3D.new()
        var shape = BoxShape3D.new()
        shape.size = dimensions
        collision.shape = shape
        body.add_child(collision)

func zombie_killed():
    killed += 1
    if killed >= total_zombies:
        exit_unlocked = true
        get_tree().call_group("hud", "show_message", "TODOS ELIMINADOS — SIGA ATÉ A PORTA DE SAÍDA")
    else:
        _refresh_objective()

func _refresh_objective():
    get_tree().call_group("hud", "show_message", "HOSPITAL: ELIMINE OS INFECTADOS (%d/%d)" % [killed, total_zombies])
