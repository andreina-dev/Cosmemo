extends Control
## El Sol con corona y rayos animados.

var radius := 90.0
var _t := 0.0


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
    _t += delta
    queue_redraw()


func _draw() -> void:
    var c := size / 2.0
    for i in 10:
        var rr := radius + 8.0 + i * radius * 0.09 + sin(_t * 2.0 + i) * 3.0
        draw_circle(c, rr, Color(1.0, 0.6, 0.1, 0.05))
    for i in 16:
        var a := TAU * i / 16.0 + _t * 0.15
        var l := radius * 1.3 + sin(_t * 3.0 + i * 1.7) * radius * 0.12
        draw_line(c + Vector2.from_angle(a) * radius * 0.9, c + Vector2.from_angle(a) * l, Color(1.0, 0.75, 0.2, 0.35), radius * 0.07, true)
    var steps := 14
    for i in steps:
        var t := float(i) / float(steps)
        var col := Color(1.0, 0.42, 0.05).lerp(Color(1.0, 0.96, 0.65), t)
        draw_circle(c - Vector2(0, radius * 0.15 * t), radius * (1.0 - t * 0.7), col, true, -1.0, true)
