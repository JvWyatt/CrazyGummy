# PLAN MAESTRO DE MEJORAS Y ESTABILIZACIÓN DEL VIDEOJUEGO

## 1. Objetivo

Revisa, planifica, mejora, corrige, optimiza y verifica integralmente el videojuego existente, hasta obtener una versión de desarrollo estable, organizada y funcional que pueda probar personalmente en el teléfono.

Actúa con los estándares de un estudio profesional de desarrollo de videojuegos.

No presupongas cómo está construido el proyecto. Inspecciona su arquitectura, funcionalidades, documentación, recursos, herramientas y estado actual antes de decidir cómo implementar los requisitos.

Adapta las soluciones a la realidad del proyecto, reutilizando los sistemas existentes siempre que sea conveniente.

El objetivo de esta etapa no es publicar el videojuego, sino terminar y estabilizar las mejoras pendientes para establecer un nuevo checkpoint de desarrollo.

## 2. Alcance y restricciones

Durante esta etapa:

- Implementa todas las mejoras funcionales, visuales, estructurales y de calidad indicadas en este documento.
- Utiliza las skills y herramientas que ya estén disponibles en el entorno.
- Conserva las funcionalidades existentes que funcionen correctamente.
- Protege el progreso, los datos guardados y los cambios previos del usuario.
- Resuelve autónomamente los problemas técnicos relacionados con el alcance.
- No realices commits sin autorización.

Quedan expresamente fuera de esta etapa:

- Integración de publicidad comercial real.
- Descarga y almacenamiento de anuncios comerciales para funcionamiento offline.
- Integración de Google Play Billing.
- Compras reales de Premium.
- Restauración real de compras mediante Google Play.
- Sincronización del progreso mediante servicios externos.
- Auditorías especializadas de seguridad y cumplimiento legal.
- Elaboración de políticas de privacidad y documentos legales.
- Búsqueda, descarga e instalación de nuevas skills.
- Empaquetado definitivo para producción.
- Preparación de fichas de tiendas.
- Publicación.

Conserva estos elementos como pendientes de una futura etapa, sin comenzar su implementación.

Sí está permitida la compilación de desarrollo necesaria para probar el videojuego en el teléfono.

## 3. Fase 0 — Auditoría y planificación inicial

Antes de modificar el código:

1. Inspecciona el proyecto, su arquitectura, documentación e instrucciones internas.
2. Identifica todos los sistemas, mecánicas, interfaces, paneles, estados, eventos, recursos y funcionalidades existentes.
3. Revisa las skills disponibles y utiliza aquellas que resulten apropiadas.
4. Identifica errores, inconsistencias, duplicidades y problemas estructurales.
5. Ejecuta las pruebas disponibles y establece una referencia del estado inicial.
6. Determina qué requisitos ya están implementados, cuáles necesitan correcciones y cuáles todavía no existen.
7. Establece un plan técnico ordenado por dependencias.

No te limites a los ejemplos mencionados en este documento. Descubre las particularidades del videojuego mediante la inspección del proyecto real.

No termines después de elaborar el plan. Continúa con su ejecución.

## 4. Sistema obligatorio de seguimiento y verificación

Este sistema debe mantenerse activo durante todo el trabajo.

### 4.1. Registro persistente

Conserva dentro del proyecto:

- Una copia íntegra de este prompt.
- Una matriz maestra de requisitos.
- El plan de implementación.
- El registro de cambios y decisiones.
- Los resultados de las pruebas y sus evidencias.
- El informe final.

Utiliza la estructura documental existente cuando sea apropiado. Evita documentación duplicada.

Los registros deben permitir recuperar el trabajo después de una interrupción, una nueva sesión o una compactación del contexto.

### 4.2. Matriz maestra de requisitos

Descompón cada instrucción de este prompt en requisitos individuales con identificadores únicos.

No agrupes varias instrucciones independientes bajo un único requisito genérico.

Cada requisito debe registrar:

