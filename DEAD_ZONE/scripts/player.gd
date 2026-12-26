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
@export var shotgun_ammo := 6
@export var shotgun_reserve := 18
var flashlight_battery := 100.0
var flashlight_on := false
var current_weapon := "pistol"
var shotgun_root: Node3D
var flashlight: SpotLight3D
var shotgun_audio: AudioStreamPlayer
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
var footstep_audio: AudioStreamPlayer
var heal_audio: AudioStreamPlayer
var heartbeat_audio: AudioStreamPlayer
var footstep_cooldown := 0.0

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
    _build_shotgun()
    _build_flashlight()
    _build_audio()
    _sync_equipment_hud()

func _unhandled_input(event):
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        head.rotate_x(-event.relative.y * mouse_sensitivity)
        head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _sync_hud():
    get_tree().call_group("hud", "update_health", health)
    get_tree().call_group("hud", "update_ammo", ammo)
    get_tree().call_group("hud", "update_inventory", reserve_ammo, medkits)
    _sync_equipment_hud()

func _sync_equipment_hud():
    get_tree().call_group("hud", "update_equipment", current_weapon, shotgun_ammo, shotgun_reserve, flashlight_battery, flashlight_on)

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
        muzzle_flash.visible = muzzle_timer > 0.0 and current_weapon == "pistol"
    if flashlight_on:
        flashlight_battery = maxf(0.0, flashlight_battery - delta * 4.0)
        if flashlight_battery <= 0.0:
            flashlight_on = false
            flashlight.visible = false
            get_tree().call_group("hud", "show_message", "BATERIA DA LANTERNA ESGOTADA")
            _sync_equipment_hud()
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
    footstep_cooldown = maxf(0.0, footstep_cooldown - delta)
    if is_on_floor() and input_dir.length() > 0.18 and footstep_cooldown <= 0.0:
        if is_instance_valid(footstep_audio) and not footstep_audio.playing:
            footstep_audio.pitch_scale = randf_range(0.94, 1.06)
            footstep_audio.play()
        footstep_cooldown = 0.62
    if health <= 35 and is_instance_valid(heartbeat_audio) and not heartbeat_audio.playing:
        heartbeat_audio.play()
    elif health > 35 and is_instance_valid(heartbeat_audio) and heartbeat_audio.playing:
        heartbeat_audio.stop()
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

func _build_shotgun():
    shotgun_root = Node3D.new()
    shotgun_root.name = "Espingarda_3D"
    shotgun_root.position = Vector3(0.27, -0.25, -0.52)
    shotgun_root.visible = false
    camera.add_child(shotgun_root)
    var steel = _material(Color(0.16, 0.18, 0.19), 0.3, 0.78)
    var wood = _material(Color(0.22, 0.105, 0.045), 0.86, 0.0)
    _add_box(shotgun_root, "Corpo espingarda", Vector3(0, 0.02, 0), Vector3(0.12, 0.13, 0.42), steel)
    _add_box(shotgun_root, "Cano longo", Vector3(0, 0.075, -0.31), Vector3(0.075, 0.075, 0.55), steel)
    _add_box(shotgun_root, "Coronha", Vector3(0, -0.055, 0.27), Vector3(0.105, 0.13, 0.34), wood, deg_to_rad(-8))
    _add_box(shotgun_root, "Guarda madeira", Vector3(0, -0.045, -0.16), Vector3(0.09, 0.09, 0.23), wood)

func _build_flashlight():
    flashlight = SpotLight3D.new()
    flashlight.name = "Lanterna"
    flashlight.position = Vector3(0.0, -0.08, -0.22)
    flashlight.rotation.x = deg_to_rad(-3)
    flashlight.light_color = Color(0.82, 0.9, 1.0)
    flashlight.light_energy = 2.8
    flashlight.spot_range = 24.0
    flashlight.spot_angle = 32.0
    flashlight.shadow_enabled = true
    flashlight.visible = false
    camera.add_child(flashlight)

func toggle_flashlight():
    if dead:
        return
    if not flashlight_on and flashlight_battery <= 0.0:
        get_tree().call_group("hud", "show_message", "SEM BATERIA — PROCURE UMA CÉLULA")
        return
    flashlight_on = not flashlight_on
    flashlight.visible = flashlight_on
    _sync_equipment_hud()

func collect_battery(amount: float):
    flashlight_battery = minf(100.0, flashlight_battery + amount)
    get_tree().call_group("hud", "show_message", "BATERIA COLETADA: +%d%%" % int(amount))
    _sync_equipment_hud()

