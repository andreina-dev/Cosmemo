extends Control
## Confeti de celebración.

var _parts: Array = []
var _t := 0.0


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_preset(Control.PRESET_FULL_RECT)
    var cols := [Color("#ffd84a"), Color("#ff6fa8"), Color("#6fe3ff"), Color("#8dff8a"), Color("#b18cff")]
    var w := get_viewport_rect().size.x
    for i in 120:
        _parts.append({
            "p": Vector2(randf() * w, -randf() * 600.0 - 20.0),
            "v": Vector2(randf_range(-60.0, 60.0), randf_range(250.0, 520.0)),
            "r": randf() * TAU,
            "rs": randf_range(-6.0, 6.0),
            "c": cols[randi() % cols.size()],
            "s": randf_range(8.0, 16.0),
        })


func _process(delta: float) -> void:
    _t += delta
    for p in _parts:
        var r: float = p["r"]
        p["p"] += p["v"] * delta + Vector2(sin(_t * 3.0 + r) * 40.0 * delta, 0)
        p["r"] = r + float(p["rs"]) * delta
    queue_redraw()
    if _t > 6.0:
        queue_free()


func _draw() -> void:
    for p in _parts:
        var s: float = p["s"]
        draw_set_transform(p["p"], p["r"], Vector2.ONE)
        draw_rect(Rect2(-s / 2.0, -s / 4.0, s, s / 2.0), p["c"])
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
