# kstuff for PS5 14.40 (no-TF / ElKerninoStuff, verified)

**by ReSo72** · Telegram: [@abdul00xa](https://t.me/abdul00xa) · Discord: `reso7200`

On startup the payload shows an on-screen notification and klog line: `kstuff 14.40 by ReSo72 | TG: @abdul00xa | Discord: reso7200` (also embedded in the ELF).

Prebuilt, retail-verified **kstuff payload for PS5 firmware 14.40** — FPKG, FSELF and
exFAT-image homebrew launch.

- **Demo video:** [`media/kstuff-1440-demo.mp4`](media/kstuff-1440-demo.mp4) (also attached to the [v1.0.0 release](https://github.com/ReSo72/kstuff-1440/releases/tag/v1.0.0))
- **Trophies demo:** [`media/kstuff-1440-trophies.mp4`](media/kstuff-1440-trophies.mp4) — trophy unlock/notification working on 14.40
- **Binary:** [`kstuff.elf`](kstuff.elf) (sha256 in [`kstuff.elf.sha256`](kstuff.elf.sha256))
- **Verified on:** retail PS5, firmware 14.40, ElNino WebKit chain + Payload Manager (`pldmgr`) / `elfldr`
- **Built from:** [`Fenix46/kstuff-ng-14.23`](https://github.com/Fenix46/kstuff-ng-14.23) (`main` @ `bab8b0e`, ElKerninoStuff 0.1.3 + 14.40/14.42 commit `86f5db13`)
- **Upstream release:** [ElKerninoStuff v0.1.3](https://github.com/Fenix46/kstuff-ng-14.23/releases/tag/v0.1.3) (includes the 14.40/14.42 work). This repo is a **14.40-verified minimal build** of that tree (`KSTUFF_FPKG_P2=1 KSTUFF_FSELF_P3=1` + ShellCore patches, with the minimal-build fix below), plus the build recipe, offset notes and demo video.

## Why this build (what we added on top of upstream)

- On our retail 14.40, the stock [ElKerninoStuff v0.1.3](https://github.com/Fenix46/kstuff-ng-14.23/releases/tag/v0.1.3) release crashed at startup (first `r0gdb_kmalloc`). Building the same tree with `KSTUFF_FPKG_P2=1 KSTUFF_FSELF_P3=1` (ShellCore patches enabled) and the fixes below works reliably, including PS5 fPKG launches.
- Fixed the minimal no-TF compile failure (`shared_area.h` needed `|| KSTUFF_KELF_NO_TF`) — upstream PR [Fenix46/kstuff-ng-14.23#13](https://github.com/Fenix46/kstuff-ng-14.23/pull/13).
- Corrected two misleading 14.40 offset claims from kstuff-ng PR #101 comments by live probing: no `+0x30` text delta (hangs the int9 gadget; Fenix's unshifted kernel-dump offsets are right), and `mini_syscore_header = 0xf55168` (not `0xf55248`, which makes SAMU return `-35` and blocks FSELF launch).
- End-to-end verified FPKG install/launch and FSELF exfat-image launch on retail 14.40 via ShadowMount+, and shipped the prebuilt ELF, recipe and demo video.

## What was verified on 14.40

| Feature | Result |
|---|---|
| Payload boots / no-TF KELF+UELF path | ✅ stable |
| FPKG install + launch (`InternetBrowser-PS5M.pkg` → `MOUU12023`) via ShadowMount+ | ✅ installs and launches |
| FSELF / fake-signed `eboot.bin` launch (`JobeesLair.exfat` → `PPSA99471`) via ShadowMount+ | ✅ installs and launches (P3: verifyHeader swapped → loadable/segment/block/finalize emulated, `last_fail=0x0`) |
| FPKG patch install (`alias-L2` bootstrap) | ✅ `FPKG patch installed successfully` (74/74 entries) |
| ShellCore kernel patches (enabled) + PS5 fPKG launch (`SpongeBob SquarePants: The Cosmic Shake` → `PPSA16527`) | ✅ installs and launches (RIF/NPDRM check passes) |

## Build recipe

Requirements: WSL/Ubuntu with `clang`, `lld`, `nasm`, `yasm`, a PS5 Payload SDK (v0.50 works — the Makefile runs
`scripts/patch_fw_1423.py` afterwards) and SQLite 3.46.1 built for PS5 in the SDK.

```sh
git clone https://github.com/Fenix46/kstuff-ng-14.23.git
cd kstuff-ng-14.23
git clone --recursive https://github.com/intel/isa-l_crypto.git module/isa-l_crypto
git clone https://www.bearssl.org/git/BearSSL module/BearSSL
# apply patches/shared_area-no-tf-size.patch (minimal no-TF build fix)
patch -p0 < ../patches/shared_area-no-tf-size.patch   # adjust paths as needed

export PATH="/opt/ps5-payload-sdk/bin:$PATH"
make -j"$(nproc)" PS5_PAYLOAD_SDK=/opt/ps5-payload-sdk \
  FPKG_A53_LD="/opt/ps5-payload-sdk/bin/clang -fuse-ld=/usr/lib/llvm-21/bin/ld.lld -Wl,--image-base=0" \
  KSTUFF_DIAG_SKIP_SHELLCORE=0 \
  KSTUFF_FPKG_P2=1 \
  KSTUFF_FSELF_P3=1
```

`KSTUFF_KELF_NO_TF=1` is the default on that branch.

## Patch / findings for 14.40

- **Kernel offsets (`patches/14_40.h`)** are Fenix46's `14_40.h` derived from a decrypted `kernel_1440.elf`,
  **used as-is**:
  - Entry/gadget text offsets are the same as 14.23 (`doreti_iret = -0xa90893`, `add_rsp_iret = doreti_iret - 7`,
    `malloc = -0xb8940`, `wrmsr_ret = -0xa9339c`, ...).
  - Data offsets: `sysents = 0x1baa30`, `sysents_ps4 = 0x1b21a0` (+0xe0 vs 14.23).
  - `mini_syscore_header = 0xf55168` (same as 14.23). Confirmed on a live console: `/mini-syscore.elf` starts with
    bytes `54 14 f5 ee …`, and the kernel copy at `kdata + 0xf55168` starts with the same bytes. The ELF header at
    `0xf55248` (`+0xe0`) is the ELF *inside* that file — do **not** use it as `mini_syscore_header`.
- **No-TF is required on 14.xx**: the hypervisor never delivers a kernel-mode `#DB`, so the upstream TF single-step
  path cannot complete. ElKerninoStuff's no-TF ROP path (`run_in_kernel_rop`) works with the offsets above.
- **Do NOT apply the "+0x30 uniform text delta"** suggested in kstuff-ng PR #101 comments: with `+0x30` the
  `add_rsp_iret` gadget is wrong and the payload hangs in its first `r0gdb_kmalloc` (int9 chain). With the
  kernel-dump-derived offsets the chain works and `malloc` returns valid kernel pointers.
- **Minimal no-TF build fix:** with only `KSTUFF_KELF_NO_TF=1` the `shared_area_layout` is 8408 bytes but
  `SHARED_AREA_SIZE` was 8192 (`shared_area.h` only enabled 16384 for `KSTUFF_OBS || P2 || P3`), so the build failed
  its static assert. Patch adds `|| KSTUFF_KELF_NO_TF`. (`patches/shared_area-no-tf-size.patch`)
- **Mode:** `KSTUFF_DIAG_SKIP_SHELLCORE=0 KSTUFF_FPKG_P2=1 KSTUFF_FSELF_P3=1`. With the corrected offsets the 14.40 ShellCore patch table (+0x90 vs 14.23, 29 entries) applies cleanly; earlier instability was from the wrong `+0x30` text delta. PS5 fPKGs need these patches (otherwise launch fails with `sceRifManagerEntitlementStatOnHDD = 0x80e90004` / RifNotFound).
- The klog `kstuff_p3.log` / `klogk` lines show the FSELF flow succeeding on 14.40:
  `verify swapped` → `loadable emulated` → `segment`/`block`/`finalize` emulated, `fself hdr=4 auth=3 seg=1 blk=1 fin=3 live=1 last_fail=0x0`.

## Usage on the console

1. Jailbreak the PS5 (ElNino chain + `elfldr`/Payload Manager).
2. Load `kstuff.elf` **before** ShadowMount+ (e.g. Payload Manager slot `local/kstuff`, or send it through
   `elfldr`). Wait for klog `fpkg: FPKG patch installed successfully`.
3. Load ShadowMount+; `/data/homebrew/*.exfat` images and `/data/pkgs/*.pkg` FPKGs install/launch normally.
   For .pkg installs, upload the `.pkg` to `/data/pkgs/` and use ShadowMount+'s package install API/UI.

## Credits & Thanks

Huge thanks to everyone who built the pieces this stands on:

- **ElKerninoStuff / Fenix46** — [Fenix46/kstuff-ng-14.23](https://github.com/Fenix46/kstuff-ng-14.23): the no-TF path, FPKG P2 + FSELF P3 hooks, 14.40 kernel offsets and profiles
- **mja00** — no-TF FSELF P3 hooks, no-TF FPKG paths, 14.40/14.42 offset & FPKG work in [mja00/kstuff-ng](https://github.com/mja00/kstuff-ng)
- **EchoStretch / kstuff-ng** — [EchoStretch/kstuff-ng](https://github.com/EchoStretch/kstuff-ng) and the whole kstuff lineage from **sleirsgoevy**'s original kstuff
- **kstuff-ng contributors** — EchoStretch, sleirsgoevy, drakmor, Pharaoh2k, ArkSama, AsakuraFuuko, zecoxao, flatz, idlesauce, buzzer-re, Al-Azif and everyone else who contributed
- **LuxrayArts** — 14.40 ShellCore patch offsets (kstuff-ng PR #101) and 14.40 payload research
- **Drakmor & community** — ShadowMount+, which installs and launches the exfat images and FPKGs
- **BreadJS / ElNino** — the 14.40 WebKit chain that gets us the initial ELF loader
- **PLK** — Payload Manager (`pldmgr`)
- **The 14.40 verification, packaging and the credit banner** — **ReSo72** (Telegram [@abdul00xa](https://t.me/abdul00xa), Discord `reso7200`)

Thank you all! ❤️
