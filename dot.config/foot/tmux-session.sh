#!/bin/bash
# foot の起動時に、tmux の新規セッションを開くか既存のセッションへ接続するかを選ぶ（foot.ini の shell から呼ぶ）
#
# - ローカルで起動したときは、選択画面を出さずに新規セッションを開く（選択画面は SSH 経由のときだけ）
# - 既存のセッションがなければ、選択画面を出さずに新規セッションを開く
# - 選択画面は先頭が「新規セッション」で、そのまま Enter で新規。Esc なら何も開かずに foot を閉じる
# - tmux がなければ通常のシェル、fzf がなければ新規セッションを開く

# tmux の中から foot を起動した場合に、入れ子と判定されて失敗するのを防ぐ
unset TMUX TMUX_PANE

command -v tmux &>/dev/null || exec "${SHELL:-/bin/bash}"

# SSH 経由（waypipe など）で起動されたかを判定する。環境変数が消されている場合に備え、親プロセスもたどる
is_remote() {
    [ -n "${SSH_CONNECTION}${SSH_CLIENT}${SSH_TTY}" ] && return 0
    local pid=$PPID comm
    while [ "${pid:-0}" -gt 1 ]; do
        comm=$(ps -o comm= -p "$pid" 2>/dev/null) || break
        case "$comm" in sshd | sshd-session) return 0 ;; esac
        pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
    done
    return 1
}

# ローカルでは選択画面を出さずに新規セッションを開く
is_remote || exec tmux new-session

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
