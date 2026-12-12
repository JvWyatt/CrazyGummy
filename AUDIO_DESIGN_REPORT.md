# AUDIO_DESIGN_REPORT — Crazy Gummy v0.5

Referencia oficial del sistema de audio. Se genera con `tools/asset_pipeline/build_audio_report.py` a partir de los archivos reales, de `src/audio/audio_catalog.gd` y de la especificación `tools/asset_pipeline/audio_spec.py`; si cambias un sonido, regenera este documento.

## 1. Dirección sonora

**Cozy ASMR.** Todo suena cercano, suave y cálido, como una tienda de caramelos tranquila a media tarde. Paleta de materiales: gelatina de silicona, malvavisco, madera, cerámica, fieltro, papel, caja de música, celesta, arpa, kalimba y marimba. Se evitan los whooshes, los silbatos, el vidrio agudo y los clics digitales secos.

Reglas que cumplen todos los efectos:

- **Sin brillo agresivo:** paso bajo entre 3 y 8 kHz según el sonido y centroide espectral por debajo de 2,8 kHz en todos los efectos salvo dos variantes de `gummy_break` (3,3 y 3,6 kHz); cada archivo lleva su brillo medido en §3.
- **Un material por sonido** y una duración proporcional a su frecuencia de uso: lo más repetido (cubo lanzado, trazo, botón) es lo más corto y bajo.
- **Variantes** para lo frecuente (golpe, rotura, moneda, botón, trazo, caída de terrón, crítico, lanzamiento, caramelo duro) con variación de tono, sin repetir la misma dos veces seguidas.
- **Jerarquía de volumen:** táctil/frecuente < interfaz < recompensas < jackpot < premio mayor.

**Herramienta de generación.** Todo el audio se generó con **ElevenLabs** (efectos: `eleven_text_to_sound_v3`, `prompt_influence` 0,5; música: `eleven_music_v2_5`). No se usó Suno: no está disponible en este entorno y se acordó trabajar solo con ElevenLabs.

## 2. Auditoría de partida (antes de esta renovación)

Se midieron los 62 efectos y las 4 músicas. Hallazgos que motivaron el trabajo:

- 14 efectos tenían más del 60 % de su energía por encima de 4 kHz (`gold_spawn`, `coin_reward` ×2, `jackpot`, `streak_milestone`, `trail_select`, `unlock`, `hard_candy_break`, `gummy_break`, `prestige_purchase`…), con centroides de 6 a 12 kHz: demasiado brillantes para un juego cozy.
- Casi todas las recompensas estaban a −19/−20 dB RMS, muy por encima de la música (−28 dB).
- `block_miss` (la caída del cubo) era un silbato deslizante; `block_launch` y los paneles usaban whooshes de aire.
- `run_success` usaba trompetas y `special_order` un redoble de caja: poco acogedores.
- La música ya era cozy: 62–99 BPM, centroides de 190–400 Hz, variación de volumen de 0,7 a 6 dB y sin picos; se **conserva**.

## 3. Inventario de sonidos finales

Columnas de nivel: **RMS** y **pico** del archivo (dBFS); **vol. catálogo** es el ajuste en dB de `audio_catalog.gd` (mezcla relativa). **Brillo** = centroide espectral en Hz (menor = más cálido).

### Gameplay

#### `stroke`

- **Archivos:** `assets/audio/gameplay/stroke.wav`, `assets/audio/gameplay/stroke_2.wav`
- **Dónde suena:** Inicio del trazo (SwipeController)
- **Acción que representa:** El dedo empieza a deslizarse sobre los cubos
- **Cómo debe escucharse:** Yema del dedo deslizándose despacio sobre silicona blanda y brillante; roce suave y liso, sin chirrido ni silbido. Muy bajo y cercano.
- **Textura / intensidad / duración:** RMS -28.9 dB, pico -8.9 dB, 0.45–0.45 s; brillo 710 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -3.0 dB.
- **Sensación:** Tacto agradable, casi táctil
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `stroke` (0.6 s): «Fingertip sliding slowly over soft glossy silicone jelly, gentle smooth rubbing, no squeak, close-mic ASMR».
  - Proceso: selección de la toma más cálida, paso bajo 7000 Hz, RMS objetivo -33 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `gummy_hit`

- **Archivos:** `assets/audio/gameplay/gummy_hit.wav`, `assets/audio/gameplay/gummy_hit_2.wav`, `assets/audio/gameplay/gummy_hit_3.wav`
- **Dónde suena:** Golpe a un cubo de gelatina (GummyBlock)
- **Acción que representa:** El trazo impacta un cubo sin romperlo
- **Cómo debe escucharse:** Dedo hundiéndose en gelatina gruesa: golpe grave y redondeado con un pequeño chapoteo de silicona húmeda. Tres variantes con distinta profundidad.
- **Textura / intensidad / duración:** RMS -28.6 dB, pico -1.8 dB, 0.26–0.40 s; brillo 2192 Hz (5 % de la energía sobre 4 kHz); vol. catálogo -4.0 dB.
- **Sensación:** Blandura, peso amable
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `gummy_hit` (0.5 s): «Finger pressing into thick soft jelly, low rounded squishy thud, wet silicone, close-mic ASMR».
  - Proceso: selección de la toma más cálida, paso bajo 4500 Hz, RMS objetivo -27 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `critical_hit`

- **Archivos:** `assets/audio/gameplay/critical_hit.wav`, `assets/audio/gameplay/critical_hit_2.wav`
- **Dónde suena:** Golpe crítico
- **Acción que representa:** Golpe con probabilidad de crítico
- **Cómo debe escucharse:** Apretón firme y cremoso de un cubo de gelatina que se suelta con un pop húmedo, con un «ting» de celesta muy suave por encima (−11 dB). Dos variantes.
- **Textura / intensidad / duración:** RMS -26.8 dB, pico -6.4 dB, 0.70–0.70 s; brillo 1215 Hz (3 % de la energía sobre 4 kHz); vol. catálogo -0.5 dB.
- **Sensación:** Pequeña recompensa táctil, brillo cálido
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `critical_squish` (0.7 s): «Jelly cube pressed firmly and released, deep creamy squish with a soft wet pop, close-mic ASMR». Capa a +0.0 s, +0 dB.
  - `critical_ting` (0.9 s): «Single soft celesta note, warm round tone, short gentle sparkle». Capa a +0.0 s, -11 dB.
  - Proceso: mezcla de capas, paso bajo 6000 Hz, RMS objetivo -25 dB, limitador suave a −1,5 dBFS.

#### `gummy_break`

