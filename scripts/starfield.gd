extends Control
## Fondo espacial: nebulosas, estrellas que titilan y estrellas fugaces.

var _stars: Array = []
var _neb: Array = []
var _t := 0.0
var _shoot: Dictionary = {}


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_preset(Control.PRESET_FULL_RECT)
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    for i in 170:
        _stars.append({
            "p": Vector2(rng.randf(), rng.randf()),
            "s": rng.randf_range(0.6, 2.2),
            "ph": rng.randf() * TAU,
            "sp": rng.randf_range(0.6, 2.4),
        })
    var cols := [Color(0.45, 0.2, 0.75, 0.10), Color(0.1, 0.35, 0.8, 0.10), Color(0.8, 0.25, 0.5, 0.07)]
    for i in 4:
        _neb.append({
            "p": Vector2(rng.randf(), rng.randf()),
            "r": rng.randf_range(220.0, 420.0),
            "c": cols[i % 3],
            "ph": rng.randf() * TAU,
        })


func _process(delta: float) -> void:
    _t += delta
    if _shoot.is_empty():
        if randf() < delta * 0.2:
            _shoot = {"p": Vector2(randf_range(0.3, 1.1) * size.x, randf_range(0.0, 0.45) * size.y), "life": 0.0}
    else:
        _shoot["life"] += delta
        _shoot["p"] += Vector2(-700, 320) * delta
        if _shoot["life"] > 1.0:
            _shoot = {}
    queue_redraw()


func _draw() -> void:
    # Área visible completa (aunque la pantalla esté centrada más abajo).
    var vs := get_viewport_rect().size
    var top := -global_position.y
    var area := Vector2(vs.x, vs.y)
    draw_rect(Rect2(Vector2(0, top), area), Color(0.02, 0.02, 0.07))
    for n in _neb:
        var c: Color = n["c"]
        var ph: float = n["ph"]
        var base: Vector2 = n["p"]
        var pos := base * area + Vector2(0, top) + Vector2(sin(_t * 0.1 + ph), cos(_t * 0.08 + ph)) * 30.0
        var r: float = n["r"]
        for k in 6:
            draw_circle(pos, r * (1.0 - k * 0.15), Color(c.r, c.g, c.b, c.a * 0.5))
    for s in _stars:
        var sp: float = s["sp"]
        var ph: float = s["ph"]
        var a := 0.35 + 0.65 * (0.5 + 0.5 * sin(_t * sp + ph))
        var rel: Vector2 = s["p"]
        var pos := rel * area + Vector2(0, top)
        var sz: float = s["s"]
        draw_circle(pos, sz, Color(1, 1, 1, a))
        if sz > 1.9:
            draw_line(pos - Vector2(sz * 3, 0), pos + Vector2(sz * 3, 0), Color(1, 1, 1, a * 0.4), 1.0)
            draw_line(pos - Vector2(0, sz * 3), pos + Vector2(0, sz * 3), Color(1, 1, 1, a * 0.4), 1.0)
    if not _shoot.is_empty():
        var p: Vector2 = _shoot["p"]
        var life: float = _shoot["life"]
        var fade := 1.0 - life
        var dir := Vector2(700, -320).normalized()
        for k in 8:
            var a0 := p + dir * k * 20.0
            var a1 := p + dir * (k + 1) * 20.0
            draw_line(a0, a1, Color(1, 1, 1, fade * (1.0 - k / 8.0)), 2.5 - k * 0.25, true)
