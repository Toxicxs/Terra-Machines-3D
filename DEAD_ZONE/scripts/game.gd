extends Node3D

const ZOMBIE_SCENE = preload("res://scenes/Zombie.tscn")

var killed := 0
var total_zombies := 8
var lights: Array[OmniLight3D] = []
var flicker_timers: Array[float] = []
var exit_unlocked := false
var exit_key_found := false
var checkpoint_saved := false
var completed := false
var flicker_clock := 0.0
var ambience_audio: AudioStreamPlayer
var door_audio: AudioStreamPlayer
const CHECKPOINT_PATH := "user://dead_zone_checkpoint.cfg"

func _ready():
    add_to_group("game")
    _build_hospital()
    _build_game_audio()
    _spawn_zombies()
    _spawn_pickups()
    call_deferred("_restore_checkpoint")
    call_deferred("_refresh_objective")

func _process(delta):
    flicker_clock += delta
    for i in range(lights.size()):
        flicker_timers[i] -= delta
        if flicker_timers[i] <= 0.0:
            flicker_timers[i] = randf_range(0.08, 0.55)
            lights[i].light_energy = randf_range(0.18, 1.15) if randf() > 0.16 else 0.025
    var player = get_tree().get_first_node_in_group("player")
    if is_instance_valid(player) and not checkpoint_saved and player.global_position.z < -18.0:
        _save_checkpoint(player)
    if exit_unlocked and exit_key_found and not completed:
        if is_instance_valid(player) and player.global_position.z < -35.0:
            completed = true
            var save := ConfigFile.new()
            save.save(CHECKPOINT_PATH)
            get_tree().call_group("hud", "show_message", "HOSPITAL CONCLUÍDO — VOCÊ CONSEGUIU ESCAPAR!")

func _build_game_audio():
    ambience_audio = AudioStreamPlayer.new()
    ambience_audio.name = "AmbienteChuvaDistante"
    ambience_audio.volume_db = -25.0
    add_child(ambience_audio)
    if ResourceLoader.exists("res://assets/audio/rain.mp3"):
        ambience_audio.stream = load("res://assets/audio/rain.mp3")
        ambience_audio.finished.connect(_restart_ambience)
        ambience_audio.play()

    door_audio = AudioStreamPlayer.new()
    door_audio.name = "PortaMetalica"
    door_audio.volume_db = -9.0
    add_child(door_audio)
    if ResourceLoader.exists("res://assets/audio/door-creak.mp3"):
        door_audio.stream = load("res://assets/audio/door-creak.mp3")

func _restart_ambience():
    if is_instance_valid(ambience_audio):
        ambience_audio.play()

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

    # Áreas temáticas: cirurgia, laboratório e enfermaria.
    _make_box("Mesa cirúrgica", Vector3(-4.65, 0.72, -20.0), Vector3(1.15, 0.18, 2.0), light_mat, false)
    _make_box("Bancada laboratório", Vector3(4.65, 0.9, -13.0), Vector3(1.15, 0.18, 2.2), dark_mat, false)
    _make_box("Armário laboratório", Vector3(5.25, 1.25, -14.0), Vector3(0.55, 2.2, 0.65), stained_mat, false)
    _make_box("Cama enfermaria", Vector3(-4.65, 0.72, -5.0), Vector3(1.15, 0.18, 2.0), light_mat, false)
    _make_box("Cama enfermaria 2", Vector3(4.65, 0.72, 6.0), Vector3(1.15, 0.18, 2.0), light_mat, false)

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
    var encounters = [
        [Vector3(-2.0, 0, -5.0), "walker"],
        [Vector3(2.2, 0, -11.0), "walker"],
        [Vector3(-1.5, 0, -16.0), "runner"],
        [Vector3(2.0, 0, -22.0), "walker"],
        [Vector3(-2.0, 0, -27.0), "runner"],
        [Vector3(1.8, 0, -31.0), "brute"],
        [Vector3(0.0, 0, -35.0), "brute"],
        [Vector3(0.0, 0, -37.0), "boss"]
    ]
    for encounter in encounters:
        var zombie = ZOMBIE_SCENE.instantiate()
        zombie.position = encounter[0]
        zombie.configure_variant(encounter[1])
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

func _spawn_pickups():
    _create_pickup(Vector3(-3.1, 0.0, -3.0), "ammo", 18)
    _create_pickup(Vector3(3.0, 0.0, -10.0), "medkit", 1)
    _create_pickup(Vector3(-3.0, 0.0, -16.5), "ammo", 18)
    _create_pickup(Vector3(3.0, 0.0, -23.0), "medkit", 1)
    _create_pickup(Vector3(-2.8, 0.0, -30.0), "ammo", 24)
    _create_pickup(Vector3(2.8, 0.0, -34.0), "ammo", 18)
    _create_pickup(Vector3(-3.0, 0.0, -8.0), "shells", 8)
    _create_pickup(Vector3(3.0, 0.0, -28.0), "shells", 10)
    _create_pickup(Vector3(0.0, 0.0, -18.5), "battery", 35)
    _create_pickup(Vector3(-2.7, 0.0, -20.5), "key", 1)

