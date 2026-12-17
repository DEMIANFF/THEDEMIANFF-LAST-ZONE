# Auditoría de integración y preparación de release — 2026-12-16

## Alcance y método
Revisión documental y de metadatos GitHub de los repositorios Godot y Unity, con foco en la línea Godot V75.252 y Unity R055. Se contrastaron PRs abiertos, SHA/base/head, descripciones de cambios, resultados de GitHub Actions y artefactos. Esta auditoría no ejecuta Unity/Godot localmente, no prueba teléfonos ni despliega servicios.

## Estado verificado

### Godot — THEDEMIANFF-LAST-ZONE
- PR #252, `codex/v75-252-public-server-bundle-recovery`, HEAD `96825c3cddb54b833890bb37e840ef93562694e5`, base `codex/v75-251-internet-authenticated-matchmaking`, abierto y draft. Incluye journal durable de resultados, recuperación, servicio systemd y bundle Linux.
- Run Actions **49626783763** para ese HEAD: trabajo `project` **success**. El intento inicial de `android-preview` falló al resolver dependencias; se aceptó re-ejecutar los jobs fallidos y el reintento está actualmente **in_progress** (consulta del 16 dic 2026, 19:05 hora Colombia).
- El job del proyecto completó importación Godot 4.7.2, broker de tickets/TLS, servidor ENet autoritativo, clientes independientes, pruebas de combate/loot, salas con 50 combatientes y bundle Linux autónomo.
- En el intento inicial, el job Android llegó a **“Compile matching Godot 4.7.2 Firebase SDK bridge AARs”** y falló por respuestas HTTP 429 de Maven Central. En el reintento actual ya pasaron preflight Firebase, layout Gradle, importación de modelos, instalación Godot/SDK y verificación del proyecto; la etapa **“Run complete native QA and Motorola regressions”** está en curso. Los pasos de captura, compilación AAR, exportación APK y verificación siguen pendientes en este reintento. No hay APK V75.252 validada todavía.
- Artefactos de ese run: bundle Linux `THEDEMIAN-V75.252-LINUX-SERVER` (141,071,516 bytes); QA visual Godot (23,988,866 bytes); logs QA servidor (76,530 bytes); logs de validación Android fallida (263,715 bytes). No son prueba de despliegue público.
- La propia documentación del PR declara pendientes VM pública, DNS, certificado TLS productivo, Firebase desplegado, prueba WAN entre redes distintas, prueba Android real y recuperación ante pérdida de disco/resultado no emitido.

### Godot — recursos Aurora V2
- PR #253 `Aurora V2 — auditoría y plan de integración de recursos`, abierto/draft, basado en V75.252. Es documentación e inventario; no integra los binarios ni modifica runtime.
- PR #254 `V75.253 — Aurora V2: KRISS Vector móvil, integración y QA`, abierto/draft. La descripción declara que el GLB optimizado se entrega por separado y no está en el repo. CI usa fixture geométrico; no importó el binario real ni acredita aceptación visual/física en Motorola.
- Dependencia operativa: no considerar KRISS V2 listo para release hasta incorporar el GLB exacto, comprobar su hash, importarlo en el proyecto y probarlo en dispositivo.

### Unity — THEDEMIAN-LAST-ZONE-UNITY
- PR #3 R055 abierto/draft, HEAD documentado `7fc07ae46268bcbe6936f41844ceb358799e280e`.
- Las verificaciones registradas de servidor/herramientas están verdes (runs `48677573573` y `48677573557`), pero no prueban compilación Unity/APK, Firebase/App Check real, DNS/TLS/WSS público ni partida entre dos Android.
- R055 ya documenta el flujo lobby → reserva BR50 → ticket → WSS → HUD → resultados/retorno al lobby. La vista BR50 sigue usando staging, no terreno Helios final.
- Faltan Firebase preview aislado, worker LATAM con heartbeat, DNS/TLS/WSS público, exportación Helios verificada por SHA-256 y piloto autenticado de dos dispositivos.

## Matriz de integración / puertas de release

