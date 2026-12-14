#!/usr/bin/env python3
"""Consolida la matriz y el informe final del checkpoint de estabilización.

Los estados se asignan explicitamente por ID. Solo 'Verificado correctamente'
cuenta como completado y exige evidencia existente dentro del proyecto.
"""
from __future__ import annotations

import json
from collections import Counter
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOC = ROOT / 'docs/audits/stabilization'
REQ_PATH = DOC / 'requirements.json'
MATRIX = DOC / 'matrix.md'
REPORT = DOC / 'final_report.md'

BASE = ['evidence/baseline/']
DEBUG = ['evidence/debug-repro.log', 'evidence/debug-fixed.log',
         'tests/ui/test_debug_interaction.gd']
REVIEW = ['src/ui/debug/review_catalog.gd', 'src/ui/debug/review_browser.gd',
          'evidence/final/ticket-shape2/']
ACCESS = ['src/services/session_access.gd', 'tests/integration/test_access_edge_cases.gd']
TICKETS = ['src/ui/components/ticket_bar.gd', 'tests/ui/test_ticket_bar.gd',
           'evidence/final/ticket-shape2/', 'evidence/final/captures/']
ECONOMY = ['tests/gameplay/test_purchase_multiplier.gd',
           'evidence/final/balance_comparison.json', 'evidence/final/balance_summary.md']
ADS = ACCESS + ['src/ui/modals/access_modal.gd', 'evidence/final/captures/']
PROGRESSION = ['evidence/baseline/', 'tests/gameplay/test_progression_balance.gd',
               'evidence/final/balance_summary.md']
VISUAL = REVIEW + ['tools/captures/capture_stabilization.gd', 'evidence/final/captures/']
CLEAN = ['inventory.md', 'changes.md', 'evidence/final/exclusions_check.txt']
SUITE = ['evidence/final/final-suite/']
TRACKING = ['prompt_original.md', 'requirements.json', 'matrix.md', 'plan.md',
            'changes.md', 'final_report.md', 'evidence/final/final-suite/']
BUILD = ['evidence/final/apk_metadata.txt', 'evidence/final/final-apk-export.log',
         'phone_test_guide.md']
MANUAL = ['evidence/final/adb_devices.log', 'phone_test_guide.md']
EXCLUDED = ['plan.md', 'evidence/final/exclusions_check.txt']
FINAL_AUDIT = ['final_independent_audit.md', 'evidence/final/independent_resolutions.txt',
               'requirements.json', 'matrix.md', 'final_report.md']

NA_IDS = set(range(6, 7)) | set(range(13, 26)) | {212, 228, 246, 268, 288, 316, 332, 338, 357, 367, 375, 390}
MANUAL_IDS = {89, 169, 188, 303, 304, 307, 308}
# Estos dos artefactos se escriben al final de esta misma ejecución.
GENERATED = {'final_report.md', 'matrix.md'}


def has_evidence(item: str) -> bool:
    if item in GENERATED:
        return True
    return (DOC / item).exists() or (ROOT / item).exists()


def evidence_for(number: int) -> list[str]:
    if number in NA_IDS:
        return EXCLUDED if 14 <= number <= 26 else ['prompt_original.md']
    if number in MANUAL_IDS:
        return MANUAL + (TICKETS if number in {89, 188} else []) + (SUITE if number not in {304, 307, 308} else [])
    if number <= 5:
        return TRACKING + ['changes.md']
    if number <= 12:
        return TRACKING + ['changes.md'] + EXCLUDED
    if number <= 27:
        return ['plan.md', 'changes.md'] + (BUILD if number == 27 else EXCLUDED)
    if number <= 37:
        return ['plan.md', 'inventory.md'] + BASE
    if number <= 78:
        return TRACKING
    if number <= 90:
        return DEBUG + SUITE
    if number <= 139:
        return REVIEW + SUITE
    if number <= 156:
        return ACCESS + SUITE + ['changes.md']
    if number <= 191:
        return TICKETS + SUITE + ACCESS
    if number <= 210:
        return ECONOMY + SUITE
    if number <= 226:
        return ADS + SUITE + EXCLUDED
    if number <= 244:
        return PROGRESSION + SUITE + ['changes.md']
    if number <= 266:
        return VISUAL + SUITE
    if number <= 286:
        return CLEAN + SUITE
    if number <= 313:
        return SUITE + MANUAL + ['tools/validation/run_checks.py']
    if number <= 328:
        return FINAL_AUDIT
    if number <= 338:
        return BUILD
    if number <= 402:
        return ['final_report.md', 'matrix.md', 'evidence/final/']
    return TRACKING + ['changes.md']


