extends Control
## Fila de 3 estrellas de puntuación que aparecen animadas.

var s0 := 0.0
var s1 := 0.0
var s2 := 0.0


func animate(n: int) -> void:
    var tw := create_tween()
    tw.tween_interval(0.3)
    for i in 3:
        if i < n:
            tw.tween_callback(Sound.play.bind("star", 1.0 + i * 0.12))
            tw.tween_property(self, "s%d" % i, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
    queue_redraw()


func _draw() -> void:
    var vals := [s0, s1, s2]
    for i in 3:
        var c := Vector2(size.x / 2.0 + (i - 1) * 150.0, size.y / 2.0 + (0.0 if i == 1 else 12.0))
        draw_colored_polygon(_star_points(c, 56.0, 24.0), Color(1, 1, 1, 0.1))
        var s: float = vals[i]
        if s > 0.1:
            draw_colored_polygon(_star_points(c, 56.0 * s, 24.0 * s), Color("#ffd84a"))


func _star_points(c: Vector2, r_out: float, r_in: float) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in 10:
        var a := -PI / 2.0 + i * PI / 5.0
        var r := r_out if i % 2 == 0 else r_in
        pts.append(c + Vector2(cos(a), sin(a)) * r)
    return pts
