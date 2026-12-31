extends Node
## Ayudas de interfaz: botones, etiquetas, transiciones, avisos y pantalla de resultado.

const Confetti := preload("res://scripts/confetti.gd")
const StarsRow := preload("res://scripts/stars_row.gd")
const Burst := preload("res://scripts/burst.gd")

## Lista única de juegos: la usan el menú y la pantalla final.
## [nombre, color, escena]. Para agregar un juego nuevo, solo añádelo aquí.
const GAMES := [
    ["Ordenar desde el Sol", "#5b6cff", "res://scenes/order_game.tscn"],
    ["Ordenar por tamaño", "#9b59ff", "res://scenes/size_game.tscn"],
    ["Memoria de planetas", "#ff7a59", "res://scenes/memory_game.tscn"],
    ["Lunas de cada planeta", "#2bb3d9", "res://scenes/moons_game.tscn"],
]

var _fade_layer: CanvasLayer
var _fade: ColorRect
var _changing := false
var _center_host: Control = null   # pantalla actual que se centra
var intro_done := false   # la intro se muestra solo al abrir la app
var _toast: CanvasLayer = null


func _ready() -> void:
    _fade_layer = CanvasLayer.new()
    _fade_layer.layer = 100
    add_child(_fade_layer)
    _fade = ColorRect.new()
    _fade.color = Color(0.02, 0.02, 0.07, 0.0)
    _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _fade.set_anchors_preset(Control.PRESET_FULL_RECT)
    _fade_layer.add_child(_fade)


## Cambia de escena con un fundido suave.
func go_to(path: String) -> void:
    if _changing:
        return
    _changing = true
    _fade.mouse_filter = Control.MOUSE_FILTER_STOP
    Sound.play("whoosh")
    var tw := create_tween()
    tw.tween_property(_fade, "color:a", 1.0, 0.3)
    await tw.finished
    get_tree().change_scene_to_file(path)
    await get_tree().process_frame
    await get_tree().process_frame
    var tw2 := create_tween()
    tw2.tween_property(_fade, "color:a", 0.0, 0.35)
    await tw2.finished
    _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _changing = false


func label(text: String, font_size: int, color: Color = Color.WHITE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
    var l := Label.new()
    l.text = text
    l.horizontal_alignment = align
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
    l.add_theme_constant_override("shadow_offset_x", 2)
    l.add_theme_constant_override("shadow_offset_y", 3)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return l


func button(text: String, color: Color, font_size: int = 34, min_size: Vector2 = Vector2(0, 90)) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = min_size
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", font_size)
    b.add_theme_color_override("font_color", Color.WHITE)
    b.add_theme_color_override("font_hover_color", Color.WHITE)
    b.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 0.85))
    b.add_theme_stylebox_override("normal", _btn_style(color))
    b.add_theme_stylebox_override("hover", _btn_style(color.lightened(0.12)))
    b.add_theme_stylebox_override("pressed", _btn_style(color.darkened(0.18)))
    # Desactivado: el mismo botón, más apagado
    b.add_theme_stylebox_override("disabled", _btn_style(color.darkened(0.55)))
    b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    b.resized.connect(_on_button_resized.bind(b))
    b.button_down.connect(_scale_to.bind(b, 0.94))
    b.button_down.connect(Sound.play.bind("click", 1.0))
    b.button_up.connect(_scale_to.bind(b, 1.0))
    return b


func _on_button_resized(b: Control) -> void:
    b.pivot_offset = b.size / 2.0


func _btn_style(c: Color) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = c
    sb.set_corner_radius_all(30)
    sb.border_width_bottom = 6
    sb.border_color = c.darkened(0.35)
    sb.content_margin_left = 26
    sb.content_margin_right = 26
    sb.content_margin_top = 12
    sb.content_margin_bottom = 12
    sb.shadow_color = Color(0, 0, 0, 0.35)
    sb.shadow_size = 8
    sb.shadow_offset = Vector2(0, 4)
    return sb


