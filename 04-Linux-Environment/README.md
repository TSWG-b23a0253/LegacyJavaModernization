\# 04-Linux-Environment



\## 1. 目的

RHEL 8 → RHEL 10 の移行に向け、WSL2上のAlmaLinux 8および10で、Java 8とTomcat 9を維持した基本実行環境の構築・起動を検証する。Dockerは使用しない。WAR単体の動作確認は対象外とする。

\# 04-Linux-Environment



\## 1. 目的

RHEL 8 → RHEL 10 の移行に向け、WSL2上のAlmaLinux 8および10で、Java 8とTomcat 9を維持した基本実行環境の構築・起動を検証する。Dockerは使用しない。WAR単体の動作確認は対象外とする。



検証日：2026年12月24日



\## 2. 検証環境



| 項目 | 移行前 | 移行後 |

|---|---|---|

| OS | AlmaLinux 8（詳細版未記録） | AlmaLinux 10.3 (Mauve Lion) |

| 仮想環境 | WSL2 | WSL2 |

| カーネル | 6.18.58.1-microsoft-standard-WSL2 | 同左 |

| CPU | amd64 | amd64 |

| JDK | Eclipse Temurin 1.8.0\_514-b01 | 同左 |

| Tomcat | 9.0.125 | 同左 |

| 初期／最大ヒープ | 256MB／1024MB | 同左 |

| HTTPポート | 8080 | 8080 |



ホスト：Windows、物理メモリ16GB。既存Ubuntu 24.04は開発・Git管理用として維持する。



\## 3. WSL環境の構築

Windowsのコマンドプロンプトで実行する。



```cmd

wsl --list --online

wsl --install -d AlmaLinux-8

wsl --install -d AlmaLinux-10

wsl -l -v

wsl -d AlmaLinux-8

```



以下のLinux側手順は両ディストリビューションで実施する。初回起動時にユーザーを設定する。



```bash

cat /etc/os-release

uname -m

whoami

sudo dnf update -y

sudo dnf install -y wget tar gzip unzip git

```



\## 4. Java 8の導入



```bash

sudo mkdir -p /opt/java/temurin8

cd /tmp

wget -O temurin8.tar.gz \\

&nbsp; 'https://api.adoptium.net/v3/binary/latest/8/ga/linux/x64/jdk/hotspot/normal/eclipse'

sudo tar -xzf temurin8.tar.gz -C /opt/java/temurin8 --strip-components=1

```



上記APIは最新版を取得するため、再構築時に同じ版になるとは限らない。今回取得した8u514-b01のアーカイブを両OSで再利用する。必要に応じてWindows側にコピーする。



```cmd

copy "\\\\wsl.localhost\\AlmaLinux-8\\tmp\\temurin8.tar.gz" "%USERPROFILE%\\temurin8.tar.gz"

```



AlmaLinux 10側でダウンロードの代わりに実行する。



```bash

cp /mnt/c/Users/$(whoami)/temurin8.tar.gz /tmp/temurin8.tar.gz

```



WindowsとLinuxのユーザー名が異なる場合はパスを修正する。配布物のチェックサムは公式値と照合すること（今回の照合結果は未記録）。



\### 環境変数



```bash

sudo tee /etc/profile.d/java.sh > /dev/null <<'JAVA'

export JAVA\_HOME=/opt/java/temurin8

export PATH=$JAVA\_HOME/bin:$PATH

JAVA

source /etc/profile.d/java.sh

echo "$JAVA\_HOME"

which java

java -version

javac -version

```



確認結果：`java`、`javac` ともに 1.8.0\_514（AlmaLinux 8で確認）。



\## 5. Tomcat 9の導入



```bash

cd /tmp

wget https://archive.apache.org/dist/tomcat/tomcat-9/v9.0.125/bin/apache-tomcat-9.0.125.tar.gz

sudo mkdir -p /opt/tomcat9

sudo tar -xzf apache-tomcat-9.0.125.tar.gz -C /opt/tomcat9 --strip-components=1

sudo chown -R "$(id -un):$(id -gn)" /opt/tomcat9

```



所有者設定はローカル検証用。本番では専用サービスユーザーと適切な権限を使用する。



\### ディレクトリ構成



```text

/opt/

├── java/

│   └── temurin8/

└── tomcat9/

&nbsp;   ├── bin/

&nbsp;   │   └── setenv.sh

&nbsp;   ├── conf/

&nbsp;   ├── lib/

&nbsp;   ├── logs/

&nbsp;   ├── temp/

&nbsp;   ├── webapps/

&nbsp;   └── work/

```



\### JVM設定



