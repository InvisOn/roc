# ARMv6 device coverage: who an ARMv6 floor would add

> **Scope:** ARMv6 Linux boards (Raspberry Pi 1, Zero, Zero W), not ARMv6-M microcontrollers. Those are a goal of their own since 2026-12-21.
>
> **Decision (2026-12-13):** the owner decided not to support ARMv6. arm32 stays ARMv7-A + VFPv3-D32 + NEON. Kept for reference.

- **Status:** Research note. No code changed, nothing built, nothing run
  on any board.
- **Companion to:** [armv6-vfpv2-floor-rfc.md](armv6-vfpv2-floor-rfc.md)
  (the technical side and the effort estimates).
- **Question:** if the arm32 backend also supported ARMv6 (Pi 1, Zero,
  Zero W, Compute Module 1), how many more people could compile Roc
  for a Raspberry Pi they already own?
- **Date:** 2026-12-13. Every web source below was read on that date.
  Each citation also gives the source's own date where it has one.
- **Re-checked:** 2026-12-22, against the arm32 PR at rebased tip
  `831cf1bfae`, 150 commits on upstream `c77e6c6827` (fork PR #79,
  upstream draft PR 14096). The floor is unchanged:
  ARMv7-A + VFPv3-D32 + NEON (`src/target/mod.zig:886`). Web sources
  were not re-read.

How to read this note:

- **Fact:** a number or statement taken from a cited source.
- **Estimate:** arithmetic on facts, with the inputs shown.
- **Judgement:** my opinion. Marked as such.

## Summary

- **Fact:** every Raspberry Pi except the BCM2835 boards (Pi 1 A, B,
  A+, B+, Zero, Zero W, CM1) has NEON and VFPv3-D32 or better, so the
  current arm32 floor already runs on all of them under a 32-bit OS.
- **Estimate:** about 10 to 15 million ARMv6 Pis have been sold, out of
  77 million or more Pis in all: roughly 13 to 20% of units ever sold.
- **Estimate:** far fewer are in active use. ARMv6 boards are about 1 to
  5% of Pis in active hobby use today (central guess 2 to 3%).
- **Judgement:** an ARMv6 floor would raise the share of active Pis that
  Roc can target from about 95 to 99% to about 100%. For every 1,000
  people who want to run Roc on a Pi, roughly 10 to 50 own only an
  ARMv6 board.
- **Judgement:** that is a small gain for 22 to 32 working days of
  work. Recommendation at the end: defer it, document the gap, and
  revisit if users ask.

## 1. Models and CPUs

Source for every row: the Raspberry Pi processors page,
<https://www.raspberrypi.com/documentation/computers/processors.html>
(undated living page).

| Model | SoC | Core | Arch |
|---|---|---|---|
| Pi 1 A, B, A+, B+ | BCM2835 | ARM1176JZF-S | ARMv6 |
| Zero, Zero W | BCM2835 | ARM1176JZF-S | ARMv6 |
| CM1 | BCM2835 | ARM1176JZF-S | ARMv6 |
| Pi 2 B v1.1 | BCM2836 | Cortex-A7 | ARMv7 |
| Pi 2 B v1.2 | BCM2837 | Cortex-A53 | ARMv8 |
| Pi 3 B, B+, A+ | BCM2837(B0) | Cortex-A53 | ARMv8 |
| CM3, CM3+ | BCM2837(B0) | Cortex-A53 | ARMv8 |
| Zero 2 W | RP3A0 | Cortex-A53 | ARMv8 |
| Pi 4, 400, CM4 | BCM2711 | Cortex-A72 | ARMv8 |
| Pi 5, 500, CM5 | BCM2712 | Cortex-A76 | ARMv8 |

What the current floor (ARMv7-A + VFPv3-D32 + NEON) covers:

- Cortex-A7, A53, A72 and A76 as used in these SoCs have NEON and 32
  double registers. This is from Arm's core specifications and was not
  re-checked against a URL in this session.
- **So:** with a 32-bit OS, the current floor covers every Pi model
  except the three BCM2835 rows.
