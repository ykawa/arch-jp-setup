#!/bin/bash
# foot の起動時に、tmux の新規セッションを開くか既存のセッションへ接続するかを選ぶ（foot.ini の shell から呼ぶ）
#
# - 既存のセッションがなければ、選択画面を出さずに新規セッションを開く
# - 選択画面は先頭が「新規セッション」で、そのまま Enter で新規。Esc なら何も開かずに foot を閉じる
# - tmux がなければ通常のシェル、fzf がなければ新規セッションを開く

# tmux の中から foot を起動した場合に、入れ子と判定されて失敗するのを防ぐ
unset TMUX TMUX_PANE

command -v tmux &>/dev/null || exec "${SHELL:-/bin/bash}"

# 最近使った順。1列目（並べ替え用の時刻）は落とし、セッション ID を先頭に残す
sessions=$(tmux list-sessions -F \
    '#{session_activity} #{session_id} #{session_name}: #{session_windows} windows, #{b:pane_current_path} [#{pane_current_command}]#{?session_attached, (接続中),}' \
    2>/dev/null | sort -rn | cut -d' ' -f2-)

if [ -z "$sessions" ] || ! command -v fzf &>/dev/null; then
    exec tmux new-session
fi

choice=$(printf 'new 新規セッション\n%s\n' "$sessions" \
    | FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE='' fzf \
        --with-nth=2.. --no-sort --layout=reverse --cycle --prompt='tmux> ' \
        --header='Enter: 開く / Esc: 閉じる' \
        --preview='[ {1} = new ] || tmux capture-pane -ep -t {1}' \
        --preview-window='down,60%')
status=$?

# 130 は Esc / Ctrl-C。それ以外の失敗では端末が開けなくならないよう新規にする
[ "$status" -eq 130 ] && exit 0

target="${choice%% *}"
if [ "$status" -eq 0 ] && [ "$target" != "new" ] && tmux has-session -t "$target" 2>/dev/null; then
    exec tmux attach-session -t "$target"
fi
exec tmux new-session