| Campo | Información |
|---|---|
| ID | Identificador único |
| Requisito | Instrucción original |
| Estado inicial | Situación encontrada |
| Dependencias | Requisitos previos |
| Criterios de aceptación | Condiciones necesarias para considerarlo correcto |
| Implementación | Cambios realizados |
| Archivos | Componentes afectados |
| Pruebas | Verificaciones ejecutadas |
| Evidencias | Resultados comprobables |
| Estado | Situación actual |
| Observaciones | Errores, decisiones o limitaciones |

Utiliza estados diferenciados:

- Pendiente.
- En implementación.
- Implementado sin verificar.
- En verificación.
- Verificado correctamente.
- Parcialmente implementado.
- Fallido.
- Bloqueado.
- Requiere validación manual.
- No aplicable, con justificación.

Solo contabiliza como completados los requisitos verificados correctamente.

### 4.3. Ciclo obligatorio de ejecución

Para cada requisito:

1. Inspecciona su estado actual.
2. Define criterios de aceptación objetivos.
3. Implementa o corrige.
4. Ejecuta las pruebas correspondientes.
5. Comprueba su integración con otros sistemas.
6. Detecta posibles regresiones.
7. Corrige los errores encontrados.
8. Repite las pruebas.
9. Registra las evidencias.
10. Actualiza la matriz.
11. Avanza al siguiente requisito únicamente después de superar su control.

Si un requisito falla, corrígelo antes de avanzar a tareas que dependan de él.

Si existe un bloqueo real, documéntalo y continúa únicamente con tareas independientes.

No consideres una funcionalidad correcta simplemente porque el código compila o porque el componente existe.

Si una modificación posterior rompe un requisito previamente verificado, reábrelo y vuelve a comprobarlo.

## 5. Fase 1 — Reparación del Debug

Actualmente existe un problema con el Debug: al abrirlo e intentar interactuar con sus controles, se cierra inesperadamente.

Investiga y corrige la causa real, revisando eventos táctiles, propagación de eventos, capas de interacción, overlays, gestión del foco y mecanismos de apertura y cierre.

Comprueba que:

- El Debug se abra correctamente.
- Permanezca abierto mientras se interactúa con él.
- Todos sus controles funcionen.
- Sea posible alternar entre Básico y Premium.
- No se cierre accidentalmente.
- Pueda cerrarse correctamente mediante los controles previstos.
- No bloquee la interfaz principal.
- Funcione correctamente mediante interacción táctil.

Conserva y verifica las funcionalidades útiles que ya tenga.

## 6. Fase 2 — Debug integral de revisión del videojuego

Amplía el Debug para poder comprobar todo el videojuego sin necesidad de jugar partidas completas o alcanzar manualmente determinadas condiciones.

### 6.1. Inventario completo

Descubre todos los elementos existentes que puedan revisarse o simularse, incluyendo:

- Pantallas y escenas.
- Paneles y ventanas emergentes.
- Victoria y derrota.
- Resultados y recompensas.
- Eventos especiales.
- Tiendas y mejoras.
- Confirmaciones y advertencias.
- Tutoriales.
- Animaciones y transiciones.
- Estados de tiquetes.
- Publicidad simulada.
- Estados Básico y Premium.
- Estados normales, excepcionales y límite.
- Cualquier otro elemento identificado en el proyecto.

Esta lista no es exhaustiva. El inventario debe construirse a partir del videojuego real.

### 6.2. Previsualización y simulación

Permite acceder directamente a los elementos identificados utilizando preferentemente los componentes reales del videojuego y datos de prueba representativos.

Incluye las variantes relevantes de cada elemento y permite comprobar sus interacciones cuando sea posible.

Evita crear copias visuales independientes que puedan quedar desactualizadas respecto a las interfaces reales.

### 6.3. Navegación secuencial

Implementa un modo de revisión con:

