# Economía B1 — propuesta integral (aplicada, pendiente de validar)

**Estado: aplicada en datos y fórmulas el 13 de diciembre de 2026** (sin mecánicas
nuevas; solo números, fórmulas y topes existentes). Verificada únicamente con las
pruebas automáticas y una simulación de humo; **el equilibrio y el reto del día 100
siguen sin validarse** con simulador ampliado ni partidas humanas.
Los números de B1 son un punto de partida falsable, no un balance validado. Las
partes de la propuesta que añadían mecánicas nuevas (moldes, calidad posterior al
día 100, templado, presupuestos conjuntos) NO se implementaron.

## 1. Qué queremos conseguir

Crazy Gummy es un incremental de habilidad **infinito**, organizado en negocios.
El día 100 es un reto y una celebración, no el final del progreso.

- Una primera partida enseña y da decisiones; no completa todo el catálogo.
- El prestigio permite llegar más lejos y reconstruir el negocio de otra manera.
- No hace falta publicidad para progresar. Básico y Premium mantienen las reglas
  acordadas: mismo juego y mismo ×2 reclamable, con anuncio opcional solo en Básico.
- No confundir números grandes con dificultad: medimos ingresos/meta, golpes por
  cubo, rentabilidad de compras y tiempo hasta una decisión nueva.
- No subir metas según las estadísticas del jugador: las curvas son públicas,
  deterministas e independientes de la build. Mejorar debe servir realmente.

### Objetivos de experiencia [HIPÓTESIS, no resultados]

| Perfil nuevo, sin prestigio | Primera frontera deseada |
|---|---|
| Principiante que entiende el gesto | Días 8–15 |
| Competente | Días 20–35 |
| Experto | Días 35–55; llegar al 100 no debe ser lo normal |

Perfil competente: primer día 100 en **6–10 negocios / unas 8–12 horas activas**
sin ×2; **4–7 negocios / unas 5–8 horas** reclamándolo habitualmente. Son objetivos
de calibración, no una promesa; dependen de habilidad y decisiones.
Se puede guardar/continuar: estas horas NO deben jugarse de una sentada.
Completar 100 jornadas de 60 s ya supone unos 100 minutos, sin contar mercados.

En la frontera del récord, producción típica de **1,35–1,65 veces la meta**:
el impuesto consume aproximadamente 61–74% de lo generado y el resto permite
invertir. No exigir ese margen en los primeros días que un veterano ya domina.

## 2. Diagnóstico del proyecto actual

Fuentes: `data/config/game_balance.tres`, `data/{recipes,tools,run_upgrades,prestige}`,
`src/services/{stats_manager,game_manager,achievement_manager}.gd`, catálogos de
cartas, especializaciones, recetas, ofertas y pedidos. El informe global contiene
snapshots históricos; para esta auditoría prevalece el código actual.

| Hallazgo comprobado | Consecuencia |
|---|---|
| Meta ×1,24/día hasta 100; después potencia 2 y escala 50 | La subida pasa de 24% a 4,04% de golpe al abrir 101. |
| Meta 100 ≈14.299.641.378; límite fijo 10¹² | La meta base queda plana aproximadamente desde el día 469. No es infinito real. |
| Osito: dureza 15, recompensa media 0,55; Corona: 1.876 y 6.139,08 | La última receta da ≈89 veces más dinero por punto de dureza, antes de rasgos. Favorece correr hacia la última. |
| Recetas/herramientas tienen precios de catálogo; mejoras usan la meta modificada del siguiente día | En tramos avanzados el catálogo se abarata relativamente mientras las mejoras se encarecen por calendario. Reducir meta también abarata mejoras y ofertas. |
| Potencia +10% al principio, luego +1% desde nivel 10; otras mejoras también cambian de pendiente | El nivel 10 corta bruscamente la sensación de crecimiento aunque las elecciones continúan cada cinco niveles. |
| Prestigio con topes: Ritmo ×1,8, Resistencia ×2,5, Ganancias ×3, Potencia ×4 | Se agota el efecto alrededor de niveles 7, 10, 14 y 25 respectivamente. No hay recorrido permanente indefinido en esas ramas. |
| Coste inicial de las cinco mejoras de prestigio: 1 ⭐ | La primera bolsa grande de logros compra demasiados niveles baratos. |
| 54 logros actuales, suma nominal de premios 400 ⭐ | Es un ingreso inicial importante, pero finito. El segundo negocio no recibe otra vez esos mismos premios. |
| 108 cartas con selección uniforme por carta; dos míticas | Con tres opciones y la mejora de rareza del día 5, hay aproximadamente 31% de ver una mítica en las primeras cinco elecciones, sin rerolls y suponiendo pool sin exclusiones. Mítica no significa excepcional al inicio. |
| Regeneración de corazón + herramienta + especializaciones; daño indirecto sin coste propio | Es posible recuperar más resistencia por cubo que el coste de un golpe directo. Falta presupuesto conjunto. |
| Salpicadura de herramienta y receta puede alcanzar ocho vecinos por fuente; se acumulan fuentes | El rendimiento crece mucho con densidad y no queda descrito por «daño por golpe». |
| Tiempo de ofertas + especializaciones sin techo total de jornada; recuperación de gusanos limitada aparte | Aumentar tiempo también multiplica ingresos, racha y oportunidades de Jackpot. Puede hacer largas las jornadas ganadoras. |
| Probabilidades limitadas antes de añadir algunos rasgos de receta | El valor mostrado como tope no siempre es el tope final aplicado al cubo. |
| 64 ofertas ordinarias + 3 de calendario, 25 pedidos especiales, 30 especializaciones | Ya hay variedad suficiente para ajustar funciones y precios; no hace falta añadir clones para empezar. |

