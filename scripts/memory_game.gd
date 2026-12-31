extends Control
## Juego 2: memoria clásica. Encontrar las parejas de planetas iguales.
## Al hacer pareja se muestra una breve descripción del planeta (Data.TRAITS, una al azar).
## Ayudas: botón de Pista y repaso tras 3 errores seguidos.

const Starfield := preload("res://scripts/starfield.gd")
const Card := preload("res://scripts/card.gd")

const COLS := 4
const CARD_SIZE := Vector2(156, 196)
const GAP := 16.0
const GRID_Y := 240.0
const PREVIEW_SECONDS := 10
const REVIEW_SECONDS := 3
const ERRORS_FOR_REVIEW := 3
const HINT_SECONDS := 1.5

var _planet_ids: Array = []
var _traits: Dictionary = {}  # índice del planeta -> número de la descripción elegida para esta partida
var _cards: Array = []
var _first = null
var _second = null
var _busy := true
var _pairs := 0
var _moves := 0
var _hints := 0
var _streak := 0              # errores seguidos
var _time := 0.0
var _running := false
var _bar: Dictionary
var _msg_lbl: Label
var _hint_btn: Button


func _ready() -> void:
    UI.center_scene(self)
    add_child(Starfield.new())
    _bar = UI.top_bar(self, "Memoria de planetas")
    _msg_lbl = UI.label("Prepárate...", 24, Color("#ffd84a"))
    _msg_lbl.size = Vector2(680, 60)
    _msg_lbl.position = Vector2(20, 140)
    add_child(_msg_lbl)
    _msg_lbl.resized.connect(func(): _msg_lbl.pivot_offset = _msg_lbl.size / 2.0)
    _deal()


# ---------------------------------------------------------------- Reparto

