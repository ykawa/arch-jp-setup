#!/bin/bash
# ロック画面の背景に出す端末アニメーションを、入っているものからランダムに 1 つ選んで起動する
# lock-screen.sh が windowtolayer + alacritty の中で実行する。終了すると swaylock-plugin が再起動するので、そのたびに選び直す
# 直接試す: bash ~/.config/swaylock-plugin/lock-bg.sh（終了は Ctrl+C）

candidates=(
    "cmatrix -b"
    "neo-matrix"
    "asciiquarium"
    "pipes.sh -p 3 -R -c 1 -c 2 -c 3 -c 4 -c 5 -c 6 -c 7"
    "lavat -g -c c04000 -k 400080 -s 2 -r 2 -b 6"
    "cbonsai -S"
    "tty-clock -c -s -n -B -C 6"
)

available=()
for c in "${candidates[@]}"; do
    command -v "${c%% *}" >/dev/null 2>&1 && available+=("$c")
done

if [ "${#available[@]}" -eq 0 ]; then
    # 何も無ければ黒い画面のまま待つ（終了すると swaylock-plugin が起動し直し続けるため）
    exec sleep infinity
fi

# 単語分割で引数に分けるため、わざとクォートしない
# shellcheck disable=SC2086
exec ${available[RANDOM % ${#available[@]}]}
