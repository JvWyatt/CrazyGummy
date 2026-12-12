# Versión 0.040 — rediseño, feedback y correcciones (11 de diciembre de 2026)

Este documento prevalece sobre `INFORME_GLOBAL.md` en los puntos que enumera.
Estado previo al trabajo: referencia git `refs/backup/pre-redesign`.

## Correcciones de comportamiento

| Antes | Ahora | Dónde |
|---|---|---|
| La pausa no detenía la física: los cubos caían y se perdían | Lanzador y espejo 3D se congelan | `src/app/main.gd` |
| Gastar la última resistencia validaba el día antes de aplicar el golpe | El golpe cuenta y después se descuenta | `src/game/input/swipe_controller.gd` |
| `Pie Firme` / `Racha Eterna` podían salir ya activas (elección inútil) | Se excluyen del sorteo | `card_database.gd`, `card_selection_modal.gd` |
| `warning.wav` (10 s) se acumulaba | `warning_short.wav` (0,45 s) | `audio_catalog.gd` |
| Varios SFX empezaban con 0,2 s de silencio | Offsets de reproducción | `audio_catalog.gd` |
| El botón Atrás de Android cerraba la app | Cierra la capa superior o pausa | `main.gd`, `quit_on_go_back=false` |
| Al matar la app en segundo plano se perdía el negocio | Pausa y autoguardado | `main.gd` |
| La fuente de títulos rompía mayúsculas acentuadas | Lilita One (OFL) | tema |
| Latido a disco cada segundo en todas las plataformas | Solo builds debug en móvil | `main.gd` |
| El panel Debug llegaba a builds de release | Se elimina si no es build debug | `main_menu.gd` |

No cambian precios, recompensas, probabilidades, IDs ni el esquema de guardado.
El `package/unique_name` (`com.crazyfruit.game`) se conserva para no romper
actualizaciones ya instaladas.

## HUD

La barra y su rótulo muestran lo generado **hoy** frente a la meta (antes el
rótulo mostraba el saldo mientras la barra seguía el progreso). El saldo gastable
está arriba a la derecha y sustituye al contador de negocios.

## Nuevo

- `src/game/effects/game_feel.gd`: sacudida (solo cámara 3D), micro-pausa,
  viñetas, vibración, combos, rótulo de día y cuenta atrás.
- Menú rediseñado, fondo animado `candy_backdrop` y guía «¿Cómo jugar?».
- Ajustes: temblor, destellos y vibración (`settings.cfg`, no es progreso).
- Resultados explica por qué se perdió el día.
- Audio: variación de tono, atenuación de música en jingles, fundido de entrada,
  limitador en Master y cuatro cues sintetizados
  (script sustituido por la renovación de audio v0.042).
- Brillo y translucidez en `gummy.gdshader`.
- Decoración renderizada de los modelos reales
  (`tools/captures/render_floaters.gd`).

## Recursos externos

Lilita One, de Juan Montoreano, SIL OFL 1.1, descargada del repositorio
`google/fonts`. Licencia en `assets/ui/fonts/display/LilitaOne-OFL.txt`.

## Verificación

22 pruebas headless y auditoría estructural sin fallos; capturas renderizadas en
720×960, 720×1280, 720×1600 y 960×1280; APK de debug exportado.

## Pendiente

- Probar en un teléfono: tacto, vibración, Atrás, segundo plano y rendimiento.
- Escuchar la mezcla: los niveles no se han medido con una sesión grabada.
- Sin conservar uso activo (no borrados): `SkitserCartoon.ttf` (licencia no
  documentada; conviene retirarla antes de publicar), `gummy_background.svg` y
  `gameplay/warning.wav`.
- Balance: el día 1 exige cuatro golpes por cubo con los Puños; valorar en playtest.
- Logros ocultos hasta el día 100 y capacidad `prestige` sin comodín: decisiones
  de diseño que siguen abiertas.
