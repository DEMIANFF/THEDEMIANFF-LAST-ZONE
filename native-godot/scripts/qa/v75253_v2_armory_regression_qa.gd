extends SceneTree
## Regression for stable IDs, fallback path resolution and measured V2 KRISS grip.
## Synthetic bounds validate calibration math; only an imported GLB can validate rendering.
const CATALOG = preload("res://scripts/combat/aurora_weapon_catalog.gd")
const FAMILIES = preload("res://scripts/combat/aurora_weapon_families.gd")
const VISUALS = preload("res://scripts/combat/weapon_visuals.gd")

var failed := false
var installed_optional := 0
var missing_optional := 0


func _initialize() -> void:
    call_deferred("_verify")


func _check(condition: bool, message: String) -> void:
    if not condition:
        failed = true
        push_error("V2_ARMORY_QA: " + message)


func _add_box(parent: Node3D, node_name: String, size: Vector3,
        center: Vector3) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    item.name = node_name
    var box := BoxMesh.new()
    box.size = size
    item.mesh = box
    item.position = center
    parent.add_child(item)
    return item


func _holder_local_bounds(holder: Node3D, visual: Node3D) -> Vector3:
    var low := Vector3(INF, INF, INF)
    var high := Vector3(-INF, -INF, -INF)
    var count := 0
    for child in visual.find_children("*", "MeshInstance3D", true, false):
        var part := child as MeshInstance3D
        if part.mesh == null:
            continue
        count += 1
        var box := part.get_aabb()
        for corner in range(8):
            var point := holder.to_local(part.to_global(box.get_endpoint(corner)))
            low = low.min(point)
            high = high.max(point)
    if count == 0 or not low.is_finite() or not high.is_finite():
        return Vector3.ZERO
    return high - low


func _test_kriss_calibration() -> void:
    var holder := Node3D.new()
    holder.name = "V2KRISSCalibrationFixture"
    root.add_child(holder)
    var visual := Node3D.new()
    visual.name = "AuroraV2KRISS"
    holder.add_child(visual)

    # Source-space X is the barrel axis. These centres and bounds were
    # measured from the three named grip/support/muzzle parts in the V2 GLB.
    _add_box(visual, "ReceiverFixture", Vector3(104.7811, 38.0402, 8.6755),
        Vector3(0.0, -0.001, -0.063))
    var grip_center := Vector3(11.5, -4.845, -1.44)
    _add_box(visual, "HandlePadding_Low_mat_KrissVector_0",
        Vector3(9.06, 13.73, 3.46), grip_center)
    var foregrip_center := Vector3(-39.95, -8.38, -1.415)
    _add_box(visual, "Foregrip_Low_mat_KrissVector_0",
        Vector3(6.86, 14.02, 5.07), foregrip_center)
    var muzzle_center := Vector3(-49.325, 3.55, -1.42)
    _add_box(visual, "Muzzle_Low_mat_KrissVector_0",
        Vector3(6.13, 3.12, 3.10), muzzle_center)
    var grip_probe := Node3D.new()
    grip_probe.name = "GripProbe"
    grip_probe.position = grip_center
    visual.add_child(grip_probe)

    VISUALS.calibrate_expansion(visual, CATALOG.KRISS)
    var dimensions := _holder_local_bounds(holder, visual)
    var length := maxf(dimensions.x, maxf(dimensions.y, dimensions.z))
    var grip_after := holder.to_local(grip_probe.global_position)
    var support := visual.get_node_or_null("SupportGrip") as Node3D
    var muzzle := visual.get_node_or_null("Muzzle") as Node3D
    _check(visual.visible, "calibration hid the valid V2 model")
    _check(absf(length - 0.76) < 0.025,
        "V2 KRISS must normalize to 0.76m, got " + str(length))
    _check(grip_after.length() < 0.002,
        "measured pistol grip did not land at the right-hand origin: " + str(grip_after))
    _check(support != null and muzzle != null,
        "calibration did not create both left-hand and projectile anchors")
    if support != null and muzzle != null:
        var support_local := holder.to_local(support.global_position)
        var muzzle_local := holder.to_local(muzzle.global_position)
        _check(support_local.z < -0.10,
            "foregrip anchor is not forward of the hand")
        _check(muzzle_local.z < support_local.z,
            "muzzle marker is not ahead of support hand")
    holder.queue_free()


