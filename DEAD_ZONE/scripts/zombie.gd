extends CharacterBody3D

@export var health := 100
@export var move_speed := 1.25
@export var attack_distance := 1.65
@export var damage := 8
@export var attack_rate := 1.5

var player: Node3D
var attack_timer := 0.0
var dead := false
var animation_clock := 0.0
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var body_mesh: MeshInstance3D
var head_mesh: MeshInstance3D

func _ready():
    add_to_group("zombies")
    player = get_tree().get_first_node_in_group("player")
    _build_zombie_rig()

func _process(delta):
    if dead:
        return
    animation_clock += delta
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
    limb_mat.albedo_color = Color(0.19, 0.25, 0.20)
    limb_mat.roughness = 0.98
    body_mesh = get_node_or_null("Body")
    head_mesh = get_node_or_null("Head")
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
