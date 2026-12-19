extends SceneTree
const GUARD = preload("res://scripts/network/online_input_guard.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var bucket: Dictionary = GUARD.create_bucket(1000)
    for _i in range(GUARD.BURST_CAPACITY):
        if not GUARD.consume(bucket, 1000):
            push_error("Initial burst was rejected before capacity")
            quit(1)
            return
    if GUARD.consume(bucket, 1000):
        push_error("Token bucket accepted beyond its burst capacity")
        quit(1)
        return
    if not GUARD.consume(bucket, 1034):
        push_error("Expected one token after 34 ms refill")
        quit(1)
        return
    var remaining: float = float(bucket.tokens)
    if GUARD.consume(bucket, 900):
        push_error("Clock rollback minted a token")
        quit(1)
        return
    if not is_equal_approx(float(bucket.tokens), remaining):
        push_error("Clock rollback changed the token balance")
        quit(1)
        return
    for _i in range(GUARD.BURST_CAPACITY):
        if not GUARD.consume(bucket, 2000):
            push_error("One-second refill failed to restore burst capacity")
            quit(1)
            return
    if GUARD.consume(bucket, 2000):
        push_error("Full refill exceeded burst capacity")
        quit(1)
        return
    for i in range(20):
        if not GUARD.consume(bucket, 2050 + i * 50):
            push_error("Normal 20 Hz mobile steering was rate-limited")
            quit(1)
            return
    if int(bucket.dropped) < 3:
        push_error("Rate-limit rejection counter did not record rejected packets")
        quit(1)
        return
    print("V75254_INPUT_RATE_GUARD PASS burst=18 refill=30pps mobile=20Hz")
    quit(0)