```bash

cat > /opt/tomcat9/bin/setenv.sh <<'TOMCAT'

\#!/bin/bash

\# Java実行環境

export JAVA\_HOME=/opt/java/temurin8

\# JVMメモリ設定

export CATALINA\_OPTS="-Xms256m -Xmx1024m"

\# 文字コード設定

export JAVA\_OPTS="-Dfile.encoding=UTF-8"

TOMCAT

```



\## 6. 起動・接続確認

Windows側のTomcatおよび他のWSL環境のTomcatを停止し、8080番ポートの競合を避ける。



```bash

/opt/tomcat9/bin/version.sh

/opt/tomcat9/bin/startup.sh

tail -f /opt/tomcat9/logs/catalina.out

```



Ctrl+Cでログ監視のみ終了する。



```bash

grep 'Server startup in' /opt/tomcat9/logs/catalina.out

curl -I http://localhost:8080/

```



Windowsブラウザから `http://localhost:8080/` にアクセスして初期画面を確認する（ブラウザ確認結果は未記録）。



\### 停止



```bash

/opt/tomcat9/bin/shutdown.sh

```



Windows側から不要なWSL環境を停止する場合：



```cmd

wsl --terminate AlmaLinux-8

wsl --terminate AlmaLinux-10

```



\## 7. 検証結果



| 項目 | AlmaLinux 8 | AlmaLinux 10 |

|---|---|---|

| Tomcat起動 | 成功 | 成功 |

| JVMバージョン | 1.8.0\_514-b01 | 1.8.0\_514-b01 |

| Tomcat起動時間（Catalinaログ） | 371ms | 363ms |

| APR | false | false |

| HTTP応答 | 未記録 | HTTP/1.1 200 |

| WAR単体動作確認 | 対象外 | 対象外 |



AlmaLinux 10の確認ログ：



```text

Server version: Apache Tomcat/9.0.125

JVM Version:    1.8.0\_514-b01

JVM Vendor:     Temurin

APR loaded:     false

Server startup in \[363] milliseconds

HTTP/1.1 200

Content-Type: text/html;charset=UTF-8

```



起動時間差は8ms（約2.16%短縮）。各1回の計測であり、性能改善を示すものではない。



\## 8. 結論・制約

Java 8とTomcat 9のバージョンを維持した状態で、AlmaLinux 8および10でTomcatの基本起動に成功した。AlmaLinux 10ではHTTP 200も確認した。



AlmaLinuxはRHELそのものではなく、WSL2ではカーネルを共有する。RHELの正式サポート、実機のOSアップグレード、業務アプリケーション全体の互換性は未検証。Java 25向けクラスはJava 8で実行できないため、サーバーJava移行まではJava 8向け成果物を使用する。



\## 9. 次工程

`05-Docker-Environment`：AlmaLinux 10、Temurin 8、Tomcat 9.0.125の構成をDockerfileで再現する。その後、Open Libertyへの移行、サーバー側Java 25への移行を行う。



検証日：2026年12月24日



\## 2. 検証環境



| 項目 | 移行前 | 移行後 |

|---|---|---|

| OS | AlmaLinux 8（詳細版未記録） | AlmaLinux 10.3 (Mauve Lion) |

| 仮想環境 | WSL2 | WSL2 |

| カーネル | 6.18.58.1-microsoft-standard-WSL2 | 同左 |

| CPU | amd64 | amd64 |

| JDK | Eclipse Temurin 1.8.0\_514-b01 | 同左 |

| Tomcat | 9.0.125 | 同左 |

| 初期／最大ヒープ | 256MB／1024MB | 同左 |

| HTTPポート | 8080 | 8080 |



ホスト：Windows、物理メモリ16GB。既存Ubuntu 24.04は開発・Git管理用として維持する。



\## 3. WSL環境の構築

Windowsのコマンドプロンプトで実行する。



```cmd

wsl --list --online

wsl --install -d AlmaLinux-8

wsl --install -d AlmaLinux-10

wsl -l -v

wsl -d AlmaLinux-8

```



以下のLinux側手順は両ディストリビューションで実施する。初回起動時にユーザーを設定する。



```bash

cat /etc/os-release

uname -m

whoami

sudo dnf update -y

sudo dnf install -y wget tar gzip unzip git

```



\## 4. Java 8の導入



```bash

sudo mkdir -p /opt/java/temurin8

cd /tmp

wget -O temurin8.tar.gz \\

&nbsp; 'https://api.adoptium.net/v3/binary/latest/8/ga/linux/x64/jdk/hotspot/normal/eclipse'

sudo tar -xzf temurin8.tar.gz -C /opt/java/temurin8 --strip-components=1

```



上記APIは最新版を取得するため、再構築時に同じ版になるとは限らない。今回取得した8u514-b01のアーカイブを両OSで再利用する。必要に応じてWindows側にコピーする。



```cmd

copy "\\\\wsl.localhost\\AlmaLinux-8\\tmp\\temurin8.tar.gz" "%USERPROFILE%\\temurin8.tar.gz"

```



