# Robinhood Kernel

Custom kernel for **POCO X6 Pro / Redmi K70E (`duchamp`)**.

By **@dv_Achraf** (Telegram).

| | |
|---|---|
| Version | **v1.0** |
| Linux | **6.1.138** |
| Root | KernelSU-Next |
| Android | 15 / 16 (HyperOS, AOSP and ports) |

## Features

- Based on the stock HyperOS kernel (6.1.138)
- ColorOS ports support
- Power profile: less heat, better battery
- ADIOS I/O scheduler
- BBR network
- Baseband-guard: protects critical partitions from root apps
- KernelSU-Next built in, with SuSFS support
- Flash with Kernel Flasher or recovery
- Kernel name: `6.1.138-Robinhood-v1.0`

## Robinhood Control

Bypass charging module for KernelSU / Magisk:

- Manual on/off
- Auto in games
- Charge limit (default 80%)
- Low battery guard
- WebUI in KernelSU Manager

## Robinhood Performance

Performance mode module for KernelSU / Magisk:

- Off / Auto in games / On
- Adjustable CPU minimum speed (the maximum is not changed)
- Heat guard
- WebUI in KernelSU Manager

## Download

See **Releases**.

## Flash

1. Bootloader unlocked. **Keep your stock `boot.img`** (same ROM version) on a PC.
2. Flash the zip with **Kernel Flasher** or a custom recovery.
3. If it does not boot: `fastboot flash boot boot.img`.

Only for duchamp.

## License

GPL-2.0, same as the Linux kernel.
