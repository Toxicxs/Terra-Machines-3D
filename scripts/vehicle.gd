extends CharacterBody3D
class_name ConstructionVehicle

@export var drive_speed: float = 12.0
@export var reverse_speed: float = 5.0
@export var turn_speed: float = 1.35
var throttle := 0.0
var steering := 0.0
var gravity := 22.0

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta
    var target_speed := drive_speed if throttle >= 0.0 else reverse_speed
    var forward := -global_transform.basis.z
    velocity.x = forward.x * throttle * target_speed
    velocity.z = forward.z * throttle * target_speed
    if absf(throttle) > 0.03:
        rotate_y(-steering * turn_speed * delta * signf(throttle))
    move_and_slide()
