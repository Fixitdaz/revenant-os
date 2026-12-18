---
name: amateur-radio-ham
description: UK Ofcom / ITU Region 1 amateur radio band plans, antenna formulas, digital calling frequencies, Q-codes, and Linux Ham CLI tools (hamlib, wsjtx, fldigi, direwolf, rtl-sdr, gpsd/chrony).
---

# Amateur Radio / Ham Field Operator Reference (UK Ofcom / ITU Region 1)

## 1. UK Ofcom / ITU Region 1 Band Plan & Calling Frequencies
| Band | Allocation (UK Full) | Key Calling / Digital Frequencies (MHz) |
| :--- | :--- | :--- |
| **160m** | `1.810 – 2.000 MHz` | FT8: `1.840`, CW: `1.832`, SSB: `1.860` |
| **80m** | `3.500 – 3.800 MHz` | FT8: `3.573`, JS8: `3.578`, CW: `3.560`, SSB: `3.760` |
| **60m** | `5.2585 – 5.4065 MHz` (UK channelized) | FT8: `5.357`, USB: `5.3985` |
| **40m** | `7.000 – 7.200 MHz` | FT8: `7.074`, FT4: `7.0475`, JS8: `7.078`, WSPR: `7.0386`, QRP CW: `7.030`, SSB: `7.090 / 7.160` |
| **30m** | `10.100 – 10.150 MHz` (CW/Data only) | FT8: `10.136`, JS8: `10.130`, WSPR: `10.1387` |
| **20m** | `14.000 – 14.350 MHz` | FT8: `14.074`, FT4: `14.080`, JS8: `14.078`, PSK31: `14.070`, QRP CW: `14.060`, SSB: `14.285 / 14.300` |
| **17m** | `18.068 – 18.168 MHz` | FT8: `18.100`, JS8: `18.104`, SSB: `18.130` |
| **15m** | `21.000 – 21.450 MHz` | FT8: `21.074`, JS8: `21.078`, SSB: `21.285` |
| **12m** | `24.890 – 24.990 MHz` | FT8: `24.915`, SSB: `24.950` |
| **10m** | `28.000 – 29.700 MHz` | FT8: `28.074`, JS8: `28.078`, SSB: `28.400`, FM Simplex: `29.600` |
| **6m** | `50.000 – 52.000 MHz` | FT8: `50.313`, SSB: `50.150`, FM: `51.510` |
| **4m** | `70.000 – 70.500 MHz` (UK/Region 1) | FT8: `70.154`, SSB: `70.200`, FM: `70.450` |
| **2m** | `144.000 – 146.000 MHz` | FT8: `144.174`, SSB: `144.300`, APRS: `144.800`, FM Calling: `145.500`, SOTA/Simplex: `145.525–145.575` |
| **70cm** | `430.000 – 440.000 MHz` | FT8: `432.174`, SSB: `432.200`, FM Calling: `433.500`, APRS: `432.500` |

## 2. Portable Antenna Formulas & SWR Troubleshooting
- **Half-Wave Dipole Total Length**: `L_meters = 142.5 / f_MHz` (`L_feet = 468 / f_MHz`), each leg `= L / 2`.
- **Quarter-Wave Vertical / Ground Plane**: `L_meters = 71.25 / f_MHz` (`L_feet = 234 / f_MHz`), with 3–4 radials `≈ 71.25 / f_MHz` (or elevated tuned counterpoise).
- **End-Fed Half-Wave (EFHW)**: `L_meters = 142.5 / f_MHz` fed via **49:1 unun** (high impedance `~2450 Ω -> 50 Ω`).
- **Baluns / Ununs**:
  - `1:1` current choke balun: coaxial common-mode RFI suppression & balanced dipoles.
  - `4:1` balun/unun: off-center-fed dipoles (OCFD) or ladder-line transitions.
  - `9:1` unun: non-resonant random-wire portable antennas (requires ATU; avoid `1/2 λ` multiples).
- **SWR Rule of Thumb**:
  - Resonant frequency **too low** → wire is **too long** (trim/fold ends).
  - Resonant frequency **too high** → wire is **too short** (lengthen).
  - `SWR < 1.5:1` ideal, `< 2.0:1` safe for most transceivers without ATU.

## 3. Common Q-Codes & Phonetics
- **QTH**: Location / Grid square | **QSY**: Change frequency | **QRP**: Low power (`<= 5W` CW/Data, `<= 10W` SSB) | **QRO**: High power
- **QRM**: Man-made interference | **QRN**: Atmospheric static/noise | **QSB**: Signal fading | **QRZ?**: Who is calling me? | **QSL**: Confirm receipt
- **NATO Phonetics**: Alpha Bravo Charlie Delta Echo Foxtrot Golf Hotel India Juliet Kilo Lima Mike November Oscar Papa Quebec Romeo Sierra Tango Uniform Victor Whiskey X-ray Yankee Zulu

## 4. Linux Ham Radio CLI Tools (Toughbook Field Stack)
```bash
# 1. Hamlib CAT rig control (replace 1035 with your rig model from `rigctl -l`)
rigctl -l | grep -iE "yaesu|icom|kenwood|xiegu|elecraft"
rigctl -m 1035 -r /dev/ttyUSB0 -s 38400 f          # Read VFO frequency
rigctl -m 1035 -r /dev/ttyUSB0 -s 38400 m          # Read mode & passband

# 2. FT8 / WSJT-X clock sync (must be within +/- 1.5s!)
chronyc tracking
timedatectl status
gpspipe -w -n 5                                    # Verify GPS NMEA/PPS fix

# 3. Direwolf APRS TNC (144.800 MHz UK/EU)
direwolf -t 0

# 4. RTL-SDR spectrum & 433 MHz sensor decode
rtl_test -t
rtl_433 -f 433.92M
```
