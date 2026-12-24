# Struts1 Maven移行検証

## 1. 概要

AntでビルドしていたStruts1のWebアプリケーションをMavenへ移行する。
既存のJavaソースおよびWebContentのディレクトリ構成を維持し、依存ライブラリ管理とビルド処理をMaven化する。

## 2. 検証範囲

- AntからMavenへのビルド移行
- 依存ライブラリのMaven管理
- Java 8によるコンパイル
- client.jarおよびWARの生成
- Eclipse管理のTomcatによる動作確認

WAR単体でのデプロイ・動作確認は、今後も本検証の対象外とする。

## 3. 開発環境

| 項目 | 設定 |
|---|---|
| 開発端末 | Windows |
| ソース・Git管理 | WSL Ubuntu 24.04 |
| IDE | Eclipse Enterprise Java and Web Developers |
| Maven | Eclipse内蔵Maven（EMBEDDED） |
| Maven実行JDK | Java 25 |
| コンパイル用JDK | Azul Zulu 8（C:/tools/java/zulu8） |
| Webサーバー | Apache Tomcat 9.0.125 |
| Tomcat実行JDK（検証時） | Java 25 |
| Struts | 1.3.10 |
| Servlet API | 3.1.0 |

## 4. ディレクトリ構成

```text
struts1-maven/
├── README.md
├── pom.xml
├── src/
│   └── sample/action/HelloAction.java
├── resources/
├── test/
├── test-resources/
├── WebContent/
│   ├── META-INF/MANIFEST.MF
│   ├── WEB-INF/
│   │   ├── struts-config.xml
│   │   └── web.xml
│   ├── hello.jsp
│   └── index.jsp
├── .project
├── .classpath
└── .settings/
```

Ant用のbuild.xml、build.propertiesおよび手動管理JARは削除済み。

## 5. Maven設定

### 5.1 依存ライブラリ

| ライブラリ | バージョン | 用途 |
|---|---|---|
| struts-core | 1.3.10 | Struts本体 |
| struts-taglib | 1.3.10 | JSPタグライブラリ |
| javax.servlet-api | 3.1.0 | コンパイル専用（provided） |

その他の推移的依存ライブラリはMavenが管理する。

### 5.2 ビルドプラグイン

| プラグイン | バージョン | 用途 |
|---|---|---|
| maven-compiler-plugin | 3.13.0 | Azul Zulu 8でコンパイル |
| maven-jar-plugin | 3.4.2 | client-classes.jar生成 |
| maven-antrun-plugin | 3.1.0 | client.jarへのコピー |
| maven-war-plugin | 3.4.0 | WAR生成 |

client.jarにはコンパイル済みのアプリケーションクラスを格納する。独立したクライアントアプリケーションではない。

### 5.3 出力先

| 用途 | プロファイル | 出力先 |
|---|---|---|
| Eclipse開発 | 指定なし | プロジェクト内のtarget/ |
| Maven成果物生成 | windows-build | C:/tools/maven-build/struts1-maven/ |

WSL上でのJAR生成時にファイルアクセスエラーが発生したため、成果物生成時はWindowsローカルに出力する。

## 6. ビルド手順

### 6.1 Zドライブの割り当て

Windowsのコマンドプロンプトで実行する（未割り当ての場合）。

```cmd
subst Z: "\\wsl.localhost\Ubuntu-24.04\home\b23a0253\workspace"
```

端末固有のユーザー名・パスは環境に合わせて変更する。再起動後は再設定が必要な場合がある。

### 6.2 EclipseのMaven実行設定

Run → Run Configurations → Maven Build を開く。

| 項目 | 設定値 |
|---|---|
| Name | struts1-maven |
| Base directory | Z:\ServerReplaceOpenLiberty\02-Build-Migration\struts1-maven |
| Goals | clean package |
| Profiles | windows-build |
| Maven Runtime | EMBEDDED |
| JRE | Java 25 |

Apply → Run を実行し、BUILD SUCCESSを確認する。Mavenの個別インストールは不要。

### 6.3 生成成果物

```text
C:/tools/maven-build/struts1-maven/
├── classes/
├── client-classes.jar
├── client.jar
├── struts1-maven.war
└── struts1-maven/
```

WARにはWEB-INF/lib/client.jarとMaven依存ライブラリを格納する。WEB-INF/classesのクラスはWARから除外し、二重格納を防止する。

## 7. Eclipse・Tomcat動作確認

Java Build PathのSourceにsrc、resources、test、test-resourcesを設定する。Default output folderはstruts1-maven/target/classesとする。

Deployment Assemblyの主な設定：

| Source | Deploy Path |
|---|---|
| /WebContent | / |
| /src | /WEB-INF/classes |
| /resources | /WEB-INF/classes |
| Maven Dependencies | /WEB-INF/lib |

Project → Build Automaticallyを有効にし、必要に応じてProject → Cleanを実行する。ServersタブでTomcatにstruts1-mavenを登録し、Clean、Publish、起動を行う。

アクセス先：http://localhost:8080/struts1-maven/hello.do

期待結果：`Hello Struts 1!`

EclipseのデプロイはMavenで生成したWARを直接使用するものではない。

## 8. トラブルシューティング

| 事象 | 対応 |
|---|---|
| Error assembling JAR / ファンクションが間違っています | Zドライブ経由でMavenを実行し、windows-buildを指定する |
| Maven Update Project / outputDir is null | 出力先をプロファイルで分離し、.classpathとWTP設定を確認する |
| WSL.LOCALHOSTから始まる不正なソースパス | Java Build Path → Sourceで赤い×印の不正な参照を削除する |
| ClassNotFoundException: sample.action.HelloAction | Eclipseのソースパスと出力先を確認し、再ビルド・再デプロイする |
| Jansiのnative access警告 | Java 25による警告。必要に応じてMaven実行時のVM引数に--enable-native-access=ALL-UNNAMEDを指定する |
| finalName is read-only | JAR生成プラグインの設定に起因する警告。現行ビルドでは成功している |

Maven Update Project（Alt + F5）で不正なパスが再生成される問題は暫定対応中。EclipseへのZドライブ経由の再登録は今後の検討事項とする。

## 9. Git管理

生成成果物はGit管理対象外とする。除外設定例：

```gitignore
target/
build/
dist/
tools/maven-build/
*.class
```

## 10. 検証結果

| 項目 | 結果 |
|---|---|
| Maven依存ライブラリ管理 | 成功 |
| Java 8コンパイル | 成功 |
| client.jar生成 | 成功 |
| WAR生成 | 成功 |
| windows-buildプロファイル | 成功 |
| Eclipse・Tomcat動作確認 | 成功 |
| WAR単体動作確認 | 対象外 |
| Java 8でのTomcat実行確認 | 未実施 |

最終確認日：2026年12月24日。Mavenビルド時間：3.638秒。

## 11. 今後の対応

- Maven Update Projectのパス問題の根本対応
- ビルド警告の解消
- Java 8でのTomcat実行環境の確認
- Gradle版の構築

Struts1はサポート終了済みのため、本プロジェクトは隔離された移行検証環境で使用する。
