# Crazy Gummy — Auditoría global de la UI actual

**Fecha:** 8 de octubre de 2026. **Versión visible:** v0.033. **Motor ejecutado:** Godot 4.7.2, OpenGL Compatibility, Linux.

**Objeto:** inventario del estado local real, para preparar una futura UI MASTER REFERENCE SHEET. Este documento no prescribe un rediseño. Se han creado únicamente este informe y capturas; no se han editado escenas, scripts del juego, recursos, textos, navegación ni balance.

## 0. Alcance, fuentes y lectura del informe

- Se inspeccionaron `src/app/main.tscn`, todas las escenas de `src/ui/`, los componentes, `src/app/main.gd`, los controladores de UI, los productores de feedback de gameplay, `src/ui/theme/game_ui_theme.tres`, `data/catalogs/game_catalog.tres`, los diez Resources de mejoras y los assets referenciados.
- Se leyó primero `docs/INFORME_GLOBAL.md`. **Los archivos actuales prevalecen sobre ese informe y sobre los comentarios antiguos del código.** El árbol local contiene cambios anteriores a esta auditoría; se han conservado.
- Fuente visual efectiva: `TypographyTheme.refresh_typography()` → `GummyDesignSystem.apply()` → instalación por `UiTheme`. Leer solamente los StyleBoxes serializados del `.tres` daría colores antiguos que no representan el runtime.
- **159 PNG de entrega:** 35 estados × 4 resoluciones = 140, más 19 capturas adicionales a 720×1280. Carpeta: [`docs/captures/ui_audit/`](../captures/ui_audit). Índice completo en §20.
- Las capturas usan el **Main real** dentro de un SubViewport. Fixtures de datos y detención de movimiento solo en memoria permiten fotografiar estados; no representan una partida jugada completa. Los procesos usaron `XDG_DATA_HOME` aislado bajo `/tmp/opencode/`; no se usó el guardado personal.
- Unidades: píxeles lógicos de Control. Tamaños **mínimos declarados** y **rectángulos medidos** se distinguen. Medidas runtime sin notch, con textos/fixtures indicados; pueden crecer con contenido. Las capturas a 960 de ancho prueban layout lógico ancho, no demuestran que `keep_width` produzca ese ancho lógico en un teléfono.
- Rutas abreviadas: **SU** = `src/ui/`; **UI** = `src/ui/`; **ART** = `assets/ui/`. Las rutas de tablas se pueden reconstruir anteponiendo estos prefijos.
- “Definitivo” significa arte identificable que se debe preservar como referencia, no aprobación artística inferida del formato del archivo. Donde no existe una declaración de aprobación final, se indica expresamente.

### Correcciones importantes frente a documentación anterior

| Tema | Estado actual comprobado |
|---|---|
| Menú | Tiene Continuar partida condicional y confirmación de nueva partida. También Debug temporal visible, plegado. |
| HUD | Herramienta de 64×64 y `potencia \| ×potencia crítica`, además de Racha y Ritmo. No muestra nombre de herramienta. |
| Galería | Miniatura de 128 px y **4 columnas fijas**, no 144 px / máximo 3. |
| CollectionCard | Acción en `Column/ActionButton`, **fuera de la cara giratoria**, visible en ambos lados. |
| Nombres de colección | Resources usan nombres cortos: Osito, Aro, Aro +, Cuchillo, etc. |
| Precio temporal | Las cinco mejoras tienen `base_cost=3`, no $5. |
| Precio permanente | Las cinco tienen `cost=1`, no 3/5. |
| Fondos/cartas SVG | Contienen imágenes raster incrustadas; no son enteramente arte vectorial. |
| Iconos antiguos | Los seis PNG de `assets/ui/icons/` siguen presentes y referenciados en MainMenu.tscn, pero `_ready()` los sustituye por el atlas. |
| Logros | Una lista, sin categorías visuales ni iconos distintos por fila. |

## 1. Inventario completo de pantallas, modales y overlays

### 1.1 Regla general de navegación y composición

No hay cambio de escena para navegar: `Main` mantiene pantallas instanciadas y cambia `visible`. Las raíces de UI y sus scrims son full rect; **el panel interior es modal, no otra pantalla full-screen**. Los nueve modales principales están en `Main/Modals`, CanvasLayer 50. HUD en HUDLayer; toast en CanvasLayer 10. Prioridad local: Mercado/Datos/Prestigio/Progreso z30, Logros z32, Selección/Créditos z35, Galería/Resultados z40.

Los scrims interceptan input, pero no tienen callback de cierre al tocar fuera. No se encontró navegación general por gesto atrás ni botón Android Back dedicado. Pausa detiene la ronda mediante GameManager, **no `SceneTree.paused`**. Abrir Datos durante PLAYING pausa; cerrar Datos reanuda si el negocio está visible y continúa en PLAYING. La visibilidad, el enum y `is_round_active` actúan conjuntamente.

### 1.2 Pantallas y destinos

| ID | Nombre visible / variante | Escena; controlador | Cómo se abre / origen | Cómo se cierra / destino posterior |
|---|---|---|---|---|
| P01 | Crazy Gummy — menú | SU `MainMenu.tscn`; UI `MainMenu.gd`, coordinado por `src/app/main.gd` | Arranque; Continuar de resultados; Guardar y salir de Pausa/Mercado | JUGAR → negocio nuevo, o confirmación si hay guardado; CONTINUAR · DÍA N → ronda o Mercado guardado. Los accesos secundarios superponen modales. |
| P02 | Gameplay / HUD | `src/app/main.tscn` + SU `HUD.tscn`; `Main.gd`, UI `HUD.gd`; objetos en `src/game/` | JUGAR, continuar guardado, Siguiente día del Mercado | Fin de día → Selección o Créditos al completar win_day; fin de negocio → Resultados; Guardar y salir → Menú con Continuar. |
| P03 | ⏸ PAUSA | SU `HUD.tscn`, `PausePanel/Card/PauseVBox`; UI `HUD.gd` | Ⅱ Pausa desde gameplay, `pause_turn()` | ▶ CONTINUAR → gameplay reanudado; Ajustes → P05; Guardar y salir → Menú sin finalizar; 🚪 SALIR → confirmación P16/P17. |
| P04 | AJUSTES — menú | SU `MainMenu.tscn`, `SettingsPanel`; UI `MainMenu.gd` + `SettingsSection.gd` | AJUSTES en menú; `sync()` de volúmenes | ← VOLVER oculta también confirmación de reset y vuelve a menú. Reiniciar progreso abre P15. |
| P05 | AJUSTES — pausa | SU `HUD.tscn`, `PausePanel/Card/SettingsVBox`; UI `HUD.gd` + `SettingsSection.gd` | ⚙️ AJUSTES en Pausa | ← VOLVER regresa a Pausa; la ronda sigue detenida. No tiene reset permanente. |
| P06 | 📊 Estadísticas, acceso “Datos” | SU `StatsModal.tscn`; UI `StatsModal.gd` | Datos del HUD o Mercado | ✖ o CERRAR → pantalla subyacente; reanuda ronda solo si sigue PLAYING. Ver comodines superpone P10, conservando Datos debajo. |
| P07 | MERCADO · DÍA N / MERCADO | SU `RunUpgradeModal.tscn`; UI `RunUpgradeModal.gd` | Elegir comodín; continuar guardado en mercado | **✖ y ▶ SIGUIENTE DÍA hacen lo mismo:** avanzan día; Datos abre P06; 💾 GUARDAR Y SALIR guarda y vuelve a menú. Apertura sin número usa ▶ CONTINUAR. |
| P07a | Mejoras | Pestaña de P07, `TabContainer/Mejoras` | Seleccionar tab; primera pestaña en arranque | Otra pestaña conserva mercado; no cierre propio. Cinco ShopCard. |
| P07b | Recetas | Pestaña de P07, `TabContainer/Recetas` | Tab Recetas | Otra pestaña o salida del mercado. Veinte CollectionCard. |
| P07c | Herramientas | Pestaña de P07, `TabContainer/Herramientas` | Tab Herramientas | Otra pestaña o salida del mercado. Diez CollectionCard. |
| P08 | 🎉 ¡DÍA #N COMPLETADO! / selección de comodín | SU `CardSelectionModal.tscn`; UI `CardSelectionModal.gd` | Día completado; Continuar de Créditos | No X, Cancelar ni Guardar y salir. ELEGIR aplica una carta y abre Mercado. Impuesto se paga al abrir; si no alcanza, se oculta y termina negocio → Resultados. Guard contra doble selección. |
| P09 | 🃏 Comodines descubiertos | SU `CardsModal.tscn`; UI `CardsModal.gd` | COMODINES en Menú | ✖ oculta tooltip y galería → Menú; no modifica descubrimientos. |
| P10 | ⓘ Comodines activos | Misma escena y script de P09 | Ver comodines desde Datos | ✖ → Datos, que sigue abierto y con ronda detenida. Incluye cartas repetidas activas. |
| P11 | PRESTIGIO | SU `PrestigeShopModal.tscn`; UI `PrestigeShopModal.gd` | PRESTIGIO del Menú | ✖ → Menú. Compra permanente sin reset/prestigiar negocio. |
| P12 | PROGRESO | SU `ProgressModal.tscn`; UI `ProgressModal.gd` | PROGRESO del Menú | ✖ → Menú. Solo lectura. |
| P13 | 🏆 Logros | SU `AchievementsModal.tscn`; UI `AchievementsModal.gd` | LOGROS del Menú | ✖ o CERRAR → Menú. Antes de centenario solo completados; después lista completa. |
| P14 | NEGOCIO EN QUIEBRA / FINALIZADO / 🏆 EXITOSO | SU `ResultsModal.tscn`; UI `ResultsModal.gd` | `run_ended`: derrota, impuesto impagable o finalización | CONTINUAR → Menú; sin X ni cierre por fondo. Resultado exitoso tiene prioridad si ya se completó win_day. |
| P15 | REINICIAR PROGRESO | SU `ConfirmDialog.tscn`, instancia `MainMenu/SettingsPanel/ResetConfirmDialog`; UI `ConfirmDialog.gd`, callback MainMenu | Reiniciar progreso en Ajustes de menú | CANCELAR → Ajustes; REINICIAR borra progreso/partida guardada y permanece en Ajustes. Configuración de audio es independiente. |
| P16 | RENUNCIAR AL NEGOCIO | SU `ConfirmDialog.tscn`, `HUD/PauseConfirmDialog`; UI `ConfirmDialog.gd`, callback HUD | SALIR de Pausa antes de victoria | CONTINUAR JUGANDO → **Pausa**, no reanudación inmediata; RENUNCIAR → cierre de negocio y Resultados. |
| P17 | FINALIZAR NEGOCIO | Misma instancia de P16 | SALIR de Pausa después de victoria | CONTINUAR JUGANDO → Pausa; FINALIZAR → Resultados exitosos. |
| P18 | NUEVA PARTIDA | SU `ConfirmDialog.tscn`, `MainMenu/NewRunConfirmDialog`; UI `ConfirmDialog.gd`, callback MainMenu | JUGAR con `has_active_run()` | CANCELAR → Menú conserva guardado; EMPEZAR elimina instantánea y comienza negocio nuevo. Botón aceptar mantiene estilo Danger incluso con texto EMPEZAR. |
| P19 | 🎬 ¡CRÉDITOS! | SU `CreditsModal.tscn`; UI `CreditsModal.gd` | Solo día `GameManager.get_win_day()` completado (100 actual) | ▶ CONTINUAR (NUEVOS RÉCORDS) → resumen/elección del mismo día; 🚪 SALIR AL MENÚ → **Resultados exitosos**, después menú mediante CONTINUAR. |
| O01 | Logro completado — toast | SU `HUD.tscn`, `ToastLayer/AchToast`; UI `HUD.gd` | Señal `achievement_unlocked` | Fade automático y cola secuencial. Sin botón; no pausa. Debajo de modales50, pero encima de Pausa/confirmación dentro del HUD; puede coincidir con ellas. |
| O02 | Tooltip de comodín | SU `components/CardTooltip.tscn`; UI `CardTooltip.gd`, CardsModal/CardFlipWidget | Hover PC de miniatura; toque móvil en galería | Instancia móvil: 3 s, nuevo toque, ocultar/redimensionar galería. Hover: ciclo del tooltip nativo Godot. Sin acciones. |
| O03 | Tooltips informativos nativos | Sin escena propia; `tooltip_text` en StatCard, CollectionCard, HUD y botones | Hover de tarjetas/barras/botones | Se retiran al abandonar hover; no se implementó equivalente táctil general. |
| O04 | Banner Meta cumplida / hito de racha | SU `HUD.tscn`, `MilestoneLabel`; UI `HUD.gd` | Alcanzar meta o hito | Fade automático. Comparten Label: un aviso puede reemplazar al otro. |
| O05 | Multiplicador volante | SU `HUD.tscn`, `MultiplierFlyLabel`; UI `HUD.gd` | Multiplicador de racha sube | Vuela hacia contador derecho y se oculta; cancelado al bajar o reiniciar racha. |
| O06 | Feedback flotante de gameplay | `src/game/effects/floating_text.tscn`; `src/game/effects/floating_text.gd`, emisores GummyBlock/SwipeController | Recompensa, Jackpot, dorada, falta de resistencia o caramelo | Movimiento + fade + queue_free; sin interacción. |
| O07 | Confeti de Bonus / victoria | Sin `.tscn`; CPUParticles2D generado por `UiTheme.gd`; `Main/GoalCelebration` o panel selección | Meta alcanzada; abrir selección | Bonus se limpia al terminar ronda/salir; ráfaga selección se libera por timer. |
| O08 | Dureza sobre objetivo / trazo | `src/game/entities/gummy_block.tscn` y `SwipeController.tscn`; scripts respectivos | Cubo vivo / swipe | HP se actualiza al golpear y desaparece con objetivo; trazo se disipa. Son elementos de mundo, no modales. |
| O09 | DEBUG · Testing (temporal) | SU `debug/PrestigeDebugPanel.tscn`; UI `debug/PrestigeDebugPanel.gd`, `DebugSession.gd` | Visible plegado en menú, `enabled=true`; abrir encabezado | Plegar encabezado; Restaurar todo / salir restaura sandbox y vuelve a menú. Iniciar prueba lo mueve a Modals para seguir accesible en gameplay. Nueve pestañas, detalladas en §2. |

### 1.3 Geometría, scroll y Safe Area por pantalla

Todos los paneles principales llevan `ContentSizedModal.gd`: centrado vertical **real** a 0.5, altura natural limitada normalmente a 88% del alto seguro, mínimo 96; si mínimo del contenido excede el límite, se respeta el mínimo. Anchors verticales iniciales de `.tscn` no describen su altura final. Padding ModalPanel 24 por lado.

