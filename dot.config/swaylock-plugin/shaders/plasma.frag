// 暗めのプラズマ: 重ねた正弦波を Nord 系の色へ割り当てる (shaderbg / Shadertoy 形式、arch-jp-setup オリジナル)
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = (fragCoord - 0.5 * iResolution.xy) / iResolution.y;
    float t = iTime * 0.25;
    float v = sin(uv.x * 3.0 + t);
    v += sin((uv.y * 3.0 + t) * 0.7);
    v += sin((uv.x + uv.y) * 2.5 + t * 1.3);
    v += sin(length(uv + vec2(sin(t * 0.5), cos(t * 0.4))) * 6.0 - t);
    v *= 0.25;
    vec3 a = vec3(0.18, 0.20, 0.25);
    vec3 b = vec3(0.37, 0.51, 0.67);
    vec3 c = vec3(0.53, 0.75, 0.82);
    vec3 col = mix(a, b, smoothstep(-0.6, 0.2, v));
    col = mix(col, c, smoothstep(0.3, 0.9, v));
    col *= 0.55 * (1.0 - 0.35 * dot(uv, uv));
    fragColor = vec4(col, 1.0);
}
