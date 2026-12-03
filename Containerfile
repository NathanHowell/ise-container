FROM docker.io/library/ubuntu:18.04 AS base
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      make libglib2.0-0 libsm6 libice6 libx11-6 libxext6 libxi6 libxrender1 \
      libxrandr2 libxtst6 libfreetype6 libfontconfig1 libncurses5 \
 && rm -rf /var/lib/apt/lists/*

FROM base AS install
COPY install.options /tmp/install.options
# The installer is bind-mounted at /installer (build -v), so it never enters a layer.
# Batch mode still prompts for the Xilinx and third-party EULAs; `yes Y` answers them.
# If an answer is ever refused it re-prompts forever, so output is capped at 5 MB
# (an uncapped run once wrote 100 GB) and the run is time-limited.
ENV TERM=xterm
RUN --network=none yes Y \
 | timeout -k 60 2h /installer/bin/lin64/batchxsetup --batch /tmp/install.options 2>&1 \
 | head -c 5000000 > /tmp/install.log; \
 if test -x /opt/Xilinx/14.7/ISE_DS/ISE/bin/lin64/xst; then tail -n 20 /tmp/install.log; \
 else tail -c 4000 /tmp/install.log; exit 1; fi

FROM base
COPY --from=install /opt/Xilinx /opt/Xilinx
# UHD's post-build timing check is a python3 script. It goes after the copy so
# that adding it did not require running the installer again.
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends python3 \
 && rm -rf /var/lib/apt/lists/*
