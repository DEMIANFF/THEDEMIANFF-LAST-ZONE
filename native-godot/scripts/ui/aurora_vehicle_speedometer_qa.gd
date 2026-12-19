extends SceneTree
const SPEEDOMETER = preload("res://scripts/ui/aurora_vehicle_speedometer.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var gauge: Control = SPEEDOMETER.new()
    root.add_child(gauge)
    gauge.call("set_speed", 115.0)
    if not is_equal_approx(float(gauge.get("speed_kmh")), 115.0):
        push_error("Speedometer did not preserve the real vehicle speed")
        quit(1)
        return
    gauge.call("set_speed", 500.0)
    if not is_equal_approx(float(gauge.get("speed_kmh")), SPEEDOMETER.MAX_SPEED_KMH):
        push_error("Speedometer did not clamp its visible range")
        quit(1)
        return
    gauge.call("set_speed", -20.0)
    if not is_equal_approx(float(gauge.get("speed_kmh")), 0.0):
        push_error("Speedometer displayed a negative speed")
        quit(1)
        return
    gauge.call("set_speed", INF)
    if not is_equal_approx(float(gauge.get("speed_kmh")), 0.0):
        push_error("Speedometer accepted a non-finite speed")
        quit(1)
        return
    print("V75254_VEHICLE_SPEEDOMETER PASS real_speed=115 range=0-180")
    quit(0)
