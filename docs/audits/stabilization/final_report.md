# Informe final de estabilización — 2026-12-14

> **Ajuste posterior:** por preferencia del usuario, el indicador vuelve al anillo
> circular con icono centrado (`2c444aa`). Las cifras, capturas, matriz y APK de
> este informe describen el checkpoint original de silueta; no certifican el ajuste.
> Véase `changes.md`, «Ajuste posterior solicitado: indicador circular».

## A. Resumen general

### Estado inicial

Proyecto Godot 4.7.2 con 35 pruebas en verde como línea base, siete autoloads, guardado
versionado y sistemas ya implementados de acceso, tiquetes, eventos y simulación.
Existía un defecto reproducido en el Debug: la interacción con sus controles lo cerraba.
La documentación describía tiquetes infinitos mientras el contrato vigente exige modo Básico.

### Estado final

Checkpoint de estabilización sin publicar. Debug reparado, revisión secuencial de pantallas
reales, modalidades simuladas consolidadas, tiquetes con silueta propia, publicidad simulada
endurecida, multiplicador económico central 1,30, suite completa ejecutada y APK Debug
reexportado. Sin commits hasta la autorización expresa del usuario; posteriormente se
commiteó y se hizo push a `origin/main` tras la verificación final.

### Principales mejoras

- Cierre real del Debug y barra de revisión secuencial sobre componentes reales, con registro propio.
- Sandbox reversible: partida, ajustes, logros, audio y política de acceso quedan intactos al restaurar.
- Indicador de tiquete único con cinco segmentos de contorno y relleno progresivo.
- Anuncios simulados con entorno controlado y sin recompensas en cancelación, error o Premium.
- Multiplicador de compras centralizado y reversible; recompensas, metas e impuestos intactos.
- Documentación de trazabilidad, guía de pruebas en teléfono y evidencia consolidada.

### Problemas corregidos

- Cierre accidental del Debug por hit test del scrim (antes 3/4 fallos; después 6/6).
- Consumo de tiquetes por salida voluntaria; ahora solo se consume en `end_reason == "failed"`.
- Aislamiento incompleto de ajustes, logros y audio durante la revisión Debug.
- Textos de eventos especiales que no coincidían con sus efectos reales; sin cambio de balance.
- Falsos positivos de nomenclatura al buscar `.get_slice(`/`.slice(`.

### Estado de estabilidad

La automatización queda en verde; la estabilidad en dispositivo físico está condicionada a la
guía de `phone_test_guide.md`. No se inventaron resultados de teléfono: `adb devices` no
encontró dispositivo y esos requisitos figuran como validación manual.

### Resultado de la compilación de desarrollo

APK Debug generado en `/tmp/opencode/CrazyGummy-stabilization-debug.apk`, firmado,
`com.crazyfruit.game`, `versionCode=4`, `versionName=0.6`, `arm64-v8a`,
SHA-256 `74865a22d7ec5bf90a04c35b8f4edfd256c107d2c19c3fef528979158b0fbbe2`.
No se hizo empaquetado de producción.

## B. Matriz final de cumplimiento

Total: 411. Aplicables: 385. Verificados: 378.
Porcentaje de cumplimiento sobre aplicables: **98.18 %**.

- No aplicable: 26
- Requiere validación manual: 7
- Verificado correctamente: 378

La tabla completa con los 411 identificadores, criterios, evidencias y estados está en
`matrix.md`; la versión extensible con todos los campos está en `requirements.json`.

## C. Cambios realizados

Ver `changes.md` para la tabla completa de cambios, decisión tomada y alternativa rechazada.
Resumen: Debug y revisión, sandbox, acceso/tiquetes/ads, economía, indicador visual,
documentación y evidencia. Archivos eliminados: ninguno. No se hicieron refactorizaciones
masivas ni se borraron recursos por inspección superficial.

### Decisiones técnicas y de diseño

- Reutilizar pantallas reales en vez de duplicarlas para el Debug.
- Corregir el hit test del scrim en lugar de elevar `z_index`.
- Registro de revisión separado del guardado del juego; abrir no aprueba.
- `purchase_cost_multiplier = 1,30` como única frontera de costes.
- Consumo de tiquete ligado a derrota real, no a abandono.

### Diferencias respecto a las instrucciones originales

No se amplió el alcance hacia publicación. Se aclararon textos de eventos para que coincidesen
con efectos preexistentes (sin cambio de balance). Se documentó que el scrim bloquea la UI
subyacente solo mientras el Debug está abierto. Las pruebas de teléfono quedan como
validación manual; no se afirma que se ejecutaron.

## D. Resultados de pruebas

### Pruebas exitosas

Suite final completa en `evidence/final/final-suite/`; rerun dirigido en
`evidence/final/ticket-shape2/`; regresiones nuevas de Debug, revisión, aislamiento,
acceso y multiplicador; línea base en `evidence/baseline/`.

### Pruebas fallidas

Ninguna pendiente en el estado final. Los fallos intermedios reproducidos y corregidos
quedan documentados en `evidence/debug-repro.log`, `debug-fixed.log` y `changes.md`.

### Pruebas no ejecutadas

Pruebas físicas en teléfono: instalación/arranque, tacto real, suspensión Android, audio
percibido, rendimiento térmico, notch y teclado. Motivo: no hay dispositivo conectado
(`evidence/final/adb_devices.log`). Procedimiento: `phone_test_guide.md`.

