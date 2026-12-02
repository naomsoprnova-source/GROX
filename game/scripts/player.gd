extends CharacterBody3D

@export var speed: float = 5.0
@export var acceleration: float = 18.0
@export var gravity: float = 18.0
@export var jump_force: float = 6.0

@onready var camera: Camera3D = $CameraPivot/Camera3D

func _physics_process(delta: float) -> void:
    var input_dir := Input.get_vector(
        "ui_left",
        "ui_right",
        "ui_up",
        "ui_down"
    )

    var direction := (
        camera.global_transform.basis.x * input_dir.x
        + camera.global_transform.basis.z * input_dir.y
    )

    direction.y = 0.0
    direction = direction.normalized()

    velocity.x = move_toward(
        velocity.x,
        direction.x * speed,
        acceleration * delta
    )

    velocity.z = move_toward(
        velocity.z,
        direction.z * speed,
        acceleration * delta
    )

    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("ui_accept"):
        velocity.y = jump_force

    move_and_slide()
