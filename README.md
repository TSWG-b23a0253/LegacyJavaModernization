# ServerReplaceOpenLiberty

## 1. 概要

既存の Struts 1 ベースの Web アプリケーションを対象とした、サーバー更改・Java バージョンアップの技術検証プロジェクト。

Ant から Maven へのビルド移行、Java 8 から Java 25 への移行、Linux OS の更改、Tomcat から Open Liberty への移行、Docker による実行環境の構築を段階的に実施する。

**検証結果（2026年12月24日）：Java 25・Open Liberty・AlmaLinux 10・Docker 上で Struts 1 のサンプル WAR の起動および Action/JSP の動作を確認済み。**

本リポジトリは技術検証用であり、業務システム全体の移行完了や本番利用の安全性を保証するものではない。

## 2. 更改対象

| 項目 | 更改前・比較対象 | 更改後・検証環境 |
|---|---|---|
| 開発環境 | Eclipse | Eclipse |
| ビルド | Ant | Maven |
| 開発側 JDK | Azul Zulu 8 | Azul Zulu 25 |
| サーバー側 JDK | Eclipse Temurin 8 | Eclipse Temurin 25 |
| OS | RHEL 8 相当（AlmaLinux 8） | RHEL 10 相当（AlmaLinux 10.3） |
| AP サーバー | Apache Tomcat 9.0.125 | Open Liberty 26.0.0.10 |
| Web フレームワーク | Struts 1.3.10 | Struts 1.3.10（継続利用の検証） |
| Servlet API | Servlet 3.1 | Servlet 3.1（Java EE 7） |
| 実行環境 | ローカル・WSL | Docker / Docker Compose |
| 配布形式 | JAR・展開済み Web アプリ | WAR |

AlmaLinux は RHEL の比較検証用として採用したものであり、実際の RHEL 環境での検証は別途必要。

## 3. ディレクトリ構成

```text
ServerReplaceOpenLiberty/
├── README.md
├── .gitignore
├── 01-Basic-Project/
│   ├── README.md
│   └── struts1-sample/
├── 02-Build-Migration/
│   ├── README.md
│   ├── struts1-gradle/
│   └── struts1-maven/
├── 03-Client-Java25/
│   ├── README.md
│   └── struts1-maven-java25/
├── 04-Linux-Environment/
│   └── README.md
├── 05-Docker-Environment/
│   ├── README.md
│   ├── Dockerfile
│   ├── compose.yaml
│   ├── config/
│   └── packages/
├── 06-Liberty-Migration/
│   ├── README.md
│   ├── Dockerfile
│   ├── compose.yaml
│   ├── config/
│   └── packages/
├── 07-Server-Java25/
│   ├── README.md
│   ├── Dockerfile
│   ├── compose.yaml
│   ├── config/
│   └── packages/
└── 08-Application-Deployment/
    ├── README.md
    ├── compose.yaml
    └── apps/
```

主要構成のみ記載。ローカルの `.env`、生成物、Eclipse 詳細設定などは省略している。

## 4. 検証工程と結果

| No. | 工程 | 検証内容 | 結果 |
|---|---|---|---|
| 01 | [Basic Project](01-Basic-Project/README.md) | Java 8・Struts 1・Ant の基本構成、Eclipse/Tomcat 動作 | 成功 |
| 02 | [Build Migration](02-Build-Migration/README.md) | Maven への移行、依存関係管理、JAR/WAR 生成 | Maven 成功、Gradle 未実施 |
| 03 | [Client Java25](03-Client-Java25/README.md) | Zulu 25 によるコンパイル、WAR 生成、Eclipse/Tomcat 動作 | 成功 |
| 04 | [Linux Environment](04-Linux-Environment/README.md) | WSL 上の AlmaLinux 8・10、Temurin 8、Tomcat 起動 | 成功 |
| 05 | [Docker Environment](05-Docker-Environment/README.md) | AlmaLinux 10・Temurin 8・Tomcat のコンテナ化 | 成功 |
| 06 | [Liberty Migration](06-Liberty-Migration/README.md) | Temurin 8・Open Liberty・Java EE 7 の起動 | 成功 |
| 07 | [Server Java25](07-Server-Java25/README.md) | Liberty 実行環境の Temurin 25 への変更 | 成功 |
| 08 | [Application Deployment](08-Application-Deployment/README.md) | 07 のイメージ再利用、WAR デプロイ、Struts Action/JSP 動作 | 成功 |

各工程の具体的な構築手順・設定は、各ディレクトリの README を参照する。`struts1-gradle` は未移行の検証候補であり、完了対象には含めない。

## 5. 最終構成