- **Archivos:** `assets/audio/gameplay/gummy_break.wav`, `assets/audio/gameplay/gummy_break_2.wav`, `assets/audio/gameplay/gummy_break_3.wav`
- **Dónde suena:** Cubo roto (GummyBlock); encadena su recompensa
- **Acción que representa:** El cubo se parte y revela la gomita
- **Cómo debe escucharse:** Cubo de gelatina que se abre con un chasquido cremoso y húmedo y una liberación pegajosa; sin crujido de vidrio. Tres variantes.
- **Textura / intensidad / duración:** RMS -21.9 dB, pico -1.7 dB, 0.70–0.70 s; brillo 3262 Hz (13 % de la energía sobre 4 kHz); vol. catálogo -7.0 dB.
- **Sensación:** Satisfacción ASMR de aplastar y soltar
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `gummy_break` (0.8 s): «Soft jelly gummy cube splitting open with a creamy wet squelch and a sticky release, close-mic ASMR».
  - Proceso: selección de la toma más cálida, paso bajo 4000 Hz, RMS objetivo -25 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `hard_candy_hit`

- **Archivos:** `assets/audio/gameplay/hard_candy_hit.wav`, `assets/audio/gameplay/hard_candy_hit_2.wav`
- **Dónde suena:** Impacto de caramelo duro
- **Acción que representa:** El trazo toca un caramelo duro (penaliza)
- **Cómo debe escucharse:** Caramelo duro pequeño golpeado sobre una mesa de madera: «tock» sordo y corto, sin rebote metálico. Dos variantes.
- **Textura / intensidad / duración:** RMS -26.8 dB, pico -4.8 dB, 0.35–0.35 s; brillo 298 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -2.0 dB.
- **Sensación:** Aviso claro pero amable
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `hard_candy_hit` (0.4 s): «Small hard candy tapped on a wooden table, soft dull tock».
  - Proceso: selección de la toma más cálida, paso bajo 6500 Hz, RMS objetivo -28 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `hard_candy_break`

- **Archivos:** `assets/audio/gameplay/hard_candy_break.wav`, `assets/audio/gameplay/hard_candy_break_2.wav`
- **Dónde suena:** Caramelo duro roto por un comodín
- **Acción que representa:** Un comodín rompe el caramelo
- **Cómo debe escucharse:** Caramelo de roca que se parte con un crujido amortiguado, como morder un cristal de azúcar; cercano, sin esquirlas agudas. Dos variantes.
- **Textura / intensidad / duración:** RMS -30.9 dB, pico -2.3 dB, 0.61–0.68 s; brillo 1530 Hz (4 % de la energía sobre 4 kHz); vol. catálogo 0.5 dB.
- **Sensación:** Crujiente y reconfortante
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `hard_candy_break` (0.8 s): «Hard rock candy cracking with a soft muffled crunch, like biting a sugar crystal, close-mic ASMR».
  - Proceso: selección de la toma más cálida, paso bajo 4500 Hz, RMS objetivo -26 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `gold_spawn`

- **Archivos:** `assets/audio/gameplay/gold_spawn.wav`, `assets/audio/gameplay/gold_spawn_2.wav`
- **Dónde suena:** Aparece un cubo dorado (BlockSpawner)
- **Acción que representa:** Entra un cubo de oro
- **Cómo debe escucharse:** Caja de música suave: tres notas ascendentes y titilantes, cálidas y redondas, con cola corta. Dos variantes.
- **Textura / intensidad / duración:** RMS -25.2 dB, pico -7.2 dB, 1.28–1.28 s; brillo 1812 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -5.0 dB.
- **Sensación:** Pequeña magia, anticipación tranquila
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `gold_spawn` (1.3 s): «Soft music box, three gentle rising twinkling notes, warm, magical».
  - Proceso: selección de la toma más cálida, paso bajo 6000 Hz, RMS objetivo -26 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `warning`

- **Archivos:** `assets/audio/gameplay/warning.wav`
- **Dónde suena:** Tiempo urgente (HUD)
- **Acción que representa:** Quedan pocos segundos
- **Cómo debe escucharse:** Dos golpes graves de mazo sobre madera; recordatorio sereno.
- **Textura / intensidad / duración:** RMS -27.5 dB, pico -13.2 dB, 0.69 s; brillo 307 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -1.5 dB.
- **Sensación:** Atención sin estrés
- **Estado:** Conservado y editado

#### `tool_equip`

- **Archivos:** `assets/audio/gameplay/tool_equip.wav`
- **Dónde suena:** Equipar herramienta (HUD)
- **Acción que representa:** Se cambia de herramienta
- **Cómo debe escucharse:** Mango de madera deslizándose en una bolsa de fieltro: roce suave y un golpe sordo. 
- **Textura / intensidad / duración:** RMS -26.3 dB, pico -10.5 dB, 0.55 s; brillo 2706 Hz (16 % de la energía sobre 4 kHz); vol. catálogo -2.0 dB.
- **Sensación:** Orden, artesanía
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `tool_equip` (0.6 s): «Wooden handle sliding into a soft felt pouch, gentle rustle and soft thump».
  - Proceso: selección de la toma más cálida, paso bajo 4200 Hz, RMS objetivo -28 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `countdown_tick`

- **Archivos:** `assets/audio/gameplay/countdown_tick.wav`
- **Dónde suena:** Cuenta atrás de los últimos segundos
- **Acción que representa:** Cada segundo final
- **Cómo debe escucharse:** Toque seco y cálido de marimba/madera, una sola nota corta.
- **Textura / intensidad / duración:** RMS -21.2 dB, pico -12.0 dB, 0.25 s; brillo 263 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -4.0 dB.
- **Sensación:** Ritmo claro y suave
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `countdown_tick` (0.3 s): «Single soft wooden tap, warm marimba-like tick».
  - Proceso: selección de la toma más cálida, paso bajo 5500 Hz, RMS objetivo -28 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `day_start`

- **Archivos:** `assets/audio/gameplay/day_start.wav`
- **Dónde suena:** Cartel de inicio de día
- **Acción que representa:** Empieza un día nuevo
- **Cómo debe escucharse:** Tres notas de marimba ascendentes que terminan en una campanita; alegre y breve.
- **Textura / intensidad / duración:** RMS -24.4 dB, pico -9.8 dB, 1.79 s; brillo 506 Hz (0 % de la energía sobre 4 kHz); vol. catálogo 0.0 dB.
- **Sensación:** Apertura acogedora de la tienda
- **Estado:** Conservado y editado

#### `combo`

- **Archivos:** `assets/audio/gameplay/combo.wav`
- **Dónde suena:** Combo de trazo (el tono sube con el combo)
- **Acción que representa:** Varios cubos seguidos en un trazo
- **Cómo debe escucharse:** Arpegio de kalimba ascendente y burbujeante.
- **Textura / intensidad / duración:** RMS -24.3 dB, pico -12.7 dB, 0.90 s; brillo 502 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -1.0 dB.
- **Sensación:** Flujo, progresión
- **Estado:** Conservado y editado

#### `block_launch`

