extends Node
## Sonido del juego: efectos y música ambiental creados con código (sin archivos de audio).
## Uso: Sound.play("correct")

const RATE := 22050
const SETTINGS_PATH := "user://ajustes.cfg"
const MUSIC_DB := -13.0
const SFX_DB := -4.0

var music_on := true
var sfx_on := true

var _sfx: Dictionary = {}
var _players: Array = []
var _next := 0
var _music_player: AudioStreamPlayer
var _thread: Thread


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _load_settings()
    for i in 8:
        var p := AudioStreamPlayer.new()
        p.volume_db = SFX_DB
        add_child(p)
        _players.append(p)
    _music_player = AudioStreamPlayer.new()
    _music_player.volume_db = -60.0
    add_child(_music_player)
    # La música no usa "loop" del archivo: cuando termina, la volvemos a empezar.
    _music_player.finished.connect(_on_music_finished)
    _build_sfx()
    # La música se crea en otro hilo para no congelar el menú.
    _thread = Thread.new()
    _thread.start(_build_music)


func play(sfx_name: String, pitch: float = 1.0) -> void:
    if not sfx_on or not _sfx.has(sfx_name):
        return
    var p: AudioStreamPlayer = _players[_next]
    _next = (_next + 1) % _players.size()
    p.stream = _sfx[sfx_name]
    p.pitch_scale = pitch * randf_range(0.97, 1.03)
    p.play()


func set_music(on: bool) -> void:
    music_on = on
    _save_settings()
    _apply_music()


func set_sfx(on: bool) -> void:
    sfx_on = on
    _save_settings()


## true si la música o los efectos están encendidos.
func any_on() -> bool:
    return music_on or sfx_on


## Enciende o apaga todo a la vez (botón de la barra de cada juego).
func set_all(on: bool) -> void:
    music_on = on
    sfx_on = on
    _save_settings()
    _apply_music()
    if on:
        play("click")


func _apply_music() -> void:
    if _music_player.stream == null:
        return
    var tw := create_tween()
    if music_on:
        if not _music_player.playing:
            _music_player.volume_db = -60.0
            _music_player.play()
        tw.tween_property(_music_player, "volume_db", MUSIC_DB, 2.0)
    else:
        tw.tween_property(_music_player, "volume_db", -60.0, 0.6)
        tw.tween_callback(_music_player.stop)


func _load_settings() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SETTINGS_PATH) == OK:
        music_on = cfg.get_value("sonido", "musica", true)
        sfx_on = cfg.get_value("sonido", "efectos", true)


func _save_settings() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("sonido", "musica", music_on)
    cfg.set_value("sonido", "efectos", sfx_on)
    cfg.save(SETTINGS_PATH)


# ---------------------------------------------------------------- Efectos