```mermaid
flowchart TD
    A[Windows / Eclipse / Azul Zulu 25] --> B[Maven clean package]
    B --> C[WAR / WEB-INF/lib/client.jar]
    C --> D[WSL / Docker Compose / bind mount]
    D --> E[AlmaLinux 10 / Temurin 25]
    E --> F[Open Liberty 26.0.0.10 / Java EE 7]
    F --> G[Struts 1 ActionServlet / HelloAction / JSP]
    H[ブラウザ] -->|HTTP 9082| F
```

- Java EE 7 の機能を有効化し、既存の `javax.servlet` 名前空間を維持する。
- `client.jar` は本サンプルではサーバー側の Action クラスを格納する JAR であり、独立したクライアントアプリケーションではない。
- 08 は 07 の Docker イメージを再利用し、WAR を `dropins` に読み取り専用でマウントする構成。WAR 更新時にイメージの再ビルドは不要。
- コンテナは非 root ユーザーで実行し、公開ポートはローカルホストに限定する。

## 6. Docker 環境一覧

| 工程 | イメージ | コンテナ | HTTP | HTTPS |
|---|---|---|---:|---:|
| 05 | `struts1-tomcat9:1.0` | `struts1-tomcat9` | 8081 | — |
| 06 | `struts1-liberty:1.0` | `struts1-liberty` | 9080 | 9443 |
| 07 | `struts1-liberty-java25:1.0` | `struts1-liberty-java25` | 9081 | 9444 |
| 08 | `struts1-liberty-java25:1.0` | `struts1-liberty-app` | 9082 | 9445 |

各コンテナの設定上限はメモリ 2 GiB、CPU 2 コア相当。比較検証時のみ複数環境を同時起動し、不要な環境は停止する。

## 7. 最終環境の起動手順

### 前提条件

- Windows / WSL2（Ubuntu 24.04）
- Eclipse、Zulu 25、Maven
- Docker Engine / Docker Compose
- 07 の Docker イメージ、08 の `.env`、デプロイ用 WAR

### 7.1 WAR の生成

Eclipse で `03-Client-Java25/struts1-maven-java25` を対象に Maven ビルドを実行する。

| 設定 | 値 |
|---|---|
| Goals | `clean package` |
| Profiles | `windows-build` |
| JRE | Azul Zulu 25 |
| 出力先 | `C:/tools/maven-build/struts1-maven-java25/` |

### 7.2 イメージの準備

07 の README に従って必要な Java/Liberty アーカイブを準備し、イメージを構築する。

```bash
cd ~/workspace/ServerReplaceOpenLiberty/07-Server-Java25
docker compose build
```

### 7.3 WAR の配置と起動

```bash
cd ~/workspace/ServerReplaceOpenLiberty/08-Application-Deployment
mkdir -p apps
cp /mnt/c/tools/maven-build/struts1-maven-java25/struts1-maven-java25.war apps/

# .env が存在しない場合のみ、検証用パスワードを生成
if [ ! -f .env ]; then
    (umask 077
     printf 'KEYSTORE_PASSWORD=%s\n' "$(openssl rand -hex 24)"
     printf 'LTPA_KEYS_PASSWORD=%s\n' "$(openssl rand -hex 24)"
    ) > .env
fi
chmod 600 .env

docker compose config --quiet
docker compose up -d
docker compose ps
```

### 7.4 動作確認

ブラウザで以下の URL を開く。

```text
http://localhost:9082/struts1-maven-java25/hello.do
```

期待結果：`Hello Struts 1!`

```bash
curl -i http://localhost:9082/struts1-maven-java25/hello.do
docker compose logs liberty | grep -E 'CWWKZ0001I|CWWKF0011I|ERROR|WARNING'
docker compose exec liberty java -version
```

### 7.5 停止・更新

```bash
# 停止
docker compose stop

# WAR 更新（停止中に実施）
cp /mnt/c/tools/maven-build/struts1-maven-java25/struts1-maven-java25.war apps/
docker compose start

# コンテナが不要になった場合
docker compose down
```

## 8. 実測結果

### 8.1 サンプルアプリケーション

| 項目 | 結果 |
|---|---|
| Java | Temurin 25.0.5.1+2 LTS |
| WAR 容量 | 約 1.5 MiB（ls -lh 表示） |
| アプリケーション起動 | 2.319 秒（CWWKZ0001I） |
| サーバー起動 | 14.291 秒（CWWKF0011I） |
| HTTP | 200 OK |
| Servlet | 3.1 |
| 画面 | Hello Struts 1! |
| Cookie | JSESSIONID 発行確認 |
| エラー | 提示ログの ERROR 抽出結果なし |
| 警告 | BasicRegistry 1件、JSESSIONID 長不一致 2件 |

### 8.2 環境比較

