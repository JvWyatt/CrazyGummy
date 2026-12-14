# Acceso a negocios y monetización simulada

## Producto vigente — 13 de diciembre de 2026

Este apartado sustituye las políticas del registro histórico inferior.
Diseño acordado: `docs/design/2026-12-13-basico-premium.md`.

- Básico: cinco tickets; recuperación offline de uno cada **30 minutos** (de uno en uno). Solo
  una derrota o el cierre voluntario del negocio consumen uno, incluso después del día 100. Continuar es gratis.
- **No hay anuncios automáticos.** `request_ad(INTERSTITIAL)` siempre se rechaza.
- Dos incentivos voluntarios: `REWARDED` (+1 ticket hasta cinco) y
  `PRESTIGE_REWARDED` (un extra igual al prestigio de días jugados del negocio, ofrecido solo tras perder).
- Premium: tickets ilimitados, ningún anuncio, mismo extra ×2 sin anuncio, siempre pulsando el botón (nunca automático).
  No hay cambios de potencia, recetas, dinero ni logros por pagar.
- Activación, restauración y desactivación (volver a Básico) son **simulaciones locales**, sin precio real, tienda,
  red ni cobros. Activación requiere confirmación explícita «sin cobro».
- Perfil de acceso v2: conserva tickets/reloj/IDs de cierres y añade
  `simulated_premium` y `simulated_receipt`. Lee perfiles v1 sin borrar tickets.
  Los overrides Debug no forman parte de la titularidad persistida.
- `SaveManager.run_rewards[run_id]` fija importe y reclamación. La marca y el
  abono se escriben atómicamente; fallo de disco hace rollback. `last_result`
  sigue guardándose, pero ya no hay botón «Último negocio»: la recompensa duplicable **caduca al cerrar el resultado** (`expire_run_reward`); si no se duplica en ese momento, no se puede reclamar después.
- El extra no duplica saldo anterior, premios de logros ni días saltados; la
  base procede de `prestige_earned_this_run` al cerrar el negocio.
- Reiniciar progreso conserva el perfil de acceso, pero borra resultados y
  recompensas anteriores. Restaurar Premium no restaura progreso ni premios.

### Interfaz y Debug

- Menú: HUD de tickets en la cabecera, junto al botón de ayuda: una sola pieza con forma de ticket (esquinas y muescas laterales), número central y 5 segmentos que recorren su perímetro: dorado = ticket disponible, rosa = progreso de regeneración del siguiente; con 0 tickets, un «+» latente). Solo en Básico: Premium no muestra interfaz de tickets. Al tocarlo se abre el panel con el tiempo restante y la opción de anuncio; el «+» abre el panel con las opciones «ver anuncio» y «Premium». Sin botones permanentes de Premium. Derrota: botón opcional de duplicar recompensa (anuncio en Básico; en Premium directo, rotulado «Beneficio Premium»). Debug: las compilaciones de depuración arrancan siempre en Básico (aunque haya un Premium de prueba guardado) y el título del panel Debug muestra el modo; interruptor visible «Modo Premium» que alterna Básico/Premium sin tocar tickets ni reloj; el editor arranca como Básico (los tickets infinitos son opt-in en Monetización). El panel de anuncio es un marco vacío cerrable con X hasta integrar un proveedor (`SessionAccess.request_ad`/`resolve_ad`); solo las compilaciones de depuración pueden simular completarlo.
- Resultados: reclamación ×2, estado ya reclamado y acceso a Tickets.
- Acceso: anuncio por +1 ticket, tiempo de espera y consulta Premium.
- Anuncio simulado: completar explícitamente, cerrar/cancelar sin premio y,
  en builds Debug, simular fallo. Cambiar versión invalida callbacks pendientes.
- Debug: selector **Desarrollo / Básico / Premium**, selector de diez categorías,
  filtro de controles, acciones rápidas y restauración del sandbox. Las pruebas
  no se escriben en el guardado real. Básico de Debug fuerza la versión sin borrar
  una activación simulada existente; Restaurar todo recupera la política anterior.

