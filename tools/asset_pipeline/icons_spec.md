# Prompts de los iconos (PixelLab, create_image_pixflux)

## Ticket de negocio — actualización integral

PixelLab `create_image_pro_from_style`, mismas cuatro referencias de tiendas,
128×128 y alpha. Job `b08355f2-6143-4cb2-b8fd-f83576506e70`, variante 0.
Prompt: “one plump pink and gold admission ticket made of glossy gummy jelly,
scalloped notched sides, embossed small golden gummy bear silhouette in the center,
no letters no numbers no percent symbol, single centered object”.
Recurso compartido `resources/ticket.png`: acceso del menú y anuncios simulados.

Parámetros comunes: 64×64, `no_background`, `outline="single color outline"`,
`shading="medium shading"`, `detail="medium detail"`, `color_image` = `icon_palette.png`.
Sufijo de estilo añadido a cada descripción:
`, glossy casual mobile game icon, bright candy colors, soft shiny highlights, rounded cute shape, centered, single object`

| Archivo | Descripción |
|---|---|
| `glove` | red boxing glove, front view |
| `heart` | plump pink heart |
| `energy` | glossy golden lightning bolt (Resistencia) |
| `tab_cart` | small wooden market cart loaded with colorful candies |
| `tab_upgrade` | green upward arrow badge with a sparkle |
| `tab_recipe` | open recipe book with a small red gummy bear drawn on the page |
| `tab_workshop` | crossed hammer and wrench tools |
| `bag` | gold coin sack tied with rope, dollar sign |
| `medal_gold` | gold medal on a red ribbon with a star in the center |
| `special_bell` | red alarm bell with a gold star on it |
| `prize_gift` | pink jelly cube with white speed lines, fast motion (salió una caja de regalo) |
| `offer_coffee` | steaming cup of hot coffee |
| `offer_tips` | glass jar full of gold coins |
| `offer_sugar` | single sugar cube made of translucent golden amber caramel sugar crystals, clear cube shape, small sparkling highlights, solid and compact (v0.5, sustituye a la pila de cubos blancos y a la versión facetada) |
| `offer_mitt` | blue oven mitt, kitchen glove |
| `offer_magnet` | red horseshoe magnet with golden sparkles |
| `offer_shield` | blue shield with a white check mark |
| `offer_scroll` | rolled parchment scroll with a red wax seal |
| `offer_amulet` | golden amulet pendant with a green gem |
| `offer_handshake` | two hands shaking, handshake |
| `offer_pot` | cooking pot with lid and steam |
| `offer_tag` | red price tag with a white percent sign |
| `menu_progress` | bar chart with three rising colorful bars and a small trophy star |
| `menu_cards` | fan of three playing cards, one with a star |
| `perk_case` | bright orange tan leather briefcase with shiny gold clasps and handle |
| `perk_crit` | gold starburst with a red bullseye target |
| `streak_flame` | orange flame with a yellow core |

### Estadísticas (v0.5, `assets/ui/icons/stats/`)

| Icono | Descripción enviada |
|---|---|
| `stat_energy_cost` | yellow lightning bolt |
| `stat_crit_power` | red and orange starburst explosion with a white glowing center |
| `stat_hardness` | hard jelly cube with silver metal corner caps, glossy translucent blue purple |
| `stat_reward_min` | single small copper coin with a tiny sparkle |
| `stat_reward_max` | tall stack of shiny gold coins |
| `stat_jackpot` | red lucky number seven on a gold plate, slot machine symbol |
| `stat_jackpot_prize` | open wooden treasure chest overflowing with gold coins |
| `stat_golden` | golden shiny gummy bear with sparkles, glossy translucent gold |
| `stat_candy_break` | dark amber cane honey sugar crystal lump broken into two chunky irregular faceted pieces, deep caramel brown with golden edges, central split and tiny shards; no round candy or wrapper |

Todos con las mismas cuatro imágenes de referencia de las tiendas y el mismo estilo
(`glossy 3D-rendered gummy candy icon, soft studio lighting, rich saturated colors, translucent jelly material, no outline, single centered object`).

Medallas bronce, plata y platino: derivadas de `medal_gold` en `process_icons.py`.

### Navegación gomosa (revisión de diciembre de 2026)

Información, pausa, ajustes y candado se regeneran con `create_image_pro_from_style`,
128×128 y transparencia, usando las mismas cuatro referencias de las tiendas.
Los símbolos no llevan un botón dibujado: el botón morado lo aporta la interfaz.
Se mantienen las rutas y los consumidores de `GummyIcons`, sin cambiar acciones.

| Archivo | Descripción |
|---|---|
| `nav/info.png` | Letra i dorada, gruesa y redondeada, de gelatina; sin círculo ni marco |
| `nav/pause.png` | Dos barras doradas paralelas de gelatina; sin recuadro azul |
| `nav/gear.png` | Engranaje lavanda gomoso, dientes redondeados, sin metal ni tornillos |
| `nav/lock.png` | Candado dorado con arco rosa de gelatina; sin metal |

Procedencia: generación PixelLab; referencias y estilo propios del proyecto.
Variante elegida: 0 para los cuatro iconos; normalizados con `process_icons.normalize`.
Jobs PixelLab: información `58e50b44-de47-46f1-b9f1-713fe765411c`,
pausa `7c12578a-ec84-4f2b-bb84-29a68dccc9cc`,
ajustes `bf112449-d874-4172-845e-e0f8d6745bf3`,
candado `ce87ec15-8500-4bae-a489-fcf08ce42892`.

### Romper terrón (revisión ámbar)

`stats/stat_candy_break.png` sustituye al caramelo rojo partido. PixelLab,
`create_image_pro_from_style`, mismas cuatro referencias de las tiendas,
128×128 con alpha. Job: `91014127-09d0-4cb4-b834-fae437696624`.
El recurso compartido actualiza Estadísticas y las fichas `candy_break` y `candy_free`;
se conservan IDs, rutas y efectos.
Variante elegida: 0 (dos mitades con grieta central). Normalizada a 128×128,
con alpha real y revisada en Estadísticas a resolución de juego.

### Ritmo (cubos por segundo)

`resources/rate.png` sustituye al cubo suelto (`cube.png`, retirado): un cubo solo no
expresa una frecuencia. PixelLab `create_image_pro_from_style`, mismas cuatro referencias,
128×128 con alpha, job `5721e990-a410-4697-877c-cd9957f6f654`, variante 3. Prompt:
“three small pink jelly cubes flying in a row to the right with white speed lines behind
them, and a tiny golden stopwatch in the corner, conveys cubes per second, clean readable
icon”. Clave de interfaz `rate`: mejora Ritmo, fichas de efecto, ofertas y estadísticas.
