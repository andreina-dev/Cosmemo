extends Control
## Juego 2: memoria. Unir cada planeta con la carta de lo que lo forma.

const Starfield := preload("res://scripts/starfield.gd")
const Card := preload("res://scripts/card.gd")

const COLS := 4
const CARD_SIZE := Vector2(156, 196)
const GAP := 16.0
const GRID_Y := 240.0
const PREVIEW_SECONDS := 5

var _cards: Array = []
var _first = null
var _second = null
var _busy := true
var _pairs := 0
var _moves := 0
var _time := 0.0
var _running := false
var _bar: Dictionary
var _msg_lbl: Label


func _ready() -> void:
    UI.center_scene(self)
    add_child(Starfield.new())
    _bar = UI.top_bar(self, "Memoria de elementos")
    _msg_lbl = UI.label("Prepárate...", 24, Color("#ffd84a"))
    _msg_lbl.size = Vector2(680, 60)
    _msg_lbl.position = Vector2(20, 140)
    add_child(_msg_lbl)
    _msg_lbl.resized.connect(func(): _msg_lbl.pivot_offset = _msg_lbl.size / 2.0)

    var deck: Array = []
    for i in Data.planets.size():
        deck.append([i, true])
        deck.append([i, false])
    deck.shuffle()

    var grid_w := COLS * CARD_SIZE.x + (COLS - 1) * GAP
    var x0 := (720.0 - grid_w) / 2.0
    for k in deck.size():
        var card = Card.new()
        card.setup(deck[k][0], deck[k][1], CARD_SIZE)
        var col := k % COLS
        var row := floori(k / float(COLS))
        var target := Vector2(x0 + col * (CARD_SIZE.x + GAP), GRID_Y + row * (CARD_SIZE.y + GAP))
        card.position = Vector2(360, 1450) - CARD_SIZE / 2.0
        card.rotation = randf_range(-0.6, 0.6)
        add_child(card)
        card.tapped.connect(_on_card_tapped)
        _cards.append(card)
        var tw: Tween = card.create_tween().set_parallel(true)
        tw.tween_property(card, "position", target, 0.5).set_delay(k * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        tw.tween_property(card, "rotation", 0.0, 0.5).set_delay(k * 0.05)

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
    _msg("Une cada planeta con lo que lo forma", Color(0.85, 0.88, 1.0))
    _busy = false
    _running = true


func _process(delta: float) -> void:
    if _running:
        _time += delta
        _bar["time"].text = UI.fmt_time(_time)


func _on_card_tapped(card) -> void:
    if _busy or card.face_up or card.matched:
        return
    card.flip(true)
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
        var info: Dictionary = Data.planets[_first.planet_index]
        UI.burst(self, _first.position + CARD_SIZE / 2.0, info["atmo"])
        UI.burst(self, _second.position + CARD_SIZE / 2.0, info["atmo"])
        UI.toast(self, "%s  (%s)" % [tr(info["name"]), tr(info["type"])], tr(info["comp"]), info["atmo"])
        _msg(tr("¡Pareja encontrada! %d/8") % _pairs, Color("#8dff8a"))
    else:
        Sound.play("wrong")
        _first.shake()
        _second.shake()
        _msg("Inténtalo otra vez", Color("#ff7a7a"))
        await get_tree().create_timer(0.45).timeout
        _first.flip(false)
        _second.flip(false)
        await get_tree().create_timer(0.25).timeout
    _first = null
    _second = null
    _busy = false
    if _pairs == Data.planets.size():
        _finish()


func _msg(text: String, color: Color) -> void:
    _msg_lbl.text = text
    _msg_lbl.add_theme_color_override("font_color", color)
    _msg_lbl.scale = Vector2(1.15, 1.15)
    _msg_lbl.create_tween().tween_property(_msg_lbl, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func _finish() -> void:
    _running = false
    _busy = true
    Sound.play("win")
    await get_tree().create_timer(1.0).timeout
    var stars := 3 if _moves <= 12 else (2 if _moves <= 18 else 1)
    UI.show_result(self, "¡Memoria de astronauta!", tr("Movimientos: %d   Tiempo: %s") % [_moves, UI.fmt_time(_time)], stars, scene_file_path)