### Frontera para proveedores futuros

`SessionAccess.ad_requested(id, kind)` sigue siendo la frontera del proveedor.
Hoy `AccessModal` presenta el simulador. Al integrar un SDK habrá que sustituir ese
consumidor y resolver **el mismo ID** con `COMPLETED`, `CANCELLED` o `FAILED`;
solo el callback de recompensa verificado debe completar una solicitud.
No conectar simultáneamente el simulador y un proveedor real.

`bind_prestige_rewards(lookup, claim)` inyecta consulta y liquidación atómica sin
acoplar SessionAccess a la economía. `bind_profile_writer(writer)` permite rechazar
la activación si no se puede persistir. La titularidad simulada NO debe aceptarse
como recibo comercial: falta integrar tienda, validación y restauración real.

Pruebas específicas: `tests/gameplay/test_session_access.gd` y
`tests/integration/test_premium_product.gd`. Capturas reproducibles:
`tools/captures/capture_premium.gd`, siempre con datos de usuario aislados.

### Evidencia de esta implementación

- Suite general: **34/34** correctas (`/tmp/opencode/premium-final`).
- Tras ampliar pruebas y corregir restauración del filtro: producto **38/0**,
  acceso **50/0**, Debug/físicas **117/0**
  (`/tmp/opencode/premium-final-focused2`).
- Auditoría estructural: **2253 comprobaciones, cero fallos**.
- Capturas renderizadas inspeccionadas de menú, Tickets, Premium, confirmación,
  anuncio, Resultados Básico/Premium y Debug; 720×1280, 720×960 y paneles a
  360×640. Scroll en paneles pequeños, cierre y acciones principales accesibles.
- Revisión Godot: sin nuevo autoload, callbacks de premio contextualizados e
  idempotentes, sandbox reversible, sin escritura de recursos compartidos.
- No probado en dispositivo físico ni con proveedor comercial. No se valida el
  balance de progresión con el incentivo ×2. No se modifica la biblioteca de audio.

## Registro histórico de la primera entrega (políticas sustituidas)

`SessionAccess` es un Node instanciable, **no un octavo autoload**. No conoce
GameManager, StatsManager, SaveManager, dinero, reputación ni Resistencia.
`access_modal.tscn` construye su UI con el Theme, `ContentSizedModal`, scroll táctil,
`CloseButton` e icono `GummyIcons.texture("tag")` existentes. No incorpora SDK,
compras, red, anuncios reales, nuevos assets ni generaciones de pago.

Patrón: perfil Dictionary versionado para el JSON existente; se descartan otro
archivo de guardado y Resources cargados desde datos de usuario. El modal no
concede premios por su cuenta: resuelve una solicitud del controlador.

## Contrato público

| API | Contrato |
|---|---|
| `initialize(profile)` | Perfil ausente `{}` = cinco tickets. Aplicar antes de conectar persistencia; no restaura solicitudes de anuncios ni overrides. |
| `capture_profile()` | Dictionary profundo, serializable JSON, `version: 1`; también refresca recuperación. |
| `set_clock(callable)` | Unix segundos, inyectar **antes** de initialize; por defecto reloj del sistema. |
| `set_debug_overrides(infinite, premium_demo, ads)` | Defaults `true, false, true`. Cancela solicitudes pendientes sin premio. No persiste una compra ficticia. |
| `is_unlimited()` | Premium o tickets infinitos de desarrollo. |
| `can_start_run()` | Comprobar solo al empezar **otro negocio**, no al continuar, comprar, golpear o empezar día. No consume. |
| `register_run_end(id, defeated, duration)` | `true` si primer cierre con ID no vacío; `false` si duplicado. La derrota consume uno si limitado; salida voluntaria no. Duración en segundos del negocio. |
| `refresh()` / `seconds_to_next_ticket()` | Recuperación perezosa y cuenta atrás; máximo cinco. No necesita `_process`. |
| `request_ad("rewarded" / "interstitial")` | ID no vacío si se acepta; `""` si se rechaza. Emite síncronamente `ad_requested(id, kind)`. Solo una pendiente. |
| `resolve_ad(id, "completed" / "cancelled")` | `true` solo una vez para una solicitud válida. ID viejo, ajeno o repetido no concede nada. Outcome desconocido no resuelve. |

