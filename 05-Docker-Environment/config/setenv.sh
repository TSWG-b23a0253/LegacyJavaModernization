#!/bin/bash

# Java実行環境
export JAVA_HOME=/opt/java/temurin8

# JVMメモリ設定
export CATALINA_OPTS="-Xms256m -Xmx1024m"

# 文字コード設定
export JAVA_OPTS="-Dfile.encoding=UTF-8"
