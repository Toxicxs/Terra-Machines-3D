extends CharacterBody3D

@export var walk_speed := 4.5
@export var mouse_sensitivity := 0.002
@export var touch_sensitivity := 0.004
@export var gravity := 18.0
@export var max_health := 150
@export var ammo := 12

var health := 100
@export var reserve_ammo := 36
@export var medkits := 0
var look_touch_id := -1
var look_last := Vector2.ZERO
var fire_cooldown := 0.0
var dead := false
var muzzle_timer := 0.0
var weapon_root: Node3D
var muzzle_flash: OmniLight3D
var fire_audio: AudioStreamPlayer
var reload_audio: AudioStreamPlayer
var dry_audio: AudioStreamPlayer

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var weapon_ray: RayCast3D = $Head/Camera3D/WeaponRay

func _ready():
    health = max_health
    call_deferred("_sync_hud")
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    weapon_ray.target_position = Vector3(0, 0, -45)
    weapon_ray.enabled = true
    _build_weapon()
    _build_audio()

func _unhandled_input(event):
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        head.rotate_x(-event.relative.y * mouse_sensitivity)
        head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _sync_hud():
    get_tree().call_group("hud", "update_health", health)
    get_tree().call_group("hud", "update_ammo", ammo)
    get_tree().call_group("hud", "update_inventory", reserve_ammo, medkits)

func look_by_touch(delta: Vector2):
    if dead:
        return
    rotate_y(-delta.x * touch_sensitivity)
    head.rotate_x(-delta.y * touch_sensitivity)
    head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _physics_process(delta):
    if dead:
        return
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    muzzle_timer = maxf(0.0, muzzle_timer - delta)
    if is_instance_valid(muzzle_flash):
        muzzle_flash.visible = muzzle_timer > 0.0
    var input_dir = Vector2(
        Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
        Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    )
    if input_dir.length() < 0.1:
        var huds = get_tree().get_nodes_in_group("hud")
        if not huds.is_empty() and huds[0].has_method("get_move_vector"):
            input_dir = huds[0].get_move_vector()
    input_dir = input_dir.limit_length()
    var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    velocity.x = direction.x * walk_speed
    velocity.z = direction.z * walk_speed
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0
    move_and_slide()
    if Input.is_action_just_pressed("fire"):
        shoot()

func _build_weapon():
    weapon_root = Node3D.new()
    weapon_root.name = "Pistola_3D"
    weapon_root.position = Vector3(0.27, -0.24, -0.48)
    camera.add_child(weapon_root)
    var dark_metal = _material(Color(0.105, 0.12, 0.13), 0.32, 0.72)
    var slide_metal = _material(Color(0.28, 0.30, 0.31), 0.24, 0.82)
    var grip_mat = _material(Color(0.055, 0.045, 0.035), 0.92, 0.0)
    _add_box(weapon_root, "Corpo", Vector3(0.0, 0.035, 0.0), Vector3(0.105, 0.13, 0.34), dark_metal)
    _add_box(weapon_root, "Ferrolho", Vector3(0.0, 0.105, -0.025), Vector3(0.092, 0.075, 0.31), slide_metal)
    _add_box(weapon_root, "Cano", Vector3(0.0, 0.055, -0.205), Vector3(0.047, 0.047, 0.12), dark_metal)
    _add_box(weapon_root, "Empunhadura", Vector3(0.0, -0.105, 0.075), Vector3(0.085, 0.22, 0.12), grip_mat, deg_to_rad(-12))
    _add_box(weapon_root, "GuardaMato", Vector3(0.0, -0.055, -0.035), Vector3(0.075, 0.018, 0.105), slide_metal)
    _add_box(weapon_root, "MiraFrontal", Vector3(0.0, 0.15, -0.16), Vector3(0.018, 0.025, 0.025), slide_metal)
    muzzle_flash = OmniLight3D.new()
    muzzle_flash.name = "ClarãoDoDisparo"
    muzzle_flash.position = Vector3(0, 0.06, -0.28)
    muzzle_flash.light_color = Color(1.0, 0.68, 0.25)
    muzzle_flash.light_energy = 2.2
    muzzle_flash.omni_range = 3.5
    muzzle_flash.visible = false
    weapon_root.add_child(muzzle_flash)

func _material(color: Color, roughness_value: float, metallic_value: float) -> StandardMaterial3D:
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness_value
    mat.metallic = metallic_value
    return mat

