extends Control
## Biblioteca: todos los planetas y lunas, con los datos que ya se descubrieron.

const Starfield := preload("res://scripts/starfield.gd")
const PlanetView := preload("res://scripts/planet_view.gd")
const GOLD := Color("#ffd84a")
const SOFT := Color(0.85, 0.88, 1.0)
const DIM := Color(1, 1, 1, 0.5)

var _body: Control


func _ready() -> void:
    UI.center_scene(self)
    add_child(Starfield.new())
    var back := UI.button("Menú", Color("#3a3f6b"), 22, Vector2(120, 56))
    back.position = Vector2(18, 24)
    back.pressed.connect(UI.go_to.bind("res://scenes/main_menu.tscn"))
    add_child(back)
    _show_grid()


func _new_body() -> void:
    if is_instance_valid(_body):
        _body.queue_free()
    _body = Control.new()
    _body.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_body)


func _text(parent: Control, text: String, pos: Vector2, box: Vector2, font_size: int, color: Color) -> Label:
    var l := UI.label(text, font_size, color)
    l.size = box
    l.position = pos
    parent.add_child(l)
    return l


# ---------------------------------------------------------------- Cuadrícula

func _show_grid() -> void:
    _new_body()
    _text(_body, "Biblioteca", Vector2(0, 84), Vector2(720, 70), 48, GOLD)
    _text(_body, tr("%d de %d datos descubiertos") % [Library.found_count(), Library.total()], Vector2(0, 152), Vector2(720, 34), 22, SOFT)
    var bar := ProgressBar.new()
    bar.max_value = Library.total()
    bar.value = Library.found_count()
    bar.show_percentage = false
    bar.position = Vector2(110, 194)
    bar.size = Vector2(500, 14)
    for st in [["background", Color(1, 1, 1, 0.14)], ["fill", GOLD]]:
        var sb := StyleBoxFlat.new()
        sb.bg_color = st[1]
        sb.set_corner_radius_all(7)
        bar.add_theme_stylebox_override(st[0], sb)
    _body.add_child(bar)

    for i in Data.planets.size():
        var p: Dictionary = Data.planets[i]
        var n := Library.planet_count(p["name"])
        var cell := _cell(p, 27.0, Vector2(30 + (i % 4) * 168, 230 + floori(i / 4.0) * 178), Vector2(156, 166), n > 0)
        _text(cell, "%d/%d" % [n, Library.PLANET_KEYS.size()], Vector2(0, 130), Vector2(156, 28), 18, GOLD if n == Library.PLANET_KEYS.size() else DIM)
        cell.pressed.connect(_show_planet.bind(p))

    _text(_body, "Lunas", Vector2(0, 590), Vector2(720, 44), 30, SOFT)
    for i in Data.moons.size():
        var m: Dictionary = Data.moons[i]
        var known := Library.has("luna:" + m["name"])
        var cell := _cell(m, 23.0, Vector2(30 + (i % 5) * 134, 642 + floori(i / 5.0) * 146), Vector2(124, 134), known)
        cell.pressed.connect(_show_moon.bind(m) if known else _locked_moon)


## Una casilla. Si no se ha descubierto, sale oscura y con "?".
func _cell(info: Dictionary, radius: float, pos: Vector2, box: Vector2, known: bool) -> Button:
    var b := UI.button("", Color(0.13, 0.15, 0.34) if known else Color(0.08, 0.09, 0.19), 20, box)
    b.position = pos
    _body.add_child(b)
    var pv = PlanetView.new()
    pv.setup(info, radius)
    pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pv.position = Vector2((box.x - pv.size.x) / 2.0, 8.0)
    pv.modulate = Color.WHITE if known else Color(0.16, 0.17, 0.3)
    b.add_child(pv)
    if not known:
        _text(b, "?", pv.position, pv.size, 34, Color(1, 1, 1, 0.75))
    _text(b, info["name"], Vector2(0, 8.0 + pv.size.y), Vector2(box.x, 32), 20, Color.WHITE if known else DIM)
    return b


func _locked_moon() -> void:
    UI.toast(self, "Todavía no la descubres", "Juega \"Lunas de cada planeta\" para desbloquearla.", GOLD)


# ---------------------------------------------------------------- Fichas

func _header(info: Dictionary, subtitle: String) -> void:
    _new_body()
    var pv = PlanetView.new()
    pv.setup(info, 88.0)
    pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pv.position = Vector2(360, 190) - pv.size / 2.0
    _body.add_child(pv)
    _text(_body, info["name"], Vector2(0, 300), Vector2(720, 60), 44, info.get("atmo", GOLD))
    _text(_body, subtitle, Vector2(0, 356), Vector2(720, 36), 24, SOFT)
    var back := UI.button("Volver", Color("#4a4f86"), 28, Vector2(300, 76))
    back.position = Vector2(210, 1170)
    back.pressed.connect(_show_grid)
    _body.add_child(back)


func _show_planet(p: Dictionary) -> void:
    _header(p, p["type"])
    var scroll := ScrollContainer.new()
    scroll.position = Vector2(40, 406)
    scroll.size = Vector2(640, 746)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _body.add_child(scroll)
    var list := VBoxContainer.new()
    list.add_theme_constant_override("separation", 10)
    scroll.add_child(list)
    var n: String = p["name"]
    list.add_child(_entry("De qué está hecho", p["comp"], Library.has(n + ":comp"), "Ordenar desde el Sol"))
    list.add_child(_entry("Tamaño", Data.size_text(p), Library.has(n + ":size"), "Ordenar por tamaño"))
    list.add_child(_entry("Dato curioso", p["fact"], Library.has(n + ":fact"), "Ordenar desde el Sol"))
    var traits: Array = Data.TRAITS[n]
    for i in traits.size():
        list.add_child(_entry(traits[i]["title"], traits[i]["detail"], Library.has_trait(n, i), "Memoria de planetas"))


func _show_moon(m: Dictionary) -> void:
    _header(m, tr("Luna de %s") % tr(Data.planets[m["planet"]]["name"]))
    var e := _entry("Dato curioso", m["fact"], true, "")
    e.position = Vector2(45, 420)
    _body.add_child(e)


## Un dato. Si falta, dice en qué juego se consigue.
func _entry(title: String, text: String, known: bool, game: String) -> PanelContainer:
    var p := PanelContainer.new()
    p.custom_minimum_size = Vector2(630, 0)
    p.mouse_filter = Control.MOUSE_FILTER_PASS
    var sb := UI.panel_style(Color(0.09, 0.1, 0.24, 0.92 if known else 0.5), Color(0.5, 0.6, 1.0, 0.6 if known else 0.2))
    sb.set_corner_radius_all(20)
    sb.set_border_width_all(2)
    sb.shadow_size = 0
    sb.content_margin_left = 22
    sb.content_margin_right = 22
    sb.content_margin_top = 12
    sb.content_margin_bottom = 14
    p.add_theme_stylebox_override("panel", sb)
    var v := VBoxContainer.new()
    v.mouse_filter = Control.MOUSE_FILTER_IGNORE
    p.add_child(v)
    v.add_child(UI.label(title if known else "???", 25, GOLD if known else DIM, HORIZONTAL_ALIGNMENT_LEFT))
    var body := UI.label(text if known else tr("Se descubre en: %s") % tr(game), 22, SOFT if known else DIM, HORIZONTAL_ALIGNMENT_LEFT)
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.custom_minimum_size = Vector2(584, 0)
    v.add_child(body)
    return p
