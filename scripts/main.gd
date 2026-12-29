extends Node3D

# OpenWorld Driving Simulator - integrated mobile build
# Local demo profile only: no online account or password is sent anywhere.

enum Screen { LOGIN, MENU, GARAGE, DRIVE }
enum CameraMode { CHASE, COCKPIT }

const ENGINE_POWER := 1350.0
const BRAKE_POWER := 55.0
const MAX_STEER := 0.38

var screen: Screen = Screen.LOGIN
var camera_mode: CameraMode = CameraMode.CHASE
var player_name := "Driver"
var selected_car := 0
var car: VehicleBody3D
var camera: Camera3D
var speed_label: Label
var status_label: Label
var steer_value := 0.0
var throttle_value := 0.0
var brake_value := 0.0
var ui_layer: CanvasLayer
var ui_root: Control
var page: Control
var car_title: Label
var car_stats: Label
var car_index_label: Label
var drive_controls: Control
var garage_preview := false
var cars := [
    {"name":"VORTEX S", "type":"SPORT", "power":"420 HP", "speed":"280 KM/H", "color":Color(0.72,0.035,0.025), "engine":1350.0},
    {"name":"ARROW GT", "type":"GRAND TOURER", "power":"510 HP", "speed":"305 KM/H", "color":Color(0.035,0.22,0.72), "engine":1550.0},
    {"name":"TERRA X", "type":"SUV", "power":"360 HP", "speed":"220 KM/H", "color":Color(0.12,0.38,0.22), "engine":1250.0}
]

func _ready() -> void:
    _build_world()
    _build_car()
    _build_camera()
    _build_interface()
    _show_login()

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.62, 0.70, 0.82)
    env.ambient_light_energy = 0.85
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    sun.light_energy = 1.3
    sun.shadow_enabled = true
    add_child(sun)

    _add_box("World Ground", Vector3(0,-0.6,0), Vector3(220,1,520), Color(0.16,0.29,0.17), true)
    _add_box("Main Asphalt", Vector3(0,0.02,-18), Vector3(16,0.12,440), Color(0.065,0.075,0.085), false)
    _add_box("Left Shoulder", Vector3(-8.5,0, -18), Vector3(1,0.14,440), Color(0.42,0.42,0.39), false)
    _add_box("Right Shoulder", Vector3(8.5,0,-18), Vector3(1,0.14,440), Color(0.42,0.42,0.39), false)
    for z in range(-238,205,12):
        _add_box("Road Marking", Vector3(0,0.095,float(z)), Vector3(0.17,0.025,5.0), Color(0.96,0.88,0.58), false)
    for i in range(23):
        var z_pos := -220.0 + float(i)*19.0
        _add_tree(Vector3(-13.0-float(i%3)*2.0,0,z_pos))
        _add_tree(Vector3(13.0+float(i%2)*2.0,0,z_pos-8.0))
    for i in range(12):
        var bz := -160.0 + float(i)*29.0
        _add_building(Vector3(-29,0,bz),Vector3(13,12+float(i%3)*5,17))
        _add_building(Vector3(31,0,bz-12),Vector3(15,14+float(i%2)*6,19))

func _add_box(label: String, pos: Vector3, size: Vector3, color: Color, collision: bool) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.9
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
    trunk.position = pos + Vector3(0,1.4,0)
    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.25,0.16,0.10)
    trunk.material_override = bark
    add_child(trunk)
    var crown := MeshInstance3D.new()
    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.7
    crown_mesh.height = 3.4
    crown.mesh = crown_mesh
    crown.position = pos + Vector3(0,3.8,0)
    var leaves := StandardMaterial3D.new()
    leaves.albedo_color = Color(0.12,0.32,0.16)
    crown.material_override = leaves
    add_child(crown)

func _add_building(pos: Vector3, size: Vector3) -> void:
    var building := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    building.mesh = mesh
    building.position = pos + Vector3(0,size.y*0.5,0)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.34,0.39,0.46)
    mat.roughness = 0.85
    building.material_override = mat
    add_child(building)

