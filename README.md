# RUAS Kernel — ginkgo (Xiaomi Redmi Note 8)

Custom kernel for **Xiaomi Redmi Note 8 (`ginkgo`)** based on LineageOS
`android_kernel_xiaomi_sm6125` (`lineage-24.0`, Linux `4.14.357`).

Three flashable AnyKernel3 variants:

| Variant | Zip | Root | Notes |
|---|---|---|---|
| `vanilla` | `ruas-ginkgo-v1.1-vanilla-*.zip` | None | Default; no root (byte-identical to the v1.0 vanilla build, renamed only) |
| `ksu-next` | `ruas-ginkgo-v1.1-ksu-next-*.zip` | KernelSU Next | Manual Hook + SUSFS; UAPI 7 backport |
| `bakasu` | `ruas-ginkgo-v1.1-bakasu-*.zip` | BakaSU | Manual Hook + SUSFS; upstream BakaSU main/UAPI 7 |

All variants include the **CPP/CCI** camera patches (CPP IOMMU stability and
CCI init/release race). These patches live in the kernel, not only in the
Leica APK.

## Releases

- **v1.0** — initial source and AnyKernel3 ZIPs for `vanilla`, `ksu-next`, and `bakasu`.
- **v1.1** — updated root variants for current managers (v1.0 ZIPs stay published):
  - **`bakasu`** — kernel driver synced to upstream Baka-SU/BakaSU `main`
    (`fa2d5e6d9b12ad1afea5e3c36463aca3ef6b42cd`, version code `35348`, tag
    `v1.0.0`, UAPI 7). This fixes the manager banner *“Pembaruan kernel
    diperlukan”* / kernel update required caused by the old driver reporting
    UAPI 6 (`35306/6`) against the BakaSU manager `v1.0.0 (35341/7)` (UAPI 7).
    The RUAS 4.14 adaptations are preserved (version-gated `faccessat`/`stat`
    signatures, safe execve `fd`/`flags` handling, pinned metadata without a
    BakaSU git submodule, and legacy hook checks).
  - **`ksu-next`** — backports UAPI 7 UID policy snapshots and change
    notifications (from KernelSU Next upstream commit `8dfaea1c`) into the
    legacy manual-hook + SUSFS tree, reporting kernel version `33767` and tag
    `v3.4.2-uapi7`.
  - **`vanilla`** — unchanged from v1.0; the v1.1 vanilla ZIP is byte-identical
    to the v1.0 vanilla ZIP and only renamed, so all three variants sit under
    the same release.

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
`LLVM=1`, ThinLTO, full parallelism (`-j$(getconf _NPROCESSORS_ONLN)` =
all online CPUs, 192 on ServerHive), without any `-j4` or other artificial
CPU cap.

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

- `ksu-next` v1.1 reports KernelSU Next version `33767` (`v3.4.2-uapi7`) and
  UAPI 7, with the UID policy snapshot/event-fd ioctls registered.
- `bakasu` v1.1 reports BakaSU `v1.0.0-fa2d5e6d9b12ad1afea5e3c36463aca3ef6b42cd`
  (version code `35348`) and UAPI 7.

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

- `bakasu` and `ksu-next` v1.1 compiled successfully in the ServerHive
  workspace (December 21, 2026 WIB): `Image.gz`, `trinket.dtb`
  (SHA-256 `5b23385cba575c48a41c332d100557b3d62e29a604bed3619fb03aadd89effa2`),
  and 3 modules with vermagic matching each `LOCALVERSION`
  (`4.14.357-ruas-ginkgo-v1.1-bakasu` and `4.14.357-ruas-ginkgo-v1.1-ksun`).
- The `vanilla` v1.0 variant remains unchanged.
- Both v1.1 variants use SUSFS `v2.4.0`; all manual hook checks passed during
  the build.
- Manager compatibility (UAPI 7 equality with current BakaSU/KernelSU Next
  managers) is verified from source, build metadata, and compiled symbols only.
  Boot, flash, root, SUSFS, camera/EIS, torch, Dolby, and GMS behavior have not
  been verified on physical `ginkgo` hardware. Do not assume they work until
  hardware testing is performed.
