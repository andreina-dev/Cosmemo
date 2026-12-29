extends Node
## Datos de los planetas: orden, colores, composición y datos curiosos.
## También maneja el idioma (español / inglés).

const LangEN := preload("res://scripts/lang_en.gd")
const LANG_PATH := "user://idioma.cfg"

var lang := "es"


func _ready() -> void:
    # Inglés: traducciones de lang_en.gd
    var en := Translation.new()
    en.locale = "en"
    # Español: el texto original (así Godot no cae al inglés por defecto)
    var es := Translation.new()
    es.locale = "es"
    for k in LangEN.EN:
        en.add_message(k, LangEN.EN[k])
        es.add_message(k, k)
    TranslationServer.add_translation(en)
    TranslationServer.add_translation(es)
    # Idioma guardado; si no hay, el del teléfono
    var cfg := ConfigFile.new()
    if cfg.load(LANG_PATH) == OK:
        lang = cfg.get_value("idioma", "lang", "es")
    else:
        lang = "es" if OS.get_locale_language() == "es" else "en"
    TranslationServer.set_locale(lang)


func set_lang(new_lang: String) -> void:
    lang = new_lang
    TranslationServer.set_locale(lang)
    var cfg := ConfigFile.new()
    cfg.set_value("idioma", "lang", lang)
    cfg.save(LANG_PATH)

const MNEMONIC := "Mi Vecina Tiene Muchas Joyas, Sólo Usa Nueve"

var planets: Array = [
    {
        "name": "Mercurio", "radius_km": 2440, "type": "Planeta rocoso",
        "color": Color("#b5aca3"), "color2": Color("#4d4742"), "atmo": Color("#d8d0c6"),
        "size": 20.0, "spin": 0.15,
        "spot_count": 9, "spot_color": Color(0.3, 0.28, 0.26, 0.55),
        "clue": "Núcleo gigante de HIERRO y corteza de roca",
        "chips": ["Fe", "Si", "O"],
        "comp": "Tiene un núcleo de hierro enorme (cerca del 85% de su radio) cubierto por roca de silicatos.",
        "fact": "Es el planeta más pequeño y el más cercano al Sol."
    },
    {
        "name": "Venus", "radius_km": 6052, "type": "Planeta rocoso",
        "color": Color("#e8c98a"), "color2": Color("#7a5a2a"), "atmo": Color("#ffe6b0"),
        "size": 28.0, "spin": 0.05,
        "bands": Color("#fff6dc"),
        "clue": "Aire de CO2 y nubes de ÁCIDO SULFÚRICO",
        "chips": ["CO2", "N2", "H2SO4"],
        "comp": "Es rocoso, con una atmósfera muy densa de dióxido de carbono (96%) y nubes de ácido sulfúrico.",
        "fact": "Es el más caliente (unos 465 °C) aunque Mercurio está más cerca del Sol."
    },
    {
        "name": "Tierra", "radius_km": 6371, "type": "Planeta rocoso",
        "color": Color("#3b7fd9"), "color2": Color("#0f2a57"), "atmo": Color("#8cc4ff"),
        "size": 29.0, "spin": 0.3,
        "spot_count": 7, "spot_color": Color(0.25, 0.62, 0.3, 0.9),
        "clue": "Aire de NITRÓGENO y OXÍGENO, y mucha AGUA",
        "chips": ["N2", "O2", "H2O"],
        "comp": "Roca de silicatos, núcleo de hierro y níquel, océanos de agua y aire de nitrógeno (78%) y oxígeno (21%).",
        "fact": "Es el único planeta conocido con vida."
    },
    {
        "name": "Marte", "radius_km": 3390, "type": "Planeta rocoso",
        "color": Color("#d2643a"), "color2": Color("#5a1d10"), "atmo": Color("#ff9f78"),
        "size": 23.0, "spin": 0.3,
        "spot_count": 8, "spot_color": Color(0.42, 0.14, 0.07, 0.5),
        "clue": "Suelo de ÓXIDO DE HIERRO (por eso es rojo)",
        "chips": ["Fe2O3", "CO2", "Si"],
        "comp": "Es rocoso; su polvo tiene óxido de hierro (herrumbre). Su aire es muy fino y casi todo es CO2.",
        "fact": "Tiene el volcán más alto del Sistema Solar: el Monte Olimpo."
    },
    {
        "name": "Júpiter", "radius_km": 69911, "type": "Gigante gaseoso",
        "color": Color("#dcb68f"), "color2": Color("#6e4527"), "atmo": Color("#f3d8b4"),
        "size": 46.0, "spin": 0.45,
        "bands": Color("#8a5a3a"),
        "spot_count": 1, "spot_color": Color(0.75, 0.3, 0.18, 0.9),
        "clue": "HIDRÓGENO y HELIO: el planeta más grande",
        "chips": ["H", "He"],
        "comp": "Gigante gaseoso: cerca de 90% hidrógeno y 10% helio. No tiene superficie sólida.",
        "fact": "Su Gran Mancha Roja es una tormenta más grande que la Tierra."
    },
    {
        "name": "Saturno", "radius_km": 58232, "type": "Gigante gaseoso",
        "color": Color("#e8d49a"), "color2": Color("#806838"), "atmo": Color("#f7e8bd"),
        "size": 38.0, "spin": 0.4,
        "bands": Color("#b8964f"),
        "rings": true, "ring_color": Color(0.92, 0.85, 0.64, 1.0),
        "clue": "HIDRÓGENO y HELIO, con anillos de HIELO y roca",
        "chips": ["H", "He", "H2O"],
        "comp": "Gigante gaseoso de hidrógeno y helio. Sus anillos son trozos de hielo de agua y roca.",
        "fact": "Es tan poco denso que flotaría en una bañera gigante."
    },
    {
        "name": "Urano", "radius_km": 25362, "type": "Gigante helado",
        "color": Color("#9fe3e8"), "color2": Color("#2f7584"), "atmo": Color("#c9f6f8"),
        "size": 33.0, "spin": 0.25,
        "bands": Color("#d8fbfc"),
        "clue": "Hielos de AGUA, AMONIACO y METANO; gira de lado",
        "chips": ["H2O", "NH3", "CH4"],
        "comp": "Gigante helado: un manto de agua, amoniaco y metano. El metano de su aire lo pinta verde-azulado.",
        "fact": "Gira acostado: su eje está inclinado unos 98 grados."
    },
    {
        "name": "Neptuno", "radius_km": 24622, "type": "Gigante helado",
        "color": Color("#3f63e0"), "color2": Color("#121f66"), "atmo": Color("#86a2ff"),
        "size": 32.0, "spin": 0.3,
        "bands": Color("#7d97ff"),
        "spot_count": 1, "spot_color": Color(0.08, 0.12, 0.38, 0.85),
        "clue": "METANO que lo pinta de azul; los vientos más rápidos",
        "chips": ["CH4", "H", "He"],
        "comp": "Gigante helado como Urano: agua, amoniaco y metano, con aire de hidrógeno, helio y metano.",
        "fact": "Tiene los vientos más rápidos del Sistema Solar: más de 2.000 km/h."
    },
]


