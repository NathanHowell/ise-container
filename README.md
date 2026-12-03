# ise-container

Xilinx ISE 14.7 (System Edition) in podman, for building USRP B2x0 FPGA images
(Spartan-6) from the command line.

## Requirements

- x86-64 Linux, rootless podman, `just`
- `Xilinx_ISE_DS_Lin_14.7_1015_1.tar` (default location in the `justfile`,
  override with `ISE_TAR`)
- About 100 GB free on `/build` to build the image (peak use is over 80 GB);
  the finished image is 21 GB
- A license file. The XC6SLX150 on the B210 is outside WebPACK, as far as we
  know; we use a node-locked Embedded Edition license
- A UHD checkout in `~/uhd` (override with `UHD_DIR`)

## Setup

    just add-license /path/to/Xilinx.lic embedded
    just build      # unpacks the installer, then installs into the image
    just smoke      # one-gate design through xst, ngdbuild, map

`just build` runs the installer unattended and answers `Y` to its license
prompts. Only run it if you accept the Xilinx and third-party agreements.
Do not push the image to a registry: it contains licensed software.

## Use

    just fpga B210      # or B200
    just uhd-restore    # undo the build's edits to coregen.cgp
    just shell
    just                # all recipes

`./ise <command>` runs any command in the container, with the enclosing git
tree (or the current directory) mounted at the same path.

## Files

| File | Purpose |
|---|---|
| `Containerfile` | base libraries, install stage, final image with `/opt/Xilinx` |
| `install.options` | batch installer choices (no cable drivers, WebTalk or license tool) |
| `build.sh` | builds the image with the unpacked installer bind-mounted |
| `p` | podman against the separate store in `/build/ise` |
| `ise` | runs a command in the image |
| `smoke.sh` | the check behind `just smoke` |
| `license/` | license files, ignored by git |

The store is separate from your normal podman storage, so plain `podman images`
does not list the image; use `./p images`.

## Workarounds

- **`map` segfaults** in `libSecurity_FNP.so`: the 2013 FlexNet code overflows
  on a modern CPU's long `/proc/cpuinfo` flags line. `ise` mounts a copy with
  short `flags` and `bugs` lines over `/proc/cpuinfo`.
- **Node-locked license:** `ise` reads `HOSTID` from `license/embedded.lic` and
  gives the container that MAC on an internal podman network.
- **Installer prompts in batch mode:** with no input it repeats the question
  forever (it once filled the disk with 100 GB of log). The `Containerfile`
  feeds it answers and caps output and run time.
- **`settings64.sh`** treats the caller's arguments as its install path, so
  `ise` clears them before sourcing it.