| Pantalla | Ancho / posición general | Medida runtime 720×1280 (x,y; w×h) | Scroll | Safe Area / adaptación |
|---|---|---|---|---|
| Menú | CenterVBox x8–92%, y6–94%, contenido centrado | Contenedor (57.6,76.8; 604.8×1126.4) | No | CenterVBox y versión incluidos. Fondo full rect crop. |
| HUD | Arriba márgenes 24, y32; abajo 20 laterales, 25 inferior | Panel superior (24,32; 672×257); botones y1199, h56 | No | TopContainer, BottomContainer y toast incluidos. Telemetría permanece horizontal. |
| Pausa | x8–92%, centro | (57.6,435; 604.8×410) | No | Card incluido; botones verticales. |
| Ajustes menú | x8–92%, centro | (57.6,412; 604.8×456) | No | SettingsCard incluido. Sliders estiran horizontalmente. |
| Ajustes pausa | Mismo Card pausa, altura cambia al contenido | (57.6,448; 604.8×384) | No | Mismo target que Pausa. |
| Datos | x5–95%, centro | (36,214; 648×852) | Sí, grid de stats | Panel incluido; 1–2 columnas por ancho disponible. |
| Mercado, sus 3 tabs | x5–95%, centro, altura basada siempre en Mejoras | (36,140.5; 648×999) | Sí, cada tab | Panel incluido; filas inferiores fuera del scroll. |
| Selección | x4–96%, centro | (28.8,287.5; 662.4×705) | Solo reversos de cartas; no scroll de pantalla | Panel incluido; tres cartas horizontalmente, ancho calculado. |
| Galería histórica | x5–95%, centro; alto depende de cantidad | Con 5 rarezas: (36,343.1; 648×593.8); vacío h222 | Sí | Panel incluido; 4 columnas cuando hay ≥4 cartas. Tooltip usa límites del viewport, no safe rect explícito. |
| Galería activa | Igual, título más corto | Vacía (36,554; 648×172) | Sí si hay contenido | Mismo Panel. |
| Prestigio | x5–95%, centro | (36,194.5; 648×891) | Sí | Panel incluido; 1–2 columnas. |
| Progreso | x5–95%, centro | (36,328; 648×624) | Sí en tres stats; milestone fijo | Panel incluido. No grid para sus filas. |
| Logros | x5–95%, centro | Lista completa (36,76.8; 648×1126.4); vacío h424 | Sí dentro de tab única | Panel incluido; filas con autowrap. |
| Resultados | x6–94%, centro | (43.2,389; 633.6×502), fixture 7 días | No | Panel incluido; texto autowrap. |
| Créditos | x6–94%, centro | (43.2,446; 633.6×388) | No | Panel incluido; texto autowrap. |
| Confirmaciones | x6–94%, centro | Reset (43.2,487; 633.6×306); depende del mensaje | No | Reset y renuncia incluidos. **Nueva partida no está en la lista de targets de SafeAreaLayout.** |
| Toast | x24…W−24, y20; h92 de escena | (24,20; 672×92) | No | Sí, target propio. |
| Debug | x8–92%, y12, plegable encima del menú | Plegado ancho604.8, encabezado ~30 de alto | Scroll por pestaña | Sin target Safe Area propio; no ContentSizedModal. Expandido tapa branding. |

## 2. Captura estructural de cada pantalla

Nombres **visuales**; la indentación expresa composición, no necesariamente cada nodo intermediario. Las superficies, scrims y separadores son generados por Godot salvo arte indicado.

### Menú principal

```text
Crazy Gummy — pantalla completa
├── Fondo ilustrado oscuro (menu.svg, raster incrustado)
├── DEBUG · Testing (temporal) [plegado arriba; desplegable]
├── Branding centrado
│   ├── Osito coronado con martillo rojo (icon.png)
│   ├── Crazy Gummy [título Godot]
│   └── Frase de desafío [rota al volver al menú]
├── Acciones [de arriba abajo]
│   ├── ▶ CONTINUAR · DÍA N [solo con partida guardada]
│   ├── JUGAR
│   ├── PRESTIGIO | PROGRESO
│   ├── LOGROS | COMODINES
│   └── AJUSTES
├── v0.033 [inferior derecho]
├── Ajustes del menú [overlay]
└── Nueva partida [confirmación condicional]
```

### Gameplay y Pausa

```text
Gameplay — pantalla completa
├── Fondo gameplay.svg + cubos / gomitas / caramelo 3D
├── HUD superior
│   ├── Día N [· BONUS al cumplir meta] | Negocio N
│   ├── Barra monetaria: Saldo $… · Meta $… / BONUS +$…
│   ├── ⏱ N s [barra tiempo] | ⚡ actual / máximo [barra resistencia]
│   └── Herramienta [imagen + potencia | ×crítico] | RACHA [anillo + número] | Ritmo · … cubos/s + 🔥 x…
├── Mundo: barras de dureza encima de cada cubo; trazo al deslizar
├── Feedback temporal: importes, Jackpot, dorada, caramelo, sin resistencia
├── Banner central de meta / racha; multiplicador volante; confeti Bonus
├── Toast superior: trofeo, Logro completado, nombre de logro
├── Acciones inferiores centradas: Datos | Ⅱ Pausa
└── Pausa [overlay]
    ├── ⏸ PAUSA
    ├── 📋 Día N
    ├── ▶ CONTINUAR
    ├── ⚙️ AJUSTES
    ├── 💾 GUARDAR Y SALIR
    └── 🚪 SALIR → confirmación
```

### Ajustes — menú y pausa

```text
AJUSTES — tarjeta modal
├── AJUSTES
├── Volumen general | slider 0–100 | N%
├── Música          | slider 0–100 | N%
├── Efectos (SFX)   | slider 0–100 | N%
├── REINICIAR PROGRESO [solo menú; Danger + icono Datos]
└── ← VOLVER [menú → menú; pausa → opciones pausa]
```

### Datos / Estadísticas

```text
📊 Estadísticas — modal
├── Header: título | ✖
├── Separador
├── Scroll / rejilla [orden fila a fila]
│   ├── Coste por golpe | Prob. de crítico
│   ├── Potencia crítica | Dureza de cubos
│   ├── Recompensa mínima | Recompensa máxima
│   ├── Ganancias | Prob. de Jackpot
│   ├── Premio Jackpot | Prob. gomita dorada
│   └── Prob. romper caramelo | Ver comodines →
└── CERRAR
```

Cada casilla informativa: icono atlas, título Body18, valor Subtitle22 y tooltip título/valor. “Ver comodines” es una StatCard con Button transparente cubriendo la tarjeta, no un botón gel visible.

### Mercado — tres pestañas

```text
MERCADO · DÍA N — modal
├── Header: título | 💰 $saldo | ✖ [avanza día]
├── Separador
├── Tabs: Mejoras | Recetas | Herramientas
├── Contenido desplazable de la tab activa
│   ├── Mejoras: Potencia | Resistencia; Ritmo | Golpe de Suerte; Negociación [centrada]
│   │   └── Cada tarjeta: icono, nombre, Nivel N, stat actual, incremento, MEJORAR $precio
│   ├── Recetas: 20 tarjetas de colección [orden tier; frente cuadrado / reverso datos]
│   │   └── Arte o 🔒 POR DESCUBRIR; reverso nombre + Dureza + $min – $max; acción fija debajo
│   └── Herramientas: 10 tarjetas [cadena; frente / reverso]
│       └── Arte o bloqueo; reverso nombre + Potencia; EN USO / EQUIPAR / $precio / BLOQUEADO debajo
└── Datos | 💾 GUARDAR Y SALIR | ▶ SIGUIENTE DÍA
```

### Resumen / selección de tres comodines

```text
🎉 ¡DÍA #N COMPLETADO! — modal obligatorio
├── Título
├── Panel resumen
│   ├── 📊 RESUMEN DEL DÍA
│   ├── Conseguido: $…
│   ├── Impuesto: $…
│   ├── Ganancia: $… [valor destacado]
│   └── Siguiente objetivo: $…
├── Separador
├── Selecciona 1 comodín para mejorar tu negocio:
└── Tres cartas lado a lado
    ├── Frente: arte común + nombre rareza + 1–5 rombos
    ├── Reverso al tocar: back.svg + velo + título + descripción + ⟳ Toca para volver [scroll]
    └── ELEGIR [bajo cada carta, separado y siempre accesible]
```

### Galería — descubiertos / activos

```text
🃏 Comodines descubiertos / ⓘ Comodines activos — mismo modal
├── Header: título | ✖
├── Separador
├── Leyenda coloreada: Común N · Rara N · Épica N · Legendaria N · Mítico N [solo presentes]
├── Todavía no hay comodines para mostrar. [vacío; sin leyenda]
├── Scroll: miniaturas, cuatro columnas [menos si hay menos de cuatro]
│   └── Arte común + marco rareza + nombre rareza + rombos; sin nombre de carta ni ELEGIR
└── Tooltip de texto al tocar/hover [superpuesto; título de carta + efecto]
```

### Prestigio y Progreso

```text
PRESTIGIO — modal
├── Header: PRESTIGIO | ⭐ saldo Rep. | ✖
├── Separador
├── Mejoras permanentes para todos tus negocios.
└── Scroll: ShopCard premium [2 columnas]
    ├── Maestría | Experiencia
    ├── Buena Fortuna | Buen Proveedor
    └── Ritmo Veloz [centrada]
        └── Icono compartido, nombre, Nivel N, stat permanente, incremento, MEJORAR precio ⭐

PROGRESO — modal
├── Header: PROGRESO | ✖
├── Separador
├── Panel resumen
│   ├── Completa 100 días
│   ├── mejor día / 100 días
│   ├── Barra 0–100 [saturada a 100]
│   └── Cada negocio te acerca a tu próximo récord.
└── Scroll: tres StatCard verticales sin icono
    ├── Negocios iniciados: N
    ├── Gomitas producidas: N
    └── Comodines descubiertos: N / 108
```

### Logros

```text
🏆 Logros — modal
├── Header: título | ✖
├── 🏆 N logros completados [antes de centenario] / N / 121 [después]
├── Separador
├── Tab única: 🏆 TODOS LOS LOGROS / 🤫 Aún no hay logros
│   └── Scroll
│       ├── Header interno con conteo del listado
│       └── Filas
│           ├── Nombre · COMPLETADO / PENDIENTE [sin icono individual]
│           ├── Descripción
│           ├── Barra [solo target > 1]
│           └── Progreso: actual / objetivo [si hay barra]
└── CERRAR
```

Vacío real: “Completa tu primer logro durante la partida.”, sin fila de logro ficticio. Categorías `cat` existen solo en datos. Construcción en lotes de 14 filas/frame, sin indicador de carga específico.

### Resultados, Créditos y Confirmaciones

```text
Resultados — modal
├── NEGOCIO EN QUIEBRA / NEGOCIO FINALIZADO / 🏆 NEGOCIO EXITOSO
├── Separador
├── 📋 Días completados en el negocio: N
├── 💰 Ganancias generadas: $…
├── 🍬 Gomitas producidas: N
├── ⭐ Jackpots conseguidos: N
├── ✨ Gomitas doradas: N
├── Panel premium: Reputación Obtenida: / + … ⭐
└── CONTINUAR → Menú

🎬 ¡CRÉDITOS! — modal
├── ¡Completaste los 100 días del juego!
├── Cuota del día 100: $…
├── 👨‍💻 Desarrollado completamente por JvWyatt
├── ▶ CONTINUAR (NUEVOS RÉCORDS)
└── 🚪 SALIR AL MENÚ → Resultados

Confirmación — componente común, tres instancias
├── Scrim full rect
└── Tarjeta centrada
    ├── Título: REINICIAR PROGRESO / RENUNCIAR… / FINALIZAR… / NUEVA PARTIDA
    ├── Mensaje multilínea
    ├── CANCELAR / CONTINUAR JUGANDO [primero, neutral]
    └── REINICIAR / RENUNCIAR / FINALIZAR / EMPEZAR [segundo, Danger]
```

### Toast, tooltip y Debug

```text
Toast — no bloqueante
└── Superficie con borde oro
    ├── Trofeo atlas 32×32
    └── Logro completado [22] / nombre de logro [18]

Tooltip de carta — no bloqueante
└── Panel ~300 de ancho, altura natural
    └── Nombre de carta + salto de línea + descripción [18]

DEBUG · Testing (temporal) — FoldableContainer
├── Saldo de prestigio
├── Cantidad positiva [LineEdit] | Añadir Prestigio
├── Mensaje de estado
├── Iniciar prueba | Restaurar todo / salir
└── Tabs [overflow con flechas nativas]
    ├── Jugador: receta inicial, herramienta inicial, dinero/prestigio [Establecer, +, −]
    ├── Stats: campos numéricos balance + RUN_STAT_SCALARS [Aplicar, Restaurar]
    ├── Mejoras: selector, Nivel, Resource y parámetros de efecto/precio
    ├── Prestigio: equivalente permanente
    ├── Recetas: selector, Desbloquear, Bloquear, Generar cubo/gomita, HP/recompensas/precio/radio
    ├── Herramientas: selector, Desbloquear, Bloquear, Equipar y probar, potencia/precio
    ├── Gameplay: campos de GameManager, HP vivos, caramelo, Pausar / reanudar
    ├── Eventos RNG: forzar crítico/dorado/Jackpot, Bonus, comodín concreto, rareza/elección
    └── Audio: selector Sonido real, Reproducir, música menú/juego, Detener audio
```

Los OptionButton despliegan PopupMenu nativos; los LineEdit/OptionButton/FoldableContainer no tienen un kit visual propio dedicado en GummyDesignSystem. Debug usa ScrollContainer nativo sin TouchScrollContainer.

## 3. Menú principal — auditoría especial

| Elemento | Construcción actual | Geometría, contenido y estado |
|---|---|---|
| Imagen branding | `assets/ui/branding/icon.png`, PNG512×512, TextureRect, keep aspect centered, ignora input | Caja de 240 de alto, ancho disponible ~604 en base. El arte visible es osito dorado coronado con martillo rojo, **sin wordmark incrustado**. Caja ~18.75% del alto base; imagen no ocupa todo el ancho de caja. |
| Launcher | `assets/ui/branding/icon.jpg` en project.godot | Distinto recurso del PNG de menú. No es un control de pantalla. |
| Fondo | ART `backgrounds/menu.svg`, TextureRect full rect, `stretch_mode=6` keep aspect covered | 720×1600; imagen PNG incrustada + capa negra opacity0.525. Ilustración oscura de osito/corona y martillo, tonos azul verdoso; se recorta según aspecto. |
| Título | Label `TitleLabel`, Theme TitleLabel | “Crazy Gummy”, SkitserCartoon30, aqua pálido; centrado. Texto editable Godot, no parte del PNG. |
| Frase | SubtitleLabel22, autowrap, centrada | Nueve frases, listadas debajo. Cambia al entrar/volver al menú; **no timer de rotación continua**. |
| Continuar | PrimaryButton | Solo si hay active_run; arriba de Jugar, h60, texto ▶ CONTINUAR · DÍA N. No icono externo. |
| Jugar | PrimaryButton | h88, ancho completo; sin icono. Con partida guardada abre confirmación en lugar de reemplazarla inmediatamente. |
| Navegación | Cuatro Button neutrales, GridContainer2 | Orden: Prestigio/Progreso, Logros/Comodines. h88, gap16; ancho~294 en base. Iconos atlas runtime32; posición de icono a izquierda. |
| Ajustes | Button neutral | h52, ancho completo, icono settings32. |
| Versión | Label Body18, esquina inferior derecha | runtime v0.033; el v0.017 serializado es placeholder sustituido. Offsets: izquierda−150, arriba−52, derecha−16, abajo−30. |
| Debug | FoldableContainer | Barra superior x8–92%, y12. Plegado por defecto y activo. No pertenece al branding final. |

**Separaciones:** CenterVBox28 entre branding y botones; TitleVBox12; ButtonsVBox18; grid16/16. Márgenes horizontales8% (57.6 px base); verticales6%. El bloque completo se centra por `alignment=1`; sin scroll de menú. Entrada fade0.4 s.

**Frases exactas:** “Rompe cubos y revela gomitas.”; “Nuevas recetas, gomitas más valiosas.”; “¡Evita el caramelo endurecido!”; “100 días y ni una excusa.”; “100 días de locura gelatinosa.”; “100 días, un dulce desafío.”; “100 días para romper el molde.”; “100 días sin perder el ritmo.”; “100 días y gomitas a lo grande.”

**Tratamiento de estados:** Jugar/Continuar aqua; secundarios violeta; hover aclara la superficie10% y escala101%; pressed oscurece18% y comprime (0.985,0.96); disabled gris `#454057`; focus contorno aqua2/radio24. No selección persistente del botón de navegación. Menú normal no presenta botones disabled por progreso; ocultar Continuar es visibilidad, no disabled.

**Imágenes externas:** fondo, logo PNG, atlas SVG. **Godot:** título, frases, versión, textos, layout, tintes, superficies 9-slice, focus, animación, paneles y confirmaciones. No hay imagen independiente para cada botón.

## 4. Gameplay / HUD — UI fija y feedback temporal

### 4.1 UI fija

Rectángulos base medidos: panel superior (24,32) 672×257; padding18/14, VBox gap10. Barra saldo (42,83)636×42. Tiempo (42,135)312×34; Resistencia (366,135)312×34. Telemetría y179, alto96. Anillo en (284,179)96×96; no está exactamente en x360: herramienta y rate tienen mínimos distintos. Bottom botones (207,1199) y (365,1199),148×56.

