extends Control
## Menú principal: título animado y mini sistema solar girando.

const Starfield := preload("res://scripts/starfield.gd")
const PlanetView := preload("res://scripts/planet_view.gd")
const SunView := preload("res://scripts/sun_view.gd")
const Ship := preload("res://scripts/ship.gd")
const Intro := preload("res://scripts/intro.gd")

const CENTER := Vector2(360, 470)
const TITLE := "COSMEMO"

var _orbiters: Array = []
var _letters: Array = []
var _orbit_layer: Control
var _t := 0.0
var _ship
var _ship_ang := 0.0
var _music_btn: Button
var _sfx_btn: Button


func _toggle_music() -> void:
    Sound.set_music(not Sound.music_on)
    _refresh_sound_buttons()


func _toggle_sfx() -> void:
    Sound.set_sfx(not Sound.sfx_on)
    _refresh_sound_buttons()


## Selector de idioma ES | EN arriba a la derecha. El idioma actual va resaltado.
func _build_lang_switch() -> void:
    var sw := HBoxContainer.new()
    sw.add_theme_constant_override("separation", 0)
    sw.position = Vector2(574, 26)
    add_child(sw)
    for code in ["es", "en"]:
        var b := Button.new()
        b.text = code.to_upper()
        b.custom_minimum_size = Vector2(62, 46)
        b.focus_mode = Control.FOCUS_NONE
        b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
        b.add_theme_font_size_override("font_size", 20)
        var on: bool = code == Data.lang
        b.add_theme_color_override("font_color", Color.WHITE if on else Color(1, 1, 1, 0.55))
        b.add_theme_color_override("font_hover_color", Color.WHITE)
        b.add_theme_color_override("font_pressed_color", Color.WHITE)
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color("#5b6cff") if on else Color(1, 1, 1, 0.06)
        sb.set_border_width_all(2)
        sb.border_color = Color("#5b6cff") if on else Color(1, 1, 1, 0.25)
        var left: bool = code == "es"
        sb.corner_radius_top_left = 23 if left else 0
        sb.corner_radius_bottom_left = 23 if left else 0
        sb.corner_radius_top_right = 0 if left else 23
        sb.corner_radius_bottom_right = 0 if left else 23
        for st in ["normal", "hover", "pressed"]:
            b.add_theme_stylebox_override(st, sb)
        b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
        b.pressed.connect(_set_lang.bind(code))
        sw.add_child(b)


func _set_lang(code: String) -> void:
    if code == Data.lang:
        return
    Sound.play("click")
    Data.set_lang(code)
    get_tree().reload_current_scene()


func _refresh_sound_buttons() -> void:
    _music_btn.text = tr("Música") + ": " + tr("Sí" if Sound.music_on else "No")
    _sfx_btn.text = tr("Efectos") + ": " + tr("Sí" if Sound.sfx_on else "No")
    _music_btn.modulate = Color.WHITE if Sound.music_on else Color(1, 1, 1, 0.55)
    _sfx_btn.modulate = Color.WHITE if Sound.sfx_on else Color(1, 1, 1, 0.55)


func _ready() -> void:
    UI.center_scene(self)
    add_child(Starfield.new())

    _orbit_layer = Control.new()
    _orbit_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _orbit_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
    _orbit_layer.draw.connect(_draw_orbits)
    add_child(_orbit_layer)

    var sun := SunView.new()
    sun.radius = 48.0
    sun.size = Vector2(260, 260)
    sun.position = CENTER - sun.size / 2.0
    sun.z_index = 1
    add_child(sun)

    for i in Data.planets.size():
        var info: Dictionary = Data.planets[i]
        var pv = PlanetView.new()
        var sz: float = info["size"]
        pv.setup(info, 6.0 + sz * 0.24)
        pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pv.float_enabled = false
        add_child(pv)
        _orbiters.append({
            "node": pv,
            "rx": 95.0 + i * 33.0,
            "speed": 1.2 / pow(i + 1.0, 0.8),
            "ang": randf() * TAU,
        })

    # La nave que da vueltas alrededor del sistema solar
    _ship = Ship.new()
    _ship.scale = Vector2(0.3, 0.3)
    add_child(_ship)

    # Título con letras que flotan
    var colors := [Color("#ffd84a"), Color("#ffb05c"), Color("#ff7a8a"), Color("#c58cff"), Color("#7fa8ff"), Color("#6fe3ff"), Color("#8dff8a")]
    var spacing := 88.0
    var x0 := 360.0 - spacing * TITLE.length() / 2.0
    for i in TITLE.length():
        var l := UI.label(TITLE[i], 96, colors[i % colors.size()])
        l.size = Vector2(spacing, 130)
        l.position = Vector2(x0 + i * spacing, 110)
        add_child(l)
        _letters.append(l)

    var sub := UI.label("Ordena los planetas y descubre de qué están hechos", 28, Color(0.8, 0.85, 1.0))
    sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    sub.size = Vector2(640, 80)
    sub.position = Vector2(40, 250)
    add_child(sub)

    var box := VBoxContainer.new()
    box.position = Vector2(110, 690)
    box.custom_minimum_size = Vector2(500, 0)
    box.add_theme_constant_override("separation", 16)
    add_child(box)

    for g in UI.GAMES:
        var gb := UI.game_button(g, Vector2(500, 92))
        gb.pressed.connect(UI.go_to.bind(g[2]))
        box.add_child(gb)
    var learn := HBoxContainer.new()
    learn.add_theme_constant_override("separation", 20)
    box.add_child(learn)
    var lib := UI.button("Biblioteca", Color("#c2558f"), 28, Vector2(240, 80))
    lib.pressed.connect(UI.go_to.bind("res://scenes/library.tscn"))
    learn.add_child(lib)
    var b3 := UI.button("Cómo jugar", Color("#2bb39a"), 28, Vector2(240, 80))
    b3.pressed.connect(_show_help)
    learn.add_child(b3)

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 20)
    box.add_child(row)
    _music_btn = UI.button("", Color("#4a4f86"), 26, Vector2(240, 70))
    _music_btn.pressed.connect(_toggle_music)
    row.add_child(_music_btn)
    _sfx_btn = UI.button("", Color("#4a4f86"), 26, Vector2(240, 70))
    _sfx_btn.pressed.connect(_toggle_sfx)
    row.add_child(_sfx_btn)

    var streak := UI.streak_button(self)
    streak.position = Vector2(24, 22)
    add_child(streak)
    var league := UI.button("Liga espacial", Color("#c9a227"), 24, Vector2(240, 56))
    league.position = Vector2(240, 22)
    league.pressed.connect(UI.go_to.bind("res://scenes/league.tscn"))
    add_child(league)
    _build_lang_switch()
    _refresh_sound_buttons()

    if not UI.intro_done:
        UI.intro_done = true
        _show_intro()

    box.modulate.a = 0.0
    var tw := box.create_tween().set_parallel(true)
    tw.tween_property(box, "modulate:a", 1.0, 0.6).set_delay(0.2)
    tw.tween_property(box, "position:y", 640.0, 0.6).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)



