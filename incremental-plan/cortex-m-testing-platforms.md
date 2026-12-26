# ARMv6-M: what its code runs on, and where to test it

Written 2026-12-21. Every source below was read on 2026-12-21.
ARMv6-M is Cortex-M0, M0+ and M1. It is not ARMv6 (Pi 1, Zero).
The arm32 code generator that exists now emits A32 only (upstream PR 14096,
open for review), so none of its code runs on ARMv6-M. There is no Thumb code.
Nothing here was run: no emulator, no board. Claims about qemu, Renode and
rp2040js come from reading their source. `[n]` is a source at the end.

## Recommendation

- **Every test run:** `qemu-system-arm -M microbit` with semihosting,
  qemu 11.2.0 or later, pinned.
  - Benefit: free, runs in CI, a real ARMv6-M CPU model that faults on
    unaligned access.
  - Cost: a new package to install; the distribution's 8.2.2 is too old
    (see "Emulators"). Only 256 KB flash and 16 KB RAM by default.
- **Every build:** a disassembly scan for instructions outside ARMv6-M.
  - Benefit: covers code that no test runs.
  - Cost: a small script.
- **First board:** Raspberry Pi Pico (RP2040, Cortex-M0+), with the
  Raspberry Pi Debug Probe.
  - Benefit: real ARMv6-M, the most flash and RAM of the boards checked
    for its price.
  - Cost: about $4 plus $12.
- **Second board:** Raspberry Pi Pico 2 (RP2350, Cortex-M33). Link the
  same Roc object file into it.
  - Benefit: shows the reach on a bigger core, with the same probe.
  - Cost: about $5 to $6, plus its own startup code and memory layout.
- **Later, no new hardware:** the same object file on an ARMv7-A core in
  Thumb state, under `qemu-arm-static -cpu cortex-a9`, then on the ARM
  devices with the owner's OK.
- **Alternative first board:** ST NUCLEO-G0B1RE. It has its own debug
  probe and more flash on the chip, but less RAM and a higher price.

## What ARMv6-M code runs on

The owner's reason is that ARMv6-M "will basically enable roc to run on
every arm chip". In short: it holds for the instructions on every
Cortex-M, and on 32-bit-capable ARMv7 and ARMv8 cores if the few 32-bit
system instructions are kept out. It does not hold for 64-bit-only
cores, and only partly for ARMv6 and older. It never means one binary
for all of them.

**Runs unchanged (instruction set)**
- Cortex-M0, M0+, M1: this is ARMv6-M itself [1].
- Cortex-M3, M4, M7 (ARMv7-M): application and system code for ARMv6-M
  "can execute unmodified on ARMv7-M" [1, A1.1 and C.1].
- Cortex-M23, M33, M35P, M55, M85 (ARMv8-M): "All Armv8-M
  implementations, both Baseline and Mainline, are compatible with
  Armv6-M" [2, 2.1].

**Runs in Thumb state, with limits**
- ARMv7-A and ARMv7-R: the 16-bit instructions, `BL`, `DMB`, `DSB` and
  `ISB` have the same encodings there [3, A8.8].
  - `MRS` and `MSR` differ: the M-profile special registers do not exist.
    Only the APSR forms are common [3, A8.8.110 and A8.8.113].
  - `CPS` and exception handling differ too. Keep these in the platform.
- ARMv8-A cores with AArch32: the same, but only where 32-bit is offered.
  - Cortex-A32, A35, A53, A55, A57, A72, A73, A75 have it [4].
  - Cortex-A76, A77, A78 have it for user programs (EL0) only [4].
  - Cortex-A510: optional, EL0 only [5].

**Runs only if the compiler avoids some instructions**
- ARMv6 cores, such as the ARM1176 (Pi 1, Zero): most 16-bit
  instructions exist. These do not:
  - `DMB`, `DSB`, `ISB` (ARMv7 in Thumb) [3].
  - Thumb `MRS`, `MSR` and the 16-bit `NOP` hint (ARMv6T2) [3].
  - `BL` beyond about ±4 MB: the longer form needs ARMv6T2 [3][6].
- ARMv5T: also lacks `SXTB`, `SXTH`, `UXTB`, `UXTH`, `REV`, `REV16`,
  `REVSH`, and `MOV` between two low registers without flags [6].
- ARMv4T: also lacks `BLX` with a register, and `BKPT` [3][6].
  `POP {pc}` there cannot switch to ARM state [3, A2.3].
