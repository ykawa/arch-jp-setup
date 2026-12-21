#!/bin/bash
# 動く背景つきロック: swaylock-plugin で背景を動かす。背景は LOCK_BG で選ぶ
#   shader: shaderbg で shaders/*.frag をランダムに描く（lock-shader.sh。shaderbg があればこれが既定）
#   term:   windowtolayer + alacritty で端末アニメーションを描く（lock-bg.sh）
#   例) LOCK_BG=term bash ~/.config/swaylock-plugin/lock-screen.sh
# term で何を出すかは lock-bg.sh がランダムに選ぶ（cmatrix, asciiquarium, pipes.sh, lavat, cbonsai, tty-clock など）
# (foot は swaylock-plugin 上で "no sub compositor" になり描画不可: 上流 issue #31。alacritty は動作報告あり)
# cmatrix などは背景を色番号0(normal.black)で塗るので、テーマ(tokyo-night #32344a)を黒で上書き。opacity も 1.0 に
# ログ: $XDG_RUNTIME_DIR/lock-screen.log
# (wscreensavers --wallpaper は WAYLAND_SOCKET を使わず niri に直接つなぐため不可: 2026-12-06 確認)
# 選んだ背景に必要な物が無ければもう一方、どちらも無ければ従来の swaylock(-effects) にフォールバック
# 使い方: bash ~/.config/swaylock-plugin/lock-screen.sh [追加オプション]  例) --grace 20sec  (猶予中はキー/マウスで解除)
has_all() {
    local c
    for c in "$@"; do
        command -v "$c" >/dev/null 2>&1 || return 1
    done
}

DIR="$HOME/.config/swaylock-plugin"
LOG="${XDG_RUNTIME_DIR:-/tmp}/lock-screen.log"

lock_shader() {
    has_all swaylock-plugin shaderbg || return 0
    exec swaylock-plugin -f -C "$DIR/config" \
        --command-each "bash \"$DIR/lock-shader.sh\"" "$@" 2>>"$LOG"
}

lock_term() {
    has_all swaylock-plugin windowtolayer alacritty || return 0
    exec swaylock-plugin -f -C "$DIR/config" \
        --command-each 'windowtolayer -- alacritty -o window.opacity=1.0 -o "colors.primary.background=\"#000000\"" -o "colors.normal.black=\"#000000\"" -e bash "$HOME/.config/swaylock-plugin/lock-bg.sh"' "$@" 2>>"$LOG"
}

case "${LOCK_BG:-shader}" in
    term) lock_term "$@" && lock_shader "$@" ;;
    *) lock_shader "$@" && lock_term "$@" ;;
esac
exec swaylock -f "$@"