- **Archivos:** `assets/audio/gameplay/block_launch.wav`, `assets/audio/gameplay/block_launch_2.wav`, `assets/audio/gameplay/block_launch_3.wav`
- **Dónde suena:** Salida de un cubo (BlockSpawner)
- **Acción que representa:** Un cubo sale lanzado hacia arriba
- **Cómo debe escucharse:** «Fwump» de malvavisco, amortiguado y redondo: un cubo lanzado con suavidad. Sin whoosh ni aire. Muy corto y bajo porque es el sonido más repetido. Tres variantes.
- **Textura / intensidad / duración:** RMS -24.3 dB, pico -12.3 dB, 0.30–0.30 s; brillo 556 Hz (4 % de la energía sobre 4 kHz); vol. catálogo -2.0 dB.
- **Sensación:** Ligereza, juego
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `block_launch` (0.4 s): «Soft muffled marshmallow fwump, a jelly cube gently tossed upward, low and rounded, no whoosh, no air».
  - Proceso: selección de la toma más cálida, paso bajo 5000 Hz, RMS objetivo -31 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `block_miss`

- **Archivos:** `assets/audio/gameplay/block_miss.wav`, `assets/audio/gameplay/block_miss_2.wav`, `assets/audio/gameplay/block_miss_3.wav`
- **Dónde suena:** Caída de un cubo sin romperlo (GummyBlock)
- **Acción que representa:** El cubo/terrón cae fuera de pantalla
- **Cómo debe escucharse:** Caída de un pequeño terrón de azúcar sobre madera: impacto corto, compacto y suave, con un leve crujido cristalino y un rebote diminuto. Sin silbidos ni sonidos agudos de desplazamiento. Tres variantes.
- **Textura / intensidad / duración:** RMS -29.1 dB, pico -7.9 dB, 0.22–0.60 s; brillo 1819 Hz (3 % de la energía sobre 4 kHz); vol. catálogo -3.0 dB.
- **Sensación:** Contacto natural y blando; sin reproche
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `sugar_fall` (0.7 s): «Small sugar cube dropped onto a wooden table, short compact soft tock with a faint crystalline crunch and one tiny bounce».
  - Proceso: selección de la toma más cálida, paso bajo 5500 Hz, RMS objetivo -28 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `obstacle_launch`

- **Archivos:** `assets/audio/gameplay/obstacle_launch.wav`
- **Dónde suena:** Sale un caramelo duro
- **Acción que representa:** Aparece un obstáculo
- **Cómo debe escucharse:** Caramelo duro lanzado: golpe grave y amortiguado, corto, sin whoosh.
- **Textura / intensidad / duración:** RMS -26.3 dB, pico -10.3 dB, 0.45 s; brillo 80 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -2.0 dB.
- **Sensación:** Aviso discreto
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `obstacle_launch` (0.5 s): «Hard candy thrown, low muffled thump, short, no whoosh».
  - Proceso: selección de la toma más cálida, paso bajo 4500 Hz, RMS objetivo -28 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `streak_break`

- **Archivos:** `assets/audio/gameplay/streak_break.wav`
- **Dónde suena:** Se pierde la racha
- **Acción que representa:** La racha se rompe
- **Cómo debe escucharse:** Gelatina que se desinfla con un suspiro de squish descendente, pequeño.
- **Textura / intensidad / duración:** RMS -24.6 dB, pico -2.3 dB, 0.80 s; brillo 1908 Hz (6 % de la energía sobre 4 kHz); vol. catálogo -5.0 dB.
- **Sensación:** Comprensivo, sin castigo
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `streak_break` (0.8 s): «Soft jelly deflating, gentle downward squish sigh, small».
  - Proceso: selección de la toma más cálida, paso bajo 5000 Hz, RMS objetivo -27 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `low_energy`

- **Archivos:** `assets/audio/gameplay/low_energy.wav`
- **Dónde suena:** Resistencia baja (HUD)
- **Acción que representa:** Poca resistencia
- **Cómo debe escucharse:** Doble latido grave con un zumbido bajo.
- **Textura / intensidad / duración:** RMS -30.0 dB, pico -11.3 dB, 0.95 s; brillo 57 Hz (0 % de la energía sobre 4 kHz); vol. catálogo 0.0 dB.
- **Sensación:** Aviso suave del cuerpo
- **Estado:** Conservado y editado

#### `chain_pop`

- **Archivos:** `assets/audio/gameplay/chain_pop.wav`
- **Dónde suena:** Cadena de herramienta o receta
- **Acción que representa:** Reacción en cadena entre cubos
- **Cómo debe escucharse:** Tres burbujitas húmedas y suaves en cascada, cercanas.
- **Textura / intensidad / duración:** RMS -30.6 dB, pico -7.4 dB, 0.55 s; brillo 541 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -1.0 dB.
- **Sensación:** Divertido, burbujeante
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `chain_pop` (0.6 s): «Three tiny soft bubble pops in a row, wet and gentle, close-mic».
  - Proceso: selección de la toma más cálida, paso bajo 6500 Hz, RMS objetivo -28 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

### Recompensas

#### `coin_reward`

- **Archivos:** `assets/audio/rewards/coin_reward.wav`, `assets/audio/rewards/coin_reward_2.wav`, `assets/audio/rewards/coin_reward_3.wav`
- **Dónde suena:** Recompensa normal al romper
- **Acción que representa:** Se cobra una gomita
- **Cómo debe escucharse:** Cuenta de madera cayendo en un cuenco de cerámica: tintineo cálido y pequeño. Tres variantes con tono distinto.
- **Textura / intensidad / duración:** RMS -22.6 dB, pico -3.4 dB, 0.35–0.40 s; brillo 1168 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -6.0 dB.
- **Sensación:** Ganancia amable que no cansa
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `coin_reward` (0.7 s): «A small wooden bead dropping into a ceramic bowl, soft warm clink, gentle».
  - Proceso: selección de la toma más cálida, paso bajo 6500 Hz, RMS objetivo -27 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `jackpot`

- **Archivos:** `assets/audio/rewards/jackpot.wav`
- **Dónde suena:** Jackpot (probabilidad por Suerte)
- **Acción que representa:** Se produce un jackpot normal
- **Cómo debe escucharse:** Glissando de arpa ascendente seguido de carillones suaves de glockenspiel con cola brillante, y un chorro de monedas cayendo con suavidad en un cuenco (capa a −6 dB). Unos 2,7 s.
- **Textura / intensidad / duración:** RMS -23.3 dB, pico -7.0 dB, 2.71 s; brillo 612 Hz (3 % de la energía sobre 4 kHz); vol. catálogo -1.8 dB.
- **Sensación:** Celebración clara, brillante pero cálida
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `jackpot_chime` (2.8 s): «Gentle harp glissando rising, followed by soft glockenspiel chimes, warm shimmering tail, cozy». Capa a +0.0 s, +0 dB.
  - `jackpot_coins` (2.0 s): «Coins pouring gently into a ceramic bowl, soft warm clinks». Capa a +0.2 s, -6 dB.
  - Proceso: mezcla de capas, paso bajo 7500 Hz, RMS objetivo -22 dB, limitador suave a −1,5 dBFS.

#### `jackpot_grand`

