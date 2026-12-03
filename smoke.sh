#!/bin/sh
# Push a one-gate design through xst, ngdbuild and map. Run inside the container.
# map is the first step that checks out a license.
set -u
part=${1:-xc6slx150-fgg484-3}
echo 'module t(input a, input b, output y); assign y = a & b; endmodule' > t.v
echo "run -ifn t.v -ifmt Verilog -top t -ofn t.ngc -p $part" > t.xst
for step in "xst -ifn t.xst" "ngdbuild -p $part t.ngc t.ngd" "map -w -p $part -o t_map.ncd t.ngd t.pcf"; do
    name=${step%% *}
    if $step > "$name.out" 2>&1; then
        echo "$part $name ok"
    else
        status=$?
        tail -n 20 "$name.out"
        echo "$part $name failed ($status)"
        exit "$status"
    fi
done
