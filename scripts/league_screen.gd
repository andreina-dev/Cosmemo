extends Control
## Pantalla de la Liga espacial: elegir apodo, tabla de la semana y borrar la cuenta.

const Starfield := preload("res://scripts/starfield.gd")
const GOLD := Color("#ffd84a")
const SOFT := Color(0.85, 0.88, 1.0)
const RED := Color("#ff7a7a")
const MEDALS := [Color("#ffd84a"), Color("#d5dcec"), Color("#e09a5c")]
const ERRORS := {
    "offline": "No hay conexión. Revisa tu internet.",
    "nick_taken": "Ese apodo ya existe. Prueba con otro.",
    "nick_invalid": "Usa de 3 a 12 letras o números, sin espacios.",
    "too_many": "Demasiados registros hoy. Prueba mañana.",
}

var _body: Control


func _ready() -> void:
    UI.center_scene(self)
    add_child(Starfield.new())
    var back := UI.button("Menú", Color("#3a3f6b"), 22, Vector2(120, 56))
    back.position = Vector2(18, 24)
    back.pressed.connect(UI.go_to.bind("res://scenes/main_menu.tscn"))
    add_child(back)
    var title := UI.label("Liga espacial", 52, GOLD)
    title.size = Vector2(720, 80)
    title.position = Vector2(0, 96)
    add_child(title)
    if League.joined():
        _show_table()
    else:
        _show_form()


func _new_body() -> void:
    if is_instance_valid(_body):
        _body.queue_free()
    _body = Control.new()
    _body.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_body)


func _text(text: String, y: float, h: float, font_size: int, color: Color) -> Label:
    var l := UI.label(text, font_size, color)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.size = Vector2(620, h)
    l.position = Vector2(50, y)
    _body.add_child(l)
    return l


# ---------------------------------------------------------------- Registro

func _show_form() -> void:
    _new_body()
    _text("Gana puntos con tus estrellas y compite cada semana.", 180, 80, 26, SOFT)
    var edit := LineEdit.new()
    edit.placeholder_text = tr("Tu apodo")
    edit.max_length = 12
    edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
    edit.size = Vector2(500, 92)
    edit.position = Vector2(110, 290)
    edit.add_theme_font_size_override("font_size", 38)
    for st in ["normal", "focus"]:
        var sb := UI.panel_style()
        sb.set_content_margin_all(12)
        sb.border_color = GOLD if st == "focus" else Color(0.5, 0.6, 1.0, 0.7)
        edit.add_theme_stylebox_override(st, sb)
    _body.add_child(edit)
    var msg := _text("De 3 a 12 letras o números.", 392, 60, 22, SOFT)
    var join := UI.button("Entrar a la Liga", Color("#2bb39a"), 32, Vector2(500, 90))
    join.position = Vector2(110, 466)
    _body.add_child(join)
    _text("No uses tu nombre real. Los demás jugadores verán tu apodo, tus puntos y tus días seguidos. No pedimos correo ni contraseña. Para mayores de 13 años.", 580, 120, 20, Color(1, 1, 1, 0.65))
    var send := func():
        if join.disabled:
            return
        join.disabled = true
        edit.editable = false
        _set_msg(msg, "Un momento...", SOFT)
        var err := await League.register(edit.text.strip_edges())
        if not is_inside_tree():
            return
        if err == "":
            Sound.play("star")
            _show_table()
            return
        Sound.play("wrong")
        _set_msg(msg, ERRORS.get(err, "Algo falló. Prueba otra vez."), RED)
        join.disabled = false
        edit.editable = true
    join.pressed.connect(send)
    edit.text_submitted.connect(func(_t): send.call())


func _set_msg(l: Label, text: String, color: Color) -> void:
    l.text = text
    l.add_theme_color_override("font_color", color)


# ---------------------------------------------------------------- Tabla

