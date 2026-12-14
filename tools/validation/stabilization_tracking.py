#!/usr/bin/env python3
"""Matriz trazable por párrafo/viñeta del encargo, sin declarar éxitos implícitos."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOC = ROOT / 'docs/audits/stabilization'


def main():
    source = (DOC / 'prompt_original.md').read_text()
    path = DOC / 'requirements.json'
    previous = {r['id']: r for r in json.loads(path.read_text())} if path.exists() else {}
    rows = []
    section = ''
    subsection = ''
    for line_number, line in enumerate(source.splitlines(), 1):
        if line.startswith('## '):
            section = line[3:]
        if line.startswith('### '):
            subsection = line[4:]
        if not line or line.startswith(('#', '|')):
            continue
        identifier = f'REQ-{len(rows) + 1:03}'
        row = previous.get(identifier, {
            'id': identifier, 'requisito': line.removeprefix('- '),
            'estado_inicial': 'Pendiente de inspección individual; línea base 35/35.',
            'dependencias': [],
            'criterios_aceptacion': [f'Comprobar explícitamente: {line.removeprefix("- ")}'],
            'implementacion': '', 'archivos': [], 'pruebas': [], 'evidencias': [],
            'estado': 'Pendiente', 'observaciones': '',
        })
        row.update(origen=f'prompt_original.md:L{line_number}', seccion=section, apartado=subsection)
        rows.append(row)
    if '--checkpoint' in sys.argv:
        for row in rows:
            number = int(row['id'].split('-')[1])
            if 14 <= number <= 25:
                row.update(estado='No aplicable', observaciones='Exclusión explícita: reservada para publicación; no implementada.')
            elif 28 <= number <= 37:
                row.update(estado='Verificado correctamente', estado_inicial='Auditoría realizada antes de cambios de runtime.',
                           implementacion='Arquitectura/documentación inspeccionadas, baseline y plan registrados.',
                           archivos=['plan.md'], pruebas=['Suite baseline 35/35'], evidencias=['plan.md', 'evidence/baseline/'])
            elif 79 <= number <= 90:
                row.update(estado='En verificación', estado_inicial='Cierre reproducido con entrada real: 3/4 fallos.',
                           implementacion='Scrim anterior al panel en el árbol; cierre explícito; regresión ratón/tacto.',
                           archivos=['src/ui/debug/prestige_debug_panel.gd', 'tests/ui/test_debug_interaction.gd'],
                           evidencias=['evidence/debug-repro.log', 'evidence/debug-fixed.log'])
            elif 91 <= number <= 139:
                row.update(estado='En verificación', estado_inicial='Debug de diez secciones sin navegación/registro.',
                           implementacion='Catálogo ejecutable, pantallas reales, barra CanvasLayer120 y ConfigFile independiente.',
                           archivos=['src/ui/debug/review_browser.gd', 'src/ui/debug/review_catalog.gd'],
                           pruebas=['test_review_browser', 'test_debug_isolation'])
            elif 192 <= number <= 210:
                row.update(estado='En verificación', estado_inicial='Sin multiplicador global de costes.',
                           implementacion='purchase_cost_multiplier=1.30; siete vías de compra; simulaciones pareadas en ejecución.',
                           archivos=['src/services/stats_manager.gd', 'src/services/game_manager.gd', 'data/config/game_balance.tres'],
                           pruebas=['test_purchase_multiplier', 'tools/simulation/run_progression.gd'])
    path.write_text(json.dumps(rows, ensure_ascii=False, indent=2) + '\n')
    counts = {}
    for row in rows:
        counts[row['estado']] = counts.get(row['estado'], 0) + 1
        if row['estado'] == 'Verificado correctamente' and not row['evidencias']:
            raise ValueError(f"{row['id']}: éxito sin evidencia")
    applicable = len(rows) - counts.get('No aplicable', 0)
    percent = 100 * counts.get('Verificado correctamente', 0) / max(1, applicable)
    text = '# Matriz maestra de cumplimiento\n\n'
    text += 'Fuente completa y campos de detalle: `requirements.json`. No se cuenta abrir una pantalla como éxito.\n\n'
    text += f'Total: {len(rows)}. Aplicables: {applicable}. Cumplimiento verificado: {percent:.2f} %.\n\n'
    text += '\n'.join(f'- {key}: {value}' for key, value in sorted(counts.items())) + '\n\n'
    text += '| ID | Requisito | Estado | Evidencia | Observaciones |\n|---|---|---|---|---|\n'
    for row in rows:
        cells = [row['id'], row['requisito'], row['estado'], '; '.join(row['evidencias']), row['observaciones']]
        text += '| ' + ' | '.join(c.replace('|', '\\|') for c in cells) + ' |\n'
    (DOC / 'matrix.md').write_text(text)
    print(f'{len(rows)} requisitos; {percent:.2f}% verificado')


if __name__ == '__main__':
    main()
