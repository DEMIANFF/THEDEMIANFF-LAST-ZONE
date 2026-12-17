# Auditoría de integración y preparación de release — 2026-12-16

## Alcance y método
Revisión documental y de metadatos GitHub de los repositorios Godot y Unity, con foco en la línea Godot V75.252 y Unity R055. Se contrastaron PRs abiertos, SHA/base/head, descripciones de cambios, resultados de GitHub Actions y artefactos. Esta auditoría no ejecuta Unity/Godot localmente, no prueba teléfonos ni despliega servicios.

## Estado verificado

### Godot — THEDEMIANFF-LAST-ZONE
- PR #252, `codex/v75-252-public-server-bundle-recovery`, HEAD `96825c3cddb54b833890bb37e840ef93562694e5`, base `codex/v75-251-internet-authenticated-matchmaking`, abierto y draft. Incluye journal durable de resultados, recuperación, servicio systemd y bundle Linux.
- Run Actions **49626783763** para ese HEAD: trabajo `project` **success**; trabajo `android-preview` **failure**.
- El job del proyecto completó importación Godot 4.7.2, broker de tickets/TLS, servidor ENet autoritativo, clientes independientes, pruebas de combate/loot, salas con 50 combatientes y bundle Linux autónomo.
- El job Android pasó preflight, importación, QA nativa y visual, pero falló en **“Compile matching Godot 4.7.2 Firebase SDK bridge AARs”**. Por ello no se ejecutaron la instalación Firebase final, exportación APK ni verificación APK. No hay APK V75.252 validada en ese run.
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
| Android Godot | Importación, QA nativa y capturas de escena pasaron | AAR Firebase falló; no APK final del run 49626783763 |
| Unity R055 | Tests de servidor y release tools verdes | Editor/build Unity, Firebase preview, Helios final y dos Android reales |
| Aurora V2 / KRISS | Auditoría de recursos y pruebas fixture | Binario real versionado/hash, importación runtime, inspección visual y prueba Motorola |
| Ranked / anti-cheat | No se demuestra sistema competitivo global ni anti-cheat integral | MMR/leaderboard/sanciones y telemetría anti-cheat son trabajo separado; no anunciar ranked activo |

## Riesgos y decisiones
1. No fusionar PR #252/#253/#254 ni Unity #3 como si fueran una sola línea integrada. Los PRs Godot de assets se basan en V75.252, mientras que la línea server sigue siendo draft y su Android CI falló.
2. No publicar ni distribuir una APK de V75.252 desde el run 49626783763: el job Android terminó en failure y los pasos de APK quedaron skipped.
3. El bundle Linux es un artefacto de CI, no una VM ni un servidor público. La instalación exige configurar endpoint WSS, TLS, clave de firma, identidad de workload y dependencias Node de forma segura.
4. No copiar secretos de producción a preview, ni almacenar claves en GitHub, APK, repositorio o conversación.
5. No llamar “50 jugadores humanos”: el escenario validado en CI es una sala mixta con dos humanos y 48 bots en la última prueba descrita por el workflow.
6. No declarar KRISS V2 integrado hasta que el GLB real esté presente y validado en runtime.
7. Mantener ramas/PRs como están; esta auditoría no fusiona, despliega, cambia credenciales ni modifica runtime.

## Secuencia recomendada para cerrar el release
1. Resolver la causa exacta del fallo Gradle/AAR del run 49626783763 leyendo el log adjunto; repetir solo si se confirma un error transitorio de red/429.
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
El log completo del job Android identifica la causa como limitación temporal del repositorio Maven Central: múltiples dependencias (incluidas kotlinx-coroutines-core 1.9.0 y httpclient 4.5.14) respondieron HTTP **429 Too Many Requests**. No aparece un error de compilación Kotlin/Java del código del plugin; Gradle no pudo resolver artefactos remotos. Se solicitó a GitHub Actions **re-ejecutar únicamente los jobs fallidos** del run 49626783763; la operación fue aceptada. El reintento aún debe completar y se debe verificar su resultado antes de afirmar que Android quedó verde. Si vuelve a fallar por 429, aplicar backoff/cache de dependencias; no cambiar versiones a ciegas.
