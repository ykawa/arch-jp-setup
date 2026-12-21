// 光の輪のトンネル: 極座標で奥へ進む同心円を描く (shaderbg / Shadertoy 形式、arch-jp-setup オリジナル)
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = (fragCoord - 0.5 * iResolution.xy) / iResolution.y;
    uv += 0.05 * vec2(sin(iTime * 0.3), cos(iTime * 0.23));
    float r = length(uv) + 1e-3;
    float a = atan(uv.y, uv.x);
    float depth = 0.3 / r + iTime * 0.6;
    float rings = pow(0.5 + 0.5 * cos(depth * 6.2832), 12.0);
    float spokes = 0.5 + 0.5 * cos(a * 8.0 + depth * 0.5);
    vec3 tint = 0.5 + 0.5 * cos(vec3(0.0, 2.0, 4.0) + depth * 0.4);
    vec3 col = tint * (rings * (0.6 + 0.4 * spokes));
    col *= smoothstep(0.0, 0.35, r) * 0.7;
    fragColor = vec4(col, 1.0);
}