- The code that runs on all of these is ARMv4T Thumb. The manual states
  the compatibility that way round: ARMv6-M runs ARMv4T, ARMv5T and
  ARMv6 Thumb application code [1, C.2].

**Does not run**
- 64-bit-only cores, such as Cortex-A34, A65 and A65AE [4], and the
  64-bit Cortex-R82 [7]. These need the arm64 backend.

**Alignment**
- ARMv6-M faults on every unaligned access [1, A3.2].
- ARMv7 and later allow unaligned `LDR`, `STR`, `LDRH`, `STRH` to normal
  memory unless told to trap them [3, A3.2.1].
- So aligned code is safe everywhere, and a bigger core hides alignment
  bugs. Only an ARMv6-M test finds them.

**What stops one binary running everywhere**
- **Float ABI:** ARMv6-M has no FPU, so floats go in core registers. Arm
  Linux hard-float code passes them in VFP registers. The two calling
  conventions are not compatible [8].
- **Environment:** bare metal needs startup code, a vector table and
  fixed addresses. Linux needs an ELF program and system calls.
- **Semihosting:** Cortex-M uses `BKPT 0xAB`. A and R cores in Thumb
  state use `SVC 0xAB` [9].
- **Atomics:** ARMv6-M has no `LDREX`, `STREX` or swap [1, A3.4]. Roc's
  refcounts use an atomic add by default (`src/builtins/utils.zig`), so
  the plan must choose another way.
- **Memory:** kilobytes on a Cortex-M0, against megabytes on Linux.
- What can be shared is the Roc object file, not the linked program.

**Not the same as ARMv6 support.** The owner's 2026-12-13 decision not to
support ARMv6 Linux boards (Pi 1, Zero) is separate and still stands.

## Emulators

**qemu, system mode**
- `microbit` is the only machine in qemu 11.2.0 with a Cortex-M0. No
  machine uses a Cortex-M0+ [10].
- The `mps2-*` machines are Cortex-M3 or bigger. They do not help here.
- 32-bit instructions outside ARMv6-M: trapped, in 8.2.2 and 11.2.0 [11].
- `CBZ`, `CBNZ` and `IT`: trapped in 11.2.0. In 8.2.2 to 11.1.0 they run
  silently, so a wrong instruction passes the test [11].
- Unaligned access: trapped [12].
- Semihosting gives output and an exit code (`SYS_EXIT_EXTENDED`) [9].
- Default memory is 256 KB flash and 16 KB RAM. The chip model has
  `flash-size` and `sram-size` properties, so
  `-global nrf51-soc.sram-size=...` should raise it. Not tried.
- qemu's own warning: semihosting gives the program access to the host's
  files. Run only our own tests.
- An RP2040 machine is posted for review; it is not in 11.2.0 [13].
- Installed here: only `qemu-arm-static` 8.2.2. The system emulator is
  not installed.

**qemu, user mode (`qemu-arm-static -cpu cortex-m0`)**
- Useful as a cheap extra check: Linux system calls work, the same
  32-bit instructions trap, and unaligned access gives SIGBUS [11][12].
- It needs a Linux-style test program, not the bare-metal one.
- The installed 8.2.2 has the `CBZ` and `IT` gap above.

**Renode**
- Has Cortex-M0 and M0+ chips, such as STM32F0, STM32G0 and SAMD21 [14].
- Not a subset check: its Cortex-M0 and M0+ models turn on Thumb-2 and
  hardware divide, with a comment that some samples need them [14].
- Good later for testing a platform's peripherals.

**rp2040js (Wokwi)**
- Runs Pico programs, with UART output and a GDB server [15].
- Not a subset check: an unknown instruction logs a warning and goes on.
  Its CPU file has no alignment check [15].

**Arm's models**
- `FVP_MPS2_Cortex-M0` and `FVP_MPS2_Cortex-M0plus` exist [16].
- Corstone models are for the newer Cortex-M cores; not checked further.
- Download terms and trapping behaviour for the M0 models: not verified.

## Boards

**Raspberry Pi Pico (recommended)**
- Core: two Cortex-M0+ [17]. Flash 2 MB, RAM 264 KB [18].
- Debug probe: none on the board. It has a 3-pin SWD port [18].
- Price: $4, in stock [19]. Debug Probe: $12, in stock [20].
- Supply: the RP2040 chip until at least January 2041. For the Pico board
  itself Raspberry Pi's documents differ: 2028 or 2036 [21].
- The chip has a hardware divider outside the CPU. Do not use it in
  tests, or the code will not run elsewhere.

