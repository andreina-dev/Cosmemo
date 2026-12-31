extends Node
## Liga espacial: habla con el servidor para el registro con apodo y los puntos.
## Solo cuentan las partidas con internet. El servidor da un "boleto" al empezar
## cada partida y mide el tiempo él mismo, para que sea difícil hacer trampa.

const URL := "https://touching-goldenrod-quetzal-88.hostingersite.com/"
const PATH := "user://liga.cfg"
const TIMEOUT := 8.0

signal ticket_ready

var nick := ""
var code := ""   # código para recuperar la cuenta en otro teléfono
var _token := ""
var _age_from := 0   # año desde el que puede entrar (0 = no se ha preguntado, 1 = ya puede)
var _ticket := ""
var _asking := false
var _play := 0   # número de partida, para ignorar respuestas viejas


func _ready() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(PATH) == OK:
        nick = str(cfg.get_value("liga", "apodo", ""))
        code = str(cfg.get_value("liga", "codigo", ""))
        _token = str(cfg.get_value("liga", "llave", ""))
        _age_from = int(cfg.get_value("liga", "edad", 0))


## Edad: la Liga guarda datos en el servidor, así que es para mayores de 13.
## La respuesta se queda en el teléfono y nunca se envía.
func age_asked() -> bool:
    return _age_from > 0


func age_ok() -> bool:
    return _age_from > 0 and _this_year() >= _age_from


## Recibe el año de nacimiento. Devuelve "" si es un año posible.
func set_birth_year(text: String) -> String:
    var year := int(text)
    if text.length() != 4 or not text.is_valid_int() or year > _this_year() or year < _this_year() - 110:
        return "bad_year"
    # Solo con el año no se sabe si ya cumplió: se espera al año en que cumple 14.
    # A quien ya puede entrar no le guardamos el año.
    _age_from = year + 14 if year + 14 > _this_year() else 1
    _save()
    return ""


func _this_year() -> int:
    return int(Time.get_date_dict_from_system()["year"])


func joined() -> bool:
    return _token != ""


## Crea la cuenta. Devuelve "" si salió bien, o el código de error.
func register(new_nick: String) -> String:
    var r := await _send({"action": "register", "nick": new_nick})
    if not r["ok"]:
        return r["error"]
    nick = str(r["nick"])
    _token = str(r["token"])
    code = str(r["code"])
    _save()
    backup()
    return ""


## Recupera la cuenta con el código. Devuelve "" si salió bien, o el código de error.
func recover(text: String) -> String:
    var r := await _send({"action": "recover", "code": text})
    if not r["ok"]:
        return r["error"]
    nick = str(r["nick"])
    _token = str(r["token"])
    var plain := text.to_upper().replace("-", "").replace(" ", "")
    code = "%s-%s-%s" % [plain.substr(0, 4), plain.substr(4, 4), plain.substr(8, 4)]
    _save()
    var data = r.get("progress")
    if data is Dictionary:
        if data.get("records") is Dictionary:
            Records.merge(data["records"])
        if data.get("streak") is Dictionary:
            Streak.merge(data["streak"])
        if data.get("library") is Array:
            Library.unlock(data["library"])
    backup()
    return ""


## Pide un código si la cuenta todavía no tiene.
func ensure_code() -> bool:
    if code == "":
        var r := await _send({"action": "code", "token": _token})
        if r["ok"]:
            code = str(r["code"])
            _save()
    return code != ""


## Guarda en el servidor una copia de los récords y la llama.
func backup() -> void:
    if joined():
        await _send({"action": "save", "token": _token, "progress": {"records": Records.to_data(), "streak": Streak.to_data(), "library": Library.to_data()}})


func ranking() -> Dictionary:
    var r := await _send({"action": "ranking", "token": _token})
    if not r["ok"] and r["error"] == "auth":
        _forget()   # la cuenta ya no existe en el servidor
    return r


func delete_account() -> bool:
    var r := await _send({"action": "delete", "token": _token})
    if r["ok"] or r["error"] == "auth":
        _forget()
        return true
    return false


## Al abrir un juego: pide el boleto sin hacer esperar al jugador.
func begin(scene: String) -> void:
    _ticket = ""
    _play += 1
    if not joined():
        return
    var this_play := _play
    _asking = true
    var r := await _send({"action": "start", "token": _token, "game": scene.get_file().get_basename()})
    if this_play != _play:
        return
    _asking = false
    if r["ok"]:
        _ticket = str(r["ticket"])
    ticket_ready.emit()


## Al terminar: devuelve los puntos ganados, o un código de error.
func finish(stars: int) -> Dictionary:
    backup()
    if _asking:
        await ticket_ready
    if _ticket == "":
        return {"ok": false, "error": "offline"}
    var data := {"action": "finish", "token": _token, "ticket": _ticket, "stars": stars, "streak": Streak.current()}
    _ticket = ""
    var r := await _send(data)
    if not r["ok"] and r["error"] == "offline":
        r = await _send(data)   # un segundo intento; el servidor no suma dos veces
    return r


func _send(data: Dictionary) -> Dictionary:
    var http := HTTPRequest.new()
    http.timeout = TIMEOUT
    add_child(http)
    var url := URL
    if OS.is_debug_build() and OS.has_environment("COSMEMO_API"):
        url = OS.get_environment("COSMEMO_API")   # servidor de pruebas
    var result := {"ok": false, "error": "offline"}
    if http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(data)) == OK:
        var res: Array = await http.request_completed
        if res[0] == HTTPRequest.RESULT_SUCCESS:
            var parsed = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
            if parsed is Dictionary and parsed.has("ok"):
                result = parsed
                if not result["ok"] and not result.has("error"):
                    result["error"] = "server"
    http.queue_free()
    return result


func _forget() -> void:
    nick = ""
    code = ""
    _token = ""
    _ticket = ""
    _save()


func _save() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("liga", "apodo", nick)
    cfg.set_value("liga", "codigo", code)
    cfg.set_value("liga", "llave", _token)
    cfg.set_value("liga", "edad", _age_from)
    cfg.save(PATH)
