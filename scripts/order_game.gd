extends Control
## Juego de ordenar planetas. Dos modos:
##   "distance": del más cercano al Sol al más lejano.
##   "size": del más pequeño al más grande.

const Starfield := preload("res://scripts/starfield.gd")
const PlanetView := preload("res://scripts/planet_view.gd")
const SunView := preload("res://scripts/sun_view.gd")

const SLOT_X := 150.0
const SLOT_Y0 := 330.0
const SLOT_DY := 118.0
const TRAY_X := 548.0
const SNAP_DIST := 85.0

@export var mode := "distance"

var _target: Dictionary = {}   # índice del planeta -> lugar correcto

var _slots: Array = []
var _planets: Array = []
var _dragging = null
var _drag_offset := Vector2.ZERO
var _placed := 0
var _errors := 0
var _moves := 0
var _time := 0.0
var _running := true
var _t := 0.0
var _hint_shown := false
var _bar: Dictionary
var _msg_lbl: Label
var _slot_layer: Control
var _drag_lbl: Label   # nombre del planeta que se muestra mientras se arrastra


func _ready() -> void:
    UI.center_scene(self)
    add_child(Starfield.new())
    _build_targets()
    var by_size := mode == "size"
    _bar = UI.top_bar(self, "Ordena por tamaño" if by_size else "Ordena desde el Sol")

    if by_size:
        var small := UI.label("Más pequeño", 22, Color("#8dff8a"))
        small.size = Vector2(220, 40)
        small.position = Vector2(SLOT_X - 110, 150)
        add_child(small)
        var arrow := UI.label("v", 40, Color("#8dff8a"))
        arrow.size = Vector2(60, 50)
        arrow.position = Vector2(SLOT_X - 30, 200)
        add_child(arrow)
        var big := UI.label("Más grande", 20, Color("#ffb05c"))
        big.size = Vector2(160, 30)
        big.position = Vector2(SLOT_X - 80, SLOT_Y0 + 7 * SLOT_DY + 50)
        add_child(big)
    else:
        var sun := SunView.new()
        sun.radius = 60.0
        sun.size = Vector2(300, 300)
        sun.position = Vector2(SLOT_X, 205) - sun.size / 2.0
        add_child(sun)
        var sun_lbl := UI.label("Sol", 22, Color("#ffd27a"))
        sun_lbl.size = Vector2(70, 40)
        sun_lbl.position = Vector2(4, 120)
        add_child(sun_lbl)

    var intro := "Arrastra cada planeta: del más pequeño al más grande" if by_size else "Arrastra cada planeta a su lugar, del Sol hacia afuera"
    _msg_lbl = UI.label(intro, 20, Color(0.85, 0.88, 1.0))
    _msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _msg_lbl.size = Vector2(320, 80)
    _msg_lbl.position = Vector2(232, 120)
    add_child(_msg_lbl)
    _msg_lbl.resized.connect(func(): _msg_lbl.pivot_offset = _msg_lbl.size / 2.0)

    var hint := UI.button("Pista", Color("#c9a227"), 22, Vector2(120, 56))
    hint.position = Vector2(580, 130)
    hint.pressed.connect(_show_hint)
    add_child(hint)

    _slot_layer = Control.new()
    _slot_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _slot_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
    _slot_layer.draw.connect(_draw_slots)
    add_child(_slot_layer)

    for i in 8:
        var pos := Vector2(SLOT_X, SLOT_Y0 + i * SLOT_DY)
        var num := UI.label(str(i + 1), 26, Color(1, 1, 1, 0.45))
        num.size = Vector2(60, 40)
        num.position = pos - Vector2(30, 20)
        add_child(num)
        var name_lbl := UI.label("", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
        name_lbl.size = Vector2(200, 40)
        name_lbl.position = pos + Vector2(100, -20)
        add_child(name_lbl)
        _slots.append({"pos": pos, "filled": false, "num": num, "name": name_lbl, "hl": 0.0, "flash": 0.0})

    var order := range(8)
    order.shuffle()
    for k in 8:
        var i: int = order[k]
        var info: Dictionary = Data.planets[i]
        var pv = PlanetView.new()
        pv.setup(info, info["size"])
        var home: Vector2 = Vector2(TRAY_X + randf_range(-25.0, 25.0), SLOT_Y0 + k * SLOT_DY) - pv.size / 2.0
        pv.set_meta("index", i)
        pv.set_meta("home", home)
        pv.set_meta("placed", false)
        pv.position = home + Vector2(420, 0)
        add_child(pv)
        pv.gui_input.connect(_on_planet_input.bind(pv))
        pv.mouse_entered.connect(_on_hover.bind(pv, true))
        pv.mouse_exited.connect(_on_hover.bind(pv, false))
        _planets.append(pv)
        var tw := pv.create_tween()
        tw.tween_interval(0.08 * k)
        tw.tween_property(pv, "position", home, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

    _build_drag_label()


## Etiqueta flotante con el nombre del planeta (arriba del dedo).
func _build_drag_label() -> void:
    _drag_lbl = UI.label("", 30, Color.WHITE)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0.05, 0.05, 0.15, 0.85)
    sb.set_corner_radius_all(22)
    sb.set_border_width_all(3)
    sb.border_color = Color.WHITE
    sb.content_margin_left = 22
    sb.content_margin_right = 22
    sb.content_margin_top = 6
    sb.content_margin_bottom = 6
    _drag_lbl.add_theme_stylebox_override("normal", sb)
    _drag_lbl.z_index = 100
    _drag_lbl.visible = false
    add_child(_drag_lbl)


func _show_drag_name(pv) -> void:
    var info: Dictionary = Data.planets[pv.get_meta("index")]
    _drag_lbl.text = tr(info["name"])
    _drag_lbl.add_theme_color_override("font_color", info["atmo"])
    var sb: StyleBoxFlat = _drag_lbl.get_theme_stylebox("normal")
    sb.border_color = info["atmo"]
    _drag_lbl.size = Vector2.ZERO
    _drag_lbl.reset_size()
    _drag_lbl.pivot_offset = _drag_lbl.size / 2.0
    _drag_lbl.modulate.a = 1.0
    _drag_lbl.scale = Vector2(0.6, 0.6)
    _drag_lbl.visible = true
    move_child(_drag_lbl, -1)
    _update_drag_name(pv)
    _drag_lbl.create_tween().tween_property(_drag_lbl, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _update_drag_name(pv, at = null) -> void:
    if _drag_lbl == null or not _drag_lbl.visible:
        return
    var base: Vector2 = pv.position if at == null else at
    var top_center: Vector2 = base + Vector2(pv.size.x / 2.0, 0.0)
    var p := top_center - Vector2(_drag_lbl.size.x / 2.0, _drag_lbl.size.y + 40.0)
    p.x = clampf(p.x, 8.0, size.x - _drag_lbl.size.x - 8.0)
    p.y = maxf(p.y, 8.0)
    _drag_lbl.position = p


## Al soltar: con el dedo siempre se quita el nombre. Con el mouse se queda
## si el cursor sigue encima del planeta (por ejemplo, un clic sin arrastrar).
func _after_release(pv, from_touch: bool) -> void:
    if from_touch or pv.get_meta("placed"):
        _hide_drag_name()
        return
    var home_rect := Rect2(pv.get_meta("home"), pv.size)
    if home_rect.has_point(get_local_mouse_position()):
        pv.glow = 0.6
        _update_drag_name(pv, pv.get_meta("home"))
    else:
        _hide_drag_name()


func _hide_drag_name() -> void:
    _drag_lbl.visible = false


func _build_targets() -> void:
    var idxs := range(Data.planets.size())
    if mode == "size":
        idxs.sort_custom(func(a, b): return int(Data.planets[a]["radius_km"]) < int(Data.planets[b]["radius_km"]))
    for slot in idxs.size():
        _target[idxs[slot]] = slot


func _process(delta: float) -> void:
    _t += delta
    if _running:
        _time += delta
        _bar["time"].text = UI.fmt_time(_time)
    var hl_i := -1
    if _dragging != null:
        var c: Vector2 = _dragging.position + _dragging.size / 2.0
        var best := SNAP_DIST
        for i in _slots.size():
            var d := c.distance_to(_slots[i]["pos"])
            if d < best:
                best = d
                hl_i = i
    for i in _slots.size():
        var s: Dictionary = _slots[i]
        var target := 1.0 if i == hl_i else 0.0
        s["hl"] = lerpf(s["hl"], target, minf(1.0, delta * 12.0))
        s["flash"] = maxf(0.0, s["flash"] - delta * 2.0)
    _slot_layer.queue_redraw()


func _draw_slots() -> void:
    _slot_layer.draw_line(Vector2(SLOT_X, 270.0 if mode == "distance" else SLOT_Y0), Vector2(SLOT_X, SLOT_Y0 + 7 * SLOT_DY), Color(1, 1, 1, 0.07), 2.0)
    for s in _slots:
        var pos: Vector2 = s["pos"]
        var hl: float = s["hl"]
        var flash: float = s["flash"]
        if s["filled"]:
            _slot_layer.draw_circle(pos, 52.0, Color(1, 1, 1, 0.05))
            continue
        var r := 44.0 + hl * 8.0
        var col := Color(1, 1, 1, 0.28 + hl * 0.5)
        if flash > 0.0:
            col = col.lerp(Color(1, 0.3, 0.3, 1), flash)
        var segs := 20
        for k in segs:
            var a0 := TAU * k / segs + _t * 0.3
            _slot_layer.draw_arc(pos, r, a0, a0 + TAU / segs * 0.55, 6, col, 3.0, true)
        if hl > 0.05:
            _slot_layer.draw_circle(pos, r, Color(1, 1, 1, 0.07 * hl))


func _on_hover(pv, inside: bool) -> void:
    if pv.get_meta("placed") or _dragging != null:
        return
    pv.glow = 0.6 if inside else 0.0
    # Con el mouse: mostrar el nombre solo con apuntar al planeta.
    if inside:
        _show_drag_name(pv)
    else:
        _hide_drag_name()


func _on_planet_input(event: InputEvent, pv) -> void:
    if not _running or pv.get_meta("placed"):
        return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            _dragging = pv
            _drag_offset = get_global_mouse_position() - pv.global_position
            move_child(pv, -1)
            pv.float_enabled = false
            pv.glow = 1.0
            _tween_scale(pv, 1.15)
            _show_drag_name(pv)
            Sound.play("pick")
        elif _dragging == pv:
            _dragging = null
            _drop(pv)
            _after_release(pv, event.device == InputEvent.DEVICE_ID_EMULATION)
    elif event is InputEventMouseMotion and _dragging == pv:
        pv.global_position = get_global_mouse_position() - _drag_offset
        _update_drag_name(pv)


func _tween_scale(n: Control, s: float) -> void:
    var tw := n.create_tween()
    tw.tween_property(n, "scale", Vector2(s, s), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _drop(pv) -> void:
    _tween_scale(pv, 1.0)
    pv.glow = 0.0
    var center: Vector2 = pv.position + pv.size / 2.0
    var best := -1
    var best_d := SNAP_DIST
    for i in _slots.size():
        var d := center.distance_to(_slots[i]["pos"])
        if d < best_d:
            best_d = d
            best = i
    if best == -1:
        _go_home(pv)
        return
    _moves += 1
    _bar["moves"].text = tr("Mov: %d") % _moves
    var idx: int = pv.get_meta("index")
    if best == int(_target[idx]) and not _slots[best]["filled"]:
        _place(pv, best)
    else:
        _wrong(pv, best)


func _go_home(pv) -> void:
    Sound.play("drop")
    var home: Vector2 = pv.get_meta("home")
    var tw: Tween = pv.create_tween()
    tw.tween_property(pv, "position", home, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tw.tween_callback(func(): pv.float_enabled = true)


func _place(pv, i: int) -> void:
    var s: Dictionary = _slots[i]
    s["filled"] = true
    pv.set_meta("placed", true)
    var info: Dictionary = Data.planets[pv.get_meta("index")]
    var slot_pos: Vector2 = s["pos"]
    var target: Vector2 = slot_pos - pv.size / 2.0
    var tw: Tween = pv.create_tween()
    tw.tween_property(pv, "position", target, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_property(pv, "scale", Vector2(1.25, 1.25), 0.12)
    tw.tween_property(pv, "scale", Vector2.ONE, 0.2)
    s["num"].visible = false
    var nl: Label = s["name"]
    nl.text = info["name"]
    nl.add_theme_color_override("font_color", info["atmo"])
    nl.modulate.a = 0.0
    nl.create_tween().tween_property(nl, "modulate:a", 1.0, 0.4)
    UI.burst(self, slot_pos, info["atmo"])
    Sound.play("correct", 1.0 + _placed * 0.04)
    if mode == "size":
        var km: int = info["radius_km"]
        var ratio := km / 6371.0
        var cmp := tr("igual que la Tierra") if absf(ratio - 1.0) < 0.01 else (tr("%.1f veces la Tierra") % ratio if ratio > 1.0 else tr("%d%% del tamaño de la Tierra") % roundi(ratio * 100.0))
        UI.toast(self, "%d. %s" % [i + 1, tr(info["name"])], tr("Radio: %s km (%s).") % [Data.fmt_int(km), cmp] + "\n" + tr(info["fact"]), info["atmo"], true)
    else:
        UI.toast(self, "%d. %s  (%s)" % [i + 1, tr(info["name"]), tr(info["type"])], tr(info["comp"]) + "\n" + tr(info["fact"]), info["atmo"], true)
    _msg("¡Correcto!", Color("#8dff8a"))
    _placed += 1
    if _placed == 8:
        _finish()


func _wrong(pv, slot_i: int) -> void:
    _errors += 1
    Sound.play("wrong")
    _slots[slot_i]["flash"] = 1.0
    var home: Vector2 = pv.get_meta("home")
    var p: Vector2 = pv.position
    var tw: Tween = pv.create_tween()
    for k in 3:
        tw.tween_property(pv, "position:x", p.x - 14.0, 0.05)
        tw.tween_property(pv, "position:x", p.x + 14.0, 0.05)
    tw.tween_property(pv, "position", home, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tw.tween_callback(func(): pv.float_enabled = true)
    var info: Dictionary = Data.planets[pv.get_meta("index")]
    if _slots[slot_i]["filled"]:
        _msg("Ese lugar ya está ocupado", Color("#ff7a7a"))
    else:
        _msg(tr("%s no va en el lugar %d") % [tr(info["name"]), slot_i + 1], Color("#ff7a7a"))
    if _errors >= 3 and not _hint_shown:
        _show_hint()


func _show_hint() -> void:
    _hint_shown = true
    if mode == "size":
        UI.toast(self, "Pista", "Primero los rocosos (Mercurio es el más pequeño, la Tierra el más grande de ellos). Después los gigantes: los helados son más pequeños que los gaseosos.", Color("#ffd84a"), true)
    else:
        UI.toast(self, "Pista", "\"" + tr(Data.MNEMONIC) + "\"\n" + tr("Mercurio, Venus, Tierra, Marte, Júpiter, Saturno, Urano, Neptuno"), Color("#ffd84a"), true)


func _msg(text: String, color: Color) -> void:
    _msg_lbl.text = text
    _msg_lbl.add_theme_color_override("font_color", color)
    _msg_lbl.scale = Vector2(1.2, 1.2)
    _msg_lbl.create_tween().tween_property(_msg_lbl, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func _finish() -> void:
    _running = false
    await get_tree().create_timer(0.7).timeout
    for pv in _planets:
        var idx: int = pv.get_meta("index")
        var tw: Tween = pv.create_tween()
        tw.tween_interval(idx * 0.1)
        tw.tween_property(pv, "scale", Vector2(1.3, 1.3), 0.15)
        tw.tween_property(pv, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
    Sound.play("win")
    await get_tree().create_timer(1.2).timeout
    var stars := 3 if _errors == 0 else (2 if _errors <= 3 else 1)
    var by_size := mode == "size"
    UI.show_result(self, "¡Ordenados por tamaño!" if by_size else "¡Sistema Solar completo!", tr("Tiempo: %s   Errores: %d") % [UI.fmt_time(_time), _errors], stars, _time, scene_file_path)
