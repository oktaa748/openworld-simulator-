extends Node3D

# OpenWorld Driving Simulator - prototype 0.1
# Placeholder geometry is generated in code so the project can run without imported assets.

var car: VehicleBody3D
var camera: Camera3D
var speed_label: Label
var steer_value := 0.0
var throttle_value := 0.0
var brake_value := 0.0

const ENGINE_POWER := 1800.0
const BRAKE_POWER := 45.0
const MAX_STEER := 0.42

func _ready() -> void:
    _build_world()
    _build_car()
    _build_camera()
    _build_mobile_ui()

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.62, 0.70, 0.82)
    env.ambient_light_energy = 0.8
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

    _add_box("Ground", Vector3(0, -0.55, 0), Vector3(180, 1, 420), Color(0.19, 0.34, 0.20), true)
    _add_box("Main asphalt road", Vector3(0, 0.02, -12), Vector3(15, 0.12, 390), Color(0.075, 0.085, 0.10), false)

    # Road shoulders and lane markings.
    _add_box("Left shoulder", Vector3(-8.2, 0.0, -12), Vector3(1.2, 0.16, 390), Color(0.42, 0.42, 0.40), false)
    _add_box("Right shoulder", Vector3(8.2, 0.0, -12), Vector3(1.2, 0.16, 390), Color(0.42, 0.42, 0.40), false)
    for z in range(-202, 190, 12):
        _add_box("Center line", Vector3(0, 0.095, float(z)), Vector3(0.16, 0.025, 5.0), Color(0.95, 0.88, 0.55), false)

    # Simple roadside scenery.
    for i in range(18):
        var z_pos := -180.0 + float(i) * 20.0
        _add_tree(Vector3(-13.0 - float(i % 3) * 2.0, 0, z_pos))
        _add_tree(Vector3(13.0 + float(i % 2) * 2.0, 0, z_pos - 8.0))

    # Distant low-rise buildings establish a first open-world setting.
    for i in range(8):
        var z_pos := -115.0 + float(i) * 32.0
        _add_building(Vector3(-27.0, 0, z_pos), Vector3(12, 10 + float(i % 3) * 4, 15))
        _add_building(Vector3(29.0, 0, z_pos - 12.0), Vector3(14, 13 + float(i % 2) * 5, 17))

func _add_box(label: String, pos: Vector3, size: Vector3, color: Color, collision: bool) -> void:
    var body: StaticBody3D
    if collision:
        body = StaticBody3D.new()
    else:
        body = StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.92
    mesh_instance.material_override = material
    body.add_child(mesh_instance)
    if collision:
        var shape_node := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        shape_node.shape = shape
        body.add_child(shape_node)
    add_child(body)

func _add_tree(pos: Vector3) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.22
    trunk_mesh.bottom_radius = 0.32
    trunk_mesh.height = 2.8
    trunk.mesh = trunk_mesh
    trunk.position = pos + Vector3(0, 1.4, 0)
    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.25, 0.16, 0.10)
    trunk.material_override = bark
    add_child(trunk)

    var crown := MeshInstance3D.new()
    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.7
    crown_mesh.height = 3.4
    crown.mesh = crown_mesh
    crown.position = pos + Vector3(0, 3.8, 0)
    var leaves := StandardMaterial3D.new()
    leaves.albedo_color = Color(0.12, 0.32, 0.16)
    crown.material_override = leaves
    add_child(crown)

func _add_building(pos: Vector3, size: Vector3) -> void:
    var building := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    building.mesh = mesh
    building.position = pos + Vector3(0, size.y * 0.5, 0)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.34, 0.39, 0.46)
    mat.roughness = 0.85
    building.material_override = mat
    add_child(building)

func _build_car() -> void:
    car = VehicleBody3D.new()
    car.name = "PlayerCar"
    car.mass = 1250.0
    car.position = Vector3(0, 1.1, 5)
    car.rotation.y = PI
    car.center_of_mass = Vector3(0, -0.45, 0)
    car.engine_force = 0.0
    car.brake = 0.0
    car.steering = 0.0
    add_child(car)

    var chassis_shape := CollisionShape3D.new()
    var chassis_box := BoxShape3D.new()
    chassis_box.size = Vector3(1.8, 0.55, 4.0)
    chassis_shape.shape = chassis_box
    chassis_shape.position = Vector3(0, 0.15, 0)
    car.add_child(chassis_shape)

    # Smooth sports-car silhouette built from ellipsoid meshes.
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.72, 0.035, 0.025)
    paint.metallic = 0.78
    paint.roughness = 0.2
    _add_car_ellipsoid(Vector3(0, 0.18, 0), Vector3(1.02, 0.31, 2.08), paint)
    _add_car_ellipsoid(Vector3(0, 0.28, -1.18), Vector3(0.88, 0.22, 0.92), paint)
    _add_car_ellipsoid(Vector3(0, 0.30, 1.35), Vector3(0.88, 0.22, 0.58), paint)

    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.035, 0.075, 0.095, 0.92)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.metallic = 0.35
    glass.roughness = 0.12
    _add_car_ellipsoid(Vector3(0, 0.72, -0.12), Vector3(0.72, 0.48, 1.02), glass)

    var lamp := StandardMaterial3D.new()
    lamp.albedo_color = Color(0.82, 0.94, 1.0)
    lamp.emission_enabled = true
    lamp.emission = Color(0.55, 0.78, 1.0)
    _add_car_ellipsoid(Vector3(-0.68, 0.22, -2.0), Vector3(0.22, 0.07, 0.045), lamp)
    _add_car_ellipsoid(Vector3(0.68, 0.22, -2.0), Vector3(0.22, 0.07, 0.045), lamp)

    var tail_lamp := StandardMaterial3D.new()
    tail_lamp.albedo_color = Color(1.0, 0.025, 0.015)
    tail_lamp.emission_enabled = true
    tail_lamp.emission = Color(0.8, 0.015, 0.008)
    _add_car_ellipsoid(Vector3(-0.68, 0.25, 2.0), Vector3(0.22, 0.07, 0.045), tail_lamp)
    _add_car_ellipsoid(Vector3(0.68, 0.25, 2.0), Vector3(0.22, 0.07, 0.045), tail_lamp)

    _add_wheel(Vector3(-0.98, -0.28, -1.35), true, true)
    _add_wheel(Vector3(0.98, -0.28, -1.35), true, true)
    _add_wheel(Vector3(-0.98, -0.28, 1.35), false, true)
    _add_wheel(Vector3(0.98, -0.28, 1.35), false, true)

