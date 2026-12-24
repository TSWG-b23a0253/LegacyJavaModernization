
# 04-Linux-Environment

## 1. 目的

RHEL 8からRHEL 10への移行に向け、WSL2上のAlmaLinux 8およびAlmaLinux 10で、Java 8とTomcat 9を維持した基本実行環境の構築・起動を検証する。

- 検証日：2026年12月24日
- Docker：使用しない
- WAR単体の動作確認：対象外
- 検証対象：OS変更に伴う基本実行環境の互換性

## 2. 検証環境

### 2.1 ホスト環境

| 項目 | 設定 |
|---|---|
| ホストOS | Windows |
| 物理メモリ | 16GB |
| 仮想環境 | WSL2 |
| 開発・Git管理環境 | Ubuntu 24.04 |

既存のUbuntu 24.04は開発・Git管理用として維持する。

### 2.2 移行前後の比較

| 項目 | 移行前 | 移行後 |
|---|---|---|
| OS | AlmaLinux 8（詳細版未記録） | AlmaLinux 10.3 (Mauve Lion) |
| 仮想環境 | WSL2 | WSL2 |
| カーネル | 6.18.58.1-microsoft-standard-WSL2 | 同左 |
| CPUアーキテクチャ | amd64 | amd64 |
| JDK | Eclipse Temurin 1.8.0_514-b01 | 同左 |
| Tomcat | 9.0.125 | 同左 |
| JVM初期ヒープ | 256MB | 256MB |
| JVM最大ヒープ | 1024MB | 1024MB |
| HTTPポート | 8080 | 8080 |

## 3. WSL環境の構築

### 3.1 インストール可能なOSの確認

Windowsのコマンドプロンプトで実行する。

```cmd
wsl --list --online
```

### 3.2 AlmaLinuxのインストール

```cmd
wsl --install -d AlmaLinux-8

wsl --install -d AlmaLinux-10
```

### 3.3 インストール結果の確認

```cmd
wsl -l -v
```

### 3.4 AlmaLinuxの起動

AlmaLinux 8を起動する場合：

```cmd
wsl -d AlmaLinux-8
```

AlmaLinux 10を起動する場合：

```cmd
wsl -d AlmaLinux-10
```

初回起動時にユーザーおよびパスワードを設定する。

以降のLinux側の構築手順は、両ディストリビューションで実施する。

### 3.5 OS情報の確認

```bash
cat /etc/os-release

uname -m

whoami
```

### 3.6 OSパッケージの更新

```bash
sudo dnf update -y
```

### 3.7 必要なパッケージのインストール

```bash
sudo dnf install -y \
    wget \
    tar \
    gzip \
    unzip \
    git
```

## 4. Java 8の導入

### 4.1 インストールディレクトリの作成

```bash
sudo mkdir -p /opt/java/temurin8
```

### 4.2 Eclipse Temurin 8の取得

```bash
cd /tmp

wget -O temurin8.tar.gz \
  'https://api.adoptium.net/v3/binary/latest/8/ga/linux/x64/jdk/hotspot/normal/eclipse'
```

上記APIは最新版を取得するため、再構築時に同じバージョンになるとは限らない。

今回の検証では、取得したTemurin 8u514-b01のアーカイブを両OSで再利用する。

### 4.3 Javaアーカイブの共有

必要に応じて、AlmaLinux 8で取得したアーカイブをWindows側へコピーする。

Windowsのコマンドプロンプトで実行する。

```cmd
copy "\\wsl.localhost\AlmaLinux-8\tmp\temurin8.tar.gz" "%USERPROFILE%\temurin8.tar.gz"
```

AlmaLinux 10側では、ダウンロードの代わりに以下を実行する。

```bash
cp /mnt/c/Users/$(whoami)/temurin8.tar.gz \
  /tmp/temurin8.tar.gz
```

WindowsとLinuxのユーザー名が異なる場合は、Windows側のユーザーディレクトリに合わせてパスを修正する。

配布物のチェックサムは公式値と照合すること。

なお、今回のチェックサム照合結果は未記録である。

