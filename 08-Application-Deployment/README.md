# 08-Application-Deployment

## 1. 目的

Java 25向けにビルドしたStruts1アプリケーションをOpen Libertyへデプロイする。
07-Server-Java25で構築し、Docker Hubへ登録したイメージを再利用することで、各開発端末での実行環境構築を省略する。

- 検証日：2026年12月24日
- Dockerイメージの再ビルド：不要
- WARのデプロイ方式：Bind Mount

## 2. 実行環境

| 項目 | 設定 |
|---|---|
| OS | AlmaLinux 10.3 |
| Java | Eclipse Temurin 25.0.5.1+2 LTS |
| APサーバー | Open Liberty 26.0.0.10 |
| Java EE | 7.0 |
| フレームワーク | Struts 1.3.10 |
| HTTP公開ポート | 9082 |
| HTTPS公開ポート | 9445 |
| コンテナメモリ制限 | 2GiB |
| CPU制限 | 2コア |

## 3. Docker Hub

[Docker Hubリポジトリ](https://hub.docker.com/r/b23a0253/struts1-liberty-java25)

| 項目 | 内容 |
|---|---|
| イメージ | `b23a0253/struts1-liberty-java25:1.0` |
| タグ | 1.0 |
| 公開設定 | Public |
| リポジトリ容量 | 1.4GB（画面表示値） |

### 3.1 イメージの登録（配布元のみ）

```bash
docker login
docker tag struts1-liberty-java25:1.0 b23a0253/struts1-liberty-java25:1.0
docker push b23a0253/struts1-liberty-java25:1.0
```

登録済みのため、利用端末でのpushは不要。公開前には秘密情報の混入やライセンス条件を確認すること。

## 4. ディレクトリ構成

```text
08-Application-Deployment/
├── README.md
├── compose.yaml
├── .env                         # Git管理対象外
├── .gitignore
└── apps/
    ├── .gitkeep
    └── struts1-maven-java25.war   # Git管理対象外
```

## 5. 構築準備

新規端末の場合：

```bash
cd ~/workspace
git clone https://github.com/TSWG-b23a0253/LegacyJavaModernization.git
cd LegacyJavaModernization/08-Application-Deployment
```

既存端末の場合：

```bash
cd ~/workspace/LegacyJavaModernization/08-Application-Deployment
```

## 6. WARファイルの配置

03-Client-Java25で生成したWARを配置する。以下は既存のWindows Mavenビルド環境を利用する場合の例。

```bash
mkdir -p apps
cp /mnt/c/tools/maven-build/struts1-maven-java25/struts1-maven-java25.war apps/
ls -lh apps/
```

別端末では03の手順でWARを生成するか、別途配布されたWARを使用する。Dockerイメージ自体にはWARを含めない。

## 7. セキュリティ設定

`.env` が存在しない場合のみ実行する。

```bash
if [ ! -e .env ]; then
    (
        umask 077
        openssl rand -hex 24 | sed 's/^/KEYSTORE_PASSWORD=/' > .env
        openssl rand -hex 24 | sed 's/^/LTPA_KEYS_PASSWORD=/' >> .env
    )
fi
chmod 600 .env
```

`.gitignore`：

```gitignore
.env
*.war
*.jar
*.class
*.log
```

パスワードをGitへ登録しない。Docker管理権限を持つ利用者は環境変数を参照できるため、本番では別途シークレット管理を検討する。

## 8. compose.yaml

```yaml
services:

  liberty:

    # Docker Hubに登録したDockerイメージを使用
    image: b23a0253/struts1-liberty-java25:1.0

    # ローカルに存在しない場合はDocker Hubから取得
    pull_policy: missing

    # コンテナ名
    container_name: struts1-liberty-app

    # ポート設定
    ports:
      - "127.0.0.1:9082:9080"
      - "127.0.0.1:9445:9443"

    # メモリ使用量の上限
    mem_limit: 2g

    # CPU使用量の上限
    cpus: 2.0

    # 環境変数
    environment:
      TZ: Asia/Tokyo
      keystore_password: ${KEYSTORE_PASSWORD}
      ltpa_keys_password: ${LTPA_KEYS_PASSWORD}

    # アプリケーションのデプロイ設定
    volumes:
      - ./apps:/opt/liberty/wlp/usr/servers/defaultServer/dropins:ro

    # 自動再起動設定
    restart: "no"
```

## 9. イメージの取得・起動

```bash
docker compose config --quiet
docker compose pull liberty
docker compose up -d --force-recreate liberty
docker compose ps
docker compose logs -f liberty
```

Ctrl+Cでログ監視のみ終了する。公開イメージの取得に通常ログインは不要だが、Docker Hubの利用制限が適用される場合がある。

## 10. 動作確認

```bash
docker compose exec liberty java -version
docker compose exec liberty /opt/liberty/wlp/bin/productInfo version
docker compose exec liberty ls -lh /opt/liberty/wlp/usr/servers/defaultServer/dropins/
docker compose logs liberty | grep 'CWWKZ0001I'
docker compose logs liberty | grep 'CWWKF0011I'
docker compose logs liberty | grep -E 'ERROR|WARNING'
curl -i http://localhost:9082/struts1-maven-java25/hello.do
```

ブラウザで以下にアクセスする。

http://localhost:9082/struts1-maven-java25/hello.do

期待結果：HTTP 200および `Hello Struts 1!` の表示。

## 11. WARの更新・停止

新しいWARを配置するとLibertyのアプリケーション監視機能によって更新が検出される。確実に反映する場合はコンテナを再起動する。

```bash
docker compose restart liberty
docker compose logs -f liberty
```

停止・削除：

```bash
docker compose down
```

## 12. 検証結果

以下はDocker Hubへの切り替え前、07のローカルイメージを使用した実測結果。

| 項目 | 結果 |
|---|---|
| Java 25による起動 | 成功 |
| Struts1アプリケーション起動 | 成功 |
| WAR容量 | 約1.5MiB |
| HTTP応答 | 200 OK |
| 画面表示 | Hello Struts 1! |
| アプリケーション起動時間 | 2.319秒 |
| Liberty起動時間 | 14.291秒 |
| メモリ使用量 | 443MiB |
| ERROR抽出 | 0件 |
| HTTPS接続 | 未検証 |
| Docker Hub取得版での再検証 | 未実施 |

BasicRegistryのユーザー未登録警告およびJSESSIONIDの長さに関する警告が発生した。後者はlocalhost上の別サーバーのCookieとの競合が疑われるが、原因は未確定。

## 13. 配布方式の比較

| 項目 | 変更前 | 変更後 |
|---|---|---|
| イメージ取得元 | ローカルビルド | Docker Hub |
| Dockerfileによる構築 | 必要 | 不要 |
| Java・Libertyの個別取得 | 必要 | 不要 |
| WARの配置 | 必要 | 必要 |
| .envの作成 | 必要 | 必要 |

イメージのタグは更新可能なため、厳密な再現性が必要な場合はダイジェストによる固定を検討する。

## 14. Git登録

```bash
cd ~/workspace/LegacyJavaModernization
git add 08-Application-Deployment/README.md 08-Application-Deployment/compose.yaml
git diff --cached --stat
git status --short
git commit -m "Docker HubのLibertyイメージを使用する構成へ変更"
git push
```

コミット前に秘密情報やWARがステージングされていないことを確認する。

## 15. 結論・次工程

ローカルイメージを使用したStruts1のOpen Liberty上での基本動作は確認済み。Docker Hubへのイメージ登録も確認済みであり、本工程ではその公開イメージを利用する構成へ変更する。

Docker Hub取得版の起動確認は変更後に実施する。業務機能全体、認証、DB連携、性能、Struts1の既知のセキュリティリスクへの対応は別途検証する。

次工程：[09-Docker-Development](../09-Docker-Development/README.md)

---

[ルートREADMEに戻る](../README.md)
