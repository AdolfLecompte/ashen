#version 440

// The new wallpaper as water: a level that rises from the bottom edge (or falls
// from the top), a lively surface, a ripple that bends the picture where it is
// shallow and a thin line of foam. Calm at both ends, so nothing pops when the
// window comes down.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;   // 0 = all old, 1 = all new
    float dir;        // +1 the water comes up from the bottom, -1 down from the top
    float ratio;      // width / height of the screen
    vec4 lineColor;
};
layout(binding = 1) uniform sampler2D oldTex;
layout(binding = 2) uniform sampler2D newTex;

void main() {
    vec2 uv = qt_TexCoord0;
    float t = progress;
    // How far this pixel is from the edge the water comes from.
    float d = dir > 0.0 ? 1.0 - uv.y : uv.y;

    float calm = 1.0 - smoothstep(0.80, 1.0, t);
    float amp = 0.016 * calm * smoothstep(0.0, 0.10, t);
    float x = uv.x * ratio;
    float wave = sin(x * 7.0 + t * 10.0) * 0.55
               + sin(x * 15.0 - t * 14.0) * 0.30
               + sin(x * 31.0 + t * 22.0) * 0.15;
    // Past 1 so the last crest is also covered when it ends.
    float s = t * 1.07 + amp * wave;
    float below = s - d;                       // > 0 under the water

    // The ripple is strongest at the surface and fades with depth.
    float shallow = exp(-max(below, 0.0) * 16.0) * calm;
    vec2 off = vec2(sin(uv.y * 70.0 + t * 14.0), cos(x * 44.0 - t * 11.0)) * 0.0065;
    vec3 newC = texture(newTex, uv + off * shallow).rgb;
    // Just above the surface the old picture bends a little too, like a reflection.
    float near = exp(-max(-below, 0.0) * 45.0) * calm;
    vec3 oldC = texture(oldTex, uv + off * near * 0.6).rgb;

    float inWater = smoothstep(-0.003, 0.003, below);
    vec3 col = mix(oldC, newC, inWater);
    float foam = (1.0 - smoothstep(0.0, 0.009, abs(below))) * smoothstep(0.0, 0.05, t) * calm;
    col = mix(col, lineColor.rgb, foam * 0.6);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
