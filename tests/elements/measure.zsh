#!/bin/zsh
# 仅调用不激活窗口的诊断入口
set -eu
cd "${0:A:h:h:h}"
probe=.build/element-test/inspect
print 'pair,mode,cpu_2s,wall_s,polls,entry,application,accessory,menu,model,root,window,theme,layout,drained'
for pair in {1..7}; do
    modes=(empty elements)
    if (( pair % 2 == 0 )); then modes=(elements empty); fi
    for mode in $modes; do
        cpu=$("$probe" "$mode")
        if [[ $mode == elements ]]; then
            stages=$("$probe" inspect)
        else
            stages=$(.build/release/demo inspect-shell)
        fi
        print "$pair,$mode,$cpu,$stages"
    done
done
