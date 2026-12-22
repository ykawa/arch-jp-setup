// オーロラ: 横に流れる光の帯を重ねる (shaderbg / Shadertoy 形式、arch-jp-setup オリジナル)
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    float t = iTime * 0.08;
    vec3 col = mix(vec3(0.0, 0.01, 0.04), vec3(0.01, 0.03, 0.08), uv.y);
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float x = uv.x * (1.5 + fi * 0.4) + t * (1.0 + fi * 0.3);
        float center = 0.55 + 0.15 * sin(x * 2.0 + fi) + 0.12 * (noise(vec2(x * 1.5, fi + t)) - 0.5);
        float d = uv.y - center;
        float band = exp(-d * d * 180.0) + 0.5 * exp(-max(d, 0.0) * 6.0) * step(0.0, d) * 0.15;
        float flicker = 0.6 + 0.4 * noise(vec2(uv.x * 30.0 + fi * 7.0, t * 6.0));
        vec3 tint = mix(vec3(0.1, 0.9, 0.5), vec3(0.4, 0.3, 0.9), fi / 3.0);
        col += tint * band * flicker * 0.45;
    }
    float star = step(0.9985, hash(floor(fragCoord * 0.5)));
    col += star * (0.5 + 0.5 * sin(iTime * 2.0 + hash(floor(fragCoord)) * 6.28)) * (1.0 - uv.y * 0.3) * 0.6;
    fragColor = vec4(col, 1.0);
}
