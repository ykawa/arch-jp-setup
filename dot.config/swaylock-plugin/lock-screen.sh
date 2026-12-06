#!/bin/bash
# 動く背景つきロック: swaylock-plugin + windowtolayer + alacritty で端末アニメーションを背景に表示
# 何を出すかは lock-bg.sh がランダムに選ぶ（cmatrix, asciiquarium, pipes.sh, lavat, cbonsai, tty-clock など）
# (foot は swaylock-plugin 上で "no sub compositor" になり描画不可: 上流 issue #31。alacritty は動作報告あり)
# cmatrix などは背景を色番号0(normal.black)で塗るので、テーマ(tokyo-night #32344a)を黒で上書き。opacity も 1.0 に
# ログ: $XDG_RUNTIME_DIR/lock-screen.log
# (wscreensavers --wallpaper は WAYLAND_SOCKET を使わず niri に直接つなぐため不可: 2026-12-06 確認)
# swaylock-plugin / windowtolayer / alacritty のどれかが無ければ従来の swaylock(-effects) にフォールバック
# 使い方: bash ~/.config/swaylock-plugin/lock-screen.sh [追加オプション]  例) --grace 20sec  (猶予中はキー/マウスで解除)
has_all() {
    local c
    for c in "$@"; do
        command -v "$c" >/dev/null 2>&1 || return 1
    done
}

if has_all swaylock-plugin windowtolayer alacritty; then
    exec swaylock-plugin -f -C "$HOME/.config/swaylock-plugin/config" \
        --command-each 'windowtolayer -- alacritty -o window.opacity=1.0 -o "colors.primary.background=\"#000000\"" -o "colors.normal.black=\"#000000\"" -e bash "$HOME/.config/swaylock-plugin/lock-bg.sh"' "$@" \
        2>>"${XDG_RUNTIME_DIR:-/tmp}/lock-screen.log"
fi
exec swaylock -f "$@"
