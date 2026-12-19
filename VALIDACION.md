# Pruebas de aceptación offline
- [ ] Compila en Android Studio sin errores
- [ ] Abre sin permiso INTERNET
- [ ] En modo avión carga el lobby y Puerto Aurora
- [ ] Joystick, cámara libre, cámara al disparar y ADS funcionan
- [ ] Cinco armas, recarga y sonidos funcionan
- [ ] Enemigos IA atacan y pueden eliminarse
- [ ] Modos Entrenamiento y Supervivencia
- [ ] Reinicio de partida y regreso al lobby
- [ ] Misiones y progreso sobreviven a cerrar y abrir app
- [ ] FPS y temperatura tras 15 minutos
- [ ] No se cierra al bloquear/desbloquear la pantalla

## Aceptación online V75.252 — pendiente de ejecución

La configuración de despliegue y las pruebas automatizadas están en el PR #252. Esta lista no marca el servicio como desplegado ni como aceptado hasta obtener evidencia:

- [ ] Pipeline `aurora-online-server-qa.yml` completa en GitHub Actions.
- [ ] Broker de tickets y autenticación TLS aprobados por CI.
- [ ] Servidor ENet autoritativo y cliente independiente aprobados por CI.
- [ ] Dos clientes reales conectados desde redes distintas (WAN), con latencia y desconexión verificadas.
- [ ] VM Linux pública, DNS y certificado TLS instalados y probados.
- [ ] Firebase Auth/App Check validado con el paquete Android real.
- [ ] Reinicio forzado del proceso con restauración idempotente de resultados.
- [ ] Comportamiento documentado ante pérdida del disco y resultado incompleto.
- [ ] Prueba de partida desde lobby hasta resultado y regreso al lobby en Android.

**Estado actual documentado:** no se declara VM pública, DNS, TLS productivo, despliegue Firebase ni prueba física Android. El éxito de pruebas locales/CI no sustituye esos pasos.
