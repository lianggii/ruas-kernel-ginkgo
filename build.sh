#!/bin/bash
# RUAS kernel builder for ginkgo (sm6125)
# Usage: ./build.sh [vanilla|ksu-next|bakasu]
# Env: JOBS=<default all CPUs>, SKIP_BUILD=1 to only configure

set -euo pipefail

WS="$(cd "$(dirname "$0")" && pwd)"
KERNEL="$WS/kernel"
VARIANT="${1:-vanilla}"
JOBS="${JOBS:-$(getconf _NPROCESSORS_ONLN)}"
VERSION="v1.1"
STAMP="$(date +%Y%m%d)"
BLISS="/serverhive5/lianggii/blissroms-ginkgo"
CLANG="$BLISS/prebuilts/clang/host/linux-x86/clang-r596125"
KBT="$BLISS/prebuilts/kernel-build-tools/linux-x86"
BTOOLS="$BLISS/prebuilts/build-tools/linux-x86/bin"
MAKE_BIN="$BTOOLS/make"

case "$VARIANT" in
  vanilla)
    LOCALVER="-ruas-ginkgo-$VERSION"
    FRAGMENTS=()
    ;;
  ksu-next)
    LOCALVER="-ruas-ginkgo-$VERSION-ksun"
    FRAGMENTS=("$WS/variants/ksu-next/ksu-next.config")
    ;;
  bakasu)
    LOCALVER="-ruas-ginkgo-$VERSION-bakasu"
    FRAGMENTS=("$WS/variants/bakasu/bakasu.config")
    ;;
  *)
    echo "Unknown variant: $VARIANT" >&2
    echo "Usage: $0 [vanilla|ksu-next|bakasu]" >&2
    exit 1
    ;;
esac

OUT="$WS/out/$VARIANT"
LOGDIR="$WS/logs"
mkdir -p "$OUT" "$LOGDIR"
LOG="$LOGDIR/$VARIANT-$STAMP.log"

echo "=== RUAS kernel $VARIANT ==="
echo "OUT=$OUT"
echo "LOG=$LOG"

# Toolchain (match Bliss ROM kernel build)
export PATH="$CLANG/bin:$BTOOLS:$PATH"
export LD_LIBRARY_PATH="$CLANG/lib64:${LD_LIBRARY_PATH:-}"
export KBUILD_BUILD_USER="ruas"
export KBUILD_BUILD_HOST="ginkgo"

# Module signing key: reuse the Bliss KERNEL_OBJ key so module signatures
# stay consistent across variants. Never commit this file.
mkdir -p "$OUT/certs"
cp "$WS/configs/signing_key.pem" "$OUT/certs/signing_key.pem"
chmod 600 "$OUT/certs/signing_key.pem"

# Base config = known-good vanilla .config from the Bliss build
cp "$WS/configs/vanilla.config" "$OUT/.config"
if [ "${#FRAGMENTS[@]}" -gt 0 ]; then
  echo "Merging fragments: ${FRAGMENTS[*]}"
  "$KERNEL/scripts/kconfig/merge_config.sh" -m -O "$OUT" "$OUT/.config" "${FRAGMENTS[@]}"
fi

# Force LOCALVERSION for this variant after merge
if [ -x "$KERNEL/scripts/config" ]; then
  "$KERNEL/scripts/config" --file "$OUT/.config" \
    --set-str LOCALVERSION "$LOCALVER" \
    --disable LOCALVERSION_AUTO
fi

MAKEARGS=(
  O="$OUT"
  ARCH=arm64
  LLVM=1 LLVM_IAS=1
  CC="$CLANG/bin/clang"
  AR="$CLANG/bin/llvm-ar"
  LD="$CLANG/bin/ld.lld"
  NM="$CLANG/bin/llvm-nm"
  OBJCOPY="$CLANG/bin/llvm-objcopy"
  OBJDUMP="$CLANG/bin/llvm-objdump"
  READELF="$CLANG/bin/llvm-readelf"
  STRIP="$CLANG/bin/llvm-strip"
  HOSTAR="$CLANG/bin/llvm-ar"
  HOSTLD="$CLANG/bin/ld.lld"
  HOSTCC="$CLANG/bin/clang"
  HOSTCXX="$CLANG/bin/clang++"
  LLVM_AR="$CLANG/bin/llvm-ar"
  LLVM_NM="$CLANG/bin/llvm-nm"
  CLANG_TRIPLE=aarch64-linux-gnu-
  LOCALVERSION=
  HOSTCFLAGS="-I$KBT/include"
  HOSTLDFLAGS="-Wl,-rpath,$KBT/lib64 -L $KBT/lib64 -fuse-ld=lld --rtlib=compiler-rt"
  -j"$JOBS"
)

# Match ROM dtc (Android build dtc). Overlay dtbo is NOT built; we only need trinket.dtb.
ROM_DTC="$BLISS/out/host/linux-x86/bin/dtc"
if [ -x "$ROM_DTC" ]; then
  MAKEARGS+=("DTC_EXT=$ROM_DTC")
fi

cd "$KERNEL"
echo "olddefconfig..."
"$MAKE_BIN" "${MAKEARGS[@]}" olddefconfig

# Confirm branding
if ! grep -q "CONFIG_LOCALVERSION=\"$LOCALVER\"" "$OUT/.config"; then
  echo "WARNING: LOCALVERSION in .config is:" >&2
  grep '^CONFIG_LOCALVERSION' "$OUT/.config" >&2 || true
fi

if [ "${SKIP_BUILD:-0}" = "1" ]; then
  echo "SKIP_BUILD=1, config only"
  exit 0
fi

echo "Building Image.gz, trinket.dtb, modules (skip overlay dtbo)..."
"$MAKE_BIN" "${MAKEARGS[@]}" Image.gz modules
# Kernel %.dtb pattern rule takes the path relative to arch/arm64/boot/dts.
"$MAKE_BIN" "${MAKEARGS[@]}" xiaomi/qcom-base/trinket.dtb

IMAGE="$OUT/arch/arm64/boot/Image.gz"
DTB="$OUT/arch/arm64/boot/dts/xiaomi/qcom-base/trinket.dtb"
[ -f "$IMAGE" ] || { echo "Missing $IMAGE" >&2; exit 1; }
[ -f "$DTB" ] || { echo "Missing $DTB" >&2; exit 1; }

echo "Image.gz: $(ls -la "$IMAGE")"
echo "DTB: $(ls -la "$DTB")"

# Collect modules
MODDIR="$OUT/modules"
mkdir -p "$MODDIR"
find "$OUT" -name '*.ko' -exec cp -v {} "$MODDIR/" \;
ls -la "$MODDIR"

echo "VERMAGIC / version check:"
file "$IMAGE"
# try to extract version from Image.gz if possible
"$CLANG/bin/llvm-strings" "$IMAGE" 2>/dev/null | grep -m3 "Linux version" || true

echo "=== $VARIANT build OK ==="
