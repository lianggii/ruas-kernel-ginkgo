# RUAS Kernel — ginkgo (Xiaomi Redmi Note 8)

Custom kernel for **Xiaomi Redmi Note 8 (`ginkgo`)** based on LineageOS
`android_kernel_xiaomi_sm6125` (`lineage-24.0`, Linux `4.14.357`).

Three flashable AnyKernel3 variants:

| Variant | Zip | Root | Notes |
|---|---|---|---|
| `vanilla` | `ruas-ginkgo-v1.0-vanilla-*.zip` | None | Default; used by BlissROM ginkgo |
| `ksu-next` | `ruas-ginkgo-v1.0-ksu-next-*.zip` | KernelSU Next | Manual Hook + SUSFS |
| `bakasu` | `ruas-ginkgo-v1.0-bakasu-*.zip` | BakaSU | Manual Hook + SUSFS |

All variants include the **CPP/CCI** camera patches (CPP IOMMU stability and
CCI init/release race). These patches live in the kernel, not only in the
Leica APK.

## Build

```bash
./build.sh vanilla
./build.sh ksu-next
./build.sh bakasu
./package.sh vanilla
./package.sh ksu-next
./package.sh bakasu
```

Zip output: `dist/`.

The toolchain matches the BlissROM build: AOSP clang `clang-r596125`,
`LLVM=1`, ThinLTO, full parallelism (`-j$(getconf _NPROCESSORS_ONLN)`),
without any `-j4` cap.

## Flash

- AnyKernel3, targets the `boot` partition
  (`/dev/block/bootdevice/by-name/boot`).
- A-only (not A/B slots).
- Compatible with `ginkgo` and `willow`.
- Does not touch `vbmeta` / `dtbo`.
- `.ko` modules are installed to `/vendor/lib/modules` (vermagic must match
  the ROM; use the zip matching the kernel variant being flashed).

## SUSFS / KSU Notes

KernelSU Next, BakaSU, and SUSFS are integrated via a selective port from
`Flopster101/flop_ginkgo_kernel` (same ginkgo 4.14.357 base), not from GKI
upstream. Hooks use **manual hook** mode, not kprobes (`CONFIG_KPROBES`
remains disabled as in the Bliss kernel).

## Credits

- [LineageOS](https://github.com/LineageOS/android_kernel_xiaomi_sm6125) — sm6125 base kernel
- [Qualcomm](https://www.qualcomm.com/) / Xiaomi — 4.14 vendor kernel
- [Flopster101](https://github.com/Flopster101/flop_ginkgo_kernel) — KSU Next / SukiSU-BakaSU / SUSFS integration for ginkgo 4.14, su_variants.Kconfig, manual hooks
- [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) — KernelSU Next
- [Baka-SU/BakaSU](https://github.com/Baka-SU/BakaSU) — BakaSU (SukiSU Ultra / ReSukiSU lineage)
- [simonpunk/susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu) — SUSFS
- [osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3) — installer
- RUAS project — CPP/CCI camera patches, packaging, BlissROM ginkgo

## Status

- All three variants (`vanilla`, `ksu-next`, `bakasu`) compiled successfully
  in the ServerHive workspace (December 21, 2026 WIB): `Image.gz`, `trinket.dtb`
  (SHA-256 `5b23385cba575c48a41c332d100557b3d62e29a604bed3619fb03aadd89effa2`),
  and 3 modules with vermagic matching each `LOCALVERSION`.
- The `ksu-next` variant uses KernelSU Next `v3.4.2-legacy` fallback +
  SUSFS `v2.4.0`; `bakasu` uses BakaSU `v4.2.0-rc3` + SUSFS `v2.4.0`.
  All BakaSU/KSU Next manual hook checks passed during the build.
- Boot, flash, root, and SUSFS behavior have not been verified on physical
  `ginkgo` hardware. Do not assume KSU/SUSFS/Leica work until hardware testing
  is performed.
