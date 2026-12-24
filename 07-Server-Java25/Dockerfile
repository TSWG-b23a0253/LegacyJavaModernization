# ベースOS
FROM almalinux:10

# Java・Libertyの環境変数設定
ENV JAVA_HOME=/opt/java/temurin25
ENV WLP_HOME=/opt/liberty/wlp
ENV WLP_USER_DIR=/opt/liberty/wlp/usr
ENV PATH="${JAVA_HOME}/bin:${WLP_HOME}/bin:${PATH}"

# 必要なOSパッケージのインストール
RUN dnf install -y \
        tar \
        gzip \
        unzip \
        fontconfig \
        shadow-utils \
        tzdata \
    && dnf clean all \
    && rm -rf /var/cache/dnf

# インストールディレクトリの作成
RUN mkdir -p ${JAVA_HOME} /opt/liberty

# Javaアーカイブの展開
ADD packages/temurin25.tar.gz /tmp/java/

RUN cp -a /tmp/java/*/. ${JAVA_HOME}/ \
    && rm -rf /tmp/java

# Libertyアーカイブのコピー
COPY packages/openliberty.zip /tmp/openliberty.zip

# Libertyの展開
RUN unzip -q /tmp/openliberty.zip -d /opt/liberty \
    && rm -f /tmp/openliberty.zip

# Libertyサーバーの作成
RUN ${WLP_HOME}/bin/server create defaultServer

# Liberty設定ファイルのコピー
COPY config/server.xml \
    ${WLP_USER_DIR}/servers/defaultServer/server.xml

COPY config/server.env \
    ${WLP_USER_DIR}/servers/defaultServer/server.env

COPY config/jvm.options \
    ${WLP_USER_DIR}/servers/defaultServer/jvm.options

# Liberty実行ユーザーの作成
# Liberty実行ユーザーの作成
RUN useradd -r -u 10001 liberty \
    && chmod -R a+rX ${WLP_HOME} \
    && chown -R liberty:liberty ${WLP_USER_DIR}

# 非rootユーザーへの切り替え
USER liberty

# 作業ディレクトリ
WORKDIR ${WLP_HOME}

# HTTP・HTTPSポート
EXPOSE 9080 9443

# Libertyのフォアグラウンド起動
CMD ["bin/server", "run", "defaultServer"]
