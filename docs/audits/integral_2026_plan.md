# Actualización integral — plan y evidencia (diciembre de 2026)

## Línea base y alcance

Solicitud: prototipo avanzado cozy; objetivo día 100 y continuación, estrategia,
contenido, progreso permanente, premios periódicos, acceso y monetización simulados.
Estado local inicial conservado: `/tmp/opencode/integral-initial-status.txt`.
Línea base ejecutada: 25/25 pruebas; estructura 2471/0; `git diff --check` limpio.
No commits, SDK publicitario, cobros ni manipulación del guardado real del usuario.

## Diagnóstico previo a implementación

Fuentes: código actual de `src/`, Resources de `data/`, informe global completo,
catálogo sonoro y herramientas. Los anexos históricos NO describen el balance vigente.

- `game_manager.gd::get_order_target_for`: aceleración cuadrática; desbordamiento
  aproximado hacia día 496 y meta día 100 cercana a 1e20. No hay simulador reproducible.
- Dureza Corona 3956839 frente a herramienta final 130: progresión desacoplada.
- `swipe_controller.gd`: salpicadura crítica consulta `damage_a6`, pero el catálogo
  tiene `damage_6a`; opción comprada sin efecto.
- Ganancia de tiempo por recetas sin presupuesto acumulado: jornadas autosostenidas.
- `pending_boosts` pierde duplicados al restaurar; seguro sumado puede inutilizarse.
- Reputación de fin de día persistida antes de actualizar checkpoint: riesgo de
  repetir pagos tras restaurar una instantánea antigua.
- Compra permanente con dos escrituras: riesgo de cobrar sin conceder nivel.
- Audio: volumen inicial no aplicado por early-return, RNG compartido con gameplay,
  ambientes persistentes que pueden explicar ruido, sin prioridad semántica de voces.
- Fortalezas: guardado JSON con rename, IDs/migración aislados, UI temática compartida,
  arte gomoso coherente, selección por semilla, día 100/créditos ya diferenciados.

## Decisiones y alternativas

1. Extender catálogos y servicios existentes, no sustituir la arquitectura ni añadir
   un framework general de efectos. Pools con efectos consumidos, no cien clones.
2. Mantener JSON versionado y extensiones opcionales compatibles; no Resources en
   archivos escribibles. Transacciones por identidad de run/día evitan doble pago.
3. Mejoras continúan tras Maestría; hitos 3/6/10 preservados. Nada de nuevas ventanas
   de elección infinitas. Parámetros y curvas verificadas en simulación proxy.
4. Tickets (acceso) separados de Resistencia (golpes). Cinco tickets, recarga offline,
   solo derrota consume; no guardar/salir ni abandonar. Modo desarrollo infinito.
5. Premium ofrece comodidad, no buffs: sin anuncios ni límite de tickets.
   Anuncios simulados marcados; cierre inmediato cancela; recompensa explícita una
   sola vez. Proveedor desacoplado, sin SDK ni compra real.
6. Premio cada cinco días: ayuda de mañana del pool, idempotente; no reputación
   publicitaria, multiplicador de ingresos por anuncios ni resurrección de run cerrada.
7. Limpiar reproducción y mezcla antes de regenerar audio a ciegas. Sin afirmar
   escucha subjetiva no realizada. Silencio ambiental por defecto es válido.

## Orden de ejecución (actualizable)

- [x] Auditoría y línea base automatizada.
- [ ] Integridad, checkpoints y regresiones de efectos/apilado/duración.
- [ ] Pools de ofertas y días especiales con reglas reales y diversidad.
- [ ] Curvas, prestigio, Maestría continua y simulador reproducible.
- [ ] Tickets, Premium, anuncios simulados, integración y Debug.
- [ ] Premio periódico y presentación visual con recursos compartidos.
- [ ] Limpieza audio, prioridades y documentación de dirección sonora.
- [ ] Suite completa, simulaciones, capturas, informe y límites comerciales.

## Criterios de salida

No doble recompensa por recarga ni callback; ayuda apilada conserva compras; datos
finitos en escenarios extremos; run diaria no infinita; día 100 conserva victoria;
Premium no altera economía. Capturas no equivalen a playtest móvil; simulación proxy
no demuestra diversión ni balance comercial. Android físico, escucha móvil, compra
restaurable verificada, consentimiento/privacidad, SDK y certificación quedan aparte.

Referencia de monetización: política oficial AdMob de recompensas
<https://support.google.com/admob/answer/7313578?hl=en> (consulta en esta auditoría):
opt-in explícito, premio claro, cierre sin interferencia, entrega al completar.
El mock no representa aprobación de una integración comercial futura.
