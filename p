#!/bin/sh
# podman against the separate ISE image store on /build
exec podman --root /build/ise/storage --runroot "${XDG_RUNTIME_DIR:?}/ise-run" "$@"