func _add_box(parent: Node3D, label: String, pos: Vector3, dimensions: Vector3, mat: Material, tilt: float = 0.0):
    var mesh_node = MeshInstance3D.new()
    mesh_node.name = label
    var mesh = BoxMesh.new()
    mesh.size = dimensions
    mesh.material = mat
    mesh_node.mesh = mesh
    mesh_node.position = pos
    mesh_node.rotation.x = tilt
    parent.add_child(mesh_node)

func _build_audio():
    fire_audio = AudioStreamPlayer.new()
    fire_audio.name = "SomDisparo"
    fire_audio.volume_db = -5.0
    camera.add_child(fire_audio)
    fire_audio.stream = _make_sound(105.0, 0.19, 0.85, 0.72)
    reload_audio = AudioStreamPlayer.new()
    reload_audio.name = "SomRecarga"
    reload_audio.volume_db = -7.0
    camera.add_child(reload_audio)
    reload_audio.stream = _make_sound(620.0, 0.32, 0.42, 0.18)
    dry_audio = AudioStreamPlayer.new()
    dry_audio.name = "SomSemMunicao"
    dry_audio.volume_db = -10.0
    camera.add_child(dry_audio)
    dry_audio.stream = _make_sound(850.0, 0.07, 0.22, 0.0)

func _make_sound(frequency: float, duration: float, volume: float, noise_mix: float) -> AudioStreamWAV:
    var rate := 22050
    var count := int(rate * duration)
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    for i in range(count):
        var t := float(i) / float(rate)
        var envelope := pow(1.0 - float(i) / float(count), 2.2)
        var tone := sin(TAU * frequency * t) * (1.0 - noise_mix)
        var noise := randf_range(-1.0, 1.0) * noise_mix
        var sample := clampf((tone + noise) * envelope * volume, -1.0, 1.0)
        bytes.encode_s16(i * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.stereo = false
    stream.data = bytes
    return stream

func shoot():
    if dead:
        return
    if fire_cooldown > 0:
        return
    if ammo <= 0:
        if not dry_audio.playing:
            dry_audio.play()
        return
    fire_cooldown = 0.28
    ammo -= 1
    if fire_audio:
        fire_audio.play()
    muzzle_timer = 0.055
    if is_instance_valid(weapon_root):
        var recoil = weapon_root.position
        weapon_root.position.z = recoil.z + 0.055
        var tween = create_tween()
        tween.tween_property(weapon_root, "position", recoil, 0.12)
    if weapon_ray.is_colliding():
        var hit = weapon_ray.get_collider()
        if hit and hit.has_method("take_damage"):
            hit.take_damage(34)
    get_tree().call_group("hud", "update_ammo", ammo)

func take_damage(amount: int):
    if dead:
        return
    health = max(0, health - amount)
    get_tree().call_group("hud", "update_health", health)
    if health <= 0:
        dead = true
        velocity = Vector3.ZERO
        get_tree().call_group("hud", "show_message", "VOCÊ MORREU — TOQUE NA TELA PARA RECOMEÇAR")

func is_dead() -> bool:
    return dead

func reload_weapon():
    if dead or ammo >= 12 or reserve_ammo <= 0:
        return
    var needed := 12 - ammo
    var loaded := mini(needed, reserve_ammo)
    ammo += loaded
    reserve_ammo -= loaded
    if reload_audio:
        reload_audio.play()
    get_tree().call_group("hud", "update_ammo", ammo)
    get_tree().call_group("hud", "update_inventory", reserve_ammo, medkits)

func collect_ammo(amount: int):
    reserve_ammo += amount
    get_tree().call_group("hud", "update_inventory", reserve_ammo, medkits)
    get_tree().call_group("hud", "show_message", "MUNIÇÃO COLETADA: +%d" % amount)

func collect_medkit():
    medkits += 1
    get_tree().call_group("hud", "update_inventory", reserve_ammo, medkits)
    get_tree().call_group("hud", "show_message", "KIT MÉDICO COLETADO")

func use_medkit():
    if dead or medkits <= 0 or health >= max_health:
        return
    medkits -= 1
    health = mini(max_health, health + 45)
    get_tree().call_group("hud", "update_health", health)
    get_tree().call_group("hud", "update_inventory", reserve_ammo, medkits)
    get_tree().call_group("hud", "show_message", "KIT MÉDICO UTILIZADO")
