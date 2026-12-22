// プラネタリウム: 画面上の外にある天の極を中心に星空がゆっくり回り、星が入れ替わっていく
// 明るい星は少なく暗い星は多く、色温度と瞬きは星ごとに違う。うっすら天の川も流れる
// (shaderbg / Shadertoy 形式、arch-jp-setup オリジナル)

const float ROT_SPEED = 0.012; // 回転の速さ [rad/s]。0.012 で 1 周 約 9 分

float hash1(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

vec2 hash2(vec2 p) {
    float h = hash1(p);
    return vec2(h, hash1(p + h * 17.13));
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), u.x),
               mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * noise(p);
        p = p * 2.03 + 11.7;
        a *= 0.5;
    }
    return v;
}

// 星の色: 青白 → 白 → 黄 → 橙
vec3 starColor(float k) {
    vec3 c = mix(vec3(0.65, 0.75, 1.0), vec3(1.0), smoothstep(0.0, 0.4, k));
    c = mix(c, vec3(1.0, 0.88, 0.65), smoothstep(0.5, 0.8, k));
    return mix(c, vec3(1.0, 0.7, 0.45), smoothstep(0.85, 1.0, k));
}

// 1 層分の星。cell はピクセル単位のマス目の大きさ、density はマスに星がある確率
// magPow を大きくするほど暗い星が多くなる
vec3 starLayer(vec2 p, float cell, float density, float maxSize, float magPow, float seed) {
    vec3 col = vec3(0.0);
    vec2 g = floor(p / cell);
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 id = g + vec2(float(x), float(y)) + seed;
            vec2 r = hash2(id);
            if (r.x > density) continue;
            vec2 center = (g + vec2(float(x), float(y)) + 0.15 + 0.7 * hash2(id + 3.7)) * cell;
            float d = length(p - center);
            // 明るさは乱数の magPow 乗にして、明るい星ほど少なくする
            float mag = pow(hash1(id + 9.1), magPow);
            float size = 0.6 + maxSize * mag;
            // 瞬き: 星ごとに速さと位相を変え、2 つの波を重ねて不規則にする
            float ph = hash1(id + 5.3) * 6.2832;
            float sp = 1.5 + 3.0 * hash1(id + 7.7);
            float tw = 0.75 + 0.15 * sin(iTime * sp + ph) + 0.1 * sin(iTime * sp * 2.7 + ph * 1.3);
            float core = exp(-d * d / (size * size));
            float halo = 0.12 * mag * exp(-d / (size * 3.0));
            col += starColor(hash1(id + 2.2)) * (core + halo) * (0.25 + 0.75 * mag) * tw;
        }
    }
    return col;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 res = iResolution.xy;
    vec2 uv = fragCoord / res;

    // 天の極は画面の上中央の少し外。そこを中心に回す
    vec2 pole = vec2(0.5 * res.x, 1.15 * res.y);
    float a = iTime * ROT_SPEED;
    mat2 rot = mat2(cos(a), -sin(a), sin(a), cos(a));
    vec2 p = rot * (fragCoord - pole);

    // 夜空の下地: 地平線(下)に向かってわずかに明るい紺
    vec3 col = mix(vec3(0.012, 0.02, 0.05), vec3(0.0, 0.0, 0.012), smoothstep(0.0, 0.7, uv.y));

    // 天の川: 回転座標の中の斜めの帯にむらを付ける
    vec2 q = p / res.y;
    float band = q.x * 0.8 + q.y * 0.6 + 0.9;
    float mw = exp(-band * band * 6.0) * smoothstep(0.25, 0.75, fbm(q * 4.0));
    col += vec3(0.07, 0.07, 0.11) * mw;

    // 暗い星(多い) → 中くらい → 明るい星(少ない)
    col += starLayer(p, 14.0, 0.35, 0.6, 3.0, 0.0) * 0.5;
    col += starLayer(p, 45.0, 0.5, 1.4, 3.0, 31.0);
    col += starLayer(p, 140.0, 0.45, 2.6, 2.0, 67.0) * 1.5;
    // 一等星: 数は少なく、大きく明るい
    col += starLayer(p, 380.0, 0.4, 3.5, 0.7, 113.0) * 2.2;
    // 天の川の中は細かい星を増やす
    col += starLayer(p, 9.0, 0.5 * mw * 4.0, 0.4, 3.0, 97.0) * 0.4;

    // 地平線近くはかすませる
    col *= mix(0.55, 1.0, smoothstep(0.0, 0.25, uv.y));
    fragColor = vec4(col, 1.0);
}