func _add_car_ellipsoid(pos: Vector3, dimensions: Vector3, material: Material) -> void:
    var part := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    part.mesh = sphere
    part.position = pos
    part.scale = dimensions
    part.material_override = material
    car.add_child(part)

func _add_wheel(pos: Vector3, steering_wheel: bool, traction_wheel: bool) -> void:
    var wheel := VehicleWheel3D.new()
    wheel.position = pos
    wheel.wheel_radius = 0.38
    wheel.wheel_rest_length = 0.18
    wheel.suspension_travel = 0.2
    wheel.suspension_stiffness = 45.0
    wheel.damping_compression = 1.2
    wheel.damping_relaxation = 1.5
    wheel.use_as_steering = steering_wheel
    wheel.use_as_traction = traction_wheel
    car.add_child(wheel)

    var wheel_visual := MeshInstance3D.new()
    var wheel_mesh := CylinderMesh.new()
    wheel_mesh.top_radius = 0.36
    wheel_mesh.bottom_radius = 0.36
    wheel_mesh.height = 0.22
    wheel_visual.mesh = wheel_mesh
    wheel_visual.rotation_degrees.z = 90
    var rubber := StandardMaterial3D.new()
    rubber.albedo_color = Color(0.025, 0.025, 0.028)
    wheel_visual.material_override = rubber
    wheel.add_child(wheel_visual)

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.name = "FollowCamera"
    camera.current = true
    camera.fov = 75.0
    add_child(camera)

func _build_mobile_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    var panel := PanelContainer.new()
    panel.position = Vector2(18, 18)
    panel.custom_minimum_size = Vector2(180, 58)
    layer.add_child(panel)

    speed_label = Label.new()
    speed_label.text = "0 km/j"
    speed_label.add_theme_font_size_override("font_size", 24)
    panel.add_child(speed_label)

    _make_hold_button(layer, "◀", Vector2(24, -116), "steer_left")
    _make_hold_button(layer, "▶", Vector2(112, -116), "steer_right")
    _make_hold_button(layer, "GAS", Vector2(-180, -116), "accelerate")
    _make_hold_button(layer, "REM", Vector2(-88, -116), "brake")

func _make_hold_button(parent: CanvasLayer, caption: String, offset: Vector2, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(82, 82)
    button.anchor_left = 1.0 if offset.x < 0 else 0.0
    button.anchor_right = 1.0 if offset.x < 0 else 0.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    parent.add_child(button)
    button.button_down.connect(func(): _set_action(action, true))
    button.button_up.connect(func(): _set_action(action, false))

func _set_action(action: String, pressed: bool) -> void:
    match action:
        "accelerate":
            throttle_value = 1.0 if pressed else 0.0
        "brake":
            brake_value = 1.0 if pressed else 0.0
        "steer_left":
            steer_value = -1.0 if pressed else 0.0
        "steer_right":
            steer_value = 1.0 if pressed else 0.0

func _physics_process(delta: float) -> void:
    if not is_instance_valid(car):
        return

    var keyboard_throttle := Input.get_action_strength("accelerate")
    var keyboard_brake := Input.get_action_strength("brake")
    var keyboard_steer := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")

    var throttle := maxf(throttle_value, keyboard_throttle)
    var brake_input := maxf(brake_value, keyboard_brake)
    var steer_input := steer_value if absf(steer_value) > 0.01 else keyboard_steer

    car.engine_force = throttle * ENGINE_POWER
    car.brake = brake_input * BRAKE_POWER
    car.steering = lerpf(car.steering, steer_input * MAX_STEER, minf(delta * 5.0, 1.0))

    var speed_kmh := car.linear_velocity.length() * 3.6
    speed_label.text = str(roundi(speed_kmh)) + " km/j | GAS: " + str(snappedf(throttle, 0.1)) + " | FORCE: " + str(roundi(car.engine_force))

    var camera_offset := car.global_transform.basis * Vector3(0, 3.4, 7.8)
    var target := car.global_position + camera_offset
    camera.global_position = camera.global_position.lerp(target, minf(delta * 4.0, 1.0))
    camera.look_at(car.global_position + Vector3(0, 0.7, 0), Vector3.UP)
