# Aurora V2 — recuperación e integración de recursos

Fecha: 2026-12-15. Rama basada exactamente en V75.252 (`1bbc8d9`).

## Verificación del paquete recibido

- ZIP raíz abierto y ocho paquetes internos extraídos conservando sus rutas.
- La auditoría incluida enumera 33 recursos: 31 GLB, 1 FBX y 1 ZIP; los 33 aparecen marcados como válidos por esa auditoría.
- Se extrajeron 47 archivos entre documentación, candidatos nuevos y recursos históricos bajo `previous/`.
- Se calculó SHA-256 para los 47 archivos. El manifiesto completo se conserva junto a la entrega de revisión del usuario; no se copian binarios al repositorio en esta fase.
- La validez de cabecera/estructura y el hash no prueban importación, compatibilidad de rig, rendimiento, colisiones ni derechos comerciales.

## Candidatos nuevos

| Recurso | Triángulos estimados | Animaciones | Skins | Tratamiento |
|---|---:|---:|---:|---|
| KRISS Vector | 4.359 | 0 | 0 | Importación aislada; integrar lógica después |
| Pistola animada | 12.207 | 4 | 1 | Validar rig/retarget |
| Pistola | 2.919 | 0 | 0 | Importación aislada |
| AK 9 mm | 5.104 | 0 | 0 | Importación aislada |
| Contenedores/barriles | 2.808 | 0 | 0 | Buen candidato de utilería tras validar colisiones |
| Robles | 14.475 | 0 | 0 | Probar instanciación/LOD |
| Árbol animado | 18.671 | 1 | 0 | Probar MorphBake |
| Nube | 57.460 | 0 | 0 | No usar directamente como nube de producción |
| Mapa base01 | 98.049 | 0 | 0 | Escena de validación; revisar rutas/colisiones |
| UMP | 869 | 0 | 0 | Review-only hasta aclarar marca/licencia |
| Chaqueta adidas | 5.924 | 0 | 0 | No riggeada (0 skins); marca visible |

## Bloqueos y precauciones

- Toyota Fortuner: 795.864 triángulos; BMW M4: 534.107. Requieren retopología/LOD, colisiones y conducción antes de uso.
- Pino: 312.932 triángulos; mapa Chicken: 343.608. Requieren optimización y validación de oclusión/colisiones.
- Los operadores FSB/SWAT tienen 1 skin y 66 joints según la auditoría; no asumir compatibilidad con Lila.
- Trajes negro y adidas: 0 skins; no son prendas riggeadas según los metadatos auditados.
- Cargador Magpul declara licencia Sketchfab Standard: excluir de distribución hasta confirmar permiso.
- FBX masculino y ZIP de camiones: licencia/contenido interno aún por revisar.
- No tocar Firebase, certificados, IDs, progresión ni las escenas BR activas en esta fase.

## Plan de integración seguro

1. Importar candidatos en escenas de prueba independientes, sin conectarlos al lobby ni a partidas activas.
2. Ejecutar importación headless con Godot 4.7.2; revisar errores, materiales, texturas, escala, orientación y colisiones.
3. Medir triángulos, superficies, memoria y draw calls en Android antes de promover.
4. Priorizar utilería y KRISS como recurso visual aislado. No declarar la KRISS jugable hasta conectar inventario, munición, recarga, daño, loot, HUD y pruebas.
5. Mantener mapas, personajes, vehículos y assets con licencia pendiente fuera de escenas activas.
6. Preservar originales y registrar hashes de cada optimización.

## Estado honesto

Este commit documenta recuperación y clasificación. No se ejecutó Godot, no se generó APK, no se modificaron escenas de juego y no se desplegó servidor. V75.252 permanece draft y sin merge. La integración runtime queda pendiente de ejecutar el motor y sus pruebas.
