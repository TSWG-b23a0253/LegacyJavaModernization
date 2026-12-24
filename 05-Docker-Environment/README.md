# 05-Docker-Environment

## 1. 検証目的

04-Linux-Environmentで手動構築したAlmaLinux 10・Temurin 8・Tomcat 9の環境をDockerで再現し、コンテナ化による基本動作への影響を確認する。

検証日：2026年12月24日。WAR単体の動作確認および業務アプリケーションの負荷試験は対象外。

## 2. 環境構成

| 項目 | 設定・実績 |
|---|---|
| ホスト | Windows / WSL2 Ubuntu 24.04 |
| Docker Engine | 29.6.1 |
| Docker Compose | v5.2.0 |
| コンテナOS | AlmaLinux 10.3 (Mauve Lion) |
| Java | Eclipse Temurin 1.8.0_514-b01 |
| Tomcat | 9.0.125 |
| イメージ | struts1-tomcat9:1.0 |
| コンテナ | struts1-tomcat9 |
| ポート | 127.0.0.1:8081 → 8080 |
| JVMヒープ | 初期256MB / 最大1024MB |
| リソース制限 | CPU 2コア相当 / メモリ2GiB |
| 実行ユーザー | tomcat (UID 10001) |

## 3. ディレクトリ構成

```text
05-Docker-Environment/
├── README.md
├── Dockerfile
├── compose.yaml
├── .dockerignore
├── .gitignore
├── config/
│   └── setenv.sh
└── packages/
    ├── temurin8.tar.gz
    └── apache-tomcat-9.0.125.tar.gz
```

## 4. 構築準備

Ubuntu 24.04の既存Dockerを利用する。稼働中のMySQL・PostgreSQLは停止不要。

```bash
docker --version
docker compose version
docker ps
cd ~/workspace/ServerReplaceOpenLiberty/05-Docker-Environment
mkdir -p config packages
docker pull almalinux:10
```

JavaとTomcatのアーカイブを取得する。手動構築時の同一アーカイブを再利用してもよい。

```bash
cd packages
wget -O temurin8.tar.gz \
  'https://api.adoptium.net/v3/binary/version/jdk8u514-b01/linux/x64/jdk/hotspot/normal/eclipse'
wget https://archive.apache.org/dist/tomcat/tomcat-9/v9.0.125/bin/apache-tomcat-9.0.125.tar.gz
ls -lh
cd ..
```

取得実績：Java 99MB、Tomcat 13MB、合計112MB。配布元のチェックサムによる検証は未記録。

## 5. Dockerfile

今回提示した構成（実際のファイル内容は未取得）。

```dockerfile
# ベースOS
FROM almalinux:10

# Java・Tomcatの環境変数設定
ENV JAVA_HOME=/opt/java/temurin8
ENV CATALINA_HOME=/opt/tomcat9
ENV CATALINA_BASE=/opt/tomcat9
ENV PATH="${JAVA_HOME}/bin:${CATALINA_HOME}/bin:${PATH}"

# 必要なOSパッケージのインストール
RUN dnf install -y tar gzip fontconfig shadow-utils tzdata \
    && dnf clean all \
    && rm -rf /var/cache/dnf

# インストールディレクトリの作成
RUN mkdir -p ${JAVA_HOME} ${CATALINA_HOME}

# Javaの展開
ADD packages/temurin8.tar.gz /tmp/java/
RUN cp -a /tmp/java/*/. ${JAVA_HOME}/ \
    && rm -rf /tmp/java

# Tomcatの展開
ADD packages/apache-tomcat-9.0.125.tar.gz /tmp/tomcat/
RUN cp -a /tmp/tomcat/*/. ${CATALINA_HOME}/ \
    && rm -rf /tmp/tomcat

# Tomcatの実行環境設定
COPY config/setenv.sh ${CATALINA_HOME}/bin/setenv.sh

# Tomcat実行ユーザーの作成
RUN useradd -r -u 10001 tomcat \
    && chown -R tomcat:tomcat ${CATALINA_HOME} \
    && chmod +x ${CATALINA_HOME}/bin/*.sh

# 非rootユーザーで実行
USER tomcat
WORKDIR ${CATALINA_HOME}
EXPOSE 8080

# フォアグラウンドで起動
CMD ["bin/catalina.sh", "run"]
```

`ADD`でローカルtar.gzを展開する。`catalina.sh run`でTomcatをフォアグラウンド実行する。なお、別レイヤーで展開・コピー・削除する構成はイメージ容量が増えるため、将来的にはマルチステージビルド等で改善可能。

## 6. config/setenv.sh

```bash
#!/bin/bash

# Java実行環境
export JAVA_HOME=/opt/java/temurin8

# JVMメモリ設定
export CATALINA_OPTS="-Xms256m -Xmx1024m"

# 文字コード設定
export JAVA_OPTS="-Dfile.encoding=UTF-8"
```

## 7. compose.yaml

```yaml
services:
  tomcat:
    # Dockerビルド設定
    build:
      context: .
      dockerfile: Dockerfile
    # イメージ・コンテナ名
    image: struts1-tomcat9:1.0
    container_name: struts1-tomcat9
    # ローカル接続用ポート
    ports:
      - "127.0.0.1:8081:8080"
    # リソース上限
    mem_limit: 2g
    cpus: 2.0
    # タイムゾーン
    environment:
      TZ: Asia/Tokyo
    # 自動再起動なし
    restart: "no"
```

