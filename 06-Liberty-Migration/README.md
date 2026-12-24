\# 06-Liberty-Migration



\## 1. 目的



AlmaLinux 10・Temurin 8・Dockerを維持し、Tomcat 9からOpen Libertyへ移行するための実行環境を構築する。Java EE 7（javax名前空間）を有効化し、次工程のJava 25移行の比較基準とする。



検証日：2026年12月24日。WAR単体の動作確認およびStruts1のLiberty上での動作確認は対象外。



\## 2. 環境



| 項目 | 設定 |

|---|---|

| ホスト | WSL2 Ubuntu 24.04 / Docker |

| OS | AlmaLinux 10.3 |

| Java | Eclipse Temurin 8u514-b01 |

| Liberty | Open Liberty 26.0.0.10（All GA Features） |

| Java EE | 7.0（Servlet 3.1、JSP 2.3等） |

| 実行ユーザー | liberty / UID 10001 / GID 998 |

| HTTP / HTTPS | 127.0.0.1:9080 / 127.0.0.1:9443 |

| JVMヒープ | 初期256MB、最大1024MB |

| コンテナ制限 | 2GiB、CPU 2コア |



\## 3. ディレクトリ構成



```text

06-Liberty-Migration/

├── README.md

├── Dockerfile

├── compose.yaml

├── .env                 # Git登録対象外

├── .gitignore

├── .dockerignore

├── config/

│   ├── server.xml

│   ├── server.env

│   └── jvm.options

└── packages/

&nbsp;   ├── temurin8.tar.gz   # 99M

&nbsp;   └── openliberty.zip   # 359M

```



\## 4. 構築準備



```bash

cd ~/workspace/ServerReplaceOpenLiberty/06-Liberty-Migration

mkdir -p config packages

cp ../05-Docker-Environment/packages/temurin8.tar.gz packages/

wget -O packages/openliberty.zip https://repo.maven.apache.org/maven2/io/openliberty/openliberty-runtime/26.0.0.10/openliberty-runtime-26.0.0.10.zip

unzip -tq packages/openliberty.zip

```



ZIPの検査結果：`No errors detected in compressed data of openliberty.zip.`



\## 5. server.xml



```xml

<?xml version="1.0" encoding="UTF-8"?>

<server description="Struts1 Liberty Server">

&nbsp;   <!-- Java EE 7の機能を有効化 -->

&nbsp;   <featureManager>

&nbsp;       <feature>javaee-7.0</feature>

&nbsp;   </featureManager>

&nbsp;   <!-- HTTP・HTTPS接続設定 -->

&nbsp;   <httpEndpoint id="defaultHttpEndpoint" host="\*"

&nbsp;       httpPort="9080" httpsPort="9443" />

&nbsp;   <!-- ORB用ユーザーレジストリ（認証検証対象外のためユーザーなし） -->

&nbsp;   <basicRegistry id="basic" realm="BasicRealm" />

&nbsp;   <!-- アプリケーションの自動検出設定 -->

&nbsp;   <applicationMonitor updateTrigger="polled" pollingRate="500ms" />

&nbsp;   <!-- ログ出力設定 -->

&nbsp;   <logging consoleLogLevel="INFO" maxFileSize="20" maxFiles="5" />

</server>

```



\## 6. server.env



```bash

\# Java実行環境

JAVA\_HOME=/opt/java/temurin8

\# Libertyユーザーディレクトリ

WLP\_USER\_DIR=/opt/liberty/wlp/usr

```



\## 7. jvm.options



```text

\# JVM初期ヒープサイズ

-Xms256m

\# JVM最大ヒープサイズ

-Xmx1024m

\# 文字コード設定

-Dfile.encoding=UTF-8

\# タイムゾーン設定

-Duser.timezone=Asia/Tokyo

```



\## 8. Dockerfile



