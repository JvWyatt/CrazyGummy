# Básico y Premium — decisiones de producto

Diseño acordado con el usuario el 13 de diciembre de 2026. Este registro define
el objetivo; no afirma que todo esté implementado. Sustituye las políticas
provisionales de publicidad automática y recarga de 20 minutos.

| Decisión | Elección | Motivo | Revisar cuando |
|---|---|---|---|
| Alcance | Experiencia completa de producto con compras y anuncios simulados | Diseñar y probar antes de integrar proveedores reales | Preparación de publicación |
| Básico | Todo el contenido jugable | No bloquear contenido por pago | Cambie el producto |
| Premium | Pago único; sin anuncios y tickets ilimitados | Sin suscripción ni buffs de potencia | Integración comercial |
| Tickets | Capacidad 5; uno cada 30 minutos, de uno en uno, también offline | Recargar de cero a cinco en dos horas y media | Playtests de acceso |
| Consumo | Uno por derrota; guardar, salir voluntariamente y continuar no cobran | Conservar el contrato actual de acceso | Se revise el ciclo de negocio |
| Publicidad automática | Ninguna | El usuario eligió C: solo anuncios voluntarios | Solo por decisión explícita del usuario |
| Anuncio por ticket | Voluntario, +1 ticket hasta capacidad | Permitir seguir sin pagar ni esperar | Pruebas de acceso |
| Prestigio ×2 | Reclamación opcional una vez por negocio desde Resultados | Recompensa voluntaria, sin revivir el negocio | Playtests de progresión |
| Base del ×2 | Solo prestigio ganado por días jugados en ese negocio; excluye saldo previo, logros y días saltados | Evitar duplicar ganancias ajenas al negocio | Validación de liquidación |
| ×2 en Básico | Completar anuncio voluntario | Incentivo publicitario elegido | Playtests de progresión |
| ×2 en Premium | Reclamar gratis, sin anuncio | Misma recompensa máxima para ambos modos | Cambie el producto |
| Ubicación | Tickets en menú y Resultados; Premium discreto en menú; sin promociones ni tickets en HUD de golpes | Mantener el gameplay despejado | Revisión visual móvil |
| Cero tickets | +1 mediante anuncio, espera con cuenta atrás o consultar Premium | Elección explícita, nunca publicidad automática | Pruebas de acceso |
| Simulación | Identificación explícita; cerrar inmediatamente cancela sin premio | Sin engaños ni SDK o pagos reales | Integración de proveedores |
| Desarrollo | Tickets infinitos por defecto y controles de prueba reversibles | Probar Básico/Premium sin bloquear el desarrollo | Preparar build comercial |

## Flujos acordados

- Menú → Jugar: con acceso comienza un negocio; sin tickets abre las tres opciones.
- Continuar un negocio guardado no pasa por un nuevo cobro de acceso.
- Derrota → Resultados sin anuncio automático; actualizar tickets y ofrecer ×2.
- Básico: cerrar/cancelar anuncio no recompensa; completar concede la recompensa
  elegida una sola vez. El ×2 y el ticket son incentivos separados.
- Premium: no solicita anuncios; reclamar ×2 concede el mismo extra sin publicidad.

## Pendiente de diseño técnico / diferido

- Precio y moneda de Premium: diferidos hasta preparar la oferta comercial; no
  inventar un precio real ni presentar una compra simulada como cobro auténtico.
- Proveedor de anuncios, tienda y verificación de titularidad: fuera de este bloque.
- Definir persistencia e idempotencia de reclamaciones, activación/restauración
  simuladas y separación entre titularidad de prueba, overrides Debug y progreso.
- Concretar layouts responsive, textos breves y estados de error/cancelación con
  el Theme e iconos gomosos existentes antes de cerrar la implementación.
- El incentivo ×2 cambia la progresión: requiere recalibración; el balance anterior
  no valida esta política.

## Implementación del producto simulado

- `SessionAccess` conserva la política única; no se introduce otro autoload.
- Premium local persistente y confirmación sin cobro, separado del override de
  versión del sandbox. Restauración solo de una activación local existente.
- Resultados permiten reclamar y reabrirse tras reinicio desde «Último negocio».
- `SaveManager` liquida el extra y marca la reclamación en una escritura atómica.
- Debug usa selector de versión permanente en su cabecera, navegación por
  categorías y filtro; el contenido es desplazable y Restaurar todo revierte.
- Se conserva el Theme gomoso y los iconos compartidos; no se generan assets.
- Evidencia y contrato actual: `docs/audits/session_access.md`.
