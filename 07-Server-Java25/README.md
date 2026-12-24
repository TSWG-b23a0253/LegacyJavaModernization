\# 07-Server-Java25



\## 1. 目的



06-Liberty-Migrationで構築したOpen Liberty環境を維持し、サーバー側のJavaをTemurin 8からTemurin 25へ移行する。Java EE 7構成を維持し、起動・HTTP/HTTPS接続・リソース使用量を確認する。WAR単体およびStruts1アプリケーションのLiberty上での動作検証は対象外とする。



検証日：2026年12月24日



\## 2. 環境構成



| 項目 | 移行前 | 移行後 |

|---|---|---|

| OS | AlmaLinux 10.3 | AlmaLinux 10.3 |

| Java | Temurin 8u514-b01 | Temurin 25.0.5.1+2 LTS |

| Open Liberty | 26.0.0.10 | 26.0.0.10 |

| Java EE構成 | 7.0 | 7.0 |

| HTTP公開ポート | 9080 | 9081 |

| HTTPS公開ポート | 9443 | 9444 |

| JVMヒープ | 256～1024MB | 同左 |

| コンテナ制限 | 2GiB、2 CPU | 同左 |



\## 3. ディレクトリ構成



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

&nbsp;   ├── openliberty.zip     # 359MiB程度、Git登録対象外

&nbsp;   └── temurin25.tar.gz    # 135MiB程度、Git登録対象外

```



\## 4. 前工程からのコピー



```bash

cd ~/workspace/ServerReplaceOpenLiberty/07-Server-Java25

mkdir -p config packages

cp ../06-Liberty-Migration/{Dockerfile,compose.yaml,.gitignore,.dockerignore} .

cp ../06-Liberty-Migration/config/\* config/

cp ../06-Liberty-Migration/packages/openliberty.zip packages/

```



.envはコピーしない。



\## 5. Temurin 25の取得



```bash

cd packages

wget -O temurin25.tar.gz \\

&nbsp; 'https://api.adoptium.net/v3/binary/version/jdk-25.0.5.1%2B2/linux/x64/jdk/hotspot/normal/eclipse'

ls -lh

gzip -t temurin25.tar.gz

cd ..

```



取得結果：141,362,230バイト（約135MiB）、gzip検査正常。gzip検査は配布元の署名・ハッシュによる真正性確認とは異なる。



Open Libertyの取得元（前工程と同じ）：



```bash

wget -O packages/openliberty.zip https://repo.maven.apache.org/maven2/io/openliberty/openliberty-runtime/26.0.0.10/openliberty-runtime-26.0.0.10.zip

```



\## 6. 設定変更



```bash

sed -i 's/temurin8/temurin25/g' Dockerfile config/server.env

sed -i \\

&nbsp; -e 's/struts1-liberty/struts1-liberty-java25/g' \\

&nbsp; -e 's/127.0.0.1:9080:9080/127.0.0.1:9081:9080/g' \\

&nbsp; -e 's/127.0.0.1:9443:9443/127.0.0.1:9444:9443/g' \\

&nbsp; compose.yaml

```



上記置換は前工程からコピーした直後に一度だけ実行する。再実行するとコンテナ名等が重複置換される可能性がある。



\## 7. Dockerfile



会話中の前工程の最終構成を基に再構成した全ソース。実ファイルとの差分は登録前に確認する。



```dockerfile

\# ベースOS

FROM almalinux:10



\# Java・Libertyの環境変数設定

ENV JAVA\_HOME=/opt/java/temurin25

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

ADD packages/temurin25.tar.gz /tmp/java/

RUN cp -a /tmp/java/\*/. ${JAVA\_HOME}/ \\

&nbsp;   \&\& rm -rf /tmp/java



\# Libertyアーカイブのコピー・展開

COPY packages/openliberty.zip /tmp/openliberty.zip

RUN unzip -q /tmp/openliberty.zip -d /opt/liberty \\

&nbsp;   \&\& rm -f /tmp/openliberty.zip



\# Libertyサーバーの作成

RUN ${WLP\_HOME}/bin/server create defaultServer



