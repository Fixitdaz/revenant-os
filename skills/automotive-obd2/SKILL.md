---
name: automotive-obd2
description: Automotive OBD-II DTC diagnostics, ELM327 serial commands, Linux SocketCAN (can-utils), and 12V electrical test ranges.
---

# Automotive OBD-II & CAN Bus Field Diagnostics

## 1. OBD-II Diagnostic Trouble Code (DTC) Structure
- **P0xxx / P2xxx / P3xxx**: Generic Powertrain (engine, transmission, emissions)
- **P1xxx**: Manufacturer-specific Powertrain
- **B0xxx / B1xxx**: Body (airbags, HVAC, lighting, BCM)
- **C0xxx / C1xxx**: Chassis (ABS, traction control, steering)
- **U0xxx / U1xxx**: Network / CAN bus communication faults (often caused by low 12V battery, corroded grounds, or 120-ohm termination failure)

## 2. ELM327 USB / Bluetooth Serial Commands (`/dev/ttyUSB0`, `/dev/rfcomm0`, 38400 or 115200 baud)
```text
ATZ      # Reset adapter
ATE0     # Echo off
ATL0     # Linefeeds off
ATSP0    # Auto-detect vehicle protocol
ATRV     # Read battery voltage
0100     # Supported PIDs (01-20)
010C     # Engine RPM ((A*256)+B)/4
010D     # Vehicle Speed (km/h)
0105     # Coolant Temp (A - 40 °C)
010F     # Intake Air Temp (A - 40 °C)
0111     # Throttle Position (A * 100 / 255 %)
03       # Read stored DTCs
04       # Clear DTCs & MIL (confirm repair first!)
07       # Read pending DTCs
```

## 3. Linux SocketCAN (`can-utils`)
```bash
# Bring up CAN interface at 500 kbps (standard OBD-II HS-CAN)
sudo ip link set can0 up type can bitrate 500000

# Sniff live CAN frames
candump can0
candump -L can0 > can_capture.log

# Send standard OBD-II Mode 01 PID 0C (RPM) request
cansend can0 7DF#02010C0000000000
```

## 4. 12V Electrical & Sensor Quick Reference
- **Battery Static (Engine Off)**: `12.6V` = 100%, `12.2V` = 50%, `<12.0V` = discharged/faulty (causes false `U0xxx` CAN codes).
- **Alternator Charging (Engine Running)**: `13.8V – 14.4V` normal; `<13.2V` = undercharging; `>14.8V` = overcharging regulator fault.
- **CAN High / CAN Low Resistance (Battery Disconnected)**: `~60 Ω` across pins 6 & 14 (two `120 Ω` terminators in parallel). `120 Ω` = open bus / missing terminator.
- **Typical 5V Reference Sensors (MAP, TPS, APP)**: `5.0V ± 0.1V` reference, `<0.1V` ground drop to battery negative.
