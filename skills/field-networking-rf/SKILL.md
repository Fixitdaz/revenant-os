---
name: field-networking-rf
description: Field Wi-Fi, WWAN/LTE modem diagnostics, USB-serial console connections, tcpdump filters, and GPS troubleshooting.
---

# Field Networking, Serial & RF Diagnostics

## 1. Wi-Fi & Interface Status (`nmcli`, `ip`)
```bash
ip -brief addr
ip route show default
nmcli device status
nmcli -f IN-USE,SSID,BSSID,CHAN,SIGNAL,SECURITY device wifi list
nmcli radio all
```

## 2. WWAN / 4G LTE Modems (`mmcli`)
```bash
mmcli -L                  # List detected modems
mmcli -m 0                # Signal, operator, SIM & bearer state
mmcli -m 0 --simple-status
```

## 3. USB-Serial Consoles (`minicom`, `picocom`, `screen`)
```bash
# Find attached USB-serial / TTL / OBD adapters
ls -l /dev/ttyUSB* /dev/ttyACM* 2>/dev/null
dmesg | grep -iE "tty|ftdi|ch341|cp210|pl2303" | tail -n 20

# Connect (common baud rates: 9600, 38400, 115200)
picocom -b 115200 /dev/ttyUSB0        # Exit: Ctrl+A, Ctrl+X
screen /dev/ttyUSB0 115200            # Exit: Ctrl+A, K, Y
```

## 4. Packet Capture (`tcpdump`)
```bash
# Quick DHCP / DNS / ARP check
sudo tcpdump -i any -n "port 53 or port 67 or port 68 or arp" -c 30

# Capture specific host to pcap
sudo tcpdump -i eth0 -n host 192.168.1.1 -w /tmp/capture.pcap
```

## 5. GPS / GNSS (`gpsd`)
```bash
sudo systemctl status gpsd
gpspipe -w -n 5           # Raw JSON fix check
cgps -s                   # Terminal satellite view
```