func _build_sfx() -> void:
    # Clic de botón
    _sfx["click"] = _to_stream(_note(900.0, 0.06, 0.35, "tri", 0.002, 3.0, -0.35))
    # Agarrar un planeta (sube)
    _sfx["pick"] = _to_stream(_note(480.0, 0.14, 0.4, "sine", 0.005, 1.5, 0.7))
    # Soltar / volver a su lugar (baja)
    _sfx["drop"] = _to_stream(_note(520.0, 0.16, 0.35, "sine", 0.005, 2.0, -0.45))
    # Acierto: arpegio brillante Do-Mi-Sol
    var ok := PackedFloat32Array()
    ok = _mix(ok, _note(1046.5, 0.45, 0.35, "bell"), 0.0)
    ok = _mix(ok, _note(1318.5, 0.45, 0.32, "bell"), 0.07)
    ok = _mix(ok, _note(1568.0, 0.6, 0.3, "bell"), 0.14)
    _sfx["correct"] = _to_stream(ok)
    # Error: dos notas graves
    var bad := PackedFloat32Array()
    bad = _mix(bad, _note(220.0, 0.16, 0.28, "square", 0.004, 1.2), 0.0)
    bad = _mix(bad, _note(174.6, 0.26, 0.28, "square", 0.004, 1.5), 0.15)
    _sfx["wrong"] = _to_stream(bad)
    # Voltear carta
    _sfx["flip"] = _to_stream(_noise(0.09, 0.35, 0.25))
    # Transición de pantalla
    _sfx["whoosh"] = _to_stream(_noise(0.35, 0.22, 0.08))
    # Pareja encontrada
    var m := PackedFloat32Array()
    m = _mix(m, _note(784.0, 0.4, 0.33, "bell"), 0.0)
    m = _mix(m, _note(1174.7, 0.5, 0.3, "bell"), 0.09)
    m = _mix(m, _note(2093.0, 0.35, 0.16, "bell"), 0.2)
    _sfx["match"] = _to_stream(m)
    # Cuenta regresiva
    _sfx["tick"] = _to_stream(_note(1000.0, 0.07, 0.25, "sine", 0.002, 3.0))
    # Estrella del resultado
    _sfx["star"] = _to_stream(_note(1568.0, 0.4, 0.3, "bell", 0.003, 2.0, 0.1))
    # Victoria: fanfarria
    var win := PackedFloat32Array()
    var notes := [523.3, 659.3, 784.0, 1046.5]
    for i in notes.size():
        win = _mix(win, _note(notes[i], 0.3, 0.3, "bell"), i * 0.11)
    win = _mix(win, _note(523.3, 1.2, 0.18, "tri", 0.02, 1.5), 0.44)
    win = _mix(win, _note(659.3, 1.2, 0.16, "tri", 0.02, 1.5), 0.44)
    win = _mix(win, _note(784.0, 1.2, 0.16, "tri", 0.02, 1.5), 0.44)
    win = _mix(win, _note(1046.5, 1.2, 0.2, "bell", 0.01, 1.5), 0.44)
    _sfx["win"] = _to_stream(win)
    # Intro: viaje a velocidad luz que va frenando (ruido que pasa de brillante a oscuro + motor grave)
    var warp := _sweep(2.8, 0.32, 0.35, 0.03)
    warp = _mix(warp, _note(55.0, 2.8, 0.3, "tri", 0.3, 1.2), 0.0)
    warp = _mix(warp, _note(82.4, 2.8, 0.15, "sine", 0.3, 1.5, -0.2), 0.0)
    _sfx["warp"] = _to_stream(warp)
    # Despegue de la nave (sube)
    var launch := _sweep(1.3, 0.3, 0.03, 0.45)
    launch = _mix(launch, _note(90.0, 1.3, 0.3, "tri", 0.05, 1.0, 2.0), 0.0)
    _sfx["launch"] = _to_stream(launch)


## Una nota con envolvente. slide cambia el tono a lo largo de la nota (+0.5 = sube 50%).
func _note(freq: float, dur: float, vol: float = 0.5, wave: String = "sine", attack: float = 0.005, decay_pow: float = 2.0, slide: float = 0.0) -> PackedFloat32Array:
    var n := int(dur * RATE)
    var out := PackedFloat32Array()
    out.resize(n)
    var phase := 0.0
    for i in n:
        var t := float(i) / RATE
        var k := float(i) / n
        var f := freq * (1.0 + slide * k)
        phase += TAU * f / RATE
        var v := 0.0
        match wave:
            "sine":
                v = sin(phase)
            "tri":
                v = 2.0 * absf(2.0 * (phase / TAU - floorf(phase / TAU + 0.5))) - 1.0
            "square":
                v = clampf(sin(phase) * 3.0, -1.0, 1.0) * 0.7
            "box":
                # Caja de música: tono puro + armónicos agudos que se apagan rápido (sonido de "púa" metálica)
                v = sin(phase) + 0.35 * sin(phase * 2.0) * pow(1.0 - k, 4.0) + 0.18 * sin(phase * 4.02) * pow(1.0 - k, 10.0)
                v *= 0.7
            "bell":
                v = sin(phase) + 0.45 * sin(phase * 2.0) * (1.0 - k) + 0.25 * sin(phase * 3.01) * pow(1.0 - k, 2.0)
                v *= 0.65
        var env := pow(1.0 - k, decay_pow)
        if t < attack:
            env *= t / attack
        out[i] = v * env * vol
    return out


