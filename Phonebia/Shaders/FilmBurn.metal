#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>

using namespace metal;

[[ stitchable ]] half4 filmBurn(
    float2 position,
    SwiftUI::Layer layer,
    float2 size,
    float time,
    float intensity
) {
    if (size.x <= 1.0 || size.y <= 1.0 || intensity <= 0.001) {
        return layer.sample(position);
    }

    float2 uv = position / size;
    float2 center = float2(0.5, 0.44);
    float aspect = size.x / size.y;
    float2 delta = float2((uv.x - center.x) * aspect, uv.y - center.y);

    // Slow organic celluloid bubble oscillation (<= 0.25 Hz, photosensitivity-safe)
    float angle = atan2(delta.y, delta.x);
    float slowT = clamp(time, 0.0, 120.0);
    float wobble = 0.045 * sin(angle * 5.0 + slowT * 0.9)
                 + 0.030 * cos(angle * 9.0 - slowT * 1.15)
                 + 0.020 * sin((uv.x + uv.y) * 18.0 + slowT * 0.7);

    float dist = length(delta) + wobble;
    float progress = clamp(intensity * (0.45 + 0.55 * (1.0 - exp(-slowT * 0.35))), 0.0, 1.0);
    float burnRadius = mix(0.08, 0.31, progress);

    // Subtle heat-blister distortion around the molten rim
    float rimBand = exp(-pow((dist - burnRadius) / 0.065, 2.0));
    float2 offset = float2(
        sin(uv.y * 40.0 + slowT * 1.2),
        cos(uv.x * 40.0 - slowT * 1.0)
    ) * (rimBand * 6.5);

    float2 samplePos = clamp(position + offset, float2(0.0), size - float2(1.0));
    half4 base = layer.sample(samplePos);

    // Charred hole core
    float holeMask = 1.0 - smoothstep(burnRadius - 0.025, burnRadius + 0.012, dist);
    // Glowing amber/crimson rim
    float emberMask = smoothstep(burnRadius - 0.02, burnRadius + 0.01, dist)
                    * (1.0 - smoothstep(burnRadius + 0.01, burnRadius + 0.09, dist));

    half3 emberColor = mix(half3(0.86, 0.15, 0.15), half3(0.96, 0.62, 0.07), half(rimBand));
    half3 charredColor = half3(0.04, 0.03, 0.03);

    half3 blended = mix(base.rgb, base.rgb * half3(0.95, 0.75, 0.60) + emberColor * 0.85h, half(emberMask * 0.92));
    blended = mix(blended, charredColor, half(holeMask * 0.94));

    // Gentle edge vignette scorch
    float edgeDist = length((uv - 0.5) * float2(aspect, 1.0));
    float vignette = smoothstep(0.45, 0.92, edgeDist) * 0.38 * progress;
    blended = mix(blended, half3(0.18, 0.04, 0.02), half(vignette));

    return half4(blended, base.a);
}
