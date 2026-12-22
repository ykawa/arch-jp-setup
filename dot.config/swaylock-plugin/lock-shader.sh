#!/bin/bash
# ロック画面の背景に GLSL シェーダーを描く: shaders/*.frag からランダムに 1 つ選んで shaderbg で動かす
# lock-screen.sh が swaylock-plugin --command-each で出力ごとに実行する（出力名は SWAYLOCK_PLUGIN_OUTPUT_NAME）
# 終了すると swaylock-plugin が再起動するので、そのたびに選び直す
# 直接試す: bash ~/.config/swaylock-plugin/lock-shader.sh <出力名> [シェーダー]  例) HDMI-A-1 tunnel（終了は Ctrl+C）
# shaderbg の既定 fps は無制限なので必ず LOCK_SHADER_FPS（既定 30）で抑える

SHADER_DIR="$(dirname "$(readlink -f "$0")")/shaders"
output="${SWAYLOCK_PLUGIN_OUTPUT_NAME:-$1}"
fps="${LOCK_SHADER_FPS:-30}"

shaders=("$SHADER_DIR"/*.frag)
if [ -n "$2" ]; then
    shaders=("$SHADER_DIR/${2%.frag}.frag")
fi

if [ -z "$output" ] || [ ! -f "${shaders[0]}" ]; then
    echo "lock-shader.sh: 出力名かシェーダーがありません (output='$output')" >&2
    # 黒い画面のまま待つ（終了すると swaylock-plugin が起動し直し続けるため）
    exec sleep infinity
fi

shaderbg --fps "$fps" "$output" "${shaders[RANDOM % ${#shaders[@]}]}"
# コンパイル失敗などで落ちたときも、起動し直しの繰り返しを避けて黒い画面で待つ
exec sleep infinity
