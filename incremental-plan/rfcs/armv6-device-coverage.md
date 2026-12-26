# ARMv6 device coverage: who an ARMv6 floor would add

> **Scope:** ARMv6 Linux boards (Raspberry Pi 1, Zero, Zero W), not ARMv6-M microcontrollers. Those are a goal of their own since 2026-12-21 (see "Not the same as ARMv6-M" below).
>
> **Decision (2026-12-13):** the owner decided not to support ARMv6. arm32 stays ARMv7-A + VFPv3-D32 + NEON. Kept for reference.

- **Status:** Research note. No code changed, nothing built, nothing run
  on any board.
- **Companion to:**
  - [armv6-floor-scope.md](armv6-floor-scope.md): what the work is and
    how big it is. The effort estimate lives there.
  - [armv6-vfpv2-floor-rfc.md](armv6-vfpv2-floor-rfc.md): the technical
    RFC.
- **Question:** if the arm32 backend also supported ARMv6 (Pi 1, Zero,
  Zero W, Compute Module 1), how many more people could use Roc on a
  Raspberry Pi? And is the Pi Zero a good cheap board to play with Roc
  on?
- **First written:** 2026-12-13.
- **Re-checked:** 2026-12-22 (13:15 NZDT), and the code facts again on
  2026-12-26, against the arm32 PR's head `7b22a23dff` (upstream PR 14096,
  open for review; fork PR #79). The floor is unchanged: ARMv7-A +
  VFPv3-D32 + NEON (`src/target/mod.zig:886`).
  - Web sources marked "read 2026-12-22" were re-read that day.
  - Sources still marked "read 2026-12-13" were not re-read.

How to read this note:

- **Fact:** a number or statement taken from a cited source.
- **Estimate:** arithmetic on facts, with the inputs shown.
- **Judgement:** my opinion. Marked as such.

## Summary

- **Fact:** every Raspberry Pi except the BCM2835 boards (Pi 1 A, B,
  A+, B+, Zero, Zero W, CM1) has NEON and VFPv3-D32 or better. The
  current arm32 floor already runs on all of them under a 32-bit OS.
- **Estimate:** about 10 to 15 million ARMv6 Pis have been sold, out of
  77 million or more Pis in all: roughly 13 to 20% of units ever sold.
- **Estimate:** far fewer are in active use: about 1 to 5% of Pis in
  active hobby use (central guess 2 to 3%).
- **Fact (new 2026-12-22):** the Zero and Zero W are still made, until
  at least January 2030. So is the Zero 2 W, which the current floor
  already covers. Their list prices are $10, $15 and $15.
- **Fact (new 2026-12-22):** in late 2026 the Zero 2 W is hard to buy
  (substrate shortage). That is the one real point in the Zero W's
  favour as a "cheap board to play with".
- **Judgement:** the Zero 2 W, not the Zero, is the board to recommend
  for playing with Roc. It costs the same as a Zero W, is about five
  times faster, and already works.
- **Recommendation:** unchanged. Recommend and document the Zero 2 W
  (option b), don't build ARMv6 support now, and revisit if users ask.

## 1. Models and CPUs

Source for every row: the Raspberry Pi processors page,
<https://www.raspberrypi.com/documentation/computers/processors.html>
(undated living page, read 2026-12-13).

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
  re-checked against a URL.
- **So:** with a 32-bit OS, the current floor covers every Pi model
  except the three BCM2835 rows.
