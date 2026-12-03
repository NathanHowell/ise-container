#!/bin/sh
set -eu
cd "$(dirname "$0")"
./p build -v /build/ise/installer/Xilinx_ISE_DS_Lin_14.7_1015_1:/installer:ro -t localhost/ise:14.7 . "$@"
