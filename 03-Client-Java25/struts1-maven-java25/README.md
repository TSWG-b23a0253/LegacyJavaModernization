# 03-Client-Java25

## 1. 目的

Struts 1.3.10を使用する既存Mavenプロジェクトについて、Windows側のビルドJDKをAzul Zulu 8からAzul Zulu 25へ変更し、Java 25向けコンパイルおよびEclipse・Tomcatでの動作を検証する。

## 2. 検証環境

| 項目 | 設定 |
|---|---|
| OS | Windows / WSL Ubuntu 24.04 |
| IDE | Eclipse IDE for Enterprise Java |
| ビルドJDK | Azul Zulu 25.0.5.1 |
| JDK配置先 | `C:\tools\java\zulu25` |
| ビルドツール | Maven（Eclipse内蔵） |
| フレームワーク | Struts 1.3.10 |
| Servlet API | 3.1 |
| Webサーバー | Apache Tomcat 9.0.125 |
| コンパイル対象 | Java 25 |

## 3. プロジェクト構成

```text
03-Client-Java25/
├── README.md
└── struts1-maven-java25/
    ├── .classpath
    ├── .project
    ├── .settings/
    ├── pom.xml
    ├── src/sample/action/HelloAction.java
    ├── resources/
    ├── test/
    ├── test-resources/
    └── WebContent/
        ├── index.jsp
        ├── hello.jsp
        └── WEB-INF/
            ├── web.xml
            └── struts-config.xml
```

## 4. 移行手順

### 4.1 JDKの準備

Azul Zulu 25のWindows x64 JDKを `C:\tools\java\zulu25` に展開する。

```cmd
C:\tools\java\zulu25\bin\java.exe -version
C:\tools\java\zulu25\bin\javac.exe -version
```

Eclipseの Window → Preferences → Java → Installed JREs でZulu 25を登録する。既存のZulu 8は維持する。

### 4.2 プロジェクトのコピー

WSLでリポジトリのルートから実行する（新規作成時のみ）。

```bash
rsync -a --exclude=target --exclude=build --exclude=dist \
  02-Build-Migration/struts1-maven/ \
  03-Client-Java25/struts1-maven-java25/
```

`.project`、`.classpath`、`.settings/org.eclipse.wst.common.component`、`pom.xml` 内のプロジェクト名を `struts1-maven-java25` に変更する。置換の二重実行に注意する。

### 4.3 pom.xmlの変更

Java 8のsource/target指定を削除し、以下に変更する。

```xml
<maven.compiler.release>25</maven.compiler.release>
<jdk.home>C:/tools/java/zulu25</jdk.home>
```

既存のmaven-compiler-pluginのforkおよびjavac指定を維持する。

```xml
<fork>true</fork>
<executable>${jdk.home}/bin/javac.exe</executable>
```

プロジェクト名、groupId、artifactId、build直下のfinalNameを `struts1-maven-java25` に変更する。windows-buildプロファイルの出力先は以下とする。

```xml
<build.output.dir>C:/tools/maven-build/struts1-maven-java25</build.output.dir>
```

Struts、Servlet API、JAR/WAR生成処理は既存設定を維持する。

### 4.4 Eclipseの設定

| 設定 | 値 |
|---|---|
| Java Build Path / JRE | zulu25 |
| Java Compiler | 25 |
| Project Facets / Java | 25 |
| Dynamic Web Module | 3.1 |
| Default output folder | target/classes |

Eclipseの開発用出力先はプロジェクト内のtarget/classesとし、windows-buildプロファイルはMaven実行構成でのみ使用する。

### 4.5 Mavenビルド

Run Configurations → Maven Buildで以下を設定する。

| 項目 | 値 |
|---|---|
| Base directory | Java 25版プロジェクト |
| Goals | clean package |
| Profiles | windows-build |
| JRE | zulu25 |

実行結果：BUILD SUCCESS（3.021秒）。ログで `javac [forked debug release 25]` を確認した。

生成先：`C:\tools\maven-build\struts1-maven-java25`

```text
client-classes.jar
client.jar
struts1-maven-java25.war
```

### 4.6 クラスファイルバージョン確認

```cmd
C:\tools\java\zulu25\bin\javap.exe -verbose -classpath C:\tools\maven-build\struts1-maven-java25\client.jar sample.action.HelloAction | findstr "major"
```

期待値：`major version: 69`（Java 25）。実測結果は未確認。

### 4.7 Eclipse・Tomcat動作確認

ServersタブのAdd and RemoveからJava 25版プロジェクトを追加する。Tomcatを停止し、Project Clean、Server Clean、Publish、Startを実施する。

アクセス先：`http://localhost:8080/struts1-maven-java25/hello.do`

結果：`Hello Struts 1!` の画面表示に成功。

WAR単体での起動検証は対象外とする。

## 5. 発生した問題と対処

| 問題 | 対処・結果 |
|---|---|
| プロジェクト名のjava25二重付与 | 設定ファイルの名称を修正し再ビルド。正常な出力先を確認 |
| HTTP 500 / ClassNotFoundException: sample.action.HelloAction | EclipseのビルドパスとDeployment Assemblyを確認する手順を案内。Tomcat配置先にHelloAction.classが存在することを確認し、その後画面表示に成功。厳密な根本原因は未確定 |
| Jansiのnative access警告 | ビルドへの影響なし。必要に応じMaven実行構成のVM argumentsに `--enable-native-access=ALL-UNNAMED` を指定 |
| maven-jar-pluginのfinalName警告 | JAR生成は成功。警告は残存 |

WSLのパスがEclipseのJava Build Pathに重複登録される場合は、不正なソースパスを削除し、target/classesへの出力を確認する。

## 6. 検証結果

| 検証項目 | 結果 |
|---|---|
| Java 25向けMavenコンパイル | 成功 |
| client.jar生成 | 成功 |
| WAR生成 | 成功 |
| Eclipse・Tomcat起動 | 成功 |
| Struts初期化・Action実行・JSP表示 | 成功 |
| class major version 69の実測 | 未確認 |
| WAR単体起動 | 対象外 |

今回のclient.jarはサンプルのサーバー側Actionクラスを格納したJARであり、独立したクライアントアプリケーションではない。Java 25向けクラスをJava 8のサーバーJVMで実行することはできない。今回の成功はサンプルの範囲に限定され、業務システム全体の互換性を保証しない。

## 7. 次工程

- class major versionの確認
- Gitコミット・プッシュ（生成物target、JAR、WARは除外）
- 04-Linux-Environmentの検証
