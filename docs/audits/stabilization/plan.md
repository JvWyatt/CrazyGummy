# Checkpoint de estabilización — 2026-12-14

## Reanudación

Trabajo solicitado por el usuario, sin commits ni publicación. Estado inicial de Git limpio.
Leer primero `../../../AGENTS.md`, `../../INFORME_GLOBAL.md`, `prompt_original.md`,
`requirements.json` y este archivo. Los estados de la matriz son conservadores:
abrir una interfaz o compilar no equivale a verificarla.

## Auditoría inicial

- Godot 4.7.2: `/home/jvwyatt/snap/godot/Godot_v4.7.2-stable_linux.x86_64`.
- 35 scripts de pruebas descubiertos; ejecutor con XDG_DATA_HOME aislado por test.
- Línea base lanzada con `tools/validation/run_checks.py`, salida en
  `/tmp/opencode/stabilization-baseline`. Resultado: 35/35 correctas.
- Arquitectura: siete autoloads; Main instancia SessionAccess y coordina pantallas
  persistentes; Debug FoldableContainer con DebugSession reversible; UI Theme único.
- Ya existen acceso Básico/Premium simulado, anuncio voluntario, tiquete perimetral,
  persistencia compatible, simulador de progresión, eventos, especializaciones y pools.
- Contradicción documental: README anuncia tiquetes infinitos al inicio, mientras
  el contrato actual especifica Básico. Prevalecen código y requisitos nuevos.
- No crear anuncios automáticos: la regla vigente los prohíbe.
- Revisar consumo por salida voluntaria: el requisito actual pide solo partidas perdidas.

## Orden técnico y controles

1. Completar inventario y matriz individual desde el prompt original; conservar línea base.
2. Reproducir cierre Debug mediante entrada real ratón/táctil y fijar regresión antes de corregir.
3. Consolidar sandbox y navegación/revisión persistente separada del progreso, reutilizando
   las instancias reales. Controlar restauración, modales, eventos y semillas.
4. Verificar políticas, tiquetes/indicador, anuncios y recompensas idempotentes.
5. Multiplicador económico central 1,30; pruebas de fórmulas y comparación reproducible.
6. Recorrido visual/funcional, progresión 100/101+, auditoría estructural y correcciones medidas.
7. Suite final después de limpieza; revisión independiente; auditoría literal del prompt.
8. Exportación Android Debug (no release), guía real de instalación y pruebas manuales.
9. Informe final con todos los estados, evidencias, totales y limitaciones reales.

## Registro de decisiones/cambios

- 2026-12-14: no se alterará identidad Android ni esquema/IDs canónicos; todas las
  pruebas se ejecutan con datos aislados. No se borrarán assets por sospecha.
- Se emplean sistemas existentes salvo el registro/navegación de revisión que falte.
  La selección de patrón se documentará antes de implementar cada sistema nuevo.
- Debug: fallo reproducido con entrada real (3/4 fallos); z_index no controla
  el hit test. Scrim ahora precede al Debug y no cierra al tocar; cierre explícito.
  Regresión corregida 4/4; ampliada después a tacto emulado y pulsaciones repetidas.
- Revisión: catálogo ejecutable + CanvasLayer 120, frente a duplicar pantallas.
  ConfigFile `debug_review.cfg` separado; nunca aprueba una vista al abrirla.
- Revisión independiente (agente general): riesgos en restauración durante juego,
  desactivación Premium sin sandbox, settings.cfg y cola de logros; se añaden
  restauración de presentación, snapshot de ajustes/logros y regresión dedicada.
- Economía: multiplicador central 1,30 aplicado una sola vez a siete familias de
  compra; conserva catálogos, recompensas, impuesto/meta, descuentos y redondeos.
- Política actual: consumir solo por `end_reason=failed`, incluso tras día 100;
  salida voluntaria y victoria sin consumo. Sustituye la regla anterior de quit.
- Android: plantilla 4.7.2 instalada; ADB no detecta dispositivo físico.

## Exclusiones

Ads comerciales/offline, Billing, Premium/restauración reales, sincronización externa,
auditorías legales/especializadas, políticas legales, instalación de skills, empaquetado
final, fichas y publicación quedan reservados para otra etapa.
