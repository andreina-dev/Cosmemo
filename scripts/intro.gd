extends Control
## Intro al abrir la app: viaje a velocidad luz, planetas que pasan, la nave frena y aparece el título.
## Se muestra encima del menú; al tocar, la nave despega y la intro desaparece.

const PlanetView := preload("res://scripts/planet_view.gd")
const Ship := preload("res://scripts/ship.gd")
const SunView := preload("res://scripts/sun_view.gd")
const TITLE := "COSMEMO"

var _stars: Array = []
var _flybys: Array = []
var _letters: Array = []
var _t := 0.0
var _speed := 1.8
var _ship
var _sun
var _sub: Label
var _tap: Label
var _title_shown := false
var _ready_to_go := false
var _leaving := false


func _ready() -> void:
    var vs := get_viewport_rect().size
    position = Vector2.ZERO
    size = vs
    mouse_filter = Control.MOUSE_FILTER_STOP
    for i in 260:
        _stars.append({"x": randf_range(-1.0, 1.0), "y": randf_range(-1.0, 1.0), "z": randf_range(0.05, 1.0)})

    _sun = SunView.new()
    _sun.radius = 34.0
    _sun.size = Vector2(220, 220)
    _sun.position = _center() - _sun.size / 2.0
    _sun.modulate.a = 0.0
    add_child(_sun)

    # Planetas que pasan a los lados (de afuera hacia adentro del Sistema Solar)
    var order := [7, 5, 4, 3]
    for k in order.size():
        var pv = PlanetView.new()
        pv.setup(Data.planets[order[k]], 40.0)
        pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pv.float_enabled = false
        pv.visible = false
        add_child(pv)
        var side := -1.0 if k % 2 == 0 else 1.0
        _flybys.append({"node": pv, "start": 0.5 + k * 0.85, "x": side * randf_range(0.7, 1.0), "y": randf_range(-0.35, 0.3), "z": 2.0})

    _ship = Ship.new()
    add_child(_ship)
    _ship.position = Vector2(vs.x / 2.0, vs.y + 160.0) - _ship.size / 2.0
    var tw: Tween = _ship.create_tween()
    tw.tween_interval(0.3)
    tw.tween_property(_ship, "position:y", vs.y * 0.70 - _ship.size.y / 2.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

    var colors := [Color("#ffd84a"), Color("#ffb05c"), Color("#ff7a8a"), Color("#c58cff"), Color("#7fa8ff"), Color("#6fe3ff"), Color("#8dff8a")]
    var spacing := 88.0
    var x0 := vs.x / 2.0 - spacing * TITLE.length() / 2.0
    for i in TITLE.length():
        var l := UI.label(TITLE[i], 96, colors[i % colors.size()])
        l.size = Vector2(spacing, 130)
        l.position = Vector2(x0 + i * spacing, vs.y * 0.10)
        l.pivot_offset = l.size / 2.0
        l.modulate.a = 0.0
        add_child(l)
        _letters.append(l)
    _sub = UI.label("Explora el Sistema Solar", 30, Color(0.85, 0.9, 1.0))
    _sub.size = Vector2(vs.x, 50)
    _sub.position = Vector2(0, vs.y * 0.10 + 130.0)
    _sub.modulate.a = 0.0
    add_child(_sub)
    _tap = UI.label("Toca para empezar", 30, Color("#ffd84a"))
    _tap.size = Vector2(vs.x, 50)
    _tap.position = Vector2(0, vs.y * 0.88)
    _tap.modulate.a = 0.0
    add_child(_tap)

    Sound.play("warp")


func _center() -> Vector2:
    var vs := get_viewport_rect().size
    return Vector2(vs.x / 2.0, vs.y * 0.42)


func _process(delta: float) -> void:
    _t += delta
    var vs := get_viewport_rect().size
    var target := 1.8 if _t < 2.2 else 0.12
    if _leaving:
        target = 3.0
    _speed = lerpf(_speed, target, minf(1.0, delta * (3.0 if _leaving else 1.2)))

    for s in _stars:
        s["z"] -= _speed * delta * 0.5
        if s["z"] <= 0.03:
            s["x"] = randf_range(-1.0, 1.0)
            s["y"] = randf_range(-1.0, 1.0)
            s["z"] = 1.0

    var focal := vs.x * 0.5
    for f in _flybys:
        if _t < float(f["start"]):
            continue
        f["z"] -= delta * (_speed * 0.6 + 0.25)
        var node = f["node"]
        var z: float = f["z"]
        if z <= 0.15:
            node.visible = false
            continue
        node.visible = true
        var p := _center() + Vector2(f["x"], f["y"]) / z * focal * 0.6
        var k := 0.25 / z
        node.scale = Vector2(k, k)
        node.position = p - node.size / 2.0
        node.modulate.a = clampf((2.0 - z) * 1.5, 0.0, 1.0)

    if _t > 2.5:
        _sun.modulate.a = minf(1.0, (_t - 2.5) / 1.5)
    _ship.thrust = 0.6 + _speed * 0.35
    _ship.rotation = sin(_t * 1.3) * 0.04
    if _t > 3.2 and not _title_shown:
        _show_title()
    queue_redraw()


func _draw() -> void:
    var vs := get_viewport_rect().size
    draw_rect(Rect2(Vector2.ZERO, vs), Color(0.01, 0.01, 0.05))
    var c := _center()
    var focal := vs.x * 0.5
    for s in _stars:
        var z: float = s["z"]
        var dir := Vector2(s["x"], s["y"])
        var p := c + dir / z * focal * 0.5
        var tail_z := minf(1.0, z + _speed * 0.06)
        var p2 := c + dir / tail_z * focal * 0.5
        var a := clampf(1.0 - z, 0.0, 1.0)
        var w := clampf((1.0 - z) * 3.0, 0.8, 3.0)
        var col := Color(0.8, 0.88, 1.0, a)
        draw_line(p2, p, col, w, true)
        draw_circle(p, w * 0.5, col)


func _show_title() -> void:
    _title_shown = true
    for i in _letters.size():
        var l: Label = _letters[i]
        l.scale = Vector2(0.4, 0.4)
        var tw := l.create_tween().set_parallel(true)
        tw.tween_property(l, "modulate:a", 1.0, 0.4).set_delay(i * 0.07)
        tw.tween_property(l, "scale", Vector2.ONE, 0.5).set_delay(i * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    _sub.create_tween().tween_property(_sub, "modulate:a", 1.0, 0.6).set_delay(0.7)
    get_tree().create_timer(1.3).timeout.connect(_enable_tap)


func _enable_tap() -> void:
    if _leaving:
        return
    _ready_to_go = true
    var blink := _tap.create_tween().set_loops()
    blink.tween_property(_tap, "modulate:a", 1.0, 0.6)
    blink.tween_property(_tap, "modulate:a", 0.25, 0.6)


## Mientras la intro esté en pantalla, se queda con TODOS los toques y clics
## para que ninguno llegue a los botones del menú que están debajo.
func _input(event: InputEvent) -> void:
    if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventMouseMotion or event is InputEventScreenDrag:
        get_viewport().set_input_as_handled()
        if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed and not _leaving:
            _launch()


## La nave despega hacia arriba y la intro se desvanece mostrando el menú.
func _launch() -> void:
    _leaving = true
    Sound.play("launch")
    var vs := get_viewport_rect().size
    var tw: Tween = _ship.create_tween().set_parallel(true)
    tw.tween_property(_ship, "position:y", -vs.y * 0.4, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tw.tween_property(_ship, "scale", Vector2(0.6, 0.6), 1.0)
    await get_tree().create_timer(0.6).timeout
    var fade := create_tween()
    fade.tween_property(self, "modulate:a", 0.0, 0.6)
    await fade.finished
    get_parent().queue_free()
