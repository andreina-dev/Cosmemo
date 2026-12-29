extends Node
## Llama de días seguidos: sube al terminar al menos un juego cada día.
## Se guarda solo en el teléfono. Si se pasa un día sin jugar, vuelve a empezar.

const PATH := "user://racha.cfg"

var best := 0
var _count := 0
var _last_day := -1   # último día jugado (días desde 1970, en hora local)


func _ready() -> void:
    load_streak()


func load_streak() -> void:
    _count = 0
    _last_day = -1
    best = 0
    var cfg := ConfigFile.new()
    if cfg.load(PATH) != OK:
        return
    _count = maxi(0, int(cfg.get_value("racha", "dias", 0)))
    _last_day = int(cfg.get_value("racha", "ultimo_dia", -1))
    best = maxi(_count, int(cfg.get_value("racha", "mejor", 0)))


## Se llama al terminar un juego. Devuelve true si hoy subió la llama.
func mark_played(day: int = today()) -> bool:
    # Un día de diferencia hacia atrás es normal al viajar a otra zona horaria.
    if _last_day == day or _last_day == day + 1:
        return false
    _count = _count + 1 if _last_day == day - 1 else 1
    _last_day = day
    best = maxi(best, _count)
    _save()
    return true


func _save() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("racha", "dias", _count)
    cfg.set_value("racha", "ultimo_dia", _last_day)
    cfg.set_value("racha", "mejor", best)
    cfg.save(PATH)


## Para la copia de la Liga espacial.
func to_data() -> Dictionary:
    return {"days": _count, "last_day": maxi(0, _last_day), "best": best}


## Junta con lo que hay en el teléfono: se queda la racha más reciente o más larga.
func merge(data: Dictionary) -> void:
    var days := int(data.get("days", 0))
    var last := int(data.get("last_day", 0))
    if days <= 0:
        return
    if _count > 0 and last == _last_day - 1:
        _count = maxi(_count, days + 1)   # ya jugó hoy en el teléfono nuevo: la racha continúa
    elif last > _last_day or (last == _last_day and days > _count):
        _count = days
        _last_day = last
    best = maxi(maxi(best, _count), int(data.get("best", 0)))
    _save()


## Días seguidos. Sigue viva todo el día siguiente, hasta la medianoche.
func current(day: int = today()) -> int:
    return _count if _last_day >= day - 1 else 0


## true si ya se jugó hoy (llama encendida).
func lit(day: int = today()) -> bool:
    return _count > 0 and _last_day >= day


func today() -> int:
    var bias: int = Time.get_time_zone_from_system()["bias"]
    return floori((Time.get_unix_time_from_system() + bias * 60.0) / 86400.0)