| Elemento | Posición / tamaño / rol | Formato e icono reales | Normal / alternativos / animación |
|---|---|---|---|
| Día | Header arriba izquierda, Subtitle22 | `Día N`; sin icono runtime | Bonus añade ` · BONUS`, `modulate=oro`; no cambio de posición. |
| Negocio | Header arriba derecha, Body18 | `Negocio N`, `format_count(days_started)` | Contador de negocios, no del día; cifras grandes compactas. |
| Dinero / meta | Barra ancha h42, label centrado22 | `Saldo $75.0 · Meta $100.0` en ejemplo; **sin emoji dinero runtime** | Texto saldo es run_money; fill usa order_progress, distinto. Track oscuro, fill #47877e. Tooltip “Generado $… · Meta $…”. Incremento dinero pulsa108%. |
| Bonus | Sustituye barra/título anteriores | `BONUS  +$…`; rol BonusValue22, tinta #3b2919 modulada por oro | BonusBar fill blanco modulado #ffd54a, barra llena; excedente del día, no saldo. Confeti y aviso al alcanzar meta. |
| Tiempo | Izquierda recursos,312×34 | `⏱ 42 s`, ceil segundos; Body18 | Fill #845267; barra restante 0–60. ≤10 s: label modulado Color(1,.55,.55), aviso de audio solo al cruzar umbral. No parpadeo ni tween de barra. |
| Resistencia | Derecha recursos,312×34 | `⚡ 74 / 100`, ceil + format_count; Body18 | Fill #38746c, track oscuro; sin estado rojo por umbral propio. Coste por golpe reduce fill. |
| Herramienta | Izquierda telemetría, mínimo144×96 | Ilustración CollectionArt64×64, debajo `5 \| ×1.5`, Body18 | Mismo PNG que tienda; valores finales reales y crítico, compactos. Sin nombre/título. Actualiza al equipar/stats_updated. |
| Racha | Centro telemetría,96×96 | `RACHA`18 y contador22, format_count | Track #514560, fill coral #ff8fa3, anillo exterior7, interior2. Progreso entre hitos, tween0.18s. Ruptura destello rojo. |
| Multiplicador racha | Derecha telemetría debajo Ritmo,Subtitle22 | `🔥 x1.0`; fuego es carácter textual, no PNG | Sube con vuelo desde anillo; baja/reinicio cancela vuelo y actualiza. Glyph puede no verse igual en todos los roles. |
| Ritmo | Derecha telemetría,mínimo200×96, Body18 | `Ritmo · 1.0 cubos/s`, **sin cubo emoji runtime** | Informativo, no barra consumible. |
| Datos | Abajo centro izquierda,148×56 | Atlas `stats`, “Datos” | Neutral, abre Datos y pausa ronda. |
| Pausa | Abajo centro derecha,148×56 | `Ⅱ Pausa`, glifo textual | Neutral, abre Pausa; no Texture2D de pausa. |
| Dureza / HP cubo | Mundo, sobre cada cubo | HardnessBar, **sin número ni texto Dureza**, sin icono | Ancho local radio×2.2, h10; y=−radio−20, x=−radio×1.1; escala del nodo1.5 → ejemplo132×15 con radio40. Fill aqua; cambia inmediatamente por golpe. Sin NameLabel en escena actual. |

**Hitos:** 10/50/100/250/500/1000; después bandas1000. Aro mide progreso al siguiente hito, no un máximo de racha. El contador central se oculta brevemente durante el arranque del multiplicador volante; el Label de multiplicador incluido dentro del anillo permanece oculto en flujo normal.

### 4.2 Feedback temporal y estados de mundo

| Feedback | Archivo / posición / tamaño | Texto, color, comportamiento |
|---|---|---|
| Recompensa normal | FloatingText, cerca del objetivo (±15x,−20y); Label300×50, Subtitle22 escalado | `+$…`, Color(.3,1,.4), escala inicial1.15, duración movimiento0.8s; pop×1.25, fade posterior. |
| Jackpot | Misma escena, alrededor del cubo destruido | `⭐ ¡JACKPOT! ⭐\n+$…`, Color(1,.88,.2), escala1.6, movimiento1.2s. No medidor Jackpot permanente en HUD. |
| Gomita dorada | Mismo FloatingText + oro en modelo existente | `✨ GOMITA DORADA ✨\n⭐ ¡JACKPOT! ⭐\n+$…`; mismos color/escala/duración Jackpot. No icono fijo independiente. |
| Crítico | GummyBlock → Projectile3D → GummyVisual.play_hit | No popup literal “¡CRÍTICO!” ni número de daño en flujo actual. Deformación más fuerte + SFX; partículas de impacto. El comentario de FloatingText no prueba un aviso implementado. |
| Meta cumplida | MilestoneLabel, centro x6–94%,y50%, offsets−80/+20; Title30 | `🎯 ¡META CUMPLIDA!  BONUS`; modulate oro; escala.85→1.1→1; fade tras1.3s. |
| Hito de racha | Mismo MilestoneLabel | `🔥` + frase aleatoria: ¡DULCE RACHA!, ¡BUEN IMPACTO!, ¡GOMITAS A LO GRANDE!, ¿TÚ DUERMES?, ¡DEJA ALGO PARA MAÑANA!, ¡LOCURA GELATINOSA! Escala.8→1.15→1, fade tras1.2s. |
| Multiplicador volante | MultiplierFlyLabel140×80,Title30 | `x…`, sale del centro del anillo y vuela hacia valor derecho. No asset externo. |
| Logro | Toast superior CanvasLayer10,672×92 | Trofeo atlas32, “Logro completado”22, nombre18; cola, sin descripción del objetivo en toast. |
| Sin resistencia | SwipeController → FloatingText, posición golpe−30y | `¡⚡ SIN RESISTENCIA!`, Color(1,.4,.2), escala1.2, movimiento.6s; cooldown avisos.5s. |
| Caramelo golpeado | FloatingText en obstáculo | `¡CARAMELO ENDURECIDO!\n−penalización ⚡` (código usa guion `-`), Color(.75,.3,.3), escala1.2,.6s. Rompe racha. |
| Caramelo protegido | FloatingText | `🛡️ CARAMELO BLOQUEADO`, Color(.3,.8,1),1.2,.6s. Protección de coste no implica conservar racha. |
| Caramelo roto | FloatingText | `💥 CARAMELO ENDURECIDO\nROTO`, Color(.6,.7,.8),1.2,.6s; fragmentos y polvo existentes. |
| Confeti Bonus | UiTheme.golden_confetti, detrás mundo, no sobre paneles | 72 rectángulos4×8 generados; lifetime3.2s, emisión continua hasta finalizar día. |
| Trazo | SwipeController/Line2D | Estela temporal, lifetime.2s; consume input solo si UI no lo gestionó. Véase geometría de escena en §18. |

No hay barra aparte de Bonus, contador Jackpot fijo, gummy dorada fija, barra horizontal de racha activa ni tarjeta de herramienta en el HUD inferior. Los elementos fijos y temporales anteriores agotan los productores UI encontrados en el gameplay actual.

## 5. Inventario completo de componentes reutilizables

| Componente | Archivo / origen | Uso | Tamaño / geometría | Estados y visual actual |
|---|---|---|---|---|
| Button neutral | Theme + GummyDesignSystem | Menú secundarios, cierres, Datos/Pausa, Volver, Guardar | Padding24x10; h48–88 por instancia | Normal violeta, hover claro, pressed oscuro, disabled gris, focus aqua. |
| PrimaryButton | Mismo Theme, gel_surface.svg | Jugar, Continuar, Siguiente día, Elegir, compras temporales/colección | h48/56/60/88 | Aqua; normal/hover/pressed/hover_pressed/disabled/focus. |
| PremiumButton | Mismo Theme | Compra prestigio | h48 | Oro, tinta marrón; disabled igual a otras familias. |
| DangerButton | Mismo Theme | Reset, Salir, aceptar confirmaciones | h48/52/54/56 | Burdeos; resto estados compartidos. |
| Button transparente | StatsModal.gd `_add_cards_tile` | Ver comodines | Cubre StatCard≥100h | normal/hover/pressed/focus StyleBoxEmpty. Conserva contenido de tarjeta; no highlight gel. |
| Tabs | TabContainer/TabBar, Theme | Mercado, Logros, Debug | Padding18x14/r14; texto18; altura según fuente | Selected verde oscuro/borde aqua; unselected violeta/borde gris; hover/focus/disabled definidos, no superficie gel. |
| PanelContainer | Theme | HUD y superficies genéricas | r22,pad18x14,b2,sombra5 | Panel oscuro, reflejo añadido en HUD. |
| ModalPanel | Theme + ContentSizedModal | Todas tarjetas modales | r28,pad24,b2,sombra12 | Scrim común, pop-in; tamaño contenido. |
| Card | Theme | ShopCard temporal, filas logros, marco base cartas | r20,pad18x16,b2,sombra5 | Row oscuro; borde variable en logros/rarezas. |
| CompactCard | Theme | Colección fallback | r16,pad10x6,b2,sombra4 | Misma estructura que IllustratedCard, otro fondo. |
| IllustratedCard | Theme | Colecciones con PNG | r16,pad10x6,b2,sombra4 | Fondo azul#1b3152; bordes según estado. |
| StatPanel | Theme | StatCard | r18,pad18x16,b2,sombra3 | Panel oscuro. No variante colored_value aunque setup reciba color. |
| PremiumPanel | Theme | ShopCard prestigio, reputación resultados | r24,pad18x16,b2,sombra5 | Fondo#32283d; borde oro darkened.25. |
| SummaryPanel | Theme | Resumen selección y milestone Progreso | r16,pad16x12,b2,sombra2 | Verde oscuro/borde aqua darkened.4. |
| ToastPanel | Theme | Achievement toast | r22,pad18x14,b2,sombra10 | Fondo#30263e,borde oro. |
| TooltipPanel | Theme | CardTooltip | r14,pad12x8,b2,sombra6 | Fondo BG,borde aqua darkened.3. |
| ShopCard | SU `components/ShopCard.tscn`; UI `ShopCard.gd` | Cinco temporales + cinco permanentes | Mínimo224h, ancho del grid min240, botón48; gap4 | Icono atlas, nombre22,nivel18,stat22,efecto18,acción. Comprable/insuficiente; nivel ilimitado sin MAX. Premium por variantes panel/botón. |
| CollectionCard | SU `components/CollectionCard.tscn`; UI `CollectionCard.gd` |20 recetas/10 herramientas | Min180w; cara cuadrada w−20; total aproximado w+44, botón48 y gap4 | Front/back; locked, discovered sin dinero, buyable, owned, equipped; borde cambia. Acción permanece debajo. |
| StatCard | SU `components/StatCard.tscn`; UI `StatCard.gd` |11 stats, acceso galería,3 stats progreso |≥100h; header icon holder40×32, gap8; value22 elipsis | Solo lectura; tooltip nativo. Sin icono en Progreso. |
| CardFlipWidget | UI `CardFlipWidget.gd`; sin escena propia | Selección y galería | Ancho elección≤220, galería128; fórmula §12 | PICK/front/back; THUMBNAIL/front/tooltip; DETAIL codificado pero no usado. Rarezas5; ELEGIR externo. |
| CardTooltip | SU `components/CardTooltip.tscn`; UI `CardTooltip.gd` | Hover/toque galería | Preferido300w; margen pantalla12; gap10; altura natural | Oculto/visible; timer3s para toque. Sin close button/scroll. |
| SettingsSection | SU `SettingsSection.tscn`; UI `SettingsSection.gd` | Ajustes menú y pausa | Tres filas56h; separación16; labels160,porcentaje52 | Valores0–100,step1; sync al abrir, persistencia audio. |
| ConfirmDialog | SU `ConfirmDialog.tscn`; UI `ConfirmDialog.gd` | Reset/renuncia-finalizar/nueva partida | x6–94%,natural; acciones52/54, gap14 | Cancelación/aceptación; siempre mismo Danger en aceptar. Tres instancias. |
| Fila logro | UI `AchievementsModal.gd::_make_row` |121 definiciones | Natural por texto; pad18x16; gap4, entre filas8 | Pendiente/completado; counter con barra14/flags sin barra; sin icono propio. |
| StreakRing | UI `StreakRing.gd` + HUD |Racha |96×96; grosor7/2 escena | Progreso interpolado, reset/destello; dibujo custom. |
| ProgressBar y variantes | Theme | Dinero/Bonus/tiempo/resistencia/dureza/progreso/logros | Altos10local/14/18/34/42 | Fill y track; saturado/vacío/urgente/Bonus. StreakBar existe como estilo, no control activo. |
| HSlider | Theme + slider_thumb.svg | Audio | Target56h, thumb32×32,track delgado | normal/highlight/disabled thumb usa mismo asset; drag, porcentaje. |
| VScrollBar | Theme | Listas y reversos | Ancho observado~8; radio5 | Grabber normal/highlight/pressed **mismo acabado**. Track oscuro. |
| HSeparator | Theme | Modales | Línea2px, color BORDER | Estático. |
| GummySurface | UI `GummySurface.gd` | Modales, cards,HUD,toast,logros | Reflejo línea/círculos, no input/process | Decoración estática, no asset de textura. |
| ResponsiveGrid | UI `ResponsiveGrid.gd` | Tiendas,Datos,galería | Parámetros §16 | Reflow, tamaño uniforme opcional, huérfanos centrados. No look propio. |
| TouchScrollContainer | UI `TouchScrollContainer.gd` | Listas, reversos comodín | Slop8,tolerancia salida32 | Tap/drag; evita compra al arrastrar; no inercia propia. |
| ContentSizedModal | UI `ContentSizedModal.gd` | Paneles | Máximo88% seguro, mínimo96 | Centrado,reajuste por tamaño/contenido; sin look propio. |
| SafeAreaLayout | UI `SafeAreaLayout.gd` + Main targets | HUD,menú,modales declarados | Insets móvil convertidos a viewport | Reajuste sin acumulación; dos omisiones descritas §16. |
| FloatingText | `src/game/effects/floating_text.tscn`; script game | Feedback económico/obstáculo |Label300×50; escala por evento |Pop,movimiento,fade; texto/colors por emisor. |
| Confeti | UiTheme.gd |Selección/Bonus |Partículas generadas |Ráfaga/lluvia persistente; no textura externa necesaria. |
| Contador/label numérico | UiTheme formatos + Theme roles |Toda UI |18/22/30 según rol |Cifras compactas; no atlas de dígitos ni imagen contador. |
| Rareza/rombos | CardFlipWidget + CardDatabase |Cartas y leyenda |Body18; fila inferior54h |1–5 rombos,5 colores; texto y borde Godot, sin chips independientes. |
| Bloqueo colección | CollectionCard.tscn |Colecciones |Cara full rect; badge margen8 |Velo opaco + 🔒 / POR DESCUBRIR; no asset propio. |
| Debug controles | SU/UI `debug/PrestigeDebugPanel.*` |Testing temporal |Button/OptionButton/LineEdit48; tab área440 |Nativos/heredados; mensaje válido/error; plegado/expandido; popup de opciones. |

**No encontrados en flujo comercial actual:** CheckBox, toggle/switch de ajustes, chip comprable, badge numérico de notificación, tooltip con botones, popup detalle de carta ampliada, barra vertical de recurso, inventario/drag-and-drop de items. La documentación de assets no debe inventarlos. Selected de tabs, equipped de herramienta y purchased/owned de colección son estados distintos.

## 6. Botones — estilos reales, geometría y estados

### 6.1 Cuántos estilos hay

**Cuatro familias gel reutilizables:** Button, PrimaryButton, PremiumButton, DangerButton. Secundario, Neutral, Pequeño y Cerrar son **la misma familia Button** con distintas medidas/textos. La casilla transparente Ver comodines es una quinta presentación especial (StyleBoxEmpty), no una quinta familia gel. Tabs activo/inactivo son dos estados de StyleBoxFlat, no botones gel. OptionButton de Debug hereda comportamiento/apariencia del motor y parte del Theme; no añade una familia diseñada.