Señales: `tickets_changed(tickets: int, unlimited: bool)`, `profile_changed()` y
`ad_requested(request_id: String, kind: String)`. Conectar la última **antes** de
solicitar anuncios. `tickets_changed` también sirve para cambios de política.

Reglas: perder negocio consume exactamente uno al cierre, también si ocurre tras
día 100 y el título del resultado dice exitoso. No usar `successful` para determinar
derrota: **usar `summary.end_reason == "failed"`**. Guardar/suspender no son cierres.
Salir voluntariamente sí puede registrarse como cierre `defeated=false`.

Primera derrota del perfil siempre sin interstitial; posteriores requieren negocio
de al menos 120 s y 180 s desde la última solicitud aceptada. Cerrar también inicia
ese cooldown: evita reabrirlo en bucle. `register_run_end` solo habilita la opción;
el integrador solicita una vez en su transición de resultados, nunca a mitad de día.
Rewarded es voluntario, sin cooldown, solo si faltan tickets y no hay acceso ilimitado.
Cerrar X/Atrás/liberar modal cancela: **nunca premia**. Solo
`RECIBIR TICKET (PRUEBA)` completa rewarded y da uno (hasta cinco). El interstitial
no premia, ni siquiera si otro consumidor lo resuelve con `completed`.
Premium elimina anuncios y límite; no llena artificialmente el saldo subyacente,
no añade buffs ni premios económicos. Los tickets sí pueden recuperarse naturalmente
mientras Premium está activo.

## Integración exacta pendiente (propiedad del integrador)

No se han modificado Main, GameManager, SaveManager, menú, Debug ni project.godot.

1. **Main:** añadir un hijo `SessionAccess` con el script y una instancia de
   `access_modal.tscn` debajo de `Modals` (CanvasLayer 50). Después de `_ready`,
   `access_modal.bind_access(session_access)`. Registrar `Modals/AccessModal/Panel`
   en SafeAreaLayout igual que los demás paneles. No duplicar la conexión de
   `ad_requested`: `bind_access` ya la instala.

2. **Carga/persistencia:** extender el diccionario de defaults y la migración
   compatible del guardado v3 con `session_access: {}`. Preservar esa clave al
   cargar y guardar; no reemplazar el resto del perfil. Tras carga:

   ```gdscript
   session_access.initialize(SaveManager.save_data.get("session_access", {}))
   session_access.profile_changed.connect(_persist_session_access)
   ```

   En `_persist_session_access`, capturar en memoria y usar `save_to_disk()`
   existente, o encolar un flush diferido para agrupar señales del mismo frame:

   ```gdscript
   SaveManager.save_data["session_access"] = session_access.capture_profile()
   SaveManager.save_to_disk()
   ```

   Capturar también antes del guardado global, al suspender/cerrar aplicación,
   tras inicialización (normaliza perfiles anteriores) y tras reset completo.
   **No** conectar `data_saved` otra vez a `save_to_disk`. Las lecturas que solo
   avanzan el high-water no emiten cambios cada segundo; ese checkpoint al
   suspender es necesario para conservar la protección temporal.

3. **Menú:** Jugar valida `can_start_run()` antes de reiniciar stats o crear negocio.
   Si devuelve false, abrir `access_modal.open_modal()` y no llamar a start_game.
   Continuar negocio guardado no usa esta puerta ni cobra un ticket. Añadir botón
   Tickets (tag, no corazón/Resistencia), que abre el mismo modal, y etiqueta
   `Tickets: N/5` / `Tickets ilimitados`, conectada a `tickets_changed`. Refrescar
   al abrir menú y al recuperar foco. No desactivar la única vía para abrir tickets.