### Muestra ejecutada sobre la versión actual

Comando, con datos aislados y sin tocar guardados personales:

```bash
XDG_DATA_HOME=/tmp/opencode/economy-baseline-20261213 timeout 120 \
  /home/jvwyatt/snap/godot/Godot_v4.7.2-stable_linux.x86_64 \
  --headless --path . --audio-driver Dummy \
  --script tools/simulation/run_progression.gd -- \
  --profile=competente --seeds=2 --runs=1 --days=40 \
  --output=/tmp/opencode/economy-baseline-20261213.json
```

| Estrategia / semilla | Días completados | Ingreso total del negocio | Recetas / herramienta final | Reputación antes de compras permanentes |
|---|---:|---:|---|---:|
| Inversión / 12012026 | 40* | 1.612.987.760 | 20 / Crazy Hammer | 210 |
| Inversión / 12019945 | 4 | 99 | 1 / Puños | 6 |
| Potencia / 12012026 | 40* | 502.144.376 | 20 / Crazy Hammer | 202 |
| Potencia / 12019945 | 40* | 514.334.923 | 20 / Crazy Hammer | 185 |

\* **Censura administrativa:** el ensayo se detuvo en 40; no es su derrota ni
su máximo. Cuatro negocios no dan una distribución fiable de dificultad.

Limitaciones importantes del laboratorio actual: no compra ofertas ni vacaciones,
no reclama ×2, mantiene una sola receta activa, elige especializaciones con una
heurística simple, usa 16 cubos reciclados y no reproduce trazos multiblanco.
La vecindad de salpicadura es probabilística, no la geometría real. Sirve para
detectar extremos, **no para afirmar que B1 es divertido o está equilibrado**.
Los resultados anteriores a las especializaciones y a los cambios de Suerte/Ritmo
no validan la economía vigente.

## 3. Núcleo de B1: tres crecimientos coordinados

1. **Demanda:** una curva de metas sin salto al 101 ni techo económico plano.
2. **Producción:** potencia, aguante, recetas y habilidad; no solo subir Ganancias.
3. **Reinversión:** costes por nivel con rendimientos decrecientes de la inversión,
   sin inflación de precio por esperar un día ni saltos en el nivel 10.

La capacidad estimada del día se compara así:

```text
golpes_por_cubo ≈ ceil(dureza / daño_efectivo)
producciones ≈ min(cubos_disponibles,
                   contactos_útiles / golpes_por_cubo,
                   presupuesto_resistencia / coste_por_producción)
ingreso ≈ producciones × premio_medio_efectivo × ganancias × racha
beneficio_reinvertible = ingreso − impuesto − compras
```

Los críticos, trayectorias y daño indirecto exigen después simulación discreta:
el daño medio no sustituye a los umbrales de 1/2/3 golpes.

## 4. Metas e impuesto propuestos

Sea **G(d)** la meta base, sin comodines, seguros ni reglas especiales:

- Día 1: 0; día 2: 12.
- Días 3–10: multiplicar por 1,14 cada día.
- Días 11–30: ×1,16.
- Días 31–60: ×1,15.
- Días 61–100: ×1,16.
- Después de 100, con `k = d − 100`:
  `G(d) = G(100) × (1 + k/40)^(40 × ln(1,16))`.

La derivada logarítmica enlaza con la del tramo anterior; el paso 100→101 es
aproximadamente +15,79%, no una caída inmediata a +4%. Después se suaviza
gradualmente, mientras el valor sigue creciendo sin límite. La calidad y los
costes de producción también continúan: no es «modo fácil después del 100».

| Día | G(d), aproximadamente |
|---:|---:|
| 2 | 12 |
| 5 | 17,78 |
| 10 | 34,23 |
| 20 | 151,01 |
| 30 | 666,16 |
| 40 | 2.695 |
| 50 | 10.902,76 |
| 60 | 44.107,76 |
| 75 | 408.681,42 |
| 100 | 16.704.543,85 |
| 101 | 19.341.941,58 |
| 150 | 2.059.073.581,85 |
| 200 | 28.369.906.080,30 |
| 500 | 25.431.672.802.284 |

**No aplicar esta bajada de metas aisladamente:** recetas, precios, probabilidades
y acumulaciones cambian en el mismo preset. La unidad nominal menor no demuestra
que el juego sea más fácil.

El impuesto sigue siendo la meta efectiva del día y se cobra una vez. El ancla
de ofertas **A = G(siguiente día realmente jugable)** no incluye descuentos de
meta ni seguros. Combinando todos los alivios, incluido seguro, la exigencia no
baja de **70% de G(d)**. Las reglas que aumentan demanda siguen pudiendo subirla.