## Lunas famosas. "planet" es el índice del planeta en la lista de arriba.
## Mercurio y Venus no tienen lunas.
var moons: Array = [
    {"name": "Luna", "planet": 2, "color": Color("#c9c6c0"), "color2": Color("#55524d"), "spot_count": 6, "spot_color": Color(0.35, 0.34, 0.32, 0.6),
        "fact": "Es el único lugar fuera de la Tierra que han pisado personas."},
    {"name": "Fobos", "planet": 3, "color": Color("#9a8676"), "color2": Color("#3e322a"), "spot_count": 5, "spot_color": Color(0.25, 0.2, 0.16, 0.6),
        "fact": "Se acerca a Marte poco a poco: algún día chocará o se romperá en un anillo."},
    {"name": "Deimos", "planet": 3, "color": Color("#b5a08c"), "color2": Color("#4a3c30"), "spot_count": 3, "spot_color": Color(0.3, 0.25, 0.2, 0.5),
        "fact": "Es pequeñito: mide unos 12 km de ancho."},
    {"name": "Ío", "planet": 4, "color": Color("#f2d24b"), "color2": Color("#8a6a12"), "spot_count": 8, "spot_color": Color(0.85, 0.45, 0.12, 0.8),
        "fact": "Es el lugar con más volcanes activos del Sistema Solar."},
    {"name": "Europa", "planet": 4, "color": Color("#eae0cc"), "color2": Color("#7d6a52"), "bands": Color("#a4643a"),
        "fact": "Bajo su capa de hielo hay un océano de agua salada."},
    {"name": "Ganímedes", "planet": 4, "color": Color("#a8998a"), "color2": Color("#3f362e"), "spot_count": 6, "spot_color": Color(0.85, 0.82, 0.78, 0.5),
        "fact": "Es la luna más grande del Sistema Solar: ¡más grande que Mercurio!"},
    {"name": "Calisto", "planet": 4, "color": Color("#6f655c"), "color2": Color("#26211d"), "spot_count": 10, "spot_color": Color(0.85, 0.85, 0.85, 0.45),
        "fact": "Es uno de los objetos con más cráteres que conocemos."},
    {"name": "Titán", "planet": 5, "color": Color("#e0a64a"), "color2": Color("#7a4a14"), "bands": Color("#f3c77a"),
        "fact": "Tiene una atmósfera espesa y lagos de metano líquido."},
    {"name": "Encélado", "planet": 5, "color": Color("#f4f8ff"), "color2": Color("#8da2c0"), "bands": Color("#b9d6ff"),
        "fact": "Lanza chorros de agua helada al espacio desde su polo sur."},
    {"name": "Mimas", "planet": 5, "color": Color("#c4c2bf"), "color2": Color("#55524f"), "spot_count": 2, "spot_color": Color(0.3, 0.3, 0.3, 0.7),
        "fact": "Tiene un cráter gigante, Herschel, de casi un tercio de su tamaño."},
    {"name": "Miranda", "planet": 6, "color": Color("#b8bcc0"), "color2": Color("#4b4f54"), "bands": Color("#6d7278"),
        "fact": "Tiene acantilados de unos 20 km de altura."},
    {"name": "Titania", "planet": 6, "color": Color("#c2b8b0"), "color2": Color("#524942"), "spot_count": 5, "spot_color": Color(0.35, 0.3, 0.28, 0.5),
        "fact": "Es la luna más grande de Urano."},
    {"name": "Tritón", "planet": 7, "color": Color("#e8d8d2"), "color2": Color("#7a6560"), "spot_count": 4, "spot_color": Color(0.6, 0.45, 0.45, 0.5),
        "fact": "Gira al revés que Neptuno y tiene géiseres de nitrógeno."},
]


