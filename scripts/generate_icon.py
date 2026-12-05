#!/usr/bin/env python3
"""Generates a 1024x1024 RGBA PNG app icon for Phonebia using pure Python stdlib."""

import math
import os
import struct
import zlib

WIDTH = 1024
HEIGHT = 1024


def clamp(v: float, lo: float = 0.0, hi: float = 255.0) -> int:
    return int(max(lo, min(hi, round(v))))


def blend(bg: tuple[float, float, float], fg: tuple[float, float, float], alpha: float) -> tuple[float, float, float]:
    a = max(0.0, min(1.0, alpha))
    return (
        bg[0] * (1.0 - a) + fg[0] * a,
        bg[1] * (1.0 - a) + fg[1] * a,
        bg[2] * (1.0 - a) + fg[2] * a,
    )


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    if edge1 == edge0:
        return 0.0
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def make_chunk(chunk_type: bytes, data: bytes) -> bytes:
    chunk = chunk_type + data
    crc = zlib.crc32(chunk) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + chunk + struct.pack(">I", crc)


def render_icon(output_path: str) -> None:
    cx = WIDTH / 2.0
    cy = HEIGHT / 2.0

    bg_top = (18.0, 20.0, 24.0)       # #121418
    bg_bottom = (10.0, 11.0, 13.0)    # #0A0B0D
    bezel_color = (42.0, 46.0, 54.0)  # #2A2E36
    tick_dim = (92.0, 98.0, 110.0)    # #5C626E
    tick_bright = (210.0, 214.0, 220.0)
    orange = (255.0, 59.0, 29.0)      # #FF3B1D Signal Orange
    orange_glow = (255.0, 92.0, 54.0)
    core_dark = (20.0, 22.0, 26.0)
    white = (242.0, 241.0, 236.0)     # #F2F1EC Alabaster

    rows = bytearray()
    for y in range(HEIGHT):
        rows.append(0)  # PNG filter type 0 (None)
        ty = y / (HEIGHT - 1)
        base_r = bg_top[0] * (1.0 - ty) + bg_bottom[0] * ty
        base_g = bg_top[1] * (1.0 - ty) + bg_bottom[1] * ty
        base_b = bg_top[2] * (1.0 - ty) + bg_bottom[2] * ty

        dy = y - cy
        for x in range(WIDTH):
            dx = x - cx
            dist = math.hypot(dx, dy)
            angle = math.atan2(dy, dx)  # -pi..pi

            color = (base_r, base_g, base_b)

            # Subtle radial vignette + studio lighting at center
            glow = math.exp(-(dist * dist) / (2.0 * 320.0 * 320.0))
            color = blend(color, orange, glow * 0.14)

            # Outer recessed chassis circle (r = 415)
            outer_ring = 1.0 - smoothstep(0.0, 2.2, abs(dist - 415.0) - 2.0)
            color = blend(color, bezel_color, outer_ring * 0.9)

            # Inner subtle dial track (r = 355)
            track_ring = 1.0 - smoothstep(0.0, 1.8, abs(dist - 355.0) - 1.2)
            color = blend(color, bezel_color, track_ring * 0.65)

            # 60 precision vernier ticks around r = 368..395
            tick_angle_step = (2.0 * math.pi) / 60.0
            nearest_idx = round(angle / tick_angle_step)
            delta_a = abs(angle - nearest_idx * tick_angle_step)
            arc_dist = delta_a * dist
            is_major = (nearest_idx % 5 == 0)
            r_in = 362.0 if is_major else 374.0
            r_out = 396.0
            half_w = 3.2 if is_major else 1.7
            if r_in - 2.0 <= dist <= r_out + 2.0 and arc_dist <= half_w + 2.0:
                radial_a = smoothstep(r_in - 1.5, r_in + 0.5, dist) * (1.0 - smoothstep(r_out - 0.5, r_out + 1.5, dist))
                tang_a = 1.0 - smoothstep(half_w - 0.8, half_w + 1.2, arc_dist)
                t_col = tick_bright if is_major else tick_dim
                color = blend(color, t_col, radial_a * tang_a * (0.9 if is_major else 0.7))

            # Main Signal-Orange Alert Ring (r = 250, thickness = 46)
            ring_alpha = 1.0 - smoothstep(22.0, 24.5, abs(dist - 250.0))
            if ring_alpha > 0.0:
                # Subtle top-left metallic highlight on the orange ring
                highlight = max(0.0, math.cos(angle + 2.35)) * 0.25
                ring_col = blend(orange, orange_glow, highlight)
                color = blend(color, ring_col, ring_alpha)

            # Inner obsidian recessed disk (r <= 198)
            inner_disk = 1.0 - smoothstep(197.0, 199.5, dist)
            if inner_disk > 0.0:
                color = blend(color, core_dark, inner_disk)

            # Precision hairline inside inner disk (r = 175)
            hairline = 1.0 - smoothstep(0.0, 1.5, abs(dist - 175.0) - 0.8)
            color = blend(color, bezel_color, hairline * 0.8)

            # Central stylized exclamation / lock-bar monolith
            # Upper vertical bar: x in [-16, 16], y in [cy-110, cy+15]
            bar_x = abs(dx)
            if bar_x <= 18.0 and -112.0 <= dy <= 18.0:
                bx = 1.0 - smoothstep(14.5, 17.5, bar_x)
                by = smoothstep(-110.0, -106.0, dy) * (1.0 - smoothstep(14.0, 18.0, dy))
                color = blend(color, white, bx * by)

            # Lower circular LED dot: centered at (cx, cy + 72), radius 18
            dot_dist = math.hypot(dx, dy - 72.0)
            dot_alpha = 1.0 - smoothstep(16.5, 19.0, dot_dist)
            if dot_alpha > 0.0:
                color = blend(color, orange, dot_alpha)

            # Outer subtle specular border at top-right corner indicator dot (r=12 at r=310, -45deg)
            led_x = cx + 220.0
            led_y = cy - 220.0
            led_d = math.hypot(x - led_x, y - led_y)
            led_glow = math.exp(-(led_d * led_d) / (2.0 * 18.0 * 18.0))
            color = blend(color, orange_glow, led_glow * 0.35)
            led_core = 1.0 - smoothstep(8.5, 10.5, led_d)
            color = blend(color, orange, led_core)

            rows.append(clamp(color[0]))
            rows.append(clamp(color[1]))
            rows.append(clamp(color[2]))
            rows.append(255)

    ihdr = struct.pack(">IIBBBBB", WIDTH, HEIGHT, 8, 6, 0, 0, 0)  # 8-bit RGBA
    idat = zlib.compress(bytes(rows), level=6)

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(make_chunk(b"IHDR", ihdr))
        f.write(make_chunk(b"IDAT", idat))
        f.write(make_chunk(b"IEND", b""))

    print(f"Generated {WIDTH}x{HEIGHT} RGBA PNG -> {output_path} ({os.path.getsize(output_path)} bytes)")


if __name__ == "__main__":
    script_dir = os.path.dirname(os.path.abspath(__file__))
    repo_root = os.path.dirname(script_dir)
    out = os.path.join(
        repo_root,
        "Phonebia",
        "Resources",
        "Assets.xcassets",
        "AppIcon.appiconset",
        "AppIcon.png",
    )
    render_icon(out)
