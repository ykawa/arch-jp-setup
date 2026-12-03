#!/bin/bash
# スクリーンセーバー wscreensavers（Wayland ネイティブ）と画面ロック swaylock-effects を入れ、wscreensavers のユーザーサービスを有効にする
# Noctalia の cmatrix スクリーンセーバー（dot.config/noctalia/config.toml の idle.behavior.cmatrix）は無効にしてある
# swaylock の設定（dot.config/swaylock/config）は 0050-link-configs.sh がリンクする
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
echo "================================"
echo "  Screensaver setup completed!"
echo "================================"
echo ""
echo "wscreensavers は次回ログインから起動します。"
echo "今すぐ起動する場合: systemctl --user start wscreensavers.service"
echo "画面ロックは ~/.config/wscreensavers/config.json の lockEnabled / lockProvider（swaylock）で設定します。"
echo ""
