extends Control
## Casilla de un planeta en el juego de lunas. Las lunas acertadas quedan girando a su alrededor.

const PlanetView := preload("res://scripts/planet_view.gd")

var planet_index := 0
var info: Dictionary
var hl := 0.0
var flash := 0.0
var bad := 0.0
var center := Vector2.ZERO
var _moons: Array = []
var _overlay: Control


func setup(idx: int, cell: Vector2) -> void:
    planet_index = idx
    info = Data.planets[idx]
    size = cell
    custom_minimum_size = cell
    pivot_offset = cell / 2.0
    var r: float = minf(float(info["size"]) * 0.85, 40.0)
    var pv = PlanetView.new()
    pv.setup(info, r)
    pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
    center = Vector2(cell.x / 2.0, cell.y / 2.0 - 18.0)
    pv.position = center - pv.size / 2.0
    add_child(pv)
    _overlay = Control.new()
    _overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _overlay.size = cell
    _overlay.draw.connect(_draw_moons.bind(false))
    add_child(_overlay)
    var nl := UI.label(info["name"], 22)
    nl.size = Vector2(cell.x, 36)
    nl.position = Vector2(0, cell.y - 44)
    add_child(nl)


func add_moon(color: Color) -> void:
    var k := _moons.size()
    _moons.append({"c": color, "ang": randf() * TAU, "rx": 64.0 + k * 10.0, "speed": 1.5 - k * 0.22})


func _process(delta: float) -> void:
    for m in _moons:
        m["ang"] += float(m["speed"]) * delta
    flash = maxf(0.0, flash - delta * 1.5)
    bad = maxf(0.0, bad - delta * 2.0)
    queue_redraw()
    _overlay.queue_redraw()


func _draw() -> void:
    var accent: Color = info["atmo"]
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(1, 1, 1, 0.04 + hl * 0.1).lerp(Color(0.4, 1.0, 0.4, 0.25), flash).lerp(Color(1.0, 0.3, 0.3, 0.3), bad)
    sb.set_corner_radius_all(22)
    sb.set_border_width_all(3)
    sb.border_color = Color(accent.r, accent.g, accent.b, 0.25 + hl * 0.6)
    draw_style_box(sb, Rect2(Vector2.ZERO, size))
    _draw_on(self, true)


func _draw_moons(front_only: bool) -> void:
    _draw_on(_overlay, front_only)


## Dibuja la órbita y las lunas. Las de atrás (arriba de la órbita) quedan detrás del planeta.
func _draw_on(canvas: CanvasItem, back: bool) -> void:
    for m in _moons:
        var a: float = m["ang"]
        var rx: float = m["rx"]
        if back:
            var pts := PackedVector2Array()
            for i in 41:
                var t := TAU * i / 40.0
                pts.append(center + Vector2(cos(t) * rx, sin(t) * rx * 0.3))
            canvas.draw_polyline(pts, Color(1, 1, 1, 0.12), 1.5, true)
        var behind := sin(a) < 0.0
        if behind != back:
            continue
        var p := center + Vector2(cos(a) * rx, sin(a) * rx * 0.3)
        var c: Color = m["c"]
        canvas.draw_circle(p, 8.0, Color(c.r, c.g, c.b, 0.25), true, -1.0, true)
        canvas.draw_circle(p, 6.0, c, true, -1.0, true)
        canvas.draw_circle(p - Vector2(2, 2), 2.5, Color(1, 1, 1, 0.5), true, -1.0, true)