## Características de cada planeta para el juego de memoria.
## En cada partida se elige una al azar, así se aprende algo nuevo al repetir.
const TRAITS := {
    "Mercurio": [
        {"title": "El más cercano al Sol", "detail": "Y el más pequeño de los 8 planetas."},
        {"title": "Un año de solo 88 días", "detail": "Es el que más rápido le da la vuelta al Sol."},
        {"title": "Calor y frío extremos", "detail": "De día pasa de 400 °C y de noche baja a −180 °C."},
    ],
    "Venus": [
        {"title": "El planeta más caliente", "detail": "Sus nubes atrapan el calor: unos 465 °C."},
        {"title": "El lucero del alba", "detail": "Lo más brillante del cielo después del Sol y la Luna."},
        {"title": "Gira al revés", "detail": "En Venus el Sol sale por el oeste."},
    ],
    "Tierra": [
        {"title": "El único con vida", "detail": "Tiene agua líquida y aire con oxígeno."},
        {"title": "El planeta azul", "detail": "Los océanos cubren cerca del 71% de su superficie."},
        {"title": "Tiene una sola luna", "detail": "La Luna mueve las mareas de los océanos."},
    ],
    "Marte": [
        {"title": "El planeta rojo", "detail": "Su suelo tiene óxido de hierro, como la herrumbre."},
        {"title": "Hogar de los rovers", "detail": "Curiosity y Perseverance lo exploran sobre ruedas."},
        {"title": "El volcán más alto", "detail": "El monte Olimpo mide unos 22 km de alto."},
    ],
    "Júpiter": [
        {"title": "El rey del sistema solar", "detail": "El más grande: caben más de 1.300 Tierras."},
        {"title": "La Gran Mancha Roja", "detail": "Una tormenta más grande que la Tierra."},
        {"title": "El día más corto", "detail": "Da una vuelta sobre sí mismo en unas 10 horas."},
    ],
    "Saturno": [
        {"title": "Los anillos más hermosos", "detail": "Están hechos de hielo y roca."},
        {"title": "Muchísimas lunas", "detail": "Tiene más de 200 lunas; Titán es la más grande."},
        {"title": "Flotaría en el agua", "detail": "Es menos denso que el agua."},
    ],
    "Urano": [
        {"title": "Gira acostado", "detail": "Su eje está tan inclinado que rueda de lado."},
        {"title": "El planeta más frío", "detail": "Su aire puede llegar a −224 °C."},
        {"title": "Verde-azulado", "detail": "El metano de su aire le da ese color."},
    ],
    "Neptuno": [
        {"title": "Los vientos más rápidos", "detail": "Soplan a más de 2.000 km/h."},
        {"title": "El más lejano del Sol", "detail": "Un año allí dura 165 años de la Tierra."},
        {"title": "Descubierto con matemáticas", "detail": "Se calculó dónde estaba antes de verlo."},
    ],
}

## Radio de un planeta comparado con la Tierra.
func size_text(info: Dictionary) -> String:
    var km: int = info["radius_km"]
    var ratio := km / 6371.0
    var cmp := tr("igual que la Tierra") if absf(ratio - 1.0) < 0.01 else (tr("%.1f veces la Tierra") % ratio if ratio > 1.0 else tr("%d%% del tamaño de la Tierra") % roundi(ratio * 100.0))
    return tr("Radio: %s km (%s).") % [fmt_int(km), cmp]


## 69911 -> "69.911"
func fmt_int(n: int) -> String:
    var s := str(n)
    var out := ""
    var count := 0
    for i in range(s.length() - 1, -1, -1):
        out = s[i] + out
        count += 1
        if count % 3 == 0 and i > 0:
            out = ("," if lang == "en" else ".") + out
    return out