| Clasificación solicitada | Tipo técnico | Usos / alturas mínimas | Normal / texto |
|---|---|---|---|
| Principal | PrimaryButton |JUGAR88; menú Continuar60; Pausa/ELEGIR/Siguiente día/Resultados56; Créditos60; comprar48 |Aqua#7ce8d5/tinta#14312f |
| Secundario | Button |Prestigio/Progreso/Logros/Comodines88; Ajustes52; Volver52 |Violeta#605779; normal texto Body#f1eaf9 |
| Premium | PremiumButton |MEJORAR prestigio48 |Oro#ffd54a/tinta#3b2919 |
| Peligro | DangerButton |Salir Pausa48; salir Créditos52; reset56; aceptar54 |Burdeos#934559/perla#f8f2ff |
| Neutral | Button |Datos/Pausa56; Guardar48/56; CERRAR52 |Igual Secundario |
| Pequeño | Button o Primary según función |Compras48,acciones Debug48 |No existe variante SmallButton |
| Cerrar | Button |✖ mínimo56×56 |No asset X; glyph. Runtime ancho puede ser71 por texto+padding, alto106 en header galería envuelto. |
| Tab activo | TabBar/TabContainer tab_selected |~50h,padding18x14,texto18 |#345651,borde aqua |
| Tab inactivo |tab_unselected |Misma medida |PANEL#211f36,borde#655c83 |

### 6.2 Detalle común

- Superficie: `ART/buttons/gel_surface.svg`, **96×48**, StyleBoxTexture con márgenes de corte **26/20/26/20**, contenido **24/10/24/10**. No NinePatchRect. Radio16 dibujado en el SVG fuente; escalado 9-slice conserva su acabado, no es un radio28 de código. Sombra incrustada: rect x4,y7,w88,h40,r16,#10101e/alpha.65; cara x4,y3 con stroke blanco2/alpha.55; reflejos incluidos. No sombra separada por instancia de botón normal.
- Fuente Body Roboto18,peso400,NotoEmoji fallback; outline0,line_spacing2; icono Button `icon_max_width=32`, separación icono/texto10.
- Hover: gel(normal.lightened(.10)); pressed y hover_pressed: gel(normal.darkened(.18)); disabled gel#454057 + texto#c1b6d2. No variante warning/success de botón.
- Focus: StyleBoxFlat sin centro, contorno2 aqua,radio24, sin sombra. Microanimación común §18.
- Texto neutral normal es **#f1eaf9** porque TypographyTheme aplica Body después de GummyDesignSystem; hover/pressed neutrales conservan #f8f2ff. Primary/Danger/Premium preservan sus colores definidos por familia.
- Acciones verticales de ConfirmDialog: cancelar antes que aceptar, pese al nombre técnico `ButtonsHBox`. En realidad es VBoxContainer.
- Las compras no usan un check de “purchased” encima del botón: texto DISPONIBLE/EN USO/BLOQUEADO y disabled son la señal visible. Prestigio/Mejoras no tienen MAX ni nivel máximo actual.

## 7. Barras e indicadores

Track común runtime: fondo#141323,borde#655c83,2px,radio12,sin sombra. Fill común:1px de borde del propio color lightened(.2),radio10. Color nominal no equivale al color final en pantalla si el nodo está modulado o el fondo se ve a través del scrim.

| Barra / indicador | Dimensiones/orientación | Track / fill | Texto/icono | Comportamiento/animación |
|---|---|---|---|---|
| Dinero/meta MoneyBar |Horizontal636×42 base |Común / #47877e |Label22 centrado Saldo/Meta; tooltip |Value=order_progress,max=order_target; texto saldo run_money; sin tween de fill. |
| BonusBar |Mismo control y geometría |Común modulado oro / blanco modulado oro |BONUS +$…,tinta marrón modulada oro |Permanece llena; pulso texto al aumentar saldo. No segunda barra. |
| Tiempo TimeBar |Horizontal312×34 |Común / #845267 |⏱ Ns18 |Se vacía durante60s; urgencia≤10 solo color Label. |
| Resistencia EnergyBar |Horizontal312×34 |Común / #38746c |⚡ actual/máximo18 |Valorclamp; máximo de stats; sin animación dedicada. |
| Dureza HardnessBar |Horizontal radio×2.2 local,h10 |Común / #7ce8d5 |Sin texto ni icono |Sigue cubo; resta HP instantáneo. Tamaño real escalado, ejemplo132×15. |
| Progreso mejor día |Horizontal ancho interior,h18 |Común / #91e8b8 |Arriba N/100 días;sin porcentaje en barra |Satura100; el texto puede superar100; sin tween. |
| Logro counter |Horizontal ancho fila,h14 |Común / #91e8b8 |Debajo Progreso: actual/target |Solo target>1; min(progress,target);sin tween. Flags no barra. |
| Racha StreakRing |Circular96×96 |Track#514560 / coral#ff8fa3 |RACHA18/contador22 |Desde12h,sentido horario;Tween.18s;destello ruptura. Grosor7, interior2, reflejo1.5. |
| StreakBar |Estilo horizontal definido, no instancia activa |Común / coral |— |No incluir como HUD existente; mostrar solo si se documenta repertorio de Theme. |
| Sliders audio |Horizontales,target56h;ancho320 base |Track BG,bordeBORDER,r6;área aqua |Label nombre18 + porcentaje18;thumb32×32SVG |0–100,step1;drag/keyboard nativo;sin tween. |
| Scrollbar vertical |Vertical,~8 de ancho visible |BG / AQUA.darkened(.3),r5 |Sin texto/icono propio de recurso |Longitud proporcional al viewport/contenido;highlight/pressed mismo grabber. |
| Leyenda rarezas |Textual,h≥24 |No barra |Rareza+cantidad,BodyRichText18 |Solo rarezas presentes;color CardDatabase. |
| Nivel / saldo / contador |Label |No track/fill |Nivel exacto,precioscompactos |Pulso stat compra; saldo no es badge imagen. |

## 8. Iconografía completa

### 8.1 Atlas funcional existente

`ART/icons/symbols.svg`:768×64, doce celdas64×64; `GummyIcons.texture()` crea AtlasTexture con región `Rect2(index*64,0,64,64)`. Botones lo presentan hasta32px; icon-labels reemplazados32×32. Gradiente SVG#f0fff9→#8aead6→#439b99,contorno#e7fff7,detalles#305263 y otros del propio atlas. Es arte funcional activo, **no emoji**, aunque la API reciba un emoji que después elimina.

| Celda / key | Significado visual | Dónde se usa realmente | Estado de asset |
|---|---|---|---|
|0 `prestige` |Estrella |Menú Prestigio; Golpe de Suerte/Buena Fortuna; Prob. Jackpot/Premio Jackpot/Prob. dorada |SVG actual; un mismo símbolo para suerte y reputación. |
|1 `progress` |Panel con gráfico |Menú Progreso; fallback StatCard Prob. romper caramelo |SVG actual; caramelo recibe fallback genérico, no icono de caramelo. |
|2 `achievement` |Trofeo |Menú Logros y toast |SVG actual; no se dibuja por logro en filas. |
|3 `card` |Carta con rombo |Menú Comodines; tile Ver comodines |SVG actual. |
|4 `settings` |Engranaje |Menú Ajustes |SVG actual; Pausa usa emoji⚙️ en texto. |
|5 `stats` |Barras/gráfico |Datos HUD/Mercado; Reset menú |SVG actual; reset **no usa flecha circular propia**. |
|6 `power` |Rayo |Potencia/Maestría; Prob. crítico/Potencia crítica |SVG actual; crítico comparte potencia. |
|7 `energy` |Escudo/check |Resistencia/Experiencia; Coste por golpe |SVG actual; HUD energía usa⚡ en texto. |
|8 `rate` |Cubo con líneas de velocidad |Ritmo/Ritmo Veloz |SVG actual; texto HUD Ritmo sin icono. |
|9 `recipe` |Placa/caramelo estilizado |Dureza de cubos; fallback recetas |SVG actual. No son las veinte ilustraciones. |
|10 `money` |Billete/moneda |Negociación/Buen Proveedor; Recompensa mínima/máxima/Ganancias |SVG actual; header saldo utiliza emoji💰. |
|11 `lock` |Candado |Disponible en helper; **sin consumidor visible comprobado** |SVG reservado; bloqueo colección usa🔒emoji. |

El atlas `tools.svg` posee10 iconos de herramienta pero es fallback de CollectionArt: **excluido del inventario de iconos funcionales solicitados**, al igual que los30PNG y modelos3D. El HUD usa esos PNG, no un icono funcional nuevo.

### 8.2 Glifos/emoji visibles y necesidades funcionales

Todas las entradas siguientes se dibujan como texto Godot con fuentes/fallback; no tienen archivo por icono. Tamaño habitual18 en buttons/body,22 en subtítulos,30 en titles; el escalado de FloatingText aumenta tamaño efectivo. “Candidato definitivo” significa que convertir ese símbolo en un asset consistente cubriría un uso ya existente, **sin añadir un control**.

| Grupo / significado | Actual / ruta fuente | Dónde aparece | Asset final requerido / posibilidad de reutilización |
|---|---|---|---|
|Jugar/continuar/avanzar |▶,MainMenu/HUD/Mercado/Créditos |Continuar y Siguiente día; JUGAR no tiene símbolo |Candidato play/continue único; no tres iconos. |
|Volver |←,MainMenu/HUD |Volver de ajustes |Candidato flecha atrás. |
|Cerrar |✖,escenas modales |X de7 modales de lectura/tienda |Candidato close; glifo actual. |
|Pausa |Ⅱ runtime HUD,⏸ título pausa |Botón Pausa y título |Candidato pause único; variantes textuales actuales. |
|Salir/finalizar |🚪,HUD/Créditos |Acción salir |Candidato exit único. |
|Guardar |💾,HUD/Mercado |Guardar y salir |Candidato save. No toast “guardado” visual implementado. |
|Ajustes |⚙️,HUD |Ajustes en pausa |Puede reutilizar settings SVG actual. |
|Información |ⓘ,CardsModal |Header Comodines activos |Candidato info; título Datos usa📊,noⓘ. |
|Datos/resumen |📊,StatsModal/CardSelection |Títulos Estadísticas y Resumen del día |Reutilizar stats SVG. |
|Reputación/Jackpot |⭐,Prestigio/Resultados/GummyBlock |Saldo,precio,reputación,Jackpot |Reutilizar estrella prestige; usos diferenciados por texto. No moneda premium adicional. |
|Dinero/precio |💰 y $,Mercado/Resultados/HUD |Saldo tienda/resultados; precios con$ |Reutilizar money SVG; `$` es unidad tipográfica, no un asset aparte. |
|Tiempo |⏱,HUD |Barra tiempo |Candidato timer; no SVG activo. |
|Resistencia/penalización |⚡,HUD/SwipeController |Barra resistencia,falta recurso,penalización caramelo |Puede compartir family energía; actualmente rayo textual y escudo atlas no iguales. |
|Racha/multiplicador |🔥,HUD |Multiplicador derecho y banners |Candidato streak/fire. |
|Meta/Bonus |🎯,HUD |Aviso META CUMPLIDA |Candidato goal; Bonus permanente solo texto/oro. |
|Gomita/producción |🍬,Resultados |Gomitas producidas |Candidato gummy/production funcional genérico, no ilustraciones receta. |
|Dorada/brillo |✨,Resultados/GummyBlock |Gomitas doradas,feedback dorada |Candidato sparkle/golden. No gummy21 adicional. |
|Día/registro |📋,HUD pausa/Resultados |Día en pausa,días completados |Candidato day/clipboard. HUD día fijo sin icono. |
|Logro/victoria |🏆,Achievements/Results |Título,resumen,tab,resultado exitoso |Reutilizar trophy SVG del toast/menú. |
|Bloqueo |🔒,CollectionCard |POR DESCUBRIR |Reutilizar lock SVG existente. Estado locked mismo símbolo. |
|Comodín |🃏,CardsModal y fallback CardDatabase |Header galería histórica; fallback de carta |Reutilizar card SVG; 108 Resources no requieren108iconos. |
|Rareza |◆,CardFlipWidget |1–5rombos bajo etiqueta |Glyph generado; candidato diamond único, no5assets. |
|Voltear |⟳,CardFlipWidget |Toca para volver en reverso |Candidato flip/reverse; reset hoy no usa este símbolo. |
|Impacto/romper |💥,SwipeController |Caramelo roto |Candidato impact/break; crítico UI de Datos ya usa power atlas. |
|Protección |🛡️,SwipeController |Caramelo bloqueado por comodín |Reutilizar escudo energy si se quiere consistencia semántica. |
|Celebración |🎉,CardSelection |Día completado |Candidato celebration; confeti generado puede cubrir la familia visual. |
|Créditos |🎬,CreditsModal |Título créditos |Candidato credits/clapper. |
|Autor/desarrollador |👨‍💻,CreditsModal |Línea autor |Candidato developer, si se conserva el pictograma actual. |
|Vacío oculto logros |🤫,AchievementsModal |Aún no hay logros |Candidato hidden/empty; una sola variante, no iconos por categoría. |
|Acceso dirección |→,StatsModal |Valor tile Ver comodines |Candidato arrow-right; puede ser espejo de back si familia lo permite. |
|Debug desplegar/overflow/opción |Chevrons/flechas nativos,FoldableContainer/TabBar/OptionButton |Debug |No pedir arte comercial nuevo por testing. Registrar como controles nativos actuales. |
|Debug sumar/restar |+ / −,texto |Fondos Debug |Tipográficos; excluidos de assets a diseñar. |

**No existen actualmente iconos de audio general/música/SFX en SettingsSection:** son etiquetas de texto y sliders. Tampoco hay iconos individuales de éxito/check para logros completados, shopping cart para comprar, progreso por categoría, ni121emblemas. Para esos estados la necesidad real es superficie/texto/borde, no inventar un icono.

### 8.3 Íconos de datos sustituidos antes de dibujarse

`ShopCard.setup` y `StatCard.setup` llaman `replace_label()`: eliminan emoji y añaden TextureRect. Por eso **no se deben contar como assets activos independientes** 🍀,💥 de Potencia,🧤,📦,🚀,🎰,🥇,📈,📉,💵,🪨,🧊 pasados en esos métodos. Ejemplos reales: Premio Jackpot usa estrella porque el título contiene Jackpot; Prob. romper caramelo cae a progress; Dureza usa recipe; Recompensa min/max usan money. Los `icon` de DEFINITIONS de logros tampoco se consumen en sus filas.

### ICONOS DEFINITIVOS A DISEÑAR / CONSOLIDAR — lista única

La lista es un **mapa de entrega futura**, no una orden de sustituir SVG ya presentes. “Existente” puede reutilizarse; “sin asset independiente” está hoy resuelto por glyph/emoji. No incluye arte de recetas/herramientas/modelos ni controles Debug.

| # | Identidad única | Cobertura | Situación |
|---:|---|---|---|
|1 |Continuar / play |Continuar y siguiente día |Glyph▶ |
|2 |Volver / flecha izquierda |Ajustes |Glyph← |
|3 |Avanzar / flecha derecha |Ver comodines |Glyph→ |
|4 |Cerrar |X modales |Glyph✖ |
|5 |Pausa |Botón/título |GlyphⅡ/⏸ |
|6 |Salir |Pausa/créditos |Emoji🚪 |
|7 |Guardar |Guardar y salir |Emoji💾 |
|8 |Ajustes |Menú/pausa |Atlas settings existente |
|9 |Información |Comodines activos |Glyphⓘ |
|10 |Datos / resumen |Datos/reset actual/resumen |Atlas stats existente |
|11 |Progreso |Menú/fallback stat |Atlas progress existente |
|12 |Logro / trofeo / victoria |Menú/lista/toast/resultado |Atlas achievement existente |
|13 |Comodín / carta |Menú/tile/galería |Atlas card existente |
|14 |Dinero / ganancias / recompensa |Economía y Negociación |Atlas money existente |
|15 |Reputación / suerte / Jackpot |Saldo/precio/suerte/premio |Atlas prestige existente |
|16 |Potencia / crítico |Potencia/Maestría y stats críticos |Atlas power existente |
|17 |Resistencia / coste / protección |Resistencia/Experiencia/coste/escudo |Atlas energy existente;⚡/🛡️textuales |
|18 |Ritmo |Ritmo/Ritmo Veloz |Atlas rate existente |
|19 |Receta / dureza |Dureza/fallback |Atlas recipe existente |
|20 |Bloqueado |Colección |Atlas lock existente, hoy🔒 |
|21 |Tiempo |HUD |Emoji⏱ |
|22 |Racha |HUD y avisos |Emoji🔥 |
|23 |Meta cumplida / Bonus |Banner |Emoji🎯 |
|24 |Gomita producida |Resultados |Emoji🍬 |
|25 |Dorada / brillo |Feedback/resultados |Emoji✨ |
|26 |Día / registro |Pausa/resultados |Emoji📋 |
|27 |Rareza / rombo |1–5 marcas |Glyph◆ |
|28 |Voltear carta |Reverso |Glyph⟳ |
|29 |Impacto / rotura |Caramelo roto |Emoji💥 |
|30 |Celebración |Día completado |Emoji🎉 |
|31 |Créditos |Título |Emoji🎬 |
|32 |Autor / desarrollador |Créditos |Emoji👨‍💻 |
|33 |Vacío / oculto |Logros sin desbloqueos |Emoji🤫 |