```dockerfile

\# ベースOS

FROM almalinux:10



\# Java・Libertyの環境変数設定

ENV JAVA\_HOME=/opt/java/temurin8

ENV WLP\_HOME=/opt/liberty/wlp

ENV WLP\_USER\_DIR=/opt/liberty/wlp/usr

ENV PATH="${JAVA\_HOME}/bin:${WLP\_HOME}/bin:${PATH}"



\# 必要なOSパッケージのインストール

RUN dnf install -y tar gzip unzip fontconfig shadow-utils tzdata \\

&nbsp;   \&\& dnf clean all \\

&nbsp;   \&\& rm -rf /var/cache/dnf



\# インストールディレクトリの作成

RUN mkdir -p ${JAVA\_HOME} /opt/liberty



\# Javaアーカイブの展開

ADD packages/temurin8.tar.gz /tmp/java/

RUN cp -a /tmp/java/\*/. ${JAVA\_HOME}/ \\

&nbsp;   \&\& rm -rf /tmp/java



\# Libertyアーカイブの展開

COPY packages/openliberty.zip /tmp/openliberty.zip

RUN unzip -q /tmp/openliberty.zip -d /opt/liberty \\

&nbsp;   \&\& rm -f /tmp/openliberty.zip



\# Libertyサーバーの作成

RUN ${WLP\_HOME}/bin/server create defaultServer



\# 設定ファイルのコピー

COPY config/server.xml ${WLP\_USER\_DIR}/servers/defaultServer/server.xml

COPY config/server.env ${WLP\_USER\_DIR}/servers/defaultServer/server.env

COPY config/jvm.options ${WLP\_USER\_DIR}/servers/defaultServer/jvm.options



\# 非rootユーザーの作成とアクセス権限の設定

RUN useradd -r -u 10001 liberty \\

&nbsp;   \&\& chmod -R a+rX ${WLP\_HOME} \\

&nbsp;   \&\& chown -R liberty:liberty ${WLP\_USER\_DIR}



USER liberty

WORKDIR ${WLP\_HOME}

EXPOSE 9080 9443

CMD \["bin/server", "run", "defaultServer"]

```



\## 9. compose.yaml



```yaml

services:

&nbsp; liberty:

&nbsp;   # Dockerビルド設定

&nbsp;   build:

&nbsp;     context: .

&nbsp;     dockerfile: Dockerfile

&nbsp;   image: struts1-liberty:1.0

&nbsp;   container\_name: struts1-liberty

&nbsp;   # ローカル接続のみ許可

&nbsp;   ports:

&nbsp;     - "127.0.0.1:9080:9080"

&nbsp;     - "127.0.0.1:9443:9443"

&nbsp;   mem\_limit: 2g

&nbsp;   cpus: 2.0

&nbsp;   # セキュリティ設定は環境変数から取得

&nbsp;   environment:

&nbsp;     TZ: Asia/Tokyo

&nbsp;     keystore\_password: ${KEYSTORE\_PASSWORD}

&nbsp;     ltpa\_keys\_password: ${LTPA\_KEYS\_PASSWORD}

&nbsp;   restart: "no"

```



\## 10. パスワードと除外設定



初回のみ実行する。既存の鍵を利用する場合はパスワードを不用意に再生成しない。



```bash

(umask 077; openssl rand -hex 24 | sed 's/^/KEYSTORE\_PASSWORD=/' > .env

openssl rand -hex 24 | sed 's/^/LTPA\_KEYS\_PASSWORD=/' >> .env)

chmod 600 .env

```



`.gitignore`:



```text

packages/\*.tar.gz

packages/\*.zip

\*.log

\*.war

.env

```



`.dockerignore`:



```text

.git

.gitignore

README.md

\*.log

\*.war

target/

build/

dist/

.env

```



環境変数はDocker管理権限のあるユーザーから参照可能。本番では適切なシークレット管理、鍵の永続化・証明書管理を別途検討する。



\## 11. ビルド・起動



```bash

docker compose config --quiet

docker compose build

docker compose up -d

docker compose ps -a

docker compose logs -f liberty

```