## 5. Mejoras del mercado: sin escalón en nivel 10

`n` es el nivel antes de comprar. Precio: `ceil(B × 1,20^n)`, antes de descuentos.
No depende del día; se conserva el nivel y se recalcula el precio, no se vende
una compra distinta por haber esperado. Una compra individual no puede costar 0.

| Mejora | B ($) | Efecto propuesto por nivel / fórmula |
|---|---:|---|
| Potencia | 4 | ×1,06; mínimo +1 solo mientras daño final sea menor que 10. Después no hay cambio de pendiente. |
| Resistencia | 4 | ×1,04 al máximo. |
| Negociación | 5 | ×1,04 a ganancias. |
| Ritmo | 5 | ×1,04 a cubos/s y ×1,01 a ganancias; este último evita que sea inútil al estar limitado por aguante. |
| Golpe de Suerte | 6 | Jackpot añadido `0,15 × (1−exp(−n/30))`; doradas añadidas `0,03 × (1−exp(−n/40))`. No suma p.p. lineales para siempre. |

La Suerte necesita además un pequeño premio monetario no probabilístico para
seguir teniendo utilidad muy tarde: `×(1 + 0,01 × sqrt(n))` sobre el valor de
Jackpots, aplicado fuera del multiplicador probabilístico limitado. Es una
decisión mecánica nueva del preset, no un efecto actualmente implementado.

Ejemplo, Potencia, **solo precios**: siguiente compra en niveles 0/10/20/30/40
cuesta 4/25/154/950/5.880. No son los niveles que asumimos que tendrá el jugador.

Se conservan especializaciones cada cinco niveles, dos opciones, rango máximo 5.
Después de agotar sus opciones la mejora sigue creciendo, sin elecciones vacías.
Comparar beneficio conjunto por coste: cuando el jugador está limitado por
resistencia, los exponentes locales de Potencia, Resistencia, Ganancias y el
extra monetario de Ritmo suman aproximadamente **0,81** frente al coste. Es una
comprobación de realimentación sublineal en ese régimen, no una prueba global:
recetas, umbrales de golpe, cartas y otros regímenes todavía deben ensayarse.

## 6. Las veinte recetas

Índice de catálogo `i = 0..19`, mismo orden e IDs actuales:
`H = round(15 × 1,40^i)`, `R = 0,75 × 1,50^i` como premio normal medio.
Rango normal **0,8R–1,2R**, sin rasgo, Jackpot, ganancias ni racha.
Precio 0 para Osito; para las demás `round(45 × 1,90^(i−1))` antes de descuentos.

| Receta | Dureza H | Premio medio R ($) | Precio ($) |
|---|---:|---:|---:|
| Osito | 15 | 0,75 | 0 |
| Aro | 21 | 1,13 | 45 |
| Aro + | 29 | 1,69 | 86 |
| Gusano | 41 | 2,53 | 162 |
| Gusano + | 58 | 3,80 | 309 |
| Botella | 81 | 5,70 | 586 |
| Botella + | 113 | 8,54 | 1.114 |
| Corazón | 158 | 12,81 | 2.117 |
| Corazón + | 221 | 19,22 | 4.022 |
| Pez | 310 | 28,83 | 7.643 |
| Pez + | 434 | 43,25 | 14.521 |
| Cocodrilo | 607 | 64,87 | 27.590 |
| Cocodrilo + | 850 | 97,31 | 52.421 |
| Tiburón | 1.191 | 145,96 | 99.599 |
| Tiburón + | 1.667 | 218,95 | 189.238 |
| Dragón | 2.334 | 328,42 | 359.553 |
| Dragón + | 3.267 | 492,63 | 683.151 |
| Unicornio | 4.574 | 738,95 | 1.297.986 |
| Unicornio + | 6.403 | 1.108,42 | 2.466.174 |
| Osito Corona | 8.964 | 1.662,63 | 4.685.731 |

El dinero por dureza aumenta unas **3,7 veces** entre extremos, no 89. Hay mejora,
pero no un salto tan grande como para invalidar automáticamente otras decisiones.
El objetivo de compra es recuperar la inversión en **3–5 jornadas útiles**, con
la build apropiada; si la tabla no lo cumple en simulación, se ajusta antes de
aplicar B1. No equiparar mayor recompensa con compra siempre rentable.

### Rasgos normal / variante +

| Familia | B1 |
|---|---|
| Aro | +1 / +2 de racha extra por producción; se conserva. |
| Gusano | +0,20 / +0,30 s por rotura; recuperación total de tiempo limitada. |
| Botella | Salpicadura 15% / 25%; presupuesto conjunto de daño indirecto. |
| Corazón | Recupera 0,20 / 0,35 de resistencia; sujeto al presupuesto conjunto. |
| Pez | Jackpot +2 / +3 p.p., con tope final después del rasgo. |
| Cocodrilo | Recompensa +10% / +15%. |
| Tiburón | Dureza −8% / −12%. |
| Dragón | Salpicadura 25% / 35%; presupuesto conjunto. |
| Unicornio | Doradas +0,5 / +1 p.p., con tope final. |
| Corona | Recompensa +15%, Jackpot +2 p.p. |

