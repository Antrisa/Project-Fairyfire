extends RefCounted
## Use the Morrígan scene's elapsed time. Keep it running between dealer clips.
## Select one cached texture per draw. The original source rectangle still applies.
const SUFFIXES := ["", "_1", "_2", "_3", "_4"]
const BEATS := {1: 1, 6: 4, 12: 2, 17: 3}

static func strip_index(elapsed_ms: int) -> int:
    return int(BEATS.get(floori(maxi(0, elapsed_ms) / 1500.0) % 22, 0))

static func source_rect(elapsed_ms: int) -> Rect2i:
    var frame := floori(maxi(0, elapsed_ms) / 125.0) % 12
    return Rect2i((frame % 4) * 466, (frame >> 2) * 144, 466, 144)
