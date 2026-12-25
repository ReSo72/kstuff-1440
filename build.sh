#!/usr/bin/env bash
# Build kstuff for PS5 14.40 (ElKerninoStuff no-TF, minimal/skip-shellcore, P2+P3 enabled)
set -euo pipefail

SDK="${PS5_PAYLOAD_SDK:-/opt/ps5-payload-sdk}"
SRC="${1:-kstuff-ng-14.23}"
OUT="${2:-kstuff.elf}"

cd "$SRC"
export PATH="$SDK/bin:$PATH"

make -j"$(nproc)" \
  PS5_PAYLOAD_SDK="$SDK" \
  FPKG_A53_LD="$SDK/bin/clang -fuse-ld=lld -Wl,--image-base=0" \
  KSTUFF_DIAG_SKIP_SHELLCORE=1 \
  KSTUFF_FPKG_P2=1 \
  KSTUFF_FSELF_P3=1

cp kstuff.elf "$OUT"
sha256sum "$OUT"