- **Fact:** Raspberry Pi OS (32-bit) and Lite (32-bit), released 18 Dec
  2026 on Debian 13 (trixie), list "All Raspberry Pi models" as
  compatible. The 64-bit images list 3B, 3B+, 3A+, 4B, 400, 5, 500,
  500+, CM3, CM3+, CM4, CM4S, CM5 and Zero 2 W
  ([downloads page](https://www.raspberrypi.com/software/operating-systems/),
  read 2026-12-22).
- **So:** the only Pis with no 64-bit Pi OS are the ARMv6 boards and
  the Pi 2. The Pi 2 is already covered by the arm32 floor.

Does a 64-bit OS make arm32 irrelevant for Pi 3 and later?

- **Yes, for that owner.** Upstream already supports aarch64. A Pi 3,
  Zero 2 W, 4 or 5 owner on a 64-bit OS can target aarch64 today.
- arm32 still matters for Pi 3 and later owners who stay on the 32-bit
  OS (section 4: about 14% of Imager downloads).
- **Judgement:** "use a 64-bit OS" is a fine answer for Pi 3 and later.
  It is not an answer for ARMv6 owners: no 64-bit OS runs on them.

### Not the same as ARMv6-M

- ARMv6-M is the microcontroller profile: Cortex-M0 and M0+, for
  example the RP2040 on the Pi Pico.
- It has no MMU and no Linux. Code runs bare-metal or on an RTOS, with
  kilobytes of RAM, not 512 MB.
- It runs Thumb code only (mostly 16-bit Thumb), not the 32-bit Arm
  (A32) instructions the arm32 backend emits.
- So ARMv6 Linux support does nothing for ARMv6-M, and the reverse.
  ARMv6-M is a separate goal (owner, 2026-12-21) and out of scope here.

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
  (<https://investors.raspberrypi.com/reports/11/document>, 31 Mar 2026,
  read 2026-12-13).
- [5] H1 2026 interim results, as reported by
  [The Register](https://theregister.com/storage/2026/09/25/raspberry-pi-surfs-memory-crunch-to-record-first-half/5299155)
  (25 Sep 2026, read 2026-12-22). The 77M figure was read on
  2026-12-13; the 2026-12-22 re-read of the article did not show a
  cumulative figure, so treat 77M as unconfirmed.

Yearly volume and mix:

- **Fact:** 7.6M boards and modules sold in 2025, 7.0M in 2024 ([4]).
- **Fact:** 4.2M units shipped in H1 2026, up 17%; order backlog 2.6M
  units ([5]; also
  [The Next Web](https://thenextweb.com/news/raspberry-pi-record-first-half-memory-stockpile),
  read 2026-12-22).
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
- **Fact:** H1 2026 OEM ("direct") shipments rose 26% to 3.4M units,
  with "strong demand from the smart home and aerospace and defense
  sectors" ([5]).

### ARMv6 units

Raspberry Pi Ltd does not publish per-model totals. What is published:

- **Fact:** "We've sold nearly four million units of Zero" by 28 Oct
  2021, the day the Zero 2 W launched
  (<https://www.raspberrypi.com/news/new-raspberry-pi-zero-2-w/>, read
  2026-12-22). At that date "Zero" can only mean the ARMv6 Zero and
  Zero W.
- **Fact:** Pi 3 was "almost a third" of all boards by Mar 2017; Pi 2
  and Pi 3 together "over half" ([2]).
- **Fact:** "Sales of Pico and Pi Zero were flat in total" in 2025 ([4]).
- **Fact:** in H1 2026 "Pi Zero" sales fell 9% because of "production
  congestion at a Taiwanese company packaging one of its core
  components". About 1 million "Pi Zero" units were on back order
  ([5]). The report does not say which Zero model.
  - **Judgement:** the packaging (substrate) shortage is reported for
    the Zero 2 W (section 3), so the back order is probably mostly
    Zero 2 W.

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

## 3. Still sold new? Zero W versus Zero 2 W

Production promises (product pages, read 2026-12-22):

- **Fact:** Zero: "will remain in production until at least January
  2030" (<https://www.raspberrypi.com/products/raspberry-pi-zero/>).
- **Fact:** Zero W: same, January 2030
  (<https://www.raspberrypi.com/products/raspberry-pi-zero-w/>).
- **Fact:** Zero 2 W: same, January 2030
  (<https://www.raspberrypi.com/products/raspberry-pi-zero-2-w/>).
- **Fact:** Pi 1 B+: same, January 2030
  (<https://www.raspberrypi.com/products/raspberry-pi-1-model-b-plus/>,
  read 2026-12-13).
- **Fact:** CM1: "until at least January 2028", "not recommended for
  new designs" (<https://www.raspberrypi.com/products/compute-module-1/>,
  read 2026-12-13).

Price:

- **Fact:** Zero rose from $5 to $10 and Zero W from $10 to $15 in Dec
  2022
  ([Notebookcheck](https://www.notebookcheck.net/Raspberry-Pi-Foundation-shares-supply-chain-issues-update-while-announcing-Pi-Zero-and-Pi-Zero-W-price-rises.675023.0.html),
  15 Dec 2022).
- **Fact:** the Zero 2 W launched at $15
  ([launch post](https://www.raspberrypi.com/news/new-raspberry-pi-zero-2-w/),
  28 Oct 2021). Its product page still calls it "Your tiny, tiny $15
  computer" (read 2026-12-22).
- **Fact:** Raspberry Pi expects no price change for "Raspberry Pi
  Zero, Raspberry Pi 3, and other older products" thanks to "several
  years' inventory of the LPDDR2 memory"
  (<https://www.raspberrypi.com/news/more-memory-driven-price-rises/>,
  2 Feb 2026, read 2026-12-22).
- **So:** a Zero W and a Zero 2 W have the same $15 list price.

Speed and memory:

- **Fact:** both have 512 MB of RAM and run at 1 GHz. The Zero W has one
  ARM11 core; the Zero 2 W has four Cortex-A53 cores (product pages).
- **Fact:** "for multi-threaded sysbench it is almost exactly five times
  faster" than the original Zero (launch post).

Availability (late 2026):

- **Fact:** the Zero 2 W has been sold out at most big retailers for
  months; stock comes in "small batches that often sell out within
  days"
  ([raspberry.tips](https://raspberry.tips/en/raspberrypi-infos/raspberry-pi-zero-2-w-alternative-sold-out),
  updated 8 Dec 2026, stock as of 7 Dec 2026, read 2026-12-22).
  Third-party sellers ask several times list price.
- **Fact:** the cause given is chip substrate capacity taken by AI
  accelerators, not memory. Raspberry Pi said in a May 2026 Reddit AMA
  that it had qualified another substrate supplier and expected
  improvement in the second half of 2026
  ([Circuit Digest](https://circuitdigest.com/news/raspberry-pi-reveals-pi-6-timeline-and-zero-3-plans),
  23 May 2026, read 2026-12-22). Secondary report; I did not read the
  AMA itself.
- **Fact:** Eben Upton said a "Zero 3" with newer memory would have an
  "un-Zero-like price point" at today's DRAM prices (same source).
- **Zero W stock:** I found no reliable current figure. Retailer pages
  seen on 2026-12-22 (PB Tech, TME, Little Bird) showed it out of stock;
  their dates are unclear. **Judgement:** the Zero W is easier to find
  than the Zero 2 W, but not reliably in stock either.
- **Other covered boards:** a Pi 4 with 1 GB stays at $35 (price-rise
  post above). It and every Pi 3 are already covered by the arm32 floor
  (32-bit OS) or upstream aarch64 (64-bit OS).

## 4. Operating systems

Raspberry Pi OS:

- **Fact:** the 32-bit Raspberry Pi OS (and Lite), released 18 Dec
  2026 on Debian 13, still supports "All Raspberry Pi models", so it is
  still built for ARMv6 (downloads page, read 2026-12-22).
- **Fact:** I found no Raspberry Pi statement that it will drop the
  32-bit OS or ARMv6 (search, 2026-12-22).
- **Judgement:** with the Zero and Zero W promised until January 2030,
  expect ARMv6 Pi OS to last at least that long.

Debian:

- **Fact:** Debian's armhf port needs ARMv7, so it never ran on ARMv6
  Pis (<https://wiki.debian.org/ArmHardFloatPort>, read 2026-12-13).
- **Fact:** Debian armel (soft-float) is "no longer supported as a
  regular architecture" from trixie, has no installer, and "trixie will
  be the last release for the armel architecture". Its kernel packages
  support "only Raspberry Pi 1, Zero, and Zero W"
  ([trixie release notes, 5.1.3](https://www.debian.org/releases/trixie/release-notes/issues.en.html),
  read 2026-12-22).
- **So:** after trixie, plain Debian has no port for ARMv6 Pis at all.
  Raspberry Pi OS is its own ARMv6 build on top of Debian.

Others:

- **Fact:** Alpine 3.25.1 (15 Dec 2026) still ships an `armhf` image for
  "First generation Pis including Zero/W"; Pi 2 to 3+ use `armv7`
  (<https://www.alpinelinux.org/downloads/>, read 2026-12-22). Alpine's
  `armhf` means ARMv6 + VFP, unlike Debian's.
- **Fact:** Alpine developers proposed dropping armhf in 2019 and 2020;
  it was kept (alpine-devel threads, search 2026-12-22, e.g.
  <https://lists.alpinelinux.org/alpine-devel/6569.html>).
- **Fact:** postmarketOS dropped armhf; its tracker names the Pi and
  Pi Zero as the two real armhf devices it had
  (<https://gitlab.postmarketos.org/postmarketOS/pmaports/-/work_items/4615>;
  the page blocked automated reading, so the date and reason are
  unconfirmed).
- **Judgement:** the trend is slow shrinkage. Big general distributions
  are leaving ARMv6. Raspberry Pi OS and Alpine keep it, and those are
  the two that matter for Pi users.

## 5. Active-use evidence

### Raspberry Pi Imager (new installs)

Source: <https://rpi-imager-stats.raspberrypi.com/>, "past month" image
table, read 2026-12-22 (the page shows no calendar date).

| Image group | 22 Dec | 13 Dec |
|---|---|---|
| Pi OS 64-bit (all variants) | 62.9% | 61.4% |
| Pi OS 32-bit (all variants) | 14.2% | 14.5% |
| Everything else | 22.9% | 24.1% |

- 64-bit sum (22 Dec): 39.36 + 21.11 + 0.85 (Legacy Lite) + 0.81
  (Full) + 0.56 (Legacy) + 0.19 (Legacy Full) = 62.88%.
- 32-bit sum (22 Dec): 6.32 + 5.21 + 1.52 (Legacy) + 0.82 (Legacy Lite)
  + 0.20 (Full) + 0.14 (Legacy Full) = 14.21%.
- The 13 Dec 64-bit sum left out Legacy Full (0.19%); it is about 61.6%
  with it. The change is small either way.
- The page has no table of Pi models.
- **Fact:** the 32-bit image is the only Pi OS choice for ARMv6 boards
  and the Pi 2 (section 1).
- **So:** ARMv6 installs are some part of the 14.2%, together with
  Pi 2 and Pi 3/4/5/Zero 2 W owners who chose 32-bit.
- Caveat: these are downloads (installs), not devices. One device can
  be reflashed many times; industrial fleets rarely use Imager.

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
- piwheels still builds ARMv6 wheels for trixie
  (<https://blog.piwheels.org/2025/10/debian-trixie>, Oct 2025, seen in
  search 2026-12-22).
- Caveat: aarch64 users mostly do not use piwheels (it built no aarch64
  wheels, per [8]), so these shares overstate ARMv6 among *all* Pi
  users.
- **Judgement:** the trend (9.5% to under 4% in three years) and the
  arrival of the 64-bit OS since point to ARMv6 being 1 to 3% of
  active hobby Pi use today.

### Debian popcon

- **Fact:** Debian popcon has 436 armhf and 2,167 arm64 submitters
  (<https://popcon.debian.org/>, generated 12 Dec 2026, read
  2026-12-13).
- Raspberry Pi OS does not feed Debian popcon by default, and Debian
  armhf does not run on ARMv6 (section 4). So popcon tells us nothing
  about ARMv6 Pis.

## 6. Who uses ARMv6 Pis

No survey of Pi owners by model exists that I could find (searched
again 2026-12-22, including education and classroom use). What is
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
- I found no education programme built around the ARMv6 Zero. The
  1 million Zero back order shows demand for Zero boards in general,
  not for ARMv6 (section 2).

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

## 7. How other languages handle ARMv6

| Toolchain | ARMv6 Linux status | Source |
|---|---|---|
| Rust | Tier 2, host tools | [10] |
| Go | only 32-bit Arm download | [11] |
| Zig | `arm-linux` Tier 2; ARMv6 via `-mcpu` | [12] |
| Swift | community builds | [13] |
| Node.js | experimental; unofficial v16–v23 | [14] |
| Dart | dropped (ARMv7 and up) | [15] |
| .NET | not supported | [16] |
| Deno | no 32-bit Arm at all | [17] |
| Bun | no 32-bit Arm at all | [18] |

- [10] `arm-unknown-linux-gnueabihf`, "Armv6 Linux, hardfloat (kernel
  3.2+, glibc 2.17)", Tier 2 with host tools;
  `arm-unknown-linux-musleabihf` Tier 2 without host tools
  (<https://doc.rust-lang.org/rustc/platform-support.html>, read
  2026-12-22). Unchanged since 2026-12-13.
- [11] Go 1.27.5 ships `go1.27.5.linux-armv6l.tar.gz` as its only
  32-bit Arm Linux download (<https://go.dev/dl/>, read 2026-12-22).
  A cross-compiler defaults to `GOARM=7`; users set `GOARM=6` for a
  Pi Zero (<https://pkg.go.dev/cmd/go>, read 2026-12-13).
- [12] `arm[eb]-linux` is Tier 2
  (<https://ziglang.org/learn/platform-support/>, read 2026-12-22). Its
  default arm baseline is `v7a`, but `-mcpu=arm1176jzf_s` exists in its
  target data (RFC "Background", Zig 0.17.1).
- [13] One volunteer added armv6 (Pi 1, Zero) builds on 30 Dec 2024;
  official armv7 support is "slow and spotty at best"
  (<https://forums.swift.org/t/announcing-swift-for-armv7-distributions/76541>,
  read 2026-12-13).
- [14] Node 12 moved ARMv6 to "Experimental" with no official binaries
  on 24 Apr 2019. Reasons: CI time (~42 min per ARM test run), little
  ARMv6 hardware shipping, and ARMv6 was about 0.08% of downloads
  (<https://github.com/nodejs/build/issues/1677>, Jan to Apr 2019).
  Node 24 then downgraded armv7 to experimental too
  (<https://nodejs.org/en/blog/release/v24.0.0>, 6 May 2025).
  Unofficial armv6l builds cover v16 to v23; "v24+: cross-compiler
  failure" (<https://github.com/nodejs/unofficial-builds>, read
  2026-12-22).
- [15] Linux: "x64, armv7, armv8, rva20u32, rva20u64". "Past versions
  of the Dart VM also supported mipsel, armv6, armv5te and ia32"
  (<https://dart.googlesource.com/sdk/+/stable/runtime/docs/supported-architectures.md>,
  read 2026-12-22).
- [16] "We don't support the ARMv6, only ARMv7. The ARMv6 doesn't
  support THUMB2 instruction encoding that our JIT generates"
  (<https://github.com/dotnet/runtime/issues/3013>, 11 Feb 2020).
- [17] Downloads are x86_64 and arm64 only
  (<https://docs.deno.com/runtime/getting_started/installation/>, read
  2026-12-13).
- [18] Linux x64 and arm64 only
  (<https://bun.com/docs/installation>, read 2026-12-13).

Is support shrinking? (facts, then judgement)

- **Fact:** Node (2019) and Dart dropped ARMv6. Debian drops armel
  after trixie. postmarketOS dropped armhf.
- **Fact:** Rust, Go and Zig keep ARMv6, all through GCC or LLVM
  backends, not hand-written ones.
- **Fact:** Node's drop drew objections from Node-RED maintainers about
  Pi Zero users [14]. The answer was the unofficial-builds project,
  which still exists but stops at v23.
- **Fact:** .NET, Deno and Bun never supported ARMv6 (Deno and Bun not
  even 32-bit Arm). I found no sign it held back their adoption.
- **Judgement:** ARMv6 users expect it from systems languages with
  LLVM or GCC behind them. For a new language with its own code
  generator, no ARMv6 is the norm, not a gap.

## 8. Other devices

Only the ones a Roc user might plausibly own:

- **ARMv7 without NEON:** Tegra 2 (Cortex-A9, VFPv3-D16, no NEON),
  for example the Asus TF101
  ([debian-arm, Arnd Bergmann thread](https://lists.debian.org/debian-arm/2023/02/msg00022.html),
  Feb 2023). Debian armhf never required NEON
  (<https://wiki.debian.org/ArmHardFloatPort>). These are 2010 to 2012
  tablets and netbooks. An ARMv6 floor would cover them too (see
  armv6-floor-scope.md, open decision 7).
- **Judgement:** Marvell Armada 370/XP (some NAS boxes and routers) is
  often said to lack NEON. I found no primary source, so I make no
  claim.
- **Covered already:** BeagleBone Black and Next Thing C.H.I.P. use
  Cortex-A8, which has NEON and VFPv3-D32.
- **Judgement:** old Kindles (ARM11), Nokia N8x0 tablets (ARM11) and
  routers are not realistic Roc targets (locked firmware, abandoned
  userlands, or no glibc/musl userland we target).
- **Judgement:** none of these change the bottom line. Section 10
  counts only Pis.

## 9. Pi Zero as a Roc playground

The owner's question: is the Pi Zero (or Zero W) a good board for
people to play with Roc on?

### Can `roc` itself run on a 512 MB board?

Measured on a Pi 3 with an arm32 ReleaseFast `roc` (commit
`fb7384cee9`, 3 runs each;
`incremental-plan/reviews/pi-timing/results.md`):

| Item | Median s | Peak RSS |
|---|---|---|
| check | 0.11 | 58 MiB |
| test (dev) | 0.19 | 68 MiB |
| build (small app) | 0.44 | 118 MiB |
| build (SIMD app) | 2.14 | 144 MiB |

- **Fact:** for these small programs `roc` peaks at 58 to 147 MiB.
  That fits in 512 MB with room for the OS.
- The eval corpus (511 MiB) is a test harness, not a user workload.
- **Estimate:** the Zero 2 W uses the same Cortex-A53 core as the Pi 3,
  at 1 GHz instead of 1.4 GHz. Single-threaded `roc` should take about
  1.4 times the Pi 3 times: about 0.15 s to check and 0.6 to 3 s to
  build these programs. Not measured.
- **Judgement:** the Zero W's ARM11 is much slower per core than an
  A53 (Raspberry Pi's "five times" figure is for four cores against
  one, so per core the gap is smaller, perhaps 1.5 to 3 times). Builds
  would take seconds, not minutes, for small programs. Not measured.
- **Fact:** building the `roc` compiler itself needs gigabytes, not
  512 MB: an arm32 cross-build ran out of memory on a large build
  machine on 2026-12-06, and it now runs with a 16 GB cap. Nobody would
  build `roc` on a Zero; it is cross-built and copied over, as for the
  Pi 3 and Pi 5 runs.

### What works on each board today

- **Zero 2 W, 32-bit OS:** arm32 `roc` runs on the board and builds
  programs there (same CPU as the measured Pi 3). Cross-compiling from
  another machine also works.
- **Zero 2 W, 64-bit OS:** upstream aarch64 `roc`, on the board or
  cross-compiled.
- **Zero, Zero W:** nothing. The dev backend emits ARMv7 instructions
  (and NEON for SIMD), which fault on the ARM11.
- **Zero, Zero W with ARMv6 support:** cross-compiling would work. A
  `roc` binary built for ARMv6 might also run on the board within the
  memory above, but that is unmeasured.

### Answer

- **Judgement:** the Zero 2 W is the better playground, and it already
  works.
  - Same $15 price and size as the Zero W.
  - About five times faster (four cores), so `roc` on the board is
    usable.
  - Covered by the arm32 PR (32-bit OS) and by upstream aarch64
    (64-bit OS).
- **Judgement:** the Zero and Zero W are poor playgrounds even with
  ARMv6 support: single core, slowest Pi still sold, and no reason to
  buy one new over the Zero 2 W except stock.
- **Caveat:** the Zero 2 W is hard to buy in late 2026 (section 3). The
  fallback is any Pi 3 or a 1 GB Pi 4 ($35), both already covered, not
  the Zero W.
- The case for ARMv6 is people who already own a Zero or Pi 1, not new
  buyers.

## 10. Bottom line

### Today versus with ARMv6

Rough model (estimate; every input is from sections 2 and 5):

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

## 11. Worth it?

The effort for (a) is in
[armv6-floor-scope.md](armv6-floor-scope.md), section 9: about 3,300 to
4,900 lines and 23 to 33 working days, in three parts after the main arm32
PR.

**(a) ARMv6 support (the "twin" floor)**

- What: a second arm32 CPU level for ARM1176 (no NEON, VFPv2, 16 double
  registers), its own targets, CI lane (qemu `arm1176`) and snapshots,
  as a follow-up PR after the main arm32 PR.
- Cost:
  - The work in armv6-floor-scope.md.
  - A second CI lane and snapshot set to keep green.
  - Upstream review time; upstream may decline a new target pair.
- Benefit:
  - The last 1 to 5% of active hobby Pis.
  - People who already own a Zero or Pi 1 can try Roc on it.
  - Also covers NEON-less ARMv7 boards (Tegra 2 class).

**(b) Recommend the Zero 2 W and document the gap**

- What: a docs line, for example: "Pi 1, Zero, Zero W and CM1 are not
  supported. Use a Zero 2 W ($15), a Pi 3 or later, or a Pi 2. On a
  Pi 3, Zero 2 W or later, a 64-bit OS lets you use the aarch64
  target." Plus a clear error if a user asks for an ARMv6 CPU.
  - Part of it is in the arm32 PR: the platform docs name the floor, and
    `roc` and programs without a platform header print an error that names
    the Pi 1, Zero and Zero W.
- Cost: under a day.
- Benefit:
  - ARMv6 owners know where they stand instead of hitting "Illegal
    instruction".
  - New buyers are pointed to the board that is faster, the same price,
    and already works.

**(c) Do nothing**

- What: no change.
- Cost: none now.
- Benefit: none. ARMv6 owners hit "Illegal instruction" or "Exec format
  error" with no explanation, and may report it as a Roc bug.
  - Since the arm32 PR's CPU check, that is so only for programs whose
    platform host doesn't check the CPU itself.

## Recommendation

- **Do (b) now; defer (a).** (Judgement; same as the 2026-12-13
  conclusion and the owner's 2026-12-13 decision.)
- Reasons:
  - The Zero 2 W costs the same as a Zero W, is about five times
    faster, is made until at least 2030, and already works.
  - The current floor covers every Pi model launched since Feb 2015
    except the Zero and Zero W, under either OS.
  - ARMv6 is a shrinking 1 to 5% of active hobby use, mostly fixed
    appliances.
  - Peer languages with their own code generators (.NET, Dart, Node's
    official builds) do without ARMv6; those that keep it rely on LLVM
    or GCC.
  - The effort is better spent landing the main arm32 PR and the
    testing plan.
- **Revisit (a) if:**
  - users ask for Pi Zero or Pi 1 support in issues or chat;
  - upstream asks for it when reviewing arm32;
  - the Zero 2 W shortage lasts and people keep buying Zero Ws instead;
  - a cheap path appears, for example LLVM building arm32 code. The arm32 PR is
    dev backend only: on arm32, `roc build` uses `dev` by default and
    refuses `--opt=size` and `--opt=speed`.
- Keep armv6-floor-scope.md and the RFC as the ready plan for that day;
  this note is their "is it worth it" answer.
