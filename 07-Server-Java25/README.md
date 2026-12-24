
# 07-Server-Java25

## 1. 目的

06-Liberty-Migrationで構築したOpen Liberty環境を維持し、サーバー側のJavaをTemurin 8からTemurin 25へ移行する。

Java EE 7構成を維持した状態で、サーバーの起動、HTTP・HTTPS接続およびリソース使用量を確認する。

- 検証日：2026年12月24日
- WAR単体の動作確認：対象外
- Struts1のLiberty上での動作確認：対象外
- 検証対象：サーバー側Java 25への移行

## 2. 環境構成

### 2.1 移行前後の比較

| 項目 | 移行前 | 移行後 |
|---|---|---|
| OS | AlmaLinux 10.3 | AlmaLinux 10.3 |
| Java | Temurin 8u514-b01 | Temurin 25.0.5.1+2 LTS |
| Open Liberty | 26.0.0.10 | 26.0.0.10 |
| Java EE | 7.0 | 7.0 |
| HTTP公開ポート | 9080 | 9081 |
| HTTPS公開ポート | 9443 | 9444 |
| JVM初期ヒープ | 256MB | 256MB |
| JVM最大ヒープ | 1024MB | 1024MB |
| コンテナメモリ制限 | 2GiB | 2GiB |
| コンテナCPU制限 | 2コア | 2コア |

### 2.2 移行方針

OS、Open LibertyおよびJava EEのバージョンは変更せず、Java実行環境のみを変更する。

Java 8版とJava 25版を並行起動できるように、Dockerイメージ名、コンテナ名およびホスト側の公開ポートを変更する。

## 3. ディレクトリ構成

```text
07-Server-Java25/
├── README.md
├── Dockerfile
├── compose.yaml
├── .gitignore
├── .dockerignore
├── .env                    # Git登録対象外
├── config/
│   ├── server.xml
│   ├── server.env
│   └── jvm.options
└── packages/
    ├── openliberty.zip     # 約359MiB
    └── temurin25.tar.gz    # 約135MiB
```

`.env` およびダウンロードしたアーカイブはGit管理対象外とする。

## 4. 前工程からのコピー

### 4.1 ディレクトリの作成

```bash
cd ~/workspace/LegacyJavaModernization

mkdir -p 07-Server-Java25/config
mkdir -p 07-Server-Java25/packages

cd 07-Server-Java25
```

### 4.2 Docker関連ファイルのコピー

```bash
cp ../06-Liberty-Migration/{Dockerfile,compose.yaml,.gitignore,.dockerignore} .
```

### 4.3 Liberty設定ファイルのコピー

```bash
cp ../06-Liberty-Migration/config/* config/
```

### 4.4 Open Libertyアーカイブのコピー

```bash
cp ../06-Liberty-Migration/packages/openliberty.zip packages/
```

前工程で取得したOpen Libertyを再利用する。

セキュリティ設定ファイルである `.env` はコピーせず、本工程で新規作成する。

## 5. Temurin 25の取得

### 5.1 Javaアーカイブのダウンロード

```bash
cd packages

wget -O temurin25.tar.gz \
  'https://api.adoptium.net/v3/binary/version/jdk-25.0.5.1%2B2/linux/x64/jdk/hotspot/normal/eclipse'
```

### 5.2 アーカイブの確認

```bash
ls -lh

gzip -t temurin25.tar.gz

cd ..
```

取得結果：

| 項目 | 結果 |
|---|---|
| Java | Eclipse Temurin 25 |
| バージョン | 25.0.5.1+2 LTS |
| ファイル名 | temurin25.tar.gz |
| ファイルサイズ | 141,362,230バイト |
| ファイル容量 | 約135MiB |
| gzip検査 | 正常 |

gzip検査はアーカイブの破損を確認するものであり、配布元の署名やハッシュによる真正性確認とは異なる。

### 5.3 Open Libertyの再取得

前工程のアーカイブが存在しない場合は、以下のコマンドで取得する。

```bash
wget -O packages/openliberty.zip \
  https://repo.maven.apache.org/maven2/io/openliberty/openliberty-runtime/26.0.0.10/openliberty-runtime-26.0.0.10.zip
```

