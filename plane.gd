extends CharacterBody3D

var aircraft_id := "F-16C"
var aircraft_name := "F-16 Fighting Falcon"
var speed := 125.0
var min_speed := 58.0
var max_speed := 245.0
var throttle := 0.68
var roll_angle := 0.0
var pitch_angle := 0.0
var fire_cooldown := 0.0
var stall_warning := false
var damage_factor := 1.0

const AIRCRAFT := {
    "F-16C": {"name":"F-16 Fighting Falcon", "min":58.0, "max":245.0, "turn":1.08, "color":Color(0.68,0.73,0.78), "wing":13.0, "tail":1, "engines":1},
    "F/A-18": {"name":"F/A-18 Hornet", "min":55.0, "max":225.0, "turn":0.98, "color":Color(0.48,0.56,0.65), "wing":15.0, "tail":2, "engines":2},
    "Su-27": {"name":"Su-27 Flanker", "min":62.0, "max":260.0, "turn":1.12, "color":Color(0.35,0.57,0.62), "wing":17.0, "tail":2, "engines":2},
    "MiG-29": {"name":"MiG-29 Fulcrum", "min":60.0, "max":250.0, "turn":1.04, "color":Color(0.62,0.65,0.67), "wing":14.0, "tail":2, "engines":2}
}

func _ready() -> void:
    configure_aircraft("F-16C")

func configure_aircraft(id: String) -> void:
    aircraft_id = id if AIRCRAFT.has(id) else "F-16C"
    var spec: Dictionary = AIRCRAFT[aircraft_id]
    aircraft_name = spec["name"]
    min_speed = spec["min"]
    max_speed = spec["max"]
    speed = (min_speed + max_speed) * 0.56
    throttle = 0.62
    _clear_visuals()
    _build_aircraft_visual(spec)
    if not has_node("HitShape"):
        var hit_shape := CollisionShape3D.new()
        hit_shape.name = "HitShape"
        var sphere := SphereShape3D.new()
        sphere.radius = 5.0
        hit_shape.shape = sphere
        add_child(hit_shape)

func _clear_visuals() -> void:
    for child in get_children():
        if child is MeshInstance3D:
            child.queue_free()

func _build_aircraft_visual(spec: Dictionary) -> void:
    var paint := StandardMaterial3D.new()
    paint.albedo_color = spec["color"]
    paint.metallic = 0.62
    paint.roughness = 0.3
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.035,0.10,0.14)
    dark.metallic = 0.72
    dark.roughness = 0.12
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.035,0.20,0.28)
    glass.metallic = 0.82
    glass.roughness = 0.08

    _part(BoxMesh.new(), Vector3(1.45,0.82,10.8), Vector3.ZERO, paint)
    _part(BoxMesh.new(), Vector3(spec["wing"],0.22,3.1), Vector3(0,0,-0.2), paint)
    _part(BoxMesh.new(), Vector3(5.6,0.18,2.0), Vector3(0,0.34,4.0), paint)
    _part(SphereMesh.new(), Vector3(0.78,0.78,1.9), Vector3(0,0,-5.45), paint, 0.72)
    _part(SphereMesh.new(), Vector3(0.84,0.55,1.55), Vector3(0,0.53,-1.75), glass, 0.7)

    # Distinct aircraft silhouettes: twin tails/intakes for Hornet and Russian Flanker family.
    if spec["tail"] == 2:
        for x in [-1.05,1.05]:
            _part(BoxMesh.new(), Vector3(0.22,2.25,2.8), Vector3(x,1.15,3.5), paint, 0.0, deg_to_rad(-12 if x < 0 else 12))
            _part(BoxMesh.new(), Vector3(1.4,0.75,2.1), Vector3(x*1.65,-0.02,1.8), dark)
    else:
        _part(BoxMesh.new(), Vector3(0.22,2.3,2.6), Vector3(0,1.15,3.7), paint)
        # F-16 single prominent chin intake.
        _part(BoxMesh.new(), Vector3(1.25,0.35,1.8), Vector3(0,-0.5,-1.2), dark)

    if aircraft_id == "Su-27":
        _part(BoxMesh.new(), Vector3(2.0,0.35,4.8), Vector3(0,-0.35,2.8), paint)
        _part(BoxMesh.new(), Vector3(2.2,0.2,2.6), Vector3(-2.0,0.0,-0.5), paint, 0.0, deg_to_rad(-8))
        _part(BoxMesh.new(), Vector3(2.2,0.2,2.6), Vector3(2.0,0.0,-0.5), paint, 0.0, deg_to_rad(8))
    elif aircraft_id == "F/A-18":
        _part(BoxMesh.new(), Vector3(2.4,0.18,2.8), Vector3(-1.1,-0.15,-1.0), paint, 0.0, deg_to_rad(-18))
        _part(BoxMesh.new(), Vector3(2.4,0.18,2.8), Vector3(1.1,-0.15,-1.0), paint, 0.0, deg_to_rad(18))

    var engine_mat := StandardMaterial3D.new()
    engine_mat.albedo_color = Color(1.0,0.32,0.06)
    engine_mat.emission_enabled = true
    engine_mat.emission = Color(1.0,0.16,0.025)
    engine_mat.emission_energy_multiplier = 2.0
    var count: int = spec["engines"]
    for i in range(count):
        var x := 0.0 if count == 1 else (-0.62 if i == 0 else 0.62)
        _part(SphereMesh.new(), Vector3(0.38,0.38,0.72), Vector3(x,0,5.35), engine_mat, 0.38)