**Raspberry Pi Pico 2 (recommended second)**
- Core: two Cortex-M33 [22]. RAM 520 KB [22]. Flash 4 MB [23].
- Debug probe: none on the board; the same Debug Probe works.
- Price: $5 list in March 2025 [21]; $6.25 and out of stock at one
  shop [23].

**ST NUCLEO-G0B1RE**
- Core: Cortex-M0+. Flash 512 KB, RAM 144 KB [24].
- Debug probe: on the board (ST-LINK/V2-1), with a serial port [25].
- Price: 20.06 at ST's shop [26]. Distributors list about $10 to $18
  (search results only).

**ST NUCLEO-G071RB**
- Core: Cortex-M0+. Flash 128 KB [14]. RAM 36 KB (not verified).
- Debug probe: on the board, as above [25]. Price: 19.72 [26].
- Same price as the G0B1RE with less memory, so no reason to pick it.

**BBC micro:bit v1**
- Core: Cortex-M0. Flash 256 KB, RAM 16 KB. Debug probe on board [27].
- No longer made, going by distributor listings (search results only).
- v2 is a Cortex-M4, so it does not test ARMv6-M.
- Only worth it if one is already at hand: it matches qemu's machine.

**Not checked in detail:** Nucleo F0, L0 and C0, TI MSPM0, and SAMD21
boards. probe-rs supports all these chip families [28].

## How a board test runs

1. Build the test program and link it for the board.
2. `probe-rs run` flashes it over SWD and starts it.
3. The program prints and reports pass or fail by semihosting.
4. probe-rs tells success from failure by the semihosting exit call [28].

- probe-rs 0.32.0 is installed here and lists `RP2040` and
  `STM32G0B1RE`.
- That its process exit code follows the result: not verified.
- OpenOCD and a UART are the fallback route. Not looked into.

## What size of Roc program fits

- Measured: 155 arm32 Linux test programs, built by the dev backend. They
  include the Linux test host and musl.
  - Flash needed (code and data): 308 KB to 637 KB.
  - RAM needed (data and zeroed memory, before stack and heap): 250 KB
    to 445 KB.
- Those programs would fit the Pico's flash. They would not fit its RAM
  with a stack and heap, and they fit nothing on the G0B1RE's 144 KB.
- So a small bare-metal test host comes first. How small it can be is not
  known: Thumb code size and the host's share are not measured.
- Limits to plan for, one test program at a time:
  - qemu `microbit`, default: 256 KB flash, 16 KB RAM.
  - NUCLEO-G0B1RE: 512 KB flash, 144 KB RAM.
  - Pico: 2 MB flash, 264 KB RAM.
- The eval corpus must be split into many small programs, or run a few
  cases per program.

## Boards in CI

- **Own rig:** a self-hosted runner with boards on USB. TinyUSB does this
  for its pull requests, with an RP2040-based probe among others [29].
  - Benefit: real hardware on each change.
  - Cost: a machine to keep running. GitHub warns against self-hosted
    runners on public repositories, because a pull request can run code
    on them [30].
- **Wokwi CI:** a cloud simulator, not real hardware. It has a free
  tier [31]. It adds nothing over qemu here.
- **Hosted service with real Cortex-M0 boards:** none found.
- Recommendation: qemu and the scan in CI; the boards by hand before a
  release or a big change to the code generator.

## The static scan

- `llvm-objdump` or `llvm-mc` with the triple `thumbv6m-none-eabi` marks
  anything outside ARMv6-M as unknown.
- Tried with `llvm-mc` 22.1.8 on raw bytes: it rejects `CBZ`, `IT` and
  `UDIV` for `thumbv6m`, and accepts them for `thumbv7m`.
- Constants inside code can look like bad instructions. Use the `$t` and
  `$d` mapping symbols to skip them. The arm32 scan met the same problem.
- For the reach beyond Cortex-M, also flag `DMB`, `DSB`, `ISB`, `MRS`,
  `MSR` and `CPS` in Roc's own code. They belong in the platform.

## Sources (all read 2026-12-21)

Arm's documentation site refused automated reads for some manuals, so [1]
and [3] were read from copies of Arm's PDFs.

- [1] ARMv6-M manual, DDI 0419C (university copy):
  <https://wordpress-courses2527.wolfware.ncsu.edu/ece-460560-fall-2025-emb-sys-arch/wp-content/uploads/sites/27/2020/01/DDI0419C_arm_architecture_v6m_reference_manual.pdf>
