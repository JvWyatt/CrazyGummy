# Documentación de Crazy Gummy

Punto de entrada técnico: [README.md](../README.md). La referencia funcional principal
es [INFORME_GLOBAL.md](INFORME_GLOBAL.md); el mapa de archivos y convenciones es
[architecture/file_organization.md](architecture/file_organization.md). Los documentos
con fecha son **snapshots históricos**: prevalecen el código, el mapa de organización y
el informe global.

## Estado y consolidación

- [Checkpoint 00 — consolidación del proyecto](audits/CHECKPOINT_00_CONSOLIDACION_DEL_PROYECTO.md):
  estado del repositorio, limpieza realizada, validaciones y riesgos pendientes.

## Arquitectura y guías

| Documento | Contenido |
|---|---|
| [architecture/file_organization.md](architecture/file_organization.md) | Estructura vigente y convenciones. |
| [architecture/project_guide.md](architecture/project_guide.md) | Guía del proyecto, modelos 3D y mapeos. |
| [visuals/recipe_profiles.md](visuals/recipe_profiles.md) | Perfiles visuales de recetas. |
| [../tools/simulation/README.md](../tools/simulation/README.md) | Laboratorio de progresión. |

## Diseño y producto

| Documento | Contenido |
|---|---|
| [design/2026-12-13-basico-premium.md](design/2026-12-13-basico-premium.md) | Decisiones de producto Básico/Premium. |
| [design/propuesta_balance_integral_b1.md](design/propuesta_balance_integral_b1.md) | Economía B1 (aplicada, sin validar). |
| [design/ui_library_proposal.md](design/ui_library_proposal.md) · [ui_design_prompt.md](design/ui_design_prompt.md) | Propuestas visuales históricas. |
| [godot-prompter/](godot-prompter/) | Planes y especificaciones conservados. |

## Auditorías y registros (`audits/`)

| Tema | Documentos |
|---|---|
| Acceso, tickets y monetización simulada | [session_access.md](audits/session_access.md) (contrato vigente) |
| Economía, contenido y progresión | [STORE_SYSTEM_AUDIT.md](audits/STORE_SYSTEM_AUDIT.md), [progression_integral_2026.md](audits/progression_integral_2026.md), [content_integral_2026.md](audits/content_integral_2026.md), [mejoras_v0_5.md](audits/mejoras_v0_5.md), [integral_2026_plan.md](audits/integral_2026_plan.md) |
| Audio | [AUDIO_DESIGN_REPORT.md](audits/AUDIO_DESIGN_REPORT.md) (diseño oficial), [AUDIO_INVENTORY.md](audits/AUDIO_INVENTORY.md) (generado), [audio_redesign_progress.md](audits/audio_redesign_progress.md); mapa en [assets/audio/AUDIO_MAP.md](../assets/audio/AUDIO_MAP.md) |
| UI y visuales | [ui_audit_global.md](audits/ui_audit_global.md), [ui_visual_v0_5.md](audits/ui_visual_v0_5.md), [graphics_v0_042.md](audits/graphics_v0_042.md), [cube_debug_review.md](audits/cube_debug_review.md) |
| Versiones | [redesign_v0_040.md](audits/redesign_v0_040.md), [redesign_v0_041.md](audits/redesign_v0_041.md) |

`captures/` guarda las evidencias gráficas de las auditorías de UI (históricas);
`docs/.gdignore` evita que Godot las importe como recursos del juego.
