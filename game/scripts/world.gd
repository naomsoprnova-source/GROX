extends Node3D

var mission_started := false
var mission_complete := false
var hud_label: Label
var player: CharacterBody3D

func _ready() -> void:
    player = get_node_or_null("Player")
    _build_environment()
    _build_city()
    _build_mission()
    _build_hud()

func _material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    return mat

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, color: Color, solid: bool = true) -> void:
    var body: Node3D
    if solid:
        var static_body := StaticBody3D.new()
        static_body.name = name
        parent.add_child(static_body)
        static_body.position = pos
        var shape := CollisionShape3D.new()
        var box_shape := BoxShape3D.new()
        box_shape.size = size
        shape.shape = box_shape
        static_body.add_child(shape)
        var mesh_node := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = size
        mesh.material = _material(color)
        mesh_node.mesh = mesh
        static_body.add_child(mesh_node)
    else:
        var mesh_node := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = size
        mesh.material = _material(color)
        mesh_node.mesh = mesh
        parent.add_child(mesh_node)
        mesh_node.position = pos

func _build_environment() -> void:
    var world_env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.25, 0.38)
    sky_mat.sky_horizon_color = Color(0.72, 0.66, 0.52)
    sky_mat.ground_bottom_color = Color(0.12, 0.14, 0.12)
    sky_mat.ground_horizon_color = Color(0.45, 0.39, 0.29)
    sky.sky_material = sky_mat
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.62, 0.67, 0.72)
    environment.ambient_light_energy = 0.65
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = environment
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)

func _build_city() -> void:
    _box(self, "DesertGround", Vector3(0, -0.65, 0), Vector3(180, 1, 180), Color(0.48, 0.39, 0.27))
    _box(self, "MainRoad", Vector3(0, -0.12, 0), Vector3(13, 0.12, 150), Color(0.10, 0.11, 0.12), false)
    _box(self, "CrossRoad", Vector3(0, -0.10, 0), Vector3(150, 0.14, 11), Color(0.12, 0.13, 0.14), false)

    var rng := RandomNumberGenerator.new()
    rng.seed = 481516
    var palette := [Color(0.68, 0.57, 0.43), Color(0.76, 0.68, 0.54), Color(0.48, 0.43, 0.36), Color(0.61, 0.64, 0.62)]
    for x in range(-3, 4):
        for z in range(-3, 4):
            if abs(x) <= 1 and abs(z) <= 1:
                continue
            var h := rng.randf_range(5.0, 13.0)
            var w := rng.randf_range(7.0, 11.0)
            var d := rng.randf_range(7.0, 11.0)
            var px := float(x) * 21.0 + rng.randf_range(-2.0, 2.0)
            var pz := float(z) * 21.0 + rng.randf_range(-2.0, 2.0)
            _box(self, "Building_%d_%d" % [x, z], Vector3(px, h * 0.5, pz), Vector3(w, h, d), palette[rng.randi_range(0, palette.size() - 1)])
            _box(self, "Roof_%d_%d" % [x, z], Vector3(px, h + 0.15, pz), Vector3(w * 0.7, 0.3, d * 0.7), Color(0.30, 0.28, 0.24), false)

    for i in range(-6, 7):
        _box(self, "RoadMark_%d" % i, Vector3(0, -0.025, float(i) * 10.0), Vector3(0.22, 0.025, 4.0), Color(0.88, 0.78, 0.48), false)

func _build_mission() -> void:
    var marker := MeshInstance3D.new()
    marker.name = "MissionMarker"
    var mesh := CylinderMesh.new()
    mesh.top_radius = 1.25
    mesh.bottom_radius = 1.25
    mesh.height = 0.12
    marker.mesh = mesh
    marker.material_override = _material(Color(0.95, 0.66, 0.12))
    marker.position = Vector3(0, 0.12, -18)
    add_child(marker)

    var beacon := OmniLight3D.new()
    beacon.position = Vector3(0, 2.4, -18)
    beacon.light_color = Color(1.0, 0.62, 0.12)
    beacon.light_energy = 1.8
    beacon.omni_range = 7
    add_child(beacon)

    var npc := CharacterBody3D.new()
    npc.name = "MissionGuide"
    npc.position = Vector3(3, 0.9, -18)
    add_child(npc)
    var capsule := MeshInstance3D.new()
    var capsule_mesh := CapsuleMesh.new()
    capsule_mesh.radius = 0.42
    capsule_mesh.height = 1.8
    capsule.mesh = capsule_mesh
    capsule.material_override = _material(Color(0.18, 0.34, 0.40))
    npc.add_child(capsule)

    var trigger := Area3D.new()
    trigger.name = "MissionTrigger"
    trigger.position = Vector3(0, 1.0, -18)
    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 3.2
    collision.shape = sphere
    trigger.add_child(collision)
    add_child(trigger)
    trigger.body_entered.connect(_on_mission_area_entered)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(18, 16)
    panel.custom_minimum_size = Vector2(310, 86)
    layer.add_child(panel)
    hud_label = Label.new()
    hud_label.text = "GROX  |  حيّ النخيل\nالمهمة: توجّه إلى علامة الضوء وابدأ رحلتك."
    hud_label.add_theme_font_size_override("font_size", 17)
    panel.add_child(hud_label)

func _on_mission_area_entered(body: Node3D) -> void:
    if body == player and not mission_started:
        mission_started = true
        hud_label.text = "المهمة بدأت: ابحث عن جهاز الإرسال قرب الطريق الرئيسي."
        var objective := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.75
        sphere.height = 1.5
        objective.mesh = sphere
        objective.material_override = _material(Color(0.18, 0.85, 0.68), 0.35)
        objective.position = Vector3(0, 0.9, -55)
        add_child(objective)
        objective.name = "RadioObjective"
        var area := Area3D.new()
        area.position = Vector3(0, 1.0, -55)
        var shape_node := CollisionShape3D.new()
        var shape := SphereShape3D.new()
        shape.radius = 2.5
        shape_node.shape = shape
        area.add_child(shape_node)
        add_child(area)
        area.body_entered.connect(_on_objective_collected)

func _on_objective_collected(body: Node3D) -> void:
    if body == player and not mission_complete:
        mission_complete = true
        hud_label.text = "اكتملت المهمة! تم العثور على جهاز الإرسال.\nGROX — بداية الحكاية."