| Área | Estado demostrado | Bloqueo / aceptación pendiente |
|---|---|---|
| Godot core y servidor dedicado | CI Linux del HEAD V75.252 verde; paquete autónomo generado y ejercitado en CI | Instalar en VM real, hardening, puertos, systemd, logs, monitoreo y prueba WAN |
| Admisión online | Broker de tickets, HMAC, TLS y ENet probados en CI | Firebase real, DNS/certificado público, secretos de staging y Android autenticado |
| Persistencia de resultados | Journal durable y pruebas de recuperación/replay/conflicto en CI | Prueba operativa de reinicio en host real; documentar pérdida de disco y resultados ausentes |
| Android Godot | Preflight, importación y preparación de SDK pasaron en el reintento | QA nativa en curso; AAR Firebase y exportación APK aún pendientes |
| Unity R055 | Tests de servidor y release tools verdes | Editor/build Unity, Firebase preview, Helios final y dos Android reales |
| Aurora V2 / KRISS | Auditoría de recursos y pruebas fixture | Binario real versionado/hash, importación runtime, inspección visual y prueba Motorola |
| Ranked / anti-cheat | No se demuestra sistema competitivo global ni anti-cheat integral | MMR/leaderboard/sanciones y telemetría anti-cheat son trabajo separado; no anunciar ranked activo |

## Riesgos y decisiones
1. No fusionar PR #252/#253/#254 ni Unity #3 como si fueran una sola línea integrada. Los PRs Godot de assets se basan en V75.252, mientras que la línea server sigue siendo draft y su Android CI falló.
2. No publicar ni distribuir una APK de V75.252 hasta que el reintento del run 49626783763 termine y la firma, ABI, package y QA de APK estén verificadas.
3. El bundle Linux es un artefacto de CI, no una VM ni un servidor público. La instalación exige configurar endpoint WSS, TLS, clave de firma, identidad de workload y dependencias Node de forma segura.
4. No copiar secretos de producción a preview, ni almacenar claves en GitHub, APK, repositorio o conversación.
5. No llamar “50 jugadores humanos”: el escenario validado en CI es una sala mixta con dos humanos y 48 bots en la última prueba descrita por el workflow.
6. No declarar KRISS V2 integrado hasta que el GLB real esté presente y validado en runtime.
7. Mantener ramas/PRs como están; esta auditoría no fusiona, despliega, cambia credenciales ni modifica runtime.

## Secuencia recomendada para cerrar el release
1. Vigilar el reintento actual del run 49626783763; si vuelve a fallar, inspeccionar su log completo y confirmar si persiste HTTP 429 antes de tocar Gradle o versiones.
2. Conseguir un run completo verde del HEAD exacto V75.252, incluyendo exportación y verificación APK; verificar firma, package, ABI y versión.
3. Preparar staging aislado: Firebase preview, endpoint backend, certificados TLS y secretos de privilegio mínimo; sin producción.
4. Desplegar el bundle Linux en una VM elegida por el operador, ejecutar health checks y pruebas WAN desde dos redes y validar recuperación.
5. Probar APK en dos Android físicos con cuentas de prueba, login, matchmaking, partida, desconexión, resultado y retorno al lobby.
6. Integrar Aurora V2/KRISS solo después de hash, importación real, revisión visual, rendimiento y licencia.
7. Repetir una auditoría equivalente para Unity después de generar Helios final y preparar su staging online.
8. Solicitar revisión humana de los PRs; fusionar únicamente por decisión explícita del propietario.

## Evidencias principales
- Godot PR #252: https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/pull/252
- Godot PR #253: https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/pull/253
- Godot PR #254: https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/pull/254
- Godot Actions 49626783763: https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/actions/runs/49626783763
- Unity PR #3: https://github.com/DEMIANFF/THEDEMIAN-LAST-ZONE-UNITY/pull/3
- Unity server tests: https://github.com/DEMIANFF/THEDEMIAN-LAST-ZONE-UNITY/actions/runs/48677573573
- Unity release tools: https://github.com/DEMIANFF/THEDEMIAN-LAST-ZONE-UNITY/actions/runs/48677573557

