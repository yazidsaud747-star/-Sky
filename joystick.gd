extends Control

var value := Vector2.ZERO

func _draw() -> void:
    var center := size * 0.5
    var radius := min(size.x, size.y) * 0.43
    draw_circle(center, radius, Color(0.02, 0.08, 0.14, 0.48))
    draw_arc(center, radius, 0, TAU, 72, Color(0.55, 0.82, 1.0, 0.75), 3.0, true)
    draw_arc(center, radius * 0.68, 0, TAU, 72, Color(0.55, 0.82, 1.0, 0.22), 1.5, true)
    var knob_center := center + value * radius * 0.58
    draw_circle(knob_center, radius * 0.34, Color(0.20, 0.66, 0.95, 0.88))
    draw_arc(knob_center, radius * 0.34, 0, TAU, 48, Color(0.82, 0.94, 1.0, 0.95), 2.0, true)

func set_value(v: Vector2) -> void:
    value = v.limit_length(1.0)
    queue_redraw()