**Para que mezclar recetas sea una elección real:** desde el día 20, proponer
«Actualizar molde». Una receta ya conocida puede comprarse al grado económico
de la receta más avanzada desbloqueada, manteniendo su identidad y rasgo; coste
35% del precio base de esa receta avanzada. No permite adelantarse al catálogo.
No se vuelve a cobrar si el molde ya tiene ese grado.
Así Corazón/Gusano no necesitan quedarse para siempre con recompensa inicial.
Los huecos de producción continúan siendo opcionales: no se exige llenarlos.
Esta actualización es una mecánica nueva que requiere aprobación, no solo precios.

## 7. Las diez herramientas

Mismos IDs, desbloqueo en cadena, sin requisitos de día nuevos. Objetivo de
recuperación de inversión: **2–4 días útiles**, incluyendo coste de comprar las
anteriores. No sumar el valor máximo de crítico y área como si ocurrieran siempre.

| Herramienta | Potencia | Precio ($) | Rasgo B1 |
|---|---:|---:|---|
| Puños | 5 | 0 | Sin rasgo |
| Cuchillo | 8 | 60 | Alcance ×1,25 |
| Hachuela | 13 | 240 | Crítico +8 p.p. |
| Martillo | 21 | 950 | Salpicadura 20% |
| Mazo | 34 | 3.600 | Coste de golpe ×0,85 |
| Hacha Trituradora | 55 | 14.000 | Romper terrón +25 p.p. |
| Triturador | 89 | 52.000 | Recupera 0,25 por rotura, con presupuesto |
| Martillo Hidráulico | 144 | 180.000 | Primer golpe ×1,5 |
| Gummy Crusher | 233 | 650.000 | Cadena 35% a un vecino |
| Crazy Hammer | 377 | 2.200.000 | Alcance ×1,15 y salpicadura 30% |

## 8. Límites de seguridad mecánica, no techos del incremental

| Sistema | Regla B1, siempre después de combinar todas las fuentes |
|---|---|
| Tiempo | 60 s base; duración inicial entre 40 y 80 s; recuperar como máximo 10 s adicionales. Jornada total ≤90 s. |
| Ritmo físico | Máximo 6 cubos/s inicialmente; no 12 como vía de multiplicar ingresos y saturar pantalla. Probar legibilidad en móvil antes de aumentarlo. |
| Daño indirecto | Como máximo cuatro vecinos y un presupuesto total del 80% del daño directo del contacto, compartido entre herramienta, receta y especialización; no disparar cadenas recursivas. |
| Regeneración por roturas | ≤20% de resistencia máxima al día y ≤60% de resistencia directa gastada acumulada; las roturas indirectas no crean un presupuesto nuevo. Liquidar gasto/recuperación sin depender del orden de callbacks. |
| Segundo aire | Una activación por día; el rango mejora de 15% a 25% recuperado, no hasta cinco activaciones. |
| Golpes gratis | Hasta diez por día; no financian recuperación. |
| Crítico | Probabilidad final ≤60%; multiplicador crítico ≤2,5 antes de otros rasgos explícitos de golpe. |
| Jackpot | Probabilidad final ≤35%; multiplicador probabilístico ≤4. El extra de Suerte de mercado descrito en §5 es una progresión de valor separada, no más probabilidad. |
| Doradas | Probabilidad final ≤10%; conserva Jackpot garantizado y ×2 dorado. |
| Repetir Jackpot | ≤25%, una sola repetición; jamás vuelve a sortearse recursivamente. |
| Coste de golpe | Reducción combinada hasta 40%: suelo ×0,60. |
| Precios | Descuento combinado máximo 30%: suelo ×0,70. Ofertas usan su propio precio por A y no reciben un descuento indirecto por reducir meta. |
| Dureza | Reducción combinada máxima 45% sobre el H de catálogo/calidad; nunca dureza 0. |
| Meta + seguro | Exigencia mínima conjunta 70% de G(d); no aplicar cada suelo aisladamente. |
| Racha | Conservar contador y logros; convertir el multiplicador bruto con `1 + 2,5 × (1−exp(−(bruto−1)/2,5))`, incluyendo bonus. Se aproxima a ×3,5 sin crecimiento económico lineal infinito por Racha Eterna. |

La potencia, calidad, dinero y el prestigio económico pueden crecer sin límite;
lo acotado es la densidad visual y las probabilidades. Energía enorme tampoco
debe significar pulsar más rápido: la habilidad y los segundos siguen importando.

## 9. Comodines y las treinta especializaciones

### Rarezas por etapa, pesos por rareza y después elección de carta

| Días | Común | Rara | Épica | Legendaria | Mítica |
|---|---:|---:|---:|---:|---:|
| 1–10 | 82% | 16% | 2% | 0% | 0% |
| 11–30 | 74% | 20% | 5% | 0,9% | 0,1% |
| 31–60 | 68% | 23% | 7% | 1,8% | 0,2% |
| 61+ | 60% | 27% | 10% | 2,5% | 0,5% |