4. **Cierre:** reutilizar `GameManager.run_id` estable (ya generado con Crypto y
   guardado en instantánea); conservarlo al continuar. En el handler de `run_ended`:

   ```gdscript
   var defeated := str(summary.get("end_reason", "quit")) == "failed"
   var accepted := session_access.register_run_end(GameManager.run_id, defeated, run_elapsed_seconds)
   if accepted and defeated:
       session_access.request_ad("interstitial")
   ```

   No conectar el modal a `order_completed`. La duración debe acumular **tiempo
   real de juego del negocio**, no multiplicar días por 60 ni usar reloj Unix:
   usar ticks monotónicos, excluir pausa/mercado y persistir acumulado con la
   instantánea para continuar sin falsear el umbral. Si se opta por interstitial
   al salir de Resultados, solicitar ahí una sola vez antes de iniciar otro negocio.
   No pedirlo durante una transición en la que otro modal lo oculte.

5. **Debug:** tres switches `Tickets infinitos`, `Premium (prueba)`,
   `Anuncios simulados`; llamar a `set_debug_overrides(...)` con los tres valores.
   Premium manda aunque el switch de anuncios siga activo. Defaults solicitados:
   tickets infinitos ON, Premium OFF, anuncios ON. No añadir botón de comprar,
   precios ni restauración de compras: no existe transacción real. Al cambiar
   overrides cerrar el modal abierto para que no muestre una solicitud invalidada.

6. **Navegación:** el integrador debe incluir este modal en su despacho de Atrás
   (llamar `close_modal` antes de navegar al menú); no ocultarlo externamente con
   `hide()` mientras hay un anuncio. `modal_closed` no inicia automáticamente runs
   ni reanuda días: el propietario decide según el estado previo. No volver a
   llamar `show_ad` manualmente después de `request_ad`.

## Persistencia y límites deliberados

- `high_water` no disminuye, ni siquiera al reiniciar con reloj atrasado. El
  contador queda congelado hasta alcanzar la marca previa; no se dobla recuperación.
- Un máximo de cinco descarta tiempo sobrante cuando se llena: no hay tickets
  acumulados ocultos ni recuperación inmediata tras estar horas al máximo.
- Recuperación parcial se conserva al perder otro ticket o completar rewarded.
- La protección es **básica y local**: no detecta editar JSON, adelantar reloj o
  restaurar una copia antigua; no es validación de servidor ni compra verificable.
- `closed_runs` conserva todos los IDs para idempotencia también tras reinicio;
  crece con negocios cerrados. No podar sin una estrategia de secuencia estable
  que rechace callbacks históricos. IDs de anuncios pendientes no se persisten.
- Mutaciones públicas (`tickets`, overrides) están destinadas a lectura; usar API
  para escribir. El integrador es responsable de guardar el perfil oportunamente.
- No hay un archivo de perfil separado ni acceso a `user://` en este controlador.

## Verificación y revisión

Skills cargadas: save-load, godot-ui, godot-code-review. Revisión: composición
sin autoload adicional, señales tipadas, sin economía, sin async de premios,
resolución idempotente, callbacks invalidados al cambiar política. El cuerpo usa
scroll, con X y CTA fuera para seguir disponibles en pantallas pequeñas.

`tests/gameplay/test_session_access.gd`: **50 comprobaciones, cero fallos** en
Godot 4.7.2; controlador, JSON roundtrip, offline, rollback persistido, primera
derrota, umbrales/cooldown, duplicados, Premium, ads OFF, rewarded cancelado/
completado, modal real y ajuste headless a 720×1280, 720×960 y 360×640.

Comando reproducible dentro del proyecto (siempre datos aislados):

```bash
XDG_DATA_HOME=/tmp/opencode/session-access-test-data /home/jvwyatt/snap/godot/Godot_v4.7.2-stable_linux.x86_64 --headless --path . --script tests/gameplay/test_session_access.gd
```

También ejecutado en proyecto mínimo `/tmp/opencode/session-access-isolated`
sin autoloads: 50/0 y sin fugas. El arranque del proyecto completo emite al salir
una fuga de `menu_music.ogg` de SoundManager, ajena a este bloque. No se afirma
validación visual mediante capturas ni pruebas de integración Main que aún no existe.
