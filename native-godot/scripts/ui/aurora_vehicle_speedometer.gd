extends Control
## Mobile vehicle speed dial. The value is always sourced from the real
## VehicleBody3D speed_kmh() reading; no simulated battery/condition value.
const MAX_SPEED_KMH: float = 180.0
const ARC_START: float = PI * .75
const ARC_SWEEP: float = PI * 1.5
var speed_kmh: float = 0.0

func _ready() -> void:
    custom_minimum_size = Vector2(144, 144)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    queue_redraw()

func set_speed(value: float) -> void:
    speed_kmh = clampf(value, 0.0, MAX_SPEED_KMH) if is_finite(value) else 0.0
    queue_redraw()

func _draw() -> void:
    var center: Vector2 = size * .5
    var radius: float = minf(size.x, size.y) * .42
    draw_circle(center, radius + 10.0, Color(.015, .055, .075, .78))
    draw_arc(center, radius, ARC_START, ARC_START + ARC_SWEEP, 64,
        Color(.16, .30, .35, .95), 7.0, true)
    var fraction: float = clampf(speed_kmh / MAX_SPEED_KMH, 0.0, 1.0)
    if fraction > 0.0:
        draw_arc(center, radius, ARC_START,
            ARC_START + ARC_SWEEP * fraction, 64,
            Color(.20, .91, .91, .98), 7.0, true)
    for tick in range(11):
        var angle: float = ARC_START + ARC_SWEEP * float(tick) / 10.0
        var direction := Vector2(cos(angle), sin(angle))
        draw_line(center + direction * (radius - 12.0),
            center + direction * (radius - 3.0),
            Color(.72, .89, .91, .92), 2.0, true)
    var needle_angle: float = ARC_START + ARC_SWEEP * fraction
    var needle := Vector2(cos(needle_angle), sin(needle_angle))
    draw_line(center - needle * 5.0, center + needle * (radius - 19.0),
        Color(.97, .99, 1.0, .98), 3.0, true)
    draw_circle(center, 5.0, Color(.97, .99, 1.0, .98))
    var font: Font = ThemeDB.fallback_font
    if font != null:
        draw_string(font, Vector2(0.0, center.y + 8.0),
            str(roundi(speed_kmh)), HORIZONTAL_ALIGNMENT_CENTER,
            size.x, 27, Color(.98, .99, 1.0, 1.0))
        draw_string(font, Vector2(0.0, center.y + 29.0), "KM/H",
            HORIZONTAL_ALIGNMENT_CENTER, size.x, 10,
            Color(.74, .91, .93, .96))
