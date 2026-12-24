# arch-jp-setup

自分用の Arch 系 Linux（Arch / Manjaro / CachyOS）日本語環境セットアップスクリプト。

## セットアップ

```bash
curl -fsSL https://raw.githubusercontent.com/ykawa/arch-jp-setup/main/install.sh | bash
```

clone 済みなら `bash setup.sh`。最初に入れるパッケージと既定のアプリ・テーマを選ぶ画面が出る
（選んだ内容は `~/.config/arch-jp-setup/` に保存され、次回の初期値になる）。

## 開発・設定の編集

Git の作業ディレクトリは、どの PC でも `~/Projects/arch-jp-setup` に統一する。
新しい PC に開発用のリポジトリを用意する場合は、次の場所へ clone する。

```bash
mkdir -p ~/Projects
git clone https://github.com/ykawa/arch-jp-setup.git ~/Projects/arch-jp-setup
cd ~/Projects/arch-jp-setup
```

dotfiles のインストール先は `~/.local/share/arch-jp-setup`。
設定ファイルのシンボリックリンクは、このインストール用コピーを参照する。
作業ディレクトリでの編集を反映する場合は、フルセットアップではなく
`bash scripts/link-configs.sh` を使う。

利用中の設定（インストール用コピー）を編集した場合は、次のコマンドで作業ディレクトリへ書き戻す。
書き戻し先に未コミットの変更がある場合は中止するため、先にコミットまたは退避しておく。
さらにリモートを取得し、HEAD が upstream の最新コミットおよびコピー時のコミットと
一致することを確認する。リモートの取得に失敗した場合も中止する。

コピー時のコミットは、クリーンな Git 作業ディレクトリから配置したときだけ記録される。
記録のない旧コピーや、配置後にリポジトリが進んだコピーは書き戻せない。
必要な編集を別の場所へ退避・手動で統合し、クリーンな最新版から再配置する。
再配置はコピー側を置き換えるため、編集の退避より先に行わないこと。
この確認は更新後の `writeback.sh` に適用される。旧コピー内のスクリプトを使い続けず、
移行時はリポジトリ側の `scripts/tools/writeback.sh` を使用する。

```bash
bash ~/.local/share/arch-jp-setup/scripts/tools/writeback.sh ~/Projects/arch-jp-setup
```

## WezTerm + zmx で AI の作業を管理する

WezTerm のメニューから、名前付きの zmx セッションで Claude Code / Codex / シェルを起動する。
完了と確認待ちはデスクトップに通知され、通知をクリックするとその端末が前面に出る。

### 新しい PC での準備

1. `setup.sh` の端末選択で `wezterm-floating` を選ぶ（zmx も一緒に入る）。
2. Claude Code / Codex / Copilot CLI のうち、使うものを入れる。
3. 通知のフックを登録する。既存の設定は残り、何度実行してもよい。

   ```bash
   bash ~/.local/share/arch-jp-setup/scripts/tools/setup-ai-notify.sh
   ```

4. 起動中の AI を開き直す。Codex でフックの確認を求められたら許可する。

設定済みの PC に反映する場合は、手順 1 の代わりに `paru -S --needed zmx fzf jq libnotify` と
`bash scripts/link-configs.sh` を実行する。

### 使い方

- `Ctrl+Space` → `a`: メニューを開く（新規作成 / 既存セッションを開く）。作業名を空にすると連番になる
- `Ctrl+Space` → `c`: zmx を使わない普通のタブを開く
- `Ctrl+\`: デタッチする（セッションは残る）
- `ai new 作業名 [--codex|--shell]`: 今いるディレクトリで作る。名前は `<プロジェクト>-<作業名>`
- `ai` / `ai ls` / `ai kill <名前>`: 選んで開く / 一覧 / 終了

### 制限

- tmux / zellij の中で開いたセッションは、メニューから元のタブを見つけられず二重に開く
- 通知のクリックで前面に出せるのは umbriel、niri、GNOME（拡張機能 Window Calls が必要）だけ

## ツール

| コマンド | 内容 |
| --- | --- |
| `bash scripts/link-configs.sh` | `~/.local/share/arch-jp-setup` へコピーし直して dotfiles を張り直す（`setup.sh` は実行しない） |
| `bash ~/.local/share/arch-jp-setup/scripts/tools/writeback.sh <作業ディレクトリ>` | コピー側の編集を書き戻す。書き戻し先がクリーンで、HEAD・取得した最新の upstream・コピー時のコミットがすべて一致する場合のみ実行 |
| `bash scripts/tools/check-private.sh [<ファイル>...]` | 個人情報（`/home/<ユーザー>`、ユーザー名、`~/.config/arch-jp-setup/private-words` の語）を検査する。引数なしではリポジトリ全体（追跡済み＋ gitignore 対象外の未追跡ファイル）が対象 |
| `bash scripts/tools/check-private.sh --staged [<ファイル>...]` | ステージ済みの内容を検査する。ファイル指定なしではステージ済みの変更ファイルが対象 |
| `bash scripts/tools/setup-ai-notify.sh` | Claude Code / Codex / Copilot CLI に、完了・確認待ちを通知するフックを登録する（入っているものだけ。変更前のファイルは `.backup.<日時>` に残す） |
| `sudo bash scripts/tools/setup-br0.sh [<インターフェース>]` | 有線 LAN の上に libvirt 用のブリッジ `br0` を作る |
| `sudo bash scripts/tools/teardown-br0.sh [--dry-run]` | `br0` を消して有線 LAN の直接接続に戻す |
| `sudo bash scripts/tools/fix-br0.sh [--dry-run\|--undo]` | VM 起動時にホストのネットワークが切れるなど、`br0` の不具合をまとめて直す |
| `sudo bash scripts/tools/fix-e1000e.sh [<インターフェース>] [--dry-run\|--undo]` | Intel e1000e の TSO/GSO を起動時に無効にして、通信の停止（Hardware Unit Hang）を防ぐ |

`--dry-run` は変更内容を表示するだけ、`--undo` はそのスクリプトの変更を元に戻す。