func _create_pickup(pos: Vector3, item_type: String, amount: int):
    var pickup := Area3D.new()
    pickup.name = "Coletavel_" + item_type
    pickup.position = pos
    pickup.collision_layer = 0
    pickup.collision_mask = 1
    pickup.monitoring = true
    var shape_node := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 0.95
    shape_node.shape = sphere
    shape_node.position.y = 0.55
    pickup.add_child(shape_node)

    var item_mesh := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.32
    cylinder.bottom_radius = 0.32
    cylinder.height = 0.38
    item_mesh.mesh = cylinder
    item_mesh.position.y = 0.55
    var item_mat := StandardMaterial3D.new()
    if item_type == "ammo" or item_type == "shells":
        item_mat.albedo_color = Color(0.92, 0.62, 0.12)
        item_mat.emission_enabled = true
        item_mat.emission = Color(0.8, 0.35, 0.04)
    else:
        item_mat.albedo_color = Color(0.12, 0.72, 0.28)
        item_mat.emission_enabled = true
        item_mat.emission = Color(0.04, 0.45, 0.12)
    item_mat.emission_energy_multiplier = 0.65
    item_mat.metallic = 0.25
    item_mesh.material_override = item_mat
    pickup.add_child(item_mesh)

    var label := Label3D.new()
    label.text = "CHAVE DA SAÍDA" if item_type == "key" else ("MUNIÇÃO +%d" % amount if item_type == "ammo" else ("CARTUCHOS +%d" % amount if item_type == "shells" else ("BATERIA +%d%%" % amount if item_type == "battery" else "KIT MÉDICO")))
    label.position = Vector3(0, 1.12, 0)
    label.font_size = 32
    label.modulate = Color(1.0, 0.85, 0.48) if item_type == "ammo" or item_type == "shells" else (Color(0.55, 0.8, 1.0) if item_type == "battery" else Color(0.55, 1.0, 0.65))
    pickup.add_child(label)
    add_child(pickup)
    pickup.body_entered.connect(_on_pickup_body_entered.bind(pickup, item_type, amount))

func _on_pickup_body_entered(body: Node3D, pickup: Area3D, item_type: String, amount: int):
    if not body.is_in_group("player"):
        return
    if item_type == "ammo" and body.has_method("collect_ammo"):
        body.collect_ammo(amount)
    elif item_type == "shells" and body.has_method("collect_shotgun_ammo"):
        body.collect_shotgun_ammo(amount)
    elif item_type == "battery" and body.has_method("collect_battery"):
        body.collect_battery(float(amount))
    elif item_type == "medkit" and body.has_method("collect_medkit"):
        body.collect_medkit()
    elif item_type == "key":
        key_collected()
    pickup.queue_free()

func zombie_killed():
    killed += 1
    if killed >= total_zombies:
        exit_unlocked = true
        _refresh_objective()
    else:
        _refresh_objective()

func key_collected():
    exit_key_found = true
    if is_instance_valid(door_audio) and door_audio.stream != null:
        door_audio.play()
    get_tree().call_group("hud", "show_message", "CHAVE ENCONTRADA — ELIMINE TODOS OS INFECTADOS")

func _refresh_objective():
    if killed >= total_zombies and exit_key_found:
        get_tree().call_group("hud", "show_message", "SAÍDA LIBERADA — SIGA ATÉ A PORTA")
    elif killed >= total_zombies:
        get_tree().call_group("hud", "show_message", "TODOS ELIMINADOS — ENCONTRE A CHAVE DA SAÍDA")
    else:
        get_tree().call_group("hud", "show_message", "HOSPITAL: ELIMINE OS INFECTADOS (%d/%d) E ENCONTRE A CHAVE" % [killed, total_zombies])

func _save_checkpoint(player: Node):
    checkpoint_saved = true
    var save := ConfigFile.new()
    save.set_value("checkpoint", "position", Vector3(0, 0, -18.0))
    for key in ["health", "ammo", "reserve_ammo", "shotgun_ammo", "shotgun_reserve", "medkits", "flashlight_battery"]:
        save.set_value("player", key, player.get(key))
    save.save(CHECKPOINT_PATH)
    get_tree().call_group("hud", "show_message", "CHECKPOINT ATIVADO")

func _restore_checkpoint():
    var save := ConfigFile.new()
    if save.load(CHECKPOINT_PATH) != OK:
        return
    var player = get_tree().get_first_node_in_group("player")
    if not is_instance_valid(player):
        return
    checkpoint_saved = true
    player.global_position = save.get_value("checkpoint", "position", Vector3(0, 0, -18.0))
    for key in ["health", "ammo", "reserve_ammo", "shotgun_ammo", "shotgun_reserve", "medkits", "flashlight_battery"]:
        if save.has_section_key("player", key):
            player.set(key, save.get_value("player", key))
    player.call_deferred("_sync_hud")
