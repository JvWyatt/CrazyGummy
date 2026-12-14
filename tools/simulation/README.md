# Laboratorio de progresión

Desde la raíz, con Godot 4.7 y un directorio de datos **nuevo y aislado**:

```bash
XDG_DATA_HOME=/tmp/opencode/progression-lab godot --headless --path . --audio-driver Dummy --script tools/simulation/run_progression.gd -- --seeds=30 --runs=8 --days=120 --output=/tmp/opencode/progression.json
```

El JSON se guarda fuera del repositorio; contiene semillas, configuración,
distribuciones y resultados por negocio. Una segunda ejecución con idénticos
datos y versión de Godot debe reproducir las filas (no se mide tiempo de CPU).
No ejecutar sobre guardados personales. El marcador de sesión temporal evita
persistir métricas, pero los autoloads se inicializan antes que el script.

Se usan StatsManager/GameManager/RecipeDatabase y `GummyBlock.setup/die` reales,
incluido el pago de Jackpot, doradas, recuperación, hitos y logros. Solo se
omiten presentación y audio procesado. El proxy decide contactos y vecinos:
no duplica fórmulas de premios, precios, prestigio ni metas.

Limitaciones: tasa humana de contactos, precisión y vida en vuelo aproximadas;
sin gesto ni trayectorias reales; una receta activa, sin compras de ofertas ni
ventajas permanentes; sin rerolls; máximo 90 s simulados por día como censura de
seguridad. Las dos políticas prefieren inversiones o potencia, pero comparten
selección de mejoras por prioridad. No es optimización global, ni prueba de
diversión, ni validación en dispositivo. El informe cuenta jornadas censuradas.
