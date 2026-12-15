#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>

using namespace metal;

static float hash21(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static float valueNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);

    float a = hash21(i);
    float b = hash21(i + float2(1.0, 0.0));
    float c = hash21(i + float2(0.0, 1.0));
    float d = hash21(i + float2(1.0, 1.0));

    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

static float fbm(float2 p) {
    float val = 0.0;
    float amp = 0.52;
    for (int i = 0; i < 3; ++i) {
        val += amp * valueNoise(p);
        p = p * 2.07 + float2(13.1, 7.7);
        amp *= 0.48;
    }
    return val;
}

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
    float aspect = size.x / size.y;
    float slowT = clamp(time, 0.0, 120.0);
    float settle = 1.0 - exp(-slowT * 0.42);
    float progress = clamp(intensity * (0.38 + 0.62 * settle), 0.0, 1.0);

    // Subtle photosensitivity-safe projector gate flicker (<= 1.2 Hz, gentle amplitude)
    float gatePulse = 0.94 + 0.06 * sin(slowT * 5.2);

    // Organic domain-warped fBm field
    float2 q = float2(
        fbm(uv * 3.8 + float2(0.0, slowT * 0.10)),
        fbm(uv * 3.8 + float2(5.2, -slowT * 0.08))
    );
    float n = fbm(uv * 5.4 + q * 1.45 + float2(slowT * 0.05, 0.0));

    // Asymmetric burn origin (upper-right celluloid quadrant + small secondary lower-left blister)
    float2 p1 = float2((uv.x - 0.66) * aspect, uv.y - 0.52);
    float2 p2 = float2((uv.x - 0.22) * aspect, uv.y - 0.78);
    float d1 = length(p1) - (n - 0.5) * 0.28;
    float d2 = length(p2) * 1.38 - (n - 0.45) * 0.18;
    float field = min(d1, d2);

    float burnRadius = mix(0.05, 0.27, progress);
    float distFromRim = field - burnRadius;

    // Gentle emulsion heat-warp around the melting boundary
    float warpZone = exp(-pow(distFromRim / 0.065, 2.0));
    float2 warpOffset = float2(q.x - 0.5, q.y - 0.5) * (warpZone * 9.0);
    float2 samplePos = clamp(position + warpOffset, float2(0.0), size - float2(1.0));
    half4 base = layer.sample(samplePos);

    // Multi-zone physical celluloid degradation
    float blisterMask = 1.0 - smoothstep(0.015, 0.11, distFromRim);
    float charMask = 1.0 - smoothstep(-0.01, 0.035, distFromRim);
    float moltenRim = exp(-pow(distFromRim / 0.016, 2.0));
    float gateWhiteCore = 1.0 - smoothstep(-0.12, -0.025, distFromRim);

    half3 amberScorch = half3(0.42, 0.14, 0.06);
    half3 charBrown = half3(0.06, 0.035, 0.03);
    half3 emberOrange = half3(0.92, 0.34, 0.10) * half(gatePulse);
    half3 gateOverexposed = half3(0.96, 0.91, 0.80) * half(gatePulse);

    half3 rgb = base.rgb;
    rgb = mix(rgb, rgb * half3(0.82, 0.58, 0.45) + amberScorch * 0.35h, half(blisterMask * 0.75));
    rgb = mix(rgb, charBrown, half(charMask * 0.88));
    rgb += emberOrange * half(moltenRim * 0.78);
    rgb = mix(rgb, gateOverexposed, half(gateWhiteCore * 0.72));

    // Edge emulsion vignette
    float edgeDist = length((uv - 0.5) * float2(aspect, 1.0));
    float vignette = smoothstep(0.42, 0.95, edgeDist) * 0.34 * progress;
    rgb = mix(rgb, half3(0.14, 0.03, 0.02), half(vignette));

    return half4(rgb, base.a);
}

[[ stitchable ]] half4 filmGrain(
    float2 position,
    half4 color,
    float2 size,
    float seed,
    float strength
) {
    if (color.a <= 0.001) {
        return color;
    }
    float n = hash21(floor(position * 0.75) + float2(seed * 17.3, seed * 31.7)) - 0.5;
    float2 uv = size.x > 1.0 && size.y > 1.0 ? position / size : float2(0.5);
    float vig = smoothstep(0.35, 0.95, length(uv - 0.5));
    half3 grained = clamp(color.rgb + half(n * strength) - half3(vig * 0.045), half3(0.0), half3(1.0));
    return half4(grained, color.a);
}

[[ stitchable ]] half4 goldFoilShimmer(
    float2 position,
    half4 color,
    float2 size,
    float tiltX,
    float tiltY,
    float time
) {
    if (color.a <= 0.01 || size.x <= 1.0 || size.y <= 1.0) {
        return color;
    }
    float2 uv = position / size;
    float sweepCenter = fract(0.25 + tiltX * 0.35 + tiltY * 0.22 + time * 0.06);
    float diag = uv.x * 0.65 + uv.y * 0.35;
    float dist = abs(diag - sweepCenter);
    dist = min(dist, 1.0 - dist);
    float band = exp(-pow(dist / 0.085, 2.0));
    half3 warmGoldSpec = half3(1.0, 0.92, 0.68);
    half3 lit = mix(color.rgb, warmGoldSpec, half(band * 0.48));
    return half4(clamp(lit, half3(0.0), half3(1.0)), color.a);
}