func _build_car() -> void:
    car = VehicleBody3D.new()
    car.name = "PlayerVehicle"
    car.mass = 1380.0
    # Godot VehicleBody3D drives forward along local -Z. Keep the nose at local -Z.
    car.position = Vector3(0,1.05,5)
    car.rotation = Vector3.ZERO
    car.center_of_mass = Vector3(0,-0.48,0)
    add_child(car)

    var chassis_shape := CollisionShape3D.new()
    var chassis_box := BoxShape3D.new()
    chassis_box.size = Vector3(1.82,0.58,4.15)
    chassis_shape.shape = chassis_box
    chassis_shape.position = Vector3(0,0.12,0)
    car.add_child(chassis_shape)
    _rebuild_car_visuals()

func _clear_car_visuals() -> void:
    for child in car.get_children():
        if child is MeshInstance3D or child is VehicleWheel3D:
            child.queue_free()

func _rebuild_car_visuals() -> void:
    _clear_car_visuals()
    var paint := StandardMaterial3D.new()
    paint.albedo_color = cars[selected_car]["color"]
    paint.metallic = 0.72
    paint.roughness = 0.22
    _add_car_ellipsoid(Vector3(0,0.18,0),Vector3(1.02,0.31,2.08),paint)
    _add_car_ellipsoid(Vector3(0,0.28,-1.18),Vector3(0.88,0.22,0.92),paint)
    _add_car_ellipsoid(Vector3(0,0.30,1.35),Vector3(0.88,0.22,0.58),paint)

    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.025,0.065,0.085,0.94)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.metallic = 0.35
    glass.roughness = 0.12
    _add_car_ellipsoid(Vector3(0,0.72,-0.12),Vector3(0.72,0.48,1.02),glass)

    var lamp := StandardMaterial3D.new()
    lamp.albedo_color = Color(0.82,0.94,1.0)
    lamp.emission_enabled = true
    lamp.emission = Color(0.55,0.78,1.0)
    _add_car_ellipsoid(Vector3(-0.68,0.22,-2.0),Vector3(0.22,0.07,0.045),lamp)
    _add_car_ellipsoid(Vector3(0.68,0.22,-2.0),Vector3(0.22,0.07,0.045),lamp)

    var tail := StandardMaterial3D.new()
    tail.albedo_color = Color(1.0,0.025,0.015)
    tail.emission_enabled = true
    tail.emission = Color(0.8,0.015,0.008)
    _add_car_ellipsoid(Vector3(-0.68,0.25,2.0),Vector3(0.22,0.07,0.045),tail)
    _add_car_ellipsoid(Vector3(0.68,0.25,2.0),Vector3(0.22,0.07,0.045),tail)

    _add_wheel(Vector3(-0.98,-0.28,-1.35),true)
    _add_wheel(Vector3(0.98,-0.28,-1.35),true)
    _add_wheel(Vector3(-0.98,-0.28,1.35),false)
    _add_wheel(Vector3(0.98,-0.28,1.35),false)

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

func _add_wheel(pos: Vector3, steering_wheel: bool) -> void:
    var wheel := VehicleWheel3D.new()
    wheel.position = pos
    wheel.wheel_radius = 0.38
    wheel.wheel_rest_length = 0.18
    wheel.suspension_travel = 0.2
    wheel.suspension_stiffness = 38.0
    wheel.damping_compression = 1.6
    wheel.damping_relaxation = 2.0
    wheel.use_as_steering = steering_wheel
    wheel.use_as_traction = true
    car.add_child(wheel)
    var visual := MeshInstance3D.new()
    var wheel_mesh := CylinderMesh.new()
    wheel_mesh.top_radius = 0.36
    wheel_mesh.bottom_radius = 0.36
    wheel_mesh.height = 0.22
    visual.mesh = wheel_mesh
    visual.rotation_degrees.z = 90
    var rubber := StandardMaterial3D.new()
    rubber.albedo_color = Color(0.025,0.025,0.028)
    visual.material_override = rubber
    wheel.add_child(visual)

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.name = "DrivingCamera"
    camera.current = true
    camera.fov = 75.0
    add_child(camera)

func _build_interface() -> void:
    ui_layer = CanvasLayer.new()
    add_child(ui_layer)
    ui_root = Control.new()
    ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_root.mouse_filter = Control.MOUSE_FILTER_PASS
    ui_layer.add_child(ui_root)

func _clear_page() -> void:
    if page != null:
        page.queue_free()
    page = Control.new()
    page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_root.add_child(page)