| 項目 | 05 Tomcat / Java 8 | 06 Liberty / Java 8 | 07 Liberty / Java 25 | 08 Liberty / Java 25 + WAR |
|---|---:|---:|---:|---:|
| イメージ表示容量 | 1.03 GB | 3.31 GB | 3.61 GB | 07 と共有 |
| 起動時間（秒） | 0.473 | 7.451 | 9.099 | 14.291 |
| メモリ（MiB） | 188.8 | 576.3 | 398.9 | 443.0 |
| メモリ使用率 | 9.22% | 28.14% | 19.48% | 21.63% |
| CPU | 0.22% | 0.39% | 0.35% | 0.58% |
| PIDS | 29 | 55 | 62 | 67 |

2026年12月24日の検証ログに基づく。リソース値は 08 起動後の `docker stats --no-stream` の単発測定、起動時間は各工程の起動ログ。負荷・稼働時間・有効機能が統一されたベンチマークではない。イメージ容量は Docker の表示値であり、共有レイヤーがあるため単純合算できない。

観測上、Java 25 版 Liberty は Java 8 版よりメモリ使用量が約 30.8% 少なく、WAR 配置後は Java 25 版の未配置時より 44.1 MiB 増加した。Java バージョン単独の効果とは断定しない。

## 9. 発生事象と対応

| 事象 | 対応・留意点 |
|---|---|
| WSL の UNC パスで Maven ビルド失敗 | Z ドライブ経由の起動と Windows ローカル出力用プロファイルを採用 |
| Eclipse の HelloAction ClassNotFoundException | ビルドパス・デプロイ設定を確認し、Clean/Publish 後に正常動作を確認 |
| Liberty の ws-server.jar アクセスエラー | Liberty 配下の読み取り・実行権限を調整 |
| キーストア・LTPA パスワード不足 | `.env` から環境変数を設定 |
| BasicRegistry 未設定による ORB エラー | 検証用 BasicRegistry を設定。ユーザー未登録警告は残存 |
| JSESSIONID 長不一致 | localhost 上の複数サーバー間で Cookie が競合した可能性。Cookie 削除や別ホスト名等で切り分ける（原因確定・再検証は未実施） |
| HTTPS 証明書警告 | 自己署名証明書を使用した検証。`curl -k` は証明書の信頼性を検証しない |

## 10. Git 管理方針

ソース、ビルド定義、Eclipse 設定、Docker 設定、README を管理する。Ant 工程の手動配置依存 JAR は再現に必要なため、一律に除外しない。

生成物（`build/`、`dist/`、`target/`、`*.class`、`*.war`）、ダウンロードアーカイブ、ログ、秘密情報を含む `.env` は管理対象外とする。

```bash
# 誤登録確認
git ls-files | grep -E '(^|/)(build|dist|target)/|(^|/)\.env$|\.(war|class|tar\.gz|zip)$'
```

何も表示されなければ上記パターンの追跡ファイルはない。01 の `dist/` は Git インデックスから除外する操作を実施済み。コミット・プッシュの完了は `git status` で確認する。

## 11. 残課題・今後の検証候補

| 工程候補 | 内容 |
|---|---|
| 09-Database-Connection | JDBC、JNDI DataSource、接続プール、トランザクション |
| 10-Session-Management | Cookie、セッションタイムアウト、移行時のセッション管理 |
| 11-Library-Compatibility | 業務固有 JAR、Java 25 互換性、削除 API、ネイティブ連携 |
| 12-JavaEE-Compatibility | EJB、JMS、JTA 等の業務機能 |
| 13-Image-Optimization | マルチステージビルド、不要レイヤー削減 |
| 14-Image-Distribution | Docker イメージの保存・配布・復元 |
| 15-Production-Environment | 本番設定、証明書、秘密情報、ログ、監視、復旧 |
| 16-Performance-Test | 同一条件での負荷試験、応答時間、メモリ、GC |
| 17-Security-Verification | 依存ライブラリの脆弱性、認証・認可、HTTPS |

上記は今後の候補であり、実施済みではない。Struts 1 はサポート終了済みであり、動作確認の成功と本番採用の可否は別問題。既存依存ライブラリを含む脆弱性評価と更改計画が必要となる。

## 12. 総括

基本サンプルを用いた 01〜08 の主要検証を通じて、Ant から Maven への移行、Java 25 でのビルド、Linux/Docker 環境構築、Open Liberty への移行、および WAR の実行まで一連の手順を確認した。

特に Java EE 7 を利用することで、Struts 1 のサンプルを Jakarta 名前空間へ書き換えずに動作させられた。また、サーバーイメージとアプリケーション成果物を分離することで、既存イメージを再利用したデプロイが可能となった。

今後は業務固有機能の互換性、セキュリティ、性能、実際の RHEL 環境、本番運用を検証し、サーバー更改の判断材料として活用する。