- Botón Anterior.
- Botón Siguiente.
- Botón Cerrar claramente visible y accesible.
- Nombre del elemento actual.
- Identificación de su variante o estado.
- Indicador de posición respecto al total.
- Acceso directo a elementos específicos.
- Estado de revisión.

Los controles deben permanecer accesibles incluso cuando se previsualicen ventanas modales y no deben interferir innecesariamente con el elemento inspeccionado.

### 6.4. Registro de revisión

Permite identificar y registrar elementos:

- Pendientes de revisar.
- Revisados correctamente.
- Con errores.
- Pendientes de una segunda revisión.

Permite añadir observaciones y repetir las comprobaciones.

No marques automáticamente un elemento como correcto por el simple hecho de abrirlo.

### 6.5. Herramientas de simulación

Conserva, mejora o incorpora, según corresponda:

- Alternancia Básico/Premium.
- Control de tiquetes.
- Simulación de publicidad.
- Simulación de recompensas.
- Simulación de compras Premium.
- Control de recursos.
- Pruebas de progresión.
- Simulación de eventos y pools.
- Estados excepcionales.
- Semillas reproducibles para sistemas aleatorios.

Las pruebas Debug deben estar aisladas del progreso real y no provocar pérdidas de datos, recompensas accidentales ni modificaciones permanentes injustificadas.

## 7. Fase 3 — Modalidades Básica y Premium

Revisa y consolida ambas modalidades utilizando mecanismos locales y simulados.

### Básica

- Sistema limitado de tiquetes.
- Indicador de tiquetes visible.
- Publicidad simulada según las reglas establecidas.
- Recuperación de tiquetes mediante anuncios recompensados simulados.
- Duplicación de recompensas mediante anuncios recompensados simulados.
- Acceso a toda la progresión del videojuego.

### Premium

- Partidas ilimitadas.
- Ausencia de restricciones de tiquetes.
- Ocultamiento completo de la interfaz de tiquetes.
- Ausencia de publicidad.
- Duplicación directa de recompensas sin anuncios.
- Identificación clara de este beneficio Premium.
- Acceso a toda la progresión.

### Alternancia

Comprueba que sea posible cambiar entre ambas modalidades desde Debug sin reiniciar el videojuego, perder progreso, alterar saldos o generar recompensas indebidas.

Las interfaces y restricciones deben actualizarse correctamente.

Mantén esta funcionalidad como simulación de desarrollo. No implementes compras comerciales reales.

## 8. Fase 4 — Sistema de tiquetes

### 8.1. Funcionamiento

En Básico:

- Capacidad máxima de cinco tiquetes.
- Consumo de un tiquete por partida perdida.
- Las victorias no consumen tiquetes.
- Regeneración de un tiquete cada 30 minutos.
- Detención de la regeneración al alcanzar el máximo.
- Recuperación mediante anuncios recompensados simulados.
- Gestión correcta de la ausencia de tiquetes.
- Imposibilidad de superar el máximo o tener cantidades negativas.

En Premium:

- Sin restricciones ni consumo de tiquetes.
- Ocultamiento completo de las interfaces asociadas.

Comprueba la persistencia y regeneración al cerrar, abrir, suspender y reanudar el videojuego, incluyendo periodos prolongados sin conexión.

### 8.2. Diseño del indicador

El indicador debe:

- Ser compacto.
- Ubicarse junto al botón de Información.
- Mantener la estética del videojuego.
- Tener la silueta de un tiquete.
- Mostrar el contador en el centro.
- Tener el perímetro dividido en cinco segmentos que sigan la silueta del tiquete.
- Representar los tiquetes disponibles mediante segmentos llenos.
- Representar los tiquetes consumidos mediante segmentos vacíos.
- Mostrar la regeneración mediante el llenado progresivo del segmento correspondiente.
- Funcionar como un único botón interactivo.
- Ocultarse completamente en Premium.

No sustituyas este diseño por cinco iconos independientes ni por una barra rectangular convencional.

### 8.3. Interacción y comprobación