- **Archivos:** `assets/audio/rewards/jackpot_grand.wav`
- **Dónde suena:** Gomita dorada (premio mayor)
- **Acción que representa:** El cubo era dorado: jackpot ×2 de recompensa
- **Cómo debe escucharse:** Capa 1: oleada cálida de pad suave. Capa 2: glissando largo de arpa por dos octavas. Capa 3 (a 1,2 s): melodía de celesta y glockenspiel en cuatro notas con acorde final. Capa 4: polvo de destellos finos. Capa 5: monedas. Unos 4,5 s con una subida y un cierre memorable.
- **Textura / intensidad / duración:** RMS -21.5 dB, pico -7.1 dB, 4.47 s; brillo 791 Hz (1 % de la energía sobre 4 kHz); vol. catálogo 1.6 dB.
- **Sensación:** Recompensa excepcional, más rica y larga que el jackpot
- **Estado:** Nuevo (v0.5)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `grand_swell` (4.5 s): «Warm soft pad swell rising and fading, gentle and cozy, no percussion». Capa a +0.0 s, -4 dB.
  - `grand_harp` (3.5 s): «Long warm harp glissando rising through two octaves, magical, gentle». Capa a +0.0 s, +0 dB.
  - `grand_bells` (4.0 s): «Soft celesta and glockenspiel melody, four ascending notes, finishing on a warm held chord with gentle shimmer». Capa a +1.2 s, +0 dB.
  - `grand_sparkle` (3.0 s): «Soft shower of fine sparkling chimes, gentle glitter dust, warm». Capa a +1.6 s, -8 dB.
  - `jackpot_coins` (2.0 s): «Coins pouring gently into a ceramic bowl, soft warm clinks». Capa a +2.2 s, -7 dB.
  - Proceso: mezcla de capas, paso bajo 8000 Hz, RMS objetivo -20 dB, limitador suave a −1,5 dBFS.

#### `bonus_start`

- **Archivos:** `assets/audio/rewards/bonus_start.wav`
- **Dónde suena:** Meta del día alcanzada
- **Acción que representa:** Se cumple la meta; empieza el bonus
- **Cómo debe escucharse:** Estallido de campanas con una lluvia de destellos suave.
- **Textura / intensidad / duración:** RMS -26.4 dB, pico -6.5 dB, 1.24 s; brillo 1175 Hz (2 % de la energía sobre 4 kHz); vol. catálogo -2.5 dB.
- **Sensación:** Alivio y alegría
- **Estado:** Conservado y editado

#### `streak_milestone`

- **Archivos:** `assets/audio/rewards/streak_milestone.wav`
- **Dónde suena:** Hitos de racha
- **Acción que representa:** Se alcanza un hito de racha
- **Cómo debe escucharse:** Dos notas de celesta ascendentes con un brillo cálido.
- **Textura / intensidad / duración:** RMS -23.7 dB, pico -8.6 dB, 0.95 s; brillo 1796 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -4.5 dB.
- **Sensación:** Orgullo suave
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `streak_milestone` (1.2 s): «Two soft rising celesta notes with a warm gentle shimmer».
  - Proceso: selección de la toma más cálida, paso bajo 6500 Hz, RMS objetivo -25 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `day_complete`

- **Archivos:** `assets/audio/rewards/day_complete.wav`
- **Dónde suena:** Día completado
- **Acción que representa:** Termina el día cumpliendo la meta
- **Cómo debe escucharse:** Jingle breve de xilófono y glockenspiel que cierra en acorde brillante.
- **Textura / intensidad / duración:** RMS -23.8 dB, pico -6.2 dB, 1.98 s; brillo 1247 Hz (7 % de la energía sobre 4 kHz); vol. catálogo -2.5 dB.
- **Sensación:** Cierre satisfactorio
- **Estado:** Conservado y editado

#### `run_success`

- **Archivos:** `assets/audio/rewards/run_success.wav`
- **Dónde suena:** Negocio exitoso (créditos)
- **Acción que representa:** Se completa el negocio
- **Cómo debe escucharse:** Caja de música y marimba con una melodía alegre y corta; sin metales.
- **Textura / intensidad / duración:** RMS -23.5 dB, pico -5.7 dB, 3.80 s; brillo 1048 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -6.5 dB.
- **Sensación:** Triunfo acogedor
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `run_success` (4.0 s): «Warm cozy music box and marimba, short happy melody, gentle celebration, no brass».
  - Proceso: selección de la toma más cálida, paso bajo 6500 Hz, RMS objetivo -24 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `run_failure`

- **Archivos:** `assets/audio/rewards/run_failure.wav`
- **Dónde suena:** Quiebra
- **Acción que representa:** No se cumple la meta del día
- **Cómo debe escucharse:** Tres notas descendentes de kalimba, calmadas y reconfortantes.
- **Textura / intensidad / duración:** RMS -25.8 dB, pico -2.8 dB, 1.88 s; brillo 301 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -5.0 dB.
- **Sensación:** Consuelo; invita a reintentar
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `run_failure` (2.0 s): «Soft gentle descending three notes on a kalimba, calm and comforting».
  - Proceso: selección de la toma más cálida, paso bajo 5500 Hz, RMS objetivo -26 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `achievement`

- **Archivos:** `assets/audio/rewards/achievement.wav`
- **Dónde suena:** Aviso de logro (toast)
- **Acción que representa:** Se desbloquea un logro
- **Cómo debe escucharse:** Campanita de trofeo con un brillo suave y una cola corta.
- **Textura / intensidad / duración:** RMS -25.2 dB, pico -7.3 dB, 1.87 s; brillo 2064 Hz (6 % de la energía sobre 4 kHz); vol. catálogo -3.0 dB.
- **Sensación:** Reconocimiento
- **Estado:** Conservado y editado

### Interfaz

#### `purchase`

- **Archivos:** `assets/audio/ui/purchase.wav`
- **Dónde suena:** Compra de mejora u oferta
- **Acción que representa:** Se compra algo
- **Cómo debe escucharse:** Monedas pequeñas cayendo en un tarro de cerámica y una campanita cálida.
- **Textura / intensidad / duración:** RMS -21.8 dB, pico -2.0 dB, 0.65 s; brillo 1528 Hz (17 % de la energía sobre 4 kHz); vol. catálogo -9.0 dB.
- **Sensación:** Intercambio agradable
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `purchase` (1.0 s): «Small coins dropped into a ceramic jar followed by a soft warm chime».
  - Proceso: selección de la toma más cálida, paso bajo 4500 Hz, RMS objetivo -25 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `unlock`

- **Archivos:** `assets/audio/ui/unlock.wav`
- **Dónde suena:** Desbloquear receta o herramienta
- **Acción que representa:** Se desbloquea algo
- **Cómo debe escucharse:** Dos notas ascendentes de caja de música, suaves y cálidas.
- **Textura / intensidad / duración:** RMS -23.4 dB, pico -7.5 dB, 1.20 s; brillo 972 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -11.5 dB.
- **Sensación:** Descubrimiento
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `unlock` (1.2 s): «Gentle music box two note rising twinkle, soft and warm».
  - Proceso: selección de la toma más cálida, paso bajo 6500 Hz, RMS objetivo -25 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `button_press`