**33 identidades mínimas sin duplicados en esta clasificación semántica**, doce con celda de atlas existente. Separar monedas/suerte o protección/resistencia en diseños distintos sería una decisión futura; no es necesario para reconstruir la UI actual. Reset carece de símbolo propio actual: comparte Datos; no se ha inventado un icono reset adicional. Caramelo tampoco tiene icono específico en Datos: se registra la colisión semántica en §22.

## 9. Las cinco mejoras temporales

Fuentes: `data/run_upgrades/<id>.tres`, orden de `data/catalogs/game_catalog.tres`, `RunUpgradeModal._upgrade_effect_text`, `ShopCard.update_current_stat`, `StatsManager.get_run_upgrade_cost` y `data/config/game_balance.tres`.

| Orden / nombre / ID | Icono Resource → **visible** | Stat y valor inicial sin bonus | Incremento mostrado | Precio / botón / estado |
|---|---|---|---|---|
|1 Potencia / damage |💥 → atlas power/rayo |Potencia final:5.0 con Puños iniciales |+1.0 Potencia al inicio; normalmente+5.0% Potencia. Bajo10 aplica mínimo plano1 si mayor que porcentaje |Nivel0;MEJORAR $3.0; Primary48; activo con dinero≥coste |
|2 Resistencia / energy_max |⚡ → atlas energy/escudo |Resistencia:100.0 |+5.0% Resistencia |Mismos nivel/precio/botón |
|3 Ritmo / launch_rate |🚀 → atlas rate/cubo veloz |Ritmo:1.0 cubos/s |+5.0% Ritmo |Mismos |
|4 Golpe de Suerte / luck |🍀 → atlas prestige/estrella |Jackpot:1.0% |+0.1% Jackpot, **puntos porcentuales**, no+0.1% relativo |Mismos |
|5 Negociación / money |💰 → atlas money/billete |Ganancias:x1.0 |+5.0% Ganancias |Mismos |

Los valores iniciales anteriores **no son constantes visuales**: se actualizan con herramienta, cartas, mejoras y prestigio. La tarjeta muestra el valor final actual, no solo aporte de su nivel. `Nivel N` exacto, sin abreviar; stat y dinero compactos con máximo1decimal. Precios reales: `snappedf(3 * 1.5^nivel * card_upgrade_price_multiplier, .01)`; UI renderiza$3.0,$4.5,$6.8… bajo valores base. Toda compra aumenta nivel; no estado purchased terminal. Disabled únicamente por saldo insuficiente; acción conservando precio. Pulse de stat al comprar.

**¿Icono propio definitivo por mejora?** Ya hay cinco símbolos funcionales distintos y suficientes: potencia, resistencia, ritmo, suerte y negociación. La familia mínima son **cinco identidades compartidas de stat**, no cinco ilustraciones adicionales. Reutilizarlas en Datos y Prestigio mantiene el significado; si se desea arte único por mejora es una decisión pendiente, no una necesidad del funcionamiento actual. Ninguna mejora presenta ilustración externa exclusiva, marco de rareza ni moneda especial.

## 10. Las cinco mejoras permanentes / Prestigio

Fuentes: `data/prestige/<id>.tres`, `PrestigeShopModal.gd`, `StatsManager.get_permanent_stat`, `get_prestige_upgrade_cost`.

| Orden / nombre / ID | Emoji Resource → **visible** | Stat permanente inicial | Incremento mostrado | Precio inicial / botón |
|---|---|---|---|---|
|1 Maestría / experience |⚔️ → power |Potencia:5.0 |+10.0% Potencia |MEJORAR 1.0 ⭐ |
|2 Experiencia / expert_hand |🧤 → energy |Resistencia:100.0 |+10.0% Resistencia |MEJORAR 1.0 ⭐ |
|3 Buena Fortuna / good_fortune |⭐ → prestige |Jackpot:1.0% |+1.0% Jackpot [p.p.] |MEJORAR 1.0 ⭐ |
|4 Buen Proveedor / good_provider |📦 → money |Ganancias:x1.0 |+10.0% Ganancias |MEJORAR 1.0 ⭐ |
|5 Ritmo Veloz / launch_speed |🚀 → rate |Ritmo:1.0 cubos/s |+10.0% Ritmo |MEJORAR 1.0 ⭐ |

Todos nivel0 inicial, infinitos; precio `snappedf(1 * 1.5^nivel, .01)` con balance actual. El saldo header es `⭐ … Rep.`. Disabled por insuficiente reputación, no bloqueo por día. Valores consultan solo base+niveles permanentes, no herramienta/cartas del último negocio. No botón “prestigiar”, sacrificio de run o reset voluntario.

**Reutilizado de temporales:** ShopCard completo, layout, tamaños, cinco iconos, fuente, texto Nivel/stat/incremento, lógica visual enabled/disabled y pulso. **Identidad diferenciada ya existente:** PremiumPanel #32283d con borde oro, PremiumButton oro, unidad⭐ y cabecera reputación. No cinco iconos nuevos permanentes. La lámina debe mostrar las cinco correspondencias y la variante premium, no inventar diez familias independientes.

## 11. Logros — estructura y familia mínima de assets

**121 definiciones** en `src/services/achievement_manager.gd`; campos `icon` y `cat` no implican que se dibujen. `_make_row()` no utiliza `def.icon`. La fila superior es una sola Label: nombre + ` · COMPLETADO` o ` · PENDIENTE`, CardTitle 22/autowrap; la descripción usa CaptionLabel 18, sin color de categoría. `ProgressBar` h14 y “Progreso: …” 18 aparecen únicamente cuando `get_progress().target > 1`. El contador usa formato de AchievementManager, con cifras compactas cuando son grandes.

| Estado | Superficie / borde | Texto / barra | Cuándo es visible |
|---|---|---|---|
|Pendiente |Card #2d2945 / borde #655c83 |Nombre modulado DIM #c1b6d2; descripción Body; barra parcial si counter |Solo después de desbloquear centenario |
|Completado |Misma Card, borde SUCCESS #91e8b8 |Nombre sin modulación DIM; COMPLETADO; counter llena |Antes y después de centenario |
|Flag o target≤1 |Mismo panel |Título/estado+descripción,sin contador/barra |Según filtro anterior |
|Vacío |Fila placeholder |Completa tu primer logro durante la partida. |Sin logros desbloqueados; header/tab🤫Aún no hay logros |
|Lista completa |Tab única y filas |Resumen N/121; header TODOS LOS LOGROS (N/listado) |Con centenario |
|Lista previa |Tab única |Resumen N logros; listado solo de N completados |Antes de centenario |

No hay categorías visuales, medallas por nivel, premios monetarios, iconos por logro ni acciones Reclamar. Se crean 14 filas/frame, respetando el orden de DEFINITIONS. El texto “TODOS LOS LOGROS” también titula la lista filtrada de completados, lo que puede resultar ambiguo antes del centenario.

**Toast:** trofeo atlas compartido 32×32 a la izquierda, título “Logro completado” 22 y únicamente nombre de logro 18; ToastPanel con borde oro. No usa el icono ni descripción del logro. Cola sin pisar avisos anteriores; fondo de pantalla no se oscurece por toast.

**Familia mínima para la lámina:** (1) trofeo compartido; (2) fila pendiente; (3) fila completada; (4) barra vacía/parcial/completa de counter; (5) fila flag sin barra; (6) empty state; (7) toast; (8) listado de ejemplo. **No 121 iconos**. Todas esas superficies ya tienen representación Godot; su futuro asset puede ser especificación de componente, no necesariamente PNG.

## 12. Comodines — frontera entre arte y UI

No se rediseñan las cartas. Catálogo de 108, con 5 rarezas; mismo frente/dorso compartido para todas. Textos y colores vienen de CardDatabase, no están horneados en el arte.

| Parte | Propietario actual | Ruta / detalle |
|---|---|---|
|Ilustración frontal |Asset externo |ART `cards/front.svg`, 352×512, contiene JPEG incrustados; cubo aqua sobre fondo oscuro con corona decorativa. |
|Dorso ilustrado |Asset externo |ART `cards/back.svg`, 352×512; presentado detrás de textos en selección. |
|Marco exterior |UI Godot |StyleBoxFlat derivado de Card; borde 2px, color rareza; radio20 heredado; padding interior total8/lado (frame2 + aire6). |
|Fondo/sombra por rareza |UI Godot |Fondo ROW lerp hacia color rareza por `.04+rank*.02`, rank 0–4. Sombra color rareza alpha `.10+rank*.04`, tamaño `4+rank`. |
|Etiqueta rareza |UI Godot |Label Body18, color `rareza.lightened(.35)`; container inferior offset top−54 / bottom−8. |
|Rombos |UI Godot |Glyph `◆ ` repetido 1–5, Body18, color rareza, gap2 con etiqueta. No cinco texturas. |
|Título/efecto reverso |UI Godot |JokerTitle22 + JokerDescription18; autowrap; inset6; gap8; scroll; hint “⟳ Toca para volver”. |
|Velo reverso |UI Godot |Color(.055,.04,.1,.78), diferente del scrim global; `Overlay/Scrim` excluido de sustitución de UiTheme. |
|Botón ELEGIR |UI Godot |PrimaryButton56, afuera del marco, gap10; cada cara tiene su botón, solo se dibuja el de la cara visible. |
|Tooltip miniatura |UI Godot + componente |CardTooltip 300w, título + descripción; sin imagen ampliada ni acciones. |
|Estado frente/reverso |UI Godot |Flip en PICK; THUMBNAIL nunca construye reverso; DETAIL no usado. |

**Tamaños exactos por fórmula:** `arte_w=w−16`, `arte_h=(w−16)*512/352`; `marco_h=arte_h+16`; PICK suma66 al alto (gap10 + botón56). A w180: marco~254.55, total~320.55. A miniatura128: marco~178.91. En elección base, ancho≈194 según interior y separaciones16, no siempre220. En960 de ancho llega al máximo220 y total≈378.73. El frontal no muestra título/efecto, solo arte + rareza/rombos. El reverso conserva exactamente el mismo marco, no crece por texto.

**Estados reales:** cinco rarezas; frente/reverso en elección; miniatura sin botón; hover tooltip; toque tooltip; animación flip; elección comprometida oculta el modal. No “equipped” de comodín ni marcador selected permanente; no inventar estado comprado de carta. Las repeticiones activas son miniaturas repetidas, no un badge×N. La galería histórica lista solo descubrimientos, no muestra 108 huecos bloqueados.

**Colecciones del Mercado no son comodines:** su cara es cuadrada, lleva arte de receta/herramienta, velo POR DESCUBRIR y acción48 por fuera; sus bordes indican compra/equipamiento, no rareza. Deben aparecer como componentes distintos en la lámina.

## 13. Paleta actual — valores leídos y verificados en runtime

HEX convertido mediante **Godot `Color.to_html(false)`** a RGB8; alpha separado. Para los colores expresados originalmente como floats se conserva la expresión fuente: HEX cuantiza el float, no es una muestra aproximada de screenshot. Los tintes (`modulate`) multiplican el color de base; no confundir ambos. Fuente principal `UI/GummyDesignSystem.gd`; roles de texto `src/ui/theme/game_ui_theme.tres` + TypographyTheme/Style; excepciones locales identificadas.

### 13.1 Tokens y superficies efectivas

| Token/uso | HEX | Alpha | Elementos / fuente |
|---|---|---:|---|
|BG / color_bg |#141323 |1 |Fondos de controles,tracks,tooltip |
|Panel / color_panel |#211f36 |1 |Paneles,HUD,ModalPanel,StatPanel |
|Secundario / row |#2d2945 |1 |Card/CompactCard; lock scrim local Color(.176,.161,.271), mismo RGB8 |
|IllustratedCard |#1b3152 |1 |Fondo colección |
|Borde / color_border |#655c83 |1 |Paneles/cards/separadores/tracks |
|Borde modal |#8e7ca3 |1 |ModalPanel |
|Texto token |#f8f2ff |1 |Palette text;Subtitle/CardTitle/ValueLabel efectivo Color(.973,.949,1) |
|Texto Body efectivo |#f1eaf9 |1 |Body/Caption/Button neutral normal, Color(.945,.918,.976) |
|Texto Title efectivo |#c7f6ea |1 |Title/TitleLabel,Color(.78,.965,.918) |
|Texto secundario / DIM |#c1b6d2 |1 |Disabled, pendientes, tab inactiva |
|Outline texto |#04060a |.95 |TypographyStyle Color(.015,.025,.04,.95); Title outline1 |
|Acción / aqua |#7ce8d5 |1 |Primary,bordeFocus,equipped,dureza |
|Tinta Primary |#14312f |1 |Texto botones aqua |
|Button neutral superficie |#605779 |1 |Secundarios, cierres, acciones neutrales |
|Éxito |#91e8b8 |1 |Logros completados,progreso,ganancia positiva |
|Warning/coral |#ff8fa3 |1 |Palette warning; fill racha |
|Danger token |#ff788d |1 |Ganancia negativa y referencias semánticas |
|Danger superficie |#934559 |1 |Botones peligro,distinto del token danger |
|Disabled superficie |#454057 |1 |Todos gel disabled |
|Oro / accent / premium |#ffd54a |1 |Color(1,.835,.29), Bonus, títulos premium, toast |
|Tinta Bonus/Premium |#3b2919 |1 |BonusValue y PremiumButton |
|PremiumPanel fondo |#32283d |1 |Prestigio / reputación en resultados |
|PremiumPanel borde |#bfa037 |1 |GOLD.darkened(.25) |
|Toast fondo |#30263e |1 |ToastPanel |
|Summary fondo |#23383b |1 |Resumen día y Progreso |
|Summary borde |#4a8b80 |1 |AQUA.darkened(.4) |
|Tooltip borde / scrollbar grabber |#57a295 |1 |AQUA.darkened(.3) |
|Scrim global |#0a0613 |.76 |Color(.04,.025,.075,.76); UiTheme sustituye Dimmer/Scrim de escena |
|Scrim reverso carta |#0e0a1a |.78 |CardFlipWidget Color(.055,.04,.1,.78) |
|Sombra panel |#090514 |.55 |GummyDesignSystem.panel Color(.035,.02,.08,.55), offset (0,4) |
|Reflejo GummySurface |#f0d6ff |.16 |Color(.94,.84,1,.16);línea/círculos |
|Tab selected fondo |#345651 |1 |Tab activa, borde aqua |
|Tab panel borde |#4c4562 |1 |BORDER.darkened(.25) |
|Collection owned borde |#6dae8a |1 |SUCCESS.darkened(.25) |
|Collection buyable borde |#5daea0 |1 |AQUA.darkened(.25) |
|Collection locked/discovered borde |#4c4562 |1 |BORDER.darkened(.25) |
|Background raíz Main |#0e111c |1 |Color(.055,.065,.11), normalmente cubierto por arte |

### 13.2 Barras, feedback y rarezas

