# Toughbook CF-52 Hardware Optimization

## Panasonic Hotkeys & Battery Diagnostics
- Driver: `panasonic-laptop`
- Battery charge limits, brightness keys, and thermal fan profiles are managed natively by the ACPI subsystem.
- Inspect battery health:
  ```bash
  upower -i /org/freedesktop/UPower/devices/battery_BAT1
  ```

## Legacy Graphics Acceleration
- Video driver: `xserver-xorg-video-intel`
- Mesa 3D DRI acceleration is enabled by default.
- Verify DRI status:
  ```bash
  glxinfo | grep "direct rendering"
  ```

## Power Management (TLP)
- TLP automatically switches between AC power profiles and battery saver profiles.
- Check current power profile:
  ```bash
  sudo tlp-stat -s
  ```

## Bluetooth (CF-52 Built-In Adapter)
- The Panasonic Toughbook CF-52 built-in adapter (Alps UGTZ4 / CSR) is **Bluetooth 2.1 Classic only** (no Bluetooth Low Energy / BLE).
- `blueman` and `bluez` work and scan for classic devices, but modern BLE earbuds, phones, and sensors will mostly not pair, and BlueZ may log `vcp`/`mcp`/`bap` plugin errors at boot due to hardware age.
- Use a USB Bluetooth 5.x dongle if you need modern BLE audio or peripherals.

## Firewall (UFW)
- Revenant OS enables a strict default firewall:
  - **Incoming**: Denied
  - **Outgoing**: Allowed
  - **SSH**: Disabled by default on new installs; rate-limited (`ufw limit 22/tcp`) with key-only login when enabled
- Check status:
  ```bash
  sudo ufw status verbose
  ```