En pedido especial se elimina Común y se renormalizan los mismos pesos restantes,
**no** se igualan las probabilidades de todas las cartas raras/míticas.
No ofrecer efectos agotados ni repetir opciones dentro de la misma mano.
Primeras tres manos: al menos una opción de producción y una de supervivencia;
no garantizar una build ganadora ni ocultar el azar posterior.

- Bonos escalares por carta: Común 2–4%, Rara 4–7%, Épica 8–12%, Legendaria
  13–18%; las utilidades míticas no son multiplicadores económicos sin límite.
- Efectos probabilísticos: usar aproximadamente la mitad de los p.p. actuales y
  el presupuesto global de §8; no aplicar el mismo porcentaje que a Potencia.
- Familias: cada tres cartas concede +5% en lugar de +10% para Fuerza/Aguante/
  Negocio; Suerte +0,5 p.p. Jackpot; Ritmo +0,05 de racha bruta.
- Máximo bonus de familia por negocio: +20% escalar, +2 p.p. Jackpot o +0,20 de
  racha respectivamente. Las cartas individuales siguen contando y teniendo efecto.
- Especializaciones escalares de daño, aguante, ganancias, ritmo y premio: +3%
  por rango. Descuentos/ablandamiento/ahorro: −2% por rango.
- Probabilidades por rango: crítico +1 p.p., Jackpot +0,3 p.p., doradas +0,3 p.p.,
  romper terrón +1 p.p. Potencia crítica +0,10; premio Jackpot +0,10.
- Salpicadura crítica +5% y daño de impulso +5% por rango, con presupuesto §8.
- Recarga +0,10 de resistencia por rango, dos golpes gratis por rango;
  Segundo aire aplica la regla de §8, sin cinco activaciones.
- Fiebre dorada: +0,2 p.p. por dorada y rango, acumulado máximo +1 p.p. por rango,
  además del tope global. Doble o nada +5 p.p. por rango.
- Ahorrador: 0,5% del saldo por rango, ingreso limitado al 2% de A por rango;
  ese interés no activa más interés ni el extra de Bonus.
- Monopolio: +5% sobre excedente por rango; no mejora la parte que cumple la meta.
- Tiempo extra: +1 s por rango. Doble turno: ritmo +5%, resistencia −2% por rango.
  Calma rica: ritmo −2%, ganancias +3% por rango.
- Racha feliz / Flujo constante: +0,03 de multiplicador bruto por rango.

Reroll de cartas: 20% de A y duplicar precio por repetición pagada; máximo dos
pagados por elección. Baraja conserva su primera repetición gratis.

## 10. Ofertas: precios y función

Dos ayudas diarias como máximo para el siguiente día. Tres especialidades activas
como máximo por negocio, distintas: para sustituir una se descarta su efecto sin
reembolsar el precio. No dejar los efectos descartados en acumuladores.
Conservar rareza, reserva de oferta y catálogo; no cobrar por cambiar recetas activas.
Son límites mecánicos; no requieren recuperar los contadores de categorías que
el usuario pidió retirar de la presentación.

### Ayudas diarias (todas las existentes)

Precio `ceil(f × A)`, mínimo $2. En la tabla, porcentajes de probabilidad son p.p.

| ID | f B1 | Efecto B1 |
|---|---:|---|
| cafe | 0,14 | Resistencia +25% |
| propinas | 0,20 | Ganancias +25% |
| azucar | 0,16 | Dureza −18% |
| reloj | 0,16 | +8 s |
| guante | 0,10 | Un terrón bloqueado |
| iman | 0,20 | Doradas +2 p.p. |
| seguro | 0,18 | Umbral 85%, sujeto al suelo conjunto |
| merienda | 0,16 | Resistencia +15%, +4 s |
| reposo | 0,15 | Dureza −10%, resistencia +8% |
| vitrina | 0,18 | Ganancias +15%, doradas +0,5 p.p. |
| reparto | 0,16 | Ritmo +15%, +4 s |
| pasillo | 0,12 | Intervalo de terrones +25%, +4 s |
| mostrador | 0,14 | Intervalo +20%, ganancias +10% |
| lote_tierno | 0,16 | Dureza −10%, ritmo +10% |
| degustacion | 0,18 | Ganancias +12%, ritmo +10% |
| faja | 0,12 | Resistencia +12%, un terrón bloqueado |
| reserva_dorada | 0,16 | Doradas +1 p.p., +4 s |
| cuota_ligera | 0,14 | Meta −6%, ganancias +8% |
| margen | 0,14 | Umbral 90%, +4 s |
| guante_suave | 0,14 | Dureza −8%, un terrón bloqueado |
| ruta_segura | 0,14 | Ritmo +10%, intervalo +20% |
| almibar_oro | 0,16 | Dureza −8%, doradas +1 p.p. |
| turno_calmado | 0,14 | +6 s, ritmo −8%, resistencia +12% |
| venta_relampago | 0,20 | Ganancias +20%, ritmo +18%, −5 s |
| lote_rustico | 0,16 | Dureza +12%, ganancias +20%, resistencia +8% |
| festival | 0,20 | Ritmo +15%, resistencia +10%, un terrón bloqueado |
| limpieza_oro | 0,16 | Doradas +1 p.p., intervalo +25% |
| descanso_pagado | 0,16 | Resistencia +15%, ganancias +10% |
| paciencia | 0,16 | +6 s, dureza −8% |
| pedido_cubierto | 0,14 | Umbral 90%, un terrón bloqueado |
| cuota_oro | 0,14 | Meta −5%, doradas +0,5 p.p. |
| bolsa_emergencia | 0,18 | Meta −5%, resistencia +8%, +4 s |

