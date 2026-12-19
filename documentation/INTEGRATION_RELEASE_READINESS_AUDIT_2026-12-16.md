# Auditoría de integración y preparación de release — 2026-12-16

## Alcance y método
Revisión documental y de metadatos GitHub de los repositorios Godot y Unity, con foco en la línea Godot V75.252 y Unity R055. Se contrastaron PRs abiertos, SHA/base/head, descripciones de cambios, resultados de GitHub Actions y artefactos. Esta auditoría no ejecuta Unity/Godot localmente, no prueba teléfonos ni despliega servicios.

## Estado verificado

### Godot — THEDEMIANFF-LAST-ZONE
- PR #252, `codex/v75-252-public-server-bundle-recovery`, HEAD `96825c3cddb54b833890bb37e840ef93562694e5`, base `codex/v75-251-internet-authenticated-matchmaking`, abierto y draft. Incluye journal durable de resultados, recuperación, servicio systemd y bundle Linux.
- Run Actions **49626783763** para ese HEAD: trabajos `project` y `android-preview` **success** (consulta del 18 dic 2026). El primer intento de Android falló al resolver dependencias; el reintento posterior completó todo el flujo.
- El job del proyecto completó importación Godot 4.7.2, broker de tickets/TLS, servidor ENet autoritativo, clientes independientes, pruebas de combate/loot, salas con 50 combatientes y bundle Linux autónomo.
- El job Android completó QA nativa y regresiones Motorola, capturas de escena/layout/canopy, compilación de los AAR Firebase, instalación del template/addon, configuración del host Firebase de prueba aislado, exportación de APK Vulkan Mobile firmada y verificación de firma, ARM64 y QA de gameplay (pasos 1–36 completados; el paso opcional 37 fue omitido). La verificación automatizada de CI terminó en **success**. La inspección independiente del ZIP confirmó APK de 127,271,705 bytes, SHA-256 `0ea4968f2bb95bc73944b20654833e473bcce088472e93e2cdd3cf7ae6a45f97`, paquete `com.thedemianff.lastzone.nativepreview`, versión `75.252.0-mobile-vulkan` (code 242), ABI `arm64-v8a`, target SDK 36, alineación ZIP 16 KB y firmas v2/v3 válidas. Importante: `debug=true` y certificado `THEDEMIANFF Aurora QA Preview Only`; es un APK de QA/preview, no un release de producción ni apto para distribución pública.
- Artefactos del run: APK preview `THEDEMIAN-V75.252-MOTOROLA-VULKAN` (70,000,166 bytes; SHA-256 del ZIP del artefacto `5a4c9f3e8fa8b8af7092b0db9ef600b6f82f1300b4aadb7bf7a973681a618393`); QA visual Godot más reciente (23,981,127 bytes); bundle Linux `THEDEMIAN-V75.252-LINUX-SERVER` (141,071,516 bytes); logs QA servidor (76,530 bytes). También permanece un artefacto histórico de logs del primer intento Android fallido (263,715 bytes). El digest indicado es del ZIP del artefacto, no del APK interno. Ninguno prueba despliegue público.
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
| Android Godot | CI verde; APK preview ARM64 Vulkan exportada y verificada (debug-signed) | Instalación manual en dispositivos de prueba; para producción, firma release independiente y piloto WAN |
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
2. Descargar e inspeccionar el artefacto APK preview generado por CI; confirmar package, versión, firma y SHA-256 del APK interno antes de distribuirlo. La verificación automatizada de CI ya pasó, pero todavía falta la comprobación independiente del archivo descargado y la instalación manual en dispositivos.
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
El job `android-preview` del run 49626783763 terminó en **success**. QA nativa, capturas, AAR Firebase, host aislado, exportación Vulkan Mobile firmada y verificación automatizada de firma/ARM64/gameplay completaron correctamente. Se publicó el artefacto `THEDEMIAN-V75.252-MOTOROLA-VULKAN`; falta descargarlo e inspeccionar el APK interno y hacer instalación manual en Android.