- **Fact:** the current Raspberry Pi OS (32-bit), Debian 13, lists
  "All Raspberry Pi models" as compatible; the 64-bit image lists 3B,
  3B+, 3A+, 4B, 400, 5, 500, 500+, CM3, CM3+, CM4, CM4S, CM5 and
  Zero 2 W ([downloads page](https://www.raspberrypi.com/software/operating-systems/),
  images dated 12 Dec 2026).
- **So:** the only Pis with no 64-bit Pi OS are the ARMv6 boards and
  the Pi 2 (both revisions; the v1.2 is not listed either). The Pi 2
  is already covered by the arm32 floor.

Does a 64-bit OS make arm32 irrelevant for Pi 3 and later?

- **Yes, for that owner.** Upstream already supports aarch64. A Pi 3,
  Zero 2 W, 4 or 5 owner on a 64-bit OS can target aarch64 today.
- arm32 still matters for Pi 3 and later owners who stay on the 32-bit
  OS (see section 3: about 14% of Imager downloads).
- **Judgement:** "use a 64-bit OS" is a fine answer for Pi 3 and later.
  It is not an answer for ARMv6 owners: no 64-bit OS runs on them.

## 2. Units sold

### Totals

| Date | Pis sold | Source |
|---|---|---|
| Feb 2015 | 5M+ | [1] |
| Mar 2017 | 12.5M+ | [2] |
| Feb 2022 | 46M | [3] |
| Mar 2026 | 75M+ | [4] |
| Sep 2026 | 77M+ | [5] |

- [1] <https://www.raspberrypi.com/news/five-million-sold/> (17 Feb 2015).
  TechCrunch put sales "around 4.5M" at the start of Feb 2015, just
  before the Pi 2 launch
  (<https://techcrunch.com/?p=1120578>, Feb 2015).
- [2] <https://magazine.raspberrypi.com/articles/raspberry-pi-sales>
  (MagPi, about Mar 2017; page shows no exact date).
- [3] Wikipedia, "Sales", citing the 10th anniversary
  (<https://en.wikipedia.org/wiki/Raspberry_Pi>, read 2026-12-13).
- [4] Raspberry Pi Holdings FY2025 results: "To date, over 75 million
  units have been sold"
  (<https://investors.raspberrypi.com/reports/11/document>, 31 Mar 2026).
- [5] H1 2026 interim results, as reported by
  [The Register](https://theregister.com/storage/2026/09/25/raspberry-pi-surfs-memory-crunch-to-record-first-half/5299155)
  (25 Sep 2026).

Yearly volume and mix:

- **Fact:** 7.6M boards and modules sold in 2025, 7.0M in 2024 ([4]).
- **Fact:** these totals appear to include Pico microcontroller boards:
  "Around one-third of our boards and modules by volume either use no
  DRAM (Raspberry Pi Pico products), or older LPDDR2 DRAM" ([4]).
  Picos are not Linux targets, so the true count of Linux Pis is lower.
- **Fact:** Pi 4 and Pi 5 class boards were "approximately 65% of our
  unit sales in 2025" ([4]).
- **Fact:** 75% of FY25 SBC and compute module units went to
  industrial and embedded customers, 25% to enthusiasts and education
  (<https://investors.raspberrypi.com/>, read 2026-12-13).
- **Fact:** the 2023 split was 72% industrial and embedded
  ([The Register](https://www.theregister.com/2024/05/15/raspberry_pi_perpares_to_boot/),
  15 May 2024).
- **Fact:** in 2019 Eben Upton said about half of sales went to
  industrial customers
  ([Tom's Hardware](https://www.tomshardware.com/news/raspberry-pi-founder-interview,38585.html), 2019).

### ARMv6 units

Raspberry Pi Ltd does not publish per-model totals. What is published:

- **Fact:** "nearly four million units of Zero" sold by 28 Oct 2021,
  the day the Zero 2 W launched
  (<https://www.raspberrypi.com/news/new-raspberry-pi-zero-2-w/>).
  At that date "Zero" can only mean the ARMv6 Zero and Zero W.
- **Fact:** Pi 3 was "almost a third" of all boards by Mar 2017; Pi 2
  and Pi 3 together "over half" ([2]).
- **Fact:** "Sales of Pico and Pi Zero were flat in total" in 2025 ([4]).
- **Fact:** in H1 2026 "Pi Zero" sales fell 9%, and about 1 million
  "Pi Zero" units were on back order ([5]). The report does not say
  whether this means Zero W, Zero 2 W or both.

Estimates (inputs above, my arithmetic):

| Group | Sold (est.) | Basis |
|---|---|---|
| Pi 1 family | 4.5–5.5M | [1], [2] |
| Zero, Zero W | 5.5–9M | 4M by 2021, + 0.3–1M a year |
| CM1 | under 0.5M | guess; no data |
| **All ARMv6** | **10–15M** | sum, rounded |
| Share of 77M | 13–20% | |

- Pi 1: about 4.5M were sold before the Pi 2 launched (all Pi 1). Pi 1
  A+/B+ kept selling after, but by Mar 2017 everything that was not a
  Pi 2 or Pi 3 was under half of 12.5M, Zero included. That caps Pi 1
  near 5.5M.
- Zero and Zero W since Oct 2021: no figure exists. 0.3 to 1M a year
  over five years is a guess. It is the widest error in this note.

### Sold is not active

- No source counts active Pis of any model.
- **Judgement:** most Pi 1 boards (2012 to 2015) are retired or in
  drawers. A drawer Pi still counts as "a Pi they already own", but its
  owner is unlikely to pick it for a new-language experiment.
- **Judgement:** many recent Zero W units go to industrial products
  (75% of all units are industrial, see above). Those owners are OEMs
  with fixed firmware, not likely Roc users.

## 3. Active-use evidence

### Raspberry Pi Imager (new installs)

Source: <https://rpi-imager-stats.raspberrypi.com/>, "past month" image
table, read 2026-12-13 (the page shows no calendar date).

| Image group | Share |
|---|---|
| Pi OS 64-bit (all variants) | 61.4% |
| Pi OS 32-bit (all variants) | 14.5% |
| Everything else | 24.1% |

- 64-bit sum: 38.91 + 20.20 + 0.85 (Legacy Lite) + 0.84 (Full) +
  0.59 (Legacy) = 61.39%.
- 32-bit sum: 6.53 + 5.13 + 1.61 (Legacy) + 0.86 (Legacy Lite) +
  0.20 (Full) + 0.15 (Legacy Full) = 14.48%.
- No image named for the Pi 1 or Zero appears in the top 50.
- The page's "architecture" table (82% x86_64) is the computer running
  Imager, not the Pi. It says nothing about the Pi's CPU.
- **Fact:** the 32-bit image is the only Pi OS choice for ARMv6 boards
  and the Pi 2 v1.1 (downloads page, above).
- **So:** ARMv6 installs are some part of the 14.5%, together with
  Pi 2 v1.1 and Pi 3/4/5/Zero 2 W owners who chose 32-bit.
- Caveat: these are downloads (installs), not devices. One device can
  be reflashed many times; industrial fleets rarely use Imager.
- Trend: third-party tracking puts 32-bit Pi OS at 6.45% and 64-bit at
  32.45% on 17 Nov 2025
  (<https://raspberry.tips/en/raspberry-pi-os-statistics>, read
  2026-12-13; not verified against the official page's history).

### piwheels (pip on 32-bit Raspberry Pi OS)

piwheels serves Python wheels for 32-bit Pi OS. pip reports the CPU, so
it separates ARMv6 (`armv6l`) from ARMv7/ARMv8-in-32-bit (`armv7l`).

| Year | armv6l share | Measure | Source |
|---|---|---|---|
| 2018 | 9.5% | downloads | [6] |
| 2019 Q2 | 8.5% | searches | [7] |
| 2020 | under 5% | searches | [8] |
| 2021 | under 4% | searches | [9] |

- [6] 481,616 armv6l vs 4,564,317 armv7l downloads
  (<https://blog.piwheels.org/piwheels-stats-for-2018/>, 3 Jan 2019).
  9.5% is my arithmetic.
- [7] <https://blog.piwheels.org/piwheels-stats-2019q2/> (2019).
- [8] <https://blog.piwheels.org/2021/01/piwheels-stats-for-2020>
  (4 Jan 2021).
- [9] armv7l 85%, aarch64 "rising beyond 10%", armv6l "dropping below
  4%" (<https://blog.piwheels.org/2022/01/piwheels-stats-for-2021>,
  9 Jan 2022).
- No architecture breakdown has been published since 2022 (blog index
  read 2026-12-13, <https://blog.piwheels.org/>).
- Caveat: aarch64 users mostly do not use piwheels (it built no aarch64
  wheels, per [8]), so these shares overstate ARMv6 among *all* Pi
  users.
- **Judgement:** the trend (9.5% to under 4% in three years) and the
  arrival of the 64-bit OS since point to ARMv6 being 1 to 3% of
  active hobby Pi use today.

### Debian popcon

- **Fact:** Debian popcon has 436 armhf and 2,167 arm64 submitters
  (<https://popcon.debian.org/>, generated 12 Dec 2026).
- Raspberry Pi OS does not feed Debian popcon by default, and Debian
  armhf does not run on ARMv6 (RFC, "Distribution conventions"). So
  popcon tells us nothing about ARMv6 Pis.

### ARMv6 boards are still made and cheap

- **Fact:** Zero W: "will remain in production until at least January
  2030" (<https://www.raspberrypi.com/products/raspberry-pi-zero-w/>).
- **Fact:** Zero: same, January 2030
  (<https://www.raspberrypi.com/products/raspberry-pi-zero/>).
- **Fact:** Pi 1 B+: same, January 2030
  (<https://www.raspberrypi.com/products/raspberry-pi-1-model-b-plus/>).
- **Fact:** CM1: "until at least January 2028", "not recommended for
  new designs" (<https://www.raspberrypi.com/products/compute-module-1/>).
- **Fact:** Zero rose from $5 to $10 and Zero W from $10 to $15 in Dec
  2022
  ([Notebookcheck](https://www.notebookcheck.net/Raspberry-Pi-Foundation-shares-supply-chain-issues-update-while-announcing-Pi-Zero-and-Pi-Zero-W-price-rises.675023.0.html),
  15 Dec 2022).
- **Fact:** Zero 2 W (ARMv8, already covered) launched at $15
  (<https://www.raspberrypi.com/news/new-raspberry-pi-zero-2-w/>,
  28 Oct 2021).
- **Fact:** Raspberry Pi expects no price change for "Raspberry Pi
  Zero, Raspberry Pi 3, and other older products" thanks to "several
  years' inventory of the LPDDR2 memory"
  (<https://www.raspberrypi.com/news/more-memory-driven-price-rises/>,
  2 Feb 2026).
- **So:** a Zero W and a Zero 2 W cost about the same list price. A
  hobbyist buying today has no price reason to pick the ARMv6 board.

## 4. Who uses ARMv6 Pis

No survey of Pi owners by model exists that I could find. What is
documented:

- Common Zero W projects in roundups: Pi-hole, retro handhelds, camera
  and telescope rigs, smart-home sensors
  ([All3DP](https://all3dp.com/2/best-raspberry-pi-zero-w-projects/),
  undated;
  [Raspberry Pi](https://www.raspberrypi.com/news/what-can-you-build-with-raspberry-pi-zero/),
  undated).
- Industrial and embedded buyers take 72 to 75% of all units (section 2).
- Node-RED users still run current Node-RED on a first-generation Zero
  and a Pi 1 B
  ([Node-RED forum](https://discourse.nodered.org/t/is-node-red-no-longer-supporting-raspberry-pi/95546),
  21 Feb 2025).

Overlap with people who would try Roc (all judgement):

- Likely Roc triers are programmers who like new languages and own a
  recent Pi or will buy a $15 Zero 2 W.
- ARMv6 boards in active hobby use mostly run a fixed appliance
  (Pi-hole, sensor, emulator image). Their owners rarely write new
  native code for them.
- Many owners of an old ARMv6 board also own a newer Pi.
- Industrial ARMv6 fleets (CM1, embedded Zero W) are the least likely
  to adopt an unreleased language.
- So the overlap is real but small, smaller than the 1 to 5% device
  share.

## 5. How other languages handled ARMv6

| Toolchain | ARMv6 status | Source |
|---|---|---|
| Rust | Tier 2, host tools | [10] |
| Go | official armv6l download | [11] |
| Swift | community builds | [12] |
| Node.js | experimental since v12 | [13] |
| .NET | not supported | [14] |
| Deno | no 32-bit Arm at all | [15] |
| Bun | no 32-bit Arm at all | [16] |
| Zig | cross target only | RFC |

- [10] `arm-unknown-linux-gnueabihf`, "Armv6 Linux, hardfloat", Tier 2
  with host tools; musl variant Tier 2 without host tools
  (<https://doc.rust-lang.org/rustc/platform-support.html>, read
  2026-12-13).
- [11] Go 1.27.5 ships `go1.27.5.linux-armv6l.tar.gz` as its only
  32-bit Arm Linux download (<https://go.dev/dl/>, read 2026-12-13).
  But a cross-compiler defaults to `GOARM=7`; users set `GOARM=6` for a
  Pi Zero (<https://pkg.go.dev/cmd/go>, read 2026-12-13).
- [12] One volunteer added armv6 (Pi 1, Zero) builds on 30 Dec 2024;
  official armv7 support is "slow and spotty at best"
  (<https://forums.swift.org/t/announcing-swift-for-armv7-distributions/76541>).
- [13] Node 12 moved ARMv6 to "Experimental" with no official binaries
  on 24 Apr 2019. Reasons: CI time (~42 min per ARM test run), little
  ARMv6 hardware shipping, and ARMv6 was about 0.08% of downloads
  (<https://github.com/nodejs/build/issues/1677>, Jan to Apr 2019).
  Node 24 then downgraded armv7 to experimental too
  (<https://nodejs.org/en/blog/release/v24.0.0>, 6 May 2025).
  Unofficial ARMv6 builds cover v16 to v23; v24+ fail to cross-compile
  (<https://github.com/nodejs/unofficial-builds>, read 2026-12-13).
- [14] "We don't support the ARMv6, only ARMv7. The ARMv6 doesn't
  support THUMB2 instruction encoding that our JIT generates"
  (<https://github.com/dotnet/runtime/issues/3013>, 11 Feb 2020).
- [15] Downloads are x86_64 and arm64 only
  (<https://docs.deno.com/runtime/getting_started/installation/>, read
  2026-12-13).
- [16] Linux x64 and arm64 only
  (<https://bun.com/docs/installation>, read 2026-12-13).
- Zig: its arm baseline is `v7a`, but `-mcpu=arm1176jzf_s` exists in its
  target data (RFC "Background", Zig 0.17.1).
- Raspberry Pi OS 32-bit itself is still built for ARMv6 and runs on
  every model (section 1).

Did dropping ARMv6 hurt them? (facts, then judgement)

- **Fact:** Node's drop drew objections from Node-RED maintainers about
  Pi Zero users [13]. The answer was the unofficial-builds project,
  which still exists.
- **Fact:** .NET, Deno and Bun never supported ARMv6 (Deno and Bun not
  even 32-bit Arm). I found no sign it held back their adoption.
- **Judgement:** for a new language, no ARMv6 support is the norm, not
  a gap. The languages that support ARMv6 (C, Go, Rust) got it either
  through mature GCC/LLVM backends or early, when the Pi 1 was the
  current Pi. None did it with a hand-written backend.

## 6. Other devices

Only the ones a Roc user might plausibly own:

- **ARMv7 without NEON:** Tegra 2 (Cortex-A9, VFPv3-D16, no NEON),
  for example the Asus TF101
  ([debian-arm, Arnd Bergmann thread](https://lists.debian.org/debian-arm/2023/02/msg00022.html),
  Feb 2023). Debian armhf never required NEON
  (<https://wiki.debian.org/ArmHardFloatPort>). These are 2010 to 2012
  tablets and netbooks.
- **Judgement:** Marvell Armada 370/XP (some NAS boxes and routers) is
  often said to lack NEON. I found no primary source in this session,
  so I make no claim.
- **Covered already:** BeagleBone Black and Next Thing C.H.I.P. use
  Cortex-A8, which has NEON and VFPv3-D32.
- **Judgement:** old Kindles (ARM11) and routers are not realistic
  Roc targets (locked firmware, or no glibc/musl userland we target).
- **Judgement:** none of these change the bottom line. Section 7
  counts only Pis.

## 7. Bottom line

### Today versus with ARMv6

Rough model (estimate; every input is from sections 2 and 3):

- Pis in active hobby use that Roc can target today:
  - 64-bit OS on Pi 3 and later: aarch64 (upstream).
  - 32-bit OS on Pi 2 and later: arm32 (the arm32 PR, not merged yet).
  - Together: about 95 to 99% of active hobby Pis.
- Added by ARMv6: about 1 to 5% of active hobby Pis (central 2 to 3%).
- Counting every Pi ever sold, drawers and factories included: ARMv6
  is 13 to 20%. This is the upper bound of "Pis people own".

In people (judgement, wide error):

- No source counts active hobby Pis. If a few million Pis are in active
  hobby use, ARMv6 adds tens of thousands to low hundreds of thousands
  of devices.
- For Roc adoption the useful number is the share of would-be Roc Pi
  users who own *only* an ARMv6 board: about 1 to 5% of them, so 10 to
  50 per 1,000.
- Uncertainty: at least a factor of 2 either way. The biggest unknowns
  are Zero W sales since 2021 and how many old boards are still used.

### Against the alternatives

| Option | Reach added | Cost |
|---|---|---|
| A. Keep ARMv7 floor, say nothing | 0 | 0 |
| B. Keep floor, document gap | 0 | under 1 day |
| C. ARMv6 twin (RFC D1 (d)) | +1–5% active | 22–32 days |

- **A.** What: no change. Cost: none. Benefit: none; ARMv6 owners hit
  an "Exec format error" or illegal instruction with no explanation.
- **B.** What: a docs line ("Pi 1, Zero, Zero W and CM1 are not
  supported; use a Pi 2 or later, or a $15 Zero 2 W; on a Pi 3 or
  later a 64-bit OS lets you use the aarch64 target"), plus a clear
  refusal if a user asks for an ARMv6 CPU. Cost: under a day.
  Benefit: ARMv6 owners know where they stand; Pi 3+ owners get the
  best target.
- **C.** What: the RFC's three parts after part 22. Cost: about 22 to
  32 working days, 3,100 to 4,700 lines, a second CI lane (qemu
  `arm1176`), a second set of snapshots, and upstream review time
  (RFC risk R4: upstream may decline). Benefit: the last 1 to 5% of
  active Pis, mostly appliance boards whose owners are unlikely to try
  Roc.

## Recommendation

- **Do B now; defer C.** (Judgement.)
- Reasons:
  - The current floor already covers every Pi model launched since
    Feb 2015 except the Zero and Zero W, under either OS.
  - ARMv6 is a shrinking 1 to 5% of active hobby use, and the boards
    are mostly running fixed appliances.
  - The replacement costs the same as a new Zero W ($15).
  - Peer languages, including far bigger ones (.NET, Deno, Bun, and
    Node since 2019), do without ARMv6 with no visible harm.
  - 22 to 32 days spent elsewhere (for example the upstream merge of
    the main arm32 PR, or the testing plan) reaches more people.
- **Revisit C if:** users ask for Pi Zero or Pi 1 support in issues or
  chat; or upstream asks for it when reviewing arm32; or a cheap path
  appears (for example LLVM building arm32 code, which the RFC lists as
  possible later).
  - The arm32 PR is dev backend only: on arm32, `roc build` uses `dev`
    by default and refuses `--opt=size` and `--opt=speed`.
  - LLVM for arm32 is a separate follow-up branch,
    `arm32-llvm-follow-up`, not built or tested yet.
- Keep the RFC as the ready plan for that day; this note is its
  "is it worth it" answer.
