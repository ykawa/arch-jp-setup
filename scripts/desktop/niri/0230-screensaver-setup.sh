#!/bin/bash
# スクリーンセーバー wscreensavers（Wayland ネイティブ）と画面ロック swaylock-plugin / swaylock-effects を入れ、wscreensavers のユーザーサービスを有効にする
# Noctalia の cmatrix スクリーンセーバー（dot.config/noctalia/config.toml の idle.behavior.cmatrix）は無効にしてある
# 放置 15 分で wscreensavers がセーバーを出し（ロックはしない）、30 分で Noctalia の idle.behavior.swaylock が
# ~/.config/swaylock-plugin/lock-screen.sh でロックする（背景で shaderbg のシェーダー、LOCK_BG=term なら端末アニメーションが動く。足りない物があれば swaylock-effects で固定背景）
# swaylock / swaylock-plugin の設定（dot.config/swaylock, dot.config/swaylock-plugin）は 0050-link-configs.sh がリンクする
set -e

echo "================================"
echo "  Screensaver Setup (wscreensavers)"
echo "================================"
echo ""

echo "Installing swaylock-effects..."
# wscreensavers は画面ロックに swaylock を使う。設定は swaylock-effects 専用のオプション（effect-blur, clock など）を使う
# swaylock-effects(-git) が入っていれば、置き換えの確認で止まらないようにそのままにする
if pacman -Q swaylock-effects swaylock-effects-git 2>/dev/null | grep -q .; then
    echo "swaylock-effects は導入済みです"
else
    paru -S --needed --noconfirm swaylock-effects || true
fi

echo ""
echo "Installing swaylock-plugin and windowtolayer..."
# ロック画面の背景で端末アニメーションを動かす。swaylock-plugin が背景プログラムを動かし、windowtolayer が alacritty を背景レイヤーにする
# アニメーションは lock-bg.sh がロックのたびに入っているものからランダムに選ぶ
# foot は swaylock-plugin の上で描けない（上流 issue #31）ため alacritty を使う。AUR パッケージなので失敗しても止めない
paru -S --needed --noconfirm alacritty cmatrix asciiquarium tty-clock || true
paru -S --needed --noconfirm swaylock-plugin windowtolayer || true
paru -S --needed --noconfirm neo-matrix pipes.sh lavat cbonsai || true

echo ""
echo "Installing shaderbg..."
# ロック画面の既定の背景。lock-shader.sh が ~/.config/swaylock-plugin/shaders/*.frag（Shadertoy 形式）を描く
# AUR には shaderbg と shaderbg-git があり衝突するので、どちらかが入っていればそのままにする
if pacman -Q shaderbg shaderbg-git 2>/dev/null | grep -q .; then
    echo "shaderbg は導入済みです"
else
    paru -S --needed --noconfirm shaderbg || true
fi

echo ""
echo "Installing wscreensavers..."
# AUR パッケージのため、入れられなくても全体を止めない
paru -S --needed --noconfirm wscreensavers || true

if [ ! -f /usr/lib/systemd/user/wscreensavers.service ]; then
    echo ""
    echo "警告: wscreensavers.service が見つからないため、サービスの有効化を飛ばします"
    exit 0
fi

echo ""
echo "Enabling wscreensavers user service..."
# 次回ログインから起動する（設定は ~/.config/wscreensavers にアプリが書き込む）
systemctl --user enable wscreensavers.service

echo ""
echo "Configuring wscreensavers..."
# ロックは Noctalia + lock-screen.sh に任せる。wscreensavers に swaylock でロックさせると、セーバーが swaylock の下に隠れて見えず、
# pauseMediaOnLock がロック時にかけたミュートを解除後に戻さない（音が出なくなる）ため、どちらも無効にする
# ctl set は起動中のデーモン経由でしか保存されないので、止まっていれば config.json を直接書き換える
WSS_CONFIG="$HOME/.config/wscreensavers/config.json"
if systemctl --user is-active --quiet wscreensavers.service; then
    wscreensavers ctl set lockEnabled false >/dev/null
    wscreensavers ctl set pauseMediaOnLock false >/dev/null
elif [ -f "$WSS_CONFIG" ] && command -v jq >/dev/null 2>&1; then
    tmp=$(mktemp)
    jq '.lockEnabled = false | .pauseMediaOnLock = false' "$WSS_CONFIG" >"$tmp" && mv "$tmp" "$WSS_CONFIG"
else
    echo "注意: wscreensavers の設定がまだ無いため、初回起動後に次を実行してください:"
    echo "  wscreensavers ctl set lockEnabled false; wscreensavers ctl set pauseMediaOnLock false"
fi

echo ""
echo "================================"
echo "  Screensaver setup completed!"
echo "================================"
echo ""
echo "wscreensavers は次回ログインから起動します。"
echo "今すぐ起動する場合: systemctl --user start wscreensavers.service"
echo "画面ロックは Noctalia の idle.behavior.swaylock（30 分）が ~/.config/swaylock-plugin/lock-screen.sh を呼びます。"
echo "ロック画面の確認: bash ~/.config/swaylock-plugin/lock-screen.sh --grace 20sec（20 秒間はキー/マウスで解除可）"
echo "端末アニメーションの背景にする場合: LOCK_BG=term bash ~/.config/swaylock-plugin/lock-screen.sh"
echo ""
