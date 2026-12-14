# Revisión independiente — 2026-12-14

Agente general, solo lectura; revisión solicitada expresamente por el usuario.
Inspección independiente con `godot-code-review`; no realizó commits ni ediciones.

## Hallazgos de la primera pasada

| Prioridad | Hallazgo | Estado de la evidencia original | Corrección y control añadido |
|---|---|---|---|
| P1 | Restaurar snapshot PLAYING/activo y mostrar menú deja reloj oculto | Inspección; reproducción propuesta | Snapshot de visibilidad y restauración conjunta de gameplay/estado; `test_debug_isolation` |
| P1 | Desactivar Premium guardado desde Debug sin iniciar sandbox | Inspección del escritor real | `session.begin()` antes de desactivar; texto explícito sandbox |
| P2 | SettingsManager escribe ajustes de prueba y no restaura buses | Inspección | Bloqueo durante grupo temporal, snapshot ConfigFile y aplicación de audio al restaurar |
| P2 | Cola `_recent_unlocks` de prueba contamina resumen real | Inspección | Snapshot y restauración de variables de AchievementManager |
| Cobertura | La regresión inicial Debug solo ejecuta ratón | Prueba 4/4 y lectura | Añadido toque + ratón emulado y pulsaciones repetidas |

Pruebas ejecutadas por el revisor, datos aislados, Godot 4.7.2:
SessionAccess 50/0, Premium 38/0, Debug/físicas 117/0, interacción Debug inicial 4/0.
No equivalen a prueba física Android ni a validación de las correcciones posteriores.

## Riesgo adicional no confirmado

Audio de Debug carecía de snapshot de SFX; la restauración ahora detiene las voces
del pool y selecciona música del contexto original. La escucha y mezcla finales
en altavoz del teléfono siguen necesitando validación humana.

La revisión final debe volver a comprobar estos puntos contra los logs finales,
no dar por cerrado un hallazgo por la mera presencia del código.