| Token/uso | HEX | Alpha | Elementos |
|---|---|---:|---|
|Money fill/borde |#47877e / #6c9f98 |1 |MoneyBar |
|Time fill/borde |#845267 / #9d7585 |1 |TimeBar |
|Energy fill/borde |#38746c / #609089 |1 |EnergyBar |
|Progress fill/borde |#91e8b8 / #a7edc6 |1 |Logros/Progreso |
|Hardness fill/borde |#7ce8d5 / #96eddd |1 |Cubo |
|Bonus fill nominal |#ffffff |1 |Se modula oro → #ffd54a |
|Anillo track |#514560 |1 |StreakRing |
|Anillo interior |#ffa6c7 |.25 |Color(1,.65,.78,.25) |
|Ruptura de racha |#ff4040 |1 |Color(1,.25,.25), destello |
|Tiempo urgente modulate |#ff8c8c |1 |Color(1,.55,.55); multiplicado por Body |
|Recompensa normal modulate |#4dff66 |1 |FloatingText Color(.3,1,.4) |
|Jackpot/dorada modulate |#ffe033 |1 |Color(1,.88,.2), distinto de GOLD |
|Sin resistencia modulate |#ff6633 |1 |Color(1,.4,.2) |
|Caramelo penalización modulate |#bf4d4d |1 |Color(.75,.3,.3) |
|Caramelo protegido modulate |#4dccff |1 |Color(.3,.8,1) |
|Caramelo roto modulate |#99b3cc |1 |Color(.6,.7,.8) |
|Común |#4db3ff |1 |Color(.3,.7,1),marco/rombos/leyenda |
|Rara |#4de666 |1 |Color(.3,.9,.4) |
|Épica |#cc66ff |1 |Color(.8,.4,1) |
|Legendaria |#ffbf1a |1 |Color(1,.75,.1) |
|Mítico |#ff2020 |1 |Color("#FF2020") |

**Colores dentro de assets:** gel SVG tiene gradiente #ffffff/#e5e7ed/#b4b9cb/#868da5, sombra #10101e alpha.65 y reflejos blancos alpha.5/.65/.2. Atlas funcional tiene gradiente #f0fff9/#8aead6/#439b99; bordes #e7fff7; detalle #305263, #536086, #467b83. Fondo de menú y gameplay contiene raster y un rect negro alpha.525; no existe una paleta plana exhaustiva del raster en Theme. Arte de cartas/colección tiene su propia colorimetría: conservar recurso como evidencia en lugar de inventar tokens.

Perilla `slider_thumb.svg`: gradiente #d9fff3→#5fc7b8, borde #effff7/2px, sombra #151322 alpha.6, reflejo blanco alpha.7. Los tres estados grabber/grabber_highlight/grabber_disabled cargan el mismo SVG.

**Variantes calculadas, no nuevas constantes:** hover `normal.lightened(.10)`, pressed `normal.darkened(.18)`; borde fill `lightened(.20)`; badge rareza `lightened(.35)`; fondo de carta lerp y sombra por rank (§12). Color final visible además depende de iluminación de arte y scrim, no solo HEX nominal.

**Valores serializados que NO deben copiarse como actuales:** Theme conserva StyleBoxes antiguos azules, botón primario dorado antiguo, slider grabber StyleBox y WindowPanel; se regeneran las variantes activas al refrescar. El thumb HSlider activo es icono SVG 32×32 aunque aparezcan StyleBoxes grabber antiguos en `.tres`. También hay sub_resources antiguos no asignados en HUD, CollectionCard, CardTooltip y GummyBlock. Esta auditoría no los elimina.

## 14. Tipografía

Fuentes activas: `assets/ui/fonts/display/SkitserCartoon.ttf`; `assets/ui/fonts/roboto/Roboto-Regular.ttf`; `assets/ui/fonts/emoji/NotoEmoji.ttf` como fallback. `TypographyStyle.make_font()` crea FontVariation: peso target vía eje wght si soportado, o embolden sintético si fuente estática. No asumir otro archivo Roboto-Semibold: el subtítulo se deriva de Regular con weight600.

| Rol / tipos derivados | Fuente / peso / px | Color nominal efectivo | Usos |
|---|---|---|---|
|Title, TitleLabel |SkitserCartoon, peso400, 30 |#c7f6ea |Crazy Gummy, títulos modales, MilestoneLabel, volante |
|Subtitle, SubtitleLabel |Roboto, peso600, 22 |#f8f2ff |Frase menú, día HUD, subtítulos |
|CardTitle |Mismo Subtitle22 |#f8f2ff |Nombres de mejoras/herramientas, filas de logro |
|ValueLabel |Mismo Subtitle22 |#f8f2ff |Stats, ShopCard, reputación/valores destacados |
|JokerTitle |Mismo Subtitle22 |#f8f2ff |Título reverso comodín |
|Body, Label, CaptionLabel |Roboto, peso400, 18 |#f1eaf9 |Descripción, nivel, precios, resumen, versión, nombre de stat |
|JokerDescription |Body18 |#f1eaf9 |Efecto/hint reverso |
|Button neutral |Body18 |#f1eaf9 normal / #f8f2ff hover y pressed |Navegación/neutral |
|Primary/Danger/PremiumButton |Body18 |Tinta familiar §13 |Acciones |
|TabBar/TabContainer |Body18 |Selected#f8f2ff/unselectedDIM |Tabs |
|RichTextLabel, BodyRichText |Roboto18, peso400 normal; bold≥700 |#f1eaf9; BBCode override rarezas |Leyenda galería |
|TooltipLabel |Body18 |#f1eaf9 |Tooltips nativos |
|CardTooltip/Text |Body18 |#f1eaf9 |Tooltip custom de cartas |
|IconLabel |Fuente Body + fallback, 32 |Color Body; normalmente reemplazado por TextureRect |Iconos de componentes y fallback de arte |
|PremiumTitle |Fuente Title30 |#ffd54a |Reputación en resultados |
|BonusValue |Fuente Subtitle22 |#3b2919, modulate oro |BONUS HUD |
|CollectionNameTitle/Body |Subtitle22/Body18 |Blanco, contorno negro≥4 |Variantes definidas; no asignadas a CollectionCard actual |

Espaciado global: glyph/word0, line_spacing2; Title outline1, otros outline0; outline Color(.015,.025,.04,.95). El tamaño visual de FloatingText se multiplica por escala; no es un font_size local distinto.

**Overrides locales reales:** colores por rareza en RarityBadge/RaritySeal; modulate para éxito/pending, Bonus, urgencia y feedback; estilos de panel duplicados por estado/rareza; no se encontraron `add_theme_font_size_override`/`add_theme_font_override` de UI activa. Recetas usan Body18 para nombre reverso; herramientas CardTitle22. StatCard ignora `_value_color`, sus valores heredan ValueLabel. Debug hereda Theme y puede mostrar caracteres técnicos/valores exactos largos en LineEdit.

**Formato numérico:** `format_stat` mantiene 1 decimal bajo1000; sobre1000 usa compact. `format_money` conserva 1 decimal de importes pequeños (`$3.0`); grandes K/M/B/T/Qa/Qi/Sx/Sp con hasta 1 decimal sin “.0”. `format_count`: enteros pequeños, grandes compactos. Herramienta HUD usa `format_compact` directo → `5 | ×1.5`. Días/niveles/segundos exactos. Porcentajes muy pequeños pueden aparecer 0.0% en Datos aunque el efecto de carta diga +0.05%.

## 15. Geometría visual repetida

| Familia | Radios / borde / sombra | Padding / separación / medida |
|---|---|---|
|Gel botón |Radio16 en SVG; borde2 en SVG; sombra SVG |9-slice26/20/26/20, contenido x24/y10; icono32, gap10 |
|Focus botón |r24, b2 aqua, sin sombra |Padding24x10, centro transparente |
|Panel genérico |r22, b2, sombra5, offset (0,4) |18 horizontal / 14 vertical |
|Modal |r28, b2, sombra12, offset (0,4) |24 en todos los lados; ancho84/88/90/92% según pantalla |
|Card |r20, b2, sombra5 |18x16; ShopCard gap4, h≥224 |
|Compact/IllustratedCard |r16, b2, sombra4 |10x6; columna gap4; cara cuadrada; botón48 |
|StatPanel |r18, b2, sombra3 |18x16; h≥100; header gap8; contenido4 |
|PremiumPanel |r24,b2,sombra5 |18x16 |
|SummaryPanel |r16,b2,sombra2 |16x12 |
|ToastPanel |r22, b2, sombra10 |18x14; HBox gap16; título/descripción gap2 |
|TooltipPanel |r14, b2, sombra6 |12x8; preferido300; edge12; anchor10 |
|Tabs |r14, b2, sin sombra |18x14; tab panel r18, pad8x12 |
|Bar track/fill |r12/b2 y r10/b1, sin sombra |Altos14/18/34/42; HP10 local |
|Sliders |Track r6, b2; thumb SVG32 |Target56h; fila gap12; labels160+52 |
|Scrollbars |r5, b2 transparente, sin sombra |Style padding4x2; visible~8w |
|Separador |2px,BORDER |Ancho del contenido |
|Cierres |Button normal |Mínimo56×56, **no tamaño forzado**; puede crecer |
|Grids mejoras/prestigio |— |Min240, máx2, gap16; huérfana centrada |
|Grid Datos |— |Min240, máx2, gap10, celdas uniformes |
|Grid colección |— |Min180, máx4, gap8, altura natural, celdas uniformes |
|Grid galería |— |Min128, fijas4, gap12 por defecto; marco miniatura128 centrado en celda |
|Selección tres cartas |Marco Card r20, b2 |Gap16; ancho≤220; arte11:16, inset8; botón56, gap10 |
|HUD |Panel genérico |Márgenes24/32 arriba, 20/25 abajo; VBox10, Resources12; Tool64; Ring96 |

No se encontró un sistema de sombra de elevación con nombres “elevation1/2/3”: son números por variante. “Pequeño”, “Cerrar” y “Premium” no implican nuevos radios de botón; el gel es compartido. Los targets táctiles son rectángulos de Control aunque la cara del SVG tenga márgenes y sombra interiores.

## 16. Resoluciones y responsive

### 16.1 Configuración actual

- `project.godot`: viewport720×1280; stretch `canvas_items`; aspect `keep_width`; handheld orientation1 (portrait). `pointing/emulate_touch_from_mouse=true`.
- Raíces full rect; fondos `STRETCH_KEEP_ASPECT_COVERED`: puede perderse arte de bordes al cambiar relación de aspecto.
- No hay breakpoint que cambie todo el layout a landscape. Menú NavigationGrid siempre2; HUD siempre horizontal; selección siempre tres cartas en fila.
- `SafeAreaLayout` aplica insets Android/iOS reales mediante transformación inversa de pantalla, o `preview_insets` en escritorio. Añade ajustes a offsets base sin acumular; ContentSizedModal recibe insets y recentra sobre alto seguro.
- Targets actuales18: CenterVBox, VersionLabel, SettingsCard, ResetConfirmCard, HUD top/bottom/toast/PauseCard/PauseConfirmCard y los9 paneles principales. **No incluye NewRunConfirmDialog/Card ni Debug.** Fondos/scrims cubren viewport completo. CardTooltip se limita a viewport−12, no a SafeAreaLayout.

### 16.2 Comportamiento medido en esta auditoría

Mismas etiquetas/fixtures para las cuatro resoluciones; sin notch. Las alturas medidas de panel no incluyen el scrim.

| Pantalla / disposición |720×960 |720×1280 |720×1600 |960×1280 |
|---|---|---|---|---|
|Menú |Bloque centrado; Continuar añade60 + gap18 |Ancho604.8; logo240 |Mismo alto de contenido, más espacio libre |Ancho806.4; grid2, botones más anchos |
|HUD |Top672×257; botones y879 |Top672×257; botones y1199 |Top672×257; botones y1519 |Top912×257; recursos se ensanchan; Tool/Ring/Rate conservan mínimos |
|Datos |Panel648×844.8; grid2; scroll leve |648×852; grid2 |648×852; grid2 |864×852; grid2, tarjetas más anchas |
|Mercado |648×844.8; más scroll en Mejoras |648×999 |648×999, más margen centrado |864×999 |
|Recetas/Herramientas |3 columnas |3 columnas |3 columnas |4 columnas |
|Selección |662.4×705 |662.4×705 |662.4×705 |883.2×743; cartas de ancho220 |
|Prestigio |648×844.8; scroll |648×891 |648×891 |864×891; siguen2 columnas |
|Progreso |648×624 |648×624 |648×624 |864×624; filas verticales |
|Galería5 cartas |4 columnas + 1 centrada; panel natural |648×593.8; header envuelto |Mismo alto, centro desplazado |4 columnas; marco128 centrado en celda; título puede ocupar una línea |
|Logros completos |Panel máx844.8; lista scroll |Panel máx1126.4 |Panel máx1408 |Panel máx1126.4; menos wrap en filas |
|Pausa/Ajustes |Altos naturales410/456/384 |Igual, centrado |Igual, centrado |Mismos altos, campos de texto y slider más anchos |
|Resultados/Créditos |Altos naturales502/388 del fixture |Igual |Igual |Anchos844.8; autowrap menos probable |
|Confirmaciones |Altura natural por mensaje |Igual |Igual |Más ancho; acciones siguen verticales |
|Toast |672×92 |672×92 |672×92 |912×92; descripción autowrap |
|Debug |Sin ajuste seguro; expandido ocupa zona superior |Área de tab440, targets nativos |Misma estructura |Caben más tabs; mismas9 en total |

`ResponsiveGrid` automático calcula `floor((usable+gap)/(min_width+gap))`, limitado a1…max; reparte ancho sobrante y uniforma celdas si se configura. En galería, fixed_columns4 solo se limita por cantidad de items, no por ancho. Colección min180/gap8 permite3 columnas desde556 de ancho útil y4 desde744. Datos/mejoras min240 mantienen2 desde490/496 respectivamente. Con notch o ancho más estrecho pueden bajar a1 o2 según espacio útil. Las miniaturas no crecen al tamaño de celda.

### 16.3 Qué se comprobó y qué no

Se ejecutó render real Godot4.7.2 con140 capturas de layout y19 adicionales; se inspeccionaron representativas de menú/HUD/mercado/galería/selección/Debug/feedback. `tests/ui/test_ui_layout.gd` contiene validación automática de estas4 resoluciones y safe insets simulados (0,48,0,32); los resultados históricos están en INFORME_GLOBAL, **no son una nueva pasada de pruebas en esta auditoría**. No confundir captura de SubViewport con validación física Android, notch real, DPI, teclado virtual u orientación. El ancho960 se probó como layout; `keep_width` puede mapear una ventana física960×1280 a otro viewport lógico.

## 17. Input móvil y áreas táctiles

| Interacción | Implementación actual | Observación de auditoría |
|---|---|---|
|Botones |Godot Button, respuesta al soltar; gel + microanimaciones |Targets principales88, acciones48–60; cierre mín56. No adaptación automática a milímetros físicos. |
|Scroll táctil |TouchScrollContainer._input, touch + ratón emulado |Slop8; inicia sobre Button/Card; consume drag y release para evitar compra; tolera32 fuera; no inercia propia. |
|Voltear CollectionCard |Touch/mouse, sin DEVICE_ID_EMULATION duplicado; tap_slop18 |Bloqueada de cadena no gira; comprable velada sí; botón de acción externo no gira. |
|Voltear comodín PICK |Misma distinción tap/drag, slop18 |Flip solo de marcos, no ChooseButton; reverso con scrollbar/drag; giro bloqueado durante animación. |
|Miniatura galería |Tap emite previewed; hover custom tooltip |Sin flip ni ampliación; tocar otra parte oculta tooltip; timer3s. |
|Sliders |HSlider nativo |Target56h, perilla32. Labels fijos compiten por ancho con slider; en base slider320. |
|Tooltips nativos de stats/acciones |tooltip_text |Dependen de hover; sin long-press táctil genérico. Datos de colección sí accesibles por flip. |
|Swipe gameplay |SwipeController._unhandled_input |Distancia mínima12, cooldown por cubo.08s; salir y entrar al hitbox para repetir golpe; UI consume input antes. Sin drag-and-drop de cartas/tienda. |
|Debug |FoldableContainer + LineEdit + OptionButton + ScrollContainer nativo |Botones/selector48; campo numérico HP vivos sin custom minimum48. Encabezado~30 y flechas overflow pequeñas. |
|Cerrar overlays |Botón explícito |Sin cierre por toque exterior, swipe-back ni Android Back propio. |

