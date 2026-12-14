# Crazy Gummy

Juego incremental móvil de Godot 4.x (GDScript): golpear cubos de gelatina con trazos,
producir gomitas y mejorar el negocio día a día hasta el reto del día 100.
Interfaz en español, orientación vertical 720×1280, render GL Compatibility.

## Requisitos

- **Godot 4.7** (versión declarada en `project.godot`). Las pruebas se ejecutan con la
  misma versión que el proyecto, por ejemplo 4.7.2-stable.
- **Python 3** para `tools/validation/` (solo biblioteca estándar). Los pipelines de
  `tools/asset_pipeline/` requieren además Pillow (iconos/arte) y, para audio,
  `numpy`, `scipy`, `soundfile` (música procedural: `compose_music.py`), `pyloudnorm` y ffmpeg; no hacen falta para jugar ni para las pruebas.
- Exportar a Android requiere las plantillas de exportación y el SDK de Android de Godot.

## Abrir y ejecutar

Importar `project.godot` en Godot y ejecutar. Entrada: `src/app/main.tscn`
(controlador `src/app/main.gd`). Las compilaciones de depuración arrancan en Básico.
El panel Debug permite activar Premium o tiquetes infinitos explícitamente en sandbox.
Incluye **REVISIÓN SECUENCIAL** con pantallas reales y registro independiente;
el panel se elimina en compilaciones release mediante `OS.is_debug_build()`.

## Organización

Escenas y scripts comparten carpeta en `src/` (`app/`, `game/`, `services/`, `models/`,
`ui/`, `audio/`). Los datos editables están en `data/` (recetas, herramientas, mejoras,
prestigio, balance) y los recursos en `assets/{ui,models,materials,effects,audio}/`.
Siete autoloads (`SaveManager`, `StatsManager`, `SoundManager`, `GameManager`,
`UiTheme`, `SettingsManager`, `AchievementManager`); `SessionAccess` (tickets, anuncios y
Premium simulados) lo instancia `Main`. Mapa detallado y convenciones:
[docs/architecture/file_organization.md](docs/architecture/file_organization.md).

## Comprobaciones

```bash
godot --headless --path . --editor --import        # regenera la caché .godot/ (primer uso)
python3 tools/validation/run_checks.py --godot godot
python3 tools/validation/audit_structure.py
git diff --check
```

`run_checks.py` descubre recursivamente `tests/**/test_*.gd`, los ejecuta con partidas
aisladas y deja los logs en `/tmp/opencode/crazy-gummy-checks` (nunca toca el progreso
real). Para elegir pruebas: `run_checks.py --godot godot test_run_save test_ui_layout`.
`audit_structure.py` verifica rutas `res://`, UID, sidecars `.import`, parejas
escena/script, nomenclatura y duplicados exactos.

Herramientas adicionales: `tools/simulation/` (laboratorio de progresión, ver su README),
`tools/captures/` (capturas reproducibles; requieren ventana, no `--headless`),
`tools/audits/` y `tools/asset_pipeline/` (generación de iconos, audio y arte).

## Exportación (Android)

`export_presets.cfg` define el preset **Android** (arm64-v8a, `version/name` 0.6). Excluye
`tests/*`, `tools/*` y `assets/ui/surfaces/*`. No contiene claves de firma: el keystore
se configura localmente y `*.keystore`, `*.jks`, `*.apk`, `*.aab`, `.env` están en
`.gitignore`. El identificador de paquete `com.crazyfruit.game` se conserva a propósito
(cambiarlo impediría actualizar instalaciones existentes).

## Guardado

`user://crazy_gummy_save.json` (versionado, con migración desde formatos anteriores en
`src/models/persistence/save_migration.gd`). Los cambios futuros de formato requieren
migración compatible.

## Documentación

- [Índice de documentación](docs/README.md).
- [Informe global y reglas de compatibilidad](docs/INFORME_GLOBAL.md).
- [Checkpoint 00 — consolidación del proyecto](docs/audits/CHECKPOINT_00_CONSOLIDACION_DEL_PROYECTO.md).
