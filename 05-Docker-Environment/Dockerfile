# ベースOS
FROM almalinux:10

# Java・Tomcatの環境変数設定
ENV JAVA_HOME=/opt/java/temurin8
ENV CATALINA_HOME=/opt/tomcat9
ENV CATALINA_BASE=/opt/tomcat9
ENV PATH="${JAVA_HOME}/bin:${CATALINA_HOME}/bin:${PATH}"

# 必要なOSパッケージのインストール
RUN dnf install -y tar gzip fontconfig shadow-utils tzdata \
    && dnf clean all \
    && rm -rf /var/cache/dnf

# インストールディレクトリの作成
RUN mkdir -p ${JAVA_HOME} ${CATALINA_HOME}

# Javaの展開
ADD packages/temurin8.tar.gz /tmp/java/

RUN cp -a /tmp/java/*/. ${JAVA_HOME}/ \
    && rm -rf /tmp/java

# Tomcatの展開
ADD packages/apache-tomcat-9.0.125.tar.gz /tmp/tomcat/

RUN cp -a /tmp/tomcat/*/. ${CATALINA_HOME}/ \
    && rm -rf /tmp/tomcat

# Tomcatの実行環境設定
COPY config/setenv.sh ${CATALINA_HOME}/bin/setenv.sh

# Tomcat実行ユーザーの作成
RUN useradd -r -u 10001 tomcat \
    && chown -R tomcat:tomcat ${CATALINA_HOME} \
    && chmod +x ${CATALINA_HOME}/bin/*.sh

# 非rootユーザーへの切り替え
USER tomcat

# 作業ディレクトリ
WORKDIR ${CATALINA_HOME}

# HTTPポート
EXPOSE 8080

# Tomcatの起動
CMD ["bin/catalina.sh", "run"]