## Actualización de CI Android — 18 dic 2026

El reintento de `android-preview` concluyó correctamente. Los pasos críticos de QA nativa, compilación de AAR Firebase, configuración del host de prueba aislado, exportación firmada Vulkan Mobile y verificación de firma/ARM64/gameplay finalizaron en verde. Artefacto publicado: `THEDEMIAN-V75.252-MOTOROLA-VULKAN`, 70,000,166 bytes; SHA-256 del ZIP `5a4c9f3e8fa8b8af7092b0db9ef600b6f82f1300b4aadb7bf7a973681a618393`. Antes de distribuirlo se debe descargar el ZIP, calcular el SHA-256 del APK contenido, inspeccionar package/version/firma y realizar instalación manual en dispositivos. La CI no equivale a piloto WAN, despliegue Firebase productivo ni publicación pública.


## Inspección independiente del APK preview — 18 dic 2026

Se descargó el artefacto `THEDEMIAN-V75.252-MOTOROLA-VULKAN.zip`, se verificó el SHA-256 del ZIP contra el digest de GitHub (`5a4c9f3e8fa8b8af7092b0db9ef600b6f82f1300b4aadb7bf7a973681a618393`) y se inspeccionó su contenido. APK: `THEDEMIAN-V75.252-MOTOROLA-VULKAN.apk`, 127,271,705 bytes, SHA-256 `0ea4968f2bb95bc73944b20654833e473bcce088472e93e2cdd3cf7ae6a45f97`; package `com.thedemianff.lastzone.nativepreview`; versionCode 242; versionName `75.252.0-mobile-vulkan`; ABI `arm64-v8a`; target SDK 36; ZIP alignment 16 KB; APK Signature Scheme v2/v3 verificados. El manifiesto de QA declara `debug: true`; el certificado se identifica como `THEDEMIANFF Aurora QA Preview Only`. Por tanto, este artefacto sirve para pruebas controladas, no para distribución pública/producción. Pendiente: instalación física manual y pruebas de cuenta/partida en dispositivos; cualquier release público debe usar una firma release separada y pasar su propio proceso de validación.


## Seguimiento operativo — issue #256 (18 dic 2026)

