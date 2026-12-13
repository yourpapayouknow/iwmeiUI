#!/bin/zsh
# 编译相同部署目标的两种诊断程序
set -eu
cd "${0:A:h:h:h}"
swift build -c release
clang -O2 -fobjc-arc -target arm64-apple-macosx14.0 -framework Cocoa tests/host/main.m -o .build/host
swiftc -swift-version 6 -O -parse-as-library -target arm64-apple-macosx14.0 -I .build/release Sources/Scene/{Metrics,TestDisplay}.swift tests/host/Metal.swift .build/release/Head.o -o .build/metalscope