### 4.4 Javaアーカイブの展開

```bash
cd /tmp

sudo tar -xzf temurin8.tar.gz \
  -C /opt/java/temurin8 \
  --strip-components=1
```

### 4.5 環境変数の設定

ファイル：`/etc/profile.d/java.sh`

```bash
sudo tee /etc/profile.d/java.sh > /dev/null <<'JAVA'
# Java実行環境
export JAVA_HOME=/opt/java/temurin8

# Javaコマンドの実行パス
export PATH="$JAVA_HOME/bin:$PATH"
JAVA
```

設定を反映する。

```bash
source /etc/profile.d/java.sh
```

### 4.6 Java環境の確認

```bash
echo "$JAVA_HOME"

which java

java -version

javac -version
```

確認結果：

| 項目 | 結果 |
|---|---|
| JAVA_HOME | /opt/java/temurin8 |
| Java | 1.8.0_514-b01 |
| javac | 1.8.0_514 |
| JDKベンダー | Eclipse Temurin |

上記のJavaおよびjavacのバージョンはAlmaLinux 8で確認した。

## 5. Tomcat 9の導入

### 5.1 Tomcatアーカイブの取得

```bash
cd /tmp

wget https://archive.apache.org/dist/tomcat/tomcat-9/v9.0.125/bin/apache-tomcat-9.0.125.tar.gz
```

### 5.2 インストールディレクトリの作成

```bash
sudo mkdir -p /opt/tomcat9
```

### 5.3 Tomcatアーカイブの展開

```bash
sudo tar -xzf apache-tomcat-9.0.125.tar.gz \
  -C /opt/tomcat9 \
  --strip-components=1
```

### 5.4 ディレクトリの所有者設定

```bash
sudo chown -R "$(id -un):$(id -gn)" /opt/tomcat9
```

所有者設定はローカル検証用とする。

本番環境では専用サービスユーザーを作成し、適切なアクセス権限を設定する。

### 5.5 ディレクトリ構成

```text
/opt/
├── java/
│   └── temurin8/
└── tomcat9/
    ├── bin/
    │   └── setenv.sh
    ├── conf/
    ├── lib/
    ├── logs/
    ├── temp/
    ├── webapps/
    └── work/
```

### 5.6 JVM設定

ファイル：`/opt/tomcat9/bin/setenv.sh`

```bash
cat > /opt/tomcat9/bin/setenv.sh <<'TOMCAT'
#!/bin/bash

# Java実行環境
export JAVA_HOME=/opt/java/temurin8

# JVMメモリ設定
export CATALINA_OPTS="-Xms256m -Xmx1024m"

# 文字コード設定
export JAVA_OPTS="-Dfile.encoding=UTF-8"
TOMCAT
```

設定内容：

| 項目 | 設定値 |
|---|---|
| JAVA_HOME | /opt/java/temurin8 |
| JVM初期ヒープ | -Xms256m |
| JVM最大ヒープ | -Xmx1024m |
| 文字コード | UTF-8 |

## 6. 起動・接続確認

### 6.1 ポート競合の回避

Windows側のTomcatおよび他のWSL環境で起動しているTomcatを停止し、8080番ポートの競合を避ける。

### 6.2 Tomcatバージョンの確認

```bash
/opt/tomcat9/bin/version.sh
```

### 6.3 Tomcatの起動

```bash
/opt/tomcat9/bin/startup.sh
```

### 6.4 起動ログの確認

```bash
tail -f /opt/tomcat9/logs/catalina.out
```

ログ監視を終了する場合は、Ctrl+Cを押す。

Tomcat自体は停止しない。

### 6.5 起動時間の確認

```bash
grep 'Server startup in' \
  /opt/tomcat9/logs/catalina.out
```

### 6.6 HTTP接続確認

```bash
curl -I http://localhost:8080/
```

Windowsブラウザから確認する場合：

http://localhost:8080/

Tomcatの初期画面が表示されることを確認する。

なお、今回のブラウザによる確認結果は未記録である。

### 6.7 Tomcatの停止