- **Archivos:** `assets/audio/ui/button_press.wav`, `assets/audio/ui/button_press_2.wav`, `assets/audio/ui/button_press_3.wav`
- **Dónde suena:** Botones y sliders
- **Acción que representa:** Se pulsa un botón
- **Cómo debe escucharse:** Toque redondeado sobre un malvavisco blando: pop amortiguado y muy corto. Tres variantes con ligera variación de tono.
- **Textura / intensidad / duración:** RMS -28.2 dB, pico -10.3 dB, 0.15–0.20 s; brillo 569 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -3.0 dB.
- **Sensación:** Táctil y discreto
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `button_press` (0.3 s): «Soft rounded tap on a squishy marshmallow, gentle muffled pop, very short, ASMR».
  - Proceso: selección de la toma más cálida, paso bajo 6000 Hz, RMS objetivo -29 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `button_back`

- **Archivos:** `assets/audio/ui/button_back.wav`
- **Dónde suena:** Botones de cerrar/volver
- **Acción que representa:** Se retrocede
- **Cómo debe escucharse:** Toque grave y blando sobre una almohada.
- **Textura / intensidad / duración:** RMS -25.5 dB, pico -7.7 dB, 0.20 s; brillo 144 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -5.0 dB.
- **Sensación:** Despedida suave
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `button_back` (0.3 s): «Lower softer pillow tap, gentle muffled thump, very short».
  - Proceso: selección de la toma más cálida, paso bajo 5000 Hz, RMS objetivo -29 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `tab_change`

- **Archivos:** `assets/audio/ui/tab_change.wav`
- **Dónde suena:** Cambio de pestaña
- **Acción que representa:** Se cambia de sección
- **Cómo debe escucharse:** Toque de madera suave con un clic redondo diminuto.
- **Textura / intensidad / duración:** RMS -28.3 dB, pico -4.6 dB, 0.12 s; brillo 1951 Hz (2 % de la energía sobre 4 kHz); vol. catálogo -2.0 dB.
- **Sensación:** Orden, fluidez
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `tab_change` (0.3 s): «Soft wooden tap with a tiny round click, gentle, short».
  - Proceso: selección de la toma más cálida, paso bajo 6000 Hz, RMS objetivo -30 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `modal_open`

- **Archivos:** `assets/audio/ui/modal_open.wav`
- **Dónde suena:** Abrir paneles
- **Acción que representa:** Aparece una ventana
- **Cómo debe escucharse:** Roce de tela y papel con un golpe sordo de almohada: un panel que se abre.
- **Textura / intensidad / duración:** RMS -27.1 dB, pico -5.2 dB, 0.35 s; brillo 256 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -5.0 dB.
- **Sensación:** Calma, sin salto
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `modal_open` (0.6 s): «Soft cloth and paper rustle with a gentle pillow thump, a small panel opening».
  - Proceso: selección de la toma más cálida, paso bajo 5500 Hz, RMS objetivo -28 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `modal_close`

- **Archivos:** `assets/audio/ui/modal_close.wav`
- **Dónde suena:** Cerrar paneles
- **Acción que representa:** Se cierra una ventana
- **Cómo debe escucharse:** Roce de tela que se cierra con un golpe grave suave.
- **Textura / intensidad / duración:** RMS -25.1 dB, pico -3.8 dB, 0.31 s; brillo 91 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -7.5 dB.
- **Sensación:** Calma
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `modal_close` (0.5 s): «Soft cloth rustle closing with a gentle low thump, small».
  - Proceso: selección de la toma más cálida, paso bajo 5500 Hz, RMS objetivo -29 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `action_success`

- **Archivos:** `assets/audio/ui/action_success.wav`
- **Dónde suena:** Guardar y salir / reiniciar
- **Acción que representa:** Acción confirmada
- **Cómo debe escucharse:** Campanita doble de glockenspiel, cálida.
- **Textura / intensidad / duración:** RMS -26.5 dB, pico -10.1 dB, 0.89 s; brillo 2104 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -2.5 dB.
- **Sensación:** Confirmación tranquila
- **Estado:** Conservado y editado

#### `pause_in`

- **Archivos:** `assets/audio/ui/pause_in.wav`
- **Dónde suena:** Abrir pausa (apaga la música)
- **Acción que representa:** Se pausa el juego
- **Cómo debe escucharse:** Golpe grave amortiguado y un descenso suave.
- **Textura / intensidad / duración:** RMS -27.8 dB, pico -15.0 dB, 0.69 s; brillo 52 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -1.5 dB.
- **Sensación:** Respiro
- **Estado:** Conservado y editado

#### `resume_out`

- **Archivos:** `assets/audio/ui/resume_out.wav`
- **Dónde suena:** Cerrar pausa
- **Acción que representa:** Se reanuda
- **Cómo debe escucharse:** Ascenso suave con un pop brillante pequeño.
- **Textura / intensidad / duración:** RMS -27.9 dB, pico -9.8 dB, 0.59 s; brillo 492 Hz (0 % de la energía sobre 4 kHz); vol. catálogo 0.0 dB.
- **Sensación:** Vuelta a la acción
- **Estado:** Conservado y editado

#### `offer_reserve`

- **Archivos:** `assets/audio/ui/offer_reserve.wav`
- **Dónde suena:** Reservar una oferta
- **Acción que representa:** Se reserva para mañana
- **Cómo debe escucharse:** Pegatina pequeña presionada sobre papel: toque suave y un despegue delicado.
- **Textura / intensidad / duración:** RMS -25.2 dB, pico -2.4 dB, 0.35 s; brillo 2382 Hz (9 % de la energía sobre 4 kHz); vol. catálogo -3.0 dB.
- **Sensación:** Gesto cuidadoso
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `offer_reserve` (0.4 s): «Small sticker pressed onto paper, soft tap and gentle peel».
  - Proceso: selección de la toma más cálida, paso bajo 4000 Hz, RMS objetivo -29 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `special_order`

- **Archivos:** `assets/audio/ui/special_order.wav`
- **Dónde suena:** Cartel de pedido especial
- **Acción que representa:** Llega un pedido especial
- **Cómo debe escucharse:** Campanilla de puerta de tienda, dos tonos suaves (ding-dong) y cálidos.
- **Textura / intensidad / duración:** RMS -23.8 dB, pico -11.9 dB, 1.46 s; brillo 687 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -3.0 dB.
- **Sensación:** Hospitalidad
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `special_order` (1.5 s): «Gentle shop door bell, soft two-tone ding-dong, warm».
  - Proceso: selección de la toma más cálida, paso bajo 6000 Hz, RMS objetivo -26 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `trail_select`

