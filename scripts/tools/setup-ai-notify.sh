#!/bin/bash
# Claude Code / Codex / Copilot CLI に、~/.local/bin/ai-notify を呼ぶフックを登録する
#
#   bash setup-ai-notify.sh
#
# - 入っているツールの設定だけを変更する
# - 既存の設定は残し、ai-notify が登録済みのイベントは変更しない（何度実行してもよい）
# - 変更したファイルの元の内容は <ファイル>.backup.<日時> に残す
set -e

NOTIFY="$HOME/.local/bin/ai-notify"

if ! command -v jq &>/dev/null; then
    echo "jq が必要です: sudo pacman -S jq" >&2
    exit 1
fi
if [ ! -x "$NOTIFY" ]; then
    echo "$NOTIFY がありません。先に scripts/link-configs.sh を実行してください" >&2
    exit 1
fi

installed() {
    command -v "$1" &>/dev/null || [ -x "$HOME/.local/bin/$1" ]
}

# 標準入力の内容で置き換える。内容が同じなら何もしない。
# シンボリックリンクを壊さないよう、mv ではなく書き込みにする
replace_file() {
    local file="$1" new
    new=$(cat)
    if [ -f "$file" ] && [ "$new" = "$(cat "$file")" ]; then
        echo "  変更なし: $file"
        return 0
    fi
    mkdir -p "$(dirname "$file")"
    if [ -f "$file" ]; then
        cp -pL "$file" "$file.backup.$(date +%Y%m%d-%H%M%S)"
    fi
    printf '%s\n' "$new" >"$file"
    echo "  更新: $file"
}

# イベント名 → 追加する要素 の JSON を .hooks に加える。ai-notify が登録済みのイベントは飛ばす
merge_hooks() {
    local file="$1" hooks="$2" current="{}" merged
    if [ -s "$file" ]; then
        current=$(cat "$file")
    fi
    if ! merged=$(jq --argjson add "$hooks" '
        reduce ($add | to_entries[]) as $e (.;
            if (.hooks[$e.key] // [] | tostring | contains("ai-notify")) then .
            else .hooks[$e.key] = ((.hooks[$e.key] // []) + [$e.value]) end)' <<<"$current"); then
        echo "  $file を JSON として読めないため、変更しません" >&2
        return 1
    fi
    if [ "$(jq -S . <<<"$current")" = "$(jq -S . <<<"$merged")" ]; then
        echo "  変更なし: $file"
    else
        replace_file "$file" <<<"$merged"
    fi
}

status=0

if installed claude; then
    echo "Claude Code"
    merge_hooks "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json" "$(jq -n --arg n "$NOTIFY claude" '
        def hook($event; $timeout): {hooks: [{type: "command", command: "\($n) \($event)", timeout: $timeout}]};
        {
            Stop: hook("stop"; 10),
            Notification: ({matcher: "permission_prompt|elicitation_dialog"} + hook("wait"; 10)),
            UserPromptSubmit: hook("run"; 5),
            PostToolUse: hook("run"; 5)
        }')" || status=1
fi

if installed codex; then
    echo "Codex"
    codex_home="${CODEX_HOME:-$HOME/.codex}"
    merge_hooks "$codex_home/hooks.json" "$(jq -n --arg n "$NOTIFY" '
        {PermissionRequest: {hooks: [{type: "command", command: "\($n) codex wait", timeout: 10}]}}')" || status=1
    config="$codex_home/config.toml"
    # notify はトップレベルのキーなので、最初のテーブルより前だけを調べ、先頭に加える
    if [ -f "$config" ] && current=$(awk '/^[[:space:]]*\[/ { exit } { print }' "$config") \
        && grep -qE '^[[:space:]]*notify[[:space:]]*=' <<<"$current"; then
        if grep -q 'ai-notify' <<<"$current"; then
            echo "  変更なし: $config"
        else
            echo "  $config には別の notify があるため、変更しません" >&2
            status=1
        fi
    else
        {
            printf 'notify = ["%s", "codex"]\n' "$NOTIFY"
            if [ -f "$config" ]; then
                cat "$config"
            fi
        } | replace_file "$config"
    fi
fi

if installed copilot; then
    echo "Copilot CLI"
    merge_hooks "$HOME/.copilot/settings.json" "$(jq -n --arg n "$NOTIFY copilot" '
        def hook($event): {type: "command", bash: "\($n) \($event)", timeoutSec: 10};
        {agentStop: hook("stop"), permissionRequest: hook("wait")}')" || status=1
fi

if [ "$status" -ne 0 ]; then
    echo "一部の設定を変更できませんでした。上の表示を確認してください" >&2
    exit 1
fi
echo "完了しました。起動中の AI は開き直してください"