```bash
/opt/tomcat9/bin/shutdown.sh
```

### 6.8 WSL環境の停止

不要なWSL環境を停止する場合は、Windowsのコマンドプロンプトで以下を実行する。

```cmd
wsl --terminate AlmaLinux-8

wsl --terminate AlmaLinux-10
```

## 7. 検証結果

### 7.1 動作確認結果

| 項目 | AlmaLinux 8 | AlmaLinux 10 |
|---|---|---|
| OS環境構築 | 成功 | 成功 |
| Java 8導入 | 成功 | 成功 |
| Tomcat 9導入 | 成功 | 成功 |
| Tomcat起動 | 成功 | 成功 |
| JVMバージョン | 1.8.0_514-b01 | 1.8.0_514-b01 |
| Tomcat起動時間 | 371ms | 363ms |
| APR | false | false |
| HTTP応答 | 未記録 | HTTP/1.1 200 |
| WAR単体動作確認 | 対象外 | 対象外 |

### 7.2 AlmaLinux 10の確認ログ

```text
Server version: Apache Tomcat/9.0.125
JVM Version:    1.8.0_514-b01
JVM Vendor:     Temurin
APR loaded:     false

Server startup in [363] milliseconds

HTTP/1.1 200
Content-Type: text/html;charset=UTF-8
```

### 7.3 Tomcat起動時間の比較

| 項目 | 計測結果 |
|---|---:|
| AlmaLinux 8 | 371ms |
| AlmaLinux 10 | 363ms |
| 起動時間差 | 8ms |
| 短縮率 | 約2.16% |

起動時間はCatalinaログに出力された値を使用する。

各OSで1回ずつ計測した結果であり、正式な性能試験ではない。

この結果のみをもって、OS移行による性能改善があったとは判断しない。

## 8. 結論・制約

### 8.1 検証結果

Java 8およびTomcat 9のバージョンを維持した状態で、AlmaLinux 8およびAlmaLinux 10におけるTomcatの基本起動に成功した。

AlmaLinux 10ではHTTP 200の応答も確認した。

### 8.2 検証範囲と制約

| 項目 | 結果 |
|---|---|
| AlmaLinux 8環境構築 | 成功 |
| AlmaLinux 10環境構築 | 成功 |
| Java 8実行環境の維持 | 成功 |
| Tomcat 9実行環境の維持 | 成功 |
| RHEL実機での動作確認 | 未検証 |
| OSインプレースアップグレード | 未検証 |
| RHELの正式サポート確認 | 未検証 |
| 業務アプリケーションの互換性 | 未検証 |
| WAR単体動作確認 | 対象外 |
| 負荷・性能試験 | 未検証 |

### 8.3 OS環境に関する注意事項

AlmaLinuxはRHELそのものではない。

また、WSL2ではLinuxカーネルを共有するため、実際のRHEL環境におけるOSおよびカーネルの移行を完全に再現するものではない。

本工程は、RHEL系ディストリビューションにおける基本実行環境の技術検証として位置付ける。

### 8.4 Javaバージョンに関する注意事項

Java 25向けにコンパイルされたクラスファイルは、Java 8の実行環境では動作しない。

サーバー側のJava 25移行が完了するまでは、Java 8向けにコンパイルした成果物を使用する必要がある。

## 9. 次工程

次工程：[05-Docker-Environment](../05-Docker-Environment/README.md)

本工程で構築したAlmaLinux 10・Temurin 8・Tomcat 9.0.125の実行環境をDockerfileで再現する。

| 項目 | 本工程 | 次工程 |
|---|---|---|
| OS | AlmaLinux 10 | AlmaLinux 10 |
| Java | Temurin 8 | Temurin 8 |
| APサーバー | Tomcat 9.0.125 | Tomcat 9.0.125 |
| 実行環境 | WSL2上で直接実行 | Dockerコンテナ |
| 環境構築 | 手動 | Dockerfile |

その後、Open Libertyへの移行およびサーバー側Java 25への移行を実施する。

---

[ルートREADMEに戻る](../README.md)
