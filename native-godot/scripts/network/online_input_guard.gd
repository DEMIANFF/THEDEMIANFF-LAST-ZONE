extends RefCounted
## Bounded token bucket for client steering RPCs.
## Supports a short burst, then limits sustained accepted updates per peer.
const BURST_CAPACITY: int = 18
const REFILL_PER_SECOND: float = 30.0

static func create_bucket(now_ms: int) -> Dictionary:
    return {
        "tokens": float(BURST_CAPACITY),
        "updated_ms": now_ms,
        "dropped": 0
    }

static func consume(bucket: Dictionary, now_ms: int) -> bool:
    var previous_ms: int = int(bucket.get("updated_ms", now_ms))
    var monotonic_now: int = maxi(previous_ms, now_ms)
    var elapsed_ms: int = monotonic_now - previous_ms
    var tokens: float = float(bucket.get("tokens", BURST_CAPACITY))
    tokens = minf(float(BURST_CAPACITY),
        tokens + float(elapsed_ms) * REFILL_PER_SECOND / 1000.0)
    bucket["updated_ms"] = monotonic_now
    if tokens < 1.0:
        bucket["tokens"] = tokens
        bucket["dropped"] = int(bucket.get("dropped", 0)) + 1
        return false
    bucket["tokens"] = tokens - 1.0
    return true
