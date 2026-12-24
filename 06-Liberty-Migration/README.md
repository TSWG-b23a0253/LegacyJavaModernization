
# 06-Liberty-Migration

## 1. 目的

AlmaLinux 10・Temurin 8・Dockerを維持し、Tomcat 9からOpen Libertyへ移行するための実行環境を構築する。

Java EE 7（javax名前空間）を有効化し、次工程のJava 25移行の比較基準とする。

- 検証日：2026年12月24日
- WAR単体の動作確認：対象外
- Struts1のLiberty上での動作確認：対象外

## 2. 環境

| 項目 | 設定 |
|---|---|
| ホスト | WSL2 Ubuntu 24.04 / Docker |
| OS | AlmaLinux 10.3 |
| Java | Eclipse Temurin 8u514-b01 |
| Liberty | Open Liberty 26.0.0.10（All GA Features） |
| Java EE | 7.0（Servlet 3.1、JSP 2.3等） |
| 実行ユーザー | liberty / UID 10001 / GID 998 |
| HTTP | 127.0.0.1:9080 |
| HTTPS | 127.0.0.1:9443 |
| JVM初期ヒープ | 256MB |
| JVM最大ヒープ | 1024MB |
| コンテナメモリ制限 | 2GiB |
| コンテナCPU制限 | 2コア |

## 3. ディレクトリ構成

```text
06-Liberty-Migration/
├── README.md
├── Dockerfile
├── compose.yaml
├── .env                  # Git登録対象外
├── .gitignore
├── .dockerignore
├── config/
│   ├── server.xml
│   ├── server.env
│   └── jvm.options
└── packages/
    ├── temurin8.tar.gz   # 99M
    └── openliberty.zip   # 359M
```

## 4. 構築準備

### 4.1 ディレクトリの作成

```bash
cd ~/workspace/LegacyJavaModernization/06-Liberty-Migration

mkdir -p config packages
```

### 4.2 Javaアーカイブの取得

前工程で取得したTemurin 8を再利用する。

```bash
cp ../05-Docker-Environment/packages/temurin8.tar.gz packages/
```

### 4.3 Open Libertyの取得

```bash
wget -O packages/openliberty.zip \
  https://repo.maven.apache.org/maven2/io/openliberty/openliberty-runtime/26.0.0.10/openliberty-runtime-26.0.0.10.zip
```

### 4.4 アーカイブの確認

```bash
unzip -tq packages/openliberty.zip
```

検査結果：

```text
No errors detected in compressed data of openliberty.zip.
```

## 5. server.xml

ファイル：`config/server.xml`

```xml
<?xml version="1.0" encoding="UTF-8"?>

<server description="Struts1 Liberty Server">

    <!-- Java EE 7の機能を有効化 -->
    <featureManager>
        <feature>javaee-7.0</feature>
    </featureManager>

    <!-- HTTP・HTTPS接続設定 -->
    <httpEndpoint
        id="defaultHttpEndpoint"
        host="*"
        httpPort="9080"
        httpsPort="9443" />

    <!-- ユーザーレジストリ設定 -->
    <!-- 認証検証対象外のためユーザーは登録しない -->
    <basicRegistry
        id="basic"
        realm="BasicRealm" />

    <!-- アプリケーションの自動検出設定 -->
    <applicationMonitor
        updateTrigger="polled"
        pollingRate="500ms" />

    <!-- ログ出力設定 -->
    <logging
        consoleLogLevel="INFO"
        maxFileSize="20"
        maxFiles="5" />

</server>
```

## 6. server.env

ファイル：`config/server.env`

```bash
# Java実行環境
JAVA_HOME=/opt/java/temurin8

# Libertyユーザーディレクトリ
WLP_USER_DIR=/opt/liberty/wlp/usr
```

## 7. jvm.options

ファイル：`config/jvm.options`

```text
# JVM初期ヒープサイズ
-Xms256m

# JVM最大ヒープサイズ
-Xmx1024m

# 文字コード設定
-Dfile.encoding=UTF-8

# タイムゾーン設定
-Duser.timezone=Asia/Tokyo
```

## 8. Dockerfile