### Especialidades (todas las existentes)

Misma fórmula de precio y duración de negocio. Se mantienen IDs y personalidad;
no se reduce todo con un único factor: una mejora al mínimo y una penalización
al máximo no afectan por igual a la media ni al Jackpot.

| ID | f B1 | Efecto B1 |
|---|---:|---|
| receta_secreta | 0,85 | Ganancias +18%, dureza +8% |
| turno_doble | 0,75 | Ritmo +20%, coste por golpe +8% |
| guantes_pesados | 0,80 | Potencia +18%, resistencia −8% |
| cocina_lenta | 0,75 | Resistencia +20%, ritmo −8% |
| amuleto | 0,40 | Jackpot +3 p.p., premio Jackpot +0,25× |
| socio | 0,80 | Ganancias +20%, meta +10% |
| filo_fino | 0,70 | Potencia +12%, crítico +4 p.p., coste por golpe +5% |
| mesa_firme | 0,65 | Dureza −12%, ritmo −6% |
| horno_rapido | 0,60 | Ritmo +12%, dureza +6% |
| proveedor_local | 0,45 | Precio recetas −15%, ganancias −5% |
| taller_vecino | 0,45 | Precio herramientas −15%, ritmo −5% |
| curso_intensivo | 0,60 | Precio mejoras −12%, resistencia −8% |
| compras_conjuntas | 0,70 | Todos los precios de catálogo/mejoras −10%, meta +10% |
| receta_regular | 0,60 | Recompensa mínima +35%, máxima −5% |
| lote_sorpresa | 0,65 | Recompensa máxima +15%, mínima −5% |
| punteria_paciente | 0,45 | Crítico +8 p.p., resistencia −5% |
| suerte_sobria | 0,45 | Jackpot +5 p.p., premio Jackpot −0,10× |
| premio_selecto | 0,60 | Premio Jackpot +0,40×, ganancias −3% |
| cadena_lenta | 0,70 | Racha bruta +0,20×, ritmo −5% |
| rompedor_cauto | 0,45 | Romper terrones +15 p.p., potencia −4% |
| oro_pesado | 0,60 | Doradas +2 p.p., dureza +8% |
| guantes_ligeros | 0,70 | Coste por golpe −12%, potencia −5% |
| delantal_amplio | 0,75 | Resistencia +18%, coste por golpe +6% |
| ventas_premium | 0,80 | Ganancias +15%, ritmo −5%; no requiere Premium de pago |
| cuota_estable | 0,35 | Meta −8%, ganancias −3%; contrato de seguridad |
| molde_flexible | 0,65 | Dureza −10%, recompensa máxima −5% |
| maza_certera | 0,85 | Potencia +12%, crítico +3 p.p., ritmo −6% |
| escaparate_oro | 0,70 | Doradas +1 p.p., ganancias +10%, meta +8% |
| ritmo_economico | 0,55 | Ritmo +10%, coste por golpe −6%, recompensa máxima −5% |
| cadena_segura | 0,55 | Racha bruta +0,10×, romper terrones +8 p.p., meta +6% |
| contrato_taller | 0,70 | Precio herramientas −12%, potencia +8%, meta +8% |
| cocina_artesana | 0,70 | Recompensa mínima +25%, dureza −8%, ritmo −8% |

Objetivo de contratos productivos: amortización en 3–6 días **en una build adecuada**.
Los descuentos se evalúan por gasto futuro evitado, y los seguros por supervivencia,
no fingiendo que todo es ingreso extra. Por ejemplo, Receta regular lleva el premio
normal medio de R a 1,11R, pero perjudica Jackpots basados en el máximo: no debería
ser la compra óptima para una build de Suerte. No ofrecer un beneficio agotado.
Reroll de ofertas: 12% de A, duplicación por repetición pagada, máximo tres
pagados por visita. Regateo mantiene el primero gratis. No cambia la aparición
determinista de vacaciones y nunca se gasta dinero sin mostrar el precio.

### Calendario

- Día libre / Feriado / Vacaciones: **1,5 / 2,8 / 4,0 veces A**, saltan 1/2/3 días.
- Probabilidad 15% por mercado elegible desde día 8; enfriamiento de **ocho días
  jugados**, no ocho números de calendario. Máximo ocho días saltados por cada
  tramo de cien. No acumular saltos pendientes ni saltarse el reto del día 100.
- No conceder dinero, reputación diaria, cartas ni elecciones por días no jugados.
  Separar métricas de jornadas jugadas y posición del calendario; conservar récord
  del día alcanzado. No borrar logros anteriores al migrar.

