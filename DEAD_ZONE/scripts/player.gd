extends CharacterBody3D

@export var walk_speed := 4.5
@export var mouse_sensitivity := 0.002
@export var touch_sensitivity := 0.004
@export var gravity := 18.0
@export var max_health := 150
@export var ammo := 12

var health := 100
var look_touch_id := -1
var look_last := Vector2.ZERO
var fire_cooldown := 0.0
var dead := false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var weapon_ray: RayCast3D = $Head/Camera3D/WeaponRay

func _ready():
    health = max_health
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    weapon_ray.target_position = Vector3(0, 0, -45)
    weapon_ray.enabled = true

func _unhandled_input(event):
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        head.rotate_x(-event.relative.y * mouse_sensitivity)
        head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
    elif event is InputEventScreenTouch:
        if event.pressed and event.position.x > get_viewport().size.x * 0.42:
            look_touch_id = event.index
            look_last = event.position
        elif not event.pressed and event.index == look_touch_id:
            look_touch_id = -1
    elif event is InputEventScreenDrag and event.index == look_touch_id:
        var delta = event.position - look_last
        look_last = event.position
        rotate_y(-delta.x * touch_sensitivity)
        head.rotate_x(-delta.y * touch_sensitivity)
        head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _physics_process(delta):
    if dead:
        return
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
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

func shoot():
    if dead:
        return
    if fire_cooldown > 0 or ammo <= 0:
        return
    fire_cooldown = 0.28
    ammo -= 1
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
    ammo = 12
    get_tree().call_group("hud", "update_ammo", ammo)