func _scale_to(n: Control, s: float) -> void:
    if not is_instance_valid(n):
        return
    var tw := n.create_tween()
    tw.tween_property(n, "scale", Vector2(s, s), 0.08)


func panel_style(bg: Color = Color(0.07, 0.08, 0.19, 0.95), border: Color = Color(0.5, 0.6, 1.0, 0.7)) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg
    sb.set_corner_radius_all(28)
    sb.set_border_width_all(3)
    sb.border_color = border
    sb.content_margin_left = 30
    sb.content_margin_right = 30
    sb.content_margin_top = 24
    sb.content_margin_bottom = 24
    sb.shadow_color = Color(0, 0, 0, 0.45)
    sb.shadow_size = 14
    return sb


## Barra superior común: botón Menú, título, movimientos y tiempo.
func top_bar(host: Control, title: String) -> Dictionary:
    League.begin(host.scene_file_path)
    var back := button("Menú", Color("#3a3f6b"), 24, Vector2(120, 56))
    back.position = Vector2(18, 24)
    back.pressed.connect(go_to.bind("res://scenes/main_menu.tscn"))
    host.add_child(back)
    var t := label(title, 24)
    t.size = Vector2(306, 64)
    t.position = Vector2(156, 24)
    host.add_child(t)
    var snd := sound_button()
    snd.position = Vector2(474, 24)
    host.add_child(snd)
    var m := label("Mov: 0", 24, Color(0.8, 0.85, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
    m.size = Vector2(150, 32)
    m.position = Vector2(552, 22)
    host.add_child(m)
    var tm := label("0:00", 24, Color(0.8, 0.85, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
    tm.size = Vector2(150, 32)
    tm.position = Vector2(552, 58)
    host.add_child(tm)
    return {"moves": m, "time": tm}


## Botón con un parlante dibujado: silencia o activa todo el sonido (música y efectos).
func sound_button() -> Button:
    var b := button("", Color("#3a3f6b"), 22, Vector2(56, 56))
    var icon := Control.new()
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    icon.set_anchors_preset(Control.PRESET_FULL_RECT)
    icon.draw.connect(_draw_speaker.bind(icon))
    b.add_child(icon)
    b.pressed.connect(_on_sound_button.bind(icon))
    return b


func _on_sound_button(icon: Control) -> void:
    Sound.set_all(not Sound.any_on())
    icon.queue_redraw()


func _draw_speaker(icon: Control) -> void:
    var c := icon.size / 2.0 + Vector2(-5, 0)
    icon.draw_set_transform(c, 0.0, Vector2(0.7, 0.7))
    c = Vector2.ZERO
    var on: bool = Sound.any_on()
    var col := Color.WHITE if on else Color(1, 1, 1, 0.6)
    var body := PackedVector2Array([
        c + Vector2(-12, -6), c + Vector2(-4, -6), c + Vector2(6, -15),
        c + Vector2(6, 15), c + Vector2(-4, 6), c + Vector2(-12, 6),
    ])
    icon.draw_colored_polygon(body, col)
    if on:
        icon.draw_arc(c + Vector2(6, 0), 9.0, -0.9, 0.9, 12, col, 3.0, true)
        icon.draw_arc(c + Vector2(6, 0), 16.0, -0.9, 0.9, 16, col, 3.0, true)
    else:
        var x := c + Vector2(18, 0)
        icon.draw_line(x + Vector2(-7, -7), x + Vector2(7, 7), Color("#ff7a7a"), 4.0, true)
        icon.draw_line(x + Vector2(-7, 7), x + Vector2(7, -7), Color("#ff7a7a"), 4.0, true)
    icon.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Centra verticalmente la pantalla en teléfonos más altos que 720x1280.
## El fondo de estrellas se sigue viendo completo (ver starfield.gd).
func center_scene(host: Control) -> void:
    _center_host = host
    _apply_center()
    var vp := host.get_viewport()
    if not vp.size_changed.is_connected(_apply_center):
        vp.size_changed.connect(_apply_center)


func _apply_center() -> void:
    if not is_instance_valid(_center_host):
        return
    var extra := _center_host.get_viewport_rect().size.y - 1280.0
    _center_host.position.y = maxf(0.0, extra / 2.0)


func fmt_time(t: float) -> String:
    var s := int(t)
    return "%d:%02d" % [floori(s / 60.0), s % 60]


## Aviso flotante con información (arriba o abajo de la pantalla).
func toast(host: Node, title: String, body: String, color: Color, at_top: bool = false) -> void:
    if is_instance_valid(_toast):
        _toast.queue_free()
    var layer := CanvasLayer.new()
    layer.layer = 20
    host.add_child(layer)
    _toast = layer
    var p := PanelContainer.new()
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var ts := panel_style(Color(0.05, 0.06, 0.15, 0.95), color)
    ts.content_margin_left = 18
    ts.content_margin_right = 18
    ts.content_margin_top = 10
    ts.content_margin_bottom = 12
    ts.set_corner_radius_all(18)
    p.add_theme_stylebox_override("panel", ts)
    var v := VBoxContainer.new()
    v.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var tl := label(title, 28, color, HORIZONTAL_ALIGNMENT_LEFT)
    var bl := label(body, 25, Color(0.9, 0.92, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
    bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    bl.custom_minimum_size = Vector2(624, 0)
    v.add_child(tl)
    v.add_child(bl)
    p.add_child(v)
    layer.add_child(p)
    var vs := host.get_viewport().get_visible_rect().size
    p.position = Vector2(30, -300.0 if at_top else vs.y + 50.0)
    await host.get_tree().process_frame
    if not is_instance_valid(p):
        return
    var target_y: float = 12.0 + _safe_top(vs) if at_top else vs.y - p.size.y - 16.0
    var tw := p.create_tween()
    tw.tween_property(p, "position:y", target_y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_interval(clampf(tr(body).length() * 0.045, 3.5, 7.0))   # más texto, más tiempo para leer
    tw.tween_property(p, "modulate:a", 0.0, 0.4)
    tw.tween_callback(layer.queue_free)


## Espacio de la cámara del teléfono, para que no tape los avisos de arriba.
func _safe_top(vs: Vector2) -> float:
    if not OS.has_feature("mobile"):
        return 0.0
    return DisplayServer.get_display_safe_area().position.y * vs.y / maxf(1.0, DisplayServer.window_get_size().y)


func burst(host: Node, pos: Vector2, color: Color) -> void:
    var b = Burst.new()
    b.color = color
    b.position = pos
    host.add_child(b)


## Tres estrellas pequeñas a partir de "pos" (centro de la primera).
func draw_small_stars(item: CanvasItem, pos: Vector2, count: int, r: float = 13.0) -> void:
    for i in 3:
        var col := Color("#ffd84a") if i < count else Color(0, 0, 0, 0.28)
        item.draw_colored_polygon(star_points(pos + Vector2(i * r * 2.15, 0), r, r * 0.45), col)


## Envía la partida a la Liga y muestra los puntos en la pantalla final.
func _send_to_league(l: Label, stars: int) -> void:
    var r := await League.finish(stars)
    if not is_instance_valid(l):
        return
    if r["ok"]:
        l.text = tr("Liga espacial: +%d puntos") % int(r["points"])
        l.add_theme_color_override("font_color", Color("#8dff8a"))
    elif r["error"] == "day_limit":
        l.text = "Ya sumaste el máximo de hoy en la Liga"
    else:
        l.text = "Esta partida no sumó en la Liga"


## Llama de la racha. "h" es la altura; apagada se ve gris.
func draw_flame(item: CanvasItem, c: Vector2, h: float, on: bool) -> void:
    item.draw_colored_polygon(_flame_points(c, h), Color("#ff7a2e") if on else Color("#7d84ad"))
    item.draw_colored_polygon(_flame_points(c + Vector2(0, h * 0.2), h * 0.52), Color("#ffd84a") if on else Color("#a9afd0"))


func _flame_points(c: Vector2, h: float) -> PackedVector2Array:
    var shape := [
        Vector2(0.04, -0.5), Vector2(0.2, -0.27), Vector2(0.33, -0.02), Vector2(0.37, 0.18),
        Vector2(0.3, 0.36), Vector2(0.15, 0.48), Vector2(0, 0.5), Vector2(-0.15, 0.48),
        Vector2(-0.3, 0.36), Vector2(-0.37, 0.18), Vector2(-0.32, 0.0), Vector2(-0.22, -0.16),
        Vector2(-0.12, -0.04), Vector2(-0.05, -0.22),
    ]
    var pts := PackedVector2Array()
    for p in shape:
        pts.append(c + p * h)
    return pts


func _draw_label_flame(l: Label) -> void:
    var text_w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
    draw_flame(l, Vector2(l.size.x / 2.0 - text_w / 2.0 - 28.0, l.size.y / 2.0), 34.0, true)


## Llama con el número de días para el menú. Al tocarla explica cómo funciona.
func streak_button(host: Node) -> Button:
    var b := button("", Color("#3a3f6b"), 24, Vector2(112, 56))
    var days := Streak.current()
    var on := Streak.lit()
    var icon := Control.new()
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    icon.draw.connect(func(): draw_flame(icon, Vector2(34, 26), 36.0, on))
    b.add_child(icon)
    var n := label(str(days), 26, Color.WHITE if on else Color(1, 1, 1, 0.7))
    n.position = Vector2(54, 0)
    n.size = Vector2(46, 52)
    b.add_child(n)
    var body := tr("Juega hoy para encender tu llama.") if not on else tr("¡Ya jugaste hoy! Vuelve mañana para que siga creciendo.")
    b.pressed.connect(func(): toast(host, tr("Días seguidos: %d   Mejor racha: %d") % [days, Streak.best], body, Color("#ffb05c")))
    return b


func _draw_record_stars(l: Label, count: int) -> void:
    var text_w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
    draw_small_stars(l, Vector2(l.size.x / 2.0 + text_w / 2.0 + 28.0, l.size.y / 2.0), count)


## Botón de juego del menú: nombre a la izquierda y récord (estrellas y tiempo) a la derecha.
func game_button(game: Array, min_size: Vector2) -> Button:
    var b := button(game[0], Color(game[1]), 30, min_size)
    b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    var played: bool = Records.has_record(game[2])
    var stars := Control.new()
    stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
    stars.position = Vector2(min_size.x - 94.0, 32.0 if played else 43.0)
    stars.draw.connect(draw_small_stars.bind(stars, Vector2.ZERO, Records.best_stars(game[2])))
    b.add_child(stars)
    if played:
        var t := label(fmt_time(Records.best_time(game[2])), 22)
        t.size = Vector2(100, 28)
        t.position = Vector2(min_size.x - 116.0, 48.0)
        b.add_child(t)
    return b


func star_points(c: Vector2, r_out: float, r_in: float) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in 10:
        var a := -PI / 2.0 + i * PI / 5.0
        var r := r_out if i % 2 == 0 else r_in
        pts.append(c + Vector2(cos(a), sin(a)) * r)
    return pts


## El juego que sigue en la lista; después del último, vuelve al primero.
func _next_game(scene: String) -> Array:
    for i in GAMES.size():
        if GAMES[i][2] == scene:
            return GAMES[(i + 1) % GAMES.size()]
    return GAMES[0]


## Deja espacio a un lado del texto para un dibujo, y así el conjunto queda centrado.
func _with_side(l: Label, left: int, right: int) -> MarginContainer:
    var m := MarginContainer.new()
    m.add_theme_constant_override("margin_left", left)
    m.add_theme_constant_override("margin_right", right)
    m.add_child(l)
    return m


## Pantalla final: estrellas, récord, "Jugar de nuevo", el siguiente juego y "Menú".
func show_result(host: Node, title: String, subtitle: String, stars: int, time: float, current_scene: String) -> void:
    var had_record := Records.has_record(current_scene)
    var old_stars := Records.best_stars(current_scene)
    var old_time := Records.best_time(current_scene)
    var is_new := Records.submit(current_scene, stars, time)
    var flame_up := Streak.mark_played()
    var layer := CanvasLayer.new()
    layer.layer = 30
    host.add_child(layer)
    var vs := host.get_viewport().get_visible_rect().size
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0)
    dim.size = vs
    layer.add_child(dim)
    dim.create_tween().tween_property(dim, "color:a", 0.6, 0.4)
    layer.add_child(Confetti.new())

    var p := PanelContainer.new()
    p.add_theme_stylebox_override("panel", panel_style(Color(0.07, 0.08, 0.19, 0.97), Color("#ffd84a")))
    p.modulate.a = 0.0
    layer.add_child(p)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 14)
    p.add_child(v)
    var tl := label(title, 44, Color("#ffd84a"))
    tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tl.custom_minimum_size = Vector2(560, 0)
    v.add_child(tl)
    var row = StarsRow.new()
    row.custom_minimum_size = Vector2(560, 120)
    v.add_child(row)
    var sl := label(subtitle, 28, Color(0.85, 0.88, 1.0))
    v.add_child(sl)
    if is_new:
        v.add_child(label("¡Nuevo récord!", 32, Color("#8dff8a")))
    if had_record:
        # El récord anterior (o el actual, si no se superó) con sus estrellas
        var rec_text := (tr("Antes: %s") if is_new else tr("Tu récord: %s")) % fmt_time(old_time)
        var rl := label(rec_text, 26, Color(0.85, 0.88, 1.0) if is_new else Color("#ffd84a"))
        rl.draw.connect(_draw_record_stars.bind(rl, old_stars))
        v.add_child(_with_side(rl, 0, 96))
    if flame_up:
        var days := Streak.current()
        var days_text := tr("¡Llama encendida!") if days == 1 else tr("¡%d días seguidos!") % days
        var fl := label(days_text, 28, Color("#ffb05c"))
        fl.draw.connect(_draw_label_flame.bind(fl))
        v.add_child(_with_side(fl, 46, 0))
    if League.joined():
        var ll := label("Liga espacial: enviando...", 28, Color(0.85, 0.88, 1.0))
        v.add_child(ll)
        _send_to_league(ll, stars)
    var again := button("Jugar de nuevo", Color("#2bb39a"), 36, Vector2(560, 100))
    again.pressed.connect(go_to.bind(current_scene))
    v.add_child(again)
    var next: Array = _next_game(current_scene)
    var nb := button(tr("Siguiente: %s") % tr(next[0]), Color(next[1]), 28, Vector2(560, 80))
    nb.pressed.connect(go_to.bind(next[2]))
    v.add_child(nb)
    var menu := button("Menú", Color("#3a3f6b"), 26, Vector2(240, 66))
    menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    menu.pressed.connect(go_to.bind("res://scenes/main_menu.tscn"))
    v.add_child(menu)

    await host.get_tree().process_frame
    if not is_instance_valid(p):
        return
    p.position = (vs - p.size) / 2.0
    p.pivot_offset = p.size / 2.0
    p.scale = Vector2(0.7, 0.7)
    var tw := p.create_tween().set_parallel(true)
    tw.tween_property(p, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_property(p, "modulate:a", 1.0, 0.3)
    row.animate(stars)