```dockerfile
# ベースOS
FROM almalinux:10

# Java・Libertyの環境変数設定
ENV JAVA_HOME=/opt/java/temurin8
ENV WLP_HOME=/opt/liberty/wlp
ENV WLP_USER_DIR=/opt/liberty/wlp/usr
ENV PATH="${JAVA_HOME}/bin:${WLP_HOME}/bin:${PATH}"

# 必要なOSパッケージのインストール
RUN dnf install -y \
        tar \
        gzip \
        unzip \
        fontconfig \
        shadow-utils \
        tzdata \
    && dnf clean all \
    && rm -rf /var/cache/dnf

# インストールディレクトリの作成
RUN mkdir -p ${JAVA_HOME} /opt/liberty

# Javaアーカイブの展開
ADD packages/temurin8.tar.gz /tmp/java/

RUN cp -a /tmp/java/*/. ${JAVA_HOME}/ \
    && rm -rf /tmp/java

# Libertyアーカイブのコピー
COPY packages/openliberty.zip /tmp/openliberty.zip

# Libertyアーカイブの展開
RUN unzip -q /tmp/openliberty.zip -d /opt/liberty \
    && rm -f /tmp/openliberty.zip

# Libertyサーバーの作成
RUN ${WLP_HOME}/bin/server create defaultServer

# 設定ファイルのコピー
COPY config/server.xml \
    ${WLP_USER_DIR}/servers/defaultServer/server.xml

COPY config/server.env \
    ${WLP_USER_DIR}/servers/defaultServer/server.env

COPY config/jvm.options \
    ${WLP_USER_DIR}/servers/defaultServer/jvm.options

# 非rootユーザーの作成とアクセス権限の設定
RUN useradd -r -u 10001 liberty \
    && chmod -R a+rX ${WLP_HOME} \
    && chown -R liberty:liberty ${WLP_USER_DIR}

# 非rootユーザーへの切り替え
USER liberty

# 作業ディレクトリ
WORKDIR ${WLP_HOME}

# 公開ポート
EXPOSE 9080 9443

# Libertyサーバーの起動
CMD ["bin/server", "run", "defaultServer"]
```

## 9. compose.yaml

```yaml
services:

  liberty:

    # Dockerビルド設定
    build:
      context: .
      dockerfile: Dockerfile

    # Dockerイメージ名
    image: struts1-liberty:1.0

    # コンテナ名
    container_name: struts1-liberty

    # ローカル接続のみ許可
    ports:
      - "127.0.0.1:9080:9080"
      - "127.0.0.1:9443:9443"

    # リソース制限
    mem_limit: 2g
    cpus: 2.0

    # 環境変数
    environment:
      TZ: Asia/Tokyo
      keystore_password: ${KEYSTORE_PASSWORD}
      ltpa_keys_password: ${LTPA_KEYS_PASSWORD}

    # 自動再起動設定
    restart: "no"
```

## 10. パスワードと除外設定

### 10.1 環境変数ファイルの作成

キーストアおよびLTPA鍵のパスワードを生成する。

```bash
(
  umask 077

  openssl rand -hex 24 \
    | sed 's/^/KEYSTORE_PASSWORD=/' > .env

  openssl rand -hex 24 \
    | sed 's/^/LTPA_KEYS_PASSWORD=/' >> .env
)

chmod 600 .env
```

初回のみ実行する。

既存の鍵を利用する場合は、パスワードを不用意に再生成しないこと。

### 10.2 .gitignore

```gitignore
# ダウンロードパッケージ
packages/*.tar.gz
packages/*.zip

# ログファイル
*.log

# ビルド成果物
*.war

# セキュリティ設定
.env
```

### 10.3 .dockerignore

```dockerignore
.git
.gitignore
README.md

*.log
*.war

target/
build/
dist/

.env
```

### 10.4 セキュリティ上の注意事項

- `.env` はGit管理対象外とする。
- 環境変数はDocker管理権限を持つユーザーから参照可能である。
- 本番環境では適切なシークレット管理を検討する。
- 鍵の永続化および証明書管理は別途検討する。

## 11. ビルド・起動

### 11.1 Docker Compose設定の確認

```bash
docker compose config --quiet
```

### 11.2 Dockerイメージのビルド

```bash
docker compose build
```