Al pulsar el indicador, debe ser posible consultar y gestionar los tiquetes mediante la interfaz correspondiente.

Verifica visual y funcionalmente:

- Los seis estados posibles, desde cero hasta cinco tiquetes.
- Regeneración parcial y completa.
- Capacidad máxima.
- Interacción táctil.
- Diferentes tamaños de pantalla.
- Ausencia de superposiciones.
- Alternancia Básico/Premium.

## 9. Fase 5 — Rebalanceo económico

Revisa la economía existente y aplica experimentalmente un incremento del 30 % en los costes de las compras y mejoras que utilizan dinero y prestigio.

Utiliza un multiplicador de 1,30, preferentemente centralizado, configurable y reversible.

Comprueba que:

- El incremento se aplique a los costes correspondientes.
- No se aplique dos veces.
- No modifique accidentalmente las recompensas.
- Respete las fórmulas y escalados existentes.
- Mantenga relaciones económicas razonables.
- No genere bloqueos de progresión.

Realiza simulaciones comparativas del balance anterior y posterior, utilizando condiciones equivalentes cuando sea posible.

Evalúa el impacto sobre:

- Progresión temprana, intermedia y avanzada.
- Adquisición de mejoras.
- Dinero y prestigio.
- Diferentes estrategias.
- Modalidades Básica y Premium.
- Llegada al nivel 100.
- Progresión posterior.

Si el incremento genera problemas, documenta los resultados y las alternativas. No cambies silenciosamente el porcentaje solicitado.

## 10. Fase 6 — Publicidad simulada

Revisa y mejora el sistema de publicidad de desarrollo, sin integrar proveedores comerciales reales.

Comprueba:

- Identificación clara de los anuncios simulados.
- Placeholder visual coherente con el videojuego.
- Posibilidad de cierre inmediato.
- Simulación de anuncios completados.
- Simulación de cancelaciones y errores.
- Simulación de anuncios no disponibles.
- Simulación de ausencia de conexión.
- Recuperación de tiquetes.
- Duplicación de recompensas.
- Publicidad asociada a derrotas, según las reglas existentes.
- Ausencia total de publicidad en Premium.

Diferencia el cierre de un anuncio de la finalización exitosa de un anuncio recompensado.

Evita recompensas duplicadas, comportamientos inconsistentes y bloqueos innecesarios.

Organiza el código para que una futura integración publicitaria no requiera rehacer innecesariamente la lógica del videojuego, pero no comiences esa integración.

## 11. Fase 7 — Progresión y experiencia de juego

Revisa integralmente las mecánicas y la experiencia del jugador.

Comprueba:

- Inicio de una partida nueva.
- Progresión temprana, intermedia y avanzada.
- Dificultad.
- Recompensas.
- Mejoras.
- Economía.
- Eventos y pools.
- Variedad de situaciones.
- Victorias y derrotas.
- Guardado y recuperación local.
- Llegada al nivel 100.
- Continuidad después del nivel 100.

El nivel 100 debe representar un cierre satisfactorio del objetivo principal sin impedir continuar jugando.

Comprueba que la progresión posterior conserve objetivos, variedad, decisiones relevantes y estabilidad.

Identifica problemas de jugabilidad, inconsistencias y posibles regresiones derivadas de las mejoras anteriores.

Corrige los problemas comprobados sin rediseñar innecesariamente las mecánicas que ya funcionan correctamente.

## 12. Fase 8 — Revisión visual y funcional integral

Utiliza el Debug ampliado para recorrer todos los elementos identificados durante la auditoría.

Revisa:

- Interfaces.
- HUD.
- Paneles.
- Botones.
- Áreas táctiles.
- Textos.
- Legibilidad.
- Alineaciones.
- Márgenes.
- Superposiciones.
- Navegación.
- Animaciones.
- Transiciones.
- Efectos visuales y sonoros.
- Coherencia estética.
- Diferentes resoluciones y relaciones de aspecto.
- Estados normales y excepcionales.

