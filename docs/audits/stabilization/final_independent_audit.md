# Auditoría final independiente — 2026-12-14

Agente general, solo lectura. No editó archivos, no hizo commits y no ejecutó la suite
completa. Revisó prompt, matriz, plan, inventario, evidencia, diffs y código clave.
Sus hallazgos se conservan aquí junto con la resolución aplicada.

| Hallazgo | Severidad | Resolución |
|---|---|---|
| Matriz y reporte final aún no reflejaban el estado real (309 pendientes, 0 validación manual, sin `final_report.md`). | Alta | Se generan el informe final y la matriz definitiva desde `requirements.json`, con estados reales, evidencias y porcentaje recalculado. Requiere los logs finales de pruebas. |
| No había requisitos marcados como `Requiere validación manual` aunque no hay teléfono conectado. | Alta | La matriz final marca explícitamente la interacción táctil real, suspensión Android, audio percibido, rendimiento térmico, notch/teclado e instalación/arranque en dispositivo. Evidencia: `evidence/final/adb_devices.log` y `phone_test_guide.md`. No se cuentan como verificados. |
| Presunto cambio de recompensas/dificultad en `day_orders.gd` fuera del multiplicador de compras. | Media | Desestimado tras diff: solo cambiaron textos `rule` para que coincidan con los `effects` preexistentes; no cambió ningún `effects`. Evidencia: `evidence/final/day_orders_diff.txt` y `day_orders_decision.txt`. |
| Presunto inicio de gameplay con 0 tiquetes en revisión secuencial. | Media | Desestimado por orden de código: `review_browser.gd:123-126` fija 5 tiquetes antes de `_on_start_game_requested()`. Evidencia: `evidence/final/review_ticket_order_check.txt`. Queda reforzado con regresión dirigida. |
| El scrim del Debug podría bloquear la interfaz principal. | Media | Diseño intencionado: bloquea la interfaz subyacente **mientras el Debug está abierto**, evita cierres accidentales y se retira al plegar. La interfaz principal queda libre tras CERRAR; se documenta para validación manual en teléfono. |
| Aislamiento/audio/restauración sin logs finales. | Media | No se marcan como verificados hasta que se copien los logs finales. La guía pide expresamente probar apertura durante gameplay, ajustes/audio, Premium y restauración. |
| Exclusiones de publicación sin trazabilidad por requisito. | Baja | `evidence/final/exclusions_check.txt` documenta la inspección de `src/`, `project.godot` y `export_presets.cfg`: no hay SDK de ads/Billing ni llamadas de red comercial. Los REQ excluidos quedan `No aplicable`. |

## Nota sobre el consumo de tiquetes

El auditor confirmó en código que el consumo ocurre solo con `end_reason == "failed"`:
victoria y salida voluntaria no consumen; guardar/salir no emite fin de partida.
No lo aceptó como verificado final sin logs y prueba física. La matriz final refleja
esa distinción: lógica verificada automáticamente, suspensión/reanudación y sesión real
en teléfono como validación manual.
