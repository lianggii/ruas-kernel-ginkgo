# RUAS Kernel — ginkgo (Xiaomi Redmi Note 8)

Kernel custom untuk **Xiaomi Redmi Note 8 (`ginkgo`)** berbasis LineageOS
`android_kernel_xiaomi_sm6125` (`lineage-24.0`, Linux `4.14.357`).

Tiga varian flashable AnyKernel3:

| Varian | Zip | Root | Keterangan |
|---|---|---|---|
| `vanilla` | `ruas-ginkgo-v1.0-vanilla-*.zip` | Tidak ada | Default; dipakai BlissROM ginkgo |
| `ksu-next` | `ruas-ginkgo-v1.0-ksu-next-*.zip` | KernelSU Next | Manual Hook + SUSFS |
| `bakasu` | `ruas-ginkgo-v1.0-bakasu-*.zip` | BakaSU | Manual Hook + SUSFS |

Semua varian membawa patch kamera **CPP/CCI** (stabilitas IOMMU CPP dan
race CCI init/release). Patch tersebut ada di kernel, bukan hanya di APK
Leica.

## Build

```bash
./build.sh vanilla
./build.sh ksu-next
./build.sh bakasu
./package.sh vanilla
./package.sh ksu-next
./package.sh bakasu
```

Output zip: `dist/`.

Toolchain mengikuti BlissROM: AOSP clang `clang-r596125`, `LLVM=1`,
ThinLTO, paralelisme penuh (`-j$(getconf _NPROCESSORS_ONLN)`), tanpa cap `-j4`.

## Flash

- AnyKernel3, target partisi `boot` (`/dev/block/bootdevice/by-name/boot`).
- A-only (bukan A/B slot).
- Cocok untuk `ginkgo` dan `willow`.
- Tidak menyentuh `vbmeta` / `dtbo`.
- Module `.ko` dipasang ke `/vendor/lib/modules` (vermagic harus cocok
  dengan ROM; pakai zip yang sama dengan varian kernel yang di-flash).

## Catatan SUSFS / KSU

Integrasi KernelSU Next, BakaSU, dan SUSFS diporting dari
`Flopster101/flop_ginkgo_kernel` (base 4.14.357 ginkgo yang sama),
bukan upstream GKI. Hook memakai **manual hook**, bukan kprobes
(`CONFIG_KPROBES` tetap mati seperti kernel Bliss).

## Credits

- [LineageOS](https://github.com/LineageOS/android_kernel_xiaomi_sm6125) — base kernel sm6125
- [Qualcomm](https://www.qualcomm.com/) / Xiaomi — vendor kernel 4.14
- [Flopster101](https://github.com/Flopster101/flop_ginkgo_kernel) — integrasi KSU Next / SukiSU-BakaSU / SUSFS untuk ginkgo 4.14, su_variants.Kconfig, hook manual
- [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) — KernelSU Next
- [Baka-SU/BakaSU](https://github.com/Baka-SU/BakaSU) — BakaSU (SukiSU Ultra / ReSukiSU lineage)
- [simonpunk/susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu) — SUSFS
- [osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3) — installer
- RUAS project — CPP/CCI camera patches, packaging, BlissROM ginkgo

## Status

- Ketiga varian (`vanilla`, `ksu-next`, `bakasu`) berhasil dikompilasi
  di workspace ServerHive (21 Desember 2026 WIB): `Image.gz`, `trinket.dtb`
  (SHA-256 `5b23385cba575c48a41c332d100557b3d62e29a604bed3619fb03aadd89effa2`),
  dan 3 modul dengan vermagic sesuai `LOCALVERSION` masing-masing.
- Varian `ksu-next` memakai KernelSU Next `v3.4.2-legacy` fallback +
  SUSFS `v2.4.0`; `bakasu` memakai BakaSU `v4.2.0-rc3` + SUSFS `v2.4.0`.
  Semua hook manual BakaSU/KSU Next lolos pemeriksaan build.
- Belum diverifikasi boot, flash, root, atau SUSFS di perangkat `ginkgo`
  fisik. Jangan anggap KSU/SUSFS/Leica berfungsi sebelum uji hardware.
