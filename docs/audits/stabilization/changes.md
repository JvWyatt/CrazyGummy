# Registro de cambios y decisiones — checkpoint de estabilización

Fecha: 2026-12-14. Verificado, commiteado (`61317d3`) y pusheado a `origin/main`. No se publicó ni empaquetó para producción.

## Cambios funcionales

| Área | Cambio | Decisión / alternativa rechazada | Evidencia |
|---|---|---|---|
| Debug | El scrim se inserta antes del panel y no cierra al tocarlo; se añade CERRAR explícito. | Se descartó subir `z_index`: ordena dibujo, no hit test. | `evidence/debug-repro.log`, `evidence/debug-fixed.log`, `tests/ui/test_debug_interaction.gd` |
| Revisión secuencial | Catálogo ejecutable con pantallas reales, barra en `CanvasLayer` separada y `ConfigFile` propio. | Se rechazó duplicar pantallas: se desactualizarían frente a las reales. | `src/ui/debug/review_catalog.gd`, `review_browser.gd`, `tests/ui/test_review_browser.gd` |
| Aislamiento Debug | Snapshots de partida, ajustes, logros, audio y política de acceso; restauración reversible. | Se rechazó modificar el progreso real para simplificar la revisión. | `src/ui/debug/debug_session.gd`, `tests/integration/test_debug_isolation.gd` |
| Acceso | Entorno de anuncios local (`online`/`available`), sin recompensas en cancelación/error/Premium. | No se integró ningún proveedor comercial. | `src/services/session_access.gd`, `tests/integration/test_access_edge_cases.gd` |
| Tiquetes | Consumo solo cuando `end_reason == "failed"`. | Se rechazó la regla anterior que consumía al salir voluntariamente. | `src/app/main.gd`, `evidence/final/independent_resolutions.txt` |
| Indicador | Silueta de tiquete, contador central, cinco segmentos de contorno y relleno progresivo. | Se rechazaron cinco iconos y una barra rectangular. | `src/ui/components/ticket_bar.gd`, `tests/ui/test_ticket_bar.gd`, `evidence/final/captures/` |
| Economía | `purchase_cost_multiplier = 1.30` centralizado, aplicado a herramientas, recetas, mejoras de partida, prestigio, ofertas y rerolls. | No se tocó recompensas, metas, impuestos ni fórmulas de progresión. | `src/services/stats_manager.gd`, `src/services/game_manager.gd`, `tests/gameplay/test_purchase_multiplier.gd` |
| Eventos especiales | Solo se alinearon textos `rule` con los `effects` ya existentes. | No se alteró ningún valor de difficulty/recompensa. | `evidence/final/day_orders_diff.txt`, `day_orders_decision.txt` |
| Documentación | README y guía de pruebas en teléfono actualizados; matriz, plan, inventario e informe final. | Se reutilizó `docs/audits/` en lugar de crear árboles paralelos. | `README.md`, `docs/audits/stabilization/` |
| Herramientas de verificación | `stabilization_tracking.py`, `stabilization_finalize.py` y `compare_balance.py` generan matriz, informe y comparación económica con evidencia obligatoria. | Se rechazó actualizar la matriz a mano: permitiría éxitos sin evidencia. | `tools/validation/`, `evidence/final/balance_comparison.json` |

## Decisiones de proceso

- No se alteraron identidad Android, esquema de guardado, IDs canónicos, señales ni UIDs.
- No se eliminaron recursos por inspección superficial; no hubo refactorización masiva.
- Los tests se ejecutaron con `XDG_DATA_HOME` aislado por prueba y el simulador con prefijo bajo `/tmp/opencode`.
- No se consideró válida una funcionalidad solo por compilar o abrir una pantalla: se exigió prueba o evidencia.
- No se marcaron como verificadas las pruebas que requieren teléfono; están en la guía y en la matriz como validación manual.
- La auditoría independiente se conserva en `final_independent_audit.md`, incluidos los hallazgos desestimados con justificación.

## Reservado para otra etapa

Anuncios comerciales, Billing, compras reales de Premium, restauración de compras, sincronización
en la nube, auditorías legales/privacidad, instalación de skills, empaquetado final y publicación.
Evidencia de no implementación: `evidence/final/exclusions_check.txt`.
