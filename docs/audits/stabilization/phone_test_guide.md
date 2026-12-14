# Pruebas de desarrollo en el teléfono

## Instalación sin perder progreso

La compilación usa **Android arm64-v8a**, paquete existente `com.crazyfruit.game`.
Es una compilación Debug, no producción. No contiene Billing, red de anuncios ni
compras reales. No desinstales la aplicación anterior para resolver una firma:
desinstalar puede borrar sus datos. Si Android rechaza la actualización por firma,
conservar instalación/datos y usar la misma clave Debug que firmó la anterior.

Con depuración USB habilitada y dispositivo autorizado:

```bash
adb devices -l
adb install -r /tmp/opencode/CrazyGummy-stabilization-debug.apk
adb shell monkey -p com.crazyfruit.game -c android.intent.category.LAUNCHER 1
```

También puedes copiar el APK al teléfono e instalarlo desde el gestor de archivos
autorizando esa fuente. La ruta del PC no es una ruta del teléfono.

## Recorrido recomendado

1. Abrir el juego; debe arrancar en **Básico**, con tiquete junto a Información.
   No pulsar Reiniciar progreso sobre el perfil real.
2. Pulsar la cabecera **DEBUG · BÁSICO**. Alternar «Modo Premium» repetidamente;
   no debe plegarse. Probar selector de categoría, filtro y scroll. CERRAR pliega;
   no se cierra al tocar el contenido. RESTAURAR TODO devuelve datos originales.
3. Abrir **REVISIÓN SECUENCIAL · pantallas reales**. La barra muestra posición,
   nombre, variante y estado. Anterior/Siguiente recorren el catálogo con vuelta
   al principio; CERRAR restaura el sandbox. Android Atrás también sale de revisión.
4. Pulsar **Registro** para acceso directo mediante selector, estados Pendiente /
   Revisado correctamente / Con errores / Segunda revisión y observaciones.
   **Guardar nota** persiste solo `debug_review.cfg`. Abrir una pantalla no la aprueba.
   **Repetir** reinicia la variante; la semilla numérica se aplica al repetir.
   **Mover barra** alterna arriba/abajo si tapa un control; Registro la compacta.
5. Recorrer menú, ajustes, tutorial, pausa y confirmaciones. Dentro del sandbox
   es seguro probar las acciones reales; nunca se escriben en el progreso original.
6. Seleccionar Tiquetes 0/5 hasta 5/5 y regeneración 50%. Revisar silueta, cinco
   segmentos, contador central, pulsación del indicador y ausencia de solapamientos.
7. Fuera de la galería, Debug → Monetización permite agotar/recuperar tiquetes.
   Básico sin tiquetes no inicia otro negocio; Continuar guardado no consume.
   Solo perder consume uno; victoria y salida voluntaria no. Premium no consume.
8. Anuncio de prueba: X cancela de inmediato sin premio; completar da +1 (máximo5).
   Simular fallo no da premio. En revisión hay variantes Sin conexión y No disponible;
   no deben bloquear navegación ni conceder nada.
9. Resultados Básico: duplicar abre simulador. Premium: «DUPLICAR · BENEFICIO
   PREMIUM» abona el extra directamente. Repetir pulsaciones no duplica dos veces.
   Cerrar resultados sin reclamar caduca la oportunidad, como en el diseño existente.
10. Mercado: comprobar cuatro pestañas con/sin dinero, comprar/equipar herramientas,
    activar recetas, renovar ofertas y resolver especializaciones. Los costes usan
    el factor central 1,30; el redondeo entero puede apartarse ligeramente del 30%
    en precios pequeños. Metas, impuesto y recompensas no reciben ese factor.
11. Revisar pedidos especiales, cada rareza, cubos normales/dorados, gomitas,
    herramientas, familias, logros y su notificación. Día100 muestra créditos;
    Continuar debe llevar a elección/mercado y permitir101+, no reiniciar el negocio.
12. CERRAR revisión y RESTAURAR TODO. Comprobar que saldos, equipo, descubrimientos,
    volumen, ayudas y partida original permanecen. Si se abrió durante gameplay,
    al restaurar debe volver a gameplay, nunca dejar el reloj corriendo detrás del menú.
13. Prueba real no sandbox: Guardar y salir, cerrar/abrir app, Continuar; suspender
    desde partida y mercado, volver y comprobar pausa/estado. Probar 30min y una
    noche sin conexión: +1/30min, tope5, sin tiempo oculto cuando está completo.
14. Jugar varias rondas reales; probar gestos rápidos, scroll sobre botones, audio
    en altavoz/auriculares y sesión prolongada. Revisar cortes de cámara/notch,
    teclado en notas, calor, FPS, consumo y estabilidad en tu dispositivo.

## Registrar un problema

Anotar nombre/variante/semilla, modo, pasos, resultado esperado y real; marcar
Con errores y guardar nota. Captura/vídeo del teléfono ayuda a reproducirlo.
El registro de revisión no forma parte del progreso y no se sincroniza externamente.

## Recompilar

Requiere Godot4.7.2, plantilla Android correspondiente, JDK21 y SDK configurados:

```bash
/home/jvwyatt/snap/godot/Godot_v4.7.2-stable_linux.x86_64 --headless --path . --editor --import
/home/jvwyatt/snap/godot/Godot_v4.7.2-stable_linux.x86_64 --headless --path . --export-debug Android /tmp/opencode/CrazyGummy-stabilization-debug.apk
```

La aprobación visual, háptica, rendimiento térmico, teclado y suspensión Android
requieren el teléfono físico. Las pruebas automatizadas no las sustituyen.