**Elementos potencialmente pequeños:** scrollbar~8px y flechas nativas Debug no son targets principales; header Debug~30px; rombos Body18 son decorativos, no tocables; perilla32 se apoya en control56; miniatura128×179 ofrece un área amplia, pero el tooltip caduca a3s. La evaluación física de DPI/alcance con dedo no puede deducirse solo de píxeles lógicos.

## 18. Motion y microanimaciones

| Elemento | Duración / trayectoria exacta | Origen / comentario |
|---|---|---|
|Botón hover |120ms, escala1→1.01, QuadOut |UiTheme; Motion del tres guarda103%, pero GummyDesignSystem establece101% efectivo |
|Botón pressed |60ms, escala(.985,.96) |UiTheme, código propio; área táctil nativa |
|Botón release |160ms→1, BackOut |UiTheme; al ocultarse recupera1 |
|Menú entrada |400ms alpha0→1, QuadOut |MainMenu.animate_in; sin rebote separado del logo |
|Modal pop |Fade180ms, escala.96→1 en240ms, BackOut |UiTheme + Motion; panel, no scrim. Cierre inmediato con visible=false |
|Pulso dinero/stat |90ms1→1.08, retorno1 en180ms |UiTheme; incremento de dinero o compra; colección pico1.04 |
|Flip comodín |X1→0 en140ms, swap, 0→1 en160ms, QuadIn/Out |CardFlipWidget; solo marco, botón quieto |
|Flip colección |X1→0 en160ms, swap, 0→1 en160ms |CollectionCard.flip_time=.16; acción externa quieta |
|Racha progreso |180ms, _display_progress→target, QuadOut |StreakRing; redraw, sin proceso continuo |
|Racha ruptura |Fill→rojo(1,.25,.25) en120ms, retorno450ms |StreakRing; sin screen shake |
|Banner hito |.8→1.15 en.30s; →1 en.35s con delay.30; fade.50s con delay1.20 |HUD; frase central compartida |
|Banner Bonus |.85→1.10 en.28s; →1 en.30s con delay.28; fade.45s con delay1.30 |HUD; misma Label que hito |
|Multiplicador |.5→1.2 en.25s; →1 en.15s; espera.20s; vuelo.40s CubicInOut, escala→.35 y fade.10s con delay.30 |HUD; secuencia~1s; contador de anillo oculto hasta arrancar vuelo |
|Toast entrada/salida |Fade.22s; escala.9→1.04 en.28s BackOut; →1 en.14s; espera2.4s; fade.4s |HUD; sin desplazamiento, con cola |
|FloatingText |Movimiento `duration` (.6/.8/1.2s) hacia y−60×escala, x±30; pop×1.25 en.3×duration; fade.7×duration |FloatingText.gd; tweens propios, Subtitle. La vida no se deduce solo de duración de movimiento |
|Confeti victoria |One-shot120 partículas, lifetime1.4, explosiveness1; limpieza2.4s |UiTheme; gravedad360, velocidad260–460, escalas3–6, colores múltiples |
|Confeti Bonus |72 rectángulos4×8, lifetime3.2, emisión continua, fixedfps30, preprocess1 |UiTheme/GoalCelebration; gravedad70, velocidad100–180; limpieza al fin de ronda |
|Trazo |Line2D ancho16, curva.2→1, cap/join redondos; vida de puntos.2s |SwipeController escena/script; gradiente Color(1,1,1,.1)→(.3,.9,1,.95) |
|Impacto cubo/crítico |Squash.04s, stretch.06s, rebote.05s, retorno.07s; total.22 |GummyVisual; normal(1.28,.72,1.28), crítico(1.42,.60,1.42); mundo, no Theme |
|Barras lineales |Actualización value inmediata |Sin tween/interpolación dedicada; racha es excepción |
|Fondos/reflejos |Estáticos |GummySurface dibuja; sin pulso o parallax de fondo UI |

Las microanimaciones comunes no implican spritesheet de botón,toast o modal. Cartas y mundo conservan implementaciones propias. No hay reduce-motion toggle en Ajustes actuales.

## 19. Assets actuales frente a definitivos, provisionales y faltantes

### A. DEFINITIVOS / recursos existentes a preservar como referencia

| Asset / grupo | Ruta | Qué significa “preservar” en esta auditoría |
|---|---|---|
|Logo imagen menú512×512 |`assets/ui/branding/icon.png` |Arte aportado y activo: osito + martillo. Su aprobación como branding completo se consulta aparte. |
|Icono app |`assets/ui/branding/icon.jpg` |Activo en project/launcher; distinto del menú. |
|Frente/dorso comodín352×512 |ART `cards/front.svg`, `cards/back.svg` |Arte vigente; el usuario excluye rediseñar cartas. Conservar aspecto11:16; no duplicar rombos/labels en el arte. |
|Fuentes activas |Tres rutas de §14 |Recursos identificables actuales; no falta archivo de fuente. |
|Arte colección y 3D definitivo |ART `collection/*.png` y assets3D catalogados |Fuera del encargo de iconografía; contenido de pantallas de ejemplo. No solicitar30 reemplazos ni modelos. |

No hay una marca de aprobación artística final para cada SVG del kit. Activo no equivale automáticamente a “definitivo aprobado”. El kit vigente se detalla en B como **estado final no declarado**, sin afirmar que esté roto o que deba rediseñarse.

### B. PROVISIONALES / presentación sustituible o sin cierre artístico documentado

| Elemento | Ruta / presentación | Estado comprobado |
|---|---|---|
|Emojis y glifos funcionales |Labels/buttons citados §8 |Presentación actual dependiente de fuente; sin asset individual. |
|Atlas funcional12 celdas |ART `icons/symbols.svg` |Arte coherente, sin etiqueta placeholder; aprobación final no descrita. No faltante. |
|Superficie gel |ART `buttons/gel_surface.svg` |Activo, sin cierre artístico declarado; resuelve9-slice y estados por tinte. |
|Perilla slider |ART `icons/slider_thumb.svg` |SVG activo32×32; no faltante. |
|Fondos |ART `backgrounds/menu.svg`, `gameplay.svg` |Raster incrustado + filtro; aprobación final no descrita. Ilustración central distinta de “detalle periférico neutro” del README antiguo. |
|Superficies/paneles/barras |Theme/GummyDesignSystem + GummySurface |Generados, sin archivos externos ausentes. Su especificación artística puede aprobarse como componente. |
|Wordmark título |MainMenu/TitleLabel |Texto SkitserCartoon, sin asset independiente de wordmark. |
|Debug |SU/UI `debug/*` |TEMP DEBUG — REMOVE BEFORE RELEASE; activo. No requiere nuevo arte comercial. |
|Fallback iconos herramientas |ART `icons/tools.svg` |Respaldo, no arte habitual de colección; fuera del nuevo kit. |
|PNG iconos anteriores |`assets/ui/icons/{prestige,progress_book,achievements,Joker,settings,info}.png` |Presentes y cargados por MainMenu, pero sustituidos por atlas en runtime. |
|Fondo adaptativo launcher |`assets/ui/branding/launcher_background.svg` |Fuera de pantallas; documentado como provisional; ver export preset. |

### C. FALTANTES — entregables visuales para consolidar la referencia

“Faltante” aquí identifica **arte independiente/especificación que hoy no existe**, no un control que no funcione. No se ha creado ni sustituido ninguno.

1. **Wordmark/lockup de branding independiente**, si el diseñador necesita una pieza logo + texto: hoy son PNG + Label separados. No falta la ilustración base.
2. **Assets para21 identidades de §8.3 sin celda propia**: play, back, right, close, pause, exit, save, info, timer, streak, goal, production, sparkle, day, diamond, flip, break, celebration, credits, developer, hidden. Hoy son glyph/emoji; los12 del atlas se pueden reutilizar.
3. **Especificación de estados en la lámina**: cuatro familias de botón, tabs, paneles, barras y estados locked/buyable/owned/equipped. Runtime ya los genera; no es obligatorio convertirlos en PNG.
4. **Familia de estado de logro**: completado/pendiente/counter/flag/vacío/toast documentados como componentes, no121 iconos.
5. **Referencia de HUD normal/Bonus/urgente/racha/feedback**, con posiciones actuales.
6. **Variantes ShopCard temporal/premium y CollectionCard frente/reverso/bloqueo**. No falta arte exclusivo para las10 mejoras: los5 símbolos de stat se reutilizan.
7. **Tokens efectivos + muestras tipográficas + contrato9-slice**, para reconstruir superficies y estados sin inferirlos solo de screenshots.

No existen archivos de panel/tooltip/toast faltantes requeridos por un load activo: se dibujan en Godot. Esta auditoría distingue “kit para diseño” de “recurso roto”. No se pide arte de cubos/gomitas/herramientas.

## 20. Capturas — índice y condiciones

**Entrega persistente:** `docs/captures/ui_audit/`. PNG, nombres ASCII. **140 capturas principales:** cada fila existe con cuatro sufijos: `_720x1280.png`, `_720x960.png`, `_720x1600.png`, `_960x1280.png`. Los links apuntan a la versión base; el sufijo localiza las variantes responsive.

| Estado / prefijo | Captura base |
|---|---|
|Menú sin guardado |[Menu](../captures/ui_audit/Menu_720x1280.png) |
|Ajustes menú |[Ajustes_menu](../captures/ui_audit/Ajustes_menu_720x1280.png) |
|Reset: confirmación |[Confirmar_reset](../captures/ui_audit/Confirmar_reset_720x1280.png) |
|Galería vacía |[Galeria_vacia](../captures/ui_audit/Galeria_vacia_720x1280.png) |
|Logros vacíos |[Logros_vacios](../captures/ui_audit/Logros_vacios_720x1280.png) |
|Gameplay normal con HP |[Gameplay_normal](../captures/ui_audit/Gameplay_normal_720x1280.png) |
|Tiempo urgente |[Gameplay_tiempo_urgente](../captures/ui_audit/Gameplay_tiempo_urgente_720x1280.png) |
|Bonus, banner y confeti |[Gameplay_Bonus](../captures/ui_audit/Gameplay_Bonus_720x1280.png) |
|Toast |[Toast_logro](../captures/ui_audit/Toast_logro_720x1280.png) |
|Pausa |[Pausa](../captures/ui_audit/Pausa_720x1280.png) |
|Ajustes pausa |[Ajustes_pausa](../captures/ui_audit/Ajustes_pausa_720x1280.png) |
|Renuncia: confirmación |[Confirmar_renuncia](../captures/ui_audit/Confirmar_renuncia_720x1280.png) |
|Datos |[Datos](../captures/ui_audit/Datos_720x1280.png) |
|Activos vacíos desde Datos |[Comodines_activos_vacios](../captures/ui_audit/Comodines_activos_vacios_720x1280.png) |
|Selección: frentes |[Seleccion_comodin](../captures/ui_audit/Seleccion_comodin_720x1280.png) |
|Selección: reversos |[Seleccion_reversos](../captures/ui_audit/Seleccion_reversos_720x1280.png) |
|Mercado / Mejoras |[Mercado_mejoras](../captures/ui_audit/Mercado_mejoras_720x1280.png) |
|Mejoras disabled |[Mercado_mejoras_sin_dinero](../captures/ui_audit/Mercado_mejoras_sin_dinero_720x1280.png) |
|Mercado / Recetas |[Mercado_recetas](../captures/ui_audit/Mercado_recetas_720x1280.png) |
|Recetas: reversos |[Mercado_recetas_reversos](../captures/ui_audit/Mercado_recetas_reversos_720x1280.png) |
|Mercado / Herramientas |[Mercado_herramientas](../captures/ui_audit/Mercado_herramientas_720x1280.png) |
|Herramientas: reversos/estados |[Mercado_herramientas_reversos](../captures/ui_audit/Mercado_herramientas_reversos_720x1280.png) |
|Resultado quiebra |[Resultados_failed](../captures/ui_audit/Resultados_failed_720x1280.png) |
|Resultado voluntario |[Resultados_quit](../captures/ui_audit/Resultados_quit_720x1280.png) |
|Resultado exitoso |[Resultados_successful](../captures/ui_audit/Resultados_successful_720x1280.png) |
|Créditos |[Creditos](../captures/ui_audit/Creditos_720x1280.png) |
|Menú con Continuar |[Menu_continuar](../captures/ui_audit/Menu_continuar_720x1280.png) |
|Nueva partida: confirmación |[Confirmar_nueva_partida](../captures/ui_audit/Confirmar_nueva_partida_720x1280.png) |
|Prestigio disabled |[Prestigio_sin_reputacion](../captures/ui_audit/Prestigio_sin_reputacion_720x1280.png) |
|Prestigio |[Prestigio](../captures/ui_audit/Prestigio_720x1280.png) |
|Progreso |[Progreso](../captures/ui_audit/Progreso_720x1280.png) |
|Galería cinco rarezas |[Galeria_rarezas](../captures/ui_audit/Galeria_rarezas_720x1280.png) |
|Tooltip móvil carta |[Tooltip_comodin](../captures/ui_audit/Tooltip_comodin_720x1280.png) |
|Logros lista completa |[Logros_lista_completa](../captures/ui_audit/Logros_lista_completa_720x1280.png) |
|Debug expandido |[Debug_abierto](../captures/ui_audit/Debug_abierto_720x1280.png) |

**19 adicionales, solo720×1280:**

| Grupo | Rutas |
|---|---|
|Crítico |[Gameplay_critico_720x1280.png](../captures/ui_audit/Gameplay_critico_720x1280.png) |
|Hito/volante |[Gameplay_hito_racha_720x1280.png](../captures/ui_audit/Gameplay_hito_racha_720x1280.png) |
|Jackpot |[Gameplay_Jackpot_720x1280.png](../captures/ui_audit/Gameplay_Jackpot_720x1280.png) |
|Cubo dorado |[Gameplay_cubo_dorado_720x1280.png](../captures/ui_audit/Gameplay_cubo_dorado_720x1280.png) |
|Gomita dorada: feedback |[Gameplay_gomita_dorada_720x1280.png](../captures/ui_audit/Gameplay_gomita_dorada_720x1280.png) |
|Sin resistencia |[Feedback_sin_resistencia_720x1280.png](../captures/ui_audit/Feedback_sin_resistencia_720x1280.png) |
|Activos repetidos |[Comodines_activos_repetidos_720x1280.png](../captures/ui_audit/Comodines_activos_repetidos_720x1280.png) |
|Finalización postvictoria |[Confirmar_finalizacion_720x1280.png](../captures/ui_audit/Confirmar_finalizacion_720x1280.png) |
|Lista de logros arriba/final |[Logros_final_lista_720x1280.png](../captures/ui_audit/Logros_final_lista_720x1280.png); [Logros_scroll_final_720x1280.png](../captures/ui_audit/Logros_scroll_final_720x1280.png) |
|Debug9tabs |`docs/captures/ui_audit/Debug_{Jugador,Stats,Mejoras,Prestigio,Recetas,Herramientas,Gameplay,Eventos_RNG,Audio}_720x1280.png` [ejemploAudio](../captures/ui_audit/Debug_Audio_720x1280.png) |

**Fixtures principales:** día8, meta100, progreso45, saldo75, resistencia74/100, tiempo42/8, racha7; Bonus con progreso124. Selección: saldo500, conseguido600, impuesto100. Mercado500/0 para activos/disabled; Cuchillo desbloqueado, Puños en uso. Prestigio0/25; Progreso mejor día87, total gomitas12345; galería una carta de cada rareza; centenario insertado en memoria para ver pendientes. Los cálculos reales siguen actuando: **las cifras de fixture no recomiendan balance** ni forman una secuencia natural de partida.

Las capturas de feedback disparan métodos reales, detienen movimiento para encuadre y garantizan Jackpot mediante un valor temporal en memoria; eventos concurrentes pueden solaparse. Selección usa RNG real, sin alterar texto/descripción. Los PNG no simulan notch. Hover/pressed/focus están inventariados en código, **no fotografiados como matriz completa de botones**; §6/18 aportan valores. Penalización/protección/rotura de caramelo y scroll final de todas las colecciones se documentan en código, sin PNG dedicado.

### Ejecución y evidencia técnica

Primero se ejecutó `tools/captures/capture_ui_review.gd` con render real: generó52 PNG en `/tmp/opencode/Review_*.png` (el mensaje del script dice14 estados, pero captura13 por resolución). Son auxiliares; ese fixture tiene cifras grandes y toasts bajo algunos modales.

