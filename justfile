# ISE 14.7 in podman. Run `just` for the list.

tar      := env("ISE_TAR", "/var/lib/tiles/xilinx/Xilinx_ISE_DS_Lin_14.7_1015_1.tar")
uhd      := env("UHD_DIR", env("HOME") / "uhd")
store    := "/build/ise"
installer := store / "installer/Xilinx_ISE_DS_Lin_14.7_1015_1"
b200_dir := uhd / "fpga/usrp3/top/b200"

default:
    @just --list

# unpack the installer from the tar (about 6 GB), unless already unpacked
unpack:
    mkdir -p {{store}}/installer {{store}}/storage {{store}}/work
    test -x {{installer}}/bin/lin64/batchxsetup || tar -xf {{tar}} -C {{store}}/installer --no-same-owner

# build the ISE image; running the installer accepts the Xilinx and third-party EULAs
build *args: unpack
    ./build.sh {{args}}

# regenerate the installer's sample options file, for comparison with install.options
sample-options: unpack
    ./p build --target base -t localhost/ise-base:18.04 .
    ./p run --rm --network none -v {{installer}}:/installer:ro -v {{store}}/work:/work \
        localhost/ise-base:18.04 /installer/bin/lin64/batchxsetup --samplebatchscript /work/sample.options
    cat {{store}}/work/sample.options

# install a license file; name is "embedded" (node-locked) or "webpack"
add-license file name="embedded":
    install -d -m 700 license
    install -m 600 {{quote(file)}} license/{{name}}.lic

# interactive shell in the container, with the UHD tree mounted
shell:
    cd {{quote(uhd)}} && '{{justfile_directory()}}/ise' bash -i

# push a one-gate design through xst, ngdbuild and map (checks tools, license, cpuinfo patch)
smoke part="xc6slx150-fgg484-3":
    rm -rf {{store}}/work/smoke && mkdir -p {{store}}/work/smoke
    cp smoke.sh {{store}}/work/smoke/
    cd {{store}}/work/smoke && '{{justfile_directory()}}/ise' sh smoke.sh {{part}} </dev/null

# build a UHD FPGA image (B200 or B210); output capped at 50 MB, time at 4 hours
fpga target="B210":
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p {{store}}/work
    log={{store}}/work/{{target}}.log
    cd {{quote(b200_dir)}}
    timeout -k 60 4h '{{justfile_directory()}}/ise' make {{target}} </dev/null 2>&1 | head -c 50000000 >"$log" \
        || { tail -n 40 "$log"; echo "build failed, log: $log"; exit 1; }
    cat build/usrp_$(echo {{target}} | tr A-Z a-z)_fpga.rpt

# remove the build directory of one target (a failed run can leave a stale b200.bin)
fpga-clean target="B210":
    rm -rf {{quote(b200_dir / ("build-" + target))}}

# undo the device line that a UHD build rewrites in the tracked coregen.cgp files
uhd-restore:
    git -C {{quote(uhd)}} checkout -- fpga/usrp3/top/b200/coregen/coregen.cgp fpga/usrp3/top/b200/coregen_dsp/coregen.cgp

# images in the ISE store, and disk use
status:
    ./p images
    df -h {{store}}

# drop dangling images (install stage, build cache) from the ISE store only
prune:
    ./p image prune -f

# delete the unpacked installer; `just unpack` brings it back
clean-installer:
    rm -rf {{store}}/installer