func switch_weapon():
    if dead:
        return
    current_weapon = "shotgun" if current_weapon == "pistol" else "pistol"
    weapon_root.visible = current_weapon == "pistol"
    shotgun_root.visible = current_weapon == "shotgun"
    get_tree().call_group("hud", "show_message", "ESPINGARDA EQUIPADA" if current_weapon == "shotgun" else "PISTOLA EQUIPADA")
    get_tree().call_group("hud", "update_ammo", shotgun_ammo if current_weapon == "shotgun" else ammo)
    _sync_equipment_hud()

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
    shotgun_audio = AudioStreamPlayer.new()
    shotgun_audio.name = "SomEspingarda"
    shotgun_audio.volume_db = -2.0
    camera.add_child(shotgun_audio)
    shotgun_audio.stream = _make_sound(68.0, 0.42, 1.0, 0.92)

    footstep_audio = AudioStreamPlayer.new()
    footstep_audio.name = "PassosJogador"
    footstep_audio.volume_db = -12.0
    camera.add_child(footstep_audio)
    footstep_audio.stream = _make_sound(72.0, 0.16, 0.22, 0.82)

    heal_audio = AudioStreamPlayer.new()
    heal_audio.name = "SomKitMedico"
    heal_audio.volume_db = -7.0
    camera.add_child(heal_audio)
    heal_audio.stream = _make_sound(520.0, 0.28, 0.28, 0.22)

    heartbeat_audio = AudioStreamPlayer.new()
    heartbeat_audio.name = "BatimentoBaixaVida"
    heartbeat_audio.volume_db = -14.0
    camera.add_child(heartbeat_audio)
    heartbeat_audio.stream = _make_sound(48.0, 0.42, 0.35, 0.18)

    if ResourceLoader.exists("res://assets/audio/gunshot.mp3"):
        fire_audio.stream = load("res://assets/audio/gunshot.mp3")
    if ResourceLoader.exists("res://assets/audio/shotgun.mp3"):
        shotgun_audio.stream = load("res://assets/audio/shotgun.mp3")
    if ResourceLoader.exists("res://assets/audio/reload.mp3"):
        reload_audio.stream = load("res://assets/audio/reload.mp3")
    if ResourceLoader.exists("res://assets/audio/footsteps.mp3"):
        footstep_audio.stream = load("res://assets/audio/footsteps.mp3")
    if ResourceLoader.exists("res://assets/audio/heal.mp3"):
        heal_audio.stream = load("res://assets/audio/heal.mp3")
    if ResourceLoader.exists("res://assets/audio/heartbeat.mp3"):
        heartbeat_audio.stream = load("res://assets/audio/heartbeat.mp3")
        heartbeat_audio.finished.connect(_restart_heartbeat_if_needed)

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
    if dead or fire_cooldown > 0:
        return
    if current_weapon == "shotgun":
        if shotgun_ammo <= 0:
            if not dry_audio.playing:
                dry_audio.play()
            return
        shotgun_ammo -= 1
        fire_cooldown = 0.82
        shotgun_audio.play()
        if weapon_ray.is_colliding():
            var shotgun_hit = weapon_ray.get_collider()
            if shotgun_hit and shotgun_hit.has_method("take_damage"):
                shotgun_hit.take_damage(92)
        var shotgun_recoil = shotgun_root.position
        shotgun_root.position.z = shotgun_recoil.z + 0.12
        var shotgun_tween = create_tween()
        shotgun_tween.tween_property(shotgun_root, "position", shotgun_recoil, 0.2)
    else:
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
    get_tree().call_group("hud", "update_ammo", shotgun_ammo if current_weapon == "shotgun" else ammo)
    _sync_equipment_hud()

func _restart_heartbeat_if_needed():
    if health <= 35 and not dead and is_instance_valid(heartbeat_audio):
        heartbeat_audio.play()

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
    if current_weapon == "shotgun":
        if dead or shotgun_ammo >= 6 or shotgun_reserve <= 0:
            return
        var shells_needed := 6 - shotgun_ammo
        var shells_loaded := mini(shells_needed, shotgun_reserve)
        shotgun_ammo += shells_loaded
        shotgun_reserve -= shells_loaded
        if reload_audio:
            reload_audio.play()
        get_tree().call_group("hud", "update_ammo", shotgun_ammo)
        _sync_equipment_hud()
        return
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
    _sync_equipment_hud()

func collect_ammo(amount: int):
    reserve_ammo += amount
    get_tree().call_group("hud", "update_inventory", reserve_ammo, medkits)
    get_tree().call_group("hud", "show_message", "MUNIÇÃO COLETADA: +%d" % amount)

func collect_shotgun_ammo(amount: int):
    shotgun_reserve += amount
    get_tree().call_group("hud", "show_message", "CARTUCHOS COLETADOS: +%d" % amount)
    _sync_equipment_hud()

func collect_medkit():
    medkits += 1
    get_tree().call_group("hud", "update_inventory", reserve_ammo, medkits)
    _sync_equipment_hud()
    get_tree().call_group("hud", "show_message", "KIT MÉDICO COLETADO")

func use_medkit():
    if dead or medkits <= 0 or health >= max_health:
        return
    medkits -= 1
    health = mini(max_health, health + 45)
    if is_instance_valid(heal_audio):
        heal_audio.play()
    get_tree().call_group("hud", "update_health", health)
    get_tree().call_group("hud", "update_inventory", reserve_ammo, medkits)
    get_tree().call_group("hud", "show_message", "KIT MÉDICO UTILIZADO")