func _make_background() -> void:
    var bg := ColorRect.new()
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.color = Color(0.025,0.035,0.055,0.88)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    page.add_child(bg)

func _make_title(text_value: String, y: float) -> Label:
    var label := Label.new()
    label.text = text_value
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size",30)
    label.add_theme_color_override("font_color",Color(0.95,0.97,1))
    label.anchor_left = 0.08
    label.anchor_right = 0.92
    label.anchor_top = 0
    label.anchor_bottom = 0
    label.offset_top = y
    label.offset_bottom = y+48
    page.add_child(label)
    return label

func _make_button(parent: Control, caption: String, y: float, callback: Callable, width_ratio := 0.72) -> Button:
    var button := Button.new()
    button.text = caption
    button.anchor_left = (1.0-width_ratio)*0.5
    button.anchor_right = 1.0-button.anchor_left
    button.anchor_top = 0
    button.anchor_bottom = 0
    button.offset_top = y
    button.offset_bottom = y+54
    button.add_theme_font_size_override("font_size",19)
    button.custom_minimum_size = Vector2(0,54)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _show_login() -> void:
    screen = Screen.LOGIN
    _clear_page()
    _make_background()
    _make_title("OPENWORLD",120)
    var subtitle := _make_title("DRIVING SIMULATOR",166)
    subtitle.add_theme_font_size_override("font_size",16)
    var hint := _make_title("Masukkan nama pemain untuk memulai",245)
    hint.add_theme_font_size_override("font_size",15)
    var name_input := LineEdit.new()
    name_input.placeholder_text = "Nama pemain"
    name_input.text = player_name if player_name != "Driver" else ""
    name_input.anchor_left = 0.16
    name_input.anchor_right = 0.84
    name_input.offset_top = 300
    name_input.offset_bottom = 352
    page.add_child(name_input)
    _make_button(page,"MASUK KE GAME",380,func():
        player_name = name_input.text.strip_edges()
        if player_name.is_empty():
            player_name = "Driver"
        _show_menu()
    )

func _show_menu() -> void:
    screen = Screen.MENU
    _clear_page()
    _make_background()
    _make_title("WELCOME, "+player_name.to_upper(),100)
    _make_title("OPENWORLD DRIVING",155)
    _make_button(page,"GARASI  /  PILIH MOBIL",260,func(): _show_garage())
    _make_button(page,"MULAI TEST DRIVE",330,func(): _start_drive())
    _make_button(page,"KEMBALI KE LOGIN",400,func(): _show_login())

func _show_garage() -> void:
    screen = Screen.GARAGE
    garage_preview = true
    car.freeze = true
    car.global_position = Vector3(0,0.65,0)
    car.rotation = Vector3(0,0,0)
    camera_mode = CameraMode.CHASE
    _clear_page()
    _make_background()
    _make_title("GARASI",35)
    car_title = _make_title(cars[selected_car]["name"],105)
    car_stats = _make_title(cars[selected_car]["type"]+"  •  "+cars[selected_car]["power"]+"  •  "+cars[selected_car]["speed"],155)
    car_stats.add_theme_font_size_override("font_size",15)
    car_index_label = _make_title(str(selected_car+1)+" / "+str(cars.size()),205)
    _make_button(page,"◀  MOBIL SEBELUMNYA",270,func(): _change_car(-1))
    _make_button(page,"MOBIL BERIKUTNYA  ▶",335,func(): _change_car(1))
    _make_button(page,"PILIH & TEST DRIVE",410,func(): _start_drive())
    _make_button(page,"KEMBALI",480,func(): _show_menu(),0.42)

func _change_car(direction: int) -> void:
    selected_car = posmod(selected_car+direction,cars.size())
    _rebuild_car_visuals()
    car_title.text = cars[selected_car]["name"]
    car_stats.text = cars[selected_car]["type"]+"  •  "+cars[selected_car]["power"]+"  •  "+cars[selected_car]["speed"]
    car_index_label.text = str(selected_car+1)+" / "+str(cars.size())

