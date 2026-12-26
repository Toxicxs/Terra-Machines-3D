extends CharacterBody3D

@export var health := 100
@export var move_speed := 1.25
@export var attack_distance := 1.65
@export var damage := 8
@export var attack_rate := 1.5

var player: Node3D
var zombie_type := "walker"
var skin_color := Color(0.34, 0.40, 0.29)
var attack_timer := 0.0
var dead := false
var animation_clock := 0.0
var groan_timer := 4.0
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var body_mesh: MeshInstance3D
var head_mesh: MeshInstance3D
var groan_audio: AudioStreamPlayer3D
var attack_audio: AudioStreamPlayer3D
var external_model: Node3D
var external_animation_player: AnimationPlayer
var current_external_animation := ""
var external_animation_lock := 0.0

func configure_variant(kind: String):
    zombie_type = kind
    match zombie_type:
        "runner":
            health = 72
            move_speed = 2.15
            attack_distance = 1.55
            damage = 7
            attack_rate = 1.15
            skin_color = Color(0.48, 0.31, 0.25)
        "brute":
            health = 230
            move_speed = 0.82
            attack_distance = 1.9
            damage = 19
            attack_rate = 2.0
            skin_color = Color(0.40, 0.25, 0.29)
        "boss":
            health = 680
            move_speed = 0.76
            attack_distance = 2.25
            damage = 27
            attack_rate = 1.7
            skin_color = Color(0.42, 0.28, 0.30)
        _:
            health = 100
            move_speed = 1.25
            attack_distance = 1.65
            damage = 8
            attack_rate = 1.5
            skin_color = Color(0.19, 0.25, 0.20)

func _ready():
    add_to_group("zombies")
    player = get_tree().get_first_node_in_group("player")
    _build_zombie_rig()
    _build_zombie_audio()

func _process(delta):
    if dead:
        return
    animation_clock += delta
    groan_timer -= delta
    if groan_timer <= 0.0 and is_instance_valid(player):
        var distance_to_player = global_position.distance_to(player.global_position)
        if distance_to_player < 17.0:
            _play_groan()
        groan_timer = randf_range(6.5, 11.0)
    var moving = Vector2(velocity.x, velocity.z).length() > 0.12
    external_animation_lock = maxf(0.0, external_animation_lock - delta)
    if is_instance_valid(external_animation_player) and external_animation_lock <= 0.0:
        _play_external_animation("Zombie Shamble" if moving else "Zombie Idle")
    var swing = sin(animation_clock * (8.0 if moving else 2.0)) * (0.48 if moving else 0.035)
    if is_instance_valid(left_arm):
        left_arm.rotation.x = swing
        right_arm.rotation.x = -swing
        left_leg.rotation.x = -swing * 0.8
        right_leg.rotation.x = swing * 0.8
        body_mesh.position.y = 1.0 + absf(sin(animation_clock * 8.0)) * (0.045 if moving else 0.012)
        head_mesh.rotation.z = sin(animation_clock * 2.2) * 0.06

