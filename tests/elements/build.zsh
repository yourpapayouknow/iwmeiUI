#!/bin/zsh
# 按上游Quartz配置构建隔离验证程序
set -eu
cd "${0:A:h:h:h}"
source tests/elements/head.zsh
mkdir -p .build/element-test
cd .build/element-test

un=$art/external/libunibreak/src
cs=($un/{emojidef,graphemebreak,linebreak,linebreakdata,linebreakdef,unibreakbase,unibreakdef,wordbreak}.c)
clang -target $target -O2 -c $cs
# 按相对路径区分同名控件与样式
src=()
while read -r f; do
    if [[ $f == src/*.cpp ]]; then src+=("$lib/$f"); fi
done < $lib/CMakeLists.txt
src+=($lib/host/macos/*.mm $art/src/artist/{rect,resources,svg_path}.cpp $art/impl/macos/quartz2d/*.mm)
objects=()
for f in $cs; do objects+=("${f:t:r}.o"); done
for ((i=1; i<=${#src}; i+=3)); do
    pids=()
    for f in ${src[i,i+2]}; do
        rel=${f#$lib/}
        obj=${rel//\//_}.o
        objects+=("$obj")
        clang++ $common -c "$f" -o "$obj" &
        pids+=($!)
    done
    for p in $pids; do wait $p; done
done
# 验证未修改的官方示例，仅链接
clang++ $common "$root/examples/buttons/main.cpp" $objects -framework Cocoa -framework QuartzCore -framework Accelerate -framework CoreText -o buttons
# 链接Swift宿主与现成控件
clang++ $common -c $testdir/Probe.mm -o Probe.o
lnkprb inspect Probe.o $objects
