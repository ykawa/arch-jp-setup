#!/bin/bash
# スクリーンセーバー wscreensavers（Wayland ネイティブ、AUR）を入れ、systemd ユーザーサービスを有効にする
# Noctalia の cmatrix スクリーンセーバー（dot.config/noctalia/config.toml の idle.behavior.cmatrix）は無効にしてある
set -e

echo "================================"
echo "  Screensaver Setup (wscreensavers)"
echo "================================"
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
echo ""