- [2] Arm, Introduction to the Armv8-M Architecture:
  <https://documentation-service.arm.com/static/64b7f5c638511951cb79fc45>
- [3] ARMv7-A and ARMv7-R manual, DDI 0406C.d (archived copy):
  <https://web.archive.org/web/2023/https://documentation-service.arm.com/static/5f8daeb7f86e16515cdb8c4e>
- [4] Arm Cortex-A comparison table:
  <https://documentation-service.arm.com/static/6480a98316f0f201aa6b949d>
- [5] Cortex-A510 manual, r1p2:
  <https://documentation-service.arm.com/static/62bb3e4bb334256d9ea8d26f>
- [6] ARM manual for ARMv4 to ARMv6, DDI 0100I (university copy):
  <https://www.scs.stanford.edu/~zyedidia/docs/arm/armv6.pdf>
- [7] Cortex-R82: <https://www.arm.com/products/silicon-ip-cpu/cortex-r/cortex-r82>
- [8] Arm procedure call standard:
  <https://github.com/ARM-software/abi-aa/blob/main/aapcs32/aapcs32.rst>
- [9] Arm semihosting:
  <https://github.com/ARM-software/abi-aa/blob/main/semihosting/semihosting.rst>
- [10] qemu 11.2.0, all of `hw/arm/*.c`, and its nRF page:
  <https://gitlab.com/qemu-project/qemu/-/tree/v11.2.0/hw/arm>,
  <https://www.qemu.org/docs/master/system/arm/nrf.html>
- [11] qemu `target/arm/tcg/translate.c` at 8.2.2, 10.1.0, 10.2.0,
  11.0.0, 11.1.0 and 11.2.0:
  <https://gitlab.com/qemu-project/qemu/-/blob/v11.2.0/target/arm/tcg/translate.c>
- [12] qemu `target/arm/cpu.c`, `target/arm/tcg/hflags.c` and
  `linux-user/arm/cpu_loop.c`, same place.
- [13] RP2040 patches for qemu:
  <https://patchew.org/QEMU/20260705220320.90395-1-gilles.grimaud@univ-lille.fr/>
- [14] Renode chips and CPU model:
  <https://github.com/renode/renode/tree/master/platforms/cpus>,
  <https://github.com/antmicro/tlib/blob/master/arch/arm/helper.c>
- [15] rp2040js: <https://github.com/wokwi/rp2040js>
- [16] Arm Virtual Hardware model list:
  <https://arm-software.github.io/AVH/main/simulation/html/index.html>
- [17] RP2040 datasheet:
  <https://datasheets.raspberrypi.com/rp2040/rp2040-datasheet.pdf>
- [18] Pico datasheet:
  <https://datasheets.raspberrypi.com/pico/pico-datasheet.pdf>
- [19] Pico at Adafruit: <https://www.adafruit.com/product/4864>
- [20] Debug Probe at Adafruit: <https://www.adafruit.com/product/5699>
- [21] Raspberry Pi microcontroller presentation, March 2025 (2028):
  <https://www.raspberrypi.com/app/uploads/2025/03/Industrial-Customer-Presentation_Microcontrollers.pdf>.
  The 2036 date is from a search result for its longevity document.
- [22] RP2350 datasheet:
  <https://datasheets.raspberrypi.com/rp2350/rp2350-datasheet.pdf>
- [23] Pico 2 at Adafruit: <https://www.adafruit.com/product/6006>
- [24] STM32G0B1 datasheet:
  <https://www.st.com/resource/en/datasheet/stm32g0b1re.pdf>
- [25] Nucleo-64 manual, UM2324:
  <https://www.st.com/resource/en/user_manual/um2324-stm32-nucleo64-boards-mb1360-stmicroelectronics.pdf>
- [26] ST shop (currency not shown in what was read):
  <https://estore.st.com/en/nucleo-g0b1re-cpn.html>,
  <https://estore.st.com/en/nucleo-g071rb-cpn.html>
- [27] micro:bit v1.5 hardware:
  <https://tech.microbit.org/hardware/1-5-revision/>
- [28] probe-rs 0.32.0, chip list and semihosting:
  <https://github.com/probe-rs/probe-rs/tree/v0.32.0/probe-rs>
- [29] TinyUSB rig:
  <https://github.com/hathach/tinyusb/blob/master/docs/reference/hardware-in-the-loop.md>
- [30] GitHub on self-hosted runners:
  <https://docs.github.com/en/actions/reference/security/secure-use>
- [31] Wokwi CI: <https://docs.wokwi.com/wokwi-ci/getting-started>