アーカイブの確認：

```bash
unzip -tq packages/openliberty.zip
```

## 6. 設定変更

### 6.1 Java実行環境の変更

Dockerfileおよびserver.envのJava実行環境を変更する。

```bash
sed -i 's/temurin8/temurin25/g' \
  Dockerfile \
  config/server.env
```

### 6.2 Docker Compose設定の変更

```bash
sed -i \
  -e 's/struts1-liberty/struts1-liberty-java25/g' \
  -e 's/127.0.0.1:9080:9080/127.0.0.1:9081:9080/g' \
  -e 's/127.0.0.1:9443:9443/127.0.0.1:9444:9443/g' \
  compose.yaml
```

変更内容：

| 項目 | 変更前 | 変更後 |
|---|---|---|
| JAVA_HOME | /opt/java/temurin8 | /opt/java/temurin25 |
| Javaアーカイブ | temurin8.tar.gz | temurin25.tar.gz |
| イメージ名 | struts1-liberty:1.0 | struts1-liberty-java25:1.0 |
| コンテナ名 | struts1-liberty | struts1-liberty-java25 |
| HTTP公開ポート | 9080 | 9081 |
| HTTPS公開ポート | 9443 | 9444 |

上記の置換コマンドは、前工程からコピーした直後に一度だけ実行する。

再実行すると、イメージ名やコンテナ名が重複して置換される可能性がある。

## 7. Dockerfile

```dockerfile
# ベースOS
FROM almalinux:10

# Java・Libertyの環境変数設定
ENV JAVA_HOME=/opt/java/temurin25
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
ADD packages/temurin25.tar.gz /tmp/java/

RUN cp -a /tmp/java/*/. ${JAVA_HOME}/ \
    && rm -rf /tmp/java

# Libertyアーカイブのコピー
COPY packages/openliberty.zip /tmp/openliberty.zip

# Libertyアーカイブの展開
RUN unzip -q /tmp/openliberty.zip -d /opt/liberty \
    && rm -f /tmp/openliberty.zip

# Libertyサーバーの作成
RUN ${WLP_HOME}/bin/server create defaultServer

# Liberty設定ファイルのコピー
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

## 8. compose.yaml

```yaml
services:

  liberty:

    # Dockerビルド設定
    build:
      context: .
      dockerfile: Dockerfile

    # Dockerイメージ名
    image: struts1-liberty-java25:1.0

    # コンテナ名
    container_name: struts1-liberty-java25

    # ローカル接続のみ許可
    # Java 8版とのポート競合を回避
    ports:
      - "127.0.0.1:9081:9080"
      - "127.0.0.1:9444:9443"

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

コンテナ内部のHTTP・HTTPSポートは変更せず、ホスト側の公開ポートのみ変更する。

## 9. Liberty設定

### 9.1 server.xml

ファイル：`config/server.xml`

前工程から変更なし。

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

### 9.2 server.env

ファイル：`config/server.env`

Java実行環境をTemurin 25へ変更する。

```properties
# Java実行環境
JAVA_HOME=/opt/java/temurin25

# Libertyユーザーディレクトリ
WLP_USER_DIR=/opt/liberty/wlp/usr
```

### 9.3 jvm.options

ファイル：`config/jvm.options`

前工程から変更なし。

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

設定内容：

| 項目 | 設定値 |
|---|---|
| JVM初期ヒープ | 256MB |
| JVM最大ヒープ | 1024MB |
| 文字コード | UTF-8 |
| タイムゾーン | Asia/Tokyo |

## 10. セキュリティ設定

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

初回構築時のみ実行する。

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

- 実際のパスワードはREADMEやGitに記録しない。
- `.env` はGit管理対象外とする。
- Docker環境変数はDocker管理権限を持つユーザーから参照可能である。
- 本番環境では適切なシークレット管理を検討する。
- 鍵の永続化および証明書管理は別途検討する。

## 11. ビルド・起動

### 11.1 Java設定の確認

```bash
grep -n 'temurin' Dockerfile

grep -Rn 'temurin8' Dockerfile config/ compose.yaml
```

Java 8の設定が残存していないことを確認する。