AlmaLinux 10側でダウンロードの代わりに実行する。



```bash

cp /mnt/c/Users/$(whoami)/temurin8.tar.gz /tmp/temurin8.tar.gz

```



WindowsとLinuxのユーザー名が異なる場合はパスを修正する。配布物のチェックサムは公式値と照合すること（今回の照合結果は未記録）。



\### 環境変数



```bash

sudo tee /etc/profile.d/java.sh > /dev/null <<'JAVA'

export JAVA\_HOME=/opt/java/temurin8

export PATH=$JAVA\_HOME/bin:$PATH

JAVA

source /etc/profile.d/java.sh

echo "$JAVA\_HOME"

which java

java -version

javac -version

```



確認結果：`java`、`javac` ともに 1.8.0\_514（AlmaLinux 8で確認）。



\## 5. Tomcat 9の導入



```bash

cd /tmp

wget https://archive.apache.org/dist/tomcat/tomcat-9/v9.0.125/bin/apache-tomcat-9.0.125.tar.gz

sudo mkdir -p /opt/tomcat9

sudo tar -xzf apache-tomcat-9.0.125.tar.gz -C /opt/tomcat9 --strip-components=1

sudo chown -R "$(id -un):$(id -gn)" /opt/tomcat9

```



所有者設定はローカル検証用。本番では専用サービスユーザーと適切な権限を使用する。



\### ディレクトリ構成



```text

/opt/

├── java/

│   └── temurin8/

└── tomcat9/

&nbsp;   ├── bin/

&nbsp;   │   └── setenv.sh

&nbsp;   ├── conf/

&nbsp;   ├── lib/

&nbsp;   ├── logs/

&nbsp;   ├── temp/

&nbsp;   ├── webapps/

&nbsp;   └── work/

```



\### JVM設定



```bash

cat > /opt/tomcat9/bin/setenv.sh <<'TOMCAT'

\#!/bin/bash

\# Java実行環境

export JAVA\_HOME=/opt/java/temurin8

\# JVMメモリ設定

export CATALINA\_OPTS="-Xms256m -Xmx1024m"

\# 文字コード設定

export JAVA\_OPTS="-Dfile.encoding=UTF-8"

TOMCAT

```



\## 6. 起動・接続確認

Windows側のTomcatおよび他のWSL環境のTomcatを停止し、8080番ポートの競合を避ける。



```bash

/opt/tomcat9/bin/version.sh

/opt/tomcat9/bin/startup.sh

tail -f /opt/tomcat9/logs/catalina.out

```



Ctrl+Cでログ監視のみ終了する。



```bash

grep 'Server startup in' /opt/tomcat9/logs/catalina.out

curl -I http://localhost:8080/

```



Windowsブラウザから `http://localhost:8080/` にアクセスして初期画面を確認する（ブラウザ確認結果は未記録）。



\### 停止



```bash

/opt/tomcat9/bin/shutdown.sh

```



Windows側から不要なWSL環境を停止する場合：



```cmd

wsl --terminate AlmaLinux-8

wsl --terminate AlmaLinux-10

```



\## 7. 検証結果



| 項目 | AlmaLinux 8 | AlmaLinux 10 |

|---|---|---|

| Tomcat起動 | 成功 | 成功 |

| JVMバージョン | 1.8.0\_514-b01 | 1.8.0\_514-b01 |

| Tomcat起動時間（Catalinaログ） | 371ms | 363ms |

| APR | false | false |

| HTTP応答 | 未記録 | HTTP/1.1 200 |

| WAR単体動作確認 | 対象外 | 対象外 |



AlmaLinux 10の確認ログ：



```text

Server version: Apache Tomcat/9.0.125

JVM Version:    1.8.0\_514-b01

JVM Vendor:     Temurin

APR loaded:     false

Server startup in \[363] milliseconds

HTTP/1.1 200

Content-Type: text/html;charset=UTF-8

```



起動時間差は8ms（約2.16%短縮）。各1回の計測であり、性能改善を示すものではない。



\## 8. 結論・制約

Java 8とTomcat 9のバージョンを維持した状態で、AlmaLinux 8および10でTomcatの基本起動に成功した。AlmaLinux 10ではHTTP 200も確認した。



AlmaLinuxはRHELそのものではなく、WSL2ではカーネルを共有する。RHELの正式サポート、実機のOSアップグレード、業務アプリケーション全体の互換性は未検証。Java 25向けクラスはJava 8で実行できないため、サーバーJava移行まではJava 8向け成果物を使用する。



\## 9. 次工程

`05-Docker-Environment`：AlmaLinux 10、Temurin 8、Tomcat 9.0.125の構成をDockerfileで再現する。その後、Open Libertyへの移行、サーバー側Java 25への移行を行う。



