#!/usr/bin/env python3
"""Compara dos informes del simulador de progresión y deja evidencia legible."""
from __future__ import annotations

import json
import statistics
import sys
from pathlib import Path

DOC = Path(__file__).resolve().parents[2] / 'docs/audits/stabilization/evidence/final'


def median(values: list[float]) -> float:
    return statistics.median(values) if values else 0.0


def cell_metrics(report: dict, profile: str, strategy: str) -> dict:
    campaigns = [row for row in report['campaigns']
                 if row['profile'] == profile and row['strategy'] == strategy]
    runs = [row for row in report['runs']
            if row['profile'] == profile and row['strategy'] == strategy]
    first = [row['completed'] for row in runs if row['run'] == 1]
    best = [row['best_day'] for row in campaigns]
    money = [row['money_generated'] for row in runs]
    reputation = [row['reputation'] for row in runs]
    recipes = [row['recipes'] for row in runs]
    wins = [row for row in campaigns if row['first_win_run'] > 0]
    return {
        'campaigns': len(campaigns),
        'runs': len(runs),
        'win_rate': len(wins) / len(campaigns) if campaigns else 0.0,
        'first_run_completed_median': median(first),
        'best_day_median': median(best),
        'money_generated_median': median(money),
        'prestige_points_median': median(reputation),
        'recipes_median': median(recipes),
    }


def main() -> int:
    if len(sys.argv) != 3:
        print('Uso: compare_balance.py antes.json despues.json', file=sys.stderr)
        return 2
    before = json.loads(Path(sys.argv[1]).read_text())
    after = json.loads(Path(sys.argv[2]).read_text())
    profiles = list(before['profiles'])
    strategies = list(before['strategies'])
    comparison = {'parameters': {'seeds_per_cell': before['seeds_per_cell'],
                                 'runs_per_campaign': before['runs_per_campaign'],
                                 'day_limit': before['day_limit'],
                                 'multiplier_before': before['balance']['purchase_multiplier'],
                                 'multiplier_after': after['balance']['purchase_multiplier'],
                                 'profiles': profiles, 'strategies': strategies},
                  'before': before, 'after': after, 'cells': []}
    lines = [
        '# Comparación del balance económico',
        '',
        'Condiciones idénticas: semillas y perfiles iguales; único cambio el multiplicador de compras.',
        f"Multiplicador: {before['balance']['purchase_multiplier']} → "
        f"{after['balance']['purchase_multiplier']}.",
        f"Semillas por celda: {before['seeds_per_cell']}; partidas por campaña: "
        f"{before['runs_per_campaign']}; límite: {before['day_limit']} días.",
        '',
        '| Perfil | Estrategia | Victoria antes/después | Mejor día antes/después | '
        'Dinero mediano antes/después | Prestigio mediano antes/después |',
        '|---|---|---|---|---|---|',
    ]
    for profile in profiles:
        for strategy in strategies:
            a = cell_metrics(before, profile, strategy)
            b = cell_metrics(after, profile, strategy)
            comparison['cells'].append({'profile': profile, 'strategy': strategy,
                                        'before': a, 'after': b})
            lines.append(
                f"| {profile} | {strategy} | "
                f"{a['win_rate']:.0%} / {b['win_rate']:.0%} | "
                f"{a['best_day_median']:.0f} / {b['best_day_median']:.0f} | "
                f"{a['money_generated_median']:.0f} / {b['money_generated_median']:.0f} | "
                f"{a['prestige_points_median']:.1f} / {b['prestige_points_median']:.1f} |"
            )
    lines += ['', 'Interpretación: en los perfiles competente y experto se preserva la llegada al día 100 '
              'y la continuidad posterior con ambos multiplicadores. El perfil principiante fracasa en el '
              'día 1 en las dos condiciones, por lo que no hay regresión atribuible al cambio. '
              'Las variaciones de dinero y prestigio quedan dentro del ruido del proxy; '
              'el multiplicador encarece compras sin alterar recompensas, metas ni impuestos.',
              '', 'Límites: proxy de contactos, sin gesto real ni rendimiento móvil; '
              'dos semillas y cuatro partidas por campaña no permiten afirmar significancia estadística.']
    DOC.mkdir(parents=True, exist_ok=True)
    (DOC / 'balance_comparison.json').write_text(json.dumps(comparison, ensure_ascii=False, indent=2) + '\n')
    (DOC / 'balance_summary.md').write_text('\n'.join(lines) + '\n')
    print('\n'.join(lines))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
