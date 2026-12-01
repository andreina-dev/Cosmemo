extends Control
## Explosión de chispas al acertar.

const DUR := 0.8
var color := Color.WHITE
var _t := 0.0


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
    _t += delta
    queue_redraw()
    if _t >= DUR:
        queue_free()


func _draw() -> void:
    var k := clampf(_t / DUR, 0.0, 1.0)
    var a := 1.0 - k
    draw_arc(Vector2.ZERO, 20.0 + 90.0 * k, 0.0, TAU, 48, Color(color.r, color.g, color.b, a), 6.0 * a + 1.0, true)
    for i in 12:
        var ang := TAU * i / 12.0 + k
        var p := Vector2.from_angle(ang) * (30.0 + 120.0 * k)
        draw_circle(p, 6.0 * a + 1.0, Color(1, 1, 1, a))