Comprueba tanto la apariencia como el funcionamiento.

Corrige los problemas encontrados, conservando la identidad visual y el diseño general del videojuego.

Registra evidencias visuales cuando las herramientas disponibles lo permitan.

## 13. Fase 9 — Optimización, organización y limpieza

Realiza una revisión profesional de la estructura y calidad del proyecto utilizando las skills y herramientas existentes.

Identifica y corrige, cuando corresponda:

- Código muerto.
- Archivos obsoletos.
- Componentes duplicados.
- Recursos sin utilizar.
- Dependencias innecesarias.
- Configuraciones redundantes.
- Archivos temporales.
- Implementaciones sustituidas.
- Documentación desactualizada.
- Problemas de modularidad.
- Responsabilidades mal distribuidas.
- Problemas de rendimiento.
- Consumo innecesario de recursos.

Mejora la organización de directorios, nomenclatura, configuraciones y separación de responsabilidades cuando aporte beneficios reales.

Antes de eliminar cualquier elemento, verifica sus referencias directas, indirectas y dinámicas.

No elimines funcionalidades, recursos o documentación útil por una revisión superficial.

Evita refactorizaciones masivas injustificadas.

El proyecto debe quedar limpio, coherente, mantenible y preparado para continuar su desarrollo desde un checkpoint estable.

## 14. Fase 10 — Pruebas integrales y regresiones

Después de implementar las mejoras, ejecuta una revisión completa del videojuego.

Incluye pruebas de:

- Mecánicas principales.
- Victorias y derrotas.
- Tiquetes y regeneración.
- Modalidades Básica y Premium.
- Publicidad simulada.
- Recompensas.
- Economía.
- Compras y mejoras internas.
- Progresión.
- Eventos y pools.
- Debug y navegación secuencial.
- Persistencia local.
- Apertura y cierre de paneles.
- Pulsaciones rápidas y repetidas.
- Suspensión y reanudación.
- Funcionamiento sin conexión.
- Valores extremos.
- Datos guardados existentes.
- Rendimiento y estabilidad.
- Compatibilidad visual y táctil.

Comprueba también las interacciones entre sistemas.

Ejecuta nuevamente las pruebas después de la limpieza y reorganización del proyecto.

Utiliza pruebas automatizadas, simulaciones, registros, capturas y otras evidencias disponibles.

Si una prueba necesita un dispositivo físico o una intervención humana que no puedas realizar, regístrala como pendiente de validación manual.

No inventes resultados.

## 15. Fase 11 — Auditoría final de cumplimiento

Antes de finalizar, relee íntegramente este prompt original.

No utilices únicamente la matriz maestra como referencia, porque podría contener omisiones.

Comprueba que:

- Cada instrucción original tenga un requisito asociado.
- Cada requisito tenga criterios de aceptación.
- Cada requisito tenga un estado real.
- Cada requisito completado tenga evidencias.
- No existan instrucciones olvidadas.
- No existan funcionalidades parcialmente implementadas presentadas como completas.
- No existan pruebas fallidas ocultas.
- No existan regresiones pendientes de corregir que puedas resolver.
- No se hayan implementado elementos excluidos de esta etapa.

Si encuentras instrucciones omitidas, incorpóralas a la matriz, impleméntalas y verifícalas.

Si dispones de agentes secundarios, utiliza una revisión independiente. En caso contrario, realiza una segunda revisión explícita y separada de la implementación.

No cierres el trabajo mientras existan requisitos del alcance actual que puedas resolver razonablemente.

## 16. Fase 12 — Compilación de desarrollo

Genera una compilación de desarrollo compatible con el teléfono, utilizando los procedimientos existentes del proyecto.

Comprueba que compile correctamente y que incluya las mejoras realizadas y el Debug necesario para las pruebas.

No realices el empaquetado definitivo ni prepares una versión de producción.

Indica:

