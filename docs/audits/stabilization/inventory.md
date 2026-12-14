# Inventario auditado y mecanismos de revisión

El inventario ejecutable es `src/ui/debug/review_catalog.gd`; se construye desde
los catálogos reales. `test_review_browser.gd` recorre **cada entrada**, comprueba
aislamiento y exporta la lista a `/tmp/opencode/stabilization-review-inventory.json`.
No es un catálogo de copias de escenas: todos los casos usan instancias de Main.

## Sistemas encontrados

| Área | Componentes reales | Estados / comprobación |
|---|---|---|
| Navegación | Main + MainMenu, HUD y Modals50 | Menú, tutorial, nueva partida/continuar, pausa, ajustes, confirmaciones, Atrás |
| Mecánica | SwipeController, BlockSpawner, GummyBlock, Obstacle | Trazos, cooldown, rotura, potencia/resistencia, racha, Jackpot/dorada, terrones |
| Presentación | Projectile3DWorld/Projectile3D, GummyVisual, GameFeel | Cubo/gomita de cada receta, física visual, fragmentos, confeti y toast |
| Día/negocio | GameManager, DayOrders | 60s base, modificadores, meta/Bonus, impuesto idempotente, créditos100 y101+ |
| Mercado | RunUpgradeModal, ShopOffers, UpgradeSpecializations | Cuatro pestañas, renovaciones, reservas, compras, recetas activas, equipo, bifurcaciones |
| Progresión permanente | PrestigeShopModal, ProgressModal, AchievementsModal | Árbol y ventajas, récords, cadenas y cosméticos; saldos persistentes |
| Comodines | CardSelectionModal, CardsModal, JokerCard | Rarezas, familias/conjuntos, selección/reroll, colección vacía/completa y activos |
| Acceso | SessionAccess, TicketBar, AccessModal, ResultsModal | Básico/Premium,0–5 y parcial, sin saldo, simulador, cancelación/fallo/completado, extra único |
| Persistencia | SaveManager, SaveMigration, SettingsManager | JSONv3 compatible, snapshots de partida, checkpoints, escritura atómica y ajustes independientes |
| Audio | SoundManager, AudioCatalog, AudioFeedbackBindings | Música por contexto, doce voces, señales y sliders; sección Audio del Debug existente |
| Calidad | SafeAreaLayout, ContentSizedModal, TouchScrollContainer, Theme | Cuatro resoluciones de regresión, safe area, scroll sobre botones, formato compacto |
| Desarrollo | PrestigeDebugPanel, DebugSession, ReviewBrowser | Diez categorías existentes, edición/fuerza de eventos, recursos duplicados, registro separado |

## Cobertura de la galería

- Menú Básico/Premium; ajustes, tutorial y tres confirmaciones.
- Gameplay día1 y101, pausa/ajustes, Datos, Bonus y créditos100.
- Progreso, prestigio y logros vacíos/completos; colección vacía/completa/activa.
- Activación Premium/confirmación local; anuncio interactivo, sin conexión y no disponible.
- Resultados por tiempo, resistencia, impuesto, salida, éxito, Premium y ya duplicado.
- Seis cantidades de tiquetes y regeneración50%; mercado en cuatro pestañas con/sin saldo.
- Cada rareza, cada pedido especial, cada receta normal/dorada, cada herramienta,
  cada comodín y las especializaciones por categoría.

La sección Audio del Debug conserva selector de sonidos reales, música y detener;
Eventos RNG conserva forzar crítico/dorada/Jackpot y aplicar comodines concretos.
Las tiendas siguen permitiendo interacción real, compra y confirmación en sandbox.

## Límites honestos

Recorrer/abrir no valida artísticamente todas las entradas ni sus animaciones.
Las comprobaciones de cada caso deben figurar como revisión humana explícita en
`debug_review.cfg`. La galería no convierte el estado en aprobado automáticamente.
El gameplay físico, sonido percibido, teclado/notch y suspensión Android exigen
validación real. Los registros automatizados y capturas complementan esa revisión.
