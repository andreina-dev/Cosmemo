extends Node
## Biblioteca: recuerda qué datos de planetas y lunas ha descubierto el jugador.
## Cada dato tiene un nombre corto: "Marte:comp", "Marte:size", "Marte:fact",
## "Marte:t0" (características de la memoria) o "luna:Titán".

const PATH := "user://biblioteca.cfg"
const PLANET_KEYS := ["comp", "size", "fact", "t0", "t1", "t2"]

var _found: Dictionary = {}


func _ready() -> void:
    load_library()


func load_library() -> void:
    _found.clear()
    var cfg := ConfigFile.new()
    if cfg.load(PATH) == OK:
        for id in cfg.get_value("biblioteca", "datos", []):
            _add(id)


func unlock(ids: Array) -> void:
    var before := _found.size()
    for id in ids:
        _add(id)
    if _found.size() > before:
        var cfg := ConfigFile.new()
        cfg.set_value("biblioteca", "datos", _found.keys())
        cfg.save(PATH)


func has(id: String) -> bool:
    return _found.has(id)


func has_trait(planet: String, i: int) -> bool:
    return has("%s:t%d" % [planet, i])


## Cuántos datos de este planeta se han descubierto (de 6).
func planet_count(planet: String) -> int:
    return PLANET_KEYS.filter(func(k): return has("%s:%s" % [planet, k])).size()


func found_count() -> int:
    return _found.size()


func total() -> int:
    return Data.planets.size() * PLANET_KEYS.size() + Data.moons.size()


## Para la copia de la Liga espacial.
func to_data() -> Array:
    return _found.keys()


## Solo acepta datos que existen, por si el archivo o la copia vienen dañados.
func _add(id) -> void:
    if not id is String:
        return
    var parts: PackedStringArray = id.split(":")
    if parts.size() != 2:
        return
    var ok := false
    if parts[0] == "luna":
        ok = Data.moons.any(func(m): return m["name"] == parts[1])
    elif parts[1] in PLANET_KEYS:
        ok = Data.planets.any(func(p): return p["name"] == parts[0])
    if ok:
        _found[id] = true