## 11. Prestigio, logros, ×2 y tickets

### Ganancia de reputación

Por día **jugado y completado**:

```text
r(d) = 0,20 + 0,03 × (min(d,100)−1) + 0,004 × max(d−100,0)
pedido especial completado: +1 adicional
```

Sin bonus de cartas de prestigio en B1; el catálogo actual no lo necesita.
Liquidar con precisión interna de dos decimales, presentar con el formato compartido.

| Hasta el día | Reputación diaria + especiales, sin logros | Con ×2 reclamado |
|---:|---:|---:|
| 1 | 0,20 | 0,40 |
| 5 | 2,30 | 4,60 |
| 10 | 5,35 | 10,70 |
| 20 | 13,70 | 27,40 |
| 30 | 25,05 | 50,10 |
| 50 | 56,75 | 113,50 |
| 100 | 188,50 | 377,00 |

Repetir el día 1 deja de ser una buena granja de reputación. Salir sigue sin gastar
ticket; no corregir una economía explotable cobrando por guardar o forzando anuncios.

Logros: premios por tier **1 / 3 / 8 / 20 ⭐** en vez de 2/5/12/25. No se repiten
y NO se duplican. Mantener IDs, desbloqueos y cosméticos. Contar su primera bolsa
y la ausencia de esa bolsa al comparar negocios posteriores.

### Precios y efectos permanentes

Para nivel antes de comprar `n`:
`precio = redondear_a_0,01(B × (1+n/10)^2 × 1,12^min(n,20))`.

| Mejora | B (⭐) | Efecto B1 | Recorrido |
|---|---:|---|---|
| Maestría | 4 | Potencia ×`(1 + 0,08 × n^0,80)` | Sin máximo duro |
| Experiencia | 3 | Resistencia ×`(1 + 0,05 × n^0,75)` | Sin máximo duro |
| Buen Proveedor | 5 | Ganancias ×`(1 + 0,06 × n^0,75)` | Sin máximo duro |
| Ritmo Veloz | 4 | Ritmo ×`(1 + 0,03 × n)` | Máximo explícito 12 niveles |
| Buena Fortuna | 6 | Jackpot +0,25 p.p. por nivel | Máximo explícito 20 niveles |

No todas las ramas tienen que ser infinitas: las probabilidades y la densidad de
pantalla no lo son. Las tres ramas económicas sostienen la progresión permanente;
las otras dos se muestran como completables, sin cobrar niveles vacíos.

| Ventaja | Precio B1 ⭐ | Niveles requeridos en su rama |
|---|---:|---:|
| Maletín inicial | 18 | Fuerza 3 |
| Ojo experto | 45 | Fuerza 10 |
| Regateo | 18 | Negocio 4 |
| Ofertas ampliadas | 45 | Negocio 10 |
| Recetario amplio | 80 | Negocio 16 |
| Calendario de feriados | 120 | Negocio 20 |
| Baraja marcada | 25 | Suerte 4 |
| Mano extra | 70 | Suerte 10 |

Maletín mantiene el Cuchillo inicial; Ojo experto pasa a +3 p.p. de crítico.
Los demás mantienen su utilidad actual. El Calendario sube respecto a los 60 ⭐
acordados inicialmente: **es una modificación propuesta, no una decisión aplicada**.

Tickets quedan exactamente como están acordados: cinco, uno cada treinta minutos (cambio posterior al acuerdo original de doce),
uno por derrota, sin publicidad automática. En el laboratorio no se simula esperar
tickets para medir dificultad económica; en playtest se mide aparte la fricción.

## 12. Continuación infinita y utilidad de recetas antiguas

La campaña 100 no basta para un incremental infinito: hay que poder reinvertir
cuando se conocen las veinte recetas y las diez herramientas.

Propuesta nueva, usando el mismo catálogo y arte:

- **Calidad de molde después del 100:** cada receta puede seguir mejorándose.
  Desde el grado equivalente a Corona, un grado añade ×1,30 a recompensa **y a
  dureza**. No mejora gratis el dinero por HP; convierte reserva de potencia en
  una producción de más valor. El contador de calidad pertenece al negocio.
- Precio del primer grado post-Corona: 35% del precio base de Corona; siguientes
  ×1,45 por grado. No usar la meta modificada por seguros/descuentos como base.
- **Templado de Crazy Hammer:** disponible después de completar 100 y comprarla;
  primer nivel cuesta G(100), siguientes ×1,45; potencia ×1,12 por nivel. No añade
  vecinos, críticos ni velocidad visual. Se combina con mejoras de mercado.
- Los rasgos, las cartas y los pedidos siguen dando decisiones; no se crean cien
  copias de una receta para fingir variedad.
- Los números económicos no se cortan a 10¹². Usar mantisa/exponente o logaritmos
  para dinero, metas, costes, dureza y potencia; resolver daño por cocientes
  acotados y mostrar notación científica después de los sufijos existentes.
  El guardado debe representar esos valores de forma compatible y verificable.

