extends Control

var game_root: Node

func _draw() -> void:
    var c := size * 0.5
    var r := min(size.x, size.y) * 0.46
    draw_circle(c, r, Color(0.015, 0.10, 0.12, 0.78))
    draw_arc(c, r, 0, TAU, 72, Color(0.28, 0.95, 0.68, 0.9), 2.0, true)
    draw_arc(c, r * 0.66, 0, TAU, 72, Color(0.28, 0.95, 0.68, 0.38), 1.0, true)
    draw_line(Vector2(c.x - r, c.y), Vector2(c.x + r, c.y), Color(0.28, 0.95, 0.68, 0.28), 1.0)
    draw_line(Vector2(c.x, c.y - r), Vector2(c.x, c.y + r), Color(0.28, 0.95, 0.68, 0.28), 1.0)
    draw_line(c, c + Vector2(0, -r * 0.78), Color(0.35, 1.0, 0.75, 0.8), 2.0)
    draw_circle(c, 4.0, Color(0.7, 1.0, 0.86))
    if not is_instance_valid(game_root) or not is_instance_valid(game_root.player):
        return
    var p = game_root.player
    for enemy in game_root.enemies:
        if not is_instance_valid(enemy):
            continue
        var local_dir: Vector3 = p.global_basis.inverse() * (enemy.global_position - p.global_position)
        var radar_pos := Vector2(local_dir.x, -local_dir.z) / 260.0 * r
        radar_pos = radar_pos.limit_length(r * 0.88)
        draw_circle(c + radar_pos, 5.0, Color(1.0, 0.25, 0.18, 1.0))
        draw_arc(c + radar_pos, 7.0, 0, TAU, 24, Color(1.0, 0.52, 0.38, 0.9), 1.0, true)
