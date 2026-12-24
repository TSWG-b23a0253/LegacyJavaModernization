# ServerReplaceOpenLiberty - Struts 1 基本検証環境

## 1. 概要

Struts 1を使用した既存Java Webアプリケーションのサーバー移行に向けた基本検証環境を構築する。
現行のJava 8環境で動作を確認し、今後のLiberty導入、Java 25およびRHEL 10への移行検証につなげる。

## 2. 開発環境

| 項目 | 使用製品・バージョン |
| --- | --- |
| クライアントOS | Windows 11 |
| ソース管理環境 | WSL2 / Ubuntu 24.04 |
| コンパイル用JDK | Azul Zulu 8 |
| IDE | Eclipse IDE for Enterprise Java and Web Developers |
| Eclipse実行用Java | Java 25 |
| Webサーバー実行環境 | Apache Tomcat 9.0.125 |
| Webフレームワーク | Struts 1.3.10 |
| Servlet API | 3.1 |
| ビルドツール | Eclipse内蔵Apache Ant |
| ソース管理 | Git / GitHub |

Docker、Maven、GradleおよびWARファイルは基本検証では使用しない。

## 3. Windows側の環境構築

### 3.1 Azul Zulu 8の導入

[Azul公式サイト](https://www.azul.com/downloads/)からWindows用JDK 8を取得し、以下に配置する。

```text
C:\tools\java\zulu8
```

Windowsの環境変数を設定する。

| 変数 | 設定値 |
| --- | --- |
| JAVA_HOME | C:\tools\java\zulu8 |
| Path | %JAVA_HOME%\bin を追加 |

コマンドプロンプトを開き直して確認する。

```cmd
java -version
javac -version
```

Java 8（1.8系）が表示されることを確認する。今回の検証では1.8.0_514を使用した。

### 3.2 Eclipseの導入

[Eclipse公式サイト](https://www.eclipse.org/downloads/packages/)から Eclipse IDE for Enterprise Java and Web Developers を取得する。

```text
C:\tools\EclipseEE\eclipse
```

Eclipseを起動し、ワークスペースを指定する。

```text
C:\tools\EclipseEE\eclipse\workspace
```

Eclipse自体は同梱のJava 25で起動し、プロジェクト用Java 8とは分離する。

`Window > Preferences > Java > Installed JREs` で `Add > Standard VM` を選択し、JRE homeに `C:\tools\java\zulu8` を指定する。
`Java > Installed JREs > Execution Environments` で JavaSE-1.8 にZulu 8を関連付ける。

### 3.3 Tomcatの導入

[Apache Tomcat公式サイト](https://tomcat.apache.org/download-90.cgi)からTomcat 9のWindows用ZIPを取得し、以下に展開する。

```text
C:\tools\tomcat9
```

## 4. WSL側の環境構築

WindowsのPowerShellで確認する。

```powershell
wsl --list --verbose
```

Ubuntu 24.04が未導入の場合は以下を実行する。

```powershell
wsl --install -d Ubuntu-24.04
```

Ubuntuを起動し、Gitなどを導入する。

```bash
sudo apt update
sudo apt install -y git openssh-client tree unzip
mkdir -p ~/workspace
cd ~/workspace
```

GitHubのSSH認証を事前に設定する。リポジトリへのアクセス権が必要となる。

```bash
ssh -T git@github.com
```

## 5. ソースコードの取得

WSL上で以下を実行する。

```bash
cd ~/workspace
git clone git@github.com:TSWG-b23a0253/ServerReplaceOpenLiberty.git
cd ServerReplaceOpenLiberty
cd 01-Basic-Project/struts1-sample
```

```bash
pwd
tree -a -L 3
```

## 6. プロジェクト構成

```text
struts1-sample/
├── .project
├── .classpath
├── .settings/
├── src/
│   └── sample/action/HelloAction.java
├── WebContent/
│   ├── META-INF/MANIFEST.MF
│   ├── WEB-INF/
│   │   ├── lib/                 # Struts等の実行時依存JAR
│   │   ├── struts-config.xml
│   │   └── web.xml
│   ├── hello.jsp
│   └── index.jsp
├── lib/
│   └── javax.servlet-api-3.1.0.jar
├── build.xml
├── build.properties
└── README.md
```

Servlet APIはコンパイル専用とし、WEB-INF/libには配置しない。実行時にはTomcatが提供するAPIを使用する。
依存JARがリポジトリに含まれていない場合は、承認済みの配布元から該当バージョンを取得する。

## 7. Eclipseへのプロジェクト取り込み

1. `File > Import > General > Existing Projects into Workspace` を選択する。
2. Select root directoryにWSL上のプロジェクトを指定する。
3. `Copy projects into workspace` のチェックを外す。
4. `Finish` を選択する。

取り込み先の例（ユーザー名は各自のWSL環境に合わせる）。

```text
\\wsl.localhost\Ubuntu-24.04\home\<WSLユーザー名>\workspace\ServerReplaceOpenLiberty\01-Basic-Project\struts1-sample
```

プロジェクトの `Properties` で以下を確認する。

| 項目 | 設定値 |
| --- | --- |
| Project Facets / Java | 1.8 |
| Project Facets / Dynamic Web Module | 3.1 |
| Java Build Path / Source | src |
| Default output folder | build/classes |
| Deployment Assembly | /WebContent → / |
| Deployment Assembly | /src → /WEB-INF/classes |
| Context root | struts1-sample |

`.classpath` に別端末の絶対パスが残っている場合は、Servlet APIの参照をプロジェクト内の `lib/javax.servlet-api-3.1.0.jar` またはTomcatランタイムへ変更する。Servlet APIをWebアプリへデプロイしないこと。

## 8. EclipseからTomcatを起動

1. `Window > Preferences > Server > Runtime Environments` を開く。
2. Apache Tomcat v9.0を追加する。
3. Tomcat installation directoryに `C:\tools\tomcat9` を指定する。
4. JREにZulu 8を指定する。
5. ServersビューでTomcat v9.0 Serverを作成する。
6. `Add and Remove` からstruts1-sampleを追加する。
7. Tomcatを起動する。

ブラウザで以下にアクセスする。

http://localhost:8080/struts1-sample/hello.do

`Hello Struts 1!` が表示されることを確認する。起動ログでも実行JVMがJava 8であることを確認する（過去のEclipse起動検証ではJava 25が使用されていたため）。

## 9. Antビルド

### 9.1 build.properties

```properties
# Java設定
compile.java.version=1.8
jdk.home=C:/tools/java/zulu8
encoding=UTF-8

# ディレクトリ設定
src.dir=src
web.dir=WebContent
lib.dir=lib
web.lib.dir=WebContent/WEB-INF/lib
build.dir=build/ant
classes.dir=build/ant/classes
dist.dir=dist

# 成果物設定
jar.name=client.jar
deploy.dir=dist/struts1-sample
```

JDKの配置先が異なる場合は `jdk.home` を変更する。ファイルの文字コードはUTF-8とする。

### 9.2 Antの実行設定

`build.xml` を右クリックし、`Run As > Ant Build...` を選択する。

- Targets：build
- JRE：Run in the same JRE as the workspace

Ant自体はEclipseのJava 25で実行し、`javac` は `fork="true"` と `executable="${jdk.home}/bin/javac.exe"` によりZulu 8を使用する。
別途Antをインストールする必要はない。

### 9.3 ビルド処理

| ターゲット | 処理内容 |
| --- | --- |
| clean | Antの旧成果物を削除 |
| init | 出力ディレクトリを生成 |
| compile | Java 8でコンパイル |
| jar | client.jarを生成 |
| deploy | Webコンテンツとclient.jarを集約 |
| build | cleanからdeployまで実行 |

正常終了時は `BUILD SUCCESSFUL` が表示される。

### 9.4 成果物の確認

WSL上で実行する。

```bash
tree dist
unzip -l dist/client.jar
```

```text
dist/
├── client.jar
└── struts1-sample/
    ├── META-INF/MANIFEST.MF
    ├── WEB-INF/
    │   ├── lib/
    │   │   ├── client.jar
    │   │   └── その他の依存JAR
    │   ├── struts-config.xml
    │   └── web.xml
    ├── hello.jsp
    └── index.jsp
```

`client.jar` に `sample/action/HelloAction.class` が含まれることを確認する。
Java 8向けクラスファイルの確認は、WSLからWindowsのjavapを使用して行える。

```bash
/mnt/c/tools/java/zulu8/bin/javap.exe -verbose \
  -classpath "$(wslpath -w "$PWD/dist/client.jar")" \
  sample.action.HelloAction | grep 'major version'
```

期待値：`major version: 52`

## 10. Ant成果物を使用したTomcat起動（次の検証）

Eclipse側のTomcatを停止する。WSLで既存の配置を確認する。

```bash
ls -l /mnt/c/tools/tomcat9/webapps/
```

既存のstruts1-sampleディレクトリやWARがある場合は、上書きせずwebappsの外へ退避する。退避先が存在しないことを確認する。

```bash
cp -r dist/struts1-sample /mnt/c/tools/tomcat9/webapps/
```

Windowsのコマンドプロンプトで起動する。

```cmd
set "JAVA_HOME=C:\tools\java\zulu8"
set "JRE_HOME=%JAVA_HOME%"
set "CATALINA_HOME=C:\tools\tomcat9"
set "CATALINA_BASE=%CATALINA_HOME%"
cd /d C:\tools\tomcat9\bin
catalina.bat run
```

http://localhost:8080/struts1-sample/hello.do にアクセスする。
終了時は起動したコンソールでCtrl+Cを押す。

この検証ではEclipseの自動コンパイル成果物ではなく、Antで生成したclient.jarを使用する。

## 11. トラブルシューティング

| 事象 | 対処 |
| --- | --- |
| Ant Buildが表示されない | build.xmlのXML宣言を1行目に配置し、保存・Refreshする |
| Ant起動時のJNIエラー | AntのJREをEclipseと同じJavaに変更する |
| 25.0.5.1は無効なターゲット・リリース | java.versionは予約済みのシステムプロパティと衝突するため、compile.java.versionを使用する |
| Error running ${jdk.home} | build.propertiesのjdk.homeと読み込み設定を確認する |
| 日本語コメントを保存できない | build.propertiesのProperties > ResourceでUTF-8を指定する |
| Tomcatで404 | Deployment Assembly、Context root、Publish状況を確認する。必要に応じてProject Clean、Server Clean、Publishを実施する |
| 8080ポートが使用中 | Eclipse側などの既存Tomcatを停止する |

## 12. Git管理

ソース、Eclipseプロジェクト設定、Ant設定、READMEおよび必要な依存ライブラリを管理する。依存JARの再配布条件とライセンスを確認する。

.gitignoreの例：

```gitignore
/build/
/dist/
/.metadata/
*.class
*.war
*.bak
```

JDK、Eclipse、Tomcat本体および個人のSSH鍵はコミットしない。

## 13. 検証状況・今後の予定

- [x] WindowsへのZulu 8導入
- [x] Eclipse・Tomcat・Struts 1の基本環境構築
- [x] Eclipse管理のTomcatでStrutsの動作確認
- [x] WSL上へのソース移行とEclipseからの編集
- [x] Antによるclient.jar生成
- [x] WARなしのデプロイ用成果物生成
- [ ] クラスファイルのJava 8互換性確認
- [ ] Ant成果物を使用したTomcat / Java 8での動作確認
- [ ] WSLへのTemurin 8導入
- [ ] Libertyの構築およびWARなしの動作確認
- [ ] Docker環境構築
- [ ] Java 8からJava 25への移行検証
- [ ] RHEL 8からRHEL 10への移行検証

## 14. 注意事項

Struts 1はサポート終了済みで、古い依存ライブラリも含む。本環境は移行検証専用とし、外部公開や本番利用は行わない。
Liberty、Java 25、RHEL 10の組み合わせについては、対応バージョンおよびJava EE / Jakarta EE互換性を別途確認する。