func _show_intro() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 40
    add_child(layer)
    layer.add_child(Intro.new())


func _process(delta: float) -> void:
    _t += delta
    # Nave en órbita: mira hacia donde avanza
    _ship_ang += delta * 0.35
    var dir := Vector2(-sin(_ship_ang) * 250.0, cos(_ship_ang) * 130.0)
    var sp := CENTER + Vector2(cos(_ship_ang) * 250.0, sin(_ship_ang) * 130.0)
    _ship.position = sp - _ship.size / 2.0
    _ship.rotation = dir.angle() + PI / 2.0
    _ship.z_index = 3 if sin(_ship_ang) > 0.0 else 0
    for o in _orbiters:
        o["ang"] += float(o["speed"]) * delta
        var a: float = o["ang"]
        var rx: float = o["rx"]
        var pv: Control = o["node"]
        var p := CENTER + Vector2(cos(a) * rx, sin(a) * rx * 0.33)
        pv.position = p - pv.size / 2.0
        pv.z_index = 2 if sin(a) > 0.0 else 0
    for i in _letters.size():
        var l: Label = _letters[i]
        l.position.y = 110.0 + sin(_t * 2.6 - i * 0.55) * 12.0


func _draw_orbits() -> void:
    for o in _orbiters:
        var rx: float = o["rx"]
        var pts := PackedVector2Array()
        for i in 65:
            var a := TAU * i / 64.0
            pts.append(CENTER + Vector2(cos(a) * rx, sin(a) * rx * 0.33))
        _orbit_layer.draw_polyline(pts, Color(1, 1, 1, 0.08), 1.5, true)


func _show_help() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 30
    add_child(layer)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.6)
    dim.size = get_viewport_rect().size
    layer.add_child(dim)
    var p := PanelContainer.new()
    p.add_theme_stylebox_override("panel", UI.panel_style())
    layer.add_child(p)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 18)
    p.add_child(v)
    v.add_child(UI.label("Cómo jugar", 44, Color("#ffd84a")))
    var txt := tr("ORDENAR DESDE EL SOL") + "\n" + tr("Arrastra cada planeta a su lugar, del más cercano al más lejano.") + "\n\n" \
        + tr("ORDENAR POR TAMAÑO") + "\n" + tr("Del más pequeño al más grande. ¡Aprende cuánto mide cada uno!") + "\n\n" \
        + tr("MEMORIA DE PLANETAS") + "\n" + tr("Memoriza las cartas y encuentra los planetas iguales.") + "\n\n" \
        + tr("LUNAS DE CADA PLANETA") + "\n" + tr("Lleva cada luna a su planeta: arrástrala o toca el planeta.") + "\n\n" \
        + tr("TRUCO") + ": \"" + tr(Data.MNEMONIC) + "\""
    var body := UI.label(txt, 26, Color(0.9, 0.92, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.custom_minimum_size = Vector2(580, 0)
    v.add_child(body)
    var ok := UI.button("¡Entendido!", Color("#5b6cff"), 32, Vector2(580, 86))
    ok.pressed.connect(layer.queue_free)
    v.add_child(ok)
    await get_tree().process_frame
    if is_instance_valid(p):
        p.position = (get_viewport_rect().size - p.size) / 2.0
