extends Node
## Récords: guarda en el teléfono el mejor resultado de cada juego.
## Gana el que tenga más estrellas; con las mismas estrellas, el más rápido.

const PATH := "user://records.cfg"

var _best: Dictionary = {}   # nombre del juego -> {"stars": int, "time": float}


func _ready() -> void:
    load_records()


func load_records() -> void:
    _best.clear()
    var cfg := ConfigFile.new()
    if cfg.load(PATH) != OK:
        return
    for id in cfg.get_sections():
        _best[id] = {
            "stars": clampi(int(cfg.get_value(id, "estrellas", 0)), 0, 3),
            "time": maxf(0.0, float(cfg.get_value(id, "tiempo", 0.0))),
        }


## Apunta un resultado. Devuelve true si es un récord nuevo.
func submit(scene: String, stars: int, time: float) -> bool:
    var id := _id(scene)
    if _best.has(id):
        var old: Dictionary = _best[id]
        if stars < old["stars"] or (stars == old["stars"] and time >= old["time"]):
            return false
    _best[id] = {"stars": stars, "time": time}
    _save()
    return true


func has_record(scene: String) -> bool:
    return _best.has(_id(scene))


func best_stars(scene: String) -> int:
    return _best[_id(scene)]["stars"] if has_record(scene) else 0


func best_time(scene: String) -> float:
    return _best[_id(scene)]["time"] if has_record(scene) else 0.0


## Para la copia de la Liga espacial.
func to_data() -> Dictionary:
    return _best.duplicate(true)


## Junta con lo que hay en el teléfono: se queda el mejor de cada juego.
func merge(data: Dictionary) -> void:
    for id in data:
        var r = data[id]
        if r is Dictionary and int(r.get("stars", 0)) > 0:
            submit(str(id), int(r["stars"]), float(r.get("time", 0.0)))


## "res://scenes/order_game.tscn" -> "order_game"
func _id(scene: String) -> String:
    return scene.get_file().get_basename()


func _save() -> void:
    var cfg := ConfigFile.new()
    for id in _best:
        cfg.set_value(id, "estrellas", _best[id]["stars"])
        cfg.set_value(id, "tiempo", _best[id]["time"])
    cfg.save(PATH)