### 11.3 コンテナの起動

```bash
docker compose up -d
```

### 11.4 コンテナの状態確認

```bash
docker compose ps -a
```

### 11.5 起動ログの確認

```bash
docker compose logs -f liberty
```

### 11.6 設定変更時の反映

Dockerfileやイメージ内にコピーする設定ファイルを変更した場合：

```bash
docker compose up -d --build
```

`compose.yaml` や `.env` のみ変更した場合：

```bash
docker compose up -d --force-recreate
```

## 12. 発生した問題と対応

| メッセージ | 原因・対応 | 結果 |
|---|---|---|
| Unable to access jarfile .../ws-server.jar | 非rootユーザーのアクセス権限不足と推定。`chmod -R a+rX` を追加 | 起動成功 |
| CWPKI0819I | キーストアパスワード未設定。環境変数を追加 | 最終ログで再発なし |
| CWWKS4118E | LTPA鍵パスワード未設定。環境変数を追加 | 最終ログで再発なし |
| CWWKS9660E | ORB用ユーザーレジストリ未設定。`basicRegistry` を追加 | 解消 |
| CWWKO0801E | `certificate_unknown`。自己署名証明書をクライアントが信頼しない場合に発生 | 証明書信頼設定は保留 |
| CWWKS3103W | BasicRegistryにユーザー未登録 | 認証検証対象外のため許容 |

### 12.1 初回起動エラー

初回のコンテナ起動時に以下のエラーが発生した。

```text
Error: Unable to access jarfile /opt/liberty/wlp/bin/tools/ws-server.jar
```

コンテナの終了状態：

| 項目 | 結果 |
|---|---|
| ExitCode | 1 |
| OOMKilled | false |

Dockerfileに以下の権限設定を追加することで起動に成功した。

```dockerfile
RUN useradd -r -u 10001 liberty \
    && chmod -R a+rX ${WLP_HOME} \
    && chown -R liberty:liberty ${WLP_USER_DIR}
```

権限変更前の個別ファイル権限は記録されていないため、厳密な原因特定までは行っていない。

## 13. 動作確認コマンド

### 13.1 コンテナ状態

```bash
docker compose ps
```

### 13.2 OSバージョン

```bash
docker compose exec liberty cat /etc/os-release
```

### 13.3 Javaバージョン

```bash
docker compose exec liberty java -version
```

### 13.4 Libertyバージョン

```bash
docker compose exec liberty \
  /opt/liberty/wlp/bin/productInfo version
```

### 13.5 実行ユーザー

```bash
docker compose exec liberty id
```

### 13.6 起動完了ログ

```bash
docker compose logs liberty | grep 'CWWKF0011I'
```

### 13.7 エラー・警告ログ

```bash
docker compose logs liberty | grep -E 'ERROR|WARNING'
```

### 13.8 HTTP接続確認

```bash
curl -I http://localhost:9080/
```

### 13.9 HTTPS接続確認

```bash
curl -kI https://localhost:9443/
```

> `curl -k` はローカル検証専用とする。
> 証明書の信頼性は検証されない。

### 13.10 Dockerイメージ確認

```bash
docker images
```

### 13.11 リソース使用量確認

```bash
docker stats --no-stream \
  struts1-liberty \
  struts1-tomcat9
```

## 14. 最終確認結果

### 14.1 起動完了ログ

```text
CWWKF0011I: The defaultServer server is ready to run a smarter planet. The defaultServer server started in 7.451 seconds.
```

### 14.2 警告ログ

```text
CWWKS3103W: There are no users defined for the BasicRegistry configuration of ID com.ibm.ws.security.registry.basic.config[basic].
```

### 14.3 動作確認結果

| 確認項目 | 結果 |
|---|---|
| コンテナ状態 | Up |
| OS | AlmaLinux 10.3 |
| Java | Eclipse Temurin 8u514-b01 |
| Liberty | Open Liberty 26.0.0.10 |
| HTTP接続 | 200 OK |
| HTTPS接続 | 200 OK（証明書検証なし） |
| 起動時間 | 7.451秒 |
| ERROR | 0件 |
| WARNING | 1件 |
| 非root実行 | 確認済み |

