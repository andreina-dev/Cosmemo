# Cosmemo 🪐

**ES:** Juego educativo de astronomía para Android hecho con **Godot 4.7**. Ordena los planetas, descubre de qué están hechos y une cada luna con su planeta, mientras ejercitas la memoria.

**EN:** Educational astronomy game for Android made with **Godot 4.7**. Sort the planets, discover what they are made of and match each moon with its planet while training your memory.

<p align="center">
<img src="store/readme/menu.jpg" width="19%" alt="Main menu">
<img src="store/readme/order.jpg" width="19%" alt="Order the planets from the Sun">
<img src="store/readme/moons.jpg" width="19%" alt="Match each moon with its planet">
<img src="store/readme/league.jpg" width="19%" alt="Weekly online league, with sample players">
<img src="store/readme/library.jpg" width="19%" alt="Library of discovered facts">
</p>

---

## Juegos / Games

| Juego | Game | Descripción |
|---|---|---|
| Ordenar desde el Sol | Order from the Sun | Arrastra los 8 planetas a su órbita, del más cercano al más lejano. |
| Ordenar por tamaño | Order by size | Del más pequeño (Mercurio) al más grande (Júpiter), con su radio real. |
| Memoria de planetas | Planet memory | Encuentra las 8 parejas de planetas y aprende un dato de cada uno al acertar. |
| Lunas de cada planeta | Moons of each planet | Lleva 10 lunas (Ío, Titán, Tritón…) a su planeta; quedan orbitando. |

## Características / Features

- Intro animada de viaje espacial a velocidad luz con una nave.
- Todo el arte está dibujado con código (`_draw()`): planetas con sombras, bandas, anillos y manchas que giran; sin imágenes externas.
- Música y efectos de sonido **generados con código** (`AudioStreamWAV`), sin archivos de audio.
- Español e inglés con `TranslationServer` (selector ES | EN).
- Pantalla adaptable a teléfonos altos (centrado vertical).
- Puntuación con estrellas, tiempo y movimientos.
- Récords guardados en el teléfono: el mejor resultado de cada juego se ve en el menú.
- Llama de días seguidos: sube al jugar cada día.
- Biblioteca: guarda los datos de planetas y lunas que vas descubriendo al jugar.
- Liga espacial: competencia semanal con apodo, con servidor propio en PHP y MySQL. El servidor da un boleto por partida y mide el tiempo para frenar las trampas.

## Tecnologías / Tech

- Godot 4.7 (GDScript), renderer *Compatibility* para máxima compatibilidad en Android.
- API de la Liga en PHP 8 con MySQL (PDO), sin frameworks.
- Exportación Android (AAB para Google Play, arm64-v8a, target SDK 36).

## Estructura / Structure

```
scenes/        Escenas (menú y 4 juegos)
scripts/
  data.gd        Datos de planetas y lunas + idioma
  lang_en.gd     Traducciones al inglés
  records.gd     Récords guardados en el teléfono
  streak.gd      Llama de días seguidos
  library.gd     Datos descubiertos para la biblioteca
  league.gd      Conexión con el servidor de la Liga espacial
  ui.gd          Botones, barra superior, avisos, pantalla final
  sound.gd       Música y efectos sintetizados
  planet_view.gd Dibujo animado de planetas
  intro.gd       Intro de viaje espacial
  ship.gd        Nave espacial
  ...
assets/icon/   Íconos de Android (adaptable)
server/        API de la Liga (PHP + MySQL). Las claves no están en el repositorio
store/         Recursos para Google Play (ignorado por Godot)
```

## Cómo ejecutarlo / How to run

1. Instala [Godot 4.7](https://godotengine.org/).
2. Abre `project.godot` desde el Project Manager.
3. Presiona **F5**.

## Autora / Author

**Dayana Semprún** — [@andreina-dev](https://github.com/andreina-dev) · [LinkedIn](https://www.linkedin.com/in/dayana-semprun-cardenas)
