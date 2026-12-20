#!/bin/bash
# Package a built RUAS kernel variant into an AnyKernel3 flashable zip
# Usage: ./package.sh vanilla|ksu-next|bakasu
set -euo pipefail

WS="$(cd "$(dirname "$0")" && pwd)"
VARIANT="${1:?Usage: package.sh vanilla|ksu-next|bakasu}"
VERSION="v1.0"
STAMP="$(date +%Y%m%d)"
OUT="$WS/out/$VARIANT"
AK="$WS/anykernel/AnyKernel3"
ZIPDIR="$WS/dist"
mkdir -p "$ZIPDIR"

case "$VARIANT" in
  vanilla)
    PRETTY="RUAS ginkgo v1.0 vanilla"
    ZIP="ruas-ginkgo-$VERSION-vanilla-$STAMP.zip"
    ;;
  ksu-next)
    PRETTY="RUAS ginkgo v1.0 KernelSU Next + SUSFS"
    ZIP="ruas-ginkgo-$VERSION-ksu-next-$STAMP.zip"
    ;;
  bakasu)
    PRETTY="RUAS ginkgo v1.0 BakaSU + SUSFS"
    ZIP="ruas-ginkgo-$VERSION-bakasu-$STAMP.zip"
    ;;
  *) echo "Unknown variant $VARIANT" >&2; exit 1;;
esac

IMAGE="$OUT/arch/arm64/boot/Image.gz"
DTB="$OUT/arch/arm64/boot/dts/xiaomi/qcom-base/trinket.dtb"
[ -f "$IMAGE" ] || { echo "Missing $IMAGE" >&2; exit 1; }
[ -f "$DTB" ] || { echo "Missing $DTB" >&2; exit 1; }

STAGE="$WS/out/pkg-$VARIANT"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -a "$AK/." "$STAGE/"

# anykernel.sh with pretty name
sed "s/kernel.string=RUAS Kernel/kernel.string=$PRETTY/" "$WS/anykernel/anykernel.sh" > "$STAGE/anykernel.sh"

cp "$IMAGE" "$STAGE/Image.gz"
cp "$DTB" "$STAGE/dtb"

# modules
mkdir -p "$STAGE/modules"
if [ -d "$OUT/modules" ]; then
  find "$OUT/modules" -name '*.ko' -exec cp {} "$STAGE/modules/" \;
fi

cd "$STAGE"
# reproducible-ish zip; AK3 needs store for some tools but deflate is fine
zip -r9 -q "$ZIPDIR/$ZIP" . -x '.*' 
cd "$WS"
(
  cd "$ZIPDIR"
  sha256sum "$ZIP" > "$ZIP.sha256"
)
echo "Packaged: $ZIPDIR/$ZIP"
ls -la "$ZIPDIR/$ZIP" "$ZIPDIR/$ZIP.sha256"
unzip -tq "$ZIPDIR/$ZIP"
