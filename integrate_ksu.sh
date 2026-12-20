#!/bin/bash
# Selectively integrate KernelSU Next + BakaSU + SUSFS into a fresh
# RUAS kernel tree (LineageOS sm6125 4.14.357 base) using the port from
# Flopster101/flop_ginkgo_kernel only as a reference/source for the
# standalone SU/SUSFS trees and headers.
#
# The published repo already contains the integrated result. This script
# is idempotent and safe: it refuses to overwrite an existing integration
# and never runs git reset/checkout/clean.
set -euo pipefail

WS="$(cd "$(dirname "$0")" && pwd)"
KERNEL="$WS/kernel"
FLOP="${FLOP_KERNEL:-$WS/vendor-upstream/flop_ginkgo_kernel}"
PATCH="$WS/patches/0001-integrate-ksu-next-bakasu-susfs.patch"

if [ -e "$KERNEL/drivers/kernelsu" ] && [ -e "$KERNEL/fs/susfs.c" ]; then
  echo "[=] KSU Next / BakaSU / SUSFS already integrated in kernel/"
  exit 0
fi

[ -f "$PATCH" ] || { echo "Missing integration patch: $PATCH" >&2; exit 1; }
[ -d "$FLOP/drivers/kernelsu/kernel" ] || {
  echo "Flop reference kernel not found at $FLOP" >&2
  echo "Clone Flopster101/flop_ginkgo_kernel there or set FLOP_KERNEL=..." >&2
  exit 1
}
[ -d "$FLOP/drivers/sukisu/kernel" ] || { echo "Missing $FLOP/drivers/sukisu/kernel" >&2; exit 1; }
[ -d "$FLOP/drivers/sukisu/uapi" ] || { echo "Missing $FLOP/drivers/sukisu/uapi" >&2; exit 1; }

echo "[+] Copy KSU Next kernel + uapi (preserve symlinks)"
cp -a "$FLOP/drivers/kernelsu" "$KERNEL/drivers/kernelsu"

echo "[+] Copy BakaSU kernel + uapi (preserve symlinks, skip manager/userspace)"
mkdir -p "$KERNEL/drivers/sukisu"
cp -a "$FLOP/drivers/sukisu/kernel" "$KERNEL/drivers/sukisu/kernel"
cp -a "$FLOP/drivers/sukisu/uapi" "$KERNEL/drivers/sukisu/uapi"

echo "[+] Copy SUSFS core/headers"
cp -a "$FLOP/fs/susfs.c" "$KERNEL/fs/susfs.c"
cp -a "$FLOP/include/linux/susfs.h" "$KERNEL/include/linux/susfs.h"
cp -a "$FLOP/include/linux/susfs_def.h" "$KERNEL/include/linux/susfs_def.h"

echo "[+] Generate driver/Kconfig variant selector (XXKSU removed)"
python3 - "$FLOP/drivers/su_variants.Kconfig" "$KERNEL/drivers/su_variants.Kconfig" <<'PY'
import sys
from pathlib import Path
src = Path(sys.argv[1]).read_text()
# Keep only the RUAS variants (KSU Next + BakaSU); drop the XXKSU choice/if block.
idx = src.find('if KSU_XXKSU')
if idx != -1:
    src = src[:idx].rstrip() + '\n'
src = src.replace('depends on KSU_NEXT || KSU_SUKI || KSU_XXKSU',
                  'depends on KSU_NEXT || KSU_SUKI')
Path(sys.argv[2]).write_text(src)
PY

echo "[+] Apply selective hook patch (check first, no reset/checkout)"
git -C "$KERNEL" apply --check "$PATCH"
git -C "$KERNEL" apply "$PATCH"

echo "[+] Done. Review git status/diff in kernel/ before building."
