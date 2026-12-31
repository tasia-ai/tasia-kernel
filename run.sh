#!/bin/sh
set -eu
rc=0
timeout 15 qemu-system-x86_64 -machine pc,accel=tcg -cpu qemu64 -m 32M -smp 1 \
    -nodefaults -display none -serial stdio -monitor none -no-reboot \
    -device isa-debug-exit,iobase=0xf4,iosize=0x04 -kernel "${1:-/usr/share/tasia-kernel-lab/tk.elf}" || rc=$?
[ "$rc" = 3 ] || { echo "Guest failed, QEMU exit $rc" >&2; exit 1; }
