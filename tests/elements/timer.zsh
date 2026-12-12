#!/bin/zsh
# 在独立构建目录仅替换上游计时器间隔
set -eu
cd "${0:A:h:h:h}"
source tests/elements/head.zsh
src=$root/lib/host/macos/base_view.mm
cd .build/element-test
[[ -x inspect && -f host_macos_base_view.mm.o ]] || exit 2
[[ $(grep -cF 'scheduledTimerWithTimeInterval : 0.001' "$src") == 1 ]] || exit 3
tmp=$(mktemp -d "$PWD/interval.XXXXXX")
sed 's/scheduledTimerWithTimeInterval : 0\.001/scheduledTimerWithTimeInterval : (1.0 \/ 60.0)/' "$src" > "$tmp/base_view.mm"
clang++ $common -c "$tmp/base_view.mm" -o "$tmp/interval.o"
objects=(*.o)
objects=("${(@)objects:#host_macos_base_view.mm.o}")
lnkprb compare $objects "$tmp/interval.o"
# 交替运行，保留相同视图和离屏内容
print 'pair,mode,cpu_2s,wall_s,polls'
for pair in {1..7}; do
    modes=(inspect compare)
    if (( pair % 2 == 0 )); then modes=(compare inspect); fi
    for mode in $modes; do
        row=$(./$mode elements)
        print "$pair,$mode,$row"
    done
done
