extends CharacterBody3D

@export var health := 100
@export var move_speed := 1.25
@export var attack_distance := 1.65
@export var damage := 8
@export var attack_rate := 1.5

var player: Node3D
var zombie_type := "walker"
var skin_color := Color(0.19, 0.25, 0.20)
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

func configure_variant(kind: String):
    zombie_type = kind
    match zombie_type:
        "runner":
            health = 72
            move_speed = 2.15
            attack_distance = 1.55
            damage = 7
            attack_rate = 1.15
            skin_color = Color(0.34, 0.22, 0.18)
        "brute":
            health = 230
            move_speed = 0.82
            attack_distance = 1.9
            damage = 19
            attack_rate = 2.0
            skin_color = Color(0.25, 0.16, 0.20)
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
    var swing = sin(animation_clock * (8.0 if moving else 2.0)) * (0.48 if moving else 0.035)
    if is_instance_valid(left_arm):
        left_arm.rotation.x = swing
        right_arm.rotation.x = -swing
        left_leg.rotation.x = -swing * 0.8
        right_leg.rotation.x = swing * 0.8
        body_mesh.position.y = 1.0 + absf(sin(animation_clock * 8.0)) * (0.045 if moving else 0.012)
        head_mesh.rotation.z = sin(animation_clock * 2.2) * 0.06

func _build_zombie_rig():
    var limb_mat = StandardMaterial3D.new()
    limb_mat.albedo_color = skin_color
    limb_mat.roughness = 0.98
    body_mesh = get_node_or_null("Body")
    head_mesh = get_node_or_null("Head")
    if is_instance_valid(body_mesh):
        body_mesh.material_override = limb_mat
    if is_instance_valid(head_mesh):
        head_mesh.material_override = limb_mat
    left_arm = _make_limb("Braço esquerdo", Vector3(-0.48, 1.55, 0), limb_mat, 0.16, 0.72)
    right_arm = _make_limb("Braço direito", Vector3(0.48, 1.55, 0), limb_mat, 0.16, 0.72)
    left_leg = _make_limb("Perna esquerda", Vector3(-0.22, 0.48, 0), limb_mat, 0.19, 0.72)
    right_leg = _make_limb("Perna direita", Vector3(0.22, 0.48, 0), limb_mat, 0.19, 0.72)

func _make_limb(label: String, pos: Vector3, mat: Material, radius: float, height: float) -> Node3D:
    var pivot = Node3D.new()
    pivot.name = label
    pivot.position = pos
    add_child(pivot)
    var mesh_instance = MeshInstance3D.new()
    var capsule = CapsuleMesh.new()
    capsule.radius = radius
    capsule.height = height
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
    attack_audio = AudioStreamPlayer3D.new()
    attack_audio.name = "GrunhidoAtaque"
    attack_audio.volume_db = -1.0
    attack_audio.max_distance = 18.0
    attack_audio.unit_size = 5.0
    add_child(attack_audio)
    attack_audio.stream = _make_groan(118.0, 0.38, 0.7)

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
