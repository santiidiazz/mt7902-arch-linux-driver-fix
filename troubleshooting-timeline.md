# Troubleshooting Timeline

## Phase 1 — Hardware identification

```bash
lspci | grep -i network
# Network controller: MEDIATEK Corp. MT7902 802.11ax PCIe Wireless Network Adapter [Filogic 310]

ip link
# Only lo (loopback) interface present — no wireless interface

nmcli device status
# DEVICE  TYPE      STATE      CONNECTION
# lo      loopback  connected  lo
# No wireless device detected
```

## Phase 2 — Failed standard approaches

```bash
# Attempt 1: Installing firmware packages
sudo pacman -S linux-firmware
sudo pacman -S linux-firmware-mediatek
# Result: installed but no effect

# Attempt 2: Loading kernel modules manually
sudo modprobe mt7921e
# modprobe: ERROR: could not insert 'mt7921e': Invalid argument

sudo modprobe mt7921
# modprobe: ERROR: could not insert 'mt7921': Invalid argument

sudo modprobe mt7902
# modprobe: FATAL: Module mt7902 not found

# Attempt 3: Installing linux-zen kernel
sudo pacman -S linux-zen linux-zen-headers
sudo grub-mkconfig -o /boot/grub/grub.cfg
# Result: no change, same errors

# Attempt 4: Community driver (abdullaabdullazade/mt7902_driver)
# Downloaded via USB pendrive (GitHub blocked by mobile carrier)
sudo bash install.sh --wifi
# Driver compiled but modprobe still returned Invalid argument
# Laptop rebooted unexpectedly (kernel panic)

# Attempt 5: Disable ASPM
echo "options mt7902 disable_aspm=1" | sudo tee /etc/modprobe.d/mt7902.conf
# Result: no effect
```

## Phase 3 — Root cause identified

Missing kernel header: `include/linux/soc/airoha/airoha_offload.h`

This header exists in the upstream Linux stable tree but is not shipped
with Arch Linux headers package for kernel 6.19.14-zen1-1-zen.

## Phase 4 — Successful fix

```bash
sudo pacman -S base-devel linux-headers git curl zstd bc

git clone --depth 1 https://github.com/OnlineLearningTutorials/mt7902_temp
cd mt7902_temp

sudo mkdir -p /usr/src/linux-headers-$(uname -r)/include/linux/soc/airoha
curl -sL "https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/include/linux/soc/airoha/airoha_offload.h?h=v6.19" \
  | sudo tee /usr/src/linux-headers-$(uname -r)/include/linux/soc/airoha/airoha_offload.h > /dev/null

sudo bash fix_my_wifi.sh

cd latest && zstd -f --rm *.ko
cd mt7921 && zstd -f --rm *.ko
cd ../..

sudo cp latest/*.ko.zst /usr/lib/modules/$(uname -r)/kernel/drivers/net/wireless/mediatek/mt76/
sudo cp latest/mt7921/*.ko.zst /usr/lib/modules/$(uname -r)/kernel/drivers/net/wireless/mediatek/mt76/mt7921/
sudo cp -r mt7902_firmware/latest/* /usr/lib/firmware/mediatek/
sudo depmod -a

sudo rmmod mt7921e mt7921_common mt792x_lib mt76_connac_lib mt76 2>/dev/null
sudo modprobe mt7921e

ip link
nmcli device status
# wlo1 wireless interface present — WiFi working
```