extends Control
## Carta del juego de memoria: un planeta o una característica del planeta.
## La carta de característica se pinta del color del planeta (pista visual).

signal tapped(card)

const PlanetView := preload("res://scripts/planet_view.gd")

var planet_index := 0
var is_planet := true
var face_up := false
var matched := false
var _front: Control
var _back: Control
var _info: Dictionary
var trait_info: Dictionary = {}   # {"title", "detail"} en las cartas de característica
var _tinted := false              # true cuando el jugador la voltea: toma el color del planeta


func setup(idx: int, planet_card: bool, card_size: Vector2, p_trait: Dictionary = {}) -> void:
    planet_index = idx
    is_planet = planet_card
    trait_info = p_trait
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
        var text_w := card_size.x - 16.0
        # Título (la característica principal), arriba
        var title_h := 84.0
        var tfs := _fit_font_size(tr(trait_info["title"]), text_w, title_h, 24, 16)
        var tl := UI.label(trait_info["title"], tfs, Color.WHITE)
        tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        tl.size = Vector2(text_w, title_h)
        tl.position = Vector2(8, 8)
        _front.add_child(tl)
        # Detalle para aprender, abajo
        var detail_h := card_size.y - title_h - 26.0
        var dfs := _fit_font_size(tr(trait_info["detail"]), text_w, detail_h, 17, 12)
        var dl := UI.label(trait_info["detail"], dfs, Color(1, 1, 1, 0.92))
        dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        dl.size = Vector2(text_w, detail_h)
        dl.position = Vector2(8, title_h + 18.0)
        _front.add_child(dl)


## Busca el tamaño de letra más grande (de max_fs a min_fs) con el que el texto cabe.
func _fit_font_size(text: String, w: float, h: float, max_fs: int, min_fs: int) -> int:
    var font := ThemeDB.fallback_font
    for fs in range(max_fs, min_fs - 1, -1):
        var lines := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
        if lines.y <= h - 6.0:
            return fs
    return min_fs


func _ready() -> void:
    gui_input.connect(_on_gui_input)


func _on_gui_input(e: InputEvent) -> void:
    if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
        tapped.emit(self)


func flip(up: bool, with_sound: bool = true, tint: bool = false) -> void:
    face_up = up
    if with_sound:
        Sound.play("flip")
    var tw := create_tween()
    tw.tween_property(self, "scale:x", 0.0, 0.12).set_trans(Tween.TRANS_SINE)
    tw.tween_callback(_set_face.bind(up, tint))
    tw.tween_property(self, "scale:x", 1.0, 0.12).set_trans(Tween.TRANS_SINE)


func _set_face(up: bool, tint: bool = false) -> void:
    if up:
        _tinted = tint
        _front.queue_redraw()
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
    sb.set_corner_radius_all(18)
    if matched:
        # Pareja encontrada: las dos cartas quedan en verde
        sb.bg_color = Color("#1d5a2c")
        sb.set_border_width_all(5)
        sb.border_color = Color("#8dff8a")
        sb.shadow_color = Color(0.55, 1.0, 0.55, 0.35)
        sb.shadow_size = 12
    elif is_planet:
        sb.bg_color = Color(0.07, 0.08, 0.18)
        sb.set_border_width_all(3)
        sb.border_color = Color(accent.r, accent.g, accent.b, 0.75)
    elif _tinted:
        # Pista: al tocarla, la característica toma el color de su planeta
        sb.bg_color = Color(_info["color"]).darkened(0.45)
        sb.set_border_width_all(4)
        sb.border_color = accent
    else:
        sb.bg_color = Color(0.12, 0.07, 0.22)
        sb.set_border_width_all(3)
        sb.border_color = Color(0.75, 0.7, 1.0, 0.6)
    _front.draw_style_box(sb, Rect2(Vector2.ZERO, size))
    if not is_planet and not matched:
        # Línea entre el título y el detalle
        var lc := accent if _tinted else Color(0.75, 0.7, 1.0)
        _front.draw_line(Vector2(24, 98), Vector2(size.x - 24, 98), Color(lc.r, lc.g, lc.b, 0.8), 2.0, true)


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