### Evidencias

`docs/audits/stabilization/evidence/` contiene línea base, reproducción/corrección Debug,
logs finales, metadatos del APK, capturas en cuatro resoluciones, comparación económica
e inspección de exclusiones.

### Comparación del balance económico

# Comparación del balance económico

Condiciones idénticas: semillas y perfiles iguales; único cambio el multiplicador de compras.
Multiplicador: 1.0 → 1.3.
Semillas por celda: 2; partidas por campaña: 4; límite: 120 días.

| Perfil | Estrategia | Victoria antes/después | Mejor día antes/después | Dinero mediano antes/después | Prestigio mediano antes/después |
|---|---|---|---|---|---|
| competente | inversion | 100% / 100% | 120 / 120 | 4948021702248 / 4940113131190 | 281.3 / 284.2 |
| competente | potencia | 100% / 100% | 120 / 120 | 2061698474015 / 1319847328754 | 280.3 / 289.8 |
| experto | inversion | 100% / 100% | 120 / 120 | 4372174229245 / 4464920521530 | 280.3 / 283.2 |
| experto | potencia | 100% / 100% | 120 / 120 | 1661615922820 / 1605380815292 | 280.3 / 283.2 |
| principiante | inversion | 0% / 0% | 1 / 1 | 3 / 3 | 1.5 / 1.5 |
| principiante | potencia | 0% / 0% | 1 / 1 | 3 / 3 | 1.5 / 1.5 |

Interpretación: en los perfiles competente y experto se preserva la llegada al día 100 y la continuidad posterior con ambos multiplicadores. El perfil principiante fracasa en el día 1 en las dos condiciones, por lo que no hay regresión atribuible al cambio. Las variaciones de dinero y prestigio quedan dentro del ruido del proxy; el multiplicador encarece compras sin alterar recompensas, metas ni impuestos.

Límites: proxy de contactos, sin gesto real ni rendimiento móvil; dos semillas y cuatro partidas por campaña no permiten afirmar significancia estadística.

Datos crudos: `evidence/final/balance_comparison.json`. Parámetros: {"seeds_per_cell": 2, "runs_per_campaign": 4, "day_limit": 120, "multiplier_before": 1.0, "multiplier_after": 1.3, "profiles": ["competente", "experto", "principiante"], "strategies": ["inversion", "potencia"]}.

### Resultados de revisión visual

Galería secuencial con 1.800 comprobaciones automatizadas y capturas en 720x960,
720x1280, 720x1600 y 960x1280. La aprobación estética y táctil definitiva requiere teléfono.

### Regresiones detectadas y corregidas

Cierre Debug, aislamiento de ajustes/logros/audio, doble consumo de recompensas,
nomenclatura obsoleta y consumo de tiquete al salir voluntariamente. Todas con regresión
dedicada y logs conservados.

## E. Guía de pruebas en el teléfono

| # | Comprobación |
|---|---|
| 1 | Abrir en Básico; tiquete junto a Información; no pulsar Reiniciar sobre el perfil real. |
| 2 | Debug: alternar Básico/Premium, selector y scroll; CERRAR pliega sin cerrar al tocar contenido. |
| 3 | Revisión secuencial: Anterior/Siguiente/Cerrar, selector, estado y notas. |
| 4 | Registro: estados, observaciones, guardar nota, repetir y semilla; mover barra si tapa controles. |
| 5 | Tiquetes 0/5 a 5/5 y regeneración 50 %; comprobar silueta y sin solapes. |
| 6 | Derrota consume uno; victoria y salida voluntaria no; Premium ilimitado. |
| 7 | Anuncio: X cancela sin premio; completar da +1; fallo/no conexión no premia. |
| 8 | Resultados: duplicación en Básico vía anuncio y beneficio directo en Premium. |
| 9 | Mercado: cuatro pestañas, compras y equipamiento con factor 1,30. |
| 10 | Día 100 y continuidad 101+; guardar/salir y suspender/reanudar. |
| 11 | CERRAR revisión y RESTAURAR TODO; comprobar progreso original. |
| 12 | Sesión prolongada: gestos rápidos, audio, calor, FPS, notch y teclado. |

Procedimiento completo y comandos de instalación: `phone_test_guide.md`.
Controles reales: toques/pulsaciones sobre botones, desplazamiento vertical en listas y
barra de revisión; no hay atajos de teclado documentados en el juego.

## F. Pendientes

1. **Requisitos de esta etapa que no pudieron completarse:** ninguno dentro de lo ejecutable
   sin dispositivo; las partes dependientes de teléfono están en el apartado 2.
2. **Validación manual en teléfono:** REQ-089, 169, 188, 303, 304, 307, 308 y comprobaciones
   de la guía. Causa: sin dispositivo ADB. Impacto: no se puede certificar tacto real, ciclo
   de vida Android, audio percibido ni rendimiento térmico. Prioridad: alta antes de publicar.
   Resolución: seguir `phone_test_guide.md`, marcar hallazgos en el registro de revisión.
3. **Mejoras adicionales recomendadas:** revisar los avisos de ObjectDB/resources al cerrar
   cabeceras/capturas, ampliar cobertura de audio en dispositivo y automatizar más gestos reales.