## Ruido suave (para voltear cartas y transiciones).
func _noise(dur: float, vol: float, smooth: float) -> PackedFloat32Array:
    var n := int(dur * RATE)
    var out := PackedFloat32Array()
    out.resize(n)
    var last := 0.0
    var rng := RandomNumberGenerator.new()
    rng.seed = 42
    for i in n:
        var k := float(i) / n
        last = lerpf(last, rng.randf_range(-1.0, 1.0), smooth)
        out[i] = last * sin(PI * k) * vol * 2.0
    return out


## Ruido que cambia de oscuro a brillante (o al revés): suena como algo que pasa volando.
func _sweep(dur: float, vol: float, smooth_from: float, smooth_to: float) -> PackedFloat32Array:
    var n := int(dur * RATE)
    var out := PackedFloat32Array()
    out.resize(n)
    var last := 0.0
    var rng := RandomNumberGenerator.new()
    rng.seed = 99
    for i in n:
        var k := float(i) / n
        var sm := lerpf(smooth_from, smooth_to, k)
        last = lerpf(last, rng.randf_range(-1.0, 1.0), sm)
        var env := pow(sin(PI * k), 0.6)
        out[i] = last * env * vol * 2.0
    return out


## Suma b dentro de a, empezando en el segundo `offset`.
func _mix(a: PackedFloat32Array, b: PackedFloat32Array, offset: float) -> PackedFloat32Array:
    var start := int(offset * RATE)
    if a.size() < start + b.size():
        a.resize(start + b.size())
    for i in b.size():
        a[start + i] += b[i]
    return a


## Convierte las muestras en un sonido de Godot.
## Se agrega un poco de silencio al final: en Android, leer justo en el borde del sonido cerraba la app.
func _to_stream(s: PackedFloat32Array) -> AudioStreamWAV:
    var pad := 512
    var data := PackedByteArray()
    data.resize((s.size() + pad) * 2)
    data.fill(0)
    for i in s.size():
        data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32767.0))
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = RATE
    w.stereo = false
    w.data = data
    return w


# ---------------------------------------------------------------- Música

## Música de fondo original, estilo "épico espacial": órgano profundo, una figura de dos notas
## que crece y baja, y un tic-tac suave como de reloj. 8 acordes de 4 segundos (32 s) que se repiten.
const CHORD_SEC := 4.0
const OSTINATO_STEP := 0.25   # corcheas a 120 por minuto

# Acordes: [bajo, voces...]  Re m, Si bemol, Fa, Do, Re m, Sol m, Si bemol, La
const ORGAN_CHORDS := [
    [38, 50, 53, 57, 62],
    [34, 46, 50, 53, 58],
    [41, 48, 53, 57, 60],
    [36, 48, 52, 55, 60],
    [38, 50, 53, 57, 62],
    [43, 50, 55, 58, 62],
    [34, 46, 50, 53, 58],
    [45, 49, 52, 57, 61],
]
# Figura repetitiva: dos notas que se alternan (quinta y octava de cada acorde)
const OSTINATO := [[69, 74], [70, 77], [72, 77], [72, 79], [69, 74], [70, 74], [70, 77], [69, 73]]

var _organ_table := PackedFloat32Array()


func _midi(m: float) -> float:
    return 440.0 * pow(2.0, (m - 69.0) / 12.0)