\# Liberty設定ファイルのコピー

COPY config/server.xml ${WLP\_USER\_DIR}/servers/defaultServer/server.xml

COPY config/server.env ${WLP\_USER\_DIR}/servers/defaultServer/server.env

COPY config/jvm.options ${WLP\_USER\_DIR}/servers/defaultServer/jvm.options



\# 非root実行ユーザーの作成と権限設定

RUN useradd -r -u 10001 liberty \\

&nbsp;   \&\& chmod -R a+rX ${WLP\_HOME} \\

&nbsp;   \&\& chown -R liberty:liberty ${WLP\_USER\_DIR}



USER liberty

WORKDIR ${WLP\_HOME}

EXPOSE 9080 9443

CMD \["bin/server", "run", "defaultServer"]

```



\## 8. compose.yaml



```yaml

services:

&nbsp; liberty:

&nbsp;   # Dockerビルド設定

&nbsp;   build:

&nbsp;     context: .

&nbsp;     dockerfile: Dockerfile

&nbsp;   # イメージ名・コンテナ名

&nbsp;   image: struts1-liberty-java25:1.0

&nbsp;   container\_name: struts1-liberty-java25

&nbsp;   # ホスト側のみポートを変更

&nbsp;   ports:

&nbsp;     - "127.0.0.1:9081:9080"

&nbsp;     - "127.0.0.1:9444:9443"

&nbsp;   # リソース制限

&nbsp;   mem\_limit: 2g

&nbsp;   cpus: 2.0

&nbsp;   # 環境変数

&nbsp;   environment:

&nbsp;     TZ: Asia/Tokyo

&nbsp;     keystore\_password: ${KEYSTORE\_PASSWORD}

&nbsp;     ltpa\_keys\_password: ${LTPA\_KEYS\_PASSWORD}

&nbsp;   restart: "no"

```



\## 9. Liberty設定



\### config/server.xml（前工程から変更なし）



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

&nbsp;   <!-- ユーザーレジストリ設定 -->

&nbsp;   <basicRegistry id="basic" realm="BasicRealm" />

&nbsp;   <!-- アプリケーションの自動検出設定 -->

&nbsp;   <applicationMonitor updateTrigger="polled" pollingRate="500ms" />

&nbsp;   <!-- ログ出力設定 -->

&nbsp;   <logging consoleLogLevel="INFO" maxFileSize="20" maxFiles="5" />

</server>

```



\### config/server.env



```properties

\# Java実行環境

JAVA\_HOME=/opt/java/temurin25

\# Libertyユーザーディレクトリ

WLP\_USER\_DIR=/opt/liberty/wlp/usr

```



\### config/jvm.options（変更なし）



```properties

\# JVM初期ヒープサイズ

-Xms256m

\# JVM最大ヒープサイズ

-Xmx1024m

\# 文字コード設定

-Dfile.encoding=UTF-8

\# タイムゾーン設定

-Duser.timezone=Asia/Tokyo

```



\## 10. セキュリティ設定



```bash

openssl rand -hex 24 | sed 's/^/KEYSTORE\_PASSWORD=/' > .env

openssl rand -hex 24 | sed 's/^/LTPA\_KEYS\_PASSWORD=/' >> .env

chmod 600 .env

```



初回構築時のみ生成する。実際のパスワードはREADME・Gitに記録しない。Docker環境変数はDockerへのアクセス権限を持つ利用者から参照可能なため、本番環境向けの秘密管理とは区別する。



\### .gitignore



```gitignore

packages/\*.tar.gz

packages/\*.zip

\*.log

\*.war

.env

```



\### .dockerignore



```gitignore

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



\## 11. ビルド・起動



```bash

grep -n 'temurin' Dockerfile

grep -Rn 'temurin8' Dockerfile config/ compose.yaml

\# Java 8設定の残存なし（grep出力なし）を確認



docker compose config --quiet

docker compose build

docker compose up -d

docker compose ps -a

docker compose logs -f liberty

```



ログ追跡はCtrl+Cで終了できる（コンテナは停止しない）。



\## 12. 検証コマンド



```bash

