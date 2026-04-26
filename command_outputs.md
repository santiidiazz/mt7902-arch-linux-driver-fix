# Evidence — Command Outputs

## Hardware detection (lspci)

```
Network controller: MEDIATEK Corp. MT7902 802.11ax PCIe Wireless Network Adapter [Filogic 310]
```

## Before fix — no wireless interface

```
$ ip link
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue state UNKNOWN
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00

$ nmcli device status
DEVICE  TYPE      STATE                  CONNECTION
lo      loopback  connected (externally) lo
```

## modprobe failure before fix

```
$ sudo modprobe mt7921e
modprobe: ERROR: could not insert 'mt7921e': Invalid argument

$ sudo modprobe -v mt7921e
insmod /lib/modules/6.19.14-zen1-1-zen/updates/dkms/mt7902.ko.zst disable_aspm=1
modprobe: ERROR: could not insert 'mt7921e': Invalid argument
```

## Missing header confirmed

```
/usr/src/linux-headers-6.19.14-zen1-1-zen/include/linux/soc/airoha/
# Directory did not exist before fix
```

## After fix — wireless interface present

```
$ ip link
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 ...
2: wlo1: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 ...

$ nmcli device status
DEVICE  TYPE      STATE      CONNECTION
wlo1    wifi      connected  MyHomeNetwork
lo      loopback  connected  lo
```

## Kernel module loaded successfully

```
$ lsmod | grep mt79
mt7921e          ...
mt7921_common    ...
mt792x_lib       ...
mt76_connac_lib  ...
mt76             ...
```