func _part(mesh: Mesh, scale_v: Vector3, pos: Vector3, mat: Material, radius: float = 1.0, rot_y: float = 0.0) -> void:
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.scale = scale_v
    node.position = pos
    node.rotation.y = rot_y
    node.material_override = mat
    add_child(node)

func _physics_process(delta: float) -> void:
    var root = get_parent()
    var stick: Vector2 = root.move_input
    var roll_input := clamp(stick.x + Input.get_axis("ui_left","ui_right"), -1.0, 1.0)
    var pitch_input := clamp(-stick.y + Input.get_axis("ui_down","ui_up"), -1.0, 1.0)

    if Input.is_key_pressed(KEY_W):
        throttle = min(1.0, throttle + delta * 0.22)
    if Input.is_key_pressed(KEY_S):
        throttle = max(0.0, throttle - delta * 0.22)

    speed = move_toward(speed, lerp(min_speed, max_speed, throttle), delta * 22.0)
    var spec: Dictionary = AIRCRAFT[aircraft_id]
    var turn_strength: float = spec["turn"]

    # WT-inspired mouse/joystick flight: roll into a turn, coordinated yaw, pitch response.
    var target_roll := -roll_input * deg_to_rad(68.0)
    roll_angle = lerp_angle(roll_angle, target_roll, delta * 2.8)
    rotate_object_local(Vector3.FORWARD, -roll_input * delta * 0.78 * turn_strength)
    rotate_object_local(Vector3.RIGHT, -pitch_input * delta * 0.72)
    rotation.z = lerp_angle(rotation.z, roll_angle, delta * 2.0)

    var forward := -global_basis.z
    var lift_factor := clamp(speed / 125.0, 0.30, 1.28)
    var gravity_compensation := 9.8 * lift_factor
    velocity = velocity.move_toward(forward * speed + Vector3(0,velocity.y,0), delta * 12.0)
    velocity += (global_basis.y * gravity_compensation + Vector3.DOWN * 9.8) * delta * 0.55
    # Slight altitude response to pitch; no instant arcade turns.
    velocity += global_basis.y * pitch_input * speed * 0.20 * delta
    move_and_slide()
    global_position.y = clamp(global_position.y, 12.0, 460.0)
    stall_warning = speed < min_speed * 1.12
    fire_cooldown = max(0.0, fire_cooldown - delta)
    if Input.is_action_pressed("ui_select"):
        fire()

func set_throttle(value: float) -> void:
    throttle = clamp(value, 0.0, 1.0)

func fire() -> void:
    if fire_cooldown > 0:
        return
    fire_cooldown = 0.13
    for side in [-1.0,1.0]:
        var bullet := Area3D.new()
        var mesh := MeshInstance3D.new()
        var cylinder := CylinderMesh.new()
        cylinder.top_radius = 0.12
        cylinder.bottom_radius = 0.12
        cylinder.height = 2.8
        mesh.mesh = cylinder
        mesh.rotation_degrees.x = 90
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(1.0,0.82,0.35)
        mat.emission_enabled = true
        mat.emission = Color(1.0,0.38,0.06)
        mesh.material_override = mat
        bullet.add_child(mesh)
        bullet.position = global_position + global_basis * Vector3(side*2.2,0,-7)
        get_parent().add_child(bullet)
        bullet.set_script(load("res://scripts/bullet.gd"))
        bullet.direction = -global_basis.z
        bullet.owner_player = true