## Tabla con una onda de órgano (suma de armónicos). Leerla es mucho más rápido que calcular senos.
func _make_organ_table() -> void:
    var size := 2048
    _organ_table.resize(size + 1)
    var harm := [[1, 1.0], [2, 0.55], [3, 0.3], [4, 0.22], [6, 0.12], [8, 0.08]]
    var peak := 0.0
    for i in size + 1:
        var ph := TAU * i / size
        var v := 0.0
        for h in harm:
            v += sin(ph * float(h[0])) * float(h[1])
        _organ_table[i] = v
        peak = maxf(peak, absf(v))
    for i in size + 1:
        _organ_table[i] /= peak


## Nota de órgano: entrada y salida suaves. Se suma al búfer circular (lo que pasa del final vuelve al inicio).
func _organ(buf: PackedFloat32Array, start_sec: float, midi: float, dur: float, vol: float, attack: float, release: float) -> void:
    var n := buf.size()
    var tsize := _organ_table.size() - 1
    var step := _midi(midi) * tsize / RATE
    var count := int(dur * RATE)
    var s0 := int(start_sec * RATE)
    var a := int(attack * RATE)
    var r := int(release * RATE)
    var ph := 0.0
    for i in count:
        var env := 1.0
        if i < a:
            env = float(i) / a
        elif i > count - r:
            env = float(count - i) / r
        var idx := int(ph)
        buf[(s0 + i) % n] += _organ_table[idx] * env * vol
        ph += step
        if ph >= tsize:
            ph -= tsize


func _build_music() -> void:
    _make_organ_table()
    var total := CHORD_SEC * ORGAN_CHORDS.size()
    var n := int(total * RATE)
    var buf := PackedFloat32Array()
    buf.resize(n)

    # Acordes de órgano largos (se enciman 1 segundo para que no haya cortes)
    for c in ORGAN_CHORDS.size():
        var ch: Array = ORGAN_CHORDS[c]
        var t0 := c * CHORD_SEC
        _organ(buf, t0, ch[0], CHORD_SEC + 1.0, 0.16, 0.6, 1.2)
        _organ(buf, t0, ch[0] - 12, CHORD_SEC + 1.0, 0.10, 0.8, 1.2)
        for v in range(1, ch.size()):
            _organ(buf, t0, ch[v], CHORD_SEC + 1.0, 0.07, 0.9, 1.2)

    # Figura de dos notas que crece hacia la mitad y baja al final (así la repetición es suave)
    var steps := int(total / OSTINATO_STEP)
    for k in steps:
        var t := k * OSTINATO_STEP
        var c := int(t / CHORD_SEC)
        var pair: Array = OSTINATO[c]
        var swell := 0.5 - 0.5 * cos(TAU * t / total)
        var note: float = pair[k % 2]
        _organ(buf, t, note, 0.32, 0.03 + 0.07 * swell, 0.01, 0.2)

    # Tic-tac suave, una vez por segundo
    var rng := RandomNumberGenerator.new()
    rng.seed = 7
    var tick_len := int(0.018 * RATE)
    for sec in int(total):
        var s0 := int(sec * RATE)
        var vol := 0.09 if sec % 2 == 0 else 0.06
        var last := 0.0
        for i in tick_len:
            var x := rng.randf_range(-1.0, 1.0)
            var hp := x - last
            last = x
            buf[(s0 + i) % n] += hp * vol * (1.0 - float(i) / tick_len)

    # Eco espacial grande
    var d := int(0.55 * RATE)
    for _p in 2:
        var copy := buf.duplicate()
        for i in n:
            buf[i] += copy[(i - d + n) % n] * 0.25

    # Volumen parejo
    var peak := 0.001
    for i in n:
        peak = maxf(peak, absf(buf[i]))
    var gain := 0.8 / peak
    for i in n:
        buf[i] *= gain

    call_deferred("_on_music_ready", _to_stream(buf))


func _on_music_ready(stream: AudioStreamWAV) -> void:
    _thread.wait_to_finish()
    _music_player.stream = stream
    _apply_music()


func _on_music_finished() -> void:
    if music_on:
        _music_player.play()


func _exit_tree() -> void:
    if _thread != null and _thread.is_started():
        _thread.wait_to_finish()