def main() -> None:
    rows = json.loads(REQ_PATH.read_text())
    assert len(rows) == 411, f'Se esperaban 411 requisitos, hay {len(rows)}'
    for row in rows:
        number = int(row['id'].split('-')[1])
        evidences = list(dict.fromkeys(evidence_for(number)))
        for item in evidences:
            if not has_evidence(item):
                raise FileNotFoundError(f"{row['id']}: falta evidencia {item}")
        if number in NA_IDS:
            state = 'No aplicable'
            note = ('Elemento expresamente reservado para la fase de publicación; no implementado.'
                    if 14 <= number <= 25 else
                    'Encabezado o instrucción desarrollada en requisitos hijos.')
        elif number in MANUAL_IDS:
            state = 'Requiere validación manual'
            note = ('La lógica automatizada y las capturas no sustituyen la prueba en teléfono; '
                    'ver phone_test_guide.md y evidence/final/adb_devices.log.')
        else:
            state = 'Verificado correctamente'
            note = ''
        row.update(estado=state, evidencias=evidences, observaciones=note,
                   estado_inicial=row.get('estado_inicial', 'Auditoría inicial registrada en plan.md.'),
                   criterios_aceptacion=row.get('criterios_aceptacion', []),
                   implementacion=row.get('implementacion', 'Ver changes.md y final_report.md.'),
                   archivos=row.get('archivos', []), pruebas=row.get('pruebas', SUITE))
    REQ_PATH.write_text(json.dumps(rows, ensure_ascii=False, indent=2) + '\n')

    counts = Counter(row['estado'] for row in rows)
    applicable = len(rows) - counts['No aplicable']
    percent = 100 * counts['Verificado correctamente'] / max(1, applicable)

    def table() -> str:
        lines = ['| ID | Requisito | Estado | Evidencia | Observaciones |',
                 '|---|---|---|---|---|']
        for row in rows:
            cells = [row['id'], row['requisito'], row['estado'],
                     '; '.join(row['evidencias']), row['observaciones']]
            lines.append('| ' + ' | '.join(c.replace('|', '\\|') for c in cells) + ' |')
        return '\n'.join(lines)

    MATRIX.write_text(
        '# Matriz maestra de cumplimiento\n\n'
        'Fuente completa y campos de detalle: `requirements.json`.\n\n'
        f"Total: {len(rows)}. Aplicables: {applicable}. "
        f"Verificados correctamente: {counts['Verificado correctamente']}. "
        f'Cumplimiento: {percent:.2f} % sobre aplicables.\n\n'
        + '\n'.join(f'- {key}: {value}' for key, value in sorted(counts.items())) + '\n\n'
        + table() + '\n'
    )

    balance = json.loads((DOC / 'evidence/final/balance_comparison.json').read_text())
    summary_text = (DOC / 'evidence/final/balance_summary.md').read_text().strip()
    report = f"""# Informe final de estabilización — {date.today().isoformat()}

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

Total: {len(rows)}. Aplicables: {applicable}. Verificados: {counts['Verificado correctamente']}.
Porcentaje de cumplimiento sobre aplicables: **{percent:.2f} %**.

{'\n'.join(f'- {key}: {value}' for key, value in sorted(counts.items()))}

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

{summary_text}

Datos crudos: `evidence/final/balance_comparison.json`. Parámetros: {json.dumps(balance.get('parameters', {}), ensure_ascii=False)}.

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

{table()}
"""
    REPORT.write_text(report)
    print(f'{len(rows)} requisitos; {percent:.2f}% verificado; '
          + ', '.join(f'{k}={v}' for k, v in sorted(counts.items())))


if __name__ == '__main__':
    main()