- **Archivos:** `assets/audio/ui/trail_select.wav`
- **Dónde suena:** Elegir color del trazo
- **Acción que representa:** Se elige un trazo
- **Cómo debe escucharse:** Destello burbujeante muy suave, finas burbujas y centelleo cálido.
- **Textura / intensidad / duración:** RMS -23.5 dB, pico -9.1 dB, 0.60 s; brillo 2186 Hz (18 % de la energía sobre 4 kHz); vol. catálogo -4.0 dB.
- **Sensación:** Detalle bonito
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `trail_select` (0.7 s): «Quiet soft fizzy sparkle, gentle fine bubbles, short, warm».
  - Proceso: selección de la toma más cálida, paso bajo 3000 Hz, RMS objetivo -30 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

### Cartas

#### `card_flip`

- **Archivos:** `assets/audio/cards/card_flip.wav`, `assets/audio/cards/card_flip_2.wav`
- **Dónde suena:** Seleccionar carta (vista previa)
- **Acción que representa:** Se toca un comodín
- **Cómo debe escucharse:** Naipe que se desliza y gira con un roce de papel.
- **Textura / intensidad / duración:** RMS -29.8 dB, pico -7.5 dB, 0.15–0.21 s; brillo 1438 Hz (2 % de la energía sobre 4 kHz); vol. catálogo 0.0 dB.
- **Sensación:** Ligereza
- **Estado:** Conservado y editado

#### `card_select`

- **Archivos:** `assets/audio/cards/card_select.wav`
- **Dónde suena:** Confirmar comodín
- **Acción que representa:** Se elige un comodín
- **Cómo debe escucharse:** Naipe colocado con suavidad sobre fieltro verde con un tintineo diminuto.
- **Textura / intensidad / duración:** RMS -28.3 dB, pico -1.7 dB, 0.70 s; brillo 831 Hz (8 % de la energía sobre 4 kHz); vol. catálogo -1.5 dB.
- **Sensación:** Elección con cuidado
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `card_select` (0.8 s): «A playing card placed down softly on green felt with a tiny soft chime».
  - Proceso: selección de la toma más cálida, paso bajo 6500 Hz, RMS objetivo -27 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `card_deal`

- **Archivos:** `assets/audio/cards/card_deal.wav`
- **Dónde suena:** Reparto de comodines
- **Acción que representa:** Se reparten las cartas
- **Cómo debe escucharse:** Varios naipes deslizándose con suavidad sobre fieltro.
- **Textura / intensidad / duración:** RMS -24.8 dB, pico -1.8 dB, 0.86 s; brillo 1619 Hz (13 % de la energía sobre 4 kHz); vol. catálogo -0.5 dB.
- **Sensación:** Mesa acogedora
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `card_deal` (0.9 s): «Playing cards softly sliding across felt».
  - Proceso: selección de la toma más cálida, paso bajo 5000 Hz, RMS objetivo -28 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `reroll`

- **Archivos:** `assets/audio/cards/reroll.wav`
- **Dónde suena:** Cambiar cartas u ofertas
- **Acción que representa:** Se rebaraja
- **Cómo debe escucharse:** Baraja mezclándose despacio y con suavidad sobre fieltro.
- **Textura / intensidad / duración:** RMS -25.6 dB, pico -1.6 dB, 0.91 s; brillo 1094 Hz (6 % de la energía sobre 4 kHz); vol. catálogo -2.5 dB.
- **Sensación:** Paciencia, juego
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `reroll` (1.0 s): «Deck of cards shuffled slowly and softly on felt».
  - Proceso: selección de la toma más cálida, paso bajo 6000 Hz, RMS objetivo -28 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `family_complete`

- **Archivos:** `assets/audio/cards/family_complete.wav`
- **Dónde suena:** Se completa una familia de comodines
- **Acción que representa:** Tres de una familia
- **Cómo debe escucharse:** Tres notas de campana ascendentes con una oleada mágica cálida.
- **Textura / intensidad / duración:** RMS -24.6 dB, pico -8.7 dB, 1.49 s; brillo 1418 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -2.0 dB.
- **Sensación:** Colección completada
- **Estado:** Conservado y editado

### Prestigio

#### `prestige_purchase`

- **Archivos:** `assets/audio/prestige/prestige_purchase.wav`
- **Dónde suena:** Compra permanente de prestigio
- **Acción que representa:** Se compra una ventaja de prestigio
- **Cómo debe escucharse:** Campana profunda y cálida: un único golpe suave con brillo largo y tranquilo (la toma original bajada una octava para quitarle agudos).
- **Textura / intensidad / duración:** RMS -28.0 dB, pico -6.9 dB, 2.20 s; brillo 2549 Hz (0 % de la energía sobre 4 kHz); vol. catálogo 1.0 dB.
- **Sensación:** Algo duradero
- **Estado:** Nuevo (v0.5, reemplaza al anterior)
- **Descripción de generación (punto de partida para rehacerlo):**
  - `prestige_purchase` (1.2 s): «Soft deep warm bell, one gentle strike with a calm long shimmer». Después se reproduce a 0,5× (una octava más grave).
  - Proceso: selección de la toma más cálida, paso bajo 5000 Hz, RMS objetivo -28 dB (+ compensación de nivel), limitador suave a −1,5 dBFS.

#### `prestige_earned`

- **Archivos:** `assets/audio/prestige/prestige_earned.wav`
- **Dónde suena:** Reputación ganada
- **Acción que representa:** Se ganan estrellas
- **Cómo debe escucharse:** Glissando de arpa ascendente que termina en un destello de estrella.
- **Textura / intensidad / duración:** RMS -24.0 dB, pico -10.1 dB, 1.71 s; brillo 628 Hz (0 % de la energía sobre 4 kHz); vol. catálogo -3.0 dB.
- **Sensación:** Magia serena
- **Estado:** Conservado y editado

Resumen: 34 sonidos nuevos y 13 conservados y editados (solo nivel y paso bajo).

### Alias (eventos que reutilizan otro sonido)

`gummy_reveal` → `gummy_break`, `fragments` → `gummy_break`, `gold_reward` → `jackpot`, `hard_candy_protected` → `hard_candy_hit`, `time_warning` → `warning`, `recipe_unlock` → `unlock`, `tool_unlock` → `unlock`, `navigation` → `button_press`, `confirm` → `button_press`, `pause` → `pause_in`, `resume` → `resume_out`, `cancel` → `button_back`, `settings_feedback` → `button_press`, `save_success` → `action_success`, `reset_success` → `action_success`, `run_quit` → `modal_open`, `credits` → `day_complete`.

## 4. Música y ambiente por sección

La música se **conserva**: la auditoría la confirma como cozy (ver §2) y se mantiene el sistema de contextos con fundido cruzado de 1,1 s. Los archivos no se regeneraron en esta renovación; abajo, sus mediciones y la descripción de uso para poder rehacerlos.

