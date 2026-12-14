extends CharacterBody3D

@export var speed: float = 5.2
@export var acceleration: float = 18.0
@export var gravity: float = 18.0
@export var jump_force: float = 6.0
@export var look_sensitivity: float = 0.006

@onready var pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

var touch_move := Vector2.ZERO
var jump_requested := false
var look_touch_id := -1
var yaw := 0.0
var pitch := -0.22

func _ready() -> void:
    _build_touch_controls()
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    var keyboard := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    var move_input := keyboard if keyboard.length() > 0.05 else touch_move
    var forward := -pivot.global_transform.basis.z
    var right := pivot.global_transform.basis.x
    var direction := right * move_input.x + forward * -move_input.y
    direction.y = 0.0
    direction = direction.normalized()

    velocity.x = move_toward(velocity.x, direction.x * speed, acceleration * delta)
    velocity.z = move_toward(velocity.z, direction.z * speed, acceleration * delta)
    if not is_on_floor():
        velocity.y -= gravity * delta
    elif jump_requested or Input.is_action_just_pressed("ui_accept"):
        velocity.y = jump_force
    jump_requested = false
    move_and_slide()

    if direction.length() > 0.1:
        rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 9.0)

func _input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _rotate_camera(event.relative)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    elif event is InputEventScreenTouch:
        if event.pressed and event.position.x > get_viewport().size.x * 0.40:
            look_touch_id = event.index
        elif not event.pressed and event.index == look_touch_id:
            look_touch_id = -1
    elif event is InputEventScreenDrag and event.index == look_touch_id:
        _rotate_camera(event.relative)

func _rotate_camera(relative: Vector2) -> void:
    yaw -= relative.x * look_sensitivity
    pitch = clamp(pitch - relative.y * look_sensitivity, -0.85, 0.25)
    pivot.rotation.y = yaw
    camera.rotation.x = pitch

func _build_touch_controls() -> void:
    var layer := CanvasLayer.new()
    layer.name = "TouchControls"
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    layer.add_child(root)

    var pad := Control.new()
    pad.position = Vector2(24, -176)
    pad.anchor_top = 1.0
    pad.anchor_bottom = 1.0
    pad.custom_minimum_size = Vector2(166, 150)
    root.add_child(pad)
    _add_move_button(pad, "▲", Vector2(56, 0), Vector2(0, -1))
    _add_move_button(pad, "▼", Vector2(56, 96), Vector2(0, 1))
    _add_move_button(pad, "◀", Vector2(0, 48), Vector2(-1, 0))
    _add_move_button(pad, "▶", Vector2(112, 48), Vector2(1, 0))

    var jump := Button.new()
    jump.text = "قفز"
    jump.position = Vector2(-116, -112)
    jump.anchor_left = 1.0
    jump.anchor_right = 1.0
    jump.anchor_top = 1.0
    jump.anchor_bottom = 1.0
    jump.custom_minimum_size = Vector2(92, 76)
    jump.add_theme_font_size_override("font_size", 22)
    root.add_child(jump)
    jump.button_down.connect(func(): jump_requested = true)

func _add_move_button(parent: Control, caption: String, pos: Vector2, dir: Vector2) -> void:
    var button := Button.new()
    button.text = caption
    button.position = pos
    button.custom_minimum_size = Vector2(54, 54)
    button.add_theme_font_size_override("font_size", 22)
    parent.add_child(button)
    button.button_down.connect(func(): touch_move = dir)
    button.button_up.connect(func(): touch_move = Vector2.ZERO)
