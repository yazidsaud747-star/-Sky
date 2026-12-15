extends Area3D

var direction := Vector3.FORWARD
var owner_player := true
var lifetime := 2.2
var speed := 240.0

func _ready() -> void:
    var hit_shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 1.2
    hit_shape.shape = sphere
    add_child(hit_shape)
    body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
    global_position += direction * speed * delta
    lifetime -= delta
    if lifetime <= 0:
        queue_free()

func _on_body_entered(body: Node3D) -> void:
    if owner_player and body.has_method("hit"):
        body.hit()
        queue_free()