func _build_zombie_rig():
    body_mesh = get_node_or_null("Body")
    head_mesh = get_node_or_null("Head")
    if _build_external_zombie():
        return
    var limb_mat = _make_mat(skin_color, 0.98)
    # Os meshes-base antigos ficavam por cima dos detalhes novos.
    # Mantemos os nós para a animação, mas usamos uma malha visual própria.
    if is_instance_valid(body_mesh):
        body_mesh.visible = false
    if is_instance_valid(head_mesh):
        head_mesh.visible = false

    var uniform_color = Color(0.19, 0.25, 0.20) if zombie_type != "runner" else Color(0.31, 0.13, 0.10)
    var uniform_mat = _make_mat(uniform_color, 0.88, true)
    var torn_mat = _make_mat(Color(0.48, 0.075, 0.055), 0.88, true)
    var bone_mat = _make_mat(Color(0.72, 0.65, 0.48), 0.82)
    var eye_mat = _make_mat(Color(0.95, 0.12, 0.035), 0.3, true)
    var shadow_mat = _make_mat(Color(0.035, 0.018, 0.016), 0.9)

    # Volumes arredondados substituem o bloco do casaco.
    _add_sphere("Torso", Vector3(0, 1.18, 0), Vector3(0.39, 0.55, 0.27), limb_mat)
    _add_sphere("Casaco superior", Vector3(0, 1.43, -0.012), Vector3(0.38, 0.34, 0.265), uniform_mat)
    _add_sphere("Casaco inferior", Vector3(0, 1.08, -0.012), Vector3(0.34, 0.32, 0.25), uniform_mat)
    _add_sphere("Ombro esquerdo", Vector3(-0.39, 1.52, 0), Vector3(0.24, 0.25, 0.24), uniform_mat)
    _add_sphere("Ombro direito", Vector3(0.39, 1.52, 0), Vector3(0.24, 0.25, 0.24), uniform_mat)

    left_arm = _make_limb("Braço esquerdo", Vector3(-0.48, 1.48, 0), limb_mat, 0.16, 0.78)
    right_arm = _make_limb("Braço direito", Vector3(0.48, 1.48, 0), limb_mat, 0.16, 0.78)
    left_leg = _make_limb("Perna esquerda", Vector3(-0.22, 0.48, 0), uniform_mat, 0.19, 0.78)
    right_leg = _make_limb("Perna direita", Vector3(0.22, 0.48, 0), uniform_mat, 0.19, 0.78)

    _add_sphere("Palma esquerda", Vector3(-0.50, 0.91, -0.06), Vector3(0.14, 0.15, 0.13), limb_mat)
    _add_sphere("Palma direita", Vector3(0.50, 0.91, -0.06), Vector3(0.14, 0.15, 0.13), limb_mat)
    for finger in range(4):
        var finger_x = -0.59 + finger * 0.055
        _add_sphere("Dedo esquerdo", Vector3(finger_x, 0.82, -0.09), Vector3(0.035, 0.11, 0.04), limb_mat)
        _add_sphere("Dedo direito", Vector3(-finger_x, 0.82, -0.09), Vector3(0.035, 0.11, 0.04), limb_mat)
    _add_sphere("Bota esquerda", Vector3(-0.22, 0.14, -0.10), Vector3(0.16, 0.17, 0.25), uniform_mat)
    _add_sphere("Bota direita", Vector3(0.22, 0.14, -0.10), Vector3(0.16, 0.17, 0.25), uniform_mat)

    # Cabeça com face orientada para a frente do personagem (-Z).
    _add_sphere("Crânio", Vector3(0, 2.00, 0), Vector3(0.49, 0.62, 0.46), limb_mat)
    _add_sphere("Bochecha esquerda", Vector3(-0.22, 1.88, -0.18), Vector3(0.20, 0.23, 0.22), limb_mat)
    _add_sphere("Bochecha direita", Vector3(0.22, 1.88, -0.18), Vector3(0.20, 0.23, 0.22), limb_mat)
    _add_sphere("Mandíbula", Vector3(0, 1.78, -0.16), Vector3(0.34, 0.20, 0.23), limb_mat)
    _add_sphere("Nariz", Vector3(0, 1.96, -0.292), Vector3(0.105, 0.15, 0.105), limb_mat)
    _add_sphere("Orelha esquerda", Vector3(-0.285, 1.99, 0.015), Vector3(0.12, 0.19, 0.11), limb_mat)
    _add_sphere("Orelha direita", Vector3(0.285, 1.99, 0.015), Vector3(0.12, 0.19, 0.11), limb_mat)
    _add_box("Sobrancelha esquerda", Vector3(-0.115, 2.13, -0.286), Vector3(0.17, 0.055, 0.055), shadow_mat, deg_to_rad(-8))
    _add_box("Sobrancelha direita", Vector3(0.115, 2.13, -0.286), Vector3(0.17, 0.055, 0.055), shadow_mat, deg_to_rad(8))
    _add_box("Boca escura", Vector3(0, 1.84, -0.286), Vector3(0.22, 0.065, 0.025), shadow_mat)
    for x in [-0.07, -0.02, 0.035, 0.085]:
        _add_box("Dente", Vector3(x, 1.835, -0.303), Vector3(0.018, 0.035, 0.012), bone_mat)
    _add_sphere("Olho esquerdo", Vector3(-0.115, 2.045, -0.252), Vector3(0.075, 0.065, 0.055), eye_mat)
    _add_sphere("Olho direito", Vector3(0.115, 2.045, -0.252), Vector3(0.075, 0.065, 0.055), eye_mat)
    _add_box("Ferida testa", Vector3(0.02, 2.20, -0.265), Vector3(0.18, 0.045, 0.025), torn_mat, deg_to_rad(-12))
    _add_box("Rasgo casaco esquerdo", Vector3(-0.20, 1.02, -0.239), Vector3(0.15, 0.26, 0.025), torn_mat, deg_to_rad(-18))
    _add_box("Rasgo casaco direito", Vector3(0.19, 1.29, -0.239), Vector3(0.12, 0.19, 0.025), torn_mat, deg_to_rad(14))
    _add_box("Faixa uniforme", Vector3(0, 1.48, -0.238), Vector3(0.48, 0.055, 0.035), torn_mat, deg_to_rad(-4))
    _add_box("Cinto", Vector3(0, 0.91, -0.245), Vector3(0.54, 0.075, 0.045), shadow_mat)
    _add_box("Fivela", Vector3(0, 0.91, -0.274), Vector3(0.11, 0.09, 0.025), bone_mat)

    if zombie_type == "brute" or zombie_type == "boss":
        var armor_mat = _make_mat(Color(0.30, 0.34, 0.37), 0.38, true)
        _add_sphere("Peitoral blindado", Vector3(0, 1.34, -0.22), Vector3(0.39, 0.25, 0.105), armor_mat)
        _add_sphere("Ombreira esquerda", Vector3(-0.44, 1.57, -0.015), Vector3(0.23, 0.18, 0.23), armor_mat)
        _add_sphere("Ombreira direita", Vector3(0.44, 1.57, -0.015), Vector3(0.23, 0.18, 0.23), armor_mat)
    if zombie_type == "boss":
        scale = Vector3(1.32, 1.32, 1.32)
        var boss_glow = OmniLight3D.new()
        boss_glow.light_color = Color(0.8, 0.08, 0.025)
        boss_glow.light_energy = 0.65
        boss_glow.omni_range = 2.8
        boss_glow.position = Vector3(0, 2.0, 0)
        add_child(boss_glow)