func _verify() -> void:
    # Save-game compatibility: never reorder the five historical IDs.
    _check(CATALOG.AR == 0 and CATALOG.AWM == 1 and CATALOG.SCAR == 2
        and CATALOG.MP40 == 3 and CATALOG.KRISS == 4,
        "the five historical weapon slots changed")
    _check(CATALOG.ENTRIES.size() == 13, "expected 13 catalog entries")
    _check(FAMILIES.FAMILIES_BY_SLOT.size() == CATALOG.ENTRIES.size(),
        "family map and catalog have different lengths")

    var expected_families: Array[int] = [
        FAMILIES.ASSAULT, FAMILIES.SNIPER, FAMILIES.ASSAULT,
        FAMILIES.SMG, FAMILIES.SMG, FAMILIES.ASSAULT, FAMILIES.SMG,
        FAMILIES.MARKSMAN, FAMILIES.SMG, FAMILIES.SHOTGUN,
        FAMILIES.PISTOL, FAMILIES.MELEE, FAMILIES.SNIPER
    ]
    var pickup_ids: Array[String] = []
    for slot in range(CATALOG.ENTRIES.size()):
        var entry: Dictionary = CATALOG.ENTRIES[slot]
        var pickup := str(entry.get("pickup", ""))
        if slot in [CATALOG.AR, CATALOG.AWM]:
            _check(pickup.is_empty(),
                "starting weapons must not become loot pickup IDs")
        else:
            _check(not pickup.is_empty(), "missing pickup ID at slot " + str(slot))
            _check(not pickup_ids.has(pickup), "duplicate pickup ID: " + pickup)
            pickup_ids.append(pickup)
            _check(CATALOG.pickup_slot(pickup) == slot,
                "pickup lookup mismatch: " + pickup)
        _check(FAMILIES.family_for_slot(slot) == expected_families[slot],
            "wrong armory family at slot " + str(slot))
        _check(int(entry.get("capacity", 0)) > 0
            and float(entry.get("reload", 0.0)) > 0.0
            and float(entry.get("cadence", 0.0)) > 0.0
            and float(entry.get("damage", 0.0)) > 0.0,
            "invalid combat parameters: " + str(entry.get("short", slot)))

        var resolved := CATALOG.available_asset_path(slot)
        if not resolved.is_empty():
            var loaded: Resource = load(resolved)
            _check(loaded is PackedScene,
                "resolved model is not a PackedScene: " + resolved)
            installed_optional += 1
        elif not CATALOG.asset_candidates(slot).is_empty():
            missing_optional += 1

    var kriss_candidates := CATALOG.asset_candidates(CATALOG.KRISS)
    _check(kriss_candidates.size() >= 2
        and kriss_candidates[0] == "res://assets/weapons/aurora_v3/aurora_kriss.glb"
        and kriss_candidates[1] == VISUALS.KRISS_V2_MOBILE_PATH,
        "KRISS primary or optional V2 fallback path changed")
    _check(CATALOG.available_asset_path(CATALOG.KRISS) == ""
        or CATALOG.available_asset_path(CATALOG.KRISS) in kriss_candidates,
        "KRISS resolved path is outside the approved candidate list")

    # Historical and newly declared reserve pools.
    _check(CATALOG.reserve_slot(CATALOG.SCAR) == CATALOG.AR,
        "SCAR reserve mapping changed")
    _check(CATALOG.reserve_slot(CATALOG.KRISS) == CATALOG.MP40,
        "KRISS reserve mapping changed")
    _check(CATALOG.reserve_slot(CATALOG.P90) == CATALOG.MP40,
        "P90 reserve mapping changed")
    _check(CATALOG.reserve_slot(CATALOG.MP5) == CATALOG.MP40,
        "MP5 reserve mapping changed")
    _check(CATALOG.reserve_slot(CATALOG.VSS) == CATALOG.AR,
        "VSS reserve mapping changed")
    _check(CATALOG.reserve_slot(CATALOG.SNIPER) == CATALOG.AWM,
        "sniper reserve mapping changed")
    _check(CATALOG.pickup_slot("weapon_not_real") == -1,
        "unknown pickup ID was accepted")

    # Filter rows must remain catalog slots, never list-row indexes.
    for family in range(FAMILIES.ALL, FAMILIES.LABELS.size()):
        var slots: Array[int] = FAMILIES.slots_for_family(family)
        for slot in slots:
            if family != FAMILIES.ALL:
                _check(FAMILIES.family_for_slot(slot) == family,
                    "family filter returned a foreign slot")
        if not slots.is_empty():
            _check(FAMILIES.selected_slot_for_family(family, slots[0]) == slots[0],
                "selection did not preserve the active slot")

    _test_kriss_calibration()
    if not failed:
        print("V2_ARMORY_QA PASS catalog=13 stable_slots=5 families=8 ",
            "fallback_paths=1 measured_KRISS_grip=1 geometry_fixture=1 ",
            "assets_installed=", installed_optional,
            "assets_missing=", missing_optional)
    quit(1 if failed else 0)
