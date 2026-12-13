#!/bin/zsh
# 交替执行同一组可见窗口负载
set -eu
if [[ -z ${IWMEI_TEST_DISPLAY:-} ]]; then
    print -u2 '请将 IWMEI_TEST_DISPLAY 设为扩展屏编号或 main'
    exit 16
fi
cd "${0:A:h:h}"
print 'pair,app,idle_s,cpu_s,rss_bytes,peak_bytes,wall_s,idle_rss,idle_phys,active_phys,steps'
# 默认只跑一对，额外轮次由调用者显式指定
pairs=${1:-1}
[[ $pairs == [1-7] ]] || exit 2
for (( pair=1; pair<=pairs; ++pair )); do
    apps=(demo baseline)
    if (( pair % 2 == 0 )); then apps=(baseline demo); fi
    for app in $apps; do
        row=$(.build/release/$app bench)
        [[ $row == *,120 ]] || exit 8
        print "$pair,$app,$row"
    done
done
