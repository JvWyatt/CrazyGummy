# Rediseño v0.041: UI, tiendas, comodines, logros y progresión

## Interfaz
- Kit "caramelo" dibujado por código (`CandyStyleBox`, `gummy_design_system.gd`). `game_ui_theme.tres` solo conserva fuentes y roles tipográficos. Los PNG de `assets/ui/surfaces`, `panels` y `buttons` ya no se usan y se excluyen del export.
- HUD: día, saldo, datos y pausa arriba; meta grande; barras de tiempo y golpes; herramienta y racha en las esquinas inferiores.
- Avisos de logro agrupados en un solo toast.

## Comodines
- `JokerCard`: carta rectangular (proporción 1.45), siempre boca arriba. Se elige tocando y confirmando con ELEGIR, con vista previa "antes → después".
- Cinco familias (fuerza, aguante, negocio, suerte, ritmo): cada tercer comodín de una familia da su bonus.
- Topes en `StatsManager.MULTIPLIER_FLOORS`: antes los comodines que restan podían dejar costes, precios y meta en negativo.

## Mercado
- Cuatro pestañas: Ofertas (ofertas rotativas, reservar y cambiar), Mejoras, Recetas (3 huecos, 4 con ventaja) y Taller (rasgos propios, se puede saltar una herramienta).
- Aviso de la jornada de mañana.
- Mejoras: Potencia +10%, Suerte +1% Jackpot y +0.2% dorada, Ritmo +8% cubos y +3% ganancias.

## Pedidos especiales
Cada 5 días (`DayOrders`), anunciados el día anterior, con premio de comodín raro y reputación extra.

## Prestigio
Árbol de 3 ramas con 7 ventajas de una compra (`data/prestige/perk_*.tres`), que piden niveles en su rama.

## Logros
De 121 a 54, en cadenas con tier, reputación como recompensa, secretos y colores de trazo (`Cosmetics`). Los IDs antiguos se conservan.

## Balance
`order_target_growth = 1.3`, `order_target_ramp_start = 15`, `order_target_ramp = 0.0025`. La simulación con jugador perfecto cae hacia el día 10 en la primera partida y llega al día 100 con prestigio alto. Es una estimación: ajustar jugando.

## Compatibilidad
Las partidas guardadas sin las claves nuevas se restauran con valores neutros (`test_shop_flow`, `test_save_compatibility`).

## Pendiente
Playtest del balance, audio (catálogo aparte), revisar pausa, ajustes, resultados y créditos en más proporciones, exportar APK.
