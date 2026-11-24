#version 440

// The new wallpaper spreading over the old one in organic patches. The patches
// grow from wherever the noise is lowest, and a thin outline of the new picture
// runs just ahead of their edge, so the shape shows before the colour does.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;   // 0 = all old, 1 = all new
    float seed;       // moves the patches, so no two changes look alike
    float ratio;      // width / height of the screen
    vec2 texel;       // one pixel in texture coordinates
    vec4 lineColor;
};
layout(binding = 1) uniform sampler2D oldTex;
layout(binding = 2) uniform sampler2D newTex;

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 5; i++) { v += a * vnoise(p); p = p * 2.03 + 17.0; a *= 0.5; }
    return v / 0.96875;
}
float luma(vec2 uv) { return dot(texture(newTex, uv).rgb, vec3(0.299, 0.587, 0.114)); }

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 oldC = texture(oldTex, uv);
    vec4 newC = texture(newTex, uv);

    // 0..1 field with a few wide basins; the threshold climbs through it.
    float m = fbm(vec2(uv.x * ratio, uv.y) * 2.6 + seed);
    m = clamp((m - 0.12) / 0.76, 0.0, 1.0);
    float p = progress * 1.18;
    float fill = 1.0 - smoothstep(p - 0.035, p, m);

    // Edges of the new picture, wherever the front is about to reach.
    // Taken over a few pixels so the grain of a painted picture does not draw as scribbles.
    vec2 k = texel * 3.0;
    float dx = luma(uv + vec2(k.x, 0.0)) - luma(uv - vec2(k.x, 0.0));
    float dy = luma(uv + vec2(0.0, k.y)) - luma(uv - vec2(0.0, k.y));
    float edge = smoothstep(0.10, 0.26, length(vec2(dx, dy)));
    float ahead = (1.0 - smoothstep(p + 0.07, p + 0.12, m)) * (1.0 - fill);

    vec3 col = mix(oldC.rgb, newC.rgb, fill);
    col = mix(col, lineColor.rgb, edge * ahead * 0.85);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
