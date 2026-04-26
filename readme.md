# MT7902 Arch Linux Driver Fix

![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?style=flat&logo=arch-linux&logoColor=white)
![Kernel](https://img.shields.io/badge/Kernel-6.19.14--zen-orange)
![Status](https://img.shields.io/badge/WiFi-Working-brightgreen)

This repository documents a real-world troubleshooting case involving the **MediaTek MT7902 WiFi adapter** on an ASUS VivoBook running Arch Linux, and its resolution **without hardware replacement**.

---

## How to Navigate This Repository

- Start with the **Overview** and **Issue Identified** sections
- Follow the **Troubleshooting Process** step by step
- Check the **Solution** section for the full fix
- Use the `logs/`, `evidence/`, and `scripts/` folders for validation.

-----

## Overview

| Field | Details |
|---|---|
| Device | ASUS VivoBook |
| OS | Arch Linux |
| Kernel | 6.19.14-zen1-1-zen |
| WiFi adapter | MediaTek MT7902 802.11ax PCIe (Filogic 310) |
| Desktop | KDE Plasma |

The objective was to install Arch Linux as the primary OS and achieve full wireless connectivity without replacing hardware.

---

## Issue Identified

After completing the Arch Linux installation:

- No WiFi interface was visible (`ip link` showed only `lo`)
- `nmcli device status` showed no wireless device
- `modprobe mt7921e` returned `Invalid argument`
- The system had no internet access without USB tethering

**Impact:**
- No wireless connectivity
- Unable to install packages without USB tethering from a phone
- System not fully usable for development

---

## Root Cause

The MediaTek MT7902 driver requires a kernel header (`airoha_offload.h`) that is **not included** in Arch Linux's `linux-headers` or `linux-zen-headers` packages.

Without this header, the driver compiles incorrectly and fails to load — returning `Invalid argument` on `modprobe`.

```bash
# Confirming the hardware was detected but no driver was loaded
lspci | grep -i network
# Output: Network controller: MEDIATEK Corp. MT7902 802.11ax PCIe Wireless Network Adapter [Filogic 310]

modprobe mt7921e
# Output: modprobe: ERROR: could not insert 'mt7921e': Invalid argument
```

---

## Troubleshooting Process

### 1. Hardware verification

```bash
lspci | grep -i network
ip link
nmcli device status
```

Result: hardware detected, no kernel driver bound, no wireless interface.

### 2. Failed attempts

The following approaches were tried without success:

- `sudo pacman -S linux-firmware linux-firmware-mediatek`
- `sudo modprobe mt7921e`, `mt7921`, `mt7902`
- Installing `linux-zen` kernel
- Community driver `abdullaabdullazade/mt7902_driver` — compiled but `modprobe` returned `Invalid argument`
- Manually setting `disable_aspm=1` via `/etc/modprobe.d/`

All failed due to the same root cause: the missing `airoha_offload.h` header.

### 3. Identifying the missing header

After inspecting compile errors and cross-referencing with upstream kernel source, the missing header was identified:

```
include/linux/soc/airoha/airoha_offload.h
```

This header exists in the upstream Linux kernel stable tree but is not shipped with Arch's headers package for this kernel version.

---

## Solution

### Step 1 — Install build dependencies

```bash
sudo pacman -S base-devel linux-headers git curl zstd bc
```

### Step 2 — Clone the driver repository

```bash
git clone --depth 1 https://github.com/OnlineLearningTutorials/mt7902_temp
cd mt7902_temp
```

### Step 3 — Inject the missing kernel header

This is the key step. Fetch the missing header directly from the upstream kernel tree:

```bash
sudo mkdir -p /usr/src/linux-headers-$(uname -r)/include/linux/soc/airoha

curl -sL "https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/include/linux/soc/airoha/airoha_offload.h?h=v6.19" \
  | sudo tee /usr/src/linux-headers-$(uname -r)/include/linux/soc/airoha/airoha_offload.h > /dev/null
```

### Step 4 — Run the fix script

```bash
sudo bash fix_my_wifi.sh
```

### Step 5 — Compress compiled modules (Arch uses .zst format)

```bash
cd latest
zstd -f --rm *.ko
cd mt7921
zstd -f --rm *.ko
cd ../..
```

### Step 6 — Move modules and firmware to system directories

```bash
sudo cp latest/*.ko.zst /usr/lib/modules/$(uname -r)/kernel/drivers/net/wireless/mediatek/mt76/

sudo cp latest/mt7921/*.ko.zst /usr/lib/modules/$(uname -r)/kernel/drivers/net/wireless/mediatek/mt76/mt7921/

sudo cp -r mt7902_firmware/latest/* /usr/lib/firmware/mediatek/

sudo depmod -a
```

### Step 7 — Reload kernel modules

```bash
sudo rmmod mt7921e mt7921_common mt792x_lib mt76_connac_lib mt76 2>/dev/null
sudo modprobe mt7921e
```

### Step 8 — Verify

```bash
ip link
nmcli device status
```

A `wl...` wireless interface should now appear and WiFi networks should be visible.

---

## Final Outcome

- Arch Linux fully operational
- MT7902 WiFi working natively — **no hardware replacement required**
- KDE Plasma desktop running correctly
- Full internet connectivity via WiFi

---

## Key Skills Demonstrated

- Arch Linux installation from scratch
- Linux kernel module compilation and loading
- Driver-level diagnostics and root cause analysis
- Kernel header injection from upstream source
- Network troubleshooting (hardware, driver, and connectivity layers)
- Structured technical documentation

---

## Notes

- Tested on kernel `6.19.14-zen1-1-zen`. Should work on similar versions.
- You may need to redo steps 3–7 after a kernel update.
- Official MediaTek patches for MT7902 are in progress (submitted to kernel mailing list, early 2026). Native support should arrive eventually.

---

## References

- [mt7902_temp driver repo](https://github.com/OnlineLearningTutorials/mt7902_temp)
- [Kernel mailing list — MT7902 patches](https://lore.kernel.org/linux-wireless/?q=mt7902)
- [MediaTek MT7902 upstream patch series](https://lore.kernel.org/linux-wireless/20250721011614-tmguy3333@gmail.com/)

---

*Full day of troubleshooting. No hardware replaced. WiFi working. Worth it.* 🎉