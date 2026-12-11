# Crazy Gummy

Juego incremental móvil de Godot 4.x: golpear cubos de gelatina, producir gomitas
y mejorar el negocio. Interfaz en español, orientación vertical 720×1280 y render
GL Compatibility. El proyecto declara Godot 4.7.

## Abrir y ejecutar

Importar `project.godot` en Godot y ejecutar el proyecto. La entrada es
`src/app/main.tscn` y el controlador es `src/app/main.gd`.

Las escenas y sus scripts comparten carpeta en `src/`, agrupadas por función.
Los recursos están en `assets/{ui,models,materials,effects,audio}/`; toda la
gráfica de interfaz, incluidas fuentes e ilustraciones originales, vive en
`assets/ui/`. Cada archivo tiene una única ubicación y los catálogos comparten
las geometrías y sonidos idénticos.

## Documentación

- [Informe global y reglas de compatibilidad](docs/INFORME_GLOBAL.md).
- [Organización de archivos y convenciones](docs/architecture/file_organization.md).
- [Guía del proyecto y modelos](docs/architecture/project_guide.md).
- [Índice de documentación](docs/README.md).

## Comprobaciones

```bash
godot --headless --path . --editor --import
python3 tools/validation/run_checks.py --godot godot
python3 tools/validation/audit_structure.py
git diff --check
```

El ejecutor descubre las pruebas recursivamente y guarda los logs y las partidas
de prueba en `/tmp/opencode/crazy-gummy-checks`, separados del progreso del jugador.
Para seleccionar pruebas, añadir sus nombres, por ejemplo `test_run_save test_ui_layout`.