func _start_drive() -> void:
    screen = Screen.DRIVE
    garage_preview = false
    car.freeze = false
    car.linear_velocity = Vector3.ZERO
    car.angular_velocity = Vector3.ZERO
    car.global_position = Vector3(0,1.05,5)
    car.global_rotation = Vector3.ZERO
    car.engine_force = 0
    car.brake = 0
    throttle_value = 0
    brake_value = 0
    steer_value = 0
    camera_mode = CameraMode.CHASE
    _clear_page()
    _make_drive_ui()

func _make_drive_ui() -> void:
    var top := PanelContainer.new()
    top.position = Vector2(14,14)
    top.custom_minimum_size = Vector2(205,72)
    page.add_child(top)
    var labels := VBoxContainer.new()
    top.add_child(labels)
    speed_label = Label.new()
    speed_label.text = "0 KM/H"
    speed_label.add_theme_font_size_override("font_size",24)
    labels.add_child(speed_label)
    status_label = Label.new()
    status_label.text = cars[selected_car]["name"]+"  •  AUTO"
    labels.add_child(status_label)

    _make_hold_button(page,"◀",Vector2(24,-112),"steer_left")
    _make_hold_button(page,"▶",Vector2(112,-112),"steer_right")
    _make_hold_button(page,"GAS",Vector2(-190,-132),"accelerate")
    _make_hold_button(page,"REM",Vector2(-98,-132),"brake")
    _make_button(page,"CAM",16,func(): _toggle_camera(),0.18)
    _make_button(page,"GARASI",78,func(): _show_garage(),0.25)

func _make_hold_button(parent: Control, caption: String, offset: Vector2, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(82,82)
    button.anchor_left = 1.0 if offset.x < 0 else 0.0
    button.anchor_right = 1.0 if offset.x < 0 else 0.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.add_theme_font_size_override("font_size",17)
    parent.add_child(button)
    button.button_down.connect(func(): _set_action(action,true))
    button.button_up.connect(func(): _set_action(action,false))

func _set_action(action: String, pressed: bool) -> void:
    match action:
        "accelerate": throttle_value = 1.0 if pressed else 0.0
        "brake": brake_value = 1.0 if pressed else 0.0
        "steer_left": steer_value = -1.0 if pressed else 0.0
        "steer_right": steer_value = 1.0 if pressed else 0.0

func _toggle_camera() -> void:
    camera_mode = CameraMode.COCKPIT if camera_mode == CameraMode.CHASE else CameraMode.CHASE

func _physics_process(delta: float) -> void:
    if not is_instance_valid(car) or screen != Screen.DRIVE:
        return
    var throttle := throttle_value
    var brake_input := brake_value
    var steer_input := steer_value
    car.engine_force = throttle * float(cars[selected_car]["engine"])
    car.brake = brake_input * BRAKE_POWER
    car.steering = lerpf(car.steering,steer_input*MAX_STEER,minf(delta*5.0,1.0))
    var speed_kmh := car.linear_velocity.length()*3.6
    if speed_label != null:
        speed_label.text = str(roundi(speed_kmh))+" KM/H"
    if status_label != null:
        status_label.text = cars[selected_car]["name"]+"  •  "+("COCKPIT" if camera_mode == CameraMode.COCKPIT else "CHASE")
    _update_drive_camera(delta)

func _process(delta: float) -> void:
    if screen == Screen.GARAGE and is_instance_valid(car):
        var target := car.global_position + Vector3(0,2.7,7.2)
        camera.global_position = camera.global_position.lerp(target,minf(delta*3.0,1.0))
        camera.look_at(car.global_position+Vector3(0,0.45,0),Vector3.UP)

func _update_drive_camera(delta: float) -> void:
    if camera_mode == CameraMode.COCKPIT:
        var cockpit_transform: Transform3D = car.global_transform * Transform3D(Basis.IDENTITY,Vector3(0,1.12,-0.25))
        camera.global_transform = camera.global_transform.interpolate_with(cockpit_transform,minf(delta*9.0,1.0))
        camera.fov = 82.0
    else:
        var target := car.global_position + car.global_transform.basis * Vector3(0,3.2,7.4)
        camera.global_position = camera.global_position.lerp(target,minf(delta*5.0,1.0))
        camera.look_at(car.global_position+Vector3(0,0.65,0),Vector3.UP)
        camera.fov = 75.0

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        throttle_value = 0
        brake_value = 0
        steer_value = 0