Infinito significa que más juego y prestigio permiten récords superiores sin una
pared artificial; **no** que un negocio concreto sobreviva eternamente sin decisiones.
Los límites de seguridad no pueden transformar metas/precios en constantes ni
convertir un overflow en recompensa cero. No basta con elevar un único `numeric_limit`.

## 13. Qué se aprueba y cómo se comprueba

### Paquete de implementación, solo después de aprobación

1. Preset B1 completo: curvas, recetas, herramientas, mejoras, probabilidades,
   ofertas, pedidos, logros y prestigio coordinados; no mezclar media economía vieja.
2. Para los **25 pedidos especiales**, conservar identidad y penalizaciones salvo
   los límites de §8. Bonos de ganancias positivos actuales ×0,60; bonos de doradas
   ×0,50; diferencias de tiempo se limitan a ±10 s. Compensación de meta inicial:
   `multiplicador_meta = multiplicador_ingreso_estimado / 1,10`, acotado entre
   0,85 y 1,15, calculado con tres builds de referencia y fijado en catálogo, no
   adaptado a la build real del jugador. Ensayar cada pedido: no aceptarlo solo
   porque compense en daño medio ignorando umbrales y aguante.
3. Presupuestos conjuntos de recuperación y salpicadura; precios desacoplados
   de seguros y descuentos de demanda; topes finales después de todos los rasgos.
4. Actualizar moldes y progresión posterior al 100; números grandes y migración.
5. Instrumentar el laboratorio y Debug para comparar **Actual / B1** sin mezclar
   guardados ni alterar el perfil personal. Incluir una opción sin prestigio.

### Pruebas necesarias, todavía pendientes

- Primero 20–30 semillas por caso, luego 200: principiante/competente/experto,
  seis estrategias (Potencia, Negocio, Suerte, Ritmo, mezcla de apoyo y gasto miope),
  con/sin ×2, con/sin bolsa inicial de logros. Separar ×2 de compra Premium.
- No reciclar resultados del proxy sin corregir sus diferencias: geometría y
  contactos, tamaño del pool, rerolls, ofertas, seguros, huecos, especializaciones,
  cartas agotadas, vacaciones y liquidación de premios.
- Medir p10/p50/p90 de días y minutos por negocio; compras por día, margen neto,
  golpes por cubo, uso efectivo de resistencia y tiempo, porcentaje de ingresos
  por suerte/área, avance tras gastar prestigio, grado de molde y habilidad.
- Sin prestigio: competente no debe ganar habitualmente el día 100; objetivo cero
  victorias en las primeras 200 semillas de referencia, sin imponer un bloqueo
  de código. Un resultado se compara también con la política de compras usada.
- En los primeros diez días, diferencia entre semillas contenida: meta p90/p10
  de avance ≤1,5 con la misma política competente. Investigar la causa de cualquier
  muro del día 5 antes de endurecer toda la curva.
- En la frontera de récord, no aceptar cinco días consecutivos con ingresos >3G
  sin inversión o cambio de build. Excluir los días iniciales ya dominados por meta.
- Ninguna estrategia domina las demás en >70% de semillas comparables. No contar
  estrategias que el proxy ejecuta incorrectamente como evidencia de diversidad.
- No debería completarse todo el catálogo hacia el día 40 de una cuenta nueva:
  objetivo inicial, completar las veinte recetas entre días 75–110 con inversión.
  No imponer ese día por código; ajustar coste, capacidad y retorno.
- Ninguna combinación permite resistencia neta infinita por roturas o una jornada
  >90 s. Comprobar interacción con segundo aire, golpes gratis y daño indirecto.
- Ensayar todos los pedidos y ofertas a ambos lados de umbrales de golpe; ningún
  seguro abarata las otras compras ni ningún salto paga jornadas no jugadas.
- En 100/101 no hay caída brusca de presión; 150/200/500/1.000 conservan compras
  útiles. Prueba numérica adicional a 10.000/1.000.000 sin costes/metas planos,
  NaN ni pérdidas al guardar/cargar; esto no demuestra diversión a esos días.
- Playtests reales: al menos cinco personas nuevas y cinco conocedoras del juego,
  registrando fatiga de gesto y compras. El principiante del proxy no sustituye
  a una persona y no se descarta por «ser más torpe que un humano».

### Migración y límites de esta propuesta

Conservar IDs, niveles, logros, titularidad simulada y referencias. Cambiar el
balance implica recalcular efectos: diseñar una reasignación gratuita de prestigio
o compensación por diferencias de precio, sin cobrar compras antiguas otra vez.
Versionar el preset en negocios guardados: una jornada abierta no debe cambiar
de meta a mitad de sesión. Nunca borrar progreso como solución de balance.

Los parámetros exactos de compensación de los 25 pedidos se derivarán en el
laboratorio después de aprobar el paquete; no se afirma que estén ya medidos.
La aprobación de B1 autoriza un experimento integral, no una publicación comercial.
Si no se aprueban las nuevas mecánicas (moldes, templado, presupuestos y números
grandes), se debe reducir el alcance explícitamente: ajustar solo precios no
resuelve el requisito de progresión infinita con el catálogo actual.