docker compose exec liberty cat /etc/os-release

docker compose exec liberty java -version

docker compose exec liberty /opt/liberty/wlp/bin/productInfo version

docker compose exec liberty id

docker compose logs liberty | grep 'CWWKF0011I'

docker compose logs liberty | grep -E 'ERROR|WARNING'

curl -I http://localhost:9081/

curl -kI https://localhost:9444/

docker images

docker stats --no-stream struts1-tomcat9 struts1-liberty struts1-liberty-java25

```



\## 13. 最終検証結果



```text

openjdk version "25.0.5.1" 2026-11-17 LTS

OpenJDK Runtime Environment Temurin-25.0.5.1+2 (build 25.0.5.1+2-LTS)

OpenJDK 64-Bit Server VM Temurin-25.0.5.1+2 (build 25.0.5.1+2-LTS, mixed mode, sharing)

Product name: Open Liberty

Product version: 26.0.0.10

Product edition: Open

uid=10001(liberty) gid=998(liberty) groups=998(liberty)

```



起動ログ：



```text

CWWKF0011I: The defaultServer server is ready to run a smarter planet. The defaultServer server started in 9.099 seconds.

```



| 項目 | 結果 |

|---|---|

| OS | AlmaLinux 10.3 (Mauve Lion) |

| HTTP | 200 OK |

| HTTPS | 200 OK（証明書検証なし） |

| ERROR抽出 | 0件 |

| WARNING抽出 | 1件 |

| 非root実行 | 正常 |

| イメージID | 22aaaf3116d8 |



HTTP/HTTPS応答確認時刻：2026-12-24 11:41:12 GMT（20:41:12 JST）。



\## 14. エラー・警告対応



\- `ENV: command not found`：Dockerfileの命令をシェルで実行したため。Dockerfileの置換自体は正常で、grepにより確認済み。

\- `CWWKS3103W`：BasicRegistryにユーザーが未登録。認証機能を検証しない今回の環境では許容する。

\- 前工程のJAR権限、キーストア、LTPA、レジストリ設定の対策を引き継いだ。今回の抽出ログでは新たなERRORは確認されていない。



\## 15. 3環境比較



| 項目 | Tomcat 9 + Java 8 | Liberty + Java 8 | Liberty + Java 25 |

|---|---:|---:|---:|

| イメージ容量（DISK USAGE） | 1.03GB | 3.31GB | 3.61GB |

| CONTENT SIZE | 326MB | 1.4GB | 1.48GB |

| メモリ | 188.8MiB | 575.4MiB | 399.1MiB |

| メモリ使用率 | 9.22% | 28.10% | 19.49% |

| CPU使用率 | 0.15% | 0.34% | 5.89% |

| PIDS（プロセス・スレッド） | 29 | 55 | 69 |

| 起動時間 | 0.473秒 | 7.451秒 | 9.099秒 |



Java 8版Liberty比：メモリ176.3MiB減（30.6%減）、イメージ0.30GB増（約9.1%増）、起動時間1.648秒増（約22.1%増）。



単発計測であり、起動後経過時間や負荷を統一していないため、性能改善・劣化を断定しない。イメージは共有レイヤーを含むため、表示容量の合計は実ディスク消費量と一致しない。Dockerfileのレイヤー最適化は今回対象外。



\## 16. Git登録



```bash

cd ~/workspace/ServerReplaceOpenLiberty

git add 07-Server-Java25/

git diff --cached --stat

git status --short

```



.env、ZIP、tar.gzが登録されていないことを確認する。



```bash

git commit -m "Open LibertyのサーバーJava 25移行"

git push

```



\## 17. 結論・残課題



サーバー側Java 25環境の構築・起動・接続確認は完了。全7工程の環境構築が完了した。Gradle移行は対象外。Struts1のLiberty上での動作、業務機能、認証、DB連携、負荷試験、証明書の信頼性は未検証であり、業務アプリケーション全体の互換性を保証するものではない。Git登録およびプロジェクト直下READMEへの総括は残作業とする。