| Sección | Archivo | Duración | BPM aprox. | Brillo (Hz) | Papel |
|---|---|---|---|---|---|
| Menú principal | `assets/audio/music/menu_music.ogg` | 69 s | ~99 | 303 | Cálido y relajante: acompaña sin presionar |
| Mercado y elección de comodín | `assets/audio/music/market_music.ogg` | 61 s | ~92 | 194 | Acogedor, para navegar sin distraer |
| Partida | `assets/audio/music/game_music.ogg` | 77 s | ~62 | 181 | Lento y estable (variación 0,7 dB) para sesiones largas |
| Bonus tras la meta | `assets/audio/music/bonus_music.ogg` | 57 s | ~68 | 225 | Un poco más luminoso, sin urgencia |

Ambientes bajo la música (bucle de 18,5 s, ~−33 dB RMS): `ambient_menu.ogg` (menú y mercado, murmullo cálido de tienda) y `ambient_game.ogg` (partida y bonus).

Reglas de uso: menú → `menu_music`; partida (y cada día nuevo) → `game_music`; meta alcanzada → `bonus_music`; elegir comodín y mercado → `market_music`. La música baja unos 7 dB bajo los jingles (`DUCKING`) y en la pausa se cierra con un filtro paso bajo a 900 Hz.

## 5. Configuración de volúmenes y mezcla

- **Buses:** `Music`, `SFX` (ajustables por el jugador) y `Master` con limitador duro de seguridad.
- **Constantes (`sound_manager.gd`):** música −8 dB, ambiente −3 dB, ducking de música a −15 dB bajo jingles, fundido de 1,1 s, filtro de pausa 900 Hz, pool de 12 voces.
- **Anti-metralleta:** separación mínima entre repeticiones (`MIN_INTERVAL`: lanzamiento 0,09 s, caída 0,25 s, trazo 0,05 s, botón 0,04 s…) y variación de tono (`PITCH_VARIATION`, 2–6 %).
- **Duraciones de ducking:** jackpot 2,6 s y premio mayor 4,6 s, para que la música no tape el jingle.

### Medición en el juego real

Sesión grabada con el motor (`tools/validation/record_audio_session.gd`) y medida con `analyze_audio_session.py`. «Sobre el lecho» es el RMS del evento (ventana de 160 ms alrededor del pico) menos el RMS de música + ambiente de su sección.

```text
Lecho  menú: -32.2 dB RMS   partida: -27.9 dB RMS
evento                pico     rms  vs lecho  (medias de las tomas aisladas; rango entre variantes)
button_press         -9.5             +3.2  [-1.2 a +8.2]
tab_change           -6.6             +3.4
modal_open           -9.8             +4.9
button_back         -12.8             +5.3
modal_close         -11.9             +6.0
purchase            -10.6             +7.1
unlock              -16.4             +6.4
block_launch        -10.4             +3.6  [+0.9 a +6.9]
stroke               -9.5             +2.6  [+1.0 a +3.9]
gummy_hit            -5.9             +3.3  [+1.2 a +4.6]
gummy_break          -7.3             +4.2  [+2.9 a +5.8]
coin_reward          -7.3             +4.0  [+1.4 a +6.6]
critical_hit         -6.3             +5.3  [+3.5 a +7.5]
hard_candy_hit       -3.8             +5.0  [+4.2 a +6.5]
hard_candy_break     -1.1             +6.1  [+4.2 a +7.5]
block_miss           -4.3             +3.6  [+2.1 a +6.2]
chain_pop            -7.0             +4.1  [+3.2 a +5.9]
tool_equip          -10.8             +5.8
gold_spawn          -10.4             +7.5
combo               -12.0             +6.0
streak_milestone    -11.9             +6.2
streak_break         -7.1             +5.4
warning             -11.5             +6.2
low_energy          -10.6             +5.5
countdown_tick      -13.6             +4.3
day_start           -11.5             +5.8
obstacle_launch     -11.5             +4.8
offer_reserve        -4.4             +5.7
special_order       -13.1             +6.1
trail_select        -12.4             +4.9
card_flip            -7.7             +1.5
card_select          -2.6             +6.3
card_deal            -2.1             +5.4
reroll               -3.5             +6.1
family_complete     -10.7             +6.5
pause_in            -14.1             +5.6
resume_out           -9.7             +5.9
action_success      -12.9             +5.8
prestige_earned     -11.3             +6.3
jackpot              -8.2            +10.0
jackpot_grand        -4.9            +15.0
bonus_start          -9.4             +6.5
day_complete         -8.0             +6.7
achievement          -9.1             +6.6
prestige_purchase    -5.9             +8.9
run_success         -11.4             +6.6
run_failure          -7.5             +6.0
Pico máximo de toda la sesión: -1.1 dBFS

Nota: tras esta medición se bajó jackpot_grand 1,5 dB (3,1 → 1,6 en el catálogo): queda en ≈ +13,5 dB sobre el lecho, aún 3,5 dB por encima del jackpot.
```

### Tabla de volúmenes por evento (`audio_catalog.gd`)

| Evento | Carpeta | dB |
|---|---|---|
| `stroke` | gameplay | -3.0 |
| `gummy_hit` | gameplay | -4.0 |
| `critical_hit` | gameplay | -0.5 |
| `gummy_break` | gameplay | -7.0 |
| `hard_candy_hit` | gameplay | -2.0 |
| `hard_candy_break` | gameplay | 0.5 |
| `gold_spawn` | gameplay | -5.0 |
| `warning` | gameplay | -1.5 |
| `tool_equip` | gameplay | -2.0 |
| `countdown_tick` | gameplay | -4.0 |
| `day_start` | gameplay | 0.0 |
| `combo` | gameplay | -1.0 |
| `block_launch` | gameplay | -2.0 |
| `block_miss` | gameplay | -3.0 |
| `obstacle_launch` | gameplay | -2.0 |
| `streak_break` | gameplay | -5.0 |
| `low_energy` | gameplay | 0.0 |
| `chain_pop` | gameplay | -1.0 |
| `coin_reward` | rewards | -6.0 |
| `bonus_start` | rewards | -2.5 |
| `jackpot` | rewards | -1.8 |
| `jackpot_grand` | rewards | 1.6 |
| `streak_milestone` | rewards | -4.5 |
| `day_complete` | rewards | -2.5 |
| `run_success` | rewards | -6.5 |
| `run_failure` | rewards | -5.0 |
| `achievement` | rewards | -3.0 |
| `purchase` | ui | -9.0 |
| `unlock` | ui | -11.5 |
| `button_press` | ui | -3.0 |
| `button_back` | ui | -5.0 |
| `tab_change` | ui | -2.0 |
| `modal_open` | ui | -5.0 |
| `modal_close` | ui | -7.5 |
| `action_success` | ui | -2.5 |
| `pause_in` | ui | -1.5 |
| `resume_out` | ui | 0.0 |
| `offer_reserve` | ui | -3.0 |
| `special_order` | ui | -3.0 |
| `trail_select` | ui | -4.0 |
| `card_flip` | cards | 0.0 |
| `card_select` | cards | -1.5 |
| `card_deal` | cards | -0.5 |
| `reroll` | cards | -2.5 |
| `family_complete` | cards | -2.0 |
| `prestige_purchase` | prestige | 1.0 |
| `prestige_earned` | prestige | -3.0 |