## Diagnóstico del fallo Android y reintento
El intento inicial registró respuestas HTTP **429 Too Many Requests** de Maven Central al resolver dependencias, sin evidencia de error Kotlin/Java del plugin. GitHub Actions aceptó re-ejecutar únicamente los jobs fallidos. En la consulta del 16 dic 2026, el job `project` seguía verde y `android-preview` estaba en curso: la preparación de Firebase/Gradle, importación y setup Android habían pasado; la QA nativa/Motorola estaba ejecutándose; AAR, exportación APK y verificación de firma aún no habían empezado. Por tanto, el diagnóstico 429 corresponde al intento inicial y no debe presentarse como resultado del reintento. Si reaparece, aplicar backoff/cache; no cambiar versiones a ciegas.


## Revisión técnica adicional: integridad competitiva y admisión (16 dic 2026)

### Evidencia de código inspeccionada
- `functions/src/online-matchmaking.js`: exige Auth + App Check, identidad persistente, modo permitido, protocolo 31, heartbeat reciente, endpoint WSS y ticket HMAC con TTL de 45 segundos. Reserva de plazas en transacción.
- `native-godot/scripts/network/online_admission_ticket.gd`: comprueba HMAC-SHA256 en tiempo constante, sala, protocolo, expiración y formato de subject/nonce.
- `native-godot/scripts/network/aurora_online_session.gd`: consume nonce en memoria durante la vida del proceso, limita peers, exige peer autenticado y valida versión, secuencia, vectores finitos, magnitud de movimiento, yaw y pitch. Las acciones discretas tienen IDs monótonos, cola limitada y enfriamiento de 180 ms.
- `functions/src/online-stats.js`: valida envoltura y resultados, aplica recibos transaccionales idempotentes y expone explícitamente `ranked:false`.
- `docs/V75_67_LOBBY_CLASSIC_RANKED_BRIDGE.md`: la clasificatoria aparece bloqueada por diseño hasta que existan MMR, temporadas, resultados autoritativos y protección anti-trampas.

### Conclusión anti-trampas
La base ya contiene **controles de admisión y autoridad**, pero no equivale a un anti-cheat integral. En los archivos revisados no se demuestra detección de aimbot, macros, manipulación de memoria/cliente, telemetría de anomalías, análisis de patrones de puntería ni un sistema completo de sanciones y apelaciones. La validación de intención de movimiento limita formato y magnitud, pero no acredita todavía un modelo completo de velocidad/aceleración/colisión y plausibilidad por superficie, ni una correlación estadística de disparos y línea de visión. No afirmar “anti-cheat completo”.

### Conclusión clasificatoria
No existe evidencia de MMR activo, ligas/rangos globales, temporadas, leaderboard ni recompensas competitivas persistentes. El endpoint de estadísticas devuelve `ranked:false`. Mantener la opción bloqueada; no adjudicar RP ni presentar una cola clasificatoria operativa.

### Próximos criterios de aceptación para estas áreas
1. Servidor: límites cinemáticos por estado (suelo, aire, vehículo), aceleración, salto, colisión y tolerancias de latencia; registrar y probar rechazos sin falsos positivos.
2. Combate: validación de cadencia, munición, recarga, distancia, ángulo, visibilidad y origen de daño exclusivamente desde autoridad del servidor.
3. Detección: telemetría versionada y minimizada para anomalías reproducibles; reglas explicables, umbrales calibrados y revisión humana.
4. Respuesta: cuarentena/partidas no clasificadas, sanciones escalonadas, apelación y auditoría; evitar baneos automáticos basados en una sola señal.
5. Ranked: MMR/colas por modo y región, temporadas, colocaciones, abandono, desconexiones, resultados firmados, ledger idempotente de RP, leaderboard y pruebas de manipulación antes de desbloquear UI.
6. Privacidad: retención limitada, acceso restringido y documentación de los datos anti-abuso recopilados.

### Estado Android actualizado en la consulta
El job `android-preview` del run 49626783763 continúa en ejecución. En la última lectura, pasos 1–22 completados y el paso 23 (`Run complete native QA and Motorola regressions`) en curso. Los pasos de captura, AAR Firebase, exportación APK y verificación siguen pendientes. El job `project` terminó en success.
