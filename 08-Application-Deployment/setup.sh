#!/bin/bash

set -eu

# スクリプトが配置されているディレクトリに移動する。
cd "$(dirname "$0")"

# 環境変数ファイルが存在する場合は生成しない。
if [ -f .env ]; then
    echo ".envは既に存在します。"
    exit 0
fi

# ファイルのアクセス権限を制限する。
umask 077

# キーストアおよびLTPA鍵のパスワードを生成する。
{
    echo "KEYSTORE_PASSWORD=$(openssl rand -hex 24)"
    echo "LTPA_KEYS_PASSWORD=$(openssl rand -hex 24)"
} > .env

echo ".envを生成しました。"
