# Recursos UI

Jerarquía única para los gráficos de interfaz de Crazy Gummy.

| Carpeta | Uso |
|---|---|
| `branding/` | Logo del menú, icono de aplicación y fondo adaptable Android. |
| `backgrounds/gummy_background.svg` | Fondo idéntico compartido por menú y gameplay. |
| `cards/` | Frente/reverso 11:16, sin texto funcional horneado. |
| `collection/` | 30 PNG por ID canónico; JPEG originales en `sources/`. |
| `fonts/` | Fuentes activas y sus licencias. |
| `icons/` | Iconos semánticos, perilla y atlas compartidos en `atlases/`. |
| `surfaces/source/` | Originales del kit de superficies. El Theme actual se dibuja por código y no los consume; se conservan para regenerar derivados y se excluyen del export. |

Las imágenes fuente de colección no se importan a Godot; se conservan para
`tools/asset_pipeline/prepare_collection_art.py`. El procesado elimina únicamente
el gris exterior y conserva azul, objeto y reflejos.

`tools/asset_pipeline/prepare_ui_library.py` puede regenerar las seis superficies
normalizadas en `surfaces/` desde `surfaces/source/` (hoy no hay consumidores, por
lo que no se versionan). Los iconos de prestigio y logros tienen nombres semánticos
(`prestige_star.png` y `achievement_trophy.png`).

El Theme único y su código están juntos en `src/ui/theme/`. Todos los scripts y
escenas de interfaz están en `src/ui/`, agrupados por responsabilidad.

[Mapa del proyecto](../../docs/architecture/file_organization.md).