Se abrió el issue [#256 — Release gate: validar APK V75.252 en Android físico e integrar KRISS V2 real](https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/issues/256). Agrupa criterios reproducibles para instalación manual de la APK preview, pruebas de login/matchmaking/partida/reconexión, firma release independiente y aceptación del GLB KRISS V2 real (hash, importación, inspección visual y prueba en Android). La apertura del issue no implica que esas pruebas se hayan ejecutado.


## Actualización técnica y de conducción — 19 dic 2026

### Protección de entradas online
Se implementó en la rama del PR #252 un limitador por peer para `_dual_input`: ráfaga de 18 entradas, reposición sostenida de 30/s. Cuando un paquete válido excede la cuota no cambia el estado de movimiento y se consume su secuencia para evitar replay y backlog. Se añadieron `online_input_guard.gd` y `online_input_guard_qa.gd`, y se conectó la prueba al workflow `aurora-online-server-qa.yml`. La ejecución de CI 50517284268 completó satisfactoriamente las regresiones de broker/TLS, ENet, rivales/animación, aterrizaje, conducción mecánica de chasis de QA, duelo, botín compartido, zona, sala mixta y sus fases. Su job seguía en curso en la etapa final de despliegue aéreo al consultar. Esto no reemplaza los criterios abiertos de issue #257: límites cinemáticos, aim-rate, multiworker API, telemetría/sanciones y revisión externa. `ranked:false` se conserva.

### HUD de conducción
Se implementó un velocímetro radial que lee el valor real de `speed_kmh()`, con rango visual 0–180 km/h y ocultación fuera del estado de conducción. Añadida regresión determinista para valores normales, saturación, negativos y no finitos, incorporada al workflow. El run 50517663259, HEAD `a35b9966e145f9fa5da69ef5f9a45f08c65d7b96`, había pasado Godot import, broker/TLS y ENet; seguía ejecutando las regresiones UDP adicionales cuando se realizó esta actualización.

### Bloqueos visuales reales
- `aurora_driveable_vehicle.gd` requiere `AuroraToyotaMobile.glb` y `AuroraBMWMobile.glb` en `native-godot/assets/vehicles/aurora_v3_private/`. El directorio `vehicles` no está presente en el checkout auditado; los ensayos de chasis sin render no prueban los modelos finales.
- No existe propiedad de batería/durabilidad en la clase actual del vehículo. No se debe mostrar el porcentaje de batería del ejemplo sin definir una mecánica real.
- El velocímetro está implementado en código, pero la comprobación visual final queda bloqueada por la ausencia de los GLB y del piloto Android.
- Issue #258 — Vehículos reales y HUD de conducción: https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/issues/258

### Evidencia nueva
- PR #252: https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/pull/252
- Anti-cheat issue #257: https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/issues/257
- Conducción issue #258: https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/issues/258
- CI de seguimiento con limitador y velocímetro: https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/actions/runs/50517663259

No se ha fusionado ningún PR ni desplegado infraestructura productiva. Persisten los gates físicos del issue #256, firma release, Firebase/endpoint, DNS/TLS/VM y WAN.

## Resultado de regresión completa del servidor — 19 dic 2026

El run [50517284268](https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/actions/runs/50517284268), commit `e6484a93aa6459ec96408ad93a8f5d3345186229`, completó el job `project` en **success**. Además de importación Godot, broker/TLS, ENet y rivales/animación, pasaron las regresiones reales UDP de aterrizaje, chasis de vehículo de QA (sin GLB privado), dos clientes, duelo AR, botín e inventarios, cuatro clientes, zona en terreno, 50 combatientes simulados (4 humanos + 46 bots), muerte/loot de bots, vuelo/aterrizaje individual, catálogo de armas, granadas/cobertura, sala flexible con dos humanos y 48 bots, y empaquetado/prueba del servidor Linux.

El run [50517663259](https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/actions/runs/50517663259), commit `a35b9966e145f9fa5da69ef5f9a45f08c65d7b96`, incluye además el velocímetro radial y sus pruebas deterministas. Al momento de esta actualización pasó importación Godot, broker/TLS, ENet, rivales/animación, aterrizaje, chasis de QA, sala de espera, duelo y avanzaba por las pruebas de sala de cuatro/50 combatientes. Resultado completo aún pendiente.

**Límite de interpretación:** `project` success es evidencia de simulación/CI, no de 50 jugadores humanos, servicio público, latencia WAN, modelos GLB privados, Android físico ni rendimiento móvil. El job `android-preview` de la primera ejecución estaba construyendo la APK al consultar; no se declara todavía un nuevo APK disponible.

## Revisión de Unity R055 y geometría de Helios — 19 dic 2026

Se inspeccionó el árbol del HEAD R055 `7fc07ae46268bcbe6936f41844ceb358799e280e` y los archivos `AuroraBr50PreviewView.cs`, `AuroraHeliosBuilder.cs`, `AuroraBr50GeometryExporter.cs`, `BR50HeliosGeometry.md` y `R055-LATAM-Pilot-Runbook.md`.

- El árbol tiene dos escenas Unity (`EntrenamientoAurora.unity` y `SampleScene.unity`), cero archivos `.terrain`, y no contiene el artefacto JSON de geometría Helios exportado.
- `AuroraBr50PreviewView` explicita que representa coordenadas de staging, no el terreno Helios final.
- El builder industrial `AuroraHeliosBuilder` existe en código y crea geometría con colisiones, pero su uso depende de cargar/reconstruir un Terrain real en Unity Editor.
- `AuroraBr50GeometryExporter` exporta una cuadrícula de alturas 101×101 a 4 m y colisionadores estáticos, genera SHA-256 y requiere Terrain activo en Edit Mode. La documentación indica que no se ha incluido todavía un JSON real en el commit y que los tests actuales son sintéticos; AABB y malla de terreno muestreada son aproximaciones.
- Se creó Unity issue #4: https://github.com/DEMIANFF/THEDEMIAN-LAST-ZONE-UNITY/issues/4 para regenerar/exportar/validar Helios, fijar hash, comprobar loader, colisiones/NavMesh, Android y dos dispositivos.
- PR Unity #3 permanece draft; CI existente valida tests Node y release tools, no compila Unity ni demuestra mapa Helios o partida pública.

Este bloqueo es distinto de los GLB faltantes en Godot #258: Unity necesita la exportación de terreno/colisiones desde el Editor; Godot necesita los modelos de vehículos reales y su verificación.

## Estado final de la nueva regresión con velocímetro — 19 dic 2026

El run [50517663259](https://github.com/DEMIANFF/THEDEMIANFF-LAST-ZONE/actions/runs/50517663259), HEAD `a35b9966e145f9fa5da69ef5f9a45f08c65d7b96`, completó el job `project` en **success**. Incluye la regresión determinista del limitador de entrada y el velocímetro, importación Godot 4.7.2, broker/TLS, ENet, aterrizaje, chasis QA, combate/loot, cuatro y 50 participantes simulados, armas, granadas/coberturas, admisión tardía y paquete Linux independiente. No hubo fallos en ese job.

El job `android-preview` de los runs `50517284268` y `50517663259` seguía ejecutando `Run complete native QA and Motorola regressions` al momento de consultar; aún no se reporta un APK nuevo ni el fin del job Android. Tampoco es prueba en dispositivo físico.

## KRISS V2 recuperada y entrega de binarios — 19 dic 2026

Se localizó el archivo Aurora V2 original en los archivos de la biblioteca del usuario y se reconstruyó el derivado móvil mediante el builder con origen fijado. Dos reconstrucciones del derivado dieron bytes idénticos.

- Original: 10,047,380 bytes; SHA-256 `e8e5d75243a36936250b400593484bc4bbd550ae4925218fc83d6cb0e6aa2287`.
- Derivado móvil: 1,249,300 bytes; SHA-256 `5118e82e9b03f341a6d2d78f10a4a9d96dffdafd42f94439f4ab17afde9d09df`.
- Contenido verificado: 51 mallas, 4,359 triángulos, cuatro texturas de máximo 512×512, sin rig ni clips de animación.
- `native-godot/assets/weapons/aurora_v2_optional/README.md` actualizado en PR #254, commit `c93c63528eb143852815d95d152f3e7ab4efd72f`.
- El binario está empaquetado para instalación, pero aún no se ha hecho commit del GLB al repositorio ni importación real de ese binario en CI; Issue #256 sigue abierto para ese paso y aceptación Motorola.

## Descargas verificadas de CI

- Preview Android V75.252 (build del 17 dic, anterior a los cambios de este turno): ZIP `THEDEMIAN-V75.252-MOTOROLA-VULKAN.zip`, SHA-256 `5a4c9f3e8fa8b8af7092b0db9ef600b6f82f1300b4aadb7bf7a973681a618393`. APK interna 127,271,705 bytes, SHA-256 `0ea4968f2bb95bc73944b20654833e473bcce088472e93e2cdd3cf7ae6a45f97`, `debug=true`, certificado QA Preview Only. Solo prueba controlada; no distribución.
- Servidor Linux V75.252 (run `50517663259`): ZIP `THEDEMIAN-V75.252-LINUX-SERVER.zip`, SHA-256 `bf744366983987c8d14b815fbbdd84edba2fe77e8287739867641c1f37ca4c97`; tar.gz interno SHA-256 `fbfd6f82a4a5ff73d8b119c6c4c9a199d203dfa0b59e5e186d62020d4cc8ba37`. Paquete generado por CI; no está desplegado.
- Run `50517663259`: job `project` success; `android-preview` seguía ejecutando QA nativa/Motorola al momento de registrar esto.