2つ目のgrepコマンドで何も表示されなければ、Java 8の設定は残存していない。

### 11.2 Docker Compose設定の確認

```bash
docker compose config --quiet
```

### 11.3 Dockerイメージのビルド

```bash
docker compose build
```

### 11.4 コンテナの起動

```bash
docker compose up -d
```

### 11.5 コンテナ状態の確認

```bash
docker compose ps -a
```

### 11.6 起動ログの確認

```bash
docker compose logs -f liberty
```

ログ監視を終了する場合は、Ctrl+Cを押す。

コンテナ自体は停止しない。

### 11.7 設定変更時の反映

Dockerfileやイメージ内にコピーする設定ファイルを変更した場合：

```bash
docker compose up -d --build
```

`compose.yaml` や `.env` のみ変更した場合：

```bash
docker compose up -d --force-recreate
```

### 11.8 コンテナの停止

```bash
docker compose down
```

## 12. 検証コマンド

### 12.1 コンテナ状態

```bash
docker compose ps
```

### 12.2 OSバージョン

```bash
docker compose exec liberty cat /etc/os-release
```

### 12.3 Javaバージョン

```bash
docker compose exec liberty java -version
```

### 12.4 Libertyバージョン

```bash
docker compose exec liberty \
  /opt/liberty/wlp/bin/productInfo version
```

### 12.5 実行ユーザー

```bash
docker compose exec liberty id
```

### 12.6 起動完了ログ

```bash
docker compose logs liberty | grep 'CWWKF0011I'
```

### 12.7 エラー・警告ログ

```bash
docker compose logs liberty | grep -E 'ERROR|WARNING'
```

### 12.8 HTTP接続確認

```bash
curl -I http://localhost:9081/
```

### 12.9 HTTPS接続確認

```bash
curl -kI https://localhost:9444/
```

> `curl -k` はローカル検証専用とする。
> 証明書の信頼性は検証されない。

### 12.10 Dockerイメージ確認

```bash
docker images
```

### 12.11 リソース使用量確認

```bash
docker stats --no-stream \
  struts1-tomcat9 \
  struts1-liberty \
  struts1-liberty-java25
```

比較対象となる3つのコンテナを起動した状態で実行する。

## 13. 最終検証結果

### 13.1 Javaバージョン

```text
openjdk version "25.0.5.1" 2026-11-17 LTS
OpenJDK Runtime Environment Temurin-25.0.5.1+2 (build 25.0.5.1+2-LTS)
OpenJDK 64-Bit Server VM Temurin-25.0.5.1+2 (build 25.0.5.1+2-LTS, mixed mode, sharing)
```

Temurin 25によるサーバー起動を確認した。

### 13.2 Open Libertyバージョン

```text
Product name: Open Liberty
Product version: 26.0.0.10
Product edition: Open
```

前工程と同一バージョンのOpen Libertyで起動していることを確認した。

### 13.3 実行ユーザー

```text
uid=10001(liberty) gid=998(liberty) groups=998(liberty)
```

非rootユーザーでの実行を確認した。

### 13.4 起動完了ログ

```text
CWWKF0011I: The defaultServer server is ready to run a smarter planet. The defaultServer server started in 9.099 seconds.
```

### 13.5 動作確認結果

| 確認項目 | 結果 |
|---|---|
| コンテナ状態 | Up |
| OS | AlmaLinux 10.3 (Mauve Lion) |
| Java | Temurin 25.0.5.1+2 LTS |
| Open Liberty | 26.0.0.10 |
| Java EE | 7.0 |
| HTTP接続 | 200 OK |
| HTTPS接続 | 200 OK（証明書検証なし） |
| 起動時間 | 9.099秒 |
| ERROR抽出 | 0件 |
| WARNING抽出 | 1件 |
| 非root実行 | 確認済み |
| イメージID | 22aaaf3116d8 |

HTTP・HTTPS応答確認時刻：

- GMT：2026年12月24日 11:41:12
- JST：2026年12月24日 20:41:12

## 14. エラー・警告対応

### 14.1 発生した問題と対応