La entrega usa instrumentación externa **no añadida al juego**, guardada en `/tmp/opencode/ui_audit_capture.gd`, `/tmp/opencode/ui_audit_extra.gd`, `/tmp/opencode/ui_audit_tokens.gd`. Comandos ejecutados:

```bash
XDG_DATA_HOME=/tmp/opencode/ui-audit-captures-user /home/jvwyatt/snap/godot/Godot_v4.7.2-stable_linux.x86_64 --path . --audio-driver Dummy --script /tmp/opencode/ui_audit_capture.gd
XDG_DATA_HOME=/tmp/opencode/ui-audit-extra-user /home/jvwyatt/snap/godot/Godot_v4.7.2-stable_linux.x86_64 --path . --audio-driver Dummy --script /tmp/opencode/ui_audit_extra.gd
XDG_DATA_HOME=/tmp/opencode/ui-audit-tokens-user /home/jvwyatt/snap/godot/Godot_v4.7.2-stable_linux.x86_64 --headless --path . --audio-driver Dummy --script /tmp/opencode/ui_audit_tokens.gd
```

Runtime exportó rectángulos, colores de Theme y columnas a `/tmp/opencode/ui_audit_evidence.txt`; este informe incorpora los valores relevantes. Las rutas /tmp son temporales y no son necesarias para consultar los PNG entregados. Los intentos iniciales requirieron corregir tipos/referencias del script externo; las pasadas finales140+19 terminaron sin errores de motor reportados. No se ejecutó suite de balance/guardado, dado que no hubo cambios de implementación.

Control de entrega: los159 PNG tienen dimensiones válidas (54 de720×1280 y35 de cada resolución restante); los46 enlaces explícitos a imágenes del documento apuntan a archivos presentes. Se revisó la estructura de columnas de las tablas y el formato de whitespace. Los archivos preexistentes del juego conservan el mismo listado de modificaciones que al iniciar la auditoría.

## 21. Mapa de assets para UI MASTER REFERENCE SHEET

Esta es una lista de **qué representar**, con los valores y estados actuales. “Una vez” identifica el componente maestro; “variantes/estados” evita duplicados por pantalla; “pantalla de ejemplo” muestra su composición.

| Grupo | Elemento que debe aparecer | Presentación en la lámina |
|---|---|---|
|Branding |Icono menú osito + martillo; texto Crazy Gummy; launcher como recurso distinto |Una vez cada pieza + composición actual dentro del menú |
|Colores |Tokens§13, scrim, rareza, fill, bordes, feedback y modulaciones |Muestras HEX/alpha; variantes calculadas explícitas |
|Tipografía |Title30, Subtitle22, Body18, Icon32; Button/Value/Joker/Premium/Bonus; K…Sp |Una muestra por rol + variantes de color y ejemplos numéricos |
|Botones |Cuatro familias gel y casilla transparente |Normal/hover/pressed/disabled/focus; alturas y9-slice; secundario/neutral/cerrar comparten familia |
|Tabs |Activa/inactiva/hover/focus/disabled |Estados de una tab; barra Mercado de3 tabs en ejemplo |
|Paneles |Panel, Modal, Card, Compact, Illustrated, Stat, Premium, Summary, Toast, Tooltip, Tab panel |Una vez por superficie, con padding/radio/borde/sombra |
|Barras |Money/Bonus, Time/Energy, Hardness, Progress/Logros, StreakRing, HSlider, VScrollBar |Vacía/parcial/llena; urgente/Bonus; anillo normal/ruptura; thumb normal/drag |
|HUD |Día/Negocio, Saldo/Meta, Tiempo, Resistencia, Tool PNG + valores, Racha, Ritmo/multiplicador, Datos/Pausa |Ejemplos normal y Bonus + componentes aislados |
|Iconos |33 identidades de §8.3:12 celdas existentes y21 glyph/emoji |Una vez por identidad; tintes/escalas por contexto; no121 emblemas |
|Mejoras |5 ShopCard temporales, iconos compartidos, nivel/stat/incremento/precio |5 contenidos; activa/insuficiente; componente maestro |
|Prestigio |5 ShopCard permanentes, header reputación, PremiumPanel/Button |5 contenidos; activa/insuficiente; comparación con temporal |
|Logros |Fila counter, flag, completada, pendiente, vacío, toast |Estados + listado de ejemplo; sin emblemas individuales |
|Comodines |Arte existente, marco de5 rarezas, etiqueta/rombos, Elegir, tooltip, miniatura |Arte una vez;5 bordes/rombos; PICK frente/reverso; THUMBNAIL; ejemplos selección/galería |
|Estados |Locked/POR DESCUBRIR; comprable con/sin dinero; DISPONIBLE/EQUIPAR/EN USO; menú con/sin Continuar; resultados3 |Variantes funcionales actuales |
|Menú principal |Fondo, logo, título, frase, orden de6/7 acciones, versión |Ejemplo720×1280 +720×960 con Continuar; Debug temporal separado |
|Gameplay |Fondo, objetivos/HP, HUD y gesto |Ejemplo normal/Bonus; 3D solo como contenido contextual existente |
|Modales |Pausa, Ajustes2, Datos, Mercado3 tabs, Selección, Galería2, Prestigio, Progreso, Logros, Resultados3, Créditos, Confirmación4 mensajes |Ejemplos compartiendo superficies; ConfirmDialog único con mensajes distintos |
|Feedback |Toast, meta, hito, volante, dinero, Jackpot, dorada, sin resistencia, caramelo3 estados, confeti, trazo |Estados/keyframes con duración; no sprites nuevos inventados |

**Colección a incluir sin rediseñar:** frente comprado, bloqueado, comprable velado, reverso y botones externos. Las20 recetas y10 herramientas aportan contenido existente para ejemplos, no un catálogo nuevo de ilustraciones.

## 22. Problemas visuales detectados y ambigüedades

### 22.1 Hallazgos observados o directamente demostrables — sin corregir

| Hallazgo | Evidencia | Efecto actual |
|---|---|---|
|Debug temporal visible en menú |MainMenu.tscn enabled=true; Menu/Debug PNG |Encabezado visible; expandido tapa logo/título y parte de botones. |
|Nueva partida sin target Safe Area |Main.tscn:18 targets |No recibe insets notch; reset/renuncia sí. Debug también carece de target propio. |
|Tooltip fuera del contrato Safe Area |CardTooltip._place |Se limita a viewport−12; notch no modelado. Riesgo deducido, no fallo físico demostrado. |
|Cierre crece con header |Galeria_rarezas PNG y medidas runtime |Título de2 líneas estira X a106 de alto; ancho71 por padding/texto. No es56×56 constante. |
|Iconografía mixta |Atlas + labels emoji |Escudo/rayo, estrella SVG/emoji, trofeo SVG/emoji varían en acabado y tamaño. |
|Semánticas compartidas de stats |GummyIcons.for_title |Jackpot/suerte/dorada/reputación comparten estrella; romper caramelo usa progress; Dureza usa recipe. |
|Emoji irregular según rol |Gameplay/Bonus/hito PNG y Theme fallback |Algunos glifos no aparecen igual en Title/Subtitle y Body. El texto de código debe documentarse aunque el símbolo no se vea. |
|Feedback concurrente solapado |Gameplay_Jackpot PNG |Banner + Jackpot + partículas/multiplicador coinciden; sin cola general para ellos. |
|Bonus e hito comparten Label |HUD: _show_bonus_banner / _on_streak_milestone |Un mensaje reemplaza al otro; no hay dos banners independientes. |
|Saldo/Meta y fill miden cosas distintas |HUD: display/progress handlers |Texto saldo, fill generado; tooltip aclara. Contrato actual, no modificación económica. |
|Recompensa flotante usa racha previa |GummyBlock.die antes de register_gummy_produced |En un hito, el popup usa multiplicador previo y el pago actualiza racha primero. Diferencia potencial deducida del código. |
|Probabilidades pequeñas redondeadas |UiTheme.format_stat / Datos |Puede aparecer0.0%; descripción de carta conserva porcentajes pequeños. |
|StatCard ignora color recibido |StatCard.setup _value_color |Los colores enviados por Datos/Progreso no se aplican; usa ValueLabel Theme. |
|Galería de columnas fijas |CardsModal.tscn fixed_columns4 |No reduce por ancho; los4 targets caben, pero una zona segura muy estrecha puede forzar mínimos. |
|Reverso Collection recorta sin scroll propio |Face clip_contents + Back VBox |Nombre/stats deben caber en cuadrado. Sin fallo observado con nombres cortos; no tiene scroll como comodín. |
|SVG con raster |backgrounds/cards: image base64 |La extensión no garantiza piezas vectoriales editables ni detalle adicional al ampliar. |
|Documentación mezcla revisiones |README/INFORME_GLOBAL históricos |Costes, tamaños, HUD y nombres antiguos podrían producir un encargo incorrecto. |
|Controles Debug nativos |LineEdit/OptionButton/FoldableContainer |Geometría/acabado distinto a ModalPanel; overflow/header pequeños. Temporal pero activo. |
|TODOS LOS LOGROS antes de centenario |AchievementsModal._refresh_ui |La tab mantiene ese nombre aunque solo lista completados. |
|Tooltips nativos sin acceso táctil general |StatCard/HUD tooltip_text |Sin long-press propio; la galería sí tiene tooltip al tocar. |
|Cerrar Mercado avanza día |RunUpgradeModal._on_close_pressed |X no es un cierre de lectura; debe documentarse en navegación. |

Estos hallazgos separan problemas observados, contratos inusuales y limitaciones deducidas; estas últimas no equivalen a un fallo medido en Android. No se ha corregido ninguno.

### 22.2 Preguntas que los archivos no resuelven

1. ¿El PNG osito + martillo y el título SkitserCartoon forman el branding final aprobado, o solo el arte base es definitivo? No hay lista de aprobación artística por asset.
2. ¿Atlas funcional, gel, fondos y perilla están aprobados finalmente? Son activos, pero el README no declara “final aprobado”.
3. ¿La futura entrega mantendrá glyph/emoji o los convertirá en imágenes? El informe cuantifica identidades sin imponer sustitutos.
4. ¿Suerte, reputación y Jackpot deben seguir compartiendo estrella? Su uso compartido actual es verificable; la preferencia futura no.
5. ¿Debug debe aparecer en la lámina final o solo en el registro actual? Es explícitamente temporal, pero está activo.
6. ¿Qué dispositivos, DPI, notch, teclado y versión Android son objetivos? No se aportó matriz de pruebas físicas; las capturas son layout lógico en Linux.
7. ¿Se requieren nuevos assets9-slice o basta especificar Theme/StyleBox? Actualmente la mayoría de superficies son generadas.
8. ¿Los fondos SVG con raster tienen originales editables separados aprobados? Los archivos presentes no demuestran una fuente enteramente vectorial.

## 23. Entrega final — diez listas obligatorias

### 1. Lista completa de pantallas

Menú (sin/con Continuar); Gameplay (normal/Bonus/urgente); Pausa; Ajustes menú; Ajustes pausa; Datos/Estadísticas; Mercado (Mejoras/Recetas/Herramientas); Resumen + Selección; Galería descubiertos; Galería activos; Prestigio; Progreso; Logros (vacío/completados/lista completa); Resultados (quiebra/voluntario/exitoso); Créditos; Confirmación reset; Confirmación renuncia; Confirmación finalizar; Confirmación nueva partida. Overlays: toast, tooltip custom, tooltips nativos, banners, multiplicador volante, FloatingText, confeti, HP/trazo y Debug9 tabs + popups nativos. Archivos, navegación y geometría en §1–2.

### 2. Lista completa de componentes

Button neutral/Primary/Premium/Danger; botón transparente Ver comodines; tabs; PanelContainer, ModalPanel, Card, CompactCard, IllustratedCard, StatPanel, PremiumPanel, SummaryPanel, ToastPanel, TooltipPanel; ShopCard; CollectionCard; StatCard; CardFlipWidget PICK/THUMBNAIL (DETAIL no activo); CardTooltip; SettingsSection; ConfirmDialog; fila de logro; StreakRing; ProgressBar/MoneyBar/BonusBar/TimeBar/EnergyBar/HardnessBar (StreakBar estilo inactivo); HSlider; VScrollBar; HSeparator; GummySurface; ResponsiveGrid; TouchScrollContainer; ContentSizedModal; SafeAreaLayout; FloatingText; confeti; contador/formato; rareza/rombos; velo/badge lock; controles Debug FoldableContainer/LineEdit/OptionButton/PopupMenu/TabBar overflow. Detalles §5–7/12/15.

### 3. Lista única de iconos requeridos

Continuar/play; Volver; Avanzar; Cerrar; Pausa; Salir; Guardar; Ajustes; Información; Datos/resumen; Progreso; Logro/trofeo; Comodín; Dinero/ganancias; Reputación/suerte/Jackpot; Potencia/crítico; Resistencia/coste/protección; Ritmo; Receta/dureza; Bloqueado; Tiempo; Racha; Meta/Bonus; Producción; Dorada/brillo; Día/registro; Rareza/rombo; Voltear; Impacto/rotura; Celebración; Créditos; Autor; Vacío/oculto. **33 identidades**, rutas/tamaños en §8; excluye ilustraciones de catálogo, 3D y121 iconos de logro.

### 4. Lista de assets definitivos

PNG de menú `assets/ui/branding/icon.png`; icono app `icon.jpg`; cartas vigentes `ART/cards/front.svg` y `back.svg` a preservar; fuentes SkitserCartoon/Roboto/NotoEmoji. Colección y modelos definitivos solo como referencia contextual. Aprobación final de branding/kit no asumida: §19A/§22.2.

### 5. Lista de assets provisionales

Glyph/emoji funcionales; Debug temporal; PNG de iconos antiguos sustituidos en runtime; atlas herramientas fallback; launcher_background provisional. Kit SVG activo, superficies Theme, wordmark Label y fondos raster SVG tienen **estado artístico final no declarado**; no se afirma que sean necesariamente placeholders. Rutas/clasificación §19B.

### 6. Lista de assets faltantes

Wordmark/lockup independiente si se requiere;21 identidades glyph/emoji sin asset propio; contratos/muestras para4 familias de botón, tabs, paneles, barras, HUD, estados de colección/logros/toast y ShopCard temporal/premium. No faltan recursos críticos para abrir pantallas en las pasadas finales; se trata de consolidar el kit artístico. Lista §19C.

### 7. Lista de elementos de la lámina visual maestra

Branding; paleta; tipografía; botones y estados; tabs y estados; paneles; barras; HUD normal/Bonus/urgente;33 iconos;5 mejoras temporales y5 permanentes; logros counter/flag/completado/pendiente/vacío/toast; comodín frente/reverso/5 rarezas/rombos/Elegir/miniatura/tooltip; colección frente/reverso/bloqueo/comprable/comprado/equipado; menú sin/con Continuar; gameplay/feedback; modales de §1; microanimaciones/keyframes. Una vez/variantes/ejemplos en §21.

### 8. Rutas de capturas generadas

**159 archivos:** `docs/captures/ui_audit/*.png`.35 prefijos ×4 sufijos +19 adicionales; índice con links §20. Auxiliares: `/tmp/opencode/Review_*.png`. Evidencia temporal: `/tmp/opencode/ui_audit_evidence.txt`.

### 9. Problemas visuales detectados

Debug superpuesto; Safe Area ausente en nueva partida/Debug; tooltip limitado al viewport; X crece con header; iconografía mixta y semánticas compartidas; feedback solapado; banner compartido; Saldo/Meta diferente del fill; popup con racha previa; precisión pequeña; StatCard ignora color; galería fija4; reverso Collection recortado; SVG con raster; docs históricas; controles Debug pequeños; TODOS LOS LOGROS filtrado; tooltips táctiles limitados; X de Mercado avanza. Evidencias y alcance §22.1.

### 10. Preguntas / ambigüedades

Aprobación final de branding/kit; glyphs frente a assets; estrella compartida suerte/Rep./Jackpot; Debug en lámina; dispositivos/DPI/notch; formato de entregables StyleBox/9-slice; originales editables de raster SVG. Preguntas completas §22.2.
