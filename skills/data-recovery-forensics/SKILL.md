---
name: data-recovery-forensics
description: Safe read-only disk imaging with ddrescue, SMART health checks, partition/file recovery with testdisk/photorec, and GRUB rescue.
---

# Data Recovery & Field Forensics

## 1. Golden Rule: Work Read-Only First
Never run `fsck` or write to a failing drive before imaging it if the data is critical.
```bash
# Identify disks without mounting
lsblk -f
sudo fdisk -l

# Check SMART health & bad sectors
sudo smartctl -a /dev/sdX
```

## 2. Two-Pass Disk Imaging with `ddrescue`
```bash
# Pass 1: Fast copy of healthy sectors (skipping bad areas)
sudo ddrescue -f -n /dev/sdX /mnt/recovery/disk.img /mnt/recovery/disk.log

# Pass 2: Retry bad sectors 3 times in reverse
sudo ddrescue -d -f -r3 -R /dev/sdX /mnt/recovery/disk.img /mnt/recovery/disk.log
```

## 3. Partition & Deleted File Recovery
```bash
# Recover lost partition tables / boot sectors (works on disk or .img)
sudo testdisk /mnt/recovery/disk.img

# Carve deleted files by signature (output to a DIFFERENT drive!)
sudo photorec /mnt/recovery/disk.img
```

## 4. Filesystem Repair (Only After Backup)
```bash
# ext4 dry-run check first (-n), then repair
sudo fsck.ext4 -n /dev/sdX1
sudo fsck.ext4 -p /dev/sdX1

# NTFS basic fix (Linux)
sudo ntfsfix -n /dev/sdX1
```

## 5. Debian / Revenant GRUB Bootloader Rescue (Live Chroot)
```bash
sudo mount /dev/sdX2 /mnt
sudo mount /dev/sdX1 /mnt/boot/efi   # Only if UEFI
for d in dev proc sys run; do sudo mount --bind /$d /mnt/$d; done
sudo chroot /mnt grub-install /dev/sdX
sudo chroot /mnt update-grub
```
