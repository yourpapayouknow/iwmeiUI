#!/bin/zsh
# 统一Quartz探针的头文件、最低系统版本与链接参数
root=$PWD/references/elements
lib=$root/lib
art=$lib/artist/lib
target=arm64-apple-macosx14.0
common=(-target $target -std=c++20 -fobjc-arc -O2 -DNDEBUG -DARTIST_QUARTZ_2D -DELEMENTS_HOST_UI_LIBRARY_COCOA -DELEMENTS_CLASS_PREFIX=Iw -DARTIST_CLASS_PREFIX=Iw -I$root/../quill/include -I$lib/include -I$art/include -I$art/infra/include -I$art/external/libunibreak/src -I$root/../asio/asio/include)
testdir=$PWD/tests/elements

# 链接同一Swift测试入口
lnkprb() {
    local dest=$1
    shift
    swiftc -swift-version 6 -O -target $target -I ../release -I "$testdir" "$testdir/main.swift" ../release/{Scene,Head}.o "$@" -framework Cocoa -framework QuartzCore -framework Accelerate -framework CoreText -o "$dest"
}
