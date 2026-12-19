# Aurora V2 optional armory models

## P90 original

**Modular P90 Tactical** — doomsentinel.
Source: https://sketchfab.com/3d-models/modular-p90-tactical-080897fc0366455884b1a916684313fe
License: Creative Commons Attribution 4.0, https://creativecommons.org/licenses/by/4.0/

The original delivered by the user is pinned by SHA-256 in
`tools/build_p90_mobile.py`. Its embedded author, source and license match the
creator's published model listing, checked on 2026-11-25.

Changes: embedded textures resized to at most 512 pixels; redundant blending
removed only when alpha is entirely opaque. Geometry, UVs and materials retain
the original model. The GLB has no original animation clips. Operator movement,
reload and equip actions use Lila's existing derived animation system.

## KRISS Vector SMG — recovered Aurora V2

**Model author:** Ngakau Blake (Punch-Kat)
**Original source:** https://sketchfab.com/3d-models/kriss-vector-smg-1454b627e1bc4b50a87b2665ac41244e
**Declared license:** Creative Commons Attribution 4.0 (CC BY 4.0)
**Original GLB SHA-256:** `e8e5d75243a36936250b400593484bc4bbd550ae4925218fc83d6cb0e6aa2287`

The project fallback path is
`assets/weapons/aurora_v2_optional/aurora_kriss_v2_mobile.glb`.
Build the mobile derivative from the exact recovered source with:

```bash
python3 tools/build_kriss_mobile.py \
  /path/to/kriss_vector_smg.glb \
  assets/weapons/aurora_v2_optional/aurora_kriss_v2_mobile.glb
```

The derivative keeps the original mesh data, node hierarchy, geometry/accessors,
and material assignments. Embedded textures are reduced to a maximum 512×512;
opaque blending is removed only for textures proven fully opaque. The inspected
source has 51 meshes, 4,359 triangles, four embedded textures, no skin and no
animation clips. The reduced file therefore remains a static weapon model;
Lila's existing procedural hand/weapon animation system supplies gameplay
movement. No source animation or rig is claimed.

Runtime integration is conditional: the original catalog path remains primary,
and this V2 file is the fallback if the primary asset is absent or cannot load
as a Godot PackedScene. Its source grip, foregrip and muzzle meshes are used to
derive the right-hand, support-hand and projectile anchors; no unidentified
receiver/sight mesh is animated as a magazine.

The original source is attributed under its declared CC BY 4.0 terms; retain
this attribution when redistributing the derivative. This README and the
integrity-pinned builder do not constitute independent legal review or
physical-device acceptance.

## Other optional models

HK416 and VSS retain their historical optional paths. This folder does not
pretend those two models have been installed or approved for distribution.


### Binary recovery verified — 19 Dec 2026

The original user-supplied Aurora V2 archive was recovered from the Library and the exact mobile derivative was rebuilt using the pinned builder.

- Original GLB: 10,047,380 bytes; SHA-256 `e8e5d75243a36936250b400593484bc4bbd550ae4925218fc83d6cb0e6aa2287`.
- Mobile GLB: 1,249,300 bytes; SHA-256 `5118e82e9b03f341a6d2d78f10a4a9d96dffdafd42f94439f4ab17afde9d09df`.
- Rebuild report: 51 meshes, 4,359 triangles, 4 embedded textures, maximum texture dimension 512 px, no skin, no animation clips.
- A second rebuild produced a byte-identical file with the same SHA-256.

The binary is packaged for installation at the fallback path above, but it is **not yet committed in this repository checkout**. The actual GLB import, Godot visual inspection, Android armeria/training/pickup/equipped checks and physical Motorola validation remain open. Do not mark the weapon fully accepted until those steps pass.
