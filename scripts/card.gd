extends Control
## Carta del juego de memoria: un planeta o una pista de su composición.

signal tapped(card)

const PlanetView := preload("res://scripts/planet_view.gd")

var planet_index := 0
var is_planet := true
var face_up := false
var matched := false
var _front: Control
var _back: Control
var _info: Dictionary


func setup(idx: int, planet_card: bool, card_size: Vector2) -> void:
    planet_index = idx
    is_planet = planet_card
    _info = Data.planets[idx]
    size = card_size
    custom_minimum_size = card_size
    pivot_offset = card_size / 2.0

    _back = Control.new()
    _back.size = card_size
    _back.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _back.draw.connect(_draw_back)
    add_child(_back)

    _front = Control.new()
    _front.size = card_size
    _front.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _front.visible = false
    _front.draw.connect(_draw_front)
    add_child(_front)

    if is_planet:
        var ringed: bool = _info.get("rings", false)
        var pv = PlanetView.new()
        pv.setup(_info, 30.0 if ringed else 40.0)
        pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pv.position = Vector2((card_size.x - pv.size.x) / 2.0, 26.0)
        _front.add_child(pv)
        var nl := UI.label(_info["name"], 28)
        nl.size = Vector2(card_size.x, 40)
        nl.position = Vector2(0, card_size.y - 56)
        _front.add_child(nl)
    else:
        var cl := UI.label(_info["clue"], 19, Color(0.95, 0.95, 1.0))
        cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        cl.size = Vector2(card_size.x - 16, 118)
        cl.position = Vector2(8, 12)
        _front.add_child(cl)


func _ready() -> void:
    gui_input.connect(_on_gui_input)


func _on_gui_input(e: InputEvent) -> void:
    if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
        tapped.emit(self)


func flip(up: bool, with_sound: bool = true) -> void:
    face_up = up
    if with_sound:
        Sound.play("flip")
    var tw := create_tween()
    tw.tween_property(self, "scale:x", 0.0, 0.12).set_trans(Tween.TRANS_SINE)
    tw.tween_callback(_set_face.bind(up))
    tw.tween_property(self, "scale:x", 1.0, 0.12).set_trans(Tween.TRANS_SINE)


func _set_face(up: bool) -> void:
    _front.visible = up
    _back.visible = not up


func set_matched() -> void:
    matched = true
    _front.queue_redraw()
    var tw := create_tween()
    tw.tween_property(self, "scale", Vector2(1.12, 1.12), 0.15)
    tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func shake() -> void:
    var tw := create_tween()
    for k in 3:
        tw.tween_property(self, "rotation", 0.08, 0.05)
        tw.tween_property(self, "rotation", -0.08, 0.05)
    tw.tween_property(self, "rotation", 0.0, 0.05)


func _draw_front() -> void:
    var accent: Color = _info["atmo"]
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0.07, 0.08, 0.18) if is_planet else Color(0.12, 0.07, 0.22)
    sb.set_corner_radius_all(18)
    sb.set_border_width_all(5 if matched else 3)
    sb.border_color = Color("#8dff8a") if matched else Color(accent.r, accent.g, accent.b, 0.75)
    if matched:
        sb.shadow_color = Color(0.55, 1.0, 0.55, 0.35)
        sb.shadow_size = 12
    _front.draw_style_box(sb, Rect2(Vector2.ZERO, size))
    if is_planet:
        return
    # Fichas con los elementos/moléculas
    var font := ThemeDB.fallback_font
    var chips: Array = _info["chips"]
    var fs := 17
    var widths: Array = []
    var total := 0.0
    for ch in chips:
        var w := font.get_string_size(str(ch), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14.0
        widths.append(w)
        total += w
    total += 6.0 * (chips.size() - 1)
    var x := (size.x - total) / 2.0
    var y := size.y - 52.0
    for i in chips.size():
        var w: float = widths[i]
        var chip := StyleBoxFlat.new()
        chip.bg_color = Color(accent.r, accent.g, accent.b, 0.25)
        chip.set_corner_radius_all(12)
        chip.set_border_width_all(2)
        chip.border_color = accent
        _front.draw_style_box(chip, Rect2(x, y, w, 34))
        _front.draw_string(font, Vector2(x, y + 24), str(chips[i]), HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color.WHITE)
        x += w + 6.0


func _draw_back() -> void:
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#262b72")
    sb.set_corner_radius_all(18)
    sb.set_border_width_all(4)
    sb.border_color = Color("#8f9bff")
    _back.draw_style_box(sb, Rect2(Vector2.ZERO, size))
    var rng := RandomNumberGenerator.new()
    rng.seed = 7
    for i in 16:
        var p := Vector2(rng.randf_range(14.0, size.x - 14.0), rng.randf_range(14.0, size.y - 14.0))
        _back.draw_circle(p, rng.randf_range(1.0, 2.4), Color(1, 1, 1, 0.55))
    var c := size / 2.0 - Vector2(0, 10)
    _ring_half(c, true)
    _back.draw_circle(c, 30.0, Color("#ff9f45"), true, -1.0, true)
    _back.draw_circle(c - Vector2(7, 7), 19.0, Color("#ffc685"), true, -1.0, true)
    _ring_half(c, false)
    var font := ThemeDB.fallback_font
    _back.draw_string(font, Vector2(0, size.y - 22), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color(1, 1, 1, 0.85))


func _ring_half(c: Vector2, back: bool) -> void:
    var pts := PackedVector2Array()
    var a0 := PI if back else 0.0
    for i in 25:
        var a := a0 + PI * float(i) / 24.0
        pts.append(c + Vector2(cos(a) * 54.0, sin(a) * 14.0))
    _back.draw_polyline(pts, Color(1, 0.9, 0.7, 0.85), 4.0, true)
