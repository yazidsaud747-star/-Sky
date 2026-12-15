extends CharacterBody3D

var target: Node3D
var game_root: Node
var hp := 4
var fire_timer := 2.2
var maneuver_phase := 0.0
var current_speed := 92.0

func _ready() -> void:
    load("res://scripts/plane.gd")._make_jet(self, Color(0.58, 0.18, 0.13), false)
    var hit_shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 5.0
    hit_shape.shape = sphere
    add_child(hit_shape)

func _physics_process(delta: float) -> void:
    if not is_instance_valid(target):
        return
    maneuver_phase += delta
    var to_target := target.global_position - global_position
    var desired := (to_target + Vector3(sin(maneuver_phase * 0.8) * 12.0, sin(maneuver_phase * 1.3) * 8.0, 0)).normalized()
    var forward := -global_basis.z
    var steer := forward.lerp(desired, delta * 0.65).normalized()
    look_at(global_position + steer, Vector3.UP)
    rotate_object_local(Vector3.FORWARD, sin(maneuver_phase * 1.1) * delta * 0.24)
    current_speed = move_toward(current_speed, 105.0, delta * 5.0)
    velocity = -global_basis.z * current_speed
    move_and_slide()

    fire_timer -= delta
    if fire_timer <= 0 and to_target.length() < 190:
        fire_timer = randf_range(2.0, 3.0)
        if game_root and game_root.has_method("damage_player"):
            game_root.damage_player(3.0)

func hit() -> void:
    hp -= 1
    if hp <= 0:
        if game_root and game_root.has_method("enemy_destroyed"):
            game_root.enemy_destroyed()
        queue_free()

func is_dead() -> bool:
    return hp <= 0