4. **Reservado para futura etapa de publicación:** anuncios comerciales, Billing, compras y
   restauración reales, sincronización en la nube, documentación legal/privacidad, empaquetado
   final y tienda. No implementados; no cuentan como incumplimientos de esta etapa.

## G. Dictamen final

**Listo para pruebas con limitaciones documentadas.** La automatización y la compilación de
desarrollo están en verde y no hay regresiones pendientes que puedan resolverse aquí. La
certificación definitiva depende de la validación manual en teléfono indicada arriba.

## Matriz individual de requisitos

| ID | Requisito | Estado | Evidencia | Observaciones |
|---|---|---|---|---|
| REQ-001 | Revisa, planifica, mejora, corrige, optimiza y verifica integralmente el videojuego existente, hasta obtener una versión de desarrollo estable, organizada y funcional que pueda probar personalmente en el teléfono. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-002 | Actúa con los estándares de un estudio profesional de desarrollo de videojuegos. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-003 | No presupongas cómo está construido el proyecto. Inspecciona su arquitectura, funcionalidades, documentación, recursos, herramientas y estado actual antes de decidir cómo implementar los requisitos. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-004 | Adapta las soluciones a la realidad del proyecto, reutilizando los sistemas existentes siempre que sea conveniente. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-005 | El objetivo de esta etapa no es publicar el videojuego, sino terminar y estabilizar las mejoras pendientes para establecer un nuevo checkpoint de desarrollo. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-006 | Durante esta etapa: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-007 | Implementa todas las mejoras funcionales, visuales, estructurales y de calidad indicadas en este documento. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/; evidence/final/exclusions_check.txt |  |
| REQ-008 | Utiliza las skills y herramientas que ya estén disponibles en el entorno. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/; evidence/final/exclusions_check.txt |  |
| REQ-009 | Conserva las funcionalidades existentes que funcionen correctamente. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/; evidence/final/exclusions_check.txt |  |
| REQ-010 | Protege el progreso, los datos guardados y los cambios previos del usuario. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/; evidence/final/exclusions_check.txt |  |
| REQ-011 | Resuelve autónomamente los problemas técnicos relacionados con el alcance. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/; evidence/final/exclusions_check.txt |  |
| REQ-012 | No realices commits sin autorización. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/; evidence/final/exclusions_check.txt |  |
| REQ-013 | Quedan expresamente fuera de esta etapa: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-014 | Integración de publicidad comercial real. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-015 | Descarga y almacenamiento de anuncios comerciales para funcionamiento offline. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-016 | Integración de Google Play Billing. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-017 | Compras reales de Premium. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-018 | Restauración real de compras mediante Google Play. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-019 | Sincronización del progreso mediante servicios externos. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-020 | Auditorías especializadas de seguridad y cumplimiento legal. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-021 | Elaboración de políticas de privacidad y documentos legales. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-022 | Búsqueda, descarga e instalación de nuevas skills. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-023 | Empaquetado definitivo para producción. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-024 | Preparación de fichas de tiendas. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-025 | Publicación. | No aplicable | plan.md; evidence/final/exclusions_check.txt | Elemento expresamente reservado para la fase de publicación; no implementado. |
| REQ-026 | Conserva estos elementos como pendientes de una futura etapa, sin comenzar su implementación. | Verificado correctamente | plan.md; changes.md; evidence/final/exclusions_check.txt |  |
| REQ-027 | Sí está permitida la compilación de desarrollo necesaria para probar el videojuego en el teléfono. | Verificado correctamente | plan.md; changes.md; evidence/final/apk_metadata.txt; evidence/final/final-apk-export.log; phone_test_guide.md |  |
| REQ-028 | Antes de modificar el código: | Verificado correctamente | plan.md; inventory.md; evidence/baseline/ |  |
| REQ-029 | 1. Inspecciona el proyecto, su arquitectura, documentación e instrucciones internas. | Verificado correctamente | plan.md; inventory.md; evidence/baseline/ |  |
| REQ-030 | 2. Identifica todos los sistemas, mecánicas, interfaces, paneles, estados, eventos, recursos y funcionalidades existentes. | Verificado correctamente | plan.md; inventory.md; evidence/baseline/ |  |
| REQ-031 | 3. Revisa las skills disponibles y utiliza aquellas que resulten apropiadas. | Verificado correctamente | plan.md; inventory.md; evidence/baseline/ |  |
| REQ-032 | 4. Identifica errores, inconsistencias, duplicidades y problemas estructurales. | Verificado correctamente | plan.md; inventory.md; evidence/baseline/ |  |
| REQ-033 | 5. Ejecuta las pruebas disponibles y establece una referencia del estado inicial. | Verificado correctamente | plan.md; inventory.md; evidence/baseline/ |  |
| REQ-034 | 6. Determina qué requisitos ya están implementados, cuáles necesitan correcciones y cuáles todavía no existen. | Verificado correctamente | plan.md; inventory.md; evidence/baseline/ |  |
| REQ-035 | 7. Establece un plan técnico ordenado por dependencias. | Verificado correctamente | plan.md; inventory.md; evidence/baseline/ |  |
| REQ-036 | No te limites a los ejemplos mencionados en este documento. Descubre las particularidades del videojuego mediante la inspección del proyecto real. | Verificado correctamente | plan.md; inventory.md; evidence/baseline/ |  |
| REQ-037 | No termines después de elaborar el plan. Continúa con su ejecución. | Verificado correctamente | plan.md; inventory.md; evidence/baseline/ |  |
| REQ-038 | Este sistema debe mantenerse activo durante todo el trabajo. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-039 | Conserva dentro del proyecto: | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-040 | Una copia íntegra de este prompt. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-041 | Una matriz maestra de requisitos. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-042 | El plan de implementación. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-043 | El registro de cambios y decisiones. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-044 | Los resultados de las pruebas y sus evidencias. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-045 | El informe final. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-046 | Utiliza la estructura documental existente cuando sea apropiado. Evita documentación duplicada. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-047 | Los registros deben permitir recuperar el trabajo después de una interrupción, una nueva sesión o una compactación del contexto. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-048 | Descompón cada instrucción de este prompt en requisitos individuales con identificadores únicos. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-049 | No agrupes varias instrucciones independientes bajo un único requisito genérico. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-050 | Cada requisito debe registrar: | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-051 | Utiliza estados diferenciados: | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-052 | Pendiente. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-053 | En implementación. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-054 | Implementado sin verificar. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-055 | En verificación. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-056 | Verificado correctamente. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-057 | Parcialmente implementado. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-058 | Fallido. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-059 | Bloqueado. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-060 | Requiere validación manual. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-061 | No aplicable, con justificación. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-062 | Solo contabiliza como completados los requisitos verificados correctamente. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-063 | Para cada requisito: | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-064 | 1. Inspecciona su estado actual. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-065 | 2. Define criterios de aceptación objetivos. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-066 | 3. Implementa o corrige. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-067 | 4. Ejecuta las pruebas correspondientes. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-068 | 5. Comprueba su integración con otros sistemas. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-069 | 6. Detecta posibles regresiones. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-070 | 7. Corrige los errores encontrados. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-071 | 8. Repite las pruebas. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-072 | 9. Registra las evidencias. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-073 | 10. Actualiza la matriz. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-074 | 11. Avanza al siguiente requisito únicamente después de superar su control. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-075 | Si un requisito falla, corrígelo antes de avanzar a tareas que dependan de él. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-076 | Si existe un bloqueo real, documéntalo y continúa únicamente con tareas independientes. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-077 | No consideres una funcionalidad correcta simplemente porque el código compila o porque el componente existe. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-078 | Si una modificación posterior rompe un requisito previamente verificado, reábrelo y vuelve a comprobarlo. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-079 | Actualmente existe un problema con el Debug: al abrirlo e intentar interactuar con sus controles, se cierra inesperadamente. | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-080 | Investiga y corrige la causa real, revisando eventos táctiles, propagación de eventos, capas de interacción, overlays, gestión del foco y mecanismos de apertura y cierre. | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-081 | Comprueba que: | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-082 | El Debug se abra correctamente. | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-083 | Permanezca abierto mientras se interactúa con él. | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-084 | Todos sus controles funcionen. | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-085 | Sea posible alternar entre Básico y Premium. | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-086 | No se cierre accidentalmente. | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-087 | Pueda cerrarse correctamente mediante los controles previstos. | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-088 | No bloquee la interfaz principal. | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-089 | Funcione correctamente mediante interacción táctil. | Requiere validación manual | evidence/final/adb_devices.log; phone_test_guide.md; src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/ | La lógica automatizada y las capturas no sustituyen la prueba en teléfono; ver phone_test_guide.md y evidence/final/adb_devices.log. |
| REQ-090 | Conserva y verifica las funcionalidades útiles que ya tenga. | Verificado correctamente | evidence/debug-repro.log; evidence/debug-fixed.log; tests/ui/test_debug_interaction.gd; evidence/final/final-suite/ |  |
| REQ-091 | Amplía el Debug para poder comprobar todo el videojuego sin necesidad de jugar partidas completas o alcanzar manualmente determinadas condiciones. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-092 | Descubre todos los elementos existentes que puedan revisarse o simularse, incluyendo: | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-093 | Pantallas y escenas. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-094 | Paneles y ventanas emergentes. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-095 | Victoria y derrota. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-096 | Resultados y recompensas. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-097 | Eventos especiales. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-098 | Tiendas y mejoras. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-099 | Confirmaciones y advertencias. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-100 | Tutoriales. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-101 | Animaciones y transiciones. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-102 | Estados de tiquetes. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-103 | Publicidad simulada. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-104 | Estados Básico y Premium. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-105 | Estados normales, excepcionales y límite. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-106 | Cualquier otro elemento identificado en el proyecto. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-107 | Esta lista no es exhaustiva. El inventario debe construirse a partir del videojuego real. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-108 | Permite acceder directamente a los elementos identificados utilizando preferentemente los componentes reales del videojuego y datos de prueba representativos. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-109 | Incluye las variantes relevantes de cada elemento y permite comprobar sus interacciones cuando sea posible. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-110 | Evita crear copias visuales independientes que puedan quedar desactualizadas respecto a las interfaces reales. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-111 | Implementa un modo de revisión con: | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-112 | Botón Anterior. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-113 | Botón Siguiente. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-114 | Botón Cerrar claramente visible y accesible. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-115 | Nombre del elemento actual. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-116 | Identificación de su variante o estado. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-117 | Indicador de posición respecto al total. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-118 | Acceso directo a elementos específicos. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-119 | Estado de revisión. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-120 | Los controles deben permanecer accesibles incluso cuando se previsualicen ventanas modales y no deben interferir innecesariamente con el elemento inspeccionado. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-121 | Permite identificar y registrar elementos: | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-122 | Pendientes de revisar. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-123 | Revisados correctamente. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-124 | Con errores. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-125 | Pendientes de una segunda revisión. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-126 | Permite añadir observaciones y repetir las comprobaciones. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-127 | No marques automáticamente un elemento como correcto por el simple hecho de abrirlo. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-128 | Conserva, mejora o incorpora, según corresponda: | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-129 | Alternancia Básico/Premium. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-130 | Control de tiquetes. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-131 | Simulación de publicidad. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-132 | Simulación de recompensas. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-133 | Simulación de compras Premium. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-134 | Control de recursos. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-135 | Pruebas de progresión. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-136 | Simulación de eventos y pools. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-137 | Estados excepcionales. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-138 | Semillas reproducibles para sistemas aleatorios. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-139 | Las pruebas Debug deben estar aisladas del progreso real y no provocar pérdidas de datos, recompensas accidentales ni modificaciones permanentes injustificadas. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; evidence/final/final-suite/ |  |
| REQ-140 | Revisa y consolida ambas modalidades utilizando mecanismos locales y simulados. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-141 | Sistema limitado de tiquetes. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-142 | Indicador de tiquetes visible. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-143 | Publicidad simulada según las reglas establecidas. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-144 | Recuperación de tiquetes mediante anuncios recompensados simulados. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-145 | Duplicación de recompensas mediante anuncios recompensados simulados. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-146 | Acceso a toda la progresión del videojuego. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-147 | Partidas ilimitadas. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-148 | Ausencia de restricciones de tiquetes. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-149 | Ocultamiento completo de la interfaz de tiquetes. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-150 | Ausencia de publicidad. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-151 | Duplicación directa de recompensas sin anuncios. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-152 | Identificación clara de este beneficio Premium. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-153 | Acceso a toda la progresión. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-154 | Comprueba que sea posible cambiar entre ambas modalidades desde Debug sin reiniciar el videojuego, perder progreso, alterar saldos o generar recompensas indebidas. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-155 | Las interfaces y restricciones deben actualizarse correctamente. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-156 | Mantén esta funcionalidad como simulación de desarrollo. No implementes compras comerciales reales. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; evidence/final/final-suite/; changes.md |  |
| REQ-157 | En Básico: | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-158 | Capacidad máxima de cinco tiquetes. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-159 | Consumo de un tiquete por partida perdida. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-160 | Las victorias no consumen tiquetes. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-161 | Regeneración de un tiquete cada 30 minutos. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-162 | Detención de la regeneración al alcanzar el máximo. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-163 | Recuperación mediante anuncios recompensados simulados. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-164 | Gestión correcta de la ausencia de tiquetes. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-165 | Imposibilidad de superar el máximo o tener cantidades negativas. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-166 | En Premium: | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-167 | Sin restricciones ni consumo de tiquetes. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-168 | Ocultamiento completo de las interfaces asociadas. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-169 | Comprueba la persistencia y regeneración al cerrar, abrir, suspender y reanudar el videojuego, incluyendo periodos prolongados sin conexión. | Requiere validación manual | evidence/final/adb_devices.log; phone_test_guide.md; evidence/final/final-suite/ | La lógica automatizada y las capturas no sustituyen la prueba en teléfono; ver phone_test_guide.md y evidence/final/adb_devices.log. |
| REQ-170 | El indicador debe: | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-171 | Ser compacto. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-172 | Ubicarse junto al botón de Información. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-173 | Mantener la estética del videojuego. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-174 | Tener la silueta de un tiquete. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-175 | Mostrar el contador en el centro. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-176 | Tener el perímetro dividido en cinco segmentos que sigan la silueta del tiquete. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-177 | Representar los tiquetes disponibles mediante segmentos llenos. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-178 | Representar los tiquetes consumidos mediante segmentos vacíos. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-179 | Mostrar la regeneración mediante el llenado progresivo del segmento correspondiente. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-180 | Funcionar como un único botón interactivo. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-181 | Ocultarse completamente en Premium. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-182 | No sustituyas este diseño por cinco iconos independientes ni por una barra rectangular convencional. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-183 | Al pulsar el indicador, debe ser posible consultar y gestionar los tiquetes mediante la interfaz correspondiente. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-184 | Verifica visual y funcionalmente: | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-185 | Los seis estados posibles, desde cero hasta cinco tiquetes. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-186 | Regeneración parcial y completa. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-187 | Capacidad máxima. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-188 | Interacción táctil. | Requiere validación manual | evidence/final/adb_devices.log; phone_test_guide.md; src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/ | La lógica automatizada y las capturas no sustituyen la prueba en teléfono; ver phone_test_guide.md y evidence/final/adb_devices.log. |
| REQ-189 | Diferentes tamaños de pantalla. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-190 | Ausencia de superposiciones. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-191 | Alternancia Básico/Premium. | Verificado correctamente | src/ui/components/ticket_bar.gd; tests/ui/test_ticket_bar.gd; evidence/final/ticket-shape2/; evidence/final/captures/; evidence/final/final-suite/; src/services/session_access.gd; tests/integration/test_access_edge_cases.gd |  |
| REQ-192 | Revisa la economía existente y aplica experimentalmente un incremento del 30 % en los costes de las compras y mejoras que utilizan dinero y prestigio. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-193 | Utiliza un multiplicador de 1,30, preferentemente centralizado, configurable y reversible. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-194 | Comprueba que: | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-195 | El incremento se aplique a los costes correspondientes. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-196 | No se aplique dos veces. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-197 | No modifique accidentalmente las recompensas. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-198 | Respete las fórmulas y escalados existentes. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-199 | Mantenga relaciones económicas razonables. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-200 | No genere bloqueos de progresión. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-201 | Realiza simulaciones comparativas del balance anterior y posterior, utilizando condiciones equivalentes cuando sea posible. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-202 | Evalúa el impacto sobre: | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-203 | Progresión temprana, intermedia y avanzada. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-204 | Adquisición de mejoras. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-205 | Dinero y prestigio. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-206 | Diferentes estrategias. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-207 | Modalidades Básica y Premium. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-208 | Llegada al nivel 100. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-209 | Progresión posterior. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-210 | Si el incremento genera problemas, documenta los resultados y las alternativas. No cambies silenciosamente el porcentaje solicitado. | Verificado correctamente | tests/gameplay/test_purchase_multiplier.gd; evidence/final/balance_comparison.json; evidence/final/balance_summary.md; evidence/final/final-suite/ |  |
| REQ-211 | Revisa y mejora el sistema de publicidad de desarrollo, sin integrar proveedores comerciales reales. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-212 | Comprueba: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-213 | Identificación clara de los anuncios simulados. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-214 | Placeholder visual coherente con el videojuego. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-215 | Posibilidad de cierre inmediato. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-216 | Simulación de anuncios completados. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-217 | Simulación de cancelaciones y errores. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-218 | Simulación de anuncios no disponibles. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-219 | Simulación de ausencia de conexión. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-220 | Recuperación de tiquetes. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-221 | Duplicación de recompensas. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-222 | Publicidad asociada a derrotas, según las reglas existentes. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-223 | Ausencia total de publicidad en Premium. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-224 | Diferencia el cierre de un anuncio de la finalización exitosa de un anuncio recompensado. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-225 | Evita recompensas duplicadas, comportamientos inconsistentes y bloqueos innecesarios. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-226 | Organiza el código para que una futura integración publicitaria no requiera rehacer innecesariamente la lógica del videojuego, pero no comiences esa integración. | Verificado correctamente | src/services/session_access.gd; tests/integration/test_access_edge_cases.gd; src/ui/modals/access_modal.gd; evidence/final/captures/; evidence/final/final-suite/; plan.md; evidence/final/exclusions_check.txt |  |
| REQ-227 | Revisa integralmente las mecánicas y la experiencia del jugador. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-228 | Comprueba: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-229 | Inicio de una partida nueva. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-230 | Progresión temprana, intermedia y avanzada. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-231 | Dificultad. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-232 | Recompensas. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-233 | Mejoras. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-234 | Economía. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-235 | Eventos y pools. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-236 | Variedad de situaciones. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-237 | Victorias y derrotas. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-238 | Guardado y recuperación local. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-239 | Llegada al nivel 100. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-240 | Continuidad después del nivel 100. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-241 | El nivel 100 debe representar un cierre satisfactorio del objetivo principal sin impedir continuar jugando. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-242 | Comprueba que la progresión posterior conserve objetivos, variedad, decisiones relevantes y estabilidad. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-243 | Identifica problemas de jugabilidad, inconsistencias y posibles regresiones derivadas de las mejoras anteriores. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-244 | Corrige los problemas comprobados sin rediseñar innecesariamente las mecánicas que ya funcionan correctamente. | Verificado correctamente | evidence/baseline/; tests/gameplay/test_progression_balance.gd; evidence/final/balance_summary.md; evidence/final/final-suite/; changes.md |  |
| REQ-245 | Utiliza el Debug ampliado para recorrer todos los elementos identificados durante la auditoría. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-246 | Revisa: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-247 | Interfaces. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-248 | HUD. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-249 | Paneles. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-250 | Botones. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-251 | Áreas táctiles. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-252 | Textos. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-253 | Legibilidad. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-254 | Alineaciones. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-255 | Márgenes. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-256 | Superposiciones. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-257 | Navegación. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-258 | Animaciones. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-259 | Transiciones. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-260 | Efectos visuales y sonoros. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-261 | Coherencia estética. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-262 | Diferentes resoluciones y relaciones de aspecto. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-263 | Estados normales y excepcionales. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-264 | Comprueba tanto la apariencia como el funcionamiento. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-265 | Corrige los problemas encontrados, conservando la identidad visual y el diseño general del videojuego. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-266 | Registra evidencias visuales cuando las herramientas disponibles lo permitan. | Verificado correctamente | src/ui/debug/review_catalog.gd; src/ui/debug/review_browser.gd; evidence/final/ticket-shape2/; tools/captures/capture_stabilization.gd; evidence/final/captures/; evidence/final/final-suite/ |  |
| REQ-267 | Realiza una revisión profesional de la estructura y calidad del proyecto utilizando las skills y herramientas existentes. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-268 | Identifica y corrige, cuando corresponda: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-269 | Código muerto. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-270 | Archivos obsoletos. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-271 | Componentes duplicados. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-272 | Recursos sin utilizar. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-273 | Dependencias innecesarias. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-274 | Configuraciones redundantes. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-275 | Archivos temporales. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-276 | Implementaciones sustituidas. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-277 | Documentación desactualizada. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-278 | Problemas de modularidad. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-279 | Responsabilidades mal distribuidas. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-280 | Problemas de rendimiento. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-281 | Consumo innecesario de recursos. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-282 | Mejora la organización de directorios, nomenclatura, configuraciones y separación de responsabilidades cuando aporte beneficios reales. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-283 | Antes de eliminar cualquier elemento, verifica sus referencias directas, indirectas y dinámicas. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-284 | No elimines funcionalidades, recursos o documentación útil por una revisión superficial. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-285 | Evita refactorizaciones masivas injustificadas. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-286 | El proyecto debe quedar limpio, coherente, mantenible y preparado para continuar su desarrollo desde un checkpoint estable. | Verificado correctamente | inventory.md; changes.md; evidence/final/exclusions_check.txt; evidence/final/final-suite/ |  |
| REQ-287 | Después de implementar las mejoras, ejecuta una revisión completa del videojuego. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-288 | Incluye pruebas de: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-289 | Mecánicas principales. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-290 | Victorias y derrotas. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-291 | Tiquetes y regeneración. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-292 | Modalidades Básica y Premium. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-293 | Publicidad simulada. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-294 | Recompensas. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-295 | Economía. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-296 | Compras y mejoras internas. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-297 | Progresión. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-298 | Eventos y pools. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-299 | Debug y navegación secuencial. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-300 | Persistencia local. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-301 | Apertura y cierre de paneles. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-302 | Pulsaciones rápidas y repetidas. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-303 | Suspensión y reanudación. | Requiere validación manual | evidence/final/adb_devices.log; phone_test_guide.md; evidence/final/final-suite/ | La lógica automatizada y las capturas no sustituyen la prueba en teléfono; ver phone_test_guide.md y evidence/final/adb_devices.log. |
| REQ-304 | Funcionamiento sin conexión. | Requiere validación manual | evidence/final/adb_devices.log; phone_test_guide.md | La lógica automatizada y las capturas no sustituyen la prueba en teléfono; ver phone_test_guide.md y evidence/final/adb_devices.log. |
| REQ-305 | Valores extremos. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-306 | Datos guardados existentes. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-307 | Rendimiento y estabilidad. | Requiere validación manual | evidence/final/adb_devices.log; phone_test_guide.md | La lógica automatizada y las capturas no sustituyen la prueba en teléfono; ver phone_test_guide.md y evidence/final/adb_devices.log. |
| REQ-308 | Compatibilidad visual y táctil. | Requiere validación manual | evidence/final/adb_devices.log; phone_test_guide.md | La lógica automatizada y las capturas no sustituyen la prueba en teléfono; ver phone_test_guide.md y evidence/final/adb_devices.log. |
| REQ-309 | Comprueba también las interacciones entre sistemas. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-310 | Ejecuta nuevamente las pruebas después de la limpieza y reorganización del proyecto. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-311 | Utiliza pruebas automatizadas, simulaciones, registros, capturas y otras evidencias disponibles. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-312 | Si una prueba necesita un dispositivo físico o una intervención humana que no puedas realizar, regístrala como pendiente de validación manual. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-313 | No inventes resultados. | Verificado correctamente | evidence/final/final-suite/; evidence/final/adb_devices.log; phone_test_guide.md; tools/validation/run_checks.py |  |
| REQ-314 | Antes de finalizar, relee íntegramente este prompt original. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-315 | No utilices únicamente la matriz maestra como referencia, porque podría contener omisiones. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-316 | Comprueba que: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-317 | Cada instrucción original tenga un requisito asociado. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-318 | Cada requisito tenga criterios de aceptación. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-319 | Cada requisito tenga un estado real. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-320 | Cada requisito completado tenga evidencias. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-321 | No existan instrucciones olvidadas. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-322 | No existan funcionalidades parcialmente implementadas presentadas como completas. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-323 | No existan pruebas fallidas ocultas. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-324 | No existan regresiones pendientes de corregir que puedas resolver. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-325 | No se hayan implementado elementos excluidos de esta etapa. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-326 | Si encuentras instrucciones omitidas, incorpóralas a la matriz, impleméntalas y verifícalas. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-327 | Si dispones de agentes secundarios, utiliza una revisión independiente. En caso contrario, realiza una segunda revisión explícita y separada de la implementación. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-328 | No cierres el trabajo mientras existan requisitos del alcance actual que puedas resolver razonablemente. | Verificado correctamente | final_independent_audit.md; evidence/final/independent_resolutions.txt; requirements.json; matrix.md; final_report.md |  |
| REQ-329 | Genera una compilación de desarrollo compatible con el teléfono, utilizando los procedimientos existentes del proyecto. | Verificado correctamente | evidence/final/apk_metadata.txt; evidence/final/final-apk-export.log; phone_test_guide.md |  |
| REQ-330 | Comprueba que compile correctamente y que incluya las mejoras realizadas y el Debug necesario para las pruebas. | Verificado correctamente | evidence/final/apk_metadata.txt; evidence/final/final-apk-export.log; phone_test_guide.md |  |
| REQ-331 | No realices el empaquetado definitivo ni prepares una versión de producción. | Verificado correctamente | evidence/final/apk_metadata.txt; evidence/final/final-apk-export.log; phone_test_guide.md |  |
| REQ-332 | Indica: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-333 | Cómo generar nuevamente la compilación. | Verificado correctamente | evidence/final/apk_metadata.txt; evidence/final/final-apk-export.log; phone_test_guide.md |  |
| REQ-334 | Dónde se encuentra el archivo generado. | Verificado correctamente | evidence/final/apk_metadata.txt; evidence/final/final-apk-export.log; phone_test_guide.md |  |
| REQ-335 | Cómo instalarlo o ejecutarlo en el teléfono. | Verificado correctamente | evidence/final/apk_metadata.txt; evidence/final/final-apk-export.log; phone_test_guide.md |  |
| REQ-336 | Qué limitaciones existen. | Verificado correctamente | evidence/final/apk_metadata.txt; evidence/final/final-apk-export.log; phone_test_guide.md |  |
| REQ-337 | Qué pruebas debo realizar personalmente. | Verificado correctamente | evidence/final/apk_metadata.txt; evidence/final/final-apk-export.log; phone_test_guide.md |  |
| REQ-338 | Si no puedes generar la compilación, documenta el bloqueo exacto y las instrucciones necesarias para resolverlo. | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-339 | Entrega un informe completo dentro del proyecto y un resumen comprensible en tu respuesta final. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-340 | Estado inicial. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-341 | Estado final. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-342 | Principales mejoras. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-343 | Problemas corregidos. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-344 | Estado de estabilidad. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-345 | Resultado de la compilación de desarrollo. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-346 | Incluye todos los requisitos individuales. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-347 | Presenta los totales de requisitos: | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-348 | Verificados correctamente. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-349 | Implementados sin verificar. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-350 | Parcialmente implementados. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-351 | Fallidos. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-352 | Bloqueados. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-353 | Pendientes de validación manual. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-354 | Pendientes de implementación. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-355 | No aplicables. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-356 | Calcula el porcentaje de cumplimiento contabilizando únicamente los requisitos aplicables verificados correctamente. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-357 | Indica: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-358 | Funcionalidades implementadas. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-359 | Funcionalidades corregidas. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-360 | Mejoras visuales. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-361 | Mejoras estructurales. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-362 | Optimizaciones. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-363 | Archivos modificados. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-364 | Archivos eliminados. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-365 | Decisiones técnicas y de diseño. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-366 | Diferencias respecto a las instrucciones originales. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-367 | Incluye: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-368 | Pruebas exitosas. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-369 | Pruebas fallidas. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-370 | Pruebas no ejecutadas. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-371 | Evidencias. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-372 | Comparación del balance económico. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-373 | Resultados de revisión visual. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-374 | Regresiones detectadas y corregidas. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-375 | Prepara una lista ordenada y práctica para que pueda comprobar personalmente: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-376 | Apertura y funcionamiento del Debug. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-377 | Navegación entre todos los paneles. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-378 | Botones Anterior, Siguiente y Cerrar. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-379 | Registro de revisión. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-380 | Alternancia Básico/Premium. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-381 | Sistema de tiquetes. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-382 | Regeneración. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-383 | Diseño del indicador. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-384 | Publicidad simulada. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-385 | Recompensas. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-386 | Cambios económicos. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-387 | Progresión. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-388 | Otras funcionalidades relevantes descubiertas. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-389 | Indica los controles y procedimientos reales del videojuego. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-390 | Separa claramente: | No aplicable | prompt_original.md | Encabezado o instrucción desarrollada en requisitos hijos. |
| REQ-391 | 1. Requisitos de esta etapa que no pudieron completarse. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-392 | 2. Requisitos que necesitan validación manual en el teléfono. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-393 | 3. Mejoras adicionales recomendadas. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-394 | 4. Funcionalidades expresamente reservadas para una futura etapa de preparación para publicación. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-395 | Para cada pendiente del alcance actual, indica su causa, impacto, prioridad y procedimiento de resolución. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-396 | Los elementos reservados para futuras etapas no deben contabilizarse como incumplimientos de esta etapa. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-397 | Determina si el proyecto está: | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-398 | Estable y listo para pruebas en el teléfono. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-399 | Listo para pruebas con limitaciones documentadas. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-400 | Pendiente de correcciones importantes. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-401 | Bloqueado por problemas técnicos. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-402 | Justifica el resultado mediante evidencias. | Verificado correctamente | final_report.md; matrix.md; evidence/final/ |  |
| REQ-403 | Comienza ahora con la auditoría inicial. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-404 | Después, crea la matriz maestra, adapta el plan al proyecto real y ejecuta las fases progresivamente. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-405 | Puedes modificar el orden cuando existan dependencias técnicas que lo justifiquen, pero no puedes omitir requisitos. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-406 | Actualiza los registros durante todo el proceso. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-407 | Avanza autónomamente sin solicitar confirmaciones innecesarias, excepto ante bloqueos reales o decisiones irreversibles. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-408 | No amplíes el alcance hacia la publicación. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-409 | No declares completada una funcionalidad sin verificarla. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-410 | No pierdas instrucciones por la extensión del trabajo. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
| REQ-411 | El resultado esperado es un videojuego mejorado, estable, limpio, organizado, documentado y listo para una nueva ronda de pruebas en el teléfono, acompañado de un informe verificable de todo lo realizado y de todo aquello que todavía falta. | Verificado correctamente | prompt_original.md; requirements.json; matrix.md; plan.md; changes.md; final_report.md; evidence/final/final-suite/ |  |