## 6. Recursos descartados y motivo

Se sustituyeron todos los efectos de la versión anterior (ElevenLabs v0.041) salvo los 13 conservados. Esa versión solo existe en la copia `~/Descargas/CrazyGummy_audio_backup_v2/` (no estaba commiteada); el commit `644d0a7` conserva la primera versión sintetizada.

| Evento | Motivo de la sustitución | Antes (centroide / % sobre 4 kHz) | Ahora |
|---|---|---|---|
| `block_miss` | silbato deslizante descendente: el «silbido» que se quería eliminar | 995 Hz / 0 % | 1819 Hz / 3 % |
| `block_launch` | boing con whoosh de aire | 132 Hz / 0 % | 556 Hz / 4 % |
| `stroke` | swish agudo y aireado | 2058 Hz / 4 % | 710 Hz / 0 % |
| `obstacle_launch` | whoosh de cristal (89 % de energía sobre 4 kHz) | 7545 Hz / 90 % | 80 Hz / 0 % |
| `gold_spawn` | 99 % de la energía por encima de 4 kHz (centroide 10 kHz) | 10523 Hz / 99 % | 1812 Hz / 0 % |
| `gummy_break` | estallido húmedo con crujido agudo (centroide 6 kHz) | 5922 Hz / 74 % | 3262 Hz / 13 % |
| `hard_candy_break` | cristales rotos muy agudos (centroide 9 kHz) | 9191 Hz / 94 % | 1530 Hz / 4 % |
| `coin_reward` | tintineos de moneda muy agudos (centroide 5–12 kHz) | 5369 Hz / 36 % | 1168 Hz / 0 % |
| `jackpot` | tragaperras con cascada de monedas muy brillante (77 % sobre 4 kHz) y a −19 dB RMS | 8876 Hz / 77 % | 612 Hz / 3 % |
| `streak_milestone` | barrido de campanas muy agudo (centroide 7,9 kHz) | 7878 Hz / 99 % | 1796 Hz / 0 % |
| `run_success` | fanfarria con trompetas, poco cozy | 1414 Hz / 6 % | 1048 Hz / 0 % |
| `run_failure` | trombón cómico descendente | 773 Hz / 0 % | 301 Hz / 0 % |
| `special_order` | alarma con redoble de caja | 1145 Hz / 8 % | 687 Hz / 0 % |
| `trail_select` | destello de 11 kHz | 10981 Hz / 100 % | 2186 Hz / 18 % |
| `unlock` | brillo de 11 kHz | 10959 Hz / 96 % | 972 Hz / 0 % |
| `purchase` | caja registradora brillante (50 % sobre 4 kHz) | 5335 Hz / 50 % | 1528 Hz / 17 % |
| `card_deal` | mezcla de papel muy aguda | 3997 Hz / 47 % | 1619 Hz / 13 % |
| `card_select` | golpe de carta con destello agudo | 3991 Hz / 36 % | 831 Hz / 8 % |
| `modal_open` | whoosh de aire | 476 Hz / 4 % | 256 Hz / 0 % |
| `modal_close` | whoosh de aire | 2354 Hz / 19 % | 91 Hz / 0 % |
| `button_press` | clics digitales secos | 1781 Hz / 1 % | 569 Hz / 0 % |
| `button_back` | clic digital | 733 Hz / 0 % | 144 Hz / 0 % |
| `tab_change` | doble tic seco | 1804 Hz / 8 % | 1951 Hz / 2 % |
| `chain_pop` | pops agudos (19 % sobre 4 kHz) | 2804 Hz / 19 % | 541 Hz / 0 % |
| `prestige_purchase` | campana muy brillante (94 % sobre 4 kHz) | 5275 Hz / 94 % | 2549 Hz / 0 % |
| `tool_equip` | clic de gatillo con destello | 1776 Hz / 13 % | 2706 Hz / 16 % |
| `countdown_tick` | tic de reloj de madera demasiado seco | 1991 Hz / 4 % | 263 Hz / 0 % |
| `gummy_hit` | golpes de caucho algo secos y brillantes en dos variantes | 711 Hz / 6 % | 2192 Hz / 5 % |
| `critical_hit` | chasquido agudo con «ping» de vidrio | 1989 Hz / 1 % | 1215 Hz / 3 % |
| `hard_candy_hit` | clack vítreo | 2806 Hz / 18 % | 298 Hz / 0 % |
| `streak_break` | squelch cómico muy agudo | 3035 Hz / 33 % | 1908 Hz / 6 % |
| `offer_reserve` | tick agudo | 3950 Hz / 26 % | 2382 Hz / 9 % |

También se descartó `warning_short.wav` (sin uso). Los archivos intermedios de generación (tomas no elegidas) no se conservan en el repositorio: se pueden regenerar con los prompts de §3.

## 7. Pendientes y limitaciones

- **Suno no se utilizó:** no hay integración disponible en este entorno; todo se hizo con ElevenLabs.
- **Sin escucha humana:** la selección de tomas y el ajuste de mezcla se hicieron por análisis (espectro, picos, nivel frente a la música en una sesión grabada del juego real). Conviene una pasada de oído, sobre todo a `gummy_break`, `jackpot` frente a `jackpot_grand`, y las variantes de `block_miss`.
- `gummy_break` y `prestige_purchase` conservan algo de energía aguda (ver §3) por la naturaleza del material; se suavizaron con paso bajo, pero siguen siendo los más brillantes de su categoría.
- `trail_select` (destello burbujeante) es lo más cercano a un «shhh» de ruido: si resulta molesto, sustituirlo por una nota única de celesta muy baja.
- La música no se regeneró: se conserva por la auditoría, pero el prompt original no se guardó; las descripciones de §4 son las de uso y medición.
- El panel de depuración temporal del menú sigue siendo visible solo en debug y no tiene sonidos propios.

## 8. Cómo regenerar o añadir un sonido

1. Añadir el prompt a `GEN` y la receta a `FINAL`/`LAYERED` en `tools/asset_pipeline/audio_spec.py`.
2. Generar las tomas con ElevenLabs (nodo `sfx`, `eleven_text_to_sound_v3`, duración ≥ 0,5 s) y guardarlas como `<clave>_<n>.mp3` en una carpeta.
3. `python3 tools/asset_pipeline/process_audio.py <carpeta> assets/audio` (selección de toma, paso bajo, nivel, limitador).
4. Registrar el evento en `src/audio/audio_catalog.gd` y comprobar con `tests/integration/test_audio_system.gd`.
5. Medir la mezcla con `record_audio_session.gd` + `analyze_audio_session.py` y ajustar el dB del catálogo.
6. Regenerar este informe con `build_audio_report.py`.
