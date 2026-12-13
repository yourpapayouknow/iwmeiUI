#!/bin/zsh
# 按配对序号核验样本并比较两端中位数
set -eu
typeset -A points
typeset -a fields
typeset -i count=0
while IFS=, read -r pair app idle cpu rss peak wall idleRSS idlePhys activePhys steps; do
    [[ $pair == pair ]] && continue
    [[ $pair == [1-7] && ($app == demo || $app == baseline) && $steps == 120 ]] || exit 2
    [[ -z ${points[$pair,$app,1]-} ]] || exit 3
    fields=($idle $cpu $rss $peak $wall $idleRSS $idlePhys $activePhys)
    (( ${#fields} == 8 )) || exit 4
    for i in {1..8}; do
        [[ ${fields[$i]} =~ '^[0-9]+([.][0-9]+)?$' ]] || exit 5
        points[$pair,$app,$i]=${fields[$i]}
    done
    (( ++count ))
done < "${1:?需要样本文件}"
(( count > 0 && count % 2 == 0 )) || exit 6
typeset -i pairs=$((count / 2))
for (( pair=1; pair<=pairs; ++pair )); do
    [[ -n ${points[$pair,demo,1]-} && -n ${points[$pair,baseline,1]-} ]] || exit 6
done
names=(idle_cpu cpu rss peak wall idle_rss idle_phys active_phys)
print 'metric,demo,baseline,reduction_pct,wins'
for i in {1..8}; do
    left=()
    right=()
    wins=0
    for (( pair=1; pair<=pairs; ++pair )); do
        left+=(${points[$pair,demo,$i]})
        right+=(${points[$pair,baseline,$i]})
        if (( left[pair] < right[pair] )); then (( ++wins )); fi
    done
    # 对实际完成的配对执行插入排序
    for series in left right; do
        values=("${(@P)series}")
        for (( j=2; j<=pairs; ++j )); do
            v=$values[$j]
            k=$j
            while (( k > 1 && values[k-1] > v )); do
                values[$k]=$values[$((k-1))]
                (( --k ))
            done
            values[$k]=$v
        done
        # 偶数样本取中间两项的均值
        mid=$(( (values[(pairs+1)/2] + values[(pairs+2)/2]) / 2.0 ))
        if [[ $series == left ]]; then a=$mid; else b=$mid; fi
    done
    (( b > 0 )) || exit 7
    printf '%s,%s,%s,%.2f,%d\n' "$names[$i]" "$a" "$b" "$((100.0*(1.0-1.0*a/b)))" "$wins"
done