### 14.4 Java EEフィーチャー

Java EE 7フィーチャーの有効化を確認した。

| フィーチャー | バージョン |
|---|---|
| Java EE | 7.0 |
| Servlet | 3.1 |
| JSP | 2.3 |
| EJB | 3.2 |
| JPA | 2.1 |
| JMS | 2.0 |
| CDI | 1.2 |

### 14.5 実行ユーザー

```text
uid=10001(liberty) gid=998(liberty)
```

非rootユーザーでの実行を確認した。

## 15. Tomcatとの比較

### 15.1 実行環境・リソース比較

| 項目 | Tomcat 9.0.125 | Open Liberty 26.0.0.10 |
|---|---:|---:|
| OS | AlmaLinux 10.3 | AlmaLinux 10.3 |
| Java | Temurin 8u514 | Temurin 8u514 |
| イメージ容量 | 1.03GB | 3.31GB |
| Content Size | 326MB | 1.4GB |
| メモリ使用量 | 189.2MiB | 569MiB |
| メモリ使用率 | 9.24% | 27.79% |
| CPU瞬間値 | 0.16% | 1.38% |
| PIDS | 29 | 56 |
| 起動時間 | 0.473秒 | 7.451秒 |
| Java EE 7全体 | 非対応 | 対応 |

容量・リソース使用量は最終basicRegistry追加前の計測値である。

Open LibertyではJava EE 7全体を有効化しているため、Tomcatとは機能構成が異なる。

また、単発計測であり、正式な性能試験ではない。

### 15.2 Dockerイメージ容量

| 状態 | イメージ容量 |
|---|---:|
| 権限修正前 | 2.50GB |
| 権限修正後 | 3.31GB |

容量増加の要因として、以下が考えられる。

- COPYしたZIPアーカイブがイメージレイヤーに残っている。
- Javaアーカイブ展開後のコピー処理によってレイヤーが増加している。
- 再帰的な権限変更によってレイヤーが増加している。

将来的にはマルチステージビルド等を利用し、Dockerイメージの最適化を検討する。

## 16. Git登録

```bash
cd ~/workspace/LegacyJavaModernization

git add 06-Liberty-Migration/

git diff --cached --stat

git status --short

git commit -m "Open LibertyによるJava EE 7実行環境構築"

git push
```

コミット前に以下のファイルがステージングされていないことを確認する。

- `.env`
- `temurin8.tar.gz`
- `openliberty.zip`
- ログファイル
- WARファイル

本工程におけるGit登録結果は未確認。

## 17. 結論と次工程

### 17.1 検証結果

Open Liberty 26.0.0.10とTemurin 8によるDocker実行環境の構築が完了した。

| 検証項目 | 結果 |
|---|---|
| AlmaLinux 10環境構築 | 成功 |
| Temurin 8環境構築 | 成功 |
| Open Liberty環境構築 | 成功 |
| Java EE 7有効化 | 成功 |
| 非rootユーザー実行 | 成功 |
| HTTP接続 | 成功 |
| HTTPS接続 | 成功（証明書検証なし） |
| 認証機能 | 未検証 |
| 証明書の信頼性 | 未検証 |
| Struts1アプリケーション動作 | 未検証 |
| 負荷試験 | 未検証 |

### 17.2 次工程

次工程：[07-Server-Java25](../07-Server-Java25/README.md)

OS・Open Liberty・Java EE 7を維持した状態で、Java実行環境をTemurin 8からTemurin 25へ変更する。

| 項目 | 本工程 | 次工程 |
|---|---|---|
| OS | AlmaLinux 10 | AlmaLinux 10 |
| Java | Temurin 8 | Temurin 25 |
| Liberty | 26.0.0.10 | 26.0.0.10 |
| Java EE | 7.0 | 7.0 |
| HTTP公開ポート | 9080 | 9081（予定） |
| HTTPS公開ポート | 9443 | 9444（予定） |

Java 8版とJava 25版を並行起動し、実行環境およびリソース使用量を比較する。

---

本READMEの設定ソースは、検証時の最終提案を統合したものである。
実際のローカルファイルを直接取得したものではないため、コミット前に差分を確認すること。

[ルートREADMEに戻る](../README.md)
