extends Control
## Juego de lunas: llevar cada luna a su planeta (arrastrando o tocando el planeta).

const Starfield := preload("res://scripts/starfield.gd")
const PlanetView := preload("res://scripts/planet_view.gd")
const PlanetZone := preload("res://scripts/planet_zone.gd")

const ROUNDS := 10
const CELL := Vector2(220, 250)
const GAP := 10.0
const GRID_Y := 190.0
const CARD_SIZE := Vector2(260, 270)
const CARD_CENTER := Vector2(360, 930)
const PLANETS_WITH_MOONS := [2, 3, 4, 5, 6, 7]

var _zones: Array = []
var _queue: Array = []
var _card: Control = null
var _current: Dictionary = {}
var _dragging := false
var _drag_offset := Vector2.ZERO
var _done := 0
var _errors := 0
var _moves := 0
var _time := 0.0
var _running := true
var _busy := false
var _bar: Dictionary
var _msg_lbl: Label
var _progress_lbl: Label


func _ready() -> void:
    UI.center_scene(self)
    add_child(Starfield.new())
    _bar = UI.top_bar(self, "Lunas de cada planeta")

    _msg_lbl = UI.label("Arrastra la luna a su planeta (o toca el planeta)", 20, Color(0.85, 0.88, 1.0))
    _msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _msg_lbl.size = Vector2(680, 70)
    _msg_lbl.position = Vector2(20, 110)
    add_child(_msg_lbl)
    _msg_lbl.resized.connect(func(): _msg_lbl.pivot_offset = _msg_lbl.size / 2.0)

    var x0 := (720.0 - 3.0 * CELL.x - 2.0 * GAP) / 2.0
    for k in PLANETS_WITH_MOONS.size():
        var z = PlanetZone.new()
        z.setup(PLANETS_WITH_MOONS[k], CELL)
        z.position = Vector2(x0 + (k % 3) * (CELL.x + GAP), GRID_Y + floori(k / 3.0) * (CELL.y + 12.0))
        add_child(z)
        z.gui_input.connect(_on_zone_input.bind(z))
        _zones.append(z)
        z.scale = Vector2.ZERO
        z.create_tween().tween_property(z, "scale", Vector2.ONE, 0.45).set_delay(k * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

    var note := UI.label("Mercurio y Venus no tienen lunas", 18, Color(1, 1, 1, 0.5))
    note.size = Vector2(680, 30)
    note.position = Vector2(20, 712)
    add_child(note)
    _progress_lbl = UI.label("", 22, Color("#ffd84a"))
    _progress_lbl.size = Vector2(680, 34)
    _progress_lbl.position = Vector2(20, 750)
    add_child(_progress_lbl)

    _queue = Data.moons.duplicate()
    _queue.shuffle()
    # Las que faltan en la biblioteca salen siempre
    var pending: Array = _queue.filter(func(m): return not Library.has("luna:" + m["name"]))
    var known: Array = _queue.filter(func(m): return Library.has("luna:" + m["name"]))
    _queue = pending + known
    _queue.resize(ROUNDS)
    _queue.shuffle()
    _next_moon()


func _process(delta: float) -> void:
    if _running:
        _time += delta
        _bar["time"].text = UI.fmt_time(_time)
    var over = _zone_under_card() if _dragging else null
    for z in _zones:
        z.hl = lerpf(z.hl, 1.0 if z == over else 0.0, minf(1.0, delta * 12.0))


func _next_moon() -> void:
    if _queue.is_empty():
        _finish()
        return
    _current = _queue.pop_back()
    _progress_lbl.text = tr("Luna %d de %d") % [_done + 1, ROUNDS]
    _card = Control.new()
    _card.size = CARD_SIZE
    _card.pivot_offset = CARD_SIZE / 2.0
    _card.draw.connect(_draw_card.bind(_card, _current["color"]))
    var pv = PlanetView.new()
    pv.setup(_current, 46.0)
    pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pv.position = Vector2((CARD_SIZE.x - pv.size.x) / 2.0, 22.0)
    _card.add_child(pv)
    var nl := UI.label(_current["name"], 30)
    nl.size = Vector2(CARD_SIZE.x, 44)
    nl.position = Vector2(0, 150)
    _card.add_child(nl)
    var q := UI.label("¿De qué planeta es?", 18, Color(1, 1, 1, 0.6))
    q.size = Vector2(CARD_SIZE.x, 30)
    q.position = Vector2(0, 200)
    _card.add_child(q)
    _card.gui_input.connect(_on_card_input)
    add_child(_card)
    _card.position = _card_home() + Vector2(0, 500)
    _card.create_tween().tween_property(_card, "position", _card_home(), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _card_home() -> Vector2:
    return CARD_CENTER - CARD_SIZE / 2.0


## Cada carta se dibuja a sí misma con su propio color (no depende de la luna actual).
func _draw_card(card: Control, c: Color) -> void:
    if not is_instance_valid(card):
        return
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0.09, 0.1, 0.24, 0.95)
    sb.set_corner_radius_all(26)
    sb.set_border_width_all(4)
    sb.border_color = c
    sb.shadow_color = Color(c.r, c.g, c.b, 0.35)
    sb.shadow_size = 14
    card.draw_style_box(sb, Rect2(Vector2.ZERO, card.size))


func _on_card_input(event: InputEvent) -> void:
    if _busy or not _running:
        return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            _dragging = true
            _drag_offset = get_global_mouse_position() - _card.global_position
            _card.create_tween().tween_property(_card, "scale", Vector2(0.8, 0.8), 0.12)
            Sound.play("pick")
        elif _dragging:
            _dragging = false
            var z = _zone_under_card()
            if z != null:
                _answer(z)
            else:
                _card_back()
    elif event is InputEventMouseMotion and _dragging:
        _card.global_position = get_global_mouse_position() - _drag_offset


func _on_zone_input(event: InputEvent, z) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if not _busy and _running and _card != null and not _dragging:
            _answer(z)


func _zone_under_card():
    if _card == null:
        return null
    var c := _card.global_position + _card.size / 2.0
    for z in _zones:
        if z.get_global_rect().has_point(c):
            return z
    return null


func _card_back() -> void:
    Sound.play("drop")
    var tw := _card.create_tween().set_parallel(true)
    tw.tween_property(_card, "position", _card_home(), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tw.tween_property(_card, "scale", Vector2.ONE, 0.2)


func _answer(z) -> void:
    _moves += 1
    _bar["moves"].text = tr("Mov: %d") % _moves
    var planet_info: Dictionary = Data.planets[z.planet_index]
    if z.planet_index == int(_current["planet"]):
        _busy = true
        _done += 1
        Sound.play("correct", 1.0 + _done * 0.03)
        var target: Vector2 = z.global_position + z.center
        var card := _card
        _card = null
        var tw := card.create_tween().set_parallel(true)
        tw.tween_property(card, "global_position", target - card.size / 2.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
        tw.tween_property(card, "scale", Vector2(0.1, 0.1), 0.35)
        tw.tween_property(card, "modulate:a", 0.0, 0.35)
        await tw.finished
        card.queue_free()
        z.add_moon(_current["color"])
        z.flash = 1.0
        UI.burst(self, target, _current["color"])
        Library.unlock(["luna:" + _current["name"]])
        UI.toast(self, tr("%s es una luna de %s") % [tr(_current["name"]), tr(planet_info["name"])], tr(_current["fact"]), _current["color"])
        _msg("¡Correcto!", Color("#8dff8a"))
        await get_tree().create_timer(0.4).timeout
        _busy = false
        _next_moon()
    else:
        _errors += 1
        Sound.play("wrong")
        z.bad = 1.0
        _msg(tr("%s no es luna de %s") % [tr(_current["name"]), tr(planet_info["name"])], Color("#ff7a7a"))
        var home := _card_home()
        var tw := _card.create_tween()
        tw.tween_property(_card, "scale", Vector2.ONE, 0.1)
        for k in 3:
            tw.tween_property(_card, "rotation", 0.1, 0.05)
            tw.tween_property(_card, "rotation", -0.1, 0.05)
        tw.tween_property(_card, "rotation", 0.0, 0.05)
        tw.tween_property(_card, "position", home, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _msg(text: String, color: Color) -> void:
    _msg_lbl.text = text
    _msg_lbl.add_theme_color_override("font_color", color)
    _msg_lbl.scale = Vector2(1.15, 1.15)
    _msg_lbl.create_tween().tween_property(_msg_lbl, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func _finish() -> void:
    _running = false
    _progress_lbl.text = tr("¡%d lunas en su lugar!") % ROUNDS
    Sound.play("win")
    await get_tree().create_timer(1.2).timeout
    var stars := 3 if _errors <= 1 else (2 if _errors <= 4 else 1)
    UI.show_result(self, "¡Experta en lunas!", tr("Tiempo: %s   Errores: %d") % [UI.fmt_time(_time), _errors], stars, _time, scene_file_path)