func _show_table() -> void:
    _new_body()
    var info := _text("Un momento...", 172, 44, 22, SOFT)
    var r := await League.ranking()
    if not is_inside_tree():
        return
    if not r["ok"]:
        if not League.joined():
            _show_form()
            return
        _set_msg(info, ERRORS.get(r["error"], "Algo falló. Prueba otra vez."), RED)
        var again := UI.button("Reintentar", Color("#5b6cff"), 28, Vector2(300, 80))
        again.position = Vector2(210, 250)
        again.pressed.connect(_show_table)
        _body.add_child(again)
        return
    var left := int(r["ends_in"])
    info.text = tr("La semana termina en %d d %d h") % [floori(left / 86400.0), floori((left % 86400) / 3600.0)]

    var scroll := ScrollContainer.new()
    scroll.position = Vector2(40, 226)
    scroll.size = Vector2(640, 780)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _body.add_child(scroll)
    var list := VBoxContainer.new()
    list.add_theme_constant_override("separation", 8)
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)
    var top: Array = r["top"]
    if top.is_empty():
        var empty := UI.label("Nadie tiene puntos todavía. ¡Sé la primera persona!", 26, SOFT)
        empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        empty.custom_minimum_size = Vector2(620, 200)
        list.add_child(empty)
    for i in top.size():
        list.add_child(_row(i, top[i]))

    var me: Dictionary = r["me"]
    var panel := Panel.new()
    panel.add_theme_stylebox_override("panel", UI.panel_style(Color(0.07, 0.08, 0.19, 0.97), GOLD))
    panel.position = Vector2(40, 1026)
    panel.size = Vector2(640, 100)
    _body.add_child(panel)
    var mine := UI.label(League.nick, 28, GOLD)
    mine.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
    mine.size = Vector2(640, 48)
    mine.position = Vector2(0, 6)
    panel.add_child(mine)
    var rank := int(me["rank"])
    var status := tr("Puesto %d   %d puntos") % [rank, int(me["points"])] if rank > 0 else tr("Juega una partida para entrar en la tabla")
    var sl := UI.label(status, 24, SOFT)
    sl.size = Vector2(640, 40)
    sl.position = Vector2(0, 50)
    panel.add_child(sl)

    var del := UI.button("Borrar mi cuenta", Color("#4a4f86"), 20, Vector2(260, 60))
    del.position = Vector2(230, 1150)
    del.pressed.connect(_ask_delete)
    _body.add_child(del)


func _row(i: int, d: Dictionary) -> Control:
    var me: bool = d["me"]
    var row := Panel.new()
    row.custom_minimum_size = Vector2(630, 64)
    row.mouse_filter = Control.MOUSE_FILTER_PASS
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#5b6cff", 0.55) if me else Color(0.09, 0.1, 0.24, 0.85)
    sb.set_corner_radius_all(18)
    row.add_theme_stylebox_override("panel", sb)
    var pos := UI.label(str(i + 1), 28, MEDALS[i] if i < 3 else Color(1, 1, 1, 0.6))
    pos.size = Vector2(70, 64)
    row.add_child(pos)
    var n := UI.label(str(d["nick"]), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
    n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # un apodo "Luna" no se traduce
    n.size = Vector2(290, 64)
    n.position = Vector2(76, 0)
    row.add_child(n)
    var streak := int(d["streak"])
    if streak > 0:
        var f := Control.new()
        f.mouse_filter = Control.MOUSE_FILTER_IGNORE
        f.draw.connect(func(): UI.draw_flame(f, Vector2(394, 31), 30.0, true))
        row.add_child(f)
        var s := UI.label(str(streak), 22, Color("#ffb05c"), HORIZONTAL_ALIGNMENT_LEFT)
        s.size = Vector2(70, 64)
        s.position = Vector2(412, 0)
        row.add_child(s)
    var p := UI.label(str(int(d["points"])), 28, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
    p.size = Vector2(130, 64)
    p.position = Vector2(480, 0)
    row.add_child(p)
    return row


func _ask_delete() -> void:
    _new_body()
    _text("¿Borrar tu cuenta de la Liga?", 220, 60, 34, GOLD)
    var msg := _text("Se borran tu apodo y tus puntos, y no se pueden recuperar. Tus récords del teléfono se quedan.", 290, 110, 24, SOFT)
    var no := UI.button("No, volver", Color("#2bb39a"), 30, Vector2(500, 86))
    no.position = Vector2(110, 430)
    no.pressed.connect(_show_table)
    _body.add_child(no)
    var yes := UI.button("Sí, borrar", Color("#c2455a"), 30, Vector2(500, 86))
    yes.position = Vector2(110, 536)
    _body.add_child(yes)
    yes.pressed.connect(func():
        yes.disabled = true
        no.disabled = true
        var done := await League.delete_account()
        if not is_inside_tree():
            return
        if done:
            _show_form()
        else:
            _set_msg(msg, ERRORS["offline"], RED)
            yes.disabled = false
            no.disabled = false)