## 8. 除外設定

`.gitignore`

```gitignore
packages/*.tar.gz
*.log
*.war
```

`.dockerignore`

```text
.git
.gitignore
README.md
*.log
*.war
target/
build/
dist/
```

packages配下のアーカイブはビルドに必要なためDockerの除外対象にはしない。Gitには登録しない。

## 9. ビルド・起動

```bash
docker compose config
docker compose build
docker images
docker compose up -d
docker compose ps
docker compose logs -f
```

Windowsのブラウザで `http://localhost:8081/` を直接入力し、Tomcat初期画面を確認する。ログ追跡はCtrl+Cで終了できる（コンテナは停止しない）。

## 10. 最終確認コマンド

```bash
docker compose ps
docker compose exec tomcat cat /etc/os-release
docker compose exec tomcat java -version
docker compose exec tomcat /opt/tomcat9/bin/version.sh
docker compose exec tomcat id
docker compose logs tomcat | grep 'Server startup in'
curl -I http://localhost:8081/
docker stats --no-stream struts1-tomcat9
```

## 11. 検証結果

| 項目 | 結果 |
|---|---|
| ベースイメージ取得 | 成功 |
| Compose設定確認 | 成功 |
| Dockerビルド | 成功 |
| コンテナ起動 | 成功 |
| OS | AlmaLinux 10.3 |
| Java | 1.8.0_514-b01 |
| Tomcat | 9.0.125 |
| 非root実行 | uid=10001(tomcat), gid=998(tomcat) |
| APR | false |
| カーネル | 6.18.58.1-microsoft-standard-WSL2 |
| アーキテクチャ | amd64 |
| HTTP応答 | HTTP/1.1 200 |
| Windowsブラウザ表示 | 成功 |
| 起動時間 | 473ms |
| CPU使用率 | 0.25% |
| メモリ使用量 | 189.9MiB / 2GiB (9.27%) |
| PIDS | 29 |
| NET I/O | 14.5kB / 130kB |
| BLOCK I/O | 0B / 135kB |
| イメージ表示ディスク使用量 | 1.03GB |
| イメージコンテンツサイズ | 326MB |

ベースイメージ取得時のダイジェスト：
`sha256:ccf217024b3d5e268cc208d1edb384a1edee6359370cf6ea1ecbc42254e57375`

## 12. 手動構築との比較

| 項目 | AlmaLinux 8直接構築 | AlmaLinux 10直接構築 | Docker構築 |
|---|---|---|---|
| Java | Temurin 8u514 | Temurin 8u514 | Temurin 8u514 |
| Tomcat | 9.0.125 | 9.0.125 | 9.0.125 |
| 起動時間 | 371ms | 363ms | 473ms |
| HTTP応答 | 未記録 | 200 | 200 |
| ポート | 8080 | 8080 | 8081 |

Dockerでは直接構築したAlmaLinux 10より110ms（約30.3%）長かった。ただし各1回の測定であり、Dockerによる性能低下と断定できない。

## 13. トラブルシューティング

ブラウザで `/**` にアクセスした際に404が発生した。正しいルートURL `http://localhost:8081/` に変更するとTomcat初期画面が表示された。コンテナ側の修正は不要だった。

## 14. 操作コマンド

| 操作 | コマンド |
|---|---|
| 起動 | `docker compose up -d` |
| 停止 | `docker compose stop` |
| 再起動 | `docker compose restart` |
| 削除 | `docker compose down` |
| 再ビルド・起動 | `docker compose up -d --build` |
| ログ確認 | `docker compose logs -f` |
| コンテナ接続 | `docker compose exec tomcat bash` |
| 容量確認 | `docker system df` |

既存DBのデータ保護のため、不要なボリュームを一括削除しない。

## 15. 結論・制約事項

Docker上で手動構築と同じOS・Java・Tomcatの基本動作を確認できた。既存DBコンテナと並行して起動でき、非root実行およびリソース制限も設定できた。

- WAR単体動作確認、業務アプリ互換性、負荷試験は対象外。
- WSL2上の検証であり、RHEL実機の正式サポートを保証しない。
- `almalinux:10` は可変タグであり、厳密な再現性が必要ならダイジェストと依存パッケージも固定する。
- 初期画面・サンプルアプリを含む構成は検証用であり、本番向けのセキュリティ強化は未実施。

## 16. Git登録

```bash
cd ~/workspace/ServerReplaceOpenLiberty
git status --short
git add 05-Docker-Environment/
git diff --cached --stat
git commit -m "DockerによるAlmaLinux 10・Temurin 8・Tomcat 9環境構築"
git push
```

アーカイブがステージングされていないことを確認してからコミットする。

## 17. 次工程

06-Liberty-Migration：Java 8を維持したままTomcat 9からOpen Libertyへ変更する。Java 8対応のLibertyバージョンを選定する。公開ポートは9080を予定。続いて07-Server-Java25でサーバーJavaの移行を検証する。