func _deal() -> void:
    _planet_ids = range(Data.planets.size())
    for i in _planet_ids:
        # Primero las que faltan en la biblioteca; si ya están todas, cualquiera
        var planet: String = Data.planets[i]["name"]
        var pending := range(Data.TRAITS[planet].size()).filter(func(t): return not Library.has_trait(planet, t))
        _traits[i] = pending.pick_random() if not pending.is_empty() else randi() % Data.TRAITS[planet].size()

    var deck: Array = []
    for i in _planet_ids:
        deck.append(i)
        deck.append(i)
    deck.shuffle()

    var rows := ceili(deck.size() / float(COLS))
    var grid_w := COLS * CARD_SIZE.x + (COLS - 1) * GAP
    var grid_h := rows * CARD_SIZE.y + (rows - 1) * GAP
    var x0 := (720.0 - grid_w) / 2.0
    var y0 := GRID_Y
    for k in deck.size():
        var card = Card.new()
        card.setup(deck[k], true, CARD_SIZE)
        var col := k % COLS
        var row := floori(k / float(COLS))
        var target := Vector2(x0 + col * (CARD_SIZE.x + GAP), y0 + row * (CARD_SIZE.y + GAP))
        card.position = Vector2(360, 1450) - CARD_SIZE / 2.0
        card.rotation = randf_range(-0.6, 0.6)
        add_child(card)
        card.tapped.connect(_on_card_tapped)
        _cards.append(card)
        var tw: Tween = card.create_tween().set_parallel(true)
        tw.tween_property(card, "position", target, 0.5).set_delay(k * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        tw.tween_property(card, "rotation", 0.0, 0.5).set_delay(k * 0.05)

    _hint_btn = UI.button("Pista", Color("#c9a227"), 26, Vector2(200, 70))
    _hint_btn.position = Vector2((720.0 - 200.0) / 2.0, y0 + grid_h + 28.0)
    _hint_btn.pressed.connect(_on_hint)
    _hint_btn.disabled = true
    add_child(_hint_btn)

    await get_tree().create_timer(deck.size() * 0.05 + 0.7).timeout
    Sound.play("flip")
    for c in _cards:
        c.flip(true, false)
    for n in range(PREVIEW_SECONDS, 0, -1):
        _msg(tr("¡Memoriza las cartas! %d") % n, Color("#ffd84a"))
        Sound.play("tick")
        await get_tree().create_timer(1.0).timeout
    Sound.play("flip", 0.8)
    for c in _cards:
        c.flip(false, false)
    _msg("Encuentra los planetas iguales", Color(0.85, 0.88, 1.0))
    _busy = false
    _running = true
    _hint_btn.disabled = false


func _process(delta: float) -> void:
    if _running:
        _time += delta
        _bar["time"].text = UI.fmt_time(_time)


# ---------------------------------------------------------------- Jugar

func _on_card_tapped(card) -> void:
    if _busy or card.face_up or card.matched:
        return
    card.flip(true, true, true)
    if _first == null:
        _first = card
        return
    _second = card
    _busy = true
    _moves += 1
    _bar["moves"].text = tr("Mov: %d") % _moves
    await get_tree().create_timer(0.55).timeout
    if _first.planet_index == _second.planet_index:
        _first.set_matched()
        _second.set_matched()
        Sound.play("match")
        _pairs += 1
        _streak = 0
        var info: Dictionary = Data.planets[_first.planet_index]
        UI.burst(self, _first.position + CARD_SIZE / 2.0, info["atmo"])
        UI.burst(self, _second.position + CARD_SIZE / 2.0, info["atmo"])
        var t: Dictionary = Data.TRAITS[info["name"]][_traits[_first.planet_index]]
        Library.unlock(["%s:t%d" % [info["name"], _traits[_first.planet_index]]])
        UI.toast(self, "%s  (%s)" % [tr(info["name"]), tr(info["type"])], "%s. %s" % [tr(t["title"]), tr(t["detail"])], info["atmo"])
        _msg(tr("¡Pareja encontrada! %d/%d") % [_pairs, _planet_ids.size()], Color("#8dff8a"))
    else:
        Sound.play("wrong")
        _first.shake()
        _second.shake()
        _msg("Inténtalo otra vez", Color("#ff7a7a"))
        _streak += 1
        await get_tree().create_timer(1.2).timeout
        _first.flip(false)
        _second.flip(false)
        await get_tree().create_timer(0.3).timeout
    _first = null
    _second = null
    if _pairs == _planet_ids.size():
        _finish()
        return
    if _streak >= ERRORS_FOR_REVIEW:
        _streak = 0
        await _review()
    _busy = false


## Tras varios errores seguidos: mostrar otra vez las cartas que faltan.
func _review() -> void:
    var pending: Array = _cards.filter(func(c): return not c.matched)
    Sound.play("flip")
    for c in pending:
        c.flip(true, false)
    for n in range(REVIEW_SECONDS, 0, -1):
        _msg(tr("¡Repaso! Mira las cartas otra vez %d") % n, Color("#ffd84a"))
        Sound.play("tick")
        await get_tree().create_timer(1.0).timeout
    Sound.play("flip", 0.8)
    for c in pending:
        c.flip(false, false)
    _msg("Encuentra los planetas iguales", Color(0.85, 0.88, 1.0))


## Pista: muestra un momento dónde está una pareja.
## Si ya hay una carta volteada, muestra su pareja.
func _on_hint() -> void:
    if _busy or not _running:
        return
    var to_show: Array = []
    if _first != null:
        for c in _cards:
            if c != _first and c.planet_index == _first.planet_index:
                to_show.append(c)
        _msg("Mira dónde está la pareja", Color("#ffd84a"))
    else:
        var left: Array = _cards.filter(func(c): return not c.matched)
        if left.is_empty():
            return
        var idx: int = left.pick_random().planet_index
        to_show = left.filter(func(c): return c.planet_index == idx)
        _msg("¡Esta es una pareja!", Color("#ffd84a"))
    _busy = true
    _hints += 1
    Sound.play("flip")
    for c in to_show:
        c.flip(true, false)
        UI.burst(self, c.position + CARD_SIZE / 2.0, Color("#ffd84a"))
    await get_tree().create_timer(HINT_SECONDS).timeout
    for c in to_show:
        c.flip(false, false)
    await get_tree().create_timer(0.3).timeout
    _msg("Encuentra los planetas iguales", Color(0.85, 0.88, 1.0))
    _busy = false


func _msg(text: String, color: Color) -> void:
    _msg_lbl.text = text
    _msg_lbl.add_theme_color_override("font_color", color)
    _msg_lbl.scale = Vector2(1.15, 1.15)
    _msg_lbl.create_tween().tween_property(_msg_lbl, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func _finish() -> void:
    _running = false
    _busy = true
    _hint_btn.disabled = true
    Sound.play("win")
    await get_tree().create_timer(2.2).timeout
    # Cada pista cuenta como un movimiento extra.
    var score := _moves + _hints
    var n := _planet_ids.size()
    var stars := 3 if score <= int(n * 1.5) else (2 if score <= int(n * 2.25) else 1)
    UI.show_result(self, "¡Memoria de astronauta!", tr("Movimientos: %d   Tiempo: %s") % [_moves, UI.fmt_time(_time)], stars, _time, scene_file_path)