| メッセージ | 原因・対応 | 結果 |
|---|---|---|
| ENV: command not found | Dockerfileの命令をシェルで実行したため | Dockerfileの設定を確認 |
| CWWKS3103W | BasicRegistryにユーザー未登録 | 認証検証対象外のため許容 |

### 14.2 Dockerfile命令の誤実行

以下のエラーが発生した。

```text
ENV: command not found
```

Dockerfileの `ENV` 命令は、Linuxシェル上で直接実行するコマンドではない。

Dockerfileの置換自体は正常に行われており、grepコマンドによって設定内容を確認した。

### 14.3 ユーザーレジストリの警告

```text
CWWKS3103W: There are no users defined for the BasicRegistry configuration of ID com.ibm.ws.security.registry.basic.config[basic].
```

BasicRegistryにユーザーが登録されていないことによる警告である。

本工程では認証機能を検証対象としていないため、許容する。

### 14.4 前工程から引き継いだ対策

- LibertyのJARファイルに対するアクセス権限設定
- 非rootユーザーによる実行
- キーストアパスワードの設定
- LTPA鍵パスワードの設定
- BasicRegistryの設定

前工程で実施した対策を引き継いだ結果、今回の抽出ログでは新たなERRORは確認されなかった。

## 15. 3環境比較

### 15.1 実行環境の比較

| 項目 | Tomcat 9 + Java 8 | Liberty + Java 8 | Liberty + Java 25 |
|---|---|---|---|
| OS | AlmaLinux 10.3 | AlmaLinux 10.3 | AlmaLinux 10.3 |
| Java | Temurin 8 | Temurin 8 | Temurin 25 |
| APサーバー | Tomcat 9.0.125 | Open Liberty 26.0.0.10 | Open Liberty 26.0.0.10 |
| Java EE 7全体 | 非対応 | 対応 | 対応 |
| HTTP公開ポート | 8081 | 9080 | 9081 |
| JVM初期ヒープ | 256MB | 256MB | 256MB |
| JVM最大ヒープ | 1024MB | 1024MB | 1024MB |
| コンテナメモリ制限 | 2GiB | 2GiB | 2GiB |
| コンテナCPU制限 | 2コア | 2コア | 2コア |

### 15.2 リソース使用量の比較

| 項目 | Tomcat 9 + Java 8 | Liberty + Java 8 | Liberty + Java 25 |
|---|---:|---:|---:|
| イメージ容量（DISK USAGE） | 1.03GB | 3.31GB | 3.61GB |
| CONTENT SIZE | 326MB | 1.4GB | 1.48GB |
| メモリ使用量 | 188.8MiB | 575.4MiB | 399.1MiB |
| メモリ使用率 | 9.22% | 28.10% | 19.49% |
| CPU瞬間値 | 0.15% | 0.34% | 5.89% |
| PIDS（プロセス・スレッド） | 29 | 55 | 69 |
| 起動時間 | 0.473秒 | 7.451秒 | 9.099秒 |

### 15.3 Java 8版とJava 25版の比較

Open LibertyのバージョンおよびJava EE構成を維持した状態で、Java実行環境を変更した場合の比較結果を以下に示す。

| 項目 | Java 8 | Java 25 | 増減 |
|---|---:|---:|---:|
| イメージ容量 | 3.31GB | 3.61GB | +0.30GB |
| メモリ使用量 | 575.4MiB | 399.1MiB | -176.3MiB |
| メモリ使用率 | 28.10% | 19.49% | -8.61ポイント |
| PIDS | 55 | 69 | +14 |
| 起動時間 | 7.451秒 | 9.099秒 | +1.648秒 |

### 15.4 増減率

| 項目 | 増減率 |
|---|---:|
| イメージ容量 | 約9.1%増加 |
| メモリ使用量 | 約30.6%減少 |
| PIDS | 約25.5%増加 |
| 起動時間 | 約22.1%増加 |

今回の計測では、Java 25版のメモリ使用量がJava 8版より少ない結果となった。

一方、イメージ容量および起動時間は増加した。

### 15.5 計測結果に関する注意事項

今回のリソース使用量は単発計測である。

起動後の経過時間や負荷条件を統一していないため、Java 25への移行による性能改善・劣化を断定するものではない。

また、TomcatとOpen Libertyでは有効化されている機能構成が異なるため、単純な性能比較はできない。

