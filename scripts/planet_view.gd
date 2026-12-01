extends Control
## Dibuja un planeta animado (sombras, bandas, manchas, anillos y brillo).

var info: Dictionary = {}
var radius := 30.0
var spin_speed := 0.3
var glow := 0.0
var float_enabled := true
var _float_k := 1.0
var _rot := 0.0
var _t := 0.0
var _phase := 0.0
var _spots: Array = []


func setup(p_info: Dictionary, p_radius: float) -> void:
    info = p_info
    radius = p_radius
    var h := radius * 2.0 + 28.0
    var w := h
    if info.get("rings", false):
        w = radius * 4.2
    custom_minimum_size = Vector2(w, h)
    size = custom_minimum_size
    pivot_offset = size / 2.0
    spin_speed = info.get("spin", 0.3)
    var rng := RandomNumberGenerator.new()
    rng.seed = hash(str(info.get("name", "")))
    _rot = rng.randf() * TAU
    _phase = rng.randf() * TAU
    _spots.clear()
    var n: int = info.get("spot_count", 0)
    for i in n:
        _spots.append({
            "lon": rng.randf() * TAU,
            "lat": rng.randf_range(-0.6, 0.6),
            "size": rng.randf_range(0.14, 0.28),
        })


func _process(delta: float) -> void:
    _t += delta
    _rot += delta * spin_speed
    _float_k = move_toward(_float_k, 1.0 if float_enabled else 0.0, delta * 3.0)
    queue_redraw()


func _draw() -> void:
    if info.is_empty():
        return
    var bob := sin(_t * 1.6 + _phase) * 5.0 * _float_k
    var c := size / 2.0 + Vector2(0, bob)
    var r := radius
    var base: Color = info["color"]
    var dark: Color = info["color2"]
    var atm: Color = info.get("atmo", base)

    # Halo de atmósfera
    for i in 6:
        var k := float(i) / 6.0
        draw_circle(c, r + 4.0 + i * 3.0 + glow * 8.0, Color(atm.r, atm.g, atm.b, (0.06 + glow * 0.08) * (1.0 - k)))

    var ringed: bool = info.get("rings", false)
    if ringed:
        _draw_rings(c, r, true)

    # Esfera con degradado (luz arriba a la izquierda)
    var steps := 16
    for i in steps:
        var t := float(i) / float(steps)
        var col := dark.lerp(base, smoothstep(0.0, 0.75, t))
        if t > 0.8:
            col = col.lerp(Color.WHITE, (t - 0.8) * 1.2)
        draw_circle(c - Vector2(r, r) * 0.28 * t, r * (1.0 - t * 0.85), col, true, -1.0, true)

    # Bandas de nubes (gigantes gaseosos y Venus)
    if info.has("bands"):
        var bc: Color = info["bands"]
        var y := -r + 1.5
        while y < r - 1.5:
            var hw := sqrt(r * r - y * y) - 0.5
            var kk := sin(y / r * 11.0 + sin(_t * 0.7 + y / r * 4.0) * 0.6)
            if kk > 0.15:
                draw_line(c + Vector2(-hw, y), c + Vector2(hw, y), Color(bc.r, bc.g, bc.b, 0.22 * kk), 2.0)
            y += 2.0

    # Manchas que giran (continentes, cráteres, tormentas)
    if not _spots.is_empty():
        var sc: Color = info["spot_color"]
        for s in _spots:
            var lon: float = s["lon"] + _rot
            var cl := cos(lon)
            if cl <= 0.05:
                continue
            var lat: float = s["lat"]
            var p := c + Vector2(sin(lon) * cos(lat), sin(lat)) * r * 0.8
            var ssize: float = s["size"]
            var sr := ssize * r * (0.35 + 0.65 * cl)
            draw_circle(p, sr, Color(sc.r, sc.g, sc.b, sc.a * cl), true, -1.0, true)

    # Lado nocturno (sombra abajo a la derecha)
    for j in 7:
        draw_arc(c, r - 1.0 - j * 2.0, PI / 4.0 - 1.45, PI / 4.0 + 1.45, 40, Color(0, 0, 0, 0.16 - j * 0.02), 2.5, true)

    # Brillo
    draw_circle(c - Vector2(r, r) * 0.38, r * 0.16, Color(1, 1, 1, 0.16), true, -1.0, true)

    if ringed:
        _draw_rings(c, r, false)


func _draw_rings(c: Vector2, r: float, back: bool) -> void:
    var rc: Color = info.get("ring_color", Color(0.9, 0.85, 0.65, 1.0))
    var tilt := 0.3
    for k in 7:
        var rx := r * (1.35 + k * 0.1)
        var ry := rx * tilt
        var pts := PackedVector2Array()
        var a0 := PI if back else 0.0
        for i in 33:
            var a := a0 + PI * float(i) / 32.0
            pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
        var alpha := 0.15 if k == 3 else 0.6
        if back:
            alpha *= 0.7
        draw_polyline(pts, Color(rc.r, rc.g, rc.b, alpha), 3.0, true)
