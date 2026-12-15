extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/plane.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")

var player: CharacterBody3D
var camera: Camera3D
var enemies: Array[Node3D] = []
var score := 0
var health := 100.0
var spawn_clock := 0.0
var score_label: Label
var health_label: Label
var message: Label
var radar_widget: Control
var move_input := Vector2.ZERO
var stick_origin := Vector2.ZERO
var stick_touch := -1
var joystick_visual: Control
var throttle_label: Label
var aircraft_button: Button

func _ready() -> void:
    _build_world()
    _build_player()
    _build_ui()
    for i in range(4):
        _spawn_enemy()

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.055, 0.20, 0.42)
    sky_mat.sky_horizon_color = Color(0.58, 0.72, 0.82)
    sky_mat.ground_bottom_color = Color(0.025, 0.07, 0.10)
    sky_mat.ground_horizon_color = Color(0.42, 0.50, 0.48)
    sky_mat.sun_angle_max = 18.0
    sky_mat.sun_curve = 0.12
    sky.material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.64, 0.76, 0.92)
    env.ambient_light_energy = 0.85
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.12
    env.tonemap_white = 6.0
    env.fog_enabled = true
    env.fog_light_color = Color(0.57, 0.70, 0.78)
    env.fog_density = 0.0018
    env.fog_sky_affect = 0.65
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-38, -28, 0)
    sun.light_energy = 1.45
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 350.0
    add_child(sun)

    _make_ocean()
    _make_islands()
    _make_clouds()

func _make_ocean() -> void:
    var sea := MeshInstance3D.new()
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(3000, 3000)
    sea.mesh = mesh
    sea.position.y = -35
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.025, 0.16, 0.25)
    mat.metallic = 0.28
    mat.roughness = 0.24
    mat.uv1_scale = Vector3(70, 70, 1)
    sea.material_override = mat
    add_child(sea)

func _make_islands() -> void:
    for i in range(24):
        var island := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = randf_range(22, 58)
        mesh.height = mesh.radius * randf_range(0.45, 0.9)
        island.mesh = mesh
        island.position = Vector3(randf_range(-1050, 1050), -25, randf_range(-1050, 1050))
        island.scale = Vector3(randf_range(1.8, 3.2), 0.65, randf_range(1.5, 2.7))
        var mat := StandardMaterial3D.new()
        var shade := randf_range(0.75, 1.15)
        mat.albedo_color = Color(0.16 * shade, 0.27 * shade, 0.18 * shade)
        mat.roughness = 1.0
        island.material_override = mat
        add_child(island)

        # Rocky ridges rising above the island surface.
        for j in range(3):
            var peak := MeshInstance3D.new()
            var peak_mesh := PrismMesh.new()
            peak_mesh.size = Vector3(randf_range(18, 34), randf_range(16, 42), randf_range(18, 34))
            peak.mesh = peak_mesh
            peak.position = island.position + Vector3(randf_range(-42, 42), randf_range(-3, 9), randf_range(-35, 35))
            peak.rotation_degrees.y = randf_range(0, 180)
            var rock := StandardMaterial3D.new()
            rock.albedo_color = Color(0.28, 0.32, 0.29)
            rock.roughness = 1.0
            peak.material_override = rock
            add_child(peak)

func _make_clouds() -> void:
    var cloud_mat := StandardMaterial3D.new()
    cloud_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.82)
    cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    cloud_mat.roughness = 1.0
    for i in range(42):
        var cloud := Node3D.new()
        cloud.position = Vector3(randf_range(-1100, 1100), randf_range(100, 260), randf_range(-1100, 1100))
        add_child(cloud)
        for j in range(5):
            var puff := MeshInstance3D.new()
            var sphere := SphereMesh.new()
            sphere.radius = randf_range(8, 18)
            sphere.height = sphere.radius * 1.2
            puff.mesh = sphere
            puff.position = Vector3(randf_range(-18, 18), randf_range(-4, 5), randf_range(-14, 14))
            puff.scale = Vector3(1.6, 0.65, 1.0)
            puff.material_override = cloud_mat
            cloud.add_child(puff)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "PlayerJet"
    player.set_script(PLAYER_SCRIPT)
    add_child(player)
    player.position = Vector3(0, 90, 0)
    player.call("configure_aircraft", "F-16C")
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 74
    camera.near = 0.2
    camera.far = 2400.0
    add_child(camera)
    camera.position = Vector3(0, 12, 28)
    camera.rotation_degrees = Vector3(-12, 0, 0)

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    var top_panel := ColorRect.new()
    top_panel.color = Color(0.015, 0.035, 0.07, 0.62)
    top_panel.position = Vector2(18, 16)
    top_panel.size = Vector2(260, 82)
    layer.add_child(top_panel)

    score_label = Label.new()
    score_label.position = Vector2(32, 22)
    score_label.add_theme_font_size_override("font_size", 21)
    layer.add_child(score_label)
    health_label = Label.new()
    health_label.position = Vector2(32, 54)
    health_label.add_theme_font_size_override("font_size", 19)
    layer.add_child(health_label)

    message = Label.new()
    message.text = "WAR SKY  •  AIR COMBAT"
    message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    message.position.y = 18
    message.add_theme_font_size_override("font_size", 23)
    message.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
    layer.add_child(message)

    var radar_panel := PanelContainer.new()
    radar_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    radar_panel.position = Vector2(-176, 18)
    radar_panel.size = Vector2(150, 150)
    var radar_style := StyleBoxFlat.new()
    radar_style.bg_color = Color(0.01, 0.04, 0.06, 0.65)
    radar_style.corner_radius_top_left = 12
    radar_style.corner_radius_top_right = 12
    radar_style.corner_radius_bottom_left = 12
    radar_style.corner_radius_bottom_right = 12
    radar_panel.add_theme_stylebox_override("panel", radar_style)
    layer.add_child(radar_panel)
    radar_widget = Control.new()
    radar_widget.set_script(load("res://scripts/radar.gd"))
    radar_widget.game_root = self
    radar_widget.custom_minimum_size = Vector2(140, 140)
    radar_panel.add_child(radar_widget)

    var radar_title := Label.new()
    radar_title.text = "RADAR  •  HOSTILES"
    radar_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    radar_title.position = Vector2(-180, 174)
    radar_title.add_theme_font_size_override("font_size", 12)
    radar_title.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72))
    layer.add_child(radar_title)

    joystick_visual = Control.new()
    joystick_visual.set_script(load("res://scripts/joystick.gd"))
    joystick_visual.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
    joystick_visual.position = Vector2(34, -190)
    joystick_visual.size = Vector2(158, 158)
    joystick_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(joystick_visual)
    var stick_hint := Label.new()
    stick_hint.text = "ROLL  /  PITCH"
    stick_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
    stick_hint.position = Vector2(42, -24)
    stick_hint.add_theme_font_size_override("font_size", 12)
    stick_hint.add_theme_color_override("font_color", Color(0.82,0.92,1.0,0.9))
    layer.add_child(stick_hint)

    var fire_button := Button.new()
    fire_button.text = "FIRE\nإطلاق"
    fire_button.size = Vector2(118, 118)
    fire_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    fire_button.position = Vector2(-34, -164)
    fire_button.add_theme_font_size_override("font_size", 22)
    var fire_style := StyleBoxFlat.new()
    fire_style.bg_color = Color(0.82, 0.16, 0.10, 0.95)
    fire_style.corner_radius_top_left = 60
    fire_style.corner_radius_top_right = 60
    fire_style.corner_radius_bottom_left = 60
    fire_style.corner_radius_bottom_right = 60
    fire_style.border_width_left = 3
    fire_style.border_width_top = 3
    fire_style.border_width_right = 3
    fire_style.border_width_bottom = 3
    fire_style.border_color = Color(1.0, 0.72, 0.55)
    fire_button.add_theme_stylebox_override("normal", fire_style)
    fire_button.pressed.connect(func(): player.fire())
    layer.add_child(fire_button)

    # Aircraft selector: cycle between four recognizable aircraft profiles.
    aircraft_button = Button.new()
    aircraft_button.text = "✈  F-16C  ▾"
    aircraft_button.size = Vector2(190, 48)
    aircraft_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    aircraft_button.position = Vector2(18, 112)
    aircraft_button.add_theme_font_size_override("font_size", 17)
    aircraft_button.pressed.connect(_cycle_aircraft)
    layer.add_child(aircraft_button)

    # Throttle controls mimic a simple mobile flight-sim throttle quadrant.
    var throttle_up := Button.new()
    throttle_up.text = "THROTTLE  +"
    throttle_up.size = Vector2(142, 42)
    throttle_up.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    throttle_up.position = Vector2(-170, -226)
    throttle_up.pressed.connect(func(): player.call("set_throttle", float(player.get("throttle")) + 0.1))
    layer.add_child(throttle_up)

    var throttle_down := Button.new()
    throttle_down.text = "THROTTLE  −"
    throttle_down.size = Vector2(142, 42)
    throttle_down.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    throttle_down.position = Vector2(-170, -178)
    throttle_down.pressed.connect(func(): player.call("set_throttle", float(player.get("throttle")) - 0.1))
    layer.add_child(throttle_down)

    throttle_label = Label.new()
    throttle_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    throttle_label.position = Vector2(-180, -264)
    throttle_label.add_theme_font_size_override("font_size", 14)
    throttle_label.add_theme_color_override("font_color", Color(0.85,0.94,1.0))
    layer.add_child(throttle_label)

    _refresh_hud()

func _refresh_hud() -> void:
    score_label.text = "SCORE  %05d" % score
    health_label.text = "AIRFRAME  %d%%" % int(max(health, 0))
    if is_instance_valid(throttle_label) and is_instance_valid(player):
        throttle_label.text = "THR  %d%%" % int(float(player.get("throttle")) * 100.0)

func _process(delta: float) -> void:
    if not is_instance_valid(player):
        return
    var desired_camera := player.global_position + player.global_basis * Vector3(0, 12, 28)
    camera.global_position = camera.global_position.lerp(desired_camera, delta * 2.8)
    camera.look_at(player.global_position + player.global_basis * Vector3(0, 0, -24), player.global_basis.y)
    spawn_clock += delta
    if spawn_clock > 6.0 and enemies.size() < 6:
        spawn_clock = 0.0
        _spawn_enemy()
    enemies = enemies.filter(func(e): return is_instance_valid(e))
    if is_instance_valid(radar_widget):
        radar_widget.queue_redraw()
    _refresh_hud()
    if health <= 0:
        message.text = "MISSION FAILED  •  SCORE %d" % score
        player.set_process(false)
        player.set_physics_process(false)

func _cycle_aircraft() -> void:
    var ids := ["F-16C","F/A-18","Su-27","MiG-29"]
    var current_index := ids.find(str(player.get("aircraft_id")))
    var next_id: String = ids[(current_index + 1) % ids.size()]
    player.call("configure_aircraft", next_id)
    aircraft_button.text = "✈  " + next_id + "  ▾"
    message.text = str(player.get("aircraft_name")).to_upper()

func _spawn_enemy() -> void:
    var enemy := CharacterBody3D.new()
    enemy.set_script(ENEMY_SCRIPT)
    add_child(enemy)
    var angle := randf() * TAU
    enemy.position = player.position + Vector3(cos(angle) * randf_range(170, 260), randf_range(-25, 35), sin(angle) * randf_range(170, 260))
    enemy.target = player
    enemy.game_root = self
    enemies.append(enemy)

func damage_player(amount: float) -> void:
    health = max(0.0, health - amount)
    _refresh_hud()

func enemy_destroyed() -> void:
    score += 100
    _refresh_hud()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x < get_viewport().size.x * 0.55 and event.position.y > get_viewport().size.y * 0.45:
            stick_touch = event.index
            stick_origin = event.position
        elif not event.pressed and event.index == stick_touch:
            stick_touch = -1
            move_input = Vector2.ZERO
            joystick_visual.set_value(Vector2.ZERO)
    elif event is InputEventScreenDrag and event.index == stick_touch:
        move_input = ((event.position - stick_origin) / 95.0).limit_length(1.0)
        joystick_visual.set_value(move_input)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed and event.position.x < get_viewport().size.x * 0.55 and event.position.y > get_viewport().size.y * 0.45:
            stick_touch = 0
            stick_origin = event.position
        elif not event.pressed:
            stick_touch = -1
            move_input = Vector2.ZERO
            joystick_visual.set_value(Vector2.ZERO)
    elif event is InputEventMouseMotion and stick_touch == 0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        move_input = ((event.position - stick_origin) / 95.0).limit_length(1.0)
        joystick_visual.set_value(move_input)
