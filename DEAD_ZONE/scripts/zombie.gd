extends CharacterBody3D

@export var health := 100
@export var move_speed := 1.65
@export var attack_distance := 1.65
@export var damage := 12
@export var attack_rate := 1.25

var player: Node3D
var attack_timer := 0.0
var dead := false

func _ready():
    add_to_group("zombies")
    player = get_tree().get_first_node_in_group("player")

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
        get_tree().call_group("game", "zombie_killed")
        queue_free()
