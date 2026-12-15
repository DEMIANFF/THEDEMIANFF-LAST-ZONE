extends SceneTree
## V2 armory regression: stable save slots, family filters, reserve pools and
## optional-model gates. Missing private GLBs are reported, never fabricated.
const CATALOG = preload("res://scripts/combat/aurora_weapon_catalog.gd")
const FAMILIES = preload("res://scripts/combat/aurora_weapon_families.gd")

var failed := false
var installed_optional := 0
var missing_optional := 0


func _initialize() -> void:
    call_deferred("_verify")


func _check(condition: bool, message: String) -> void:
    if not condition:
        failed = true
        push_error("V2_ARMORY_QA: " + message)


func _verify() -> void:
    # Save-game compatibility: never reorder these original identifiers.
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
        _check(not pickup.is_empty(), "missing pickup id at slot " + str(slot))
        _check(not pickup_ids.has(pickup), "duplicate pickup id: " + pickup)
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

        var asset_path := str(entry.get("asset", ""))
        if asset_path.is_empty():
            continue
        if ResourceLoader.exists(asset_path):
            var loaded: Resource = load(asset_path)
            _check(loaded is PackedScene,
                "installed asset is not a PackedScene: " + asset_path)
            installed_optional += 1
        else:
            missing_optional += 1

    # Existing ammo pools remain shared only where intended.
    _check(CATALOG.reserve_slot(CATALOG.SCAR) == CATALOG.AR,
        "SCAR no longer shares the AR reserve")
    _check(CATALOG.reserve_slot(CATALOG.KRISS) == CATALOG.MP40,
        "KRISS no longer shares the SMG reserve")
    _check(CATALOG.reserve_slot(CATALOG.P90) == CATALOG.MP40,
        "P90 reserve mapping changed")
    _check(CATALOG.reserve_slot(CATALOG.MP5) == CATALOG.MP40,
        "MP5 reserve mapping changed")
    _check(CATALOG.reserve_slot(CATALOG.VSS) == CATALOG.AR,
        "VSS reserve mapping changed")
    _check(CATALOG.reserve_slot(CATALOG.SNIPER) == CATALOG.AWM,
        "sniper reserve mapping changed")
    _check(CATALOG.pickup_slot("weapon_not_real") == -1,
        "unknown pickup id was accepted")

    # Family filters must return persistent catalog IDs, not row indexes.
    for family in range(FAMILIES.ALL, FAMILIES.LABELS.size()):
        var slots: Array[int] = FAMILIES.slots_for_family(family)
        for slot in slots:
            _check(FAMILIES.family_for_slot(slot) == family,
                "family filter returned a foreign slot")
        if not slots.is_empty():
            _check(FAMILIES.selected_slot_for_family(family, slots[0]) == slots[0],
                "selection did not preserve the active slot")

    if not failed:
        print("V2_ARMORY_QA PASS catalog=13 stable_slots=5 family_filters=8 ",
            "optional_assets_installed=", installed_optional,
            "optional_assets_absent=", missing_optional)
    quit(1 if failed else 0)
