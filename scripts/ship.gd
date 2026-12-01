extends Control
## Nave espacial dibujada con código. Apunta hacia arriba; "thrust" cambia el tamaño del fuego.

var thrust := 1.0
var _t := 0.0


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    size = Vector2(120, 230)
    custom_minimum_size = size
    pivot_offset = size / 2.0


func _process(delta: float) -> void:
    _t += delta
    queue_redraw()


func _poly(c: Vector2, pts: Array) -> PackedVector2Array:
    var out := PackedVector2Array()
    for p in pts:
        out.append(c + p)
    return out


func _draw() -> void:
    var c := size / 2.0 - Vector2(0, 20)
    var red := Color("#e5484d")
    var dark_red := Color("#a8282d")

    # Fuego del motor (parpadea)
    var fl := (38.0 + sin(_t * 40.0) * 6.0 + randf() * 8.0) * thrust
    draw_circle(c + Vector2(0, 70), 20.0 + 10.0 * thrust, Color(1.0, 0.55, 0.15, 0.15), true, -1.0, true)
    draw_colored_polygon(_poly(c, [Vector2(-15, 60), Vector2(15, 60), Vector2(0, 60 + fl)]), Color(1.0, 0.5, 0.1, 0.85))
    draw_colored_polygon(_poly(c, [Vector2(-8, 60), Vector2(8, 60), Vector2(0, 60 + fl * 0.6)]), Color(1.0, 0.95, 0.6, 0.95))

    # Aletas
    draw_colored_polygon(_poly(c, [Vector2(-24, 14), Vector2(-50, 66), Vector2(-22, 56)]), red)
    draw_colored_polygon(_poly(c, [Vector2(24, 14), Vector2(50, 66), Vector2(22, 56)]), dark_red)

    # Cuerpo
    var body := [Vector2(0, -92), Vector2(14, -72), Vector2(24, -40), Vector2(27, 0), Vector2(25, 40), Vector2(19, 62),
        Vector2(-19, 62), Vector2(-25, 40), Vector2(-27, 0), Vector2(-24, -40), Vector2(-14, -72)]
    draw_colored_polygon(_poly(c, body), Color("#e9edf6"))
    # Sombra del lado derecho
    var shade := [Vector2(0, -92), Vector2(14, -72), Vector2(24, -40), Vector2(27, 0), Vector2(25, 40), Vector2(19, 62),
        Vector2(7, 62), Vector2(9, 0), Vector2(6, -60)]
    draw_colored_polygon(_poly(c, shade), Color(0.2, 0.25, 0.45, 0.18))
    # Punta roja
    draw_colored_polygon(_poly(c, [Vector2(0, -92), Vector2(14, -72), Vector2(-14, -72)]), red)
    # Franja
    draw_rect(Rect2(c + Vector2(-26, 22), Vector2(52, 8)), red)
    # Aleta central
    draw_line(c + Vector2(0, 38), c + Vector2(0, 66), dark_red, 6.0, true)
    # Ventana
    draw_circle(c + Vector2(0, -32), 14.0, Color("#9aa7c7"), true, -1.0, true)
    draw_circle(c + Vector2(0, -32), 10.0, Color("#23356e"), true, -1.0, true)
    draw_circle(c + Vector2(-3, -35), 3.5, Color(1, 1, 1, 0.8), true, -1.0, true)
