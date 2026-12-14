# Recursos del proyecto

Cada tipo de recurso tiene una sola jerarquía:

- `audio/`: música y SFX por contexto; [mapa](audio/AUDIO_MAP.md) y [informe de diseño sonoro](../docs/audits/AUDIO_DESIGN_REPORT.md).
- `models/`: 7 cubos, 16 geometrías de gomitas para 20 recetas y 1 obstáculo.
- `materials/`: paleta, acabados gummy/azúcar/oro y material del obstáculo.
- `effects/`: malla de fragmentos compartida por las partículas.
- `ui/`: gráficos, fuentes, iconos, paneles, fondos y originales de preparación.

Los catálogos pueden apuntar al mismo archivo cuando sus bytes son idénticos.
Las recetas y eventos mantienen sus IDs y datos independientes.

Para auditar rutas, UID, parejas escena/script y duplicados exactos:

```bash
python3 tools/validation/audit_structure.py
```