- Cómo generar nuevamente la compilación.
- Dónde se encuentra el archivo generado.
- Cómo instalarlo o ejecutarlo en el teléfono.
- Qué limitaciones existen.
- Qué pruebas debo realizar personalmente.

Si no puedes generar la compilación, documenta el bloqueo exacto y las instrucciones necesarias para resolverlo.

## 17. Informe final obligatorio

Entrega un informe completo dentro del proyecto y un resumen comprensible en tu respuesta final.

### A. Resumen general

- Estado inicial.
- Estado final.
- Principales mejoras.
- Problemas corregidos.
- Estado de estabilidad.
- Resultado de la compilación de desarrollo.

### B. Matriz final de cumplimiento

Incluye todos los requisitos individuales.

| ID | Requisito | Estado final | Evidencia | Observaciones |
|---|---|---|---|---|

Presenta los totales de requisitos:

- Verificados correctamente.
- Implementados sin verificar.
- Parcialmente implementados.
- Fallidos.
- Bloqueados.
- Pendientes de validación manual.
- Pendientes de implementación.
- No aplicables.

Calcula el porcentaje de cumplimiento contabilizando únicamente los requisitos aplicables verificados correctamente.

### C. Cambios realizados

Indica:

- Funcionalidades implementadas.
- Funcionalidades corregidas.
- Mejoras visuales.
- Mejoras estructurales.
- Optimizaciones.
- Archivos modificados.
- Archivos eliminados.
- Decisiones técnicas y de diseño.
- Diferencias respecto a las instrucciones originales.

### D. Resultados de pruebas

Incluye:

- Pruebas exitosas.
- Pruebas fallidas.
- Pruebas no ejecutadas.
- Evidencias.
- Comparación del balance económico.
- Resultados de revisión visual.
- Regresiones detectadas y corregidas.

### E. Guía de pruebas en el teléfono

Prepara una lista ordenada y práctica para que pueda comprobar personalmente:

- Apertura y funcionamiento del Debug.
- Navegación entre todos los paneles.
- Botones Anterior, Siguiente y Cerrar.
- Registro de revisión.
- Alternancia Básico/Premium.
- Sistema de tiquetes.
- Regeneración.
- Diseño del indicador.
- Publicidad simulada.
- Recompensas.
- Cambios económicos.
- Progresión.
- Otras funcionalidades relevantes descubiertas.

Indica los controles y procedimientos reales del videojuego.

### F. Pendientes

Separa claramente:

1. Requisitos de esta etapa que no pudieron completarse.
2. Requisitos que necesitan validación manual en el teléfono.
3. Mejoras adicionales recomendadas.
4. Funcionalidades expresamente reservadas para una futura etapa de preparación para publicación.

Para cada pendiente del alcance actual, indica su causa, impacto, prioridad y procedimiento de resolución.

Los elementos reservados para futuras etapas no deben contabilizarse como incumplimientos de esta etapa.

### G. Dictamen final

Determina si el proyecto está:

- Estable y listo para pruebas en el teléfono.
- Listo para pruebas con limitaciones documentadas.
- Pendiente de correcciones importantes.
- Bloqueado por problemas técnicos.

Justifica el resultado mediante evidencias.

## 18. Instrucción de ejecución

Comienza ahora con la auditoría inicial.

Después, crea la matriz maestra, adapta el plan al proyecto real y ejecuta las fases progresivamente.

Puedes modificar el orden cuando existan dependencias técnicas que lo justifiquen, pero no puedes omitir requisitos.

Actualiza los registros durante todo el proceso.

Avanza autónomamente sin solicitar confirmaciones innecesarias, excepto ante bloqueos reales o decisiones irreversibles.

No amplíes el alcance hacia la publicación.

No declares completada una funcionalidad sin verificarla.

No pierdas instrucciones por la extensión del trabajo.

El resultado esperado es un videojuego mejorado, estable, limpio, organizado, documentado y listo para una nueva ronda de pruebas en el teléfono, acompañado de un informe verificable de todo lo realizado y de todo aquello que todavía falta.
