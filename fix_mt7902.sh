#!/bin/bash

# MT7902 WiFi Driver Fix for Arch Linux
# Tested on: ASUS VivoBook, kernel 6.19.14-zen1-1-zen
# GitHub: https://github.com/yourusername/mt7902-arch-linux-driver-fix

set -e

echo "======================================"
echo " MT7902 WiFi Driver Fix — Arch Linux"
echo "======================================"
echo ""

KERNEL=$(uname -r)
HEADER_DIR="/usr/src/linux-headers-${KERNEL}/include/linux/soc/airoha"
HEADER_URL="https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/include/linux/soc/airoha/airoha_offload.h?h=v6.19"

echo "[1/7] Installing build dependencies..."
sudo pacman -S --needed base-devel linux-headers git curl zstd bc

echo "[2/7] Cloning driver repository..."
git clone --depth 1 https://github.com/OnlineLearningTutorials/mt7902_temp
cd mt7902_temp

echo "[3/7] Injecting missing kernel header..."
sudo mkdir -p "$HEADER_DIR"
curl -sL "$HEADER_URL" | sudo tee "${HEADER_DIR}/airoha_offload.h" > /dev/null
echo "Header injected at: ${HEADER_DIR}/airoha_offload.h"

echo "[4/7] Running fix script..."
sudo bash fix_my_wifi.sh

echo "[5/7] Compressing modules (.zst format for Arch)..."
cd latest
zstd -f --rm *.ko
cd mt7921
zstd -f --rm *.ko
cd ../..

echo "[6/7] Deploying modules and firmware..."
sudo cp latest/*.ko.zst /usr/lib/modules/${KERNEL}/kernel/drivers/net/wireless/mediatek/mt76/
sudo cp latest/mt7921/*.ko.zst /usr/lib/modules/${KERNEL}/kernel/drivers/net/wireless/mediatek/mt76/mt7921/
sudo cp -r mt7902_firmware/latest/* /usr/lib/firmware/mediatek/
sudo depmod -a

echo "[7/7] Reloading kernel modules..."
sudo rmmod mt7921e mt7921_common mt792x_lib mt76_connac_lib mt76 2>/dev/null || true
sudo modprobe mt7921e

echo ""
echo "======================================"
echo " Done! Verifying..."
echo "======================================"
ip link | grep -i wl && echo "Wireless interface detected!" || echo "No wireless interface found — check dmesg for errors"