func _build_external_zombie() -> bool:
    var candidates: Array[String] = []
    match zombie_type:
        "runner":
            candidates = ["zombie_runner.glb"]
        "brute":
            candidates = ["zombie_brute.glb", "zombie_bloater.glb"]
        "boss":
            candidates = ["zombie_bloater.glb", "zombie_brute.glb"]
        _:
            candidates = [
                "zombie_bathrobe.glb", "zombie_butcher.glb", "zombie_chef.glb",
                "zombie_cop.glb", "zombie_green_sweater.glb", "zombie_grocer.glb",
                "zombie_office_clerk.glb", "zombie_overalls.glb", "zombie_ragged.glb",
                "zombie_red_dress.glb", "zombie_red_hoodie.glb", "zombie_rotten_suit.glb",
                "zombie_yellow_hoodie.glb"
            ]
    var selected := candidates[randi_range(0, candidates.size() - 1)]
    var asset_path := "res://assets/zombies/" + selected
    if not ResourceLoader.exists(asset_path):
        return false
    var packed := load(asset_path) as PackedScene
    if packed == null:
        return false
    external_model = packed.instantiate() as Node3D
    if external_model == null:
        return false
    external_model.name = "ExternalZombieModel"
    add_child(external_model)
    external_model.position = Vector3.ZERO
    external_model.scale = Vector3.ONE
    # Os GLBs do pacote usam frente +Z; o CharacterBody3D do Godot olha para -Z.
    external_model.rotation.y = PI
    if is_instance_valid(body_mesh):
        body_mesh.visible = false
    if is_instance_valid(head_mesh):
        head_mesh.visible = false
    external_animation_player = _find_animation_player(external_model)
    if is_instance_valid(external_animation_player):
        _play_external_animation("Zombie Idle")
    return true

func _find_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_animation_player(child)
        if is_instance_valid(found):
            return found
    return null

func _play_external_animation(animation_name: String):
    if not is_instance_valid(external_animation_player):
        return
    if not external_animation_player.has_animation(animation_name):
        return
    if current_external_animation == animation_name and external_animation_player.is_playing():
        return
    current_external_animation = animation_name
    external_animation_player.play(animation_name)
    if zombie_type == "runner" and animation_name == "Zombie Shamble":
        external_animation_player.speed_scale = 1.25
    else:
        external_animation_player.speed_scale = 1.0

func _make_mat(color: Color, roughness: float, glow := false) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    if glow:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = 0.55
    return mat

func _add_box(label: String, pos: Vector3, size: Vector3, mat: Material, tilt := 0.0):
    var node := MeshInstance3D.new()
    node.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh.material = mat
    node.mesh = mesh
    node.position = pos
    node.rotation.z = tilt
    add_child(node)

func _add_sphere(label: String, pos: Vector3, dimensions: Vector3, mat: Material):
    var node := MeshInstance3D.new()
    node.name = label
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    mesh.radial_segments = 24
    mesh.rings = 16
    mesh.material = mat
    node.mesh = mesh
    node.position = pos
    node.scale = dimensions
    add_child(node)

func _make_limb(label: String, pos: Vector3, mat: Material, radius: float, height: float) -> Node3D:
    var pivot = Node3D.new()
    pivot.name = label
    pivot.position = pos
    add_child(pivot)
    var mesh_instance = MeshInstance3D.new()
    var capsule = CapsuleMesh.new()
    capsule.radius = radius
    capsule.height = height
    capsule.radial_segments = 16
    capsule.rings = 8
    capsule.material = mat
    mesh_instance.mesh = capsule
    mesh_instance.position.y = -height * 0.43
    pivot.add_child(mesh_instance)
    return pivot

func _build_zombie_audio():
    groan_audio = AudioStreamPlayer3D.new()
    groan_audio.name = "GemidoZumbi"
    groan_audio.volume_db = -3.0
    groan_audio.pitch_scale = 0.92 if zombie_type == "brute" else (1.16 if zombie_type == "runner" else 1.0)
    groan_audio.max_distance = 20.0
    groan_audio.unit_size = 5.0
    add_child(groan_audio)
    groan_audio.stream = _make_groan(82.0, 0.85, 0.52)
    if ResourceLoader.exists("res://assets/audio/growl.mp3"):
        groan_audio.stream = load("res://assets/audio/growl.mp3")
    attack_audio = AudioStreamPlayer3D.new()
    attack_audio.name = "GrunhidoAtaque"
    attack_audio.volume_db = -1.0
    attack_audio.max_distance = 18.0
    attack_audio.unit_size = 5.0
    add_child(attack_audio)
    attack_audio.stream = _make_groan(118.0, 0.38, 0.7)
    if ResourceLoader.exists("res://assets/audio/roar.mp3"):
        attack_audio.stream = load("res://assets/audio/roar.mp3")

func _make_groan(frequency: float, duration: float, volume: float) -> AudioStreamWAV:
    var rate := 22050
    var count := int(rate * duration)
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    for i in range(count):
        var t := float(i) / float(rate)
        var envelope := sin(PI * float(i) / float(count))
        var modulation := 1.0 + 0.07 * sin(TAU * 4.0 * t)
        var tone := sin(TAU * frequency * modulation * t)
        var breath := randf_range(-1.0, 1.0) * 0.16
        var sample := clampf((tone * 0.78 + breath) * envelope * volume, -1.0, 1.0)
        bytes.encode_s16(i * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.stereo = false
    stream.data = bytes
    return stream

func _play_groan():
    if is_instance_valid(groan_audio) and not groan_audio.playing:
        groan_audio.pitch_scale = randf_range(0.88, 1.12)
        groan_audio.play()

func _physics_process(delta):
    if dead:
        return
    if not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player")
        if not is_instance_valid(player):
            return
    attack_timer = maxf(0.0, attack_timer - delta)
    var to_player = player.global_position - global_position
    to_player.y = 0
    var distance = to_player.length()
    if distance > attack_distance:
        var direction = to_player.normalized()
        velocity.x = direction.x * move_speed
        velocity.z = direction.z * move_speed
        if direction.length() > 0.1:
            look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z))
    else:
        velocity.x = move_toward(velocity.x, 0, move_speed)
        velocity.z = move_toward(velocity.z, 0, move_speed)
        if attack_timer <= 0:
            attack_timer = attack_rate
            if is_instance_valid(external_animation_player):
                external_animation_lock = 0.7
                current_external_animation = ""
                _play_external_animation("Zombie Attack")
            if is_instance_valid(attack_audio):
                attack_audio.pitch_scale = randf_range(0.9, 1.12)
                attack_audio.play()
            if player.has_method("take_damage"):
                player.take_damage(damage)
    if not is_on_floor():
        velocity.y -= 18.0 * delta
    else:
        velocity.y = 0
    move_and_slide()

func take_damage(amount: int):
    if dead:
        return
    health -= amount
    if health <= 0:
        dead = true
        velocity = Vector3.ZERO
        get_tree().call_group("game", "zombie_killed")
        var collision = get_node_or_null("CollisionShape3D")
        if is_instance_valid(collision):
            collision.set_deferred("disabled", true)
        var fall = create_tween()
        fall.set_parallel(true)
        fall.tween_property(self, "rotation:z", randf_range(-1.25, 1.25), 0.42)
        fall.tween_property(self, "position:y", -0.65, 0.42)
        fall.tween_property(self, "scale", Vector3(0.92, 0.92, 0.92), 0.42)
        fall.chain().tween_callback(queue_free)
