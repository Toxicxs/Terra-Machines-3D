extends CharacterBody3D
class_name ConstructionVehicle

@export var drive_speed: float = 12.0
@export var reverse_speed: float = 5.0
@export var turn_speed: float = 1.35
var throttle := 0.0
var steering := 0.0
var gravity := 22.0
@export var acceleration: float = 8.0
@export var braking: float = 13.0

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta
    var target_speed := drive_speed if throttle >= 0.0 else reverse_speed
    var forward := -global_transform.basis.z
    var desired_horizontal := forward * throttle * target_speed
    var horizontal := Vector3(velocity.x, 0.0, velocity.z)
    var rate := acceleration if absf(throttle) > 0.03 else braking
    horizontal = horizontal.move_toward(desired_horizontal, rate * delta)
    velocity.x = horizontal.x
    velocity.z = horizontal.z
    var speed_ratio := clampf(horizontal.length() / drive_speed, 0.0, 1.0)
    if speed_ratio > 0.02:
        rotate_y(-steering * turn_speed * delta * speed_ratio * (1.0 if throttle >= 0.0 else -1.0))
    move_and_slide()