設定ファイル変更時は再ビルドする。compose.yamlや.envのみ変更した場合は `docker compose up -d --force-recreate` で反映できる。



\## 12. 発生した問題と対応



| メッセージ | 原因・対応 | 結果 |

|---|---|---|

| Unable to access jarfile .../ws-server.jar | 非rootユーザーのアクセス権限不足と推定。chmod -R a+rXを追加 | 起動成功 |

| CWPKI0819I | キーストアパスワード未設定。環境変数追加 | 最終ログで再発なし |

| CWWKS4118E | LTPA鍵パスワード未設定。環境変数追加 | 最終ログで再発なし |

| CWWKS9660E | ORB用ユーザーレジストリ未設定。basicRegistry追加 | 解消 |

| CWWKO0801E | certificate\_unknown。自己署名証明書をクライアントが信頼しない場合に発生 | 証明書信頼設定は保留 |

| CWWKS3103W | BasicRegistryにユーザー未登録 | 認証検証対象外のため許容 |



初回のコンテナ終了コードは1、OOMKilled=false。権限変更前の個別ファイル権限は記録されていないため、厳密な原因特定までは行っていない。



\## 13. 動作確認コマンド



```bash

docker compose ps

docker compose exec liberty cat /etc/os-release

docker compose exec liberty java -version

docker compose exec liberty /opt/liberty/wlp/bin/productInfo version

docker compose exec liberty id

docker compose logs liberty | grep 'CWWKF0011I'

docker compose logs liberty | grep -E 'ERROR|WARNING'

curl -I http://localhost:9080/

curl -kI https://localhost:9443/

docker images

docker stats --no-stream struts1-liberty struts1-tomcat9

```



`curl -k` はローカル検証専用。証明書の信頼性を検証しない。



\## 14. 最終確認結果



```text

CWWKF0011I: The defaultServer server is ready to run a smarter planet. The defaultServer server started in 7.451 seconds.

CWWKS3103W: There are no users defined for the BasicRegistry configuration of ID com.ibm.ws.security.registry.basic.config\[basic].

```



\- コンテナ：Up

\- HTTP：200 OK

\- HTTPS：200 OK（証明書検証なし）

\- 最終確認時のERROR：0件、WARNING：1件

\- Java EE 7フィーチャーの有効化を確認（Servlet 3.1、JSP 2.3、EJB 3.2、JPA 2.1、JMS 2.0、CDI 1.2等）

\- 非root実行を確認：uid=10001(liberty) gid=998(liberty)



\## 15. Tomcatとの比較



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



容量・リソース使用量は最終basicRegistry追加前の計測値。LibertyはJava EE 7全体を有効化しており、Tomcatとは機能構成が異なる。単発計測であり性能試験ではない。



権限修正前のLibertyイメージは2.50GB、修正後は3.31GB。COPYしたZIPや展開後のコピー、再帰的な権限変更によるレイヤー増加が容量増加の候補。将来はマルチステージビルド等で最適化する。



\## 16. Git登録



```bash

cd ~/workspace/ServerReplaceOpenLiberty

git add 06-Liberty-Migration/

git diff --cached --stat

git status --short

git commit -m "Open LibertyによるJava EE 7実行環境構築"

git push

```



.envおよびアーカイブがステージングされていないことを確認してからコミットする。Git登録は未確認。



\## 17. 結論と次工程



Open Liberty 26.0.0.10とTemurin 8によるDocker実行環境の構築完了。認証、証明書の信頼性、Struts1のLiberty上での動作、負荷試験は未検証。



次工程：07-Server-Java25。OS・Liberty・Java EE 7を維持し、Temurin 25へ変更する。HTTP 9081、HTTPS 9444を公開ポート候補とし、Java 8版と並行起動して比較する。



本READMEの設定ソースは会話中の最終提案を統合したもの。実際のローカルファイルを直接取得したものではないため、コミット前に差分を確認すること。