Dockerイメージには共有レイヤーが存在するため、各イメージの表示容量を合計した値は、実際のディスク消費量と一致しない場合がある。

Dockerfileのレイヤー最適化および正式な負荷試験は、本工程の対象外とする。

## 16. Git登録

### 16.1 ステージング

```bash
cd ~/workspace/LegacyJavaModernization

git add 07-Server-Java25/

git diff --cached --stat

git status --short
```

コミット前に、以下のファイルがステージングされていないことを確認する。

- `.env`
- `openliberty.zip`
- `temurin25.tar.gz`
- ログファイル
- WARファイル

### 16.2 コミット・プッシュ

```bash
git commit -m "Open LibertyのサーバーJava 25移行"

git push
```

### 16.3 Git状態の確認

```bash
git status
```

本工程完了時点におけるGit登録結果は未確認。

## 17. 結論・残課題

### 17.1 検証結果

Open Liberty 26.0.0.10とTemurin 25によるDocker実行環境の構築、起動および接続確認が完了した。

OS、Open LibertyおよびJava EE 7の構成を維持した状態で、サーバー側Javaを8から25へ移行できることを確認した。

| 検証項目 | 結果 |
|---|---|
| AlmaLinux 10環境の維持 | 成功 |
| Temurin 25環境構築 | 成功 |
| Open Liberty環境の維持 | 成功 |
| Java EE 7構成の維持 | 成功 |
| 非rootユーザー実行 | 成功 |
| HTTP接続 | 成功 |
| HTTPS接続 | 成功（証明書検証なし） |
| Java 8版との並行起動 | 成功 |
| リソース使用量の取得 | 成功 |
| WAR単体動作確認 | 対象外 |
| Struts1アプリケーション動作 | 未検証 |
| 認証機能 | 未検証 |
| DB連携 | 未検証 |
| 証明書の信頼性 | 未検証 |
| 負荷・性能試験 | 未検証 |

### 17.2 基本環境構築の進捗

| 工程 | 検証内容 | 状態 |
|---|---|---|
| 01-Basic-Project | Struts1基本プロジェクト構築 | 完了 |
| 02-Build-Migration | AntからMavenへの移行 | 完了 |
| 03-Client-Java25 | Java 25向けビルド環境構築 | 完了 |
| 04-Linux-Environment | Linux実行環境の構築 | 完了 |
| 05-Docker-Environment | Docker実行環境の構築 | 完了 |
| 06-Liberty-Migration | Open Libertyへの移行 | 完了 |
| 07-Server-Java25 | サーバー側Java 25への移行 | 完了 |

基本環境構築に関する全7工程が完了した。

なお、Gradleへの移行は今回の検証対象外とする。

### 17.3 残課題

- Struts1アプリケーションのOpen Liberty上での動作確認
- 業務機能の互換性確認
- 認証・セッション管理の検証
- データベース接続の検証
- 証明書および秘密情報の管理
- Dockerイメージの容量最適化
- 負荷試験および性能比較
- Git登録およびルートREADMEへの総括

本工程の検証結果は、業務アプリケーション全体の互換性を保証するものではない。

## 18. 次工程

次工程：[08-Application-Deployment](../08-Application-Deployment/README.md)

本工程で作成したDockerイメージを再利用し、Java 25向けにビルドしたStruts1アプリケーションをOpen Libertyへデプロイする。

| 項目 | 設定 |
|---|---|
| OS | AlmaLinux 10 |
| Java | Temurin 25 |
| APサーバー | Open Liberty 26.0.0.10 |
| Java EE | 7.0 |
| Dockerイメージ | struts1-liberty-java25:1.0 |
| アプリケーション | struts1-maven-java25.war |
| デプロイ方式 | dropinsディレクトリへの配置 |
| Dockerイメージの再ビルド | 不要 |

Open Liberty上でStruts1アプリケーションが正常に起動し、HTTP経由でアクセスできることを確認する。

---

本READMEの設定ソースは、検証時の最終提案を基に再構成したものである。
実際のローカルファイルとの差分は、Git登録前に確認すること。

[ルートREADMEに戻る](../README.md)
