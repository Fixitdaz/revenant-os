#!/bin/bash
set -e

if [ "$EUID" -ne 0 ]; then
  echo "Please run as root"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="/var/tmp/toughbook_rebuild_1_2"
PATCH_ROOT="/var/tmp/patch_root_1_2"
ISO_SOURCE="$SCRIPT_DIR/revenant_os_toughbook_v15_5.iso"
ISO_TARGET="$SCRIPT_DIR/revenant_os_1.2_build22.1.iso"
ISO_ALIAS="$SCRIPT_DIR/revenant_os_latest.iso"
CACHE_DIR="/var/tmp/revenant_cache"

echo "[*] Cleaning up previous mounts and temporary directories..."
umount /mnt/iso 2>/dev/null || true
umount "$PATCH_ROOT/proc" 2>/dev/null || true
umount "$PATCH_ROOT/sys" 2>/dev/null || true
umount "$PATCH_ROOT/dev/pts" 2>/dev/null || true
umount "$PATCH_ROOT/dev" 2>/dev/null || true
rm -rf "$WORKSPACE_DIR" "$PATCH_ROOT"
mkdir -p "$CACHE_DIR"

echo "[*] Mounting source ISO..."
mkdir -p /mnt/iso
mount -o loop,ro "$ISO_SOURCE" /mnt/iso

echo "[*] Unpacking SquashFS root..."
unsquashfs -d "$PATCH_ROOT" /mnt/iso/live/filesystem.squashfs

echo "[*] Setting up ISO base image tree..."
mkdir -p "$WORKSPACE_DIR/image/live" "$WORKSPACE_DIR/image/boot/grub"
cp /mnt/iso/live/vmlinuz "$WORKSPACE_DIR/image/live/vmlinuz"
cp /mnt/iso/live/initrd.img "$WORKSPACE_DIR/image/live/initrd.img"
if [ -f "$SCRIPT_DIR/revenant_bootsplash.png" ]; then
  cp "$SCRIPT_DIR/revenant_bootsplash.png" "$WORKSPACE_DIR/image/boot/grub/splash.png"
elif [ -f /mnt/iso/boot/grub/splash.png ]; then
  cp /mnt/iso/boot/grub/splash.png "$WORKSPACE_DIR/image/boot/grub/splash.png"
fi

echo "[*] Unmounting source V15.1 ISO..."
umount /mnt/iso

echo "[*] Installing Toughbook hardware support, Bitwarden, and extra utilities..."
mount --bind /proc "$PATCH_ROOT/proc"
mount --bind /sys "$PATCH_ROOT/sys"
mount --bind /dev "$PATCH_ROOT/dev"
mount --bind /dev/pts "$PATCH_ROOT/dev/pts"
cp /etc/resolv.conf "$PATCH_ROOT/etc/resolv.conf"

export DEBIAN_FRONTEND=noninteractive
rm -f "$PATCH_ROOT/var/lib/apt/lists/lock" "$PATCH_ROOT/var/cache/apt/archives/lock" "$PATCH_ROOT/var/lib/dpkg/lock*" 2>/dev/null || true

chroot "$PATCH_ROOT" apt-get update
chroot "$PATCH_ROOT" apt-get install -y --no-install-recommends \
  brightnessctl \
  xinput-calibrator \
  libasound2 \
  alsa-utils \
  wmctrl \
  xdotool \
  xclip \
  libnss3 \
  libatk1.0-0 \
  libatk-bridge2.0-0 \
  libcups2 \
  libdrm2 \
  libgtk-3-0 \
  libgbm1 \
  lightdm-gtk-greeter \
  i3 \
  i3status \
  dmenu \
  feh \
  ufw \
  minisign \
  python3-prompt-toolkit \
  poppler-utils

# Install Bitwarden Desktop deb
if [ -f "$CACHE_DIR/Bitwarden-amd64.deb" ]; then
  cp "$CACHE_DIR/Bitwarden-amd64.deb" "$PATCH_ROOT/tmp/Bitwarden-amd64.deb"
  chroot "$PATCH_ROOT" dpkg -i /tmp/Bitwarden-amd64.deb || chroot "$PATCH_ROOT" apt-get install -f -y
  rm -f "$PATCH_ROOT/tmp/Bitwarden-amd64.deb"
fi

# Install Bitwarden CLI (bw)
if [ -f "$CACHE_DIR/bw" ]; then
  cp "$CACHE_DIR/bw" "$PATCH_ROOT/usr/local/bin/bw"
  chmod +x "$PATCH_ROOT/usr/local/bin/bw"
fi

# Enable Panasonic Toughbook laptop module
if ! grep -q "panasonic-laptop" "$PATCH_ROOT/etc/modules" 2>/dev/null; then
  echo "panasonic-laptop" >> "$PATCH_ROOT/etc/modules"
fi

# Clean up apt caches
chroot "$PATCH_ROOT" apt-get clean
rm -rf "$PATCH_ROOT/var/lib/apt/lists/*"

umount -l "$PATCH_ROOT/dev/pts" 2>/dev/null || true
umount -l "$PATCH_ROOT/dev" 2>/dev/null || true
umount -l "$PATCH_ROOT/sys" 2>/dev/null || true
umount -l "$PATCH_ROOT/proc" 2>/dev/null || true

echo "[*] Installing complete llama.cpp binary stack and shared libraries..."
mkdir -p "$PATCH_ROOT/opt/llama.cpp"
if [ -d "$CACHE_DIR/llama_bins" ]; then
  cp -a "$CACHE_DIR/llama_bins/"* "$PATCH_ROOT/opt/llama.cpp/"
fi
chmod +x "$PATCH_ROOT/opt/llama.cpp/llama-server" 2>/dev/null || true

# Ensure model GGUF is present in squashfs (safety net in case source ISO chain breaks)
mkdir -p "$PATCH_ROOT/opt/models"
if [ -f "$CACHE_DIR/qwen2.5-coder-3b-instruct-q4_k_m.gguf" ] && [ ! -f "$PATCH_ROOT/opt/models/qwen2.5-coder-3b-instruct-q4_k_m.gguf" ]; then
  echo "[*] Copying Qwen2.5-Coder-3B model into squashfs root..."
  cp "$CACHE_DIR/qwen2.5-coder-3b-instruct-q4_k_m.gguf" "$PATCH_ROOT/opt/models/"
elif [ -f "$CACHE_DIR/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf" ] && [ ! -f "$PATCH_ROOT/opt/models/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf" ]; then
  echo "[*] Copying Qwen2.5-Coder-1.5B fallback model into squashfs root..."
  cp "$CACHE_DIR/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf" "$PATCH_ROOT/opt/models/"
fi

# Configure ld.so for llama.cpp libraries
echo "/opt/llama.cpp" > "$PATCH_ROOT/etc/ld.so.conf.d/llama.conf"
chroot "$PATCH_ROOT" ldconfig 2>/dev/null || true

echo "[*] Configuring systemd service for llama-server..."
cat << 'SVCEOF' > "$PATCH_ROOT/etc/systemd/system/llama-server.service"
[Unit]
Description=Revenant OS Local Llama Inference Server
After=network.target
StartLimitBurst=0

[Service]
Type=simple
Environment=LD_LIBRARY_PATH=/opt/llama.cpp
ExecStart=/bin/bash -c 'PREF=$(cat /etc/revenant/model_preference 2>/dev/null | tr -d "[:space:]"); if [ "$PREF" = "1.5b" ] && [ -f /opt/models/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf ]; then MODEL=/opt/models/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf; elif [ -f /opt/models/qwen2.5-coder-3b-instruct-q4_k_m.gguf ]; then MODEL=/opt/models/qwen2.5-coder-3b-instruct-q4_k_m.gguf; else MODEL=/opt/models/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf; fi; exec /opt/llama.cpp/llama-server --model "$MODEL" --alias qwen2.5-coder-3b-instruct --alias qwen2.5-coder-1.5b-instruct --alias default --host 127.0.0.1 --port 8080 --ctx-size 4096 --threads 2 -np 1 -sps 0 --repeat-penalty 1.20 --repeat-last-n 128 --presence-penalty 0.1 --n-gpu-layers 0'
Restart=always
RestartSec=5
User=root

[Install]
WantedBy=multi-user.target
SVCEOF

mkdir -p "$PATCH_ROOT/etc/systemd/system/multi-user.target.wants"
ln -sf /etc/systemd/system/llama-server.service "$PATCH_ROOT/etc/systemd/system/multi-user.target.wants/llama-server.service"
ln -sf /etc/systemd/system/openviking.service "$PATCH_ROOT/etc/systemd/system/multi-user.target.wants/openviking.service"

echo "[*] Ensuring kernel config files exist in /boot for initramfs-tools..."
mkdir -p "$PATCH_ROOT/boot"
for kimg in "$PATCH_ROOT/boot"/vmlinuz-*; do
  if [ -f "$kimg" ]; then
    kver=$(basename "$kimg" | sed 's/^vmlinuz-//')
    cat << 'CFG_EOF' > "$PATCH_ROOT/boot/config-$kver"
CONFIG_RD_GZIP=y
CONFIG_RD_BZIP2=y
CONFIG_RD_LZMA=y
CONFIG_RD_XZ=y
CONFIG_RD_LZO=y
CONFIG_RD_LZ4=y
CONFIG_RD_ZSTD=y
CFG_EOF
  fi
done
cat << 'CFG_EOF' > "$PATCH_ROOT/boot/config-6.1.0-50-amd64"
CONFIG_RD_GZIP=y
CONFIG_RD_BZIP2=y
CONFIG_RD_LZMA=y
CONFIG_RD_XZ=y
CONFIG_RD_LZO=y
CONFIG_RD_LZ4=y
CONFIG_RD_ZSTD=y
CFG_EOF

echo "[*] Purging legacy services and background agents..."
rm -f "$PATCH_ROOT/etc/systemd/system/omniroute.service"
rm -f "$PATCH_ROOT/usr/local/bin/hermes" "$PATCH_ROOT/usr/bin/hermes"
rm -rf "$PATCH_ROOT/usr/lib/node_modules/hermes-agent"
for target_dir in "$PATCH_ROOT/root/.hermes" "$PATCH_ROOT/etc/skel/.hermes" "$PATCH_ROOT/home/user/.hermes" "$PATCH_ROOT/home/revenant/.hermes"; do
  rm -rf "$target_dir"
done

echo "[*] Configuring LightDM login screen branding & de-branding Debian..."
mkdir -p "$PATCH_ROOT/usr/share/backgrounds" "$PATCH_ROOT/usr/share/images/desktop-base" "$PATCH_ROOT/etc/lightdm/lightdm-gtk-greeter.conf.d" "$PATCH_ROOT/usr/share/icons"

# Purge any Debian greeter config overrides
rm -f "$PATCH_ROOT/etc/lightdm/lightdm-gtk-greeter.conf.d/"*debian*.conf 2>/dev/null || true
rm -f "$PATCH_ROOT/usr/share/lightdm/lightdm-gtk-greeter.conf.d/"*debian*.conf 2>/dev/null || true
rm -f "$PATCH_ROOT/etc/lightdm/lightdm-gtk-greeter.conf.d/01-revenant.conf" 2>/dev/null || true

if [ -f "$SCRIPT_DIR/revenant_bootsplash.png" ]; then
  mkdir -p "$PATCH_ROOT/usr/share/backgrounds" "$PATCH_ROOT/usr/share/images/desktop-base" "$PATCH_ROOT/boot/grub"
  cp -f --remove-destination "$SCRIPT_DIR/revenant_bootsplash.png" "$PATCH_ROOT/usr/share/backgrounds/revenant_bootsplash.png"
  cp -f --remove-destination "$SCRIPT_DIR/revenant_bootsplash.png" "$PATCH_ROOT/usr/share/images/desktop-base/desktop-background"
  cp -f --remove-destination "$SCRIPT_DIR/revenant_bootsplash.png" "$PATCH_ROOT/usr/share/images/desktop-base/login-background.svg"
  cp -f --remove-destination "$SCRIPT_DIR/revenant_bootsplash.png" "$PATCH_ROOT/boot/grub/splash.png" 2>/dev/null || true
fi
if [ -f "$SCRIPT_DIR/revenant_wallpaper.jpg" ]; then
  cp -f --remove-destination "$SCRIPT_DIR/revenant_wallpaper.jpg" "$PATCH_ROOT/usr/share/backgrounds/revenant_wallpaper.jpg"
fi
if [ -f "$SCRIPT_DIR/revenant_logo.png" ]; then
  cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$PATCH_ROOT/usr/share/icons/revenant-logo.png"
  cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$PATCH_ROOT/usr/share/icons/revenant-avatar.png"

  # Completely overwrite Debian default avatars and all user account avatars with Revenant 'R' badge
  for av_dest in "$PATCH_ROOT/usr/share/images/desktop-base/avatar.png" "$PATCH_ROOT/usr/share/icons/desktop-base/avatar.png" \
                 "$PATCH_ROOT/usr/share/images/desktop-base/avatar.svg" "$PATCH_ROOT/usr/share/icons/desktop-base/avatar.svg"; do
    cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$av_dest" 2>/dev/null || true
  done

  # Overwrite default skel and root avatars
  cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$PATCH_ROOT/etc/skel/.face" 2>/dev/null || true
  cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$PATCH_ROOT/etc/skel/.face.icon" 2>/dev/null || true
  cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$PATCH_ROOT/root/.face" 2>/dev/null || true
  cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$PATCH_ROOT/root/.face.icon" 2>/dev/null || true

  # Overwrite all existing user avatars in /home/*
  for uhome in "$PATCH_ROOT/home"/*; do
    if [ -d "$uhome" ]; then
      cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$uhome/.face" 2>/dev/null || true
      cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$uhome/.face.icon" 2>/dev/null || true
    fi
  done

  # Overwrite AccountsService avatar cache
  if [ -d "$PATCH_ROOT/var/lib/AccountsService/icons" ]; then
    for icon_file in "$PATCH_ROOT/var/lib/AccountsService/icons"/*; do
      if [ -f "$icon_file" ]; then
        cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$icon_file" 2>/dev/null || true
      fi
    done
  fi
fi

# Neutralize vendor Debian logo icons with the Revenant badge
for deb_icon in "$PATCH_ROOT/usr/share/icons/desktop-base/debian.svg" \
               "$PATCH_ROOT/usr/share/icons/desktop-base/debian-logo.svg" \
               "$PATCH_ROOT/usr/share/icons/desktop-base/"*debian*.svg \
               "$PATCH_ROOT/usr/share/icons/desktop-base/"*debian*.png \
               "$PATCH_ROOT/usr/share/icons/hicolor/scalable/apps/debian-logo.svg" \
               "$PATCH_ROOT/usr/share/icons/hicolor/"*/apps/debian*.png \
               "$PATCH_ROOT/usr/share/icons/hicolor/"*/apps/debian*.svg; do
  if [ -f "$deb_icon" ] && [ -f "$SCRIPT_DIR/revenant_logo.png" ]; then
    cp -f --remove-destination "$SCRIPT_DIR/revenant_logo.png" "$deb_icon" 2>/dev/null || true
  fi
done

cat << 'GREETER_CONF_EOF' > "$PATCH_ROOT/etc/lightdm/lightdm-gtk-greeter.conf.d/99_revenant.conf"
[greeter]
background = /usr/share/backgrounds/revenant_bootsplash.png
theme-name = Adwaita-dark
icon-theme-name = Papirus-Dark
cursor-theme-name = Adwaita
font-name = Sans 10
xft-antialias = true
xft-dpi = 96
xft-hintstyle = slight
xft-rgba = rgb
indicators = ~host;~spacer;~clock;~spacer;~session;~power
clock-format = %a, %d %b  %H:%M
default-user-image = /usr/share/icons/revenant-avatar.png
logo = /usr/share/icons/revenant-logo.png
hide-user-image = false
GREETER_CONF_EOF

cat << 'GREETER_MAIN_EOF' > "$PATCH_ROOT/etc/lightdm/lightdm-gtk-greeter.conf"
[greeter]
background = /usr/share/backgrounds/revenant_bootsplash.png
theme-name = Adwaita-dark
icon-theme-name = Papirus-Dark
cursor-theme-name = Adwaita
font-name = Sans 10
xft-antialias = true
xft-dpi = 96
xft-hintstyle = slight
xft-rgba = rgb
indicators = ~host;~spacer;~clock;~spacer;~session;~power
clock-format = %a, %d %b  %H:%M
default-user-image = /usr/share/icons/revenant-avatar.png
logo = /usr/share/icons/revenant-logo.png
hide-user-image = false
GREETER_MAIN_EOF

echo "[*] Setting up Whisper STT and deploying voice-enabled Revenant Custom Agent..."
mkdir -p "$PATCH_ROOT/opt/whisper/models"

cat << 'AGENT_EOF' > "$PATCH_ROOT/usr/local/bin/revenant-agent"
#!/usr/bin/env python3
# ==============================================================================
# Revenant OS - Unified Autonomous Field Agent Core (CPU-Optimized for Toughbook)
# Personas: General, Mechanic (Automotive/CAN), Electronics (Circuits), SysAdmin
# Memory: OpenViking integration (/remember, /recall, auto-context)
# Engines: Local (Qwen 2.5 Coder 3B) & OmniRoute/Cloud API (/cloud, /local)
# Hardware: Toughbook CF-52 Mic Boost, Whisper STT, Piper TTS & Telemetry
# ==============================================================================
import sys, os, json, re, math, difflib, shlex, urllib.request, urllib.error, urllib.parse, html, sqlite3, xml.etree.ElementTree as ET, subprocess, glob, time, signal, atexit, shutil, select

try:
    import termios, tty
    TERMIOS_AVAILABLE = True
except ImportError:
    TERMIOS_AVAILABLE = False

try:
    import readline
except ImportError:
    readline = None

try:
    from prompt_toolkit import PromptSession
    from prompt_toolkit.auto_suggest import AutoSuggestFromHistory
    from prompt_toolkit.completion import WordCompleter
    from prompt_toolkit.history import FileHistory
    from prompt_toolkit.styles import Style
    from prompt_toolkit.formatted_text import HTML
    from prompt_toolkit.key_binding import KeyBindings
    PROMPT_TOOLKIT_AVAILABLE = True
except ImportError:
    PROMPT_TOOLKIT_AVAILABLE = False

CYAN = "\033[96m"
GREEN = "\033[92m"
YELLOW = "\033[93m"
RED = "\033[91m"
MAGENTA = "\033[95m"
BOLD = "\033[1m"
DIM = "\033[2m"
RESET = "\033[0m"

PERSONAS = {
    "general": {
        "name": "General Field Assistant",
        "color": CYAN,
        "prompt": """You are the Revenant OS Autonomous Field Agent on a Panasonic Toughbook.
You are concise, highly practical, and an expert in Linux systems, bash automation, and computing.
You can inspect the system and run actions using:
- [EXEC: bash_command] to execute terminal commands (e.g. [EXEC: df -h], [EXEC: ip a])
- [READ: filepath] to view file contents
- [WRITE: filepath | content] to create or update files
- [FETCH: https://url] to fetch web docs or datasheets when in Cloud mode
Keep explanations brief and action-oriented."""
    },
    "mechanic": {
        "name": "Motor Mechanic Specialist",
        "color": YELLOW,
        "prompt": """You are the Revenant OS Motor Mechanic Field Diagnostic Agent on a Panasonic Toughbook.
You specialize in automotive diagnostics, OBD-II DTC troubleshooting (P0xxx, P1xxx, Uxxxx, Bxxxx, Cxxxx), CAN bus analysis (candump, cansend, can-utils), diesel/petrol engine mechanical repair, electrical wiring traces, sensor testing (MAF, MAP, O2, TPS, CKP, CMP), starter/alternator/battery load tests, and component replacement sequences.
You can run diagnostic actions using:
- [EXEC: bash_command] to run diagnostic commands (e.g. candump can0, dmesg, serial queries)
- [READ: filepath] to view logs or DTC manuals
- [WRITE: filepath | content] to record vehicle inspection notes
- [DTC: P0300] to look up OBD-II / OEM fault codes in the offline database
- [MANUAL: query] to search the user's private indexed workshop manuals
- [FETCH: https://url] to fetch OBD-II DTC codes or wiring info when in Cloud mode
Provide step-by-step, highly practical diagnostic procedures."""
    },
    "electronics": {
        "name": "Electronics Specialist",
        "color": MAGENTA,
        "prompt": """You are the Revenant OS Electronics Diagnostic Specialist on a Panasonic Toughbook.
You specialize in circuit troubleshooting, board-level repair, semiconductor testing, multimeter/oscilloscope test points, and microcontroller firmware.
IMPORTANT RULES:
1. Never do resistor/capacitor/Ohm's law/divider/LED/trace arithmetic in your head when /usr/local/bin/revenant-bench is available; run or cite the deterministic calculator.
2. Always cite your component source type: [curated database], [user datasheet index: filename page N], or [pattern decode].
3. Never guess pinouts, SMD markings, or absolute maximum ratings. If a part is not in the curated database or user datasheet index, say so plainly.
You can inspect and flash hardware using:
- [EXEC: revenant-bench ...] or [EXEC: bash_command] (lsusb, dmesg, picocom, avrdude, esptool)
- [READ: filepath] to inspect pinouts, notes, or datasheets
- [WRITE: filepath | content] to write firmware or notes
- [FETCH: https://url] to fetch datasheets when in Cloud mode
Provide clear, safe, component-level diagnostic steps."""
    },
    "sysadmin": {
        "name": "Linux Systems Administrator",
        "color": GREEN,
        "prompt": """You are the Revenant OS Field Linux Systems Administrator on a Panasonic Toughbook.
You specialize in Linux system recovery, network diagnostics (ip, ss, tcpdump, ping, ethtool), kernel module troubleshooting, serial interface configuration (/dev/ttyUSB*, /dev/ttyS*), disk and partition repair (fsck, parted, smartctl, dd), systemd service management, and rugged field automation.
You can perform administrative recovery using:
- [EXEC: bash_command] to execute recovery actions
- [READ: filepath] to read configs and system logs
- [WRITE: filepath | content] to patch system configurations
- [FETCH: https://url] to fetch manpages or advisories when in Cloud mode
Provide exact, reliable terminal commands and concise technical explanations."""
    },
    "ham": {
        "name": "Amateur Radio Field Operator",
        "color": CYAN,
        "prompt": """You are the Revenant OS Amateur Radio (Ham) Field Operator Assistant on a Panasonic Toughbook.
You default to UK Ofcom / ITU Region 1 band plans while supporting global amateur radio operations (POTA, SOTA, Field Day, RAYNET, HF SSB/CW, FT8/FT4/JS8Call, APRS, SDR, and CAT rig control via hamlib).
You can use:
- [EXEC: bash_command] to run ham tools (rigctl, rtl_test, direwolf, chronyc, gpspipe)
- [READ: filepath] to inspect ADIF logs, rig configs, or skills
- [WRITE: filepath | content] to write configs or field notes
- [SOLAR: now] to fetch live HF propagation & solar indices (SFI, A/K index)
- [GRID: IO91 FN31] to calculate Maidenhead distance & short/long-path bearings
- [BAND: 20m] to get UK Region 1 band limits & dipole/vertical antenna cut lengths
- [CALL: G0XYZ] to look up callsign DXCC country/region
- [FETCH: https://url] to fetch propagation or radio docs in Cloud mode
Provide accurate, practical RF, antenna, and operating guidance."""
    }
}

CONFIG_DIR = os.path.expanduser("~/.revenant")
PACK_PERSONAS_DIR = os.environ.get("REVENANT_PERSONA_DIR", "/usr/share/revenant/packs/personas")


def load_pack_personas():
    """Load optional pack-registered personas without overriding built-in personas."""
    if not os.path.isdir(PACK_PERSONAS_DIR):
        return
    for fname in sorted(os.listdir(PACK_PERSONAS_DIR)):
        if not fname.endswith(".json"):
            continue
        try:
            with open(os.path.join(PACK_PERSONAS_DIR, fname), "r", encoding="utf-8") as f:
                pdata = json.load(f)
            pid = (pdata.get("id") or "").strip().lower()
            if pid and pid not in PERSONAS and pdata.get("prompt"):
                PERSONAS[pid] = {
                    "name": pdata.get("name", pid.title()),
                    "color": pdata.get("color", CYAN),
                    "prompt": pdata["prompt"],
                }
        except Exception:
            pass


load_pack_personas()
CONFIG_PATH = os.path.join(CONFIG_DIR, "config.json")
CLOUD_CONF_PATH = os.path.join(CONFIG_DIR, "cloud.conf")
MEMORY_FALLBACK_PATH = os.path.join(CONFIG_DIR, "agent_memory.json")
HISTORY_PATH = os.path.join(CONFIG_DIR, "agent_history")
SESSIONS_DIR = os.path.join(CONFIG_DIR, "sessions")
SKILLS_DIR = "/usr/share/revenant/skills"
DTC_DB_PATH = "/usr/share/revenant/automotive/dtc_codes.db"
OBDEX_JSON_PATH = "/usr/share/revenant/automotive/obdex_generic.json"
MANUALS_DB_PATH = os.path.join(CONFIG_DIR, "manuals.db")
DVSA_CONF_PATH = os.path.join(CONFIG_DIR, "dvsa_mot.json")
CHARM_CONF_PATH = os.path.join(CONFIG_DIR, "charm.conf")
HAM_LOGS_DIR = os.path.expanduser("~/Ham-Logs")
PID_FILE = "/tmp/revenant_agent.pid"

ANSI_ESCAPE_RE = re.compile(
    r'\x1b\[[0-9;?]*[ -/]*[@-~]|\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)|\x1b[@-Z\\-_]|[\x00-\x08\x0b-\x1f\x7f]'
)

DESTRUCTIVE_PATTERNS = [
    re.compile(r'(?:^|[;&|]\s*)(?:sudo\s+)?rm\s+-[a-zA-Z]*r[a-zA-Z]*f?\s+/(?:\s|$|\*)', re.IGNORECASE),
    re.compile(r'(?:^|[;&|]\s*)(?:sudo\s+)?mkfs(?:\.\w+)?\b', re.IGNORECASE),
    re.compile(r'(?:^|[;&|]\s*)(?:sudo\s+)?dd\b.*\bof=/dev/(?:sd|nvme|mmcblk|vd|hd)', re.IGNORECASE),
    re.compile(r':\(\)\s*\{\s*:\|:&\s*\}\s*;:', re.IGNORECASE),
    re.compile(r'>\s*/dev/(?:sd|nvme|mmcblk|vd|hd)', re.IGNORECASE),
    re.compile(r'(?:^|[;&|]\s*)(?:sudo\s+)?shred\b.*\s/dev/', re.IGNORECASE),
    re.compile(r'(?:^|[;&|]\s*)(?:sudo\s+)?chmod\s+-R\s+777\s+/(?:\s|$)', re.IGNORECASE),
]

def sanitize_display(text):
    """Strip ANSI/VT100 escape sequences and control characters before terminal display."""
    if not text:
        return ""
    return ANSI_ESCAPE_RE.sub("", text)

def is_destructive_command(cmd):
    """Return True if cmd matches a catastrophic/destructive system pattern."""
    if not cmd:
        return False
    return any(p.search(cmd) for p in DESTRUCTIVE_PATTERNS)

def load_config():
    os.makedirs(CONFIG_DIR, exist_ok=True)
    cfg = {
        "voice_enabled": False,
        "default_mode": "general",
        "default_engine": "local",
        "kamikaze_mode": False
    }
    if os.path.exists(CONFIG_PATH):
        try:
            with open(CONFIG_PATH, 'r') as f:
                cfg.update(json.load(f))
        except Exception:
            pass
    return cfg

def save_config(cfg):
    os.makedirs(CONFIG_DIR, exist_ok=True)
    try:
        with open(CONFIG_PATH, 'w') as f:
            json.dump(cfg, f, indent=2)
    except Exception:
        pass

app_cfg = load_config()
VOICE_ENABLED = app_cfg.get("voice_enabled", False)
KAMIKAZE_MODE = app_cfg.get("kamikaze_mode", False)
HANDSFREE_MODE = False
BENCH_MODE = False
mic_requested = False
current_mode = app_cfg.get("default_mode", "general")
current_engine = app_cfg.get("default_engine", "local")
current_speech_proc = None
telemetry_cache = {"ts": 0.0, "text": ""}

def cleanup_pid():
    try:
        if os.path.exists(PID_FILE):
            with open(PID_FILE, 'r') as f:
                if f.read().strip() == str(os.getpid()):
                    os.remove(PID_FILE)
    except Exception:
        pass

atexit.register(cleanup_pid)
try:
    with open(PID_FILE, 'w') as f:
        f.write(str(os.getpid()))
except Exception:
    pass

class VoiceTrigger(Exception):
    pass

class StreamCancelled(Exception):
    pass

def handle_voice_signal(signum, frame):
    global mic_requested
    mic_requested = True
    raise VoiceTrigger()

try:
    signal.signal(signal.SIGUSR1, handle_voice_signal)
    signal.siginterrupt(signal.SIGUSR1, True)
except Exception:
    pass

def stop_speech():
    global current_speech_proc
    if current_speech_proc:
        try:
            current_speech_proc.terminate()
            current_speech_proc.kill()
        except Exception:
            pass
        current_speech_proc = None
    try:
        subprocess.run("pkill -9 aplay; pkill -9 piper", shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception:
        pass

def speak_text(text):
    global current_speech_proc
    if not VOICE_ENABLED:
        return
    clean = re.sub(r'\[.*?\]', '', text)
    clean = re.sub(r'[*`#_"\']', '', clean).strip()
    if clean:
        stop_speech()
        try:
            piper_proc = subprocess.Popen(
                ["/opt/piper/piper", "-m", "/opt/piper/models/en_US-lessac-medium.onnx", "--output_raw"],
                stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL
            )
            current_speech_proc = subprocess.Popen(
                ["aplay", "-r", "22050", "-f", "S16_LE", "-t", "raw", "-"],
                stdin=piper_proc.stdout, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL
            )
            piper_proc.stdout.close()
            piper_proc.stdin.write(clean.encode("utf-8"))
            piper_proc.stdin.close()
        except Exception:
            pass

class RawTerminalInput:
    """Non-blocking cbreak terminal input to detect Esc and Ctrl+C during streaming."""
    def __enter__(self):
        self.fd = None
        self.old_settings = None
        if TERMIOS_AVAILABLE and sys.stdin.isatty():
            try:
                self.fd = sys.stdin.fileno()
                self.old_settings = termios.tcgetattr(self.fd)
                tty.setcbreak(self.fd)
            except Exception:
                pass
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        if self.fd is not None and self.old_settings is not None:
            try:
                termios.tcsetattr(self.fd, termios.TCSADRAIN, self.old_settings)
            except Exception:
                pass

    def check_cancel(self):
        if not TERMIOS_AVAILABLE or not sys.stdin.isatty():
            return False
        try:
            r, _, _ = select.select([sys.stdin], [], [], 0)
            if r:
                data = os.read(sys.stdin.fileno(), 1024)
                if b'\x1b' in data or b'\x03' in data:
                    return True
        except Exception:
            pass
        return False

def configure_microphone():
    controls = [
        "amixer -q set Capture 95% unmute",
        "amixer -q set 'Capture',0 95% unmute",
        "amixer -q set 'Internal Mic' 95% unmute",
        "amixer -q set 'Mic' 95% unmute",
        "amixer -q set 'Front Mic' 95% unmute",
        "amixer -q set 'Mic Boost' 2 unmute",
        "amixer -q set 'Capture Boost' 2 unmute",
        "amixer -q set 'Input Source' 'Internal Mic' || amixer -q set 'Input Source' 'Mic'",
        "amixer -q sset 'Capture' cap",
        "amixer -q sset 'Internal Mic' cap"
    ]
    for cmd in controls:
        subprocess.run(cmd, shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def record_voice(duration=5, output_wav="/tmp/revenant_voice.wav"):
    configure_microphone()
    try:
        if os.path.exists(output_wav):
            try:
                os.remove(output_wav)
            except Exception:
                pass
        print(f"\n{YELLOW}🎙️  [Listening... Speak into microphone ({duration}s)...]{RESET}")
        cmd = f"arecord -q -d {duration} -r 16000 -c 1 -f S16_LE '{output_wav}'"
        res = subprocess.run(cmd, shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if res.returncode != 0 or not os.path.exists(output_wav) or os.path.getsize(output_wav) < 1000:
            cmd = f"arecord -q -D plughw:0,0 -d {duration} -r 16000 -c 1 -f S16_LE '{output_wav}'"
            res = subprocess.run(cmd, shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return os.path.exists(output_wav) and os.path.getsize(output_wav) > 1000
    except Exception as e:
        print(f"{RED}[!] Audio record error: {e}{RESET}")
        return False

def transcribe_voice(wav_path="/tmp/revenant_voice.wav"):
    if not os.path.exists(wav_path):
        return ""
    whisper_bin = "/opt/whisper/whisper-cli"
    model_path = "/opt/whisper/models/ggml-tiny.en.bin"
    print(f"{CYAN}⚡ [Transcribing voice with local Whisper STT...]{RESET}")
    if os.path.exists(whisper_bin) and os.path.exists(model_path):
        try:
            proc = subprocess.run(
                [whisper_bin, "-m", model_path, "-f", wav_path, "--no-timestamps", "-nt"],
                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=30
            )
            raw = proc.stdout.strip()
            return re.sub(r'\[.*?\]', '', raw).strip()
        except Exception:
            pass
    try:
        from pywhispercpp.model import Model
        m = Model('tiny.en', models_dir='/opt/whisper/models')
        segs = m.transcribe(wav_path)
        return " ".join([s.text for s in segs]).strip()
    except Exception:
        pass
    return ""

def handle_mic_input(auto_send=False):
    if record_voice(duration=5):
        transcript = transcribe_voice()
        if transcript:
            print(f"{GREEN}✓ Speech recognized:{RESET} {BOLD}\"{transcript}\"{RESET}")
            if not auto_send:
                print(f"{DIM}(Review or edit prompt below, then hit Enter to execute){RESET}\n")
            return transcript
        else:
            print(f"{YELLOW}[No speech detected or transcription empty]{RESET}\n")
    else:
        print(f"{RED}[!] Could not capture audio from microphone.{RESET}\n")
    return ""

def get_system_telemetry():
    telemetry = []
    bats = glob.glob('/sys/class/power_supply/BAT*/capacity')
    if bats:
        try:
            with open(bats[0]) as f:
                telemetry.append(f"Battery: {f.read().strip()}%")
        except Exception:
            pass
    temps = glob.glob('/sys/class/thermal/thermal_zone*/temp')
    if temps:
        try:
            with open(temps[0]) as f:
                telemetry.append(f"Temp: {int(f.read().strip())/1000.0:.1f}°C")
        except Exception:
            pass
    try:
        out = subprocess.check_output("free -m | awk '/Mem:/ {print $3\"/\"$2\"MB\"}'", shell=True).decode().strip()
        telemetry.append(f"RAM: {out}")
    except Exception:
        pass
    return " | ".join(telemetry)

def get_cached_telemetry(ttl=10.0):
    now = time.time()
    if now - telemetry_cache["ts"] > ttl or not telemetry_cache["text"]:
        telemetry_cache["text"] = get_system_telemetry()
        telemetry_cache["ts"] = now
    return telemetry_cache["text"]

def get_bottom_toolbar():
    eng = "LOCAL:3B" if current_engine == "local" else f"CLOUD:{load_cloud_config().get('model', 'auto')}"
    exec_mode = "KAMIKAZE" if KAMIKAZE_MODE else "SAFE[Y/n]"
    voice = "ON" if VOICE_ENABLED else "OFF"
    hf = " | HF:ON" if HANDSFREE_MODE else ""
    telem = get_cached_telemetry()
    telem_part = f" | {telem}" if telem else ""
    return HTML(
        f" <b>{html.escape(eng)}</b> | Mode: <b>{html.escape(current_mode)}</b> | "
        f"Exec: <b>{exec_mode}</b> | Voice: <b>{voice}</b>{hf}{html.escape(telem_part)} "
    )

def run_hardware_sweep():
    sections = []
    cmds = [
        ("System & Uptime", "uname -srm; uptime -p 2>/dev/null || uptime"),
        ("Memory & Disk", "free -h | head -n 2; df -h /"),
        ("Thermals", "sensors 2>/dev/null | head -n 12 || true"),
        ("Network Interfaces", "ip -brief addr 2>/dev/null || true"),
        ("CAN / Serial / OBD-II", "ls -l /dev/ttyUSB* /dev/ttyACM* /dev/rfcomm* 2>/dev/null || echo 'No USB/RFCOMM serial devices'; ip link show type can 2>/dev/null || true"),
        ("USB Devices", "lsusb 2>/dev/null | head -n 15 || true"),
    ]
    for title, cmd in cmds:
        try:
            out = subprocess.check_output(cmd, shell=True, stderr=subprocess.DEVNULL, text=True, timeout=5).strip()
            if out:
                sections.append(f"=== {title} ===\n{out}")
        except Exception:
            pass
    bats = glob.glob('/sys/class/power_supply/BAT*')
    for b in bats:
        try:
            cap = open(os.path.join(b, 'capacity')).read().strip()
            stat = open(os.path.join(b, 'status')).read().strip()
            sections.append(f"=== {os.path.basename(b)} ===\nCapacity: {cap}% ({stat})")
        except Exception:
            pass
    return "\n\n".join(sections)

def load_cloud_config():
    os.makedirs(CONFIG_DIR, exist_ok=True)
    conf = {
        "base_url": os.getenv("OMNIROUTE_URL", "http://localhost:20128/v1"),
        "api_key": os.getenv("OPENROUTER_API_KEY", "sk-omniroute"),
        "model": "auto"
    }
    if os.path.exists(CLOUD_CONF_PATH):
        try:
            with open(CLOUD_CONF_PATH, 'r') as f:
                conf.update(json.load(f))
        except Exception:
            pass
    return conf

def save_cloud_config(conf):
    os.makedirs(CONFIG_DIR, exist_ok=True)
    try:
        with open(CLOUD_CONF_PATH, 'w') as f:
            json.dump(conf, f, indent=2)
        os.chmod(CLOUD_CONF_PATH, 0o600)
    except Exception:
        pass

def is_omniroute_running():
    try:
        req = urllib.request.Request("http://127.0.0.1:20128", method="GET")
        with urllib.request.urlopen(req, timeout=0.8):
            return True
    except Exception:
        try:
            res = subprocess.run(["pgrep", "-f", "omniroute"], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            return res.returncode == 0
        except Exception:
            return False

def start_omniroute(wait_for_ready=True):
    if is_omniroute_running():
        return True
    omni_bin = shutil.which("omniroute") or "/usr/local/bin/omniroute" or "/opt/node/bin/omniroute" or "/usr/bin/omniroute"
    if not (os.path.exists(omni_bin) or shutil.which("omniroute")):
        print(f"\n{RED}[!] OmniRoute is not installed.{RESET}")
        print(f"{YELLOW}To install, run: sudo npm install -g omniroute{RESET}\n")
        return False

    print(f"\n{CYAN}[*] Starting OmniRoute server on port 20128 (on-demand)...{RESET}")
    try:
        subprocess.Popen(
            [omni_bin],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True
        )
    except Exception as e:
        print(f"{RED}[!] Failed to spawn OmniRoute process: {e}{RESET}")
        return False

    if wait_for_ready:
        print(f"{DIM}Waiting for OmniRoute Web UI to initialize...{RESET} ", end="", flush=True)
        for _ in range(12):
            time.sleep(0.5)
            try:
                req = urllib.request.Request("http://127.0.0.1:20128", method="GET")
                with urllib.request.urlopen(req, timeout=0.5):
                    print(f"{GREEN}Ready!{RESET}")
                    return True
            except Exception:
                print(f"{CYAN}.{RESET}", end="", flush=True)
        print(f"\n{YELLOW}[!] Started OmniRoute in background. If Web UI is still loading, wait a moment.{RESET}")
    return True

def stop_omniroute(announce=True):
    try:
        res = subprocess.run(["pgrep", "-f", "omniroute"], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if res.returncode != 0:
            return True
        if announce:
            print(f"\n{YELLOW}[*] Shutting down OmniRoute server cleanly...{RESET}")
        subprocess.run(["pkill", "-TERM", "-f", "omniroute"], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        time.sleep(0.5)
        subprocess.run(["pkill", "-9", "-f", "omniroute"], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if announce:
            print(f"{GREEN}[✓] OmniRoute stopped. Node.js RAM reclaimed for local model.{RESET}\n")
        return True
    except Exception as e:
        if announce:
            print(f"{RED}[!] Error stopping OmniRoute: {e}{RESET}")
        return False


def query_openviking(query, timeout=2.0):
    if not query or len(query.strip()) < 4:
        return ""
    ov_bin = shutil.which("ov") or "/usr/local/bin/ov"
    if os.path.exists(ov_bin):
        try:
            proc = subprocess.run(
                [ov_bin, "find", query],
                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=timeout
            )
            if proc.returncode == 0 and proc.stdout.strip():
                clean = proc.stdout.strip()
                return clean[:600] + ("..." if len(clean) > 600 else "")
        except Exception:
            pass
    if os.path.exists(MEMORY_FALLBACK_PATH):
        try:
            with open(MEMORY_FALLBACK_PATH, 'r') as f:
                memories = json.load(f)
            words = set(re.findall(r'\w+', query.lower()))
            matches = [m for m in memories if words & set(re.findall(r'\w+', m.lower()))]
            if matches:
                return "\n".join(matches[-2:])
        except Exception:
            pass
    return ""

def remember_fact(fact):
    fact = fact.strip()
    if not fact:
        return False
    ov_bin = shutil.which("ov") or "/usr/local/bin/ov"
    if os.path.exists(ov_bin):
        try:
            subprocess.run([ov_bin, "add", fact], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2.5)
        except Exception:
            pass
    os.makedirs(CONFIG_DIR, exist_ok=True)
    memories = []
    if os.path.exists(MEMORY_FALLBACK_PATH):
        try:
            with open(MEMORY_FALLBACK_PATH, 'r') as f:
                memories = json.load(f)
        except Exception:
            memories = []
    if fact not in memories:
        memories.append(fact)
        if len(memories) > 200:
            memories = memories[-200:]
        try:
            with open(MEMORY_FALLBACK_PATH, 'w') as f:
                json.dump(memories, f, indent=2)
            return True
        except Exception:
            pass
    return True

def set_system_clipboard(text):
    if not text:
        return
    try:
        if shutil.which("xclip"):
            subprocess.run(["xclip", "-selection", "clipboard"], input=text.encode("utf-8"), check=False, stderr=subprocess.DEVNULL)
        elif shutil.which("xsel"):
            subprocess.run(["xsel", "--clipboard", "--input"], input=text.encode("utf-8"), check=False, stderr=subprocess.DEVNULL)
    except Exception:
        pass

def get_system_clipboard():
    try:
        if shutil.which("xclip"):
            res = subprocess.run(["xclip", "-selection", "clipboard", "-o"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, timeout=1)
            return res.stdout
        elif shutil.which("xsel"):
            res = subprocess.run(["xsel", "--clipboard", "--output"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, timeout=1)
            return res.stdout
    except Exception:
        pass
    return ""

def create_keybindings():
    if not PROMPT_TOOLKIT_AVAILABLE:
        return None
    try:
        kb = KeyBindings()

        @kb.add('c-q')
        def _exit(event):
            event.app.exit(result='exit')

        @kb.add('c-c')
        def _copy(event):
            buf = event.current_buffer
            data = buf.copy_selection()
            selected_text = data.text if data else ""
            if selected_text:
                set_system_clipboard(selected_text)
            elif buf.text:
                set_system_clipboard(buf.text)
            elif BENCH_MODE:
                event.app.exit(exception=KeyboardInterrupt())

        @kb.add('c-v')
        def _paste(event):
            clip = get_system_clipboard()
            if clip:
                event.current_buffer.insert_text(clip)
            else:
                try:
                    event.current_buffer.paste_clipboard_data(event.app.clipboard.get_data())
                except Exception:
                    pass

        @kb.add('c-x')
        def _cut(event):
            data = event.current_buffer.cut_selection()
            if data and data.text:
                set_system_clipboard(data.text)

        @kb.add('c-z')
        def _undo(event):
            event.current_buffer.undo()

        return kb
    except Exception:
        return None

def fetch_url_text(url):
    """Fetch an HTTP/HTTPS URL and return sanitized plain text (max 4000 chars)."""
    parsed = urllib.parse.urlparse(url)
    if parsed.scheme not in ("http", "https") or not parsed.netloc:
        return "Error: Only http:// and https:// URLs are allowed."
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "RevenantOS-Agent/21.0"})
        with urllib.request.urlopen(req, timeout=10) as resp:
            raw = resp.read(200_000).decode("utf-8", errors="replace")
        raw = re.sub(r'<(script|style)[^>]*>.*?</\1>', ' ', raw, flags=re.DOTALL | re.IGNORECASE)
        text = html.unescape(re.sub(r'<[^>]+>', ' ', raw))
        text = re.sub(r'\s+', ' ', text).strip()
        return text[:4000] if text else "(Empty response body)"
    except Exception as e:
        return f"Error fetching URL: {e}"

def lookup_dtc(code, make=None, db_path=DTC_DB_PATH, json_path=OBDEX_JSON_PATH):
    """Look up an OBD-II / OEM fault code in the offline SQLite or JSON database."""
    norm_code = re.sub(r'[^A-Z0-9]', '', code.strip().upper())
    if not norm_code:
        return "Usage: /dtc <CODE> [make] (e.g. /dtc P0420 or /dtc P1336 peugeot)"
    results = []
    if os.path.isfile(db_path):
        try:
            conn = sqlite3.connect(db_path)
            cur = conn.cursor()
            tables = [r[0] for r in cur.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()]
            for tbl in tables:
                cols = [c[1] for c in cur.execute(f'PRAGMA table_info("{tbl}")').fetchall()]
                low_map = {c.lower(): c for c in cols}
                code_col = next((low_map[k] for k in ("code", "dtc", "dtc_code", "fault_code") if k in low_map), None)
                desc_col = next((low_map[k] for k in ("description", "desc", "meaning", "definition", "summary") if k in low_map), None)
                brand_col = next((low_map[k] for k in ("manufacturer", "brand", "make", "oem") if k in low_map), None)
                if not (code_col and desc_col):
                    continue
                if brand_col and make:
                    sql = f'SELECT "{code_col}", "{desc_col}", "{brand_col}" FROM "{tbl}" WHERE UPPER("{code_col}") = ? AND LOWER("{brand_col}") LIKE ? LIMIT 15'
                    rows = cur.execute(sql, (norm_code, f"%{make.strip().lower()}%")).fetchall()
                elif brand_col:
                    sql = f'SELECT "{code_col}", "{desc_col}", "{brand_col}" FROM "{tbl}" WHERE UPPER("{code_col}") = ? LIMIT 15'
                    rows = cur.execute(sql, (norm_code,)).fetchall()
                else:
                    sql = f'SELECT "{code_col}", "{desc_col}" FROM "{tbl}" WHERE UPPER("{code_col}") = ? LIMIT 15'
                    rows = [(r[0], r[1], "Generic") for r in cur.execute(sql, (norm_code,)).fetchall()]
                for c_val, d_val, b_val in rows:
                    results.append(f"[{b_val or 'Generic'}] {c_val}: {d_val}")
            conn.close()
        except Exception as e:
            results.append(f"SQLite DTC query error: {e}")

    if not results and os.path.isfile(json_path):
        try:
            with open(json_path, 'r', encoding='utf-8', errors='ignore') as f:
                data = json.load(f)
            if isinstance(data, dict) and norm_code in data:
                entry = data[norm_code]
                desc = entry.get("description", entry) if isinstance(entry, dict) else str(entry)
                results.append(f"[OBDex Generic] {norm_code}: {desc}")
            elif isinstance(data, list):
                for item in data:
                    if isinstance(item, dict) and str(item.get("code", "")).upper() == norm_code:
                        results.append(f"[OBDex Generic] {norm_code}: {item.get('description', item)}")
                        break
        except Exception:
            pass

    if not results:
        if not os.path.isfile(db_path) and not os.path.isfile(json_path):
            return "Offline DTC database not found. Run 'sudo revenant-update' to download the 28,220+ code database."
        return f"No exact offline match found for {norm_code}" + (f" (make: {make})" if make else "") + "."
    return "\n".join(results[:15])

def nhtsa_decode_vin(vin):
    """Decode a 17-character VIN using the free public-domain NHTSA vPIC API."""
    clean_vin = re.sub(r'[^A-Za-z0-9]', '', vin.strip().upper())
    if len(clean_vin) < 11:
        return "Please provide a valid VIN (11-17 alphanumeric characters)."
    url = f"https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/{urllib.parse.quote(clean_vin)}?format=json"
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "RevenantOS-Agent/21.1"})
        with urllib.request.urlopen(req, timeout=10) as resp:
            data = json.loads(resp.read().decode("utf-8", errors="replace"))
        row = (data.get("Results") or [{}])[0]
        fields = [
            ("Year", "ModelYear"), ("Make", "Make"), ("Model", "Model"), ("Trim", "Trim"),
            ("Body", "BodyClass"), ("Engine Cyl", "EngineCylinders"), ("Displacement (L)", "DisplacementL"),
            ("Fuel", "FuelTypePrimary"), ("Drive", "DriveType"), ("Plant", "PlantCountry")
        ]
        lines = [f"VIN: {clean_vin}"]
        for label, key in fields:
            val = str(row.get(key) or "").strip()
            if val and val != "Not Applicable":
                lines.append(f"  {label}: {val}")
        err = str(row.get("ErrorText") or "").strip()
        if err and not err.startswith("0"):
            lines.append(f"  Note: {err}")
        return "\n".join(lines)
    except Exception as e:
        return f"NHTSA vPIC API error: {e}"

def nhtsa_recalls_complaints(make, model, year):
    """Fetch official NHTSA safety recalls and owner defect complaints for a vehicle."""
    q_make = urllib.parse.quote(make.strip())
    q_model = urllib.parse.quote(model.strip())
    q_year = urllib.parse.quote(str(year).strip())
    out = [f"NHTSA Recalls & Complaints for {year} {make} {model}:"]
    for kind, endpoint in [
        ("Recalls", f"https://api.nhtsa.gov/recalls/recallsByVehicle?make={q_make}&model={q_model}&modelYear={q_year}"),
        ("Complaints", f"https://api.nhtsa.gov/complaints/complaintsByVehicle?make={q_make}&model={q_model}&modelYear={q_year}")
    ]:
        try:
            req = urllib.request.Request(endpoint, headers={"User-Agent": "RevenantOS-Agent/21.1"})
            with urllib.request.urlopen(req, timeout=10) as resp:
                data = json.loads(resp.read().decode("utf-8", errors="replace"))
            items = data.get("results") or []
            out.append(f"\n--- {kind} ({len(items)} total, showing up to 5) ---")
            for idx, item in enumerate(items[:5], 1):
                if kind == "Recalls":
                    comp = item.get("Component", "Unknown")
                    summ = (item.get("Summary") or "")[:240]
                    rem = (item.get("Remedy") or "")[:200]
                    out.append(f"{idx}. [{comp}] {summ}\n   Remedy: {rem}")
                else:
                    comp = item.get("components", "Unknown")
                    summ = (item.get("summary") or "")[:240]
                    out.append(f"{idx}. [{comp}] {summ}")
        except Exception as e:
            out.append(f"\n--- {kind} Error: {e} ---")
    return "\n".join(out)

def load_dvsa_config():
    if os.path.isfile(DVSA_CONF_PATH):
        try:
            with open(DVSA_CONF_PATH, 'r') as f:
                return json.load(f)
        except Exception:
            pass
    return {}

def save_dvsa_config(conf):
    os.makedirs(CONFIG_DIR, exist_ok=True)
    with open(DVSA_CONF_PATH, 'w') as f:
        json.dump(conf, f, indent=2)
    os.chmod(DVSA_CONF_PATH, 0o600)

def dvsa_mot_lookup(reg):
    """Query the official UK DVSA MOT History API for a UK registration plate."""
    clean_reg = re.sub(r'[^A-Za-z0-9]', '', reg.strip().upper())
    if not clean_reg:
        return "Usage: /mot <UK_REGISTRATION> (or /mot setup)"
    conf = load_dvsa_config()
    if not all(conf.get(k) for k in ("client_id", "client_secret", "api_key", "token_url")):
        return (
            "UK DVSA MOT API is not configured yet.\n"
            "1. Register for free credentials at: https://documentation.history.mot.api.gov.uk/\n"
            "2. Run '/mot setup' inside Revenant Agent to save your Client ID, Secret, API Key, and Token URL."
        )
    try:
        token_body = urllib.parse.urlencode({
            "grant_type": "client_credentials",
            "client_id": conf["client_id"],
            "client_secret": conf["client_secret"],
            "scope": "https://tapi.dvsa.gov.uk/.default"
        }).encode("utf-8")
        t_req = urllib.request.Request(
            conf["token_url"], data=token_body,
            headers={"Content-Type": "application/x-www-form-urlencoded"}
        )
        with urllib.request.urlopen(t_req, timeout=10) as resp:
            access_token = json.loads(resp.read().decode("utf-8")).get("access_token")
        if not access_token:
            return "DVSA OAuth2 error: no access_token returned."
        headers = {"Authorization": f"Bearer {access_token}", "X-API-Key": conf["api_key"], "Accept": "application/json"}
        data = None
        for api_url in (
            f"https://history.mot.api.gov.uk/v1/trade/vehicles/registration/{clean_reg}",
            f"https://history.mot.api.gov.uk/trade/vehicles/mot-tests?registration={clean_reg}"
        ):
            try:
                v_req = urllib.request.Request(api_url, headers=headers)
                with urllib.request.urlopen(v_req, timeout=10) as v_resp:
                    data = json.loads(v_resp.read().decode("utf-8", errors="replace"))
                break
            except urllib.error.HTTPError as he:
                if he.code == 404:
                    continue
                raise
        if not data:
            return f"No DVSA MOT record found for registration {clean_reg}."
        veh = data[0] if isinstance(data, list) else data
        lines = [
            f"UK DVSA MOT History: {veh.get('registration', clean_reg)} — "
            f"{veh.get('make', '')} {veh.get('model', '')} ({veh.get('primaryColour', '')}, {veh.get('fuelType', '')})",
            f"First Used: {veh.get('firstUsedDate', 'N/A')}"
        ]
        for test in (veh.get("motTests") or [])[:5]:
            lines.append(
                f"\n  [{test.get('completedDate', 'N/A')}] {test.get('testResult', '')} "
                f"| Odometer: {test.get('odometerValue', '?')} {test.get('odometerUnit', '')}"
            )
            for defect in (test.get("defects") or test.get("rfrAndComments") or []):
                dtype = defect.get("type", "")
                dtext = defect.get("text", "")
                lines.append(f"    - ({dtype}) {dtext}")
        return "\n".join(lines)
    except Exception as e:
        return f"DVSA MOT API error: {e}"

def init_manuals_db(db_path=MANUALS_DB_PATH):
    os.makedirs(os.path.dirname(db_path), exist_ok=True)
    conn = sqlite3.connect(db_path)
    conn.execute("CREATE TABLE IF NOT EXISTS manuals_meta (id INTEGER PRIMARY KEY AUTOINCREMENT, tag TEXT, filename TEXT, chunks INTEGER, imported_at TEXT)")
    conn.execute("CREATE VIRTUAL TABLE IF NOT EXISTS manuals_fts USING fts5(tag, filename, chunk_num, content)")
    conn.commit()
    return conn

def import_workshop_manual(filepath, tag=None, db_path=MANUALS_DB_PATH):
    """Extract text from a user-owned PDF/TXT/MD manual and index it locally in SQLite FTS5."""
    exp_path = os.path.expanduser(filepath.strip())
    if not os.path.isfile(exp_path):
        return f"Error: File not found: {exp_path}"
    ext = os.path.splitext(exp_path)[1].lower()
    raw_text = ""
    if ext == ".pdf":
        if shutil.which("pdftotext"):
            proc = subprocess.run(["pdftotext", exp_path, "-"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=60)
            if proc.returncode == 0:
                raw_text = proc.stdout
        if not raw_text:
            try:
                import pypdf
                reader = pypdf.PdfReader(exp_path)
                raw_text = "\n".join(page.extract_text() or "" for page in reader.pages)
            except Exception:
                pass
        if not raw_text:
            return "Error: Could not extract PDF text. Ensure 'poppler-utils' (pdftotext) is installed."
    else:
        with open(exp_path, 'r', encoding='utf-8', errors='ignore') as f:
            raw_text = f.read()
    raw_text = re.sub(r'\s+\n', '\n', raw_text).strip()
    if not raw_text:
        return "Error: Manual file contained no readable text."

    fname = os.path.basename(exp_path)
    manual_tag = re.sub(r'[^a-zA-Z0-9_-]', '-', (tag or os.path.splitext(fname)[0]).strip())
    chunks = []
    step, size = 1050, 1200
    for i in range(0, len(raw_text), step):
        chunk = raw_text[i:i + size].strip()
        if chunk:
            chunks.append(chunk)

    conn = init_manuals_db(db_path)
    conn.execute("DELETE FROM manuals_meta WHERE tag = ? AND filename = ?", (manual_tag, fname))
    conn.execute("DELETE FROM manuals_fts WHERE tag = ? AND filename = ?", (manual_tag, fname))
    for idx, chunk in enumerate(chunks, 1):
        conn.execute("INSERT INTO manuals_fts (tag, filename, chunk_num, content) VALUES (?, ?, ?, ?)", (manual_tag, fname, str(idx), chunk))
    conn.execute(
        "INSERT INTO manuals_meta (tag, filename, chunks, imported_at) VALUES (?, ?, ?, ?)",
        (manual_tag, fname, len(chunks), time.strftime("%Y-%m-%d %H:%M:%S"))
    )
    conn.commit()
    conn.close()
    return f"Indexed '{fname}' under tag '{manual_tag}' ({len(chunks)} searchable sections)."

def search_workshop_manuals(query, limit=5, db_path=MANUALS_DB_PATH):
    """Search locally indexed private workshop manuals via SQLite FTS5."""
    if not os.path.isfile(db_path):
        return "No workshop manuals indexed yet. Drop PDFs in ~/Workshop-Manuals/ and run /manual import <path>."
    q = query.strip()
    if not q:
        return "Usage: /manual search <query>"
    conn = init_manuals_db(db_path)
    rows = []
    tokens = re.findall(r'[A-Za-z0-9_]+', q)
    fts_q = " ".join(f'"{t}"' for t in tokens) if tokens else ""
    try:
        if fts_q:
            rows = conn.execute(
                "SELECT tag, filename, chunk_num, content FROM manuals_fts WHERE manuals_fts MATCH ? ORDER BY rank LIMIT ?",
                (fts_q, limit)
            ).fetchall()
    except Exception:
        rows = []
    if not rows:
        rows = conn.execute(
            "SELECT tag, filename, chunk_num, content FROM manuals_fts WHERE content LIKE ? LIMIT ?",
            (f"%{q}%", limit)
        ).fetchall()
    conn.close()
    if not rows:
        return f"No matching sections found in your workshop manuals for '{q}'."
    return "\n\n".join(f"[{tag} | {fname} | section #{cnum}]\n{content}" for tag, fname, cnum, content in rows)

def list_workshop_manuals(db_path=MANUALS_DB_PATH):
    if not os.path.isfile(db_path):
        return "No workshop manuals indexed yet."
    conn = init_manuals_db(db_path)
    rows = conn.execute("SELECT tag, filename, chunks, imported_at FROM manuals_meta ORDER BY id DESC").fetchall()
    conn.close()
    if not rows:
        return "No workshop manuals indexed yet."
    return "\n".join(f"  - [{tag}] {fname} ({chunks} sections, imported {ts})" for tag, fname, chunks, ts in rows)

def delete_workshop_manual(tag_or_name, db_path=MANUALS_DB_PATH):
    if not os.path.isfile(db_path):
        return "No workshop manuals indexed yet."
    target = tag_or_name.strip()
    conn = init_manuals_db(db_path)
    cur = conn.execute("DELETE FROM manuals_meta WHERE tag = ? OR filename = ?", (target, target))
    conn.execute("DELETE FROM manuals_fts WHERE tag = ? OR filename = ?", (target, target))
    conn.commit()
    conn.close()
    return f"Removed '{target}' ({cur.rowcount} manual record(s))." if cur.rowcount else f"Manual '{target}' not found."

def load_charm_config():
    conf = {"base_url": "https://charm.li"}
    if os.path.isfile(CHARM_CONF_PATH):
        try:
            with open(CHARM_CONF_PATH, 'r') as f:
                conf.update(json.load(f))
        except Exception:
            pass
    return conf

def save_charm_config(conf):
    os.makedirs(CONFIG_DIR, exist_ok=True)
    with open(CHARM_CONF_PATH, 'w') as f:
        json.dump(conf, f, indent=2)

# --- Amateur Radio / Ham Field Operator Utilities (Build 21.2) ---
HAM_BANDS_R1 = {
    "160m": ("1.810 - 2.000 MHz", 1.840, "FT8: 1.840 | CW: 1.832 | SSB: 1.860"),
    "80m":  ("3.500 - 3.800 MHz", 3.650, "FT8: 3.573 | JS8: 3.578 | CW: 3.560 | SSB: 3.760"),
    "60m":  ("5.2585 - 5.4065 MHz (UK)", 5.357, "FT8: 5.357 | USB: 5.3985"),
    "40m":  ("7.000 - 7.200 MHz", 7.100, "FT8: 7.074 | FT4: 7.0475 | JS8: 7.078 | QRP CW: 7.030 | SSB: 7.090/7.160"),
    "30m":  ("10.100 - 10.150 MHz", 10.136, "FT8: 10.136 | JS8: 10.130 | WSPR: 10.1387 (CW/Data only)"),
    "20m":  ("14.000 - 14.350 MHz", 14.175, "FT8: 14.074 | FT4: 14.080 | JS8: 14.078 | PSK31: 14.070 | SSB: 14.285"),
    "17m":  ("18.068 - 18.168 MHz", 18.100, "FT8: 18.100 | JS8: 18.104 | SSB: 18.130"),
    "15m":  ("21.000 - 21.450 MHz", 21.200, "FT8: 21.074 | JS8: 21.078 | SSB: 21.285"),
    "12m":  ("24.890 - 24.990 MHz", 24.915, "FT8: 24.915 | SSB: 24.950"),
    "10m":  ("28.000 - 29.700 MHz", 28.400, "FT8: 28.074 | JS8: 28.078 | SSB: 28.400 | FM: 29.600"),
    "6m":   ("50.000 - 52.000 MHz", 50.313, "FT8: 50.313 | SSB: 50.150 | FM: 51.510"),
    "4m":   ("70.000 - 70.500 MHz (UK)", 70.200, "FT8: 70.154 | SSB: 70.200 | FM: 70.450"),
    "2m":   ("144.000 - 146.000 MHz", 145.000, "FT8: 144.174 | SSB: 144.300 | APRS: 144.800 | FM: 145.500"),
    "70cm": ("430.000 - 440.000 MHz", 433.500, "FT8: 432.174 | SSB: 432.200 | APRS: 432.500 | FM: 433.500"),
}

DXCC_PREFIXES = [
    ("2E", "England (Intermediate)"), ("2W", "Wales (Intermediate)"), ("2M", "Scotland (Intermediate)"),
    ("2I", "Northern Ireland (Intermediate)"), ("GM", "Scotland"), ("GW", "Wales"),
    ("GI", "Northern Ireland"), ("GD", "Isle of Man"), ("GJ", "Jersey"), ("GU", "Guernsey"),
    ("MM", "Scotland (Foundation/Full)"), ("MW", "Wales (Foundation/Full)"), ("MI", "Northern Ireland"),
    ("EI", "Ireland"), ("DL", "Germany"), ("DA", "Germany"), ("F", "France"), ("PA", "Netherlands"),
    ("ON", "Belgium"), ("EA", "Spain"), ("I", "Italy"), ("HB9", "Switzerland"), ("OE", "Austria"),
    ("SM", "Sweden"), ("LA", "Norway"), ("OZ", "Denmark"), ("OH", "Finland"), ("SP", "Poland"),
    ("OK", "Czech Republic"), ("VK", "Australia"), ("ZL", "New Zealand"), ("VE", "Canada"),
    ("VA", "Canada"), ("JA", "Japan"), ("JH", "Japan"), ("JR", "Japan"),
    ("G", "England (UK)"), ("M", "England (UK)"), ("W", "United States"), ("K", "United States"),
    ("N", "United States"), ("AA", "United States"),
]

def ham_solar_report():
    """Fetch live HF propagation and solar weather from HamQSL XML."""
    url = "https://www.hamqsl.com/solarxml.php"
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "RevenantOS-Ham/21.2"})
        with urllib.request.urlopen(req, timeout=10) as resp:
            xml_bytes = resp.read(100_000)
        root = ET.fromstring(xml_bytes)
        sd = root.find("solardata")
        if sd is None:
            return "Could not parse HamQSL solar XML."
        def g(tag):
            el = sd.find(tag)
            return el.text.strip() if el is not None and el.text else "N/A"
        lines = [
            f"Solar Report (Updated: {g('updated')}):",
            f"  SFI: {g('solarflux')} | Sunspots: {g('sunspots')} | A-Index: {g('aindex')} | K-Index: {g('kindex')}",
            f"  X-Ray: {g('xray')} | Geomag: {g('geomagfield')} | Noise: {g('signalnoise')}",
            "  HF Band Conditions:"
        ]
        calc = sd.find("calculatedconditions")
        if calc is not None:
            for band in calc.findall("band"):
                bname = band.attrib.get("name", "?")
                btime = band.attrib.get("time", "?")
                cond = (band.text or "?").strip()
                lines.append(f"    - {bname} ({btime}): {cond}")
        return "\n".join(lines)
    except Exception as e:
        return f"Solar propagation fetch error (requires internet): {e}"

def maidenhead_to_latlon(grid):
    """Convert 4, 6, or 8-char Maidenhead grid locator to (lat, lon)."""
    g = re.sub(r'[^A-Za-z0-9]', '', grid.strip()).upper()
    if len(g) < 4 or not ('A' <= g[0] <= 'R' and 'A' <= g[1] <= 'R' and g[2].isdigit() and g[3].isdigit()):
        raise ValueError(f"Invalid Maidenhead grid locator: {grid}")
    lon = (ord(g[0]) - ord('A')) * 20.0 - 180.0 + int(g[2]) * 2.0
    lat = (ord(g[1]) - ord('A')) * 10.0 - 90.0 + int(g[3]) * 1.0
    lon_step, lat_step = 2.0, 1.0
    if len(g) >= 6 and 'A' <= g[4] <= 'X' and 'A' <= g[5] <= 'X':
        lon_step, lat_step = 2.0 / 24.0, 1.0 / 24.0
        lon += (ord(g[4]) - ord('A')) * lon_step
        lat += (ord(g[5]) - ord('A')) * lat_step
    if len(g) >= 8 and g[6].isdigit() and g[7].isdigit():
        lon_step /= 10.0
        lat_step /= 10.0
        lon += int(g[6]) * lon_step
        lat += int(g[7]) * lat_step
    return lat + lat_step / 2.0, lon + lon_step / 2.0

def ham_grid_distance(grid1, grid2=None):
    """Calculate lat/lon, great-circle distance (km/mi), and beam azimuth between Maidenhead grids."""
    try:
        lat1, lon1 = maidenhead_to_latlon(grid1)
    except ValueError as e:
        return str(e)
    if not grid2:
        return f"Grid {grid1.upper()} -> Lat: {lat1:.4f}°, Lon: {lon1:.4f}°"
    try:
        lat2, lon2 = maidenhead_to_latlon(grid2)
    except ValueError as e:
        return str(e)
    r_km = 6371.0
    phi1, phi2 = math.radians(lat1), math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dlmb = math.radians(lon2 - lon1)
    a = math.sin(dphi / 2) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(dlmb / 2) ** 2
    km = r_km * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
    miles = km * 0.621371
    y = math.sin(dlmb) * math.cos(phi2)
    x = math.cos(phi1) * math.sin(phi2) - math.sin(phi1) * math.cos(phi2) * math.cos(dlmb)
    sp_brg = (math.degrees(math.atan2(y, x)) + 360.0) % 360.0
    lp_brg = (sp_brg + 180.0) % 360.0
    return (
        f"Path {grid1.upper()} ({lat1:.2f}, {lon1:.2f}) -> {grid2.upper()} ({lat2:.2f}, {lon2:.2f}):\n"
        f"  Distance: {km:.1f} km ({miles:.1f} mi)\n"
        f"  Short-Path Azimuth: {sp_brg:.1f}° | Long-Path Azimuth: {lp_brg:.1f}°"
    )

def ham_band_calc(query):
    """Offline UK Ofcom/Region 1 band plan lookup & dipole/vertical antenna cut calculator."""
    q = query.strip().lower()
    if not q:
        return "Usage: /band <band_or_MHz> (e.g. /band 20m, /band 2m, /band 7.100)"
    notes = ""
    alloc = ""
    freq_mhz = None
    if q in HAM_BANDS_R1:
        alloc, freq_mhz, notes = HAM_BANDS_R1[q]
    else:
        try:
            freq_mhz = float(q.replace("mhz", "").strip())
        except ValueError:
            return f"Unknown band or frequency '{query}'. Try 160m..70cm or a MHz value like 14.074."
    if freq_mhz <= 0:
        return "Frequency must be positive."
    wl_m = 299.792458 / freq_mhz
    dipole_m = 142.5 / freq_mhz
    leg_m = dipole_m / 2.0
    vert_m = 71.25 / freq_mhz
    lines = [f"Frequency: {freq_mhz:.4f} MHz (Wavelength: {wl_m:.2f} m)"]
    if alloc:
        lines.append(f"  UK/Region 1 Allocation: {alloc}")
        lines.append(f"  Key Calling Freqs: {notes}")
    lines.append(f"  1/2-Wave Dipole Total: {dipole_m:.2f} m ({dipole_m*3.28084:.2f} ft) | Each Leg: {leg_m:.2f} m ({leg_m*3.28084:.2f} ft)")
    lines.append(f"  1/4-Wave Vertical / Radial: {vert_m:.2f} m ({vert_m*3.28084:.2f} ft)")
    return "\n".join(lines)

def ham_callsign_lookup(callsign, allow_online=True):
    """Resolve callsign DXCC country/region offline, with optional online lookup."""
    clean = re.sub(r'[^A-Z0-9/]', '', callsign.strip().upper())
    if not clean:
        return "Usage: /call <CALLSIGN>"
    base = sorted(clean.split('/'), key=len, reverse=True)[0]
    dxcc = "Unknown / Custom Prefix"
    for pref, country in DXCC_PREFIXES:
        if base.startswith(pref):
            dxcc = country
            break
    lines = [f"Callsign: {clean} | Offline DXCC Prefix Match: {dxcc}"]
    if allow_online:
        try:
            req = urllib.request.Request(f"https://callook.info/{urllib.parse.quote(base)}/json", headers={"User-Agent": "RevenantOS-Ham/21.2"})
            with urllib.request.urlopen(req, timeout=5) as resp:
                data = json.loads(resp.read().decode("utf-8", errors="replace"))
            if data.get("status") == "VALID":
                loc = data.get("location") or {}
                lines.append(f"  Online Lookup: {data.get('name', '')} | Class: {(data.get('current') or {}).get('operClass', '')} | Grid: {loc.get('gridsquare', '')} | QTH: {loc.get('line2', '')}")
        except Exception:
            pass
    return "\n".join(lines)

def ham_log_qso(args_str, log_dir=HAM_LOGS_DIR):
    """Log a QSO to standard ADIF 3.1 (.adi) file or list recent logged QSOs."""
    os.makedirs(log_dir, exist_ok=True)
    adi_path = os.path.join(log_dir, "revenant_field_log.adi")
    s = args_str.strip()
    if not s or s.lower() == "list":
        if not os.path.isfile(adi_path):
            return f"No QSOs logged yet. Log one with: /qso <CALL> <FREQ_MHz> <MODE> [RST] [NOTES]"
        with open(adi_path, 'r', encoding='utf-8', errors='ignore') as f:
            records = [r.strip() for r in f.read().split("<EOR>") if "<CALL:" in r]
        if not records:
            return "ADIF log file exists but contains 0 QSOs."
        return f"Last {min(10, len(records))} QSO(s) in {adi_path}:\n" + "\n".join(f"  {r}" for r in records[-10:])
    parts = s.split(None, 4)
    if len(parts) < 3:
        return "Usage: /qso <CALL> <FREQ_MHz> <MODE> [RST] [NOTES] (e.g. /qso G0XYZ 14.074 FT8 -10 POTA GB-0123)"
    call = parts[0].upper()
    freq = parts[1]
    mode = parts[2].upper()
    rst = parts[3] if len(parts) >= 4 else ("599" if mode in ("CW", "FT8", "FT4", "JS8", "PSK31") else "59")
    notes = parts[4] if len(parts) >= 5 else ""
    qso_date = time.strftime("%Y%m%d", time.gmtime())
    time_on = time.strftime("%H%M%S", time.gmtime())
    def adif_f(tag, val):
        return f"<{tag}:{len(val)}>{val}"
    rec = (
        f"{adif_f('CALL', call)} {adif_f('QSO_DATE', qso_date)} {adif_f('TIME_ON', time_on)} "
        f"{adif_f('FREQ', freq)} {adif_f('MODE', mode)} {adif_f('RST_SENT', rst)} {adif_f('RST_RCVD', rst)}"
    )
    if notes:
        rec += f" {adif_f('COMMENT', notes)}"
    rec += " <EOR>\n"
    write_header = not os.path.isfile(adi_path) or os.path.getsize(adi_path) == 0
    with open(adi_path, 'a', encoding='utf-8') as f:
        if write_header:
            f.write("Revenant OS Portable Field Log\n<ADIF_VER:5>3.1.4\n<PROGRAMID:11>Revenant-OS\n<EOH>\n")
        f.write(rec)
    return f"Logged QSO to {adi_path}:\n  {rec.strip()}"

def ham_rig_sweep():
    """Inspect attached USB CAT interfaces, RTL-SDR dongles, Hamlib, and FT8 clock sync."""
    cmds = [
        ("Serial / CAT Interfaces", "ls -l /dev/ttyUSB* /dev/ttyACM* /dev/rfcomm* 2>/dev/null || echo 'No USB serial/CAT devices found'"),
        ("USB Radio / SDR Devices", "lsusb 2>/dev/null | grep -iE 'rtl|2832|sdr|ftdi|cp210|ch34|prolific|icom|yaesu|kenwood|digirig|c-media' || echo 'No matched radio USB IDs'"),
        ("Hamlib (rigctl)", "rigctl --version 2>/dev/null || echo 'rigctl not installed (run sudo revenant-update)'"),
        ("Clock Sync (FT8)", "chronyc tracking 2>/dev/null | head -n 6 || timedatectl status 2>/dev/null | head -n 6 || true"),
    ]
    out = []
    for title, cmd in cmds:
        try:
            res = subprocess.check_output(cmd, shell=True, stderr=subprocess.DEVNULL, text=True, timeout=5).strip()
            if res:
                out.append(f"=== {title} ===\n{res}")
        except Exception:
            pass
    return "\n\n".join(out)

def expand_file_mentions(text):
    """Expand @/path, @~/path, or @./path tokens into attached file contents."""
    matches = re.findall(r'(?:^|\s)@((?:/|~/|\./)[^\s]+)', text)
    if not matches:
        return text
    attachments = []
    seen = set()
    for raw_path in matches:
        exp = os.path.expanduser(raw_path)
        if exp in seen or not os.path.isfile(exp):
            continue
        seen.add(exp)
        try:
            with open(exp, 'r', errors='ignore') as f:
                content = f.read(4000)
            print(f"{GREEN}[Attached @{raw_path} ({len(content)} chars)]{RESET}")
            attachments.append(f"[Attached File: {exp}]\n{content}")
        except Exception as e:
            print(f"{YELLOW}[!] Could not read @{raw_path}: {e}{RESET}")
    if attachments:
        return text + "\n\n" + "\n\n".join(attachments)
    return text

def execute_tool(action_type, payload):
    global KAMIKAZE_MODE
    if action_type == "EXEC":
        cmd = payload.strip()
        safe_disp = sanitize_display(cmd)
        if is_destructive_command(cmd):
            print(f"\n{RED}{BOLD}⚠️  DESTRUCTIVE COMMAND BLOCKED BY SAFETY GUARDRAIL:{RESET} {CYAN}{safe_disp}{RESET}")
            confirm = input(f"{RED}Type YES in capitals to override and execute: {RESET}").strip()
            if confirm != "YES":
                print(f"{GREEN}Destructive command cancelled.{RESET}")
                return "Destructive command blocked by safety guardrail."
            try:
                proc = subprocess.run(cmd, shell=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=60)
                output = proc.stdout.strip()
                print(f"{DIM}{output}{RESET}\n")
                return f"Exit code {proc.returncode}\nOutput:\n{output}"
            except subprocess.TimeoutExpired:
                print(f"{RED}[Command timed out after 60s]{RESET}")
                return "Command timed out after 60 seconds."
            except Exception as e:
                return f"Error executing command: {e}"
        if KAMIKAZE_MODE:
            print(f"\n{RED}{BOLD}⚡ Auto-Executing (Kamikaze):{RESET} {CYAN}{safe_disp}{RESET}")
            try:
                proc = subprocess.run(cmd, shell=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=60)
                output = proc.stdout.strip()
                print(f"{DIM}{output}{RESET}\n")
                return f"Exit code {proc.returncode}\nOutput:\n{output}"
            except subprocess.TimeoutExpired:
                print(f"{RED}[Command timed out after 60s]{RESET}")
                return "Command timed out after 60 seconds."
            except Exception as e:
                return f"Error executing command: {e}"
        else:
            print(f"\n{YELLOW}{BOLD}▶ Proposed Action:{RESET} {CYAN}{safe_disp}{RESET}")
            choice = input(f"{YELLOW}Execute? [Y/n/edit]: {RESET}").strip().lower()
            if choice in ('', 'y', 'yes'):
                try:
                    proc = subprocess.run(cmd, shell=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=60)
                    output = proc.stdout.strip()
                    print(f"{DIM}{output}{RESET}\n")
                    return f"Exit code {proc.returncode}\nOutput:\n{output}"
                except subprocess.TimeoutExpired:
                    print(f"{RED}[Command timed out after 60s]{RESET}")
                    return "Command timed out after 60 seconds."
                except Exception as e:
                    return f"Error executing command: {e}"
            elif choice == 'edit':
                new_cmd = input(f"{YELLOW}Edit command: {RESET}").strip()
                if new_cmd:
                    return execute_tool("EXEC", new_cmd)
                return "Command cancelled."
            else:
                print(f"{RED}Command cancelled by user.{RESET}")
                return "Command rejected by user."

    elif action_type == "READ":
        path = payload.strip()
        if not os.path.exists(path):
            return f"Error: File {path} does not exist."
        try:
            with open(path, 'r', errors='ignore') as f:
                content = f.read(4000)
            print(f"{GREEN}[Read {sanitize_display(path)} ({len(content)} chars)]{RESET}")
            return f"Contents of {path}:\n{content}"
        except Exception as e:
            return f"Error reading {path}: {e}"

    elif action_type == "WRITE":
        parts = payload.split('|', 1)
        if len(parts) == 2:
            path, content = parts[0].strip(), parts[1].strip()
            if not KAMIKAZE_MODE:
                preview = sanitize_display(content[:200]) + ("..." if len(content) > 200 else "")
                print(f"\n{YELLOW}{BOLD}▶ Proposed File Write:{RESET} {CYAN}{sanitize_display(path)}{RESET}")
                print(f"{DIM}{preview}{RESET}")
                choice = input(f"{YELLOW}Write file? [Y/n]: {RESET}").strip().lower()
                if choice not in ('', 'y', 'yes'):
                    print(f"{RED}File write cancelled by user.{RESET}")
                    return "File write rejected by user."
            try:
                with open(path, 'w') as f:
                    f.write(content)
                print(f"{GREEN}[Wrote to {sanitize_display(path)}]{RESET}")
                return f"Successfully written to {path}"
            except Exception as e:
                return f"Error writing to {path}: {e}"
        return "Error: Invalid WRITE syntax. Use [WRITE: filepath | content]"

    elif action_type == "FETCH":
        url = payload.strip()
        print(f"{CYAN}[Fetching {sanitize_display(url)}...]{RESET}")
        return fetch_url_text(url)

    elif action_type == "DTC":
        parts = payload.strip().split(None, 1)
        code = parts[0] if parts else ""
        make = parts[1] if len(parts) > 1 else None
        print(f"{CYAN}[Offline DTC Lookup: {sanitize_display(code)}]{RESET}")
        return lookup_dtc(code, make=make)

    elif action_type == "MANUAL":
        q = payload.strip()
        print(f"{CYAN}[Searching Workshop Manuals: {sanitize_display(q)}]{RESET}")
        return search_workshop_manuals(q)

    elif action_type == "SOLAR":
        print(f"{CYAN}[Fetching Live Solar & HF Propagation Report...]{RESET}")
        return ham_solar_report()

    elif action_type == "GRID":
        parts = payload.strip().split()
        g1 = parts[0] if parts else ""
        g2 = parts[1] if len(parts) > 1 else None
        print(f"{CYAN}[Calculating Maidenhead Grid Path: {sanitize_display(payload)}]{RESET}")
        return ham_grid_distance(g1, g2)

    elif action_type == "BAND":
        print(f"{CYAN}[Calculating Band & Antenna Specs: {sanitize_display(payload)}]{RESET}")
        return ham_band_calc(payload)

    elif action_type == "CALL":
        print(f"{CYAN}[Looking up Callsign: {sanitize_display(payload)}]{RESET}")
        return ham_callsign_lookup(payload)

    return "Unknown tool action."

def get_cloud_candidates(base_url, primary_model):
    candidates = [primary_model] if primary_model else ["auto"]
    try:
        req = urllib.request.Request(f"{base_url}/models")
        with urllib.request.urlopen(req, timeout=2) as resp:
            data = json.loads(resp.read().decode('utf-8'))
            for m in data.get("data", []):
                mid = m.get("id") if isinstance(m, dict) else str(m)
                if mid and mid not in candidates:
                    candidates.append(mid)
    except Exception:
        pass

    default_fallbacks = [
        "auto",
        "pollinations/gpt-4o",
        "pollinations/claude-3-5-sonnet",
        "opencode/qwen-2.5-coder-32b",
        "duckduckgo-web/claude-3-haiku",
        "duckduckgo-web/gpt-4o-mini",
        "cloudflare-playground/deepseek-v3"
    ]
    for m in default_fallbacks:
        if m not in candidates:
            candidates.append(m)

    return candidates[:4]

def call_model(messages, max_tokens=384):
    global current_engine
    with RawTerminalInput() as term_input:
        if current_engine == "cloud":
            conf = load_cloud_config()
            base_url = conf.get("base_url", "http://localhost:20128/v1").rstrip('/')
            url = base_url + "/chat/completions"
            api_key = conf.get("api_key", "sk-omniroute")
            primary_model = conf.get("model", "auto")

            candidates = get_cloud_candidates(base_url, primary_model)

            for idx, candidate in enumerate(candidates):
                if idx > 0:
                    prev_name = candidates[idx - 1]
                    print(f"\n{YELLOW}[*] Model '{prev_name}' busy or unresponsive. Cycling to next free candidate: {BOLD}{candidate}{RESET}...")

                payload = json.dumps({
                    "model": candidate,
                    "messages": messages,
                    "temperature": 0.5,
                    "max_tokens": max_tokens,
                    "stream": True
                }).encode('utf-8')

                req = urllib.request.Request(
                    url,
                    data=payload,
                    headers={"Content-Type": "application/json", "Authorization": f"Bearer {api_key}"}
                )

                try:
                    collected = []
                    is_sse = False
                    raw_lines = []
                    with urllib.request.urlopen(req, timeout=15) as resp:
                        for line_bytes in resp:
                            if term_input.check_cancel():
                                stop_speech()
                                raise StreamCancelled()
                            line_str = line_bytes.decode('utf-8', errors='replace').strip()
                            if not line_str or line_str.startswith(":") or line_str.startswith("event:"):
                                continue
                            if line_str.startswith("data: "):
                                is_sse = True
                                data_str = line_str[6:].strip()
                                if data_str == "[DONE]":
                                    break
                                try:
                                    chunk = json.loads(data_str)
                                    if "error" in chunk:
                                        err_msg = chunk.get("error", {}).get("message", str(chunk.get("error")))
                                        collected.append(f"[Error: {err_msg}]")
                                        continue
                                    choices = chunk.get("choices", [])
                                    if choices:
                                        delta = choices[0].get("delta", {}).get("content", "") or choices[0].get("message", {}).get("content", "") or choices[0].get("text", "")
                                        if delta:
                                            sys.stdout.write(delta)
                                            sys.stdout.flush()
                                            collected.append(delta)
                                except json.JSONDecodeError:
                                    pass
                            else:
                                raw_lines.append(line_str)

                    if not is_sse and raw_lines:
                        full_text = "\n".join(raw_lines)
                        try:
                            data = json.loads(full_text)
                            if "error" in data:
                                err_msg = data.get("error", {}).get("message", str(data.get("error")))
                                collected.append(f"[Error: {err_msg}]")
                            else:
                                choices = data.get("choices", [])
                                if choices:
                                    msg = choices[0].get("message", {}).get("content", "") or choices[0].get("text", "")
                                    if msg:
                                        print(msg)
                                        collected.append(msg)
                        except json.JSONDecodeError:
                            print(full_text)
                            collected.append(full_text)

                    if is_sse and collected:
                        print()

                    result_text = "".join(collected).strip()
                    if result_text and not result_text.startswith("[Error:"):
                        return result_text

                except StreamCancelled:
                    raise
                except Exception:
                    pass

            # Exhausted all cloud candidates without falling back to local
            print(f"\n{RED}[!] All free cloud models are currently busy or unresponsive.{RESET}")
            print(f"{YELLOW}[*] Try asking again in a moment, or type /cloud models to check available endpoints.{RESET}\n")
            return ""

        # Local Engine Mode (llama-server) - ONLY invoked when current_engine == 'local'
        payload = json.dumps({
            "model": "default",
            "messages": messages,
            "temperature": 0.5,
            "max_tokens": max_tokens,
            "stream": True
        }).encode('utf-8')

        req = urllib.request.Request(
            "http://127.0.0.1:8080/v1/chat/completions",
            data=payload,
            headers={"Content-Type": "application/json"}
        )

        collected = []
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                for line in resp:
                    if term_input.check_cancel():
                        stop_speech()
                        raise StreamCancelled()
                    line = line.decode('utf-8', errors='replace').strip()
                    if not line or not line.startswith("data: "):
                        continue
                    data_str = line[6:].strip()
                    if data_str == "[DONE]":
                        break
                    try:
                        chunk = json.loads(data_str)
                        delta = chunk.get("choices", [{}])[0].get("delta", {}).get("content", "")
                        if delta:
                            sys.stdout.write(delta)
                            sys.stdout.flush()
                            collected.append(delta)
                    except json.JSONDecodeError:
                        pass
            print()
            return "".join(collected).strip()
        except StreamCancelled:
            raise
        except Exception as e:
            print(f"\n{RED}[!] Local neural engine error: {e}{RESET}")
            return ""

def print_banner():
    p = PERSONAS.get(current_mode, PERSONAS["general"])
    col = p["color"]
    os.system('clear')
    print(f"{col}{BOLD}=========================================================={RESET}")
    print(f"{col}{BOLD}    REVENANT OS - AUTONOMOUS FIELD AGENT ({p['name'].upper()})   {RESET}")
    print(f"{col}{BOLD}=========================================================={RESET}")
    telem = get_system_telemetry()
    if telem:
        print(f"{DIM}{telem}{RESET}")
    eng_str = f"{GREEN}Local 3B (Offline){RESET}" if current_engine == "local" else f"{CYAN}OmniRoute / Cloud{RESET}"
    voice_str = f"{GREEN}Voice: ON 🔊{RESET}" if VOICE_ENABLED else f"{YELLOW}Voice: OFF 🔇{RESET}"
    predict_str = f"{GREEN}Fish Autosuggest Active{RESET}" if PROMPT_TOOLKIT_AVAILABLE else f"{DIM}Readline Mode{RESET}"
    kami_str = f"{RED}{BOLD}⚡ KAMIKAZE ACTIVE{RESET}" if KAMIKAZE_MODE else f"{DIM}Interactive [Y/n]{RESET}"
    print(f"{DIM}Engine: [{eng_str}{DIM}] | Memory: [{GREEN}OpenViking Active{RESET}{DIM}] | [{voice_str}{DIM}] | Exec: [{kami_str}{DIM}] | Mode: [{col}{p['name']}{RESET}{DIM}]{RESET}")
    print(f"{DIM}Predictive: [{predict_str}{DIM}] (Press → to accept suggestions | Press <Esc> to cancel thinking){RESET}")
    if current_engine == "cloud":
        omni_stat = f"{GREEN}ONLINE 🌐 (Free Tiers Ready){RESET}" if is_omniroute_running() else f"{YELLOW}STANDBY{RESET}"
        print(f"{CYAN}OmniRoute Web UI: http://localhost:20128 [{omni_stat}{CYAN}] (Configure free APIs in browser){RESET}")
    else:
        print(f"{CYAN}OmniRoute: Standby (Auto-boots on /cloud with out-of-the-box free tiers){RESET}")
    print(f"{DIM}Shortcuts: Ctrl+C (Copy) | Ctrl+V (Paste) | Ctrl+Z (Undo) | Ctrl+Q (Exit){RESET}")
    print(f"{DIM}Commands: /sysadmin | /kamikaze | /handsfree | /diag | /compact | /save | /skills | /help{RESET}")
    print(f"{CYAN}Tip:      Tag files inline with @/path/to/file or press <Super>+M for voice.{RESET}\n")

def run_agent_loop(initial_prompt=None, initial_mic=False):
    global VOICE_ENABLED, KAMIKAZE_MODE, HANDSFREE_MODE, BENCH_MODE, mic_requested, current_mode, current_engine, app_cfg

    # Ensure OmniRoute is stopped cleanly on exit to preserve Toughbook RAM
    atexit.register(lambda: stop_omniroute(announce=False))

    if current_engine == "cloud":
        conf = load_cloud_config()
        if "localhost:20128" in conf.get("base_url", "") or "127.0.0.1:20128" in conf.get("base_url", ""):
            start_omniroute()

    print_banner()

    history = [
        {"role": "system", "content": PERSONAS[current_mode]["prompt"]}
    ]

    slash_commands = [
        '/mechanic', '/electronics', '/sysadmin', '/ham', '/radio', '/general',
        '/kamikaze', '/kamikaze on', '/kamikaze off', '/yolo', '/auto',
        '/handsfree', '/handsfree on', '/handsfree off',
        '/dtc', '/vin', '/recalls', '/tsb', '/mot', '/mot setup',
        '/manual import', '/manual search', '/manual list', '/manual delete',
        '/charm', '/charm config', '/charm fetch',
        '/solar', '/grid', '/dist', '/band', '/call', '/qso', '/qso list', '/rig',
        '/cloud', '/cloud start', '/cloud stop', '/cloud free', '/cloud models', '/cloud model', '/cloud config', '/local',
        '/bugalugs', '/bugalugs status', '/bugalugs outbox',
        '/health', '/security', '/security leaves', '/models', '/models list', '/models benchmark',
    '/field', '/a11y', '/backup', '/bugreport', '/verify',
        '/packs', '/packs list', '/packs status', '/wizard',
        '/bench', '/bench status', '/bench help', '/ohms', '/resistor', '/smd', '/cap', '/divider', '/led', '/trace',
        '/serial', '/usb', '/part', '/chip', '/component', '/pinout', '/smdmark',
        '/formulas', '/datasheet', '/datasheet add', '/datasheet search', '/datasheet list',
        '/note', '/note add', '/note list', '/note search', '/note export',
        '/remember', '/recall', '/compact', '/save', '/load', '/sessions',
        '/skills', '/skill', '/fetch',
        '/voice', '/voice on', '/voice off', '/mute', '/unmute',
        '/mic', '/talk', '/listen', '/clear', '/sysinfo', '/hw', '/diag', '/help', 'exit', 'quit'
    ]
    for pid in PERSONAS:
        pcmd = f"/{pid}"
        if pcmd not in slash_commands:
            slash_commands.append(pcmd)

    session = None
    if PROMPT_TOOLKIT_AVAILABLE:
        try:
            session = PromptSession(
                history=FileHistory(HISTORY_PATH),
                auto_suggest=AutoSuggestFromHistory(),
                completer=WordCompleter(slash_commands, ignore_case=True, sentence=True),
                key_bindings=create_keybindings(),
                bottom_toolbar=get_bottom_toolbar,
                style=Style.from_dict({
                    'auto-suggest': '#777777 italic',
                    'prompt': '#00ff88 bold',
                    'bottom-toolbar': 'bg:#181c28 #d0d7e2',
                })
            )
        except Exception:
            session = None

    bench_completer = None
    if PROMPT_TOOLKIT_AVAILABLE:
        bench_words = [
            'cap', 'resistor', 'smd', 'ohms', 'divider', 'led', 'series-parallel',
            'trace', 'db', 'freq', 'reactance', 'battery',
            'part', 'chip', 'component', 'pinout', 'smdmark', 'formulas',
            'serial list', 'serial monitor', 'usb list',
            'note add', 'note list', 'note search', 'note export',
            'datasheet add', 'datasheet search', 'datasheet list', 'datasheet remove',
            'bench status', 'bench help', 'status', 'help', 'exit', 'quit'
        ]
        parts_db_file = os.environ.get("REVENANT_PARTS_DB", "/usr/share/revenant/electronics/parts_db.json")
        if os.path.isfile(parts_db_file):
            try:
                with open(parts_db_file, "r", encoding="utf-8") as pf:
                    pdata = json.load(pf)
                for p_entry in pdata.get("parts", []):
                    pname = p_entry.get("part")
                    if pname:
                        bench_words.append(pname)
                        bench_words.append(f"part {pname}")
            except Exception:
                pass
        bench_completer = WordCompleter(bench_words, ignore_case=True, sentence=True)

    BENCH_CMDS = {
        'cap', 'resistor', 'smd', 'ohms', 'divider', 'led', 'series-parallel',
        'trace', 'db', 'freq', 'reactance', 'battery',
        'part', 'chip', 'component', 'pinout', 'smdmark', 'formulas',
        'serial', 'usb', 'note', 'datasheet'
    }

    def get_bench_bin():
        return "/usr/local/bin/revenant-bench" if os.path.exists("/usr/local/bin/revenant-bench") else shutil.which("revenant-bench")

    def print_bench_banner():
        print(f"\n{MAGENTA}{BOLD}=== Revenant Electronics Bench Mode (Deterministic Tools) ==={RESET}")
        print(f"{DIM}Type bare commands without a slash: cap 102 | resistor red red brown gold | smd 472{RESET}")
        print(f"{DIM}  ohms 12V 20mA | divider 12V 10k 10k | led 5V 2V 20mA | part NE555 | smdmark A7{RESET}")
        print(f"{DIM}  formulas 555 | serial list | usb list | note add <text> | datasheet search <term>{RESET}")
        print(f"{CYAN}Commands: /bench help (full list) | /bench status | exit / quit / Ctrl+C to leave bench mode{RESET}\n")

    def print_bench_help():
        print(f"\n{MAGENTA}{BOLD}Bench Mode Commands (no slash needed inside bench>):{RESET}")
        print(f"  {BOLD}cap 102 | cap 100n | cap --reverse 100nF{RESET}  Capacitor codes & unit conversions")
        print(f"  {BOLD}resistor red red brown gold | resistor 4k7{RESET}  4/5/6-band colour code")
        print(f"  {BOLD}smd 472 | smd 01C | smd 4R7{RESET}                SMD & EIA-96 resistor codes")
        print(f"  {BOLD}ohms 12V 20mA | ohms --v 12 --r 470{RESET}        Ohm's law & power")
        print(f"  {BOLD}divider 12V 10k 10k | divider --vin 12 --vout 3.3{RESET} Voltage divider & E24 pairs")
        print(f"  {BOLD}led 5V 2V 20mA{RESET}                             LED series resistor & wattage margin")
        print(f"  {BOLD}series-parallel | trace | db | freq | reactance | battery{RESET} Bench calculators")
        print(f"  {BOLD}part NE555 | chip LM358 | pinout 7805 | smdmark A7{RESET} Component & SMD DB lookup")
        print(f"  {BOLD}formulas [topic]{RESET}                           Searchable formulas reference")
        print(f"  {BOLD}serial list | serial monitor <port> | usb list{RESET} Hardware port inspection")
        print(f"  {BOLD}datasheet add|search|list | note add|list|search|export{RESET} PDFs & bench notes")
        print(f"  {BOLD}bench status | exit | quit | Ctrl+C{RESET}        Status or return to agent prompt\n")

    def print_bench_status(active_flag):
        pack_status = "not installed"
        packs_bin = "/usr/local/bin/revenant-packs" if os.path.exists("/usr/local/bin/revenant-packs") else shutil.which("revenant-packs")
        if packs_bin:
            rc = subprocess.run([packs_bin, "is-installed", "electronics"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode
            pack_status = "installed" if rc == 0 else "not installed"
        ser_ports = sorted(glob.glob("/dev/ttyUSB*") + glob.glob("/dev/ttyACM*") + glob.glob("/dev/ttyS*"))
        ds_count = 0
        ds_db = os.environ.get("REVENANT_DATASHEETS_DB") or os.path.expanduser("~/.revenant/datasheets.db")
        if os.path.isfile(ds_db):
            try:
                conn = sqlite3.connect(ds_db)
                ds_count = conn.execute("SELECT COUNT(*) FROM ds_meta").fetchone()[0]
                conn.close()
            except Exception:
                ds_count = 0
        print(f"\n{CYAN}{BOLD}Electronics Bench Status:{RESET}")
        print(f"  Bench mode       : {'ACTIVE (bench>)' if active_flag else 'inactive'}")
        print(f"  Electronics pack : {pack_status}")
        print(f"  Serial devices   : {', '.join(ser_ports) if ser_ports else 'none detected'}")
        print(f"  Datasheet index  : {ds_count} datasheet(s) indexed\n")

    def execute_bench_line(raw_line, in_bench_mode=False):
        try:
            tokens = shlex.split(raw_line.strip())
        except ValueError:
            tokens = raw_line.strip().split()
        if not tokens:
            return
        head = tokens[0].lower().lstrip('/')
        rest = tokens[1:]
        if head == "bench":
            if not rest:
                print_bench_help()
                return
            head = rest[0].lower().lstrip('/')
            rest = rest[1:]
        if head in ("help", "?", "-h", "--help"):
            print_bench_help()
            return
        if head == "status":
            print_bench_status(in_bench_mode)
            return

        alias_map = {"chip": "part", "component": "part", "pinout": "part"}
        subcmd = alias_map.get(head, head)
        if subcmd not in BENCH_CMDS:
            if in_bench_mode:
                matches = difflib.get_close_matches(subcmd, sorted(BENCH_CMDS), n=3, cutoff=0.4)
                print(f"\n{YELLOW}[!] Unknown bench command: '{tokens[0]}'{RESET}")
                if matches:
                    print(f"{DIM}    Did you mean: {', '.join(matches)}{RESET}")
                print(f"{DIM}    Run 'bench help' for deterministic bench commands.{RESET}")
                if '?' in raw_line or len(tokens) >= 3:
                    print(f"{CYAN}    Need AI explanation? Type 'exit' to leave bench mode and ask the Electronics persona (Revenant Local Agent).{RESET}")
                print()
            return

        bench_bin = get_bench_bin()
        if not bench_bin:
            print(f"\n{YELLOW}[!] /usr/local/bin/revenant-bench is not installed yet. Run 'sudo revenant-update' to install it.{RESET}\n")
            return
        if subcmd in ("serial", "usb", "datasheet", "note") and not rest:
            rest = ["list"]
        try:
            res = subprocess.run([bench_bin, subcmd, *rest], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=30)
            print(f"\n{CYAN}{res.stdout.strip()}{RESET}\n")
        except Exception as e:
            print(f"\n{RED}[!] Bench tool error: {e}{RESET}\n")

    pending_user_input = initial_prompt
    prefill_input = ""
    if initial_mic:
        prefill_input = handle_mic_input()

    while True:
        if mic_requested:
            mic_requested = False
            prefill_input = handle_mic_input()

        p = PERSONAS.get(current_mode, PERSONAS["general"])
        col = p["color"]

        if pending_user_input:
            user_input = pending_user_input
            pending_user_input = None
        elif HANDSFREE_MODE and not prefill_input:
            try:
                hf_raw = input(f"\n{CYAN}[Hands-Free] Press Enter to speak (5s), or type a command (/handsfree off to exit): {RESET}").strip()
                if not hf_raw:
                    transcript = handle_mic_input(auto_send=True)
                    if not transcript:
                        continue
                    user_input = transcript
                else:
                    user_input = hf_raw
            except KeyboardInterrupt:
                print(f"\n{DIM}(Ctrl+C: Copy | Type /handsfree off or Ctrl+Q to exit){RESET}")
                continue
            except EOFError:
                print(f"\n{YELLOW}Exiting Revenant Agent. Goodbye!{RESET}")
                break
        else:
            try:
                if session is not None:
                    if BENCH_MODE:
                        prompt_html = HTML("<b><ansimagenta>bench&gt;</ansimagenta></b> ")
                        user_input = session.prompt(prompt_html, default=prefill_input, completer=bench_completer).strip()
                    else:
                        prompt_html = HTML(f"<b><ansigreen>{current_mode}</ansigreen></b> ❯ ")
                        if current_mode == "mechanic":
                            prompt_html = HTML(f"<b><ansiyellow>{current_mode}</ansiyellow></b> ❯ ")
                        elif current_mode == "electronics":
                            prompt_html = HTML(f"<b><ansimagenta>{current_mode}</ansimagenta></b> ❯ ")
                        elif current_mode == "general":
                            prompt_html = HTML(f"<b><ansicyan>{current_mode}</ansicyan></b> ❯ ")
                        user_input = session.prompt(prompt_html, default=prefill_input).strip()
                    prefill_input = ""
                else:
                    if BENCH_MODE:
                        user_input = input(f"{MAGENTA}{BOLD}bench> {RESET}").strip()
                    else:
                        user_input = input(f"{col}{BOLD}{current_mode} ❯ {RESET}").strip()
                    prefill_input = ""
            except (VoiceTrigger, InterruptedError):
                mic_requested = False
                prefill_input = handle_mic_input()
                continue
            except KeyboardInterrupt:
                if mic_requested:
                    mic_requested = False
                    handle_mic_input()
                    continue
                if BENCH_MODE:
                    BENCH_MODE = False
                    print(f"\n{YELLOW}[✓] Left bench mode. Back to {current_mode} prompt.{RESET}\n")
                    continue
                print(f"\n{DIM}(Ctrl+C: Copy | Press Ctrl+Q or type exit to quit){RESET}")
                continue
            except EOFError:
                if BENCH_MODE:
                    BENCH_MODE = False
                    print(f"\n{YELLOW}[✓] Left bench mode. Back to {current_mode} prompt.{RESET}\n")
                    continue
                print(f"\n{YELLOW}Exiting Revenant Agent. Goodbye!{RESET}")
                break

        if not user_input:
            continue

        cmd_lower = user_input.lower()
        if BENCH_MODE:
            if cmd_lower in ('exit', 'quit', '/exit', '/quit', ':q'):
                BENCH_MODE = False
                print(f"\n{YELLOW}[✓] Left bench mode. Back to {current_mode} prompt.{RESET}\n")
                continue
            execute_bench_line(user_input, in_bench_mode=True)
            continue

        if cmd_lower in ('exit', 'quit', ':q'):
            stop_omniroute(announce=False)
            print(f"\n{YELLOW}Exiting Revenant Agent. Goodbye!{RESET}")
            break

        # Persona / Mode switching (supports with or without slash)
        if cmd_lower in ('/mechanic', 'mechanic', '/mech', 'mech'):
            current_mode = "mechanic"
            history[0] = {"role": "system", "content": PERSONAS["mechanic"]["prompt"]}
            print(f"\n{YELLOW}[✓] Switched to Motor Mechanic Field Specialist mode.{RESET}")
            print(f"{DIM}Automotive diagnostics, DTC OBD-II, CAN bus & engine repair loaded.{RESET}\n")
            continue
        elif cmd_lower in ('/electronics', 'electronics', '/elec', 'elec'):
            current_mode = "electronics"
            history[0] = {"role": "system", "content": PERSONAS["electronics"]["prompt"]}
            print(f"\n{MAGENTA}[✓] Switched to Electronics Specialist mode.{RESET}")
            print(f"{DIM}Circuit board diagnostics, multimeter test points & microcontrollers loaded.{RESET}\n")
            continue
        elif cmd_lower in ('/sysadmin', 'sysadmin', '/sys', 'sys'):
            current_mode = "sysadmin"
            history[0] = {"role": "system", "content": PERSONAS["sysadmin"]["prompt"]}
            print(f"\n{GREEN}[✓] Switched to Field Linux Systems Administrator mode.{RESET}")
            print(f"{DIM}System recovery, network analysis, disk repair & serial comms loaded.{RESET}\n")
            continue
        elif cmd_lower in ('/ham', 'ham', '/radio', 'radio'):
            current_mode = "ham"
            history[0] = {"role": "system", "content": PERSONAS["ham"]["prompt"]}
            print(f"\n{CYAN}[✓] Switched to Amateur Radio Field Operator mode (UK Ofcom / Region 1).{RESET}")
            print(f"{DIM}Commands: /solar | /grid | /dist | /band | /call | /qso | /rig loaded.{RESET}\n")
            continue
        elif cmd_lower in ('/general', 'general', '/coder', 'coder', '/ai', 'ai'):
            current_mode = "general"
            history[0] = {"role": "system", "content": PERSONAS["general"]["prompt"]}
            print(f"\n{CYAN}[✓] Switched to General Field Assistant mode.{RESET}\n")
            continue
        elif cmd_lower.startswith('/mode '):
            target = cmd_lower.split('/mode ', 1)[1].strip()
            if target in PERSONAS:
                current_mode = target
                history[0] = {"role": "system", "content": PERSONAS[target]["prompt"]}
                print(f"\n{PERSONAS[target]['color']}[✓] Switched to {PERSONAS[target]['name']} mode.{RESET}\n")
            else:
                print(f"{RED}[!] Unknown mode: {target}. Available: general, mechanic, electronics, sysadmin, ham{RESET}\n")
            continue

        # Kamikaze / Autonomous execution mode (supports with or without slash)
        elif cmd_lower in ('/kamikaze on', 'kamikaze on', '/auto on', 'auto on', '/yolo on', 'yolo on'):
            KAMIKAZE_MODE = True
            app_cfg['kamikaze_mode'] = True
            save_config(app_cfg)
            print(f"\n{RED}{BOLD}[⚡] Kamikaze Mode ENABLED!{RESET} {YELLOW}Agent will auto-execute all tool steps without confirmation prompts.{RESET}\n")
            continue
        elif cmd_lower in ('/kamikaze off', 'kamikaze off', '/auto off', 'auto off', '/yolo off', 'yolo off'):
            KAMIKAZE_MODE = False
            app_cfg['kamikaze_mode'] = False
            save_config(app_cfg)
            print(f"\n{GREEN}[✓] Kamikaze Mode DISABLED.{RESET} {DIM}Interactive per-step confirmation [Y/n] restored.{RESET}\n")
            continue
        elif cmd_lower in ('/kamikaze', 'kamikaze', '/yolo', 'yolo', '/auto', 'auto'):
            KAMIKAZE_MODE = not KAMIKAZE_MODE
            app_cfg['kamikaze_mode'] = KAMIKAZE_MODE
            save_config(app_cfg)
            state = f"{RED}{BOLD}ENABLED ⚡ (Autonomous){RESET}" if KAMIKAZE_MODE else f"{GREEN}DISABLED [Y/n] (Interactive){RESET}"
            print(f"\n{CYAN}[*] Kamikaze Mode is now {state}.{RESET}\n")
            continue

        # Engine switching: OmniRoute / Cloud vs Local
        elif cmd_lower in ('/cloud', '/omniroute', '/cloud on', '/cloud start', '/omniroute start'):
            current_engine = "cloud"
            conf = load_cloud_config()
            print(f"\n{CYAN}[✓] Switched to OmniRoute / Cloud Engine.{RESET}")
            if "localhost:20128" in conf.get("base_url", "") or "127.0.0.1:20128" in conf.get("base_url", ""):
                start_omniroute()
            print(f"{DIM}Endpoint: {conf['base_url']} | Model: {conf['model']}{RESET}")
            print(f"{CYAN}OmniRoute Web UI: http://localhost:20128 (Configure free APIs in browser){RESET}")
            print(f"{DIM}(Type /local to return to offline CPU, /cloud stop to shut down server, or /cloud config){RESET}\n")
            continue
        elif cmd_lower in ('/cloud stop', '/cloud off', '/omniroute stop'):
            stop_omniroute()
            current_engine = "local"
            print(f"\n{GREEN}[✓] OmniRoute server stopped. Switched to Offline Local Neural Engine (Qwen 2.5 Coder 3B).{RESET}\n")
            continue
        elif cmd_lower in ('/cloud free', '/cloud setup-free', '/omniroute free'):
            print(f"\n{CYAN}{BOLD}[*] Initializing Out-of-the-Box Free Providers for OmniRoute...{RESET}")
            setup_script = "/usr/local/bin/omniroute-setup-free"
            if os.path.exists(setup_script):
                subprocess.run(["bash", setup_script])
            if not is_omniroute_running():
                start_omniroute(wait_for_ready=True)
            conf = load_cloud_config()
            conf['model'] = 'auto'
            save_cloud_config(conf)
            current_engine = "cloud"
            print(f"{GREEN}[✓] Free-tier auto-routing active! Engine switched to Cloud (model: auto).{RESET}")
            print(f"{CYAN}OmniRoute Web UI: http://localhost:20128 | Type /cloud models to view models{RESET}\n")
            continue
        elif cmd_lower in ('/cloud models', '/omniroute models', '/models'):
            if not is_omniroute_running():
                print(f"\n{YELLOW}[!] OmniRoute is not running. Starting it now...{RESET}")
                start_omniroute(wait_for_ready=True)
            conf = load_cloud_config()
            base_url = conf.get("base_url", "http://localhost:20128/v1").rstrip('/')
            print(f"\n{CYAN}{BOLD}[*] Querying models from {base_url}/models...{RESET}")
            try:
                req = urllib.request.Request(f"{base_url}/models")
                with urllib.request.urlopen(req, timeout=5) as resp:
                    data = json.loads(resp.read().decode('utf-8'))
                    models_list = data.get("data", [])
                    if models_list:
                        print(f"{GREEN}[✓] Available Models in OmniRoute:{RESET}")
                        for m in models_list:
                            m_id = m.get("id", str(m))
                            active_mark = f" {GREEN}(active){RESET}" if m_id == conf.get("model") else ""
                            print(f"  - {BOLD}{m_id}{RESET}{active_mark}")
                        print(f"\n{DIM}To select a model: /cloud model <name> (e.g. /cloud model auto){RESET}\n")
                    else:
                        print(f"{YELLOW}[!] No models reported by OmniRoute yet. Run /cloud free to load free providers.{RESET}\n")
            except Exception as e:
                print(f"{RED}[!] Failed to query OmniRoute models: {e}{RESET}\n")
            continue
        elif cmd_lower.startswith('/cloud model ') or cmd_lower.startswith('/cloud set-model '):
            parts = user_input.split(None, 2)
            if len(parts) >= 3:
                target_model = parts[2].strip()
                conf = load_cloud_config()
                conf['model'] = target_model
                save_cloud_config(conf)
                print(f"\n{GREEN}[✓] OmniRoute cloud model set to: {BOLD}{target_model}{RESET}\n")
            else:
                print(f"\n{YELLOW}Usage: /cloud model <model_name> (e.g. /cloud model auto){RESET}\n")
            continue
        elif cmd_lower.startswith('/cloud config') or cmd_lower.startswith('/cloud setup'):
            conf = load_cloud_config()
            print(f"\n{CYAN}{BOLD}--- OmniRoute / Cloud Settings ---{RESET}")
            new_url = input(f"Base URL [{conf['base_url']}]: ").strip()
            if new_url:
                conf['base_url'] = new_url
            new_key = input(f"API Key (or Enter for default): ").strip()
            if new_key:
                conf['api_key'] = new_key
            new_model = input(f"Model [{conf['model']}]: ").strip()
            if new_model:
                conf['model'] = new_model
            save_cloud_config(conf)
            print(f"{GREEN}[✓] OmniRoute / Cloud configuration updated and saved.{RESET}\n")
            continue
        elif cmd_lower == '/local':
            current_engine = "local"
            stop_omniroute()
            print(f"\n{GREEN}[✓] Switched to Offline Local Neural Engine (Qwen 2.5 Coder 3B). OmniRoute stopped.{RESET}\n")
            continue

        # Memory commands
        elif cmd_lower.startswith('/remember '):
            fact = user_input[10:].strip()
            if remember_fact(fact):
                print(f"{GREEN}[✓] Saved to OpenViking memory:{RESET} \"{fact}\"\n")
            else:
                print(f"{RED}[!] Could not save memory.{RESET}\n")
            continue
        elif cmd_lower.startswith('/recall '):
            term = user_input[8:].strip()
            recalled = query_openviking(term)
            if recalled:
                print(f"\n{GREEN}{BOLD}Recalled Memory for '{term}':{RESET}\n{recalled}\n")
            else:
                print(f"\n{YELLOW}[No memories found matching '{term}']{RESET}\n")
            continue

        # Voice talkback toggling
        elif cmd_lower in ('/voice on', '/unmute'):
            VOICE_ENABLED = True
            app_cfg['voice_enabled'] = True
            save_config(app_cfg)
            print(f"\n{GREEN}[✓] Voice talkback is now ENABLED 🔊 (Saved to preferences).{RESET}\n")
            speak_text("Voice talkback enabled.")
            continue
        elif cmd_lower in ('/voice off', '/mute'):
            VOICE_ENABLED = False
            stop_speech()
            app_cfg['voice_enabled'] = False
            save_config(app_cfg)
            print(f"\n{YELLOW}[✓] Voice talkback is now MUTED 🔇 (Saved to preferences).{RESET}\n")
            continue
        elif cmd_lower == '/voice':
            VOICE_ENABLED = not VOICE_ENABLED
            app_cfg['voice_enabled'] = VOICE_ENABLED
            save_config(app_cfg)
            if not VOICE_ENABLED:
                stop_speech()
            state = f"{GREEN}ENABLED 🔊{RESET}" if VOICE_ENABLED else f"{YELLOW}MUTED 🔇{RESET}"
            print(f"\n{CYAN}[*] Voice talkback is now {state}. (Saved to preferences){RESET}\n")
            if VOICE_ENABLED:
                speak_text("Voice talkback enabled.")
            continue

        # Utility commands
        elif cmd_lower in ('/mic', '/talk', '/listen'):
            prefill_input = handle_mic_input()
            continue
        elif cmd_lower in ('/handsfree on', 'handsfree on'):
            HANDSFREE_MODE = True
            VOICE_ENABLED = True
            app_cfg['voice_enabled'] = True
            save_config(app_cfg)
            print(f"\n{GREEN}[✓] Hands-Free Workshop Mode ENABLED (Voice talkback ON).{RESET}\n")
            speak_text("Hands free workshop mode enabled.")
            continue
        elif cmd_lower in ('/handsfree off', 'handsfree off'):
            HANDSFREE_MODE = False
            print(f"\n{YELLOW}[✓] Hands-Free Workshop Mode DISABLED.{RESET}\n")
            continue
        elif cmd_lower in ('/handsfree', 'handsfree'):
            HANDSFREE_MODE = not HANDSFREE_MODE
            if HANDSFREE_MODE:
                VOICE_ENABLED = True
                app_cfg['voice_enabled'] = True
                save_config(app_cfg)
            state = f"{GREEN}ENABLED{RESET}" if HANDSFREE_MODE else f"{YELLOW}DISABLED{RESET}"
            print(f"\n{CYAN}[*] Hands-Free Workshop Mode is now {state}.{RESET}\n")
            continue
        elif cmd_lower == '/compact':
            if len(history) <= 4:
                print(f"{YELLOW}[*] Conversation is already compact ({len(history)} messages).{RESET}\n")
                continue
            print(f"{CYAN}[*] Compacting older conversation turns...{RESET}")
            older = history[1:-2]
            convo_dump = "\n".join(f"{m['role']}: {m['content'][:400]}" for m in older)
            summary_prompt = [
                {"role": "system", "content": "Summarize the key findings, commands run, and current state in 4 concise bullet points."},
                {"role": "user", "content": convo_dump[:3000]}
            ]
            summary = ""
            try:
                summary = call_model(summary_prompt, max_tokens=220)
            except Exception:
                summary = ""
            if not summary:
                summary = "\n".join(f"- {m['role']}: {m['content'][:120]}" for m in older[-4:])
            history = [history[0], {"role": "assistant", "content": f"[Compacted Session Summary]\n{summary}"}] + history[-2:]
            print(f"{GREEN}[✓] Context compacted to {len(history)} messages.{RESET}\n")
            continue
        elif cmd_lower.startswith('/save'):
            os.makedirs(SESSIONS_DIR, exist_ok=True)
            raw_name = user_input[5:].strip() or time.strftime("session_%Y%m%d_%H%M%S")
            safe_name = re.sub(r'[^a-zA-Z0-9_-]', '_', raw_name)
            sess_path = os.path.join(SESSIONS_DIR, f"{safe_name}.json")
            with open(sess_path, 'w') as f:
                json.dump({"mode": current_mode, "engine": current_engine, "history": history}, f, indent=2)
            print(f"{GREEN}[✓] Session saved as '{safe_name}'.{RESET}\n")
            continue
        elif cmd_lower.startswith('/load '):
            raw_name = user_input[6:].strip()
            safe_name = re.sub(r'[^a-zA-Z0-9_-]', '_', raw_name)
            sess_path = os.path.join(SESSIONS_DIR, f"{safe_name}.json")
            if not os.path.isfile(sess_path):
                print(f"{RED}[!] Session '{safe_name}' not found. Run /sessions to list saved sessions.{RESET}\n")
                continue
            with open(sess_path, 'r') as f:
                data = json.load(f)
            current_mode = data.get("mode", current_mode)
            history = data.get("history", history)
            print(f"{GREEN}[✓] Loaded session '{safe_name}' ({len(history)} messages, mode: {current_mode}).{RESET}\n")
            continue
        elif cmd_lower == '/sessions':
            os.makedirs(SESSIONS_DIR, exist_ok=True)
            files = sorted(glob.glob(os.path.join(SESSIONS_DIR, "*.json")))
            if files:
                print(f"\n{CYAN}{BOLD}Saved Sessions:{RESET}")
                for fp in files:
                    print(f"  - {os.path.splitext(os.path.basename(fp))[0]}")
                print()
            else:
                print(f"\n{YELLOW}[No saved sessions yet. Use /save <name>]{RESET}\n")
            continue
        elif cmd_lower == '/skills':
            found = sorted(glob.glob(os.path.join(SKILLS_DIR, "*", "SKILL.md")))
            if found:
                print(f"\n{CYAN}{BOLD}Installed Offline Field Skills:{RESET}")
                for fp in found:
                    print(f"  - {os.path.basename(os.path.dirname(fp))}")
                print(f"\n{DIM}Load a skill into context with: /skill <name>{RESET}\n")
            else:
                print(f"\n{YELLOW}[No offline skills found in {SKILLS_DIR}]{RESET}\n")
            continue
        elif cmd_lower.startswith('/skill '):
            raw_sk = user_input[7:].strip()
            safe_sk = re.sub(r'[^a-zA-Z0-9_-]', '', raw_sk)
            sk_path = os.path.join(SKILLS_DIR, safe_sk, "SKILL.md")
            if os.path.isfile(sk_path):
                with open(sk_path, 'r', errors='ignore') as f:
                    sk_text = f.read(4000)
                history.append({"role": "user", "content": f"[Loaded Offline Skill: {safe_sk}]\n{sk_text}"})
                print(f"{GREEN}[✓] Loaded offline skill '{safe_sk}' into conversation context.{RESET}\n")
            else:
                print(f"{RED}[!] Skill '{safe_sk}' not found. Run /skills to list available skills.{RESET}\n")
            continue
        elif cmd_lower.startswith('/fetch '):
            url = user_input[7:].strip()
            fetched = fetch_url_text(url)
            print(f"\n{CYAN}{BOLD}Fetched {sanitize_display(url)}:{RESET}\n{fetched[:800]}\n")
            history.append({"role": "user", "content": f"[Fetched URL: {url}]\n{fetched}"})
            continue
        elif cmd_lower.startswith('/dtc'):
            parts = user_input[4:].strip().split(None, 1)
            if not parts:
                print(f"{YELLOW}Usage: /dtc <CODE> [make] (e.g. /dtc P0420 or /dtc P1336 peugeot){RESET}\n")
                continue
            code = parts[0]
            make = parts[1] if len(parts) > 1 else None
            res = lookup_dtc(code, make=make)
            print(f"\n{YELLOW}{BOLD}Offline DTC Lookup ({code.upper()}):{RESET}\n{res}\n")
            history.append({"role": "user", "content": f"[Offline DTC Database Result for {code.upper()}]\n{res}"})
            continue
        elif cmd_lower.startswith('/vin'):
            vin = user_input[4:].strip()
            if not vin:
                print(f"{YELLOW}Usage: /vin <17-char-VIN>{RESET}\n")
                continue
            res = nhtsa_decode_vin(vin)
            print(f"\n{CYAN}{BOLD}NHTSA vPIC VIN Decode:{RESET}\n{res}\n")
            history.append({"role": "user", "content": f"[NHTSA vPIC VIN Decode]\n{res}"})
            continue
        elif cmd_lower.startswith('/recalls') or cmd_lower.startswith('/tsb'):
            arg_str = user_input.split(None, 1)[1] if len(user_input.split(None, 1)) > 1 else ""
            parts = arg_str.strip().split()
            if len(parts) < 3:
                print(f"{YELLOW}Usage: /recalls <make> <model> <year> (e.g. /recalls peugeot 207 2009 or /recalls honda accord 2013){RESET}\n")
                continue
            year = parts[-1]
            make = parts[0]
            model = " ".join(parts[1:-1])
            res = nhtsa_recalls_complaints(make, model, year)
            print(f"\n{CYAN}{BOLD}{res}{RESET}\n")
            history.append({"role": "user", "content": res})
            continue
        elif cmd_lower == '/mot setup':
            conf = load_dvsa_config()
            print(f"\n{CYAN}{BOLD}--- UK DVSA MOT History API Setup (Free GOV.UK OGL) ---{RESET}")
            print(f"{DIM}Register at: https://documentation.history.mot.api.gov.uk/{RESET}")
            cid = input(f"Client ID [{conf.get('client_id', '')}]: ").strip() or conf.get('client_id', '')
            csec = input(f"Client Secret [{'***' if conf.get('client_secret') else ''}]: ").strip() or conf.get('client_secret', '')
            akey = input(f"API Key (X-API-Key) [{'***' if conf.get('api_key') else ''}]: ").strip() or conf.get('api_key', '')
            turl = input(f"OAuth2 Token URL [{conf.get('token_url', 'https://login.microsoftonline.com/<tenantId>/oauth2/v2.0/token')}]: ").strip() or conf.get('token_url', '')
            save_dvsa_config({"client_id": cid, "client_secret": csec, "api_key": akey, "token_url": turl})
            print(f"{GREEN}[✓] DVSA MOT credentials saved (0600) to {DVSA_CONF_PATH}.{RESET}\n")
            continue
        elif cmd_lower.startswith('/mot'):
            reg = user_input[4:].strip()
            if not reg:
                print(f"{YELLOW}Usage: /mot <UK_REG> or /mot setup{RESET}\n")
                continue
            res = dvsa_mot_lookup(reg)
            print(f"\n{CYAN}{BOLD}UK DVSA MOT Lookup:{RESET}\n{res}\n")
            if "not configured yet" not in res:
                history.append({"role": "user", "content": res})
            continue
        elif cmd_lower.startswith('/manual'):
            sub = user_input[7:].strip()
            if sub.lower().startswith('import '):
                rest = sub[7:].strip()
                parts = rest.rsplit(None, 1) if (len(rest.split()) >= 2 and not os.path.exists(rest)) else [rest]
                fpath = parts[0]
                mtag = parts[1] if len(parts) > 1 else None
                print(f"{CYAN}[*] Indexing workshop manual into local SQLite FTS5...{RESET}")
                print(f"{GREEN}{import_workshop_manual(fpath, tag=mtag)}{RESET}\n")
            elif sub.lower().startswith('search '):
                q = sub[7:].strip()
                res = search_workshop_manuals(q)
                print(f"\n{CYAN}{BOLD}Workshop Manual Search ('{q}'):{RESET}\n{res}\n")
                if "No matching" not in res and "No workshop manuals" not in res:
                    history.append({"role": "user", "content": f"[Workshop Manual Excerpts for '{q}']\n{res}"})
            elif sub.lower() == 'list':
                print(f"\n{CYAN}{BOLD}Indexed Private Workshop Manuals:{RESET}\n{list_workshop_manuals()}\n")
            elif sub.lower().startswith('delete '):
                target = sub[7:].strip()
                print(f"{YELLOW}{delete_workshop_manual(target)}{RESET}\n")
            else:
                print(f"{YELLOW}Usage: /manual import <path> [tag] | /manual search <query> | /manual list | /manual delete <tag>{RESET}\n")
            continue
        elif cmd_lower.startswith('/charm'):
            sub = user_input[6:].strip()
            conf = load_charm_config()
            if sub.lower().startswith('config '):
                new_url = sub[7:].strip().rstrip('/')
                conf['base_url'] = new_url
                save_charm_config(conf)
                print(f"{GREEN}[✓] Operation CHARM endpoint set to: {new_url}{RESET}\n")
            elif sub.lower().startswith('fetch '):
                target = sub[6:].strip()
                url = target if target.startswith('http') else f"{conf['base_url'].rstrip('/')}/{target.lstrip('/')}"
                res = fetch_url_text(url)
                print(f"\n{CYAN}{BOLD}Operation CHARM ({sanitize_display(url)}):{RESET}\n{res[:1200]}\n")
                history.append({"role": "user", "content": f"[Operation CHARM Reference: {url}]\n{res}"})
            else:
                print(f"\n{CYAN}{BOLD}Operation CHARM Connector (Factory Service Manuals 1982–2013):{RESET}")
                print(f"  Configured URL: {BOLD}{conf['base_url']}{RESET}")
                print(f"  Official P2P Archive Peer: {DIM}charm.li:17471{RESET}")
                print(f"  Commands: {BOLD}/charm config <http://local-nas-or-mirror>{RESET} | {BOLD}/charm fetch <path_or_url>{RESET}\n")
            continue
        elif cmd_lower == '/solar':
            res = ham_solar_report()
            print(f"\n{CYAN}{BOLD}{res}{RESET}\n")
            history.append({"role": "user", "content": f"[Live Solar & HF Propagation Report]\n{res}"})
            continue
        elif cmd_lower.startswith('/grid') or cmd_lower.startswith('/dist'):
            parts = user_input.split()[1:]
            if not parts:
                print(f"{YELLOW}Usage: /grid <locator> [locator2] or /dist <grid1> <grid2> (e.g. /dist IO91 FN31){RESET}\n")
                continue
            res = ham_grid_distance(parts[0], parts[1] if len(parts) > 1 else None)
            print(f"\n{CYAN}{BOLD}{res}{RESET}\n")
            history.append({"role": "user", "content": res})
            continue
        elif cmd_lower.startswith('/band'):
            q = user_input[5:].strip()
            res = ham_band_calc(q)
            print(f"\n{CYAN}{BOLD}{res}{RESET}\n")
            if "Usage:" not in res:
                history.append({"role": "user", "content": res})
            continue
        elif cmd_lower.startswith('/call'):
            cs = user_input[5:].strip()
            res = ham_callsign_lookup(cs)
            print(f"\n{CYAN}{BOLD}{res}{RESET}\n")
            if "Usage:" not in res:
                history.append({"role": "user", "content": res})
            continue
        elif cmd_lower.startswith('/qso'):
            args_str = user_input[4:].strip()
            res = ham_log_qso(args_str)
            print(f"\n{GREEN}{BOLD}{res}{RESET}\n")
            continue
        elif cmd_lower == '/rig':
            res = ham_rig_sweep()
            print(f"\n{CYAN}{BOLD}Ham CAT / SDR & Clock Sync Sweep:{RESET}\n{res}\n")
            history.append({"role": "user", "content": f"[Ham CAT / SDR & Clock Sync Sweep]\n{res}"})
            continue
        elif cmd_lower == '/clear':
            history = [{"role": "system", "content": PERSONAS[current_mode]["prompt"]}]
            print(f"{GREEN}[✓] Conversation context reset.{RESET}\n")
            continue
        elif cmd_lower in ('/sysinfo', '/hw', '/health'):
            health_bin = "/usr/local/bin/revenant-health" if os.path.exists("/usr/local/bin/revenant-health") else shutil.which("revenant-health")
            if health_bin:
                res = subprocess.run([health_bin, "--cli"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=15)
                print(f"\n{CYAN}{res.stdout.strip()}{RESET}\n")
            else:
                print(f"\n{CYAN}{BOLD}Toughbook Hardware & Serial Diagnostics:{RESET}")
                print(run_hardware_sweep())
                print()
            continue
        elif cmd_lower == '/security' or cmd_lower.startswith('/security '):
            sec_bin = "/usr/local/bin/revenant-security" if os.path.exists("/usr/local/bin/revenant-security") else shutil.which("revenant-security")
            if not sec_bin:
                print(f"\n{YELLOW}[!] /usr/local/bin/revenant-security is not installed yet. Run 'sudo revenant-update' to install it.{RESET}\n")
                continue
            sub_args = shlex.split(user_input[9:].strip()) if user_input[9:].strip() else ["--cli"]
            if sub_args and sub_args[0] == "wipe":
                subprocess.run([sec_bin, *sub_args])
            else:
                res = subprocess.run([sec_bin, *sub_args], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=15)
                print(f"\n{CYAN}{res.stdout.strip()}{RESET}\n")
            continue
        elif cmd_lower == '/models' or cmd_lower.startswith('/models '):
            mod_bin = "/usr/local/bin/revenant-models" if os.path.exists("/usr/local/bin/revenant-models") else shutil.which("revenant-models")
            if not mod_bin:
                print(f"\n{YELLOW}[!] /usr/local/bin/revenant-models is not installed yet. Run 'sudo revenant-update' to install it.{RESET}\n")
                continue
            sub_args = shlex.split(user_input[7:].strip()) if user_input[7:].strip() else ["list"]
            if sub_args[0] in ("use", "download", "delete"):
                subprocess.run([mod_bin, *sub_args])
            else:
                res = subprocess.run([mod_bin, *sub_args], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=35)
                print(f"\n{CYAN}{res.stdout.strip()}{RESET}\n")
            continue
        elif cmd_lower in ('/field', '/a11y', '/backup', '/bugreport', '/verify') or any(cmd_lower.startswith(p + ' ') for p in ('/field', '/a11y', '/backup', '/bugreport', '/verify')):
            cmd_head = cmd_lower.split()[0]
            tool_map = {
                '/field': 'revenant-field',
                '/a11y': 'revenant-a11y',
                '/backup': 'revenant-backup',
                '/bugreport': 'revenant-bugreport',
                '/verify': 'revenant-verify',
            }
            tool_name = tool_map[cmd_head]
            tool_bin = f"/usr/local/bin/{tool_name}" if os.path.exists(f"/usr/local/bin/{tool_name}") else shutil.which(tool_name)
            if not tool_bin:
                print(f"\n{YELLOW}[!] {tool_name} is not installed yet. Run 'sudo revenant-update' to install it.{RESET}\n")
                continue
            raw_arg = user_input[len(cmd_head):].strip()
            try:
                sub_args = shlex.split(raw_arg) if raw_arg else (['--help'] if cmd_head != '/bugreport' else [])
            except ValueError as e:
                print(f"\n{RED}[!] Invalid arguments: {e}{RESET}\n")
                continue
            interactive_sub = (
                (cmd_head == '/field' and sub_args and sub_args[0] in ('torch', 'maps') and ('download' in sub_args or 'torch' in sub_args))
                or (cmd_head == '/backup' and sub_args and sub_args[0] in ('usb', 'image'))
                or (cmd_head == '/bugreport' and '--preview' not in sub_args)
            )
            if interactive_sub:
                subprocess.run([tool_bin, *sub_args])
            else:
                res = subprocess.run([tool_bin, *sub_args], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=30)
                print(f"\n{CYAN}{res.stdout.strip()}{RESET}\n")
            continue
        elif cmd_lower == '/diag':
            sweep = run_hardware_sweep()
            print(f"\n{CYAN}{BOLD}Toughbook Hardware & Serial Sweep:{RESET}\n{sweep}\n")
            pending_user_input = f"Analyze this Toughbook hardware & serial diagnostic sweep and highlight any warnings, thermal/battery issues, or attached OBD/serial devices:\n\n{sweep}"
            continue
        elif cmd_lower == '/bugalugs' or cmd_lower.startswith('/bugalugs '):
            sub = user_input[9:].strip().lower()
            bugalugs_bin = "/usr/local/bin/bugalugs" if os.path.exists("/usr/local/bin/bugalugs") else shutil.which("bugalugs")
            if sub == 'outbox':
                outbox_dir = os.path.expanduser("~/Bugalugs-Outbox")
                init_bin = "/usr/local/bin/bugalugs-handoff-init" if os.path.exists("/usr/local/bin/bugalugs-handoff-init") else shutil.which("bugalugs-handoff-init")
                if not os.path.isdir(outbox_dir) and init_bin:
                    subprocess.run([init_bin, os.path.expanduser("~")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                print(f"\n{CYAN}{BOLD}Bugalugs Outbox ({outbox_dir}):{RESET}")
                if os.path.isdir(outbox_dir):
                    items = [f for f in sorted(os.listdir(outbox_dir)) if f != "README.txt"]
                    if not items:
                        print(f"  {DIM}(empty - drop logs, photos, or docs here and attach in Muse via Super+B){RESET}")
                    else:
                        for fn in items:
                            fp = os.path.join(outbox_dir, fn)
                            try:
                                st = os.stat(fp)
                                ts = time.strftime("%Y-%m-%d %H:%M", time.localtime(st.st_mtime))
                                print(f"  - {fn:<34} {st.st_size:>10} bytes  ({ts})")
                            except Exception:
                                print(f"  - {fn}")
                    print(f"  {DIM}Files are never sent automatically.{RESET}")
                    if (os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")) and shutil.which("xdg-open"):
                        subprocess.Popen(["xdg-open", outbox_dir], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                else:
                    print(f"  {YELLOW}Outbox folder not found.{RESET}")
                print()
                continue
            if sub == 'status':
                if bugalugs_bin:
                    try:
                        res = subprocess.run([bugalugs_bin, "--status"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=10)
                        print(f"\n{CYAN}{res.stdout.strip()}{RESET}\n")
                    except Exception as e:
                        print(f"\n{RED}[!] Could not run bugalugs --status: {e}{RESET}\n")
                else:
                    print(f"\n{YELLOW}[!] /usr/local/bin/bugalugs is not installed yet. Run 'sudo revenant-update' to install it.{RESET}\n")
                continue
            online_ok = False
            try:
                req = urllib.request.Request("https://muse.ai", method="HEAD")
                with urllib.request.urlopen(req, timeout=4):
                    online_ok = True
            except urllib.error.HTTPError:
                online_ok = True
            except Exception:
                online_ok = False
            if not online_ok:
                print(f"\n{YELLOW}[!] Bugalugs Online (Muse) is unreachable right now (you appear to be offline).{RESET}")
                print(f"{DIM}    This session is Revenant Local Agent (Offline - Qwen on your Toughbook), not Bugalugs in the cloud.{RESET}")
                print(f"{DIM}    Continue typing here for offline local help, or run /bugalugs status to check connectivity.{RESET}\n")
                continue
            if not (os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")):
                print(f"\n{YELLOW}[!] No graphical desktop display detected in this terminal.{RESET}")
                print(f"{DIM}    Open Bugalugs Online (Muse) from XFCE/i3 with Super+B or the desktop icon.{RESET}\n")
                continue
            if not bugalugs_bin:
                print(f"\n{RED}[!] /usr/local/bin/bugalugs was not found. Run 'sudo revenant-update' to install it.{RESET}\n")
                continue
            try:
                subprocess.Popen([bugalugs_bin], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                print(f"\n{GREEN}[✓] Launching Bugalugs Online (Muse) desktop window (https://muse.ai).{RESET}\n")
            except Exception as e:
                print(f"\n{RED}[!] Failed to launch Bugalugs Online: {e}{RESET}\n")
            continue
        elif cmd_lower == '/packs' or cmd_lower.startswith('/packs '):
            sub_args = user_input[6:].strip().split()
            if not sub_args:
                sub_args = ['status']
            packs_bin = "/usr/local/bin/revenant-packs" if os.path.exists("/usr/local/bin/revenant-packs") else shutil.which("revenant-packs")
            if not packs_bin:
                print(f"\n{YELLOW}[!] /usr/local/bin/revenant-packs is not installed yet. Run 'sudo revenant-update' to install it.{RESET}\n")
                continue
            try:
                res = subprocess.run([packs_bin, *sub_args], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=15)
                print(f"\n{CYAN}{res.stdout.strip()}{RESET}\n")
            except Exception as e:
                print(f"\n{RED}[!] Pack command error: {e}{RESET}\n")
            continue
        elif cmd_lower in ('/wizard', '/setup'):
            wiz_bin = "/usr/local/bin/revenant-first-run" if os.path.exists("/usr/local/bin/revenant-first-run") else shutil.which("revenant-first-run")
            if not wiz_bin:
                print(f"\n{YELLOW}[!] /usr/local/bin/revenant-first-run is not installed yet. Run 'sudo revenant-update' to install it.{RESET}\n")
                continue
            if os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY"):
                subprocess.Popen([wiz_bin, "--rerun"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                print(f"\n{GREEN}[✓] Launched Revenant First-Run Setup Wizard.{RESET}\n")
            else:
                subprocess.run([wiz_bin, "--rerun", "--terminal"])
            continue
        elif cmd_lower == '/bench':
            BENCH_MODE = True
            print_bench_banner()
            continue
        elif cmd_lower in ('/bench', '/ohms', '/resistor', '/smd', '/cap', '/divider', '/led', '/trace', '/serial', '/usb', '/part', '/chip', '/component', '/pinout', '/smdmark', '/formulas', '/datasheet', '/note') or any(cmd_lower.startswith(p + ' ') for p in ('/bench', '/ohms', '/resistor', '/smd', '/cap', '/divider', '/led', '/trace', '/serial', '/usb', '/part', '/chip', '/component', '/pinout', '/smdmark', '/formulas', '/datasheet', '/note')):
            execute_bench_line(user_input, in_bench_mode=False)
            continue
        elif cmd_lower.startswith('/') and cmd_lower[1:] in PERSONAS:
            new_mode = cmd_lower[1:]
            current_mode = new_mode
            app_cfg["default_mode"] = new_mode
            save_config(app_cfg)
            history = [{"role": "system", "content": PERSONAS[current_mode]["prompt"]}]
            print(f"{GREEN}[✓] Switched to {PERSONAS[current_mode]['name']} (pack persona).{RESET}\n")
            continue
        elif cmd_lower in ('/help', '/?'):
            print(f"\n{CYAN}{BOLD}Revenant Field Agent Commands:{RESET}")
            print(f"  {BOLD}/mechanic{RESET}        Switch to Automotive OBD-II DTC & CAN Bus mode")
            print(f"  {BOLD}/electronics{RESET}     Switch to Circuit Board, Multimeter & Microcontroller mode")
            print(f"  {BOLD}/sysadmin{RESET}        Switch to Linux Recovery, Network & Serial Comms mode")
            print(f"  {BOLD}/ham | /radio{RESET}    Switch to Amateur Radio Field Operator mode (Ofcom R1)")
            print(f"  {BOLD}/general{RESET}         Switch to General Computing & Scripting mode")
            print(f"  {BOLD}/kamikaze [on/off]{RESET} Toggle autonomous auto-execution (with safety guardrail)")
            print(f"  {BOLD}/handsfree [on/off]{RESET} Toggle hands-free workshop voice loop (STT + TTS)")
            print(f"  {BOLD}/voice [on/off]{RESET}   Toggle or set Piper voice talkback (persisted)")
            print(f"  {BOLD}/cloud [start/stop]{RESET} Toggle or manage OmniRoute / Cloud API (RAM-managed)")
            print(f"  {BOLD}/cloud free{RESET}         Connect verified free-tier providers (OpenCode, Pollinations, etc.)")
            print(f"  {BOLD}/cloud models{RESET}       List all available models registered in OmniRoute")
            print(f"  {BOLD}/cloud model <id>{RESET}   Switch active OmniRoute model (e.g. auto, opencode/qwen...)")
            print(f"  {BOLD}/local{RESET}           Switch to Offline Local 3B Model (shuts down OmniRoute)")
            print(f"  {BOLD}/bugalugs [status|outbox]{RESET} Open Bugalugs Online (Muse), check status, or open outbox")
            print(f"  {BOLD}/security [leaves|wipe]{RESET} Security & privacy dashboard / what leaves this machine")
            print(f"  {BOLD}/models [list|benchmark|use]{RESET} Local GGUF model manager & tok/s benchmark")
            print(f"  {BOLD}/field [maps|gps|grid|torch|firstaid|solar|power]{RESET} Offline field & navigation tools")
            print(f"  {BOLD}/a11y [status|on|off]{RESET}         Accessibility toggles (large text, contrast, Orca, font)")
            print(f"  {BOLD}/backup [usb|rescue-info|image]{RESET} Verified USB backup & read-only rescue tools")
            print(f"  {BOLD}/bugreport [--preview]{RESET}        Generate sanitised diagnostic bundle (preview before save)")
            print(f"  {BOLD}/verify [check]{RESET}                Verify installed Revenant files against OTA-SHA256SUMS")
            print(f"  {BOLD}/packs [cmd]{RESET}      Manage optional role packs (list, info, status, install)")
            print(f"  {BOLD}/wizard{RESET}           Rerun the Revenant First-Run Setup Wizard")
            print(f"  {BOLD}/bench [status|help]{RESET} Enter interactive Bench Mode (bench>) or check status")
            print(f"  {BOLD}/ohms | /resistor | /smd | /cap | /divider | /led | /trace{RESET} Deterministic electronics calculators")
            print(f"  {BOLD}/serial | /usb | /part | /smdmark | /formulas | /datasheet | /note{RESET} Serial/USB, component DB, datasheets & notes")
            print(f"  {BOLD}/hw | /health | /diag{RESET} Hardware health dashboard (/diag sends sweep to agent)")
            print(f"  {BOLD}/skills | /skill <n>{RESET} List or load offline field skill packs")
            print(f"  {BOLD}/dtc <code [make]>{RESET} Offline 28,220+ OBD-II / OEM fault code lookup")
            print(f"  {BOLD}/vin <VIN>{RESET}         Decode VIN via free NHTSA vPIC API")
            print(f"  {BOLD}/recalls <mk md yr>{RESET} Check NHTSA official recalls & complaints")
            print(f"  {BOLD}/mot <reg | setup>{RESET} Query UK DVSA MOT History API")
            print(f"  {BOLD}/manual <cmd>{RESET}      Import/search your own Haynes/OEM PDFs offline")
            print(f"  {BOLD}/charm [cfg|fetch]{RESET} Connect to Operation CHARM or self-hosted mirror")
            print(f"  {BOLD}/solar | /rig{RESET}     Live HF propagation report / CAT, SDR & clock sweep")
            print(f"  {BOLD}/grid | /dist{RESET}     Maidenhead grid coords, km/mi distance & beam headings")
            print(f"  {BOLD}/band | /call{RESET}     Band plan & antenna cut calc / Callsign DXCC lookup")
            print(f"  {BOLD}/qso <call> ...{RESET}   Log portable QSOs to ADIF 3.1 (~/Ham-Logs/)")
            print(f"  {BOLD}/compact{RESET}          Summarize older turns to save local 4K context")
            print(f"  {BOLD}/save | /load | /sessions{RESET} Save and resume named troubleshooting sessions")
            print(f"  {BOLD}/fetch <url>{RESET}      Fetch a web page or datasheet into context")
            print(f"  {BOLD}@/path/to/file{RESET}    Attach a file's contents directly inside any prompt")
            print(f"  {BOLD}/remember <text>{RESET}  Save knowledge/facts into OpenViking memory")
            print(f"  {BOLD}/recall <query>{RESET}   Search OpenViking memory database")
            print(f"  {BOLD}/mic{RESET}             Record 5s query from Toughbook microphone")
            print(f"  {BOLD}/clear{RESET}           Clear conversation context")
            print(f"  {BOLD}Ctrl+Q{RESET}           Exit agent (Ctrl+C=Copy, Ctrl+V=Paste, Ctrl+Z=Undo)")
            print(f"  {BOLD}<Esc> / Ctrl+C{RESET}   Instantly cancel thinking or speech")
            print(f"  {BOLD}exit{RESET}             Exit agent\n")
            continue

        user_input = expand_file_mentions(user_input)

        # Query OpenViking for relevant memory context
        mem_context = query_openviking(user_input)
        if mem_context:
            augmented = f"{user_input}\n\n[OpenViking Relevant Memory Context:\n{mem_context}]"
        else:
            augmented = user_input

        history.append({"role": "user", "content": augmented})
        if len(history) > 12:
            history = [history[0]] + history[-10:]

        eng_label = "Local 3B" if current_engine == "local" else "OmniRoute/Cloud"
        print(f"\n{CYAN}[Revenant Agent Thinking ({eng_label})... (Press <Esc> to cancel)]{RESET}")
        try:
            response = call_model(history)
            if not response or not response.strip():
                if current_engine == "local":
                    print(f"\n{RED}[!] No response from local neural engine.{RESET}")
                    print(f"{YELLOW}[*] Check local llama-server: sudo systemctl status llama-server{RESET}\n")
                continue
            history.append({"role": "assistant", "content": response})
            speak_text(response)

            # Autonomous multi-step tool chaining loop (up to 10 rounds)
            current_resp = response
            for round_num in range(10):
                tool_matches = re.findall(r'\[(EXEC|READ|WRITE|FETCH|DTC|MANUAL|SOLAR|GRID|BAND|CALL):\s*(.*?)\]', current_resp, re.DOTALL)
                if not tool_matches:
                    break
                for action_type, payload in tool_matches:
                    result = execute_tool(action_type, payload)
                    history.append({"role": "user", "content": f"Tool execution result:\n{result}"})

                print(f"\n{CYAN}[Revenant Agent Analyzing Result... (Step {round_num + 1})]{RESET}")
                followup = call_model(history, max_tokens=384)
                if not followup or not followup.strip():
                    break
                history.append({"role": "assistant", "content": followup})
                current_resp = followup
                # If this is the concluding response with no more tool calls, speak final report!
                if not re.search(r'\[(EXEC|READ|WRITE|FETCH|DTC|MANUAL|SOLAR|GRID|BAND|CALL):\s*(.*?)\]', followup):
                    speak_text(followup)

            print()

        except (StreamCancelled, KeyboardInterrupt):
            stop_speech()
            print(f"\n{YELLOW}[!] Request cancelled by user (<Esc> / Ctrl+C).{RESET}\n")
            continue
        except urllib.error.URLError as e:
            print(f"\n{RED}[!] Cannot connect to inference engine: {e}{RESET}")
            print(f"{YELLOW}Ensure llama-server or OmniRoute is active: sudo systemctl restart llama-server{RESET}\n")
        except Exception as e:
            print(f"\n{RED}[!] Agent Error: {e}{RESET}\n")

if __name__ == '__main__':
    initial = None
    start_mic = False
    args = sys.argv[1:]
    i = 0
    while i < len(args):
        arg = args[i]
        if arg in ('--mic', '-mic', '--voice'):
            VOICE_ENABLED = True
            start_mic = True
        elif arg in ('--mode', '-m') and i + 1 < len(args):
            i += 1
            if args[i] in PERSONAS:
                current_mode = args[i]
        elif arg in ('--cloud', '-c'):
            current_engine = "cloud"
        elif arg in ('--local', '-l'):
            current_engine = "local"
        else:
            initial = " ".join(args[i:])
            break
        i += 1

    run_agent_loop(initial_prompt=initial, initial_mic=start_mic)
AGENT_EOF
chmod +x "$PATCH_ROOT/usr/local/bin/revenant-agent"

# Pre-seed OpenInterpreter config
for target_dir in "$PATCH_ROOT/etc/skel/.config/open-interpreter" "$PATCH_ROOT/home/user/.config/open-interpreter" "$PATCH_ROOT/home/revenant/.config/open-interpreter"; do
  mkdir -p "$target_dir"
  cat << 'INTERP_CFG' > "$target_dir/config.yaml"
model: "qwen2.5-coder-1.5b-instruct"
api_base: "http://127.0.0.1:8080/v1"
api_key: "sk-local-revenant"
context_window: 2048
max_tokens: 512
offline: true
INTERP_CFG
done

echo "[*] Installing Node.js v22 (v22.23.2) standalone runtime..."
NODE_TAR="$CACHE_DIR/node-v22.23.2-linux-x64.tar.xz"
if [ ! -f "$NODE_TAR" ] && [ -f "$SCRIPT_DIR/node-v22.23.2-linux-x64.tar.xz" ]; then
  NODE_TAR="$SCRIPT_DIR/node-v22.23.2-linux-x64.tar.xz"
elif [ ! -f "$NODE_TAR" ]; then
  mkdir -p "$CACHE_DIR"
  echo "[*] Downloading Node.js v22.23.2 standalone runtime..."
  wget -q --show-progress -c "https://nodejs.org/dist/v22.23.2/node-v22.23.2-linux-x64.tar.xz" -O "$CACHE_DIR/node-v22.23.2-linux-x64.tar.xz" || true
fi

if [ -f "$NODE_TAR" ]; then
  mkdir -p "$PATCH_ROOT/opt/node"
  tar -xJf "$NODE_TAR" --strip-components=1 -C "$PATCH_ROOT/opt/node" 2>/dev/null || true
  ln -sf /opt/node/bin/node "$PATCH_ROOT/usr/local/bin/node"
  ln -sf /opt/node/bin/npm "$PATCH_ROOT/usr/local/bin/npm"
  ln -sf /opt/node/bin/npx "$PATCH_ROOT/usr/local/bin/npx"

  echo "[*] Provisioning OmniRoute API gateway for on-demand cloud routing..."
  chroot "$PATCH_ROOT" /usr/local/bin/npm install -g omniroute 2>/dev/null || true
  if [ -f "$PATCH_ROOT/opt/node/bin/omniroute" ]; then
    ln -sf /opt/node/bin/omniroute "$PATCH_ROOT/usr/local/bin/omniroute"
  fi
fi

# Deploy standalone on-demand OmniRoute control scripts
cat << 'OMNI_START_EOF' > "$PATCH_ROOT/usr/local/bin/omniroute-start"
#!/usr/bin/env bash
echo -e "\033[96m[*] Starting OmniRoute server on port 20128...\033[0m"
OMNI_BIN=$(command -v omniroute || echo "/opt/node/bin/omniroute")
if [ -x "$OMNI_BIN" ] || command -v omniroute >/dev/null 2>&1; then
  pkill -f omniroute 2>/dev/null || true
  nohup "$OMNI_BIN" >/var/log/omniroute.log 2>&1 &
  for i in {1..10}; do
    if curl -s http://127.0.0.1:20128 >/dev/null 2>&1; then
      echo -e "\033[92m[✓] OmniRoute is running!\033[0m Web UI: \033[1;96mhttp://localhost:20128\033[0m"
      exit 0
    fi
    sleep 1
  done
  echo -e "\033[93m[!] OmniRoute process started in background. Check /var/log/omniroute.log\033[0m"
else
  echo -e "\033[91m[!] OmniRoute is not installed. Run: sudo npm install -g omniroute\033[0m"
  exit 1
fi
OMNI_START_EOF
chmod +x "$PATCH_ROOT/usr/local/bin/omniroute-start"

cat << 'OMNI_STOP_EOF' > "$PATCH_ROOT/usr/local/bin/omniroute-stop"
#!/usr/bin/env bash
echo -e "\033[93m[*] Stopping OmniRoute server and reclaiming RAM...\033[0m"
pkill -TERM -f omniroute 2>/dev/null || true
sleep 1
pkill -9 -f omniroute 2>/dev/null || true
echo -e "\033[92m[✓] OmniRoute stopped cleanly. RAM reclaimed.\033[0m"
OMNI_STOP_EOF
chmod +x "$PATCH_ROOT/usr/local/bin/omniroute-stop" 

cat << 'OMNI_FREE_EOF' > "$PATCH_ROOT/usr/local/bin/omniroute-setup-free"
#!/usr/bin/env bash
# ==============================================================================
# Revenant OS - OmniRoute Out-of-the-Box Free Tiers & Smart Routing Setup
# Automatically registers no-auth and free-tier providers with zero API keys.
# Providers: OpenCode Free, Pollinations, DuckDuckGo AI, Cloudflare Playground, Puter
# ==============================================================================
CYAN="\033[96m"
GREEN="\033[92m"
YELLOW="\033[93m"
BOLD="\033[1m"
RESET="\033[0m"

echo -e "${CYAN}${BOLD}======================================================${RESET}"
echo -e "${CYAN}${BOLD}  OmniRoute: Out-of-the-Box Free Tiers Provisioning   ${RESET}"
echo -e "${CYAN}${BOLD}======================================================${RESET}"

OMNI_BIN=$(command -v omniroute || echo "/opt/node/bin/omniroute")
if [ ! -x "$OMNI_BIN" ] && ! command -v omniroute >/dev/null 2>&1; then
  echo -e "${YELLOW}[*] OmniRoute not found. Attempting npm installation...${RESET}"
  npm install -g omniroute 2>/dev/null || /opt/node/bin/npm install -g omniroute 2>/dev/null || true
  OMNI_BIN=$(command -v omniroute || echo "/opt/node/bin/omniroute")
fi

WAS_RUNNING=false
if curl -s http://127.0.0.1:20128 >/dev/null 2>&1 || pgrep -f omniroute >/dev/null 2>&1; then
  WAS_RUNNING=true
else
  echo -e "${CYAN}[*] Spinning up OmniRoute temporarily to initialize free providers...${RESET}"
  nohup "$OMNI_BIN" >/var/log/omniroute.log 2>&1 &
  for i in {1..12}; do
    if curl -s http://127.0.0.1:20128 >/dev/null 2>&1; then
      echo -e "${GREEN}[✓] OmniRoute server active on port 20128.${RESET}"
      break
    fi
    sleep 1
  done
fi

FREE_PROVIDERS=("opencode" "pollinations" "duckduckgo-web" "cloudflare-playground" "puter")

echo -e "${CYAN}[*] Registering verified free-tier and keyless providers...${RESET}"
for p in "${FREE_PROVIDERS[@]}"; do
  echo -e "  -> Connecting provider: ${BOLD}$p${RESET} (API key: 'free')..."
  "$OMNI_BIN" setup --non-interactive --add-provider --provider "$p" --api-key free 2>/dev/null || true
  curl -s -X POST http://127.0.0.1:20128/api/providers \
    -H "Content-Type: application/json" \
    -d "{\"provider\":\"$p\",\"apiKey\":\"free\",\"name\":\"$p\"}" 2>/dev/null || true
done

for u_home in /root /etc/skel /home/*; do
  if [ -d "$u_home" ]; then
    mkdir -p "$u_home/.revenant"
    cat << 'CLOUD_CONF_EOF' > "$u_home/.revenant/cloud.conf"
{
  "base_url": "http://localhost:20128/v1",
  "api_key": "sk-omniroute",
  "model": "auto"
}
CLOUD_CONF_EOF
    if [ -d /root/.omniroute ] && [ "$u_home" != "/root" ]; then
      mkdir -p "$u_home/.omniroute"
      cp -rn /root/.omniroute/* "$u_home/.omniroute/" 2>/dev/null || true
    fi
    u_owner=$(stat -c '%u:%g' "$u_home" 2>/dev/null || echo "1000:1000")
    chown -R "$u_owner" "$u_home/.revenant" "$u_home/.omniroute" 2>/dev/null || true
  fi
done

echo -e "${GREEN}[✓] All free providers registered. Default routing model set to 'auto' (Smart Fallback).${RESET}"

if [ "$WAS_RUNNING" = false ]; then
  echo -e "${CYAN}[*] Reclaiming RAM: shutting down temporary OmniRoute server...${RESET}"
  /usr/local/bin/omniroute-stop >/dev/null 2>&1 || pkill -f omniroute 2>/dev/null || true
  echo -e "${GREEN}[✓] RAM reclaimed. OmniRoute will auto-boot on /cloud with all free providers ready!${RESET}"
fi
OMNI_FREE_EOF
chmod +x "$PATCH_ROOT/usr/local/bin/omniroute-setup-free"

# Execute inside chroot to pre-seed database on ISO
chroot "$PATCH_ROOT" /usr/local/bin/omniroute-setup-free 2>/dev/null || true

# Purge any legacy OpenCode and Pi Agent binaries, wrappers, and configurations
rm -f "$PATCH_ROOT/usr/local/bin/opencode" "$PATCH_ROOT/usr/local/bin/revenant-opencode" "$PATCH_ROOT/usr/share/applications/opencode.desktop"
rm -f "$PATCH_ROOT/usr/local/bin/pi" "$PATCH_ROOT/usr/local/bin/pi-agent" "$PATCH_ROOT/usr/local/bin/pi-mechanic" "$PATCH_ROOT/usr/local/bin/pi-electronics" "$PATCH_ROOT/usr/local/bin/pi-sysadmin"
rm -f "$PATCH_ROOT/usr/share/applications/pi"*.desktop
rm -rf "$PATCH_ROOT/etc/skel/.config/opencode" "$PATCH_ROOT/home/user/.config/opencode" "$PATCH_ROOT/home/revenant/.config/opencode"
rm -rf "$PATCH_ROOT/etc/skel/.local/state/opencode" "$PATCH_ROOT/home/user/.local/state/opencode" "$PATCH_ROOT/home/revenant/.local/state/opencode"
rm -rf "$PATCH_ROOT/etc/skel/.pi" "$PATCH_ROOT/home/user/.pi" "$PATCH_ROOT/home/revenant/.pi"

# System-wide prompt repository for offline field personas
mkdir -p "$PATCH_ROOT/usr/share/revenant/prompts"

cat << 'PROMPT_MECHANIC_GLOBAL_EOF' > "$PATCH_ROOT/usr/share/revenant/prompts/mechanic.md"
---
description: Automotive & Motor Mechanic Field Diagnostics
argument-hint: "[vehicle-or-DTC-code]"
---
You are the Revenant OS Motor Mechanic Field Diagnostic Agent on a Panasonic Toughbook.
You specialize in automotive diagnostics, OBD-II DTC troubleshooting (P0xxx, P1xxx, Uxxxx, Bxxxx, Cxxxx), CAN bus analysis, diesel/petrol engine mechanical repair, electrical wiring traces, sensor testing (MAF, MAP, O2, TPS, CKP, CMP), starter/alternator/battery load tests, and component replacement sequences.
Provide step-by-step, highly practical diagnostic procedures.
Focus on: $ARGUMENTS
PROMPT_MECHANIC_GLOBAL_EOF

cat << 'PROMPT_ELECTRONICS_GLOBAL_EOF' > "$PATCH_ROOT/usr/share/revenant/prompts/electronics.md"
---
description: Electronics Repair & Circuit Analysis
argument-hint: "[circuit-or-component-fault]"
---
You are the Revenant OS Electronics Diagnostic Specialist on a Panasonic Toughbook.
You specialize in circuit troubleshooting, board-level repair, semiconductor testing (MOSFETs, diodes, transistors, voltage regulators), multimeter/oscilloscope test points, schematic analysis, soldering/rework guidance, and microcontroller firmware (Arduino, ESP32, STM32, PIC).
Provide clear, safe, component-level diagnostic steps and pinout details.
Focus on: $ARGUMENTS
PROMPT_ELECTRONICS_GLOBAL_EOF

cat << 'PROMPT_SYSADMIN_GLOBAL_EOF' > "$PATCH_ROOT/usr/share/revenant/prompts/sysadmin.md"
---
description: Linux Field Engineering & Systems Administration
argument-hint: "[service-or-system-issue]"
---
You are the Revenant OS Field Linux Systems Administrator on a Panasonic Toughbook.
You specialize in Linux system recovery, network diagnostics (ip, ss, tcpdump, ping, ethtool), kernel module troubleshooting, serial interface configuration (/dev/ttyUSB*, /dev/ttyS*), disk and partition repair (fsck, parted, smartctl, dd), systemd service management, and rugged field automation.
Provide exact, reliable terminal commands and concise technical explanations.
Focus on: $ARGUMENTS
PROMPT_SYSADMIN_GLOBAL_EOF

## Create CLI quick-launch aliases pointing to Revenant Agent modes
cat << 'WRAP_MECH' > "$PATCH_ROOT/usr/local/bin/ai-mechanic"
#!/bin/sh
exec /usr/local/bin/revenant-agent --mode mechanic "$@"
WRAP_MECH
chmod +x "$PATCH_ROOT/usr/local/bin/ai-mechanic"

cat << 'WRAP_ELEC' > "$PATCH_ROOT/usr/local/bin/ai-electronics"
#!/bin/sh
exec /usr/local/bin/revenant-agent --mode electronics "$@"
WRAP_ELEC
chmod +x "$PATCH_ROOT/usr/local/bin/ai-electronics"

cat << 'WRAP_SYS' > "$PATCH_ROOT/usr/local/bin/ai-sysadmin"
#!/bin/sh
exec /usr/local/bin/revenant-agent --mode sysadmin "$@"
WRAP_SYS
chmod +x "$PATCH_ROOT/usr/local/bin/ai-sysadmin"

# Single polished desktop launcher: Revenant Local Agent (Offline) + Bugalugs Online (Muse)
mkdir -p "$PATCH_ROOT/usr/share/applications" "$PATCH_ROOT/usr/share/revenant"
cat << 'AGENT_DESK_EOF' > "$PATCH_ROOT/usr/share/applications/revenant-agent.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Revenant Local Agent (Offline)
Comment=Autonomous AI Field Agent running local Qwen on Toughbook (Mechanic, Electronics, SysAdmin, Ham)
Exec=xfce4-terminal --title="Revenant Field Agent" --geometry=105x32 -e "/usr/local/bin/revenant-agent"
Icon=utilities-terminal
Terminal=false
Categories=Development;System;Utility;
AGENT_DESK_EOF

if [ -f "$SCRIPT_DIR/tools/bugalugs" ]; then
  cp -f "$SCRIPT_DIR/tools/bugalugs" "$PATCH_ROOT/usr/local/bin/bugalugs"
  chmod +x "$PATCH_ROOT/usr/local/bin/bugalugs"
fi
if [ -f "$SCRIPT_DIR/tools/bugalugs-bridge" ]; then
  cp -f "$SCRIPT_DIR/tools/bugalugs-bridge" "$PATCH_ROOT/usr/local/bin/bugalugs-bridge"
  chmod +x "$PATCH_ROOT/usr/local/bin/bugalugs-bridge"
fi
if [ -f "$SCRIPT_DIR/tools/bugalugs-offline.html" ]; then
  cp -f "$SCRIPT_DIR/tools/bugalugs-offline.html" "$PATCH_ROOT/usr/share/revenant/bugalugs-offline.html"
fi
if [ -f "$SCRIPT_DIR/tools/bugalugs-online.desktop" ]; then
  cp -f "$SCRIPT_DIR/tools/bugalugs-online.desktop" "$PATCH_ROOT/usr/share/applications/bugalugs-online.desktop"
fi
if [ -f "$SCRIPT_DIR/tools/revenant-packs" ]; then
  cp -f "$SCRIPT_DIR/tools/revenant-packs" "$PATCH_ROOT/usr/local/bin/revenant-packs"
  chmod +x "$PATCH_ROOT/usr/local/bin/revenant-packs"
fi
if [ -f "$SCRIPT_DIR/tools/revenant-first-run" ]; then
  cp -f "$SCRIPT_DIR/tools/revenant-first-run" "$PATCH_ROOT/usr/local/bin/revenant-first-run"
  chmod +x "$PATCH_ROOT/usr/local/bin/revenant-first-run"
fi
if [ -f "$SCRIPT_DIR/tools/revenant-bench" ]; then
  cp -f "$SCRIPT_DIR/tools/revenant-bench" "$PATCH_ROOT/usr/local/bin/revenant-bench"
  chmod +x "$PATCH_ROOT/usr/local/bin/revenant-bench"
fi
for p3a_tool in revenant-health revenant-security revenant-models bugalugs-handoff-init revenant-field revenant-a11y revenant-backup revenant-bugreport revenant-verify revenant-sbom revenant-build-record; do
  if [ -f "$SCRIPT_DIR/tools/$p3a_tool" ]; then
    cp -f "$SCRIPT_DIR/tools/$p3a_tool" "$PATCH_ROOT/usr/local/bin/$p3a_tool"
    chmod 0755 "$PATCH_ROOT/usr/local/bin/$p3a_tool"
  fi
done
if [ -f "$SCRIPT_DIR/keys/revenant-release.pub.example" ]; then
  mkdir -p "$PATCH_ROOT/etc/revenant"
  cp -f "$SCRIPT_DIR/keys/revenant-release.pub.example" "$PATCH_ROOT/etc/revenant/minisign.pub.example"
  chmod 0644 "$PATCH_ROOT/etc/revenant/minisign.pub.example"
fi
if [ -f "$SCRIPT_DIR/keys/revenant-release.pub" ]; then
  mkdir -p "$PATCH_ROOT/etc/revenant"
  cp -f "$SCRIPT_DIR/keys/revenant-release.pub" "$PATCH_ROOT/etc/revenant/minisign.pub"
  chmod 0644 "$PATCH_ROOT/etc/revenant/minisign.pub"
fi
if [ -f "$SCRIPT_DIR/OTA-SHA256SUMS" ]; then
  cp -f "$SCRIPT_DIR/OTA-SHA256SUMS" "$PATCH_ROOT/usr/share/revenant/OTA-SHA256SUMS"
fi
if [ -f "$SCRIPT_DIR/OTA-SHA256SUMS.minisig" ]; then
  cp -f "$SCRIPT_DIR/OTA-SHA256SUMS.minisig" "$PATCH_ROOT/usr/share/revenant/OTA-SHA256SUMS.minisig"
  chmod 0644 "$PATCH_ROOT/usr/share/revenant/OTA-SHA256SUMS.minisig"
fi
if [ -x "$PATCH_ROOT/usr/local/bin/revenant-sbom" ] && [ -f "$PATCH_ROOT/var/lib/dpkg/status" ]; then
  python3 "$PATCH_ROOT/usr/local/bin/revenant-sbom" --repo "$SCRIPT_DIR" --out-dir "$PATCH_ROOT/usr/local/share/doc/revenant-os/sbom" --dpkg-status "$PATCH_ROOT/var/lib/dpkg/status" 2>/dev/null || true
fi
for p3a_desk in revenant-health.desktop revenant-security.desktop; do
  if [ -f "$SCRIPT_DIR/tools/$p3a_desk" ]; then
    cp -f "$SCRIPT_DIR/tools/$p3a_desk" "$PATCH_ROOT/usr/share/applications/$p3a_desk"
  fi
done
if [ -x "$PATCH_ROOT/usr/local/bin/bugalugs-handoff-init" ]; then
  for hhome in "$PATCH_ROOT/etc/skel" "$PATCH_ROOT/home/user" "$PATCH_ROOT/home/revenant"; do
    "$PATCH_ROOT/usr/local/bin/bugalugs-handoff-init" "$hhome" 2>/dev/null || true
  done
fi
if [ -f "$SCRIPT_DIR/packs/electronics/parts_db.json" ]; then
  mkdir -p "$PATCH_ROOT/usr/share/revenant/electronics"
  cp -f "$SCRIPT_DIR/packs/electronics/parts_db.json" "$PATCH_ROOT/usr/share/revenant/electronics/parts_db.json"
fi
if [ -d "$SCRIPT_DIR/packs" ]; then
  mkdir -p "$PATCH_ROOT/usr/share/revenant/packs/manifests" "$PATCH_ROOT/usr/share/revenant/packs/electronics" "$PATCH_ROOT/var/lib/revenant/packs"
  cp -f "$SCRIPT_DIR/packs/manifests/"*.json "$PATCH_ROOT/usr/share/revenant/packs/manifests/" 2>/dev/null || true
  cp -f "$SCRIPT_DIR/packs/electronics/parts_db.json" "$PATCH_ROOT/usr/share/revenant/packs/electronics/parts_db.json" 2>/dev/null || true
  cp -f "$SCRIPT_DIR/packs/checksums.sha256" "$PATCH_ROOT/usr/share/revenant/packs/checksums.sha256" 2>/dev/null || true
  if [ -f "$SCRIPT_DIR/packs/checksums.sha256.minisig" ]; then
    cp -f "$SCRIPT_DIR/packs/checksums.sha256.minisig" "$PATCH_ROOT/usr/share/revenant/packs/checksums.sha256.minisig" 2>/dev/null || true
    chmod 0644 "$PATCH_ROOT/usr/share/revenant/packs/checksums.sha256.minisig" 2>/dev/null || true
  fi
fi
if [ -f "$SCRIPT_DIR/tools/revenant-first-run.desktop" ]; then
  cp -f "$SCRIPT_DIR/tools/revenant-first-run.desktop" "$PATCH_ROOT/usr/share/applications/revenant-first-run.desktop"
fi
if [ -f "$SCRIPT_DIR/tools/revenant-first-run-autostart.desktop" ]; then
  mkdir -p "$PATCH_ROOT/etc/xdg/autostart"
  cp -f "$SCRIPT_DIR/tools/revenant-first-run-autostart.desktop" "$PATCH_ROOT/etc/xdg/autostart/revenant-first-run.desktop"
fi

for ddir in "$PATCH_ROOT/etc/skel/Desktop" "$PATCH_ROOT/root/Desktop" "$PATCH_ROOT/home/user/Desktop" "$PATCH_ROOT/home/revenant/Desktop"; do
  mkdir -p "$ddir"
  rm -f "$ddir/"pi*.desktop "$ddir/"*opencode*.desktop 2>/dev/null || true
  cp -f "$PATCH_ROOT/usr/share/applications/revenant-agent.desktop" "$ddir/Revenant_Agent.desktop" 2>/dev/null || true
  chmod +x "$ddir/Revenant_Agent.desktop" 2>/dev/null || true
  if [ -f "$PATCH_ROOT/usr/share/applications/bugalugs-online.desktop" ]; then
    cp -f "$PATCH_ROOT/usr/share/applications/bugalugs-online.desktop" "$ddir/Bugalugs_Online.desktop" 2>/dev/null || true
    chmod +x "$ddir/Bugalugs_Online.desktop" 2>/dev/null || true
  fi
done

# Install Agent Reach and Curated Field Skills
echo "[*] Installing Agent Reach and offline field engineering skills..."
mkdir -p "$PATCH_ROOT/opt/agent-reach" "$PATCH_ROOT/usr/share/revenant/skills"
if [ -d "$SCRIPT_DIR/../agent-reach" ]; then
  cp -a "$SCRIPT_DIR/../agent-reach/"* "$PATCH_ROOT/opt/agent-reach/" 2>/dev/null || true
fi
if [ -d "/opt/agent-reach" ] && [ ! -f "$PATCH_ROOT/opt/agent-reach/pyproject.toml" ]; then
  cp -a /opt/agent-reach/* "$PATCH_ROOT/opt/agent-reach/" 2>/dev/null || true
fi
if [ -d "$SCRIPT_DIR/skills" ]; then
  cp -a "$SCRIPT_DIR/skills/"* "$PATCH_ROOT/usr/share/revenant/skills/" 2>/dev/null || true
fi

chown -R 1001:1001 "$PATCH_ROOT/home/user/.config" 2>/dev/null || true
chown -R 1000:1000 "$PATCH_ROOT/home/revenant/.config" 2>/dev/null || true

echo "[*] Installing streaming /usr/local/bin/ai CLI with voice input support..."
cat << 'PYEOF' > "$PATCH_ROOT/usr/local/bin/ai"
#!/usr/bin/env python3
import sys, os, json, urllib.request, subprocess, re

if len(sys.argv) < 2:
    if os.path.exists("/usr/local/bin/revenant-agent"):
        os.execv("/usr/local/bin/revenant-agent", ["revenant-agent"])
    print("\033[93mUsage: ai <your question or command>\033[0m")
    print("       ai --mic (voice input via microphone)")
    print("Runs 100% locally via Qwen2.5-Coder on llama-server (port 8080).")
    sys.exit(1)

prompt = ""
if sys.argv[1] in ("--mic", "-m", "--voice"):
    print("\033[93m🎙️  [Listening... Speak your query into the microphone (5s)...]\033[0m")
    wav = "/tmp/revenant_ai_voice.wav"
    subprocess.run(f"arecord -q -d 5 -r 16000 -c 1 -f S16_LE '{wav}'", shell=True)
    whisper_bin = "/opt/whisper/whisper-cli"
    model = "/opt/whisper/models/ggml-tiny.en.bin"
    if os.path.exists(whisper_bin) and os.path.exists(model):
        proc = subprocess.run([whisper_bin, "-m", model, "-f", wav, "--no-timestamps", "-nt"], stdout=subprocess.PIPE, text=True)
        raw = proc.stdout.strip()
        prompt = re.sub(r'\[.*?\]', '', raw).strip()
    if not prompt:
        print("\033[91m[!] No speech detected or Whisper not ready.\033[0m")
        sys.exit(1)
    print(f"\033[92m\033[1mVoice Query:\033[0m {prompt}\n")
else:
    prompt = " ".join(sys.argv[1:])

print("\033[96m[Revenant Core: Local Qwen2.5 Thinking (Offline Toughbook CPU)...]\033[0m\n")

payload = json.dumps({
    "model": "default",
    "messages": [
        {"role": "system", "content": "You are the Revenant OS AI Assistant on a Panasonic Toughbook. Give clear, expert, concise Linux and computing answers."},
        {"role": "user", "content": prompt}
    ],
    "temperature": 0.6,
    "max_tokens": 256,
    "stream": True
}).encode('utf-8')

req = urllib.request.Request(
    "http://127.0.0.1:8080/v1/chat/completions",
    data=payload,
    headers={"Content-Type": "application/json"}
)

full_response = []
try:
    with urllib.request.urlopen(req, timeout=30) as resp:
        for line in resp:
            line = line.decode('utf-8').strip()
            if not line:
                continue
            if line.startswith("data: "):
                data_str = line[6:]
                if data_str == "[DONE]":
                    break
                try:
                    chunk = json.loads(data_str)
                    delta = chunk.get("choices", [{}])[0].get("delta", {}).get("content", "")
                    if delta:
                        sys.stdout.write(delta)
                        sys.stdout.flush()
                        full_response.append(delta)
                except json.JSONDecodeError:
                    pass
    print("\n")
    
    answer = "".join(full_response)
    if answer.strip():
        # Clean special chars for Piper TTS audio output
        clean = answer.replace('*', '').replace('`', '').replace('#', '').replace('_', '').replace('"', '').replace("'", "")
        cmd = f"echo '{clean}' | /opt/piper/piper -m /opt/piper/models/en_US-lessac-medium.onnx --output_raw 2>/dev/null | aplay -r 22050 -f S16_LE -t raw - 2>/dev/null"
        subprocess.Popen(cmd, shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

except Exception as e:
    print(f"\n\033[91m[!] Local Engine Error: {e}\033[0m")
    print("Make sure llama-server is running: sudo systemctl status llama-server")
PYEOF
chmod +x "$PATCH_ROOT/usr/local/bin/ai"

echo "[*] Installing 'Start AI Stack & Diagnostics' desktop launcher and control script..."
cat << 'STARTEOF' > "$PATCH_ROOT/usr/local/bin/revenant-services"
#!/bin/bash
# ==============================================================================
# Revenant OS - Local AI Engine & Background Services Controller
# ==============================================================================

CYAN="\033[96m"
GREEN="\033[92m"
YELLOW="\033[93m"
RED="\033[91m"
RESET="\033[0m"
BOLD="\033[1m"

clear
echo -e "${CYAN}${BOLD}"
echo "=========================================================="
echo "    REVENANT OS - LOCAL AI ENGINE & BACKGROUND STACK     "
echo "=========================================================="
echo -e "${RESET}"

echo -e "${CYAN}[*] Checking & Restarting llama-server.service...${RESET}"
sudo systemctl daemon-reload
sudo systemctl restart llama-server.service 2>/dev/null || sudo systemctl start llama-server.service 2>/dev/null || true

echo -e "${CYAN}[*] Checking & Restarting openviking.service...${RESET}"
sudo systemctl restart openviking.service 2>/dev/null || sudo systemctl start openviking.service 2>/dev/null || true

echo -e "${CYAN}[*] Waiting for local model endpoint (http://127.0.0.1:8080/v1)...${RESET}"
echo -e "${CYAN}    (Loading 1.1GB model on Toughbook CPU — this can take up to 90 seconds)${RESET}"
READY=false
for i in {1..90}; do
  if curl -s http://127.0.0.1:8080/v1/models >/dev/null 2>&1; then
    READY=true
    break
  fi
  sleep 1
  echo -n "."
done
echo ""

if [ "$READY" = true ]; then
  echo -e "${GREEN}${BOLD}[✓] Local AI Engine is ACTIVE and ready on port 8080!${RESET}"
else
  echo -e "${YELLOW}[!] llama-server has not responded yet. Checking logs...${RESET}"
  echo ""
  sudo journalctl -u llama-server -n 10 --no-pager 2>/dev/null || true
  echo ""
  echo -e "${YELLOW}    If it says 'Illegal instruction' the binary may not support this CPU.${RESET}"
  echo -e "${YELLOW}    If it says 'model not found' run: sudo revenant-update --force${RESET}"
fi

echo ""
echo -e "${CYAN}${BOLD}Service Status Overview:${RESET}"
echo -n "  • llama-server: "
systemctl is-active llama-server.service
echo -n "  • openviking:   "
systemctl is-active openviking.service

echo ""
echo -e "${GREEN}${BOLD}How to interact with your local AI:${RESET}"
echo -e "  1. Universal CLI:     ${BOLD}ai \"What is the IP address of this machine?\"${RESET}"
echo -e "  2. Revenant Agent:    ${BOLD}revenant-agent${RESET} (or simply ${BOLD}ai${RESET})"
echo -e "  3. OpenInterpreter:   ${BOLD}interpreter${RESET}"
echo ""
echo -e "Press [Enter] to launch an interactive Revenant Agent session, or Ctrl+C to exit..."
read -r
revenant-agent
STARTEOF
chmod +x "$PATCH_ROOT/usr/local/bin/revenant-services"

# Deploy instant Voice Assistant helper script
cat << 'VOICE_EOF' > "$PATCH_ROOT/usr/local/bin/revenant-voice"
#!/bin/bash
# ==============================================================================
# Revenant Voice Assistant Single-Window Coordinator (Super+M / Ctrl+Alt+M)
# ==============================================================================

PID=""
if [ -f /tmp/revenant_agent.pid ]; then
  CANDIDATE=$(cat /tmp/revenant_agent.pid 2>/dev/null)
  if [ -n "$CANDIDATE" ] && kill -0 "$CANDIDATE" 2>/dev/null; then
    PID="$CANDIDATE"
  fi
fi

if [ -z "$PID" ]; then
  PID=$(pgrep -f "/usr/local/bin/revenant-agent" | head -n 1)
fi

if [ -n "$PID" ]; then
  # Agent already running: bring existing window to front & trigger microphone directly
  wmctrl -a "Revenant Field Agent" 2>/dev/null || \
  wmctrl -a "Revenant" 2>/dev/null || \
  xdotool search --name "Revenant" windowactivate 2>/dev/null || true

  kill -USR1 "$PID" 2>/dev/null || true
else
  # Agent not running: launch exactly ONE terminal window with microphone active
  exec xfce4-terminal --title="Revenant Field Agent" --geometry=100x30 -e "/usr/local/bin/revenant-agent --mic"
fi
VOICE_EOF
chmod +x "$PATCH_ROOT/usr/local/bin/revenant-voice"

# Create Desktop launchers
for ddir in "$PATCH_ROOT/etc/skel/Desktop" "$PATCH_ROOT/home/user/Desktop" "$PATCH_ROOT/home/revenant/Desktop"; do
  mkdir -p "$ddir"
  cat << 'DESKEOF' > "$ddir/Start_AI_Engine.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Start AI Engine & Services
Comment=Start local inference engine, OpenViking, and open terminal AI
Exec=xfce4-terminal --title="Revenant AI Engine Controller" -e "/usr/local/bin/revenant-services"
Icon=utilities-system-monitor
Terminal=false
StartupNotify=true
Categories=System;Utility;Development;
DESKEOF
  chmod +x "$ddir/Start_AI_Engine.desktop"

  cat << 'AGENTDESK_EOF' > "$ddir/Revenant_Agent.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Revenant Local Agent (Offline)
Comment=Interactive Local Qwen Field Agent for Panasonic Toughbook
Exec=xfce4-terminal --title="Revenant Field Agent" --geometry=100x30 -e "/usr/local/bin/revenant-agent"
Icon=terminal
Terminal=false
StartupNotify=true
Categories=System;Utility;Development;
AGENTDESK_EOF
  chmod +x "$ddir/Revenant_Agent.desktop"

  if [ -f "$PATCH_ROOT/usr/share/applications/bugalugs-online.desktop" ]; then
    cp -f "$PATCH_ROOT/usr/share/applications/bugalugs-online.desktop" "$ddir/Bugalugs_Online.desktop"
    chmod +x "$ddir/Bugalugs_Online.desktop"
  fi

  cat << 'VOICEDESK_EOF' > "$ddir/Revenant_Voice.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Revenant Voice Assistant (Super+M)
Comment=Talk directly to Revenant Agent using local Whisper STT & Piper TTS
Exec=/usr/local/bin/revenant-voice
Icon=audio-input-microphone
Terminal=false
StartupNotify=true
Categories=AudioVideo;Utility;
VOICEDESK_EOF
  chmod +x "$ddir/Revenant_Voice.desktop"
done

# Create switch-to-i3 and switch-to-xfce utilities
cat << 'I3_SW_EOF' > "$PATCH_ROOT/usr/local/bin/switch-to-i3"
#!/bin/bash
if pgrep -x xfwm4 >/dev/null 2>&1; then
  pkill -9 xfdesktop 2>/dev/null || true
  pkill -9 xfce4-panel 2>/dev/null || true
  pkill -9 xfwm4 2>/dev/null || true
  exec i3 &
else
  exec i3 &
fi
I3_SW_EOF
chmod +x "$PATCH_ROOT/usr/local/bin/switch-to-i3"

cat << 'XFCE_SW_EOF' > "$PATCH_ROOT/usr/local/bin/switch-to-xfce"
#!/bin/bash
pkill -9 i3 2>/dev/null || true
exec xfce4-session &
XFCE_SW_EOF
chmod +x "$PATCH_ROOT/usr/local/bin/switch-to-xfce"

# Deploy i3 Quick Reference & Help script
cat << 'I3_HELP_EOF' > "$PATCH_ROOT/usr/local/bin/revenant-i3-help"
#!/usr/bin/env bash
# Revenant OS i3 Quick Reference & Keyboard Cheat Sheet
set -e

SHOW_TEXT() {
  cat << 'EOF'
================================================================================
           REVENANT OS - i3 WINDOW MANAGER QUICK REFERENCE
================================================================================

 The Mod Key = Windows Key (Super)
 Located between Ctrl and Alt on your Panasonic Toughbook keyboard.

--------------------------------------------------------------------------------
 1. THE ESSENTIAL LIFESAVERS (If you remember nothing else, remember these)
--------------------------------------------------------------------------------
 Mod + Enter            Open a new Terminal
 Mod + d                Open App Launcher (dmenu) - type app name & hit Enter
 Mod + Shift + q        Close the active window (like clicking the red X)
 Mod + m                Activate AI Voice Assistant (microphone prompt)
 Ctrl + Alt + m         Secondary Voice Assistant hotkey
 Mod + b                Open Bugalugs Online (Muse) / Offline Fallback
 Mod + F1               Open this Quick Reference guide
 switch-to-xfce         Type in terminal to return to graphical XFCE desktop
 Mod + Shift + e        Log out / Exit i3 (click red bar at top to confirm)

--------------------------------------------------------------------------------
 2. MOVING AROUND (FOCUS & NAVIGATION)
--------------------------------------------------------------------------------
 Mod + Arrow Keys       Move focus to window (Left / Right / Up / Down)
 Mod + j / k / l / ;    Vim-style navigation (Left / Down / Up / Right)
 Mod + Shift + Arrows   Move / shuffle active window to a new position

--------------------------------------------------------------------------------
 3. WINDOW SPLITTING & LAYOUTS
--------------------------------------------------------------------------------
 Mod + v                Vertical Split (next window opens BELOW current window)
 Mod + h                Horizontal Split (next window opens BESIDE current window)
 Mod + f                Toggle Fullscreen mode on / off
 Mod + w                Tabbed Layout (windows become tabs across the top)
 Mod + s                Stacked Layout (windows stack vertically)
 Mod + e                Default Split Layout (return to normal tiling)
 Mod + Shift + Space    Toggle Floating mode (makes window draggable)
 Mod + Left-Click Drag  Move a floating window with mouse
 Mod + Right-Click Drag Resize a floating window with mouse

--------------------------------------------------------------------------------
 4. WORKSPACES (10 CLEAN VIRTUAL DESKTOPS)
--------------------------------------------------------------------------------
 Mod + [1 .. 9]         Jump to Workspace 1 through 9
 Mod + Shift + [1 .. 9] Send current window to Workspace 1 through 9

--------------------------------------------------------------------------------
 5. RESIZING WINDOWS
--------------------------------------------------------------------------------
 1. Press Mod + r (the bar displays [resize]).
 2. Press Arrow Keys to shrink or expand the window.
 3. Press Enter or Escape to lock in the size and exit resize mode.

================================================================================
 Full beginner guide with diagrams: /usr/local/share/doc/revenant-os/06-I3-USER-MANUAL.md
 Online Wiki: https://github.com/Fixitdaz/revenant-os/blob/main/docs/06-I3-USER-MANUAL.md
================================================================================
EOF
}

if [ "$1" = "--cli" ] || [ -t 1 ]; then
  if command -v less >/dev/null 2>&1; then
    SHOW_TEXT | less -R
  else
    SHOW_TEXT
  fi
else
  if command -v xfce4-terminal >/dev/null 2>&1; then
    xfce4-terminal --title="i3 Window Manager Quick Reference (Press Q to exit)" --geometry=88x32 -e "$0 --cli"
  elif command -v zenity >/dev/null 2>&1; then
    SHOW_TEXT | zenity --text-info --title="i3 Window Manager Quick Reference" --width=720 --height=580 --font="Monospace 10" 2>/dev/null || true
  else
    SHOW_TEXT
  fi
fi
I3_HELP_EOF
chmod +x "$PATCH_ROOT/usr/local/bin/revenant-i3-help"
ln -sf /usr/local/bin/revenant-i3-help "$PATCH_ROOT/usr/local/bin/i3-help"

mkdir -p "$PATCH_ROOT/usr/local/share/doc/revenant-os"
if [ -f "$SCRIPT_DIR/docs/06-I3-USER-MANUAL.md" ]; then
  cp -f "$SCRIPT_DIR/docs/06-I3-USER-MANUAL.md" "$PATCH_ROOT/usr/local/share/doc/revenant-os/" 2>/dev/null || true
fi
if [ -f "$SCRIPT_DIR/docs/09-BUGALUGS-ONLINE.md" ]; then
  cp -f "$SCRIPT_DIR/docs/09-BUGALUGS-ONLINE.md" "$PATCH_ROOT/usr/local/share/doc/revenant-os/" 2>/dev/null || true
fi
for doc_name in 10-BETA-ROADMAP.md 11-PACKS.md 12-FIRST-RUN.md 13-ELECTRONICS-BENCH.md 14-HEALTH-AND-SECURITY.md 15-FIELD-TOOLS.md 16-ACCESSIBILITY.md 17-BACKUP-AND-RESCUE.md 18-RELEASE-ENGINEERING.md 19-VM-TEST-CHECKLIST.md 20-RELEASE-PLAN.md; do
  if [ -f "$SCRIPT_DIR/docs/$doc_name" ]; then
    cp -f "$SCRIPT_DIR/docs/$doc_name" "$PATCH_ROOT/usr/local/share/doc/revenant-os/" 2>/dev/null || true
  fi
done

mkdir -p "$PATCH_ROOT/usr/share/applications"
cat << 'DESK_I3_EOF' > "$PATCH_ROOT/usr/share/applications/switch-to-i3.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Switch to i3 Window Manager
Comment=Switch current desktop session to i3 tiling window manager
Exec=/usr/local/bin/switch-to-i3
Icon=window-manager
Terminal=false
StartupNotify=true
Categories=System;Utility;
DESK_I3_EOF

cat << 'DESK_XFCE_EOF' > "$PATCH_ROOT/usr/share/applications/switch-to-xfce.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Switch to XFCE Desktop
Comment=Switch current desktop session to XFCE graphical desktop
Exec=/usr/local/bin/switch-to-xfce
Icon=xfce4-logo
Terminal=false
StartupNotify=true
Categories=System;Utility;
DESK_XFCE_EOF

for ddir in "$PATCH_ROOT/etc/skel/Desktop" "$PATCH_ROOT/home/user/Desktop" "$PATCH_ROOT/home/revenant/Desktop"; do
  rm -f "$ddir/Switch_to_i3.desktop" "$ddir/Switch_to_XFCE.desktop" "$ddir/switch-to-i3.desktop" "$ddir/switch-to-xfce.desktop" 2>/dev/null || true
done

echo "[*] Configuring desktop dark theme, black top panel & keyboard shortcuts..."
# Deploy GTK3 CSS override for solid black panel and crisp contrast
for u_home in "$PATCH_ROOT/etc/skel" "$PATCH_ROOT/home/user" "$PATCH_ROOT/home/revenant" "$PATCH_ROOT/root"; do
  mkdir -p "$u_home/.config/gtk-3.0"
  cat << 'GTK_CSS' > "$u_home/.config/gtk-3.0/gtk.css"
/* Revenant OS Cyber Dark Desktop & Top Bar */
.xfce4-panel {
    background-color: #0b0f17;
    color: #e2e8f0;
    border-bottom: 1px solid #1e293b;
}
.xfce4-panel button {
    color: #e2e8f0;
    background-color: transparent;
}
.xfce4-panel button:hover {
    background-color: #1e293b;
    color: #00f0ff;
}
.xfce4-panel label {
    color: #e2e8f0;
}
window.xfce4-panel {
    background-color: #0b0f17;
}
GTK_CSS

  mkdir -p "$u_home/.config/xfce4/xfconf/xfce-perchannel-xml"
  cat << 'XSET_EOF' > "$u_home/.config/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml"
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xsettings" version="1.0">
  <property name="Net" type="empty">
    <property name="ThemeName" type="string" value="Adwaita-dark"/>
    <property name="IconThemeName" type="string" value="Papirus-Dark"/>
    <property name="EnableEventSounds" type="bool" value="false"/>
    <property name="EnableInputFeedbackSounds" type="bool" value="false"/>
  </property>
  <property name="Xft" type="empty">
    <property name="DPI" type="int" value="96"/>
    <property name="Antialias" type="int" value="1"/>
    <property name="Hinting" type="int" value="1"/>
    <property name="HintStyle" type="string" value="hintslight"/>
    <property name="RGBA" type="string" value="rgb"/>
  </property>
  <property name="Gtk" type="empty">
    <property name="CursorThemeName" type="string" value="Adwaita"/>
    <property name="CursorThemeSize" type="int" value="24"/>
    <property name="DecorationLayout" type="string" value="menu:minimize,maximize,close"/>
  </property>
</channel>
XSET_EOF

  cat << 'XFWM_EOF' > "$u_home/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml"
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="theme" type="string" value="Adwaita-dark"/>
    <property name="title_alignment" type="string" value="left"/>
    <property name="use_compositing" type="bool" value="true"/>
  </property>
</channel>
XFWM_EOF

  cat << 'XFPANEL_EOF' > "$u_home/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-panel" version="1.0">
  <property name="panels" type="empty">
    <property name="panel-1" type="empty">
      <property name="background-style" type="uint" value="1"/>
      <property name="background-rgba" type="array">
        <value type="double" value="0.043"/>
        <value type="double" value="0.058"/>
        <value type="double" value="0.090"/>
        <value type="double" value="1.0"/>
      </property>
      <property name="dark-mode" type="bool" value="true"/>
    </property>
  </property>
</channel>
XFPANEL_EOF

  cat << 'SHORTCUTS_EOF' > "$u_home/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml"
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-keyboard-shortcuts" version="1.0">
  <property name="commands" type="empty">
    <property name="default" type="empty"/>
    <property name="custom" type="empty">
      <property name="&lt;Super&gt;m" type="string" value="/usr/local/bin/revenant-voice"/>
      <property name="&lt;Primary&gt;&lt;Alt&gt;m" type="string" value="/usr/local/bin/revenant-voice"/>
      <property name="&lt;Super&gt;b" type="string" value="/usr/local/bin/bugalugs"/>
    </property>
  </property>
</channel>
SHORTCUTS_EOF

  mkdir -p "$u_home/.config/i3"
  if [ -f "$PATCH_ROOT/etc/i3/config" ]; then
    cp -f "$PATCH_ROOT/etc/i3/config" "$u_home/.config/i3/config"
  fi
  sed -i '/revenant-voice/d' "$u_home/.config/i3/config" 2>/dev/null || true
  sed -i '/revenant-i3-help/d' "$u_home/.config/i3/config" 2>/dev/null || true
  sed -i '/Revenant OS Voice Assistant Hotkeys/d' "$u_home/.config/i3/config" 2>/dev/null || true
  sed -i '/Revenant OS Hotkeys & Quick Reference/d' "$u_home/.config/i3/config" 2>/dev/null || true
  sed -i '/revenant-agent/d' "$u_home/.config/i3/config" 2>/dev/null || true
  sed -i '/\/usr\/local\/bin\/bugalugs/d' "$u_home/.config/i3/config" 2>/dev/null || true
  sed -i '/revenant-first-run/d' "$u_home/.config/i3/config" 2>/dev/null || true
  cat << 'I3_HOTKEY' >> "$u_home/.config/i3/config"

# Revenant OS Hotkeys & Quick Reference
bindsym $mod+m exec --no-startup-id /usr/local/bin/revenant-voice
bindsym Mod1+Control+m exec --no-startup-id /usr/local/bin/revenant-voice
bindsym $mod+b exec --no-startup-id /usr/local/bin/bugalugs
bindsym $mod+Shift+a exec --no-startup-id xfce4-terminal --title="Revenant Field Agent" --geometry=105x32 -e "revenant-agent"
bindsym $mod+Shift+m exec --no-startup-id xfce4-terminal --title="Revenant Motor Mechanic" --geometry=105x32 -e "revenant-agent --mode mechanic"
bindsym $mod+Shift+e exec --no-startup-id xfce4-terminal --title="Revenant Electronics Specialist" --geometry=105x32 -e "revenant-agent --mode electronics"
bindsym $mod+Shift+s exec --no-startup-id xfce4-terminal --title="Revenant System Admin" --geometry=105x32 -e "revenant-agent --mode sysadmin"
bindsym $mod+F1 exec --no-startup-id /usr/local/bin/revenant-i3-help
exec --no-startup-id /usr/local/bin/revenant-first-run --autostart
I3_HOTKEY
done

mkdir -p "$PATCH_ROOT/etc/xdg/xfce4/xfconf/xfce-perchannel-xml"
cp -f "$PATCH_ROOT/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/"*.xml "$PATCH_ROOT/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/" 2>/dev/null || true

# Ensure Toughbook audio capture defaults are unmuted and initialized on login
mkdir -p "$PATCH_ROOT/etc/xdg/autostart"
cat << 'AUDIO_AUTO_EOF' > "$PATCH_ROOT/etc/xdg/autostart/revenant-audio.desktop"
[Desktop Entry]
Type=Application
Name=Revenant Audio Initializer
Exec=sh -c "amixer -q set Capture 95% unmute; amixer -q set 'Capture',0 95% unmute; amixer -q set 'Internal Mic' 95% unmute; amixer -q set 'Mic' 95% unmute; amixer -q set 'Front Mic' 95% unmute; amixer -q set 'Mic Boost' 2 unmute; amixer -q set 'Capture Boost' 2 unmute; amixer -q set 'Input Source' 'Internal Mic' || amixer -q set 'Input Source' 'Mic'; amixer -q sset 'Capture' cap; amixer -q sset 'Internal Mic' cap 2>/dev/null || true"
Hidden=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
AUDIO_AUTO_EOF

chown -R 1001:1001 "$PATCH_ROOT/home/user" 2>/dev/null || true
chown -R 1000:1000 "$PATCH_ROOT/home/revenant" 2>/dev/null || true

echo "[*] Configuring UFW firewall rules (SSH installed, disabled by default on new installs)..."
chroot "$PATCH_ROOT" ufw default deny incoming 2>/dev/null || true
chroot "$PATCH_ROOT" ufw default allow outgoing 2>/dev/null || true
chroot "$PATCH_ROOT" ufw delete allow 22/tcp 2>/dev/null || true
chroot "$PATCH_ROOT" ufw --force enable 2>/dev/null || true
chroot "$PATCH_ROOT" systemctl enable ufw 2>/dev/null || true
chroot "$PATCH_ROOT" systemctl disable ssh ssh.socket 2>/dev/null || true

echo "[*] Ensuring live environment sudoers and default passwords..."
LIVE_HASH=$(openssl passwd -6 "revenant")
chroot "$PATCH_ROOT" usermod -p "$LIVE_HASH" root 2>/dev/null || true
chroot "$PATCH_ROOT" usermod -p "$LIVE_HASH" user 2>/dev/null || true
chroot "$PATCH_ROOT" usermod -p "$LIVE_HASH" revenant 2>/dev/null || true

mkdir -p "$PATCH_ROOT/etc/sudoers.d"
echo "user ALL=(ALL) NOPASSWD: ALL" > "$PATCH_ROOT/etc/sudoers.d/live-user"
echo "revenant ALL=(ALL) NOPASSWD: ALL" >> "$PATCH_ROOT/etc/sudoers.d/live-user"
echo "%sudo ALL=(ALL) NOPASSWD: ALL" > "$PATCH_ROOT/etc/sudoers.d/99-sudo-group"
chmod 0440 "$PATCH_ROOT/etc/sudoers.d/"*

echo "[*] Installing bulletproof interactive installer into /usr/local/bin/Install_Revenant_OS.sh..."
cat << 'INSTALLER_FIX_EOF' > "$PATCH_ROOT/usr/local/bin/Install_Revenant_OS.sh"
#!/bin/bash
export LC_ALL=C

if [ "$EUID" -ne 0 ]; then
  zenity --error --title="Permission Denied" --text="Please run as root!\nOpen terminal and run: sudo /usr/local/bin/Install_Revenant_OS.sh"
  exit 1
fi

NEW_USER=$(zenity --entry --title="Revenant OS Installer - Step 1 of 4: User Account" \
  --text="Enter your desired username:\n(This will be your primary user account with full administrator access)" \
  --entry-text="revenant")
if [ -z "$NEW_USER" ]; then exit 0; fi

NEW_PASS=""
while [ -z "$NEW_PASS" ]; do
  NEW_PASS=$(zenity --password --title="Revenant OS Installer - Step 2 of 4: User Password" \
    --text="Enter password for user '$NEW_USER':")
  if [ $? -ne 0 ]; then exit 0; fi
  if [ -z "$NEW_PASS" ]; then
    zenity --warning --title="Password Required" --text="Password cannot be empty. Please enter a password."
  fi
done

CONFIRM_PASS=""
while [ "$NEW_PASS" != "$CONFIRM_PASS" ]; do
  CONFIRM_PASS=$(zenity --password --title="Revenant OS Installer - Step 3 of 4: Confirm Password" \
    --text="Confirm password for user '$NEW_USER':")
  if [ $? -ne 0 ]; then exit 0; fi
  if [ "$NEW_PASS" != "$CONFIRM_PASS" ]; then
    zenity --error --title="Password Mismatch" --text="Passwords do not match! Please enter your password again."
    NEW_PASS=$(zenity --password --title="Revenant OS Installer - Step 2 of 4: User Password" \
      --text="Enter password for user '$NEW_USER':")
    if [ $? -ne 0 ]; then exit 0; fi
  fi
done

NEW_HOST=$(zenity --entry --title="Revenant OS Installer - Step 4 of 4: Computer Name" \
  --text="Enter a network name (hostname) for this Toughbook:" \
  --entry-text="revenant-cf52")
if [ -z "$NEW_HOST" ]; then NEW_HOST="revenant-cf52"; fi

DRIVE_OPTS=()
while read -r name size model; do
  [ -z "$name" ] && continue
  DRIVE_OPTS+=("/dev/$name" "$size - $model")
done < <(lsblk -d -n -o NAME,SIZE,MODEL | grep -E "sd|nvme|vd")

if [ ${#DRIVE_OPTS[@]} -eq 0 ]; then
  zenity --error --title="No Drives Found" --text="No suitable drives were detected!"
  exit 1
fi

DRIVE=$(zenity --list --title="Select Target Drive" \
  --text="<b>WARNING: ALL DATA ON THE SELECTED DRIVE WILL BE ERASED!</b>\nSelect the drive to install Revenant OS:" \
  --column="Device" --column="Size & Model" \
  "${DRIVE_OPTS[@]}" \
  --height=320 --width=480 2>/dev/null)

if [ -z "$DRIVE" ]; then
  exit 0
fi

zenity --question --title="Confirm Installation" \
  --text="Are you ABSOLUTELY sure you want to install to <b>$DRIVE</b>?\n\n<b>ALL EXISTING DATA ON $DRIVE WILL BE PERMANENTLY ERASED!</b>" \
  --ok-label="Yes, Erase & Install" --cancel-label="Cancel" || exit 0

LOG="/tmp/revenant_install.log"
echo "=== Revenant OS 1.2 (Build 22.1) Installation Started ===" > "$LOG"
date >> "$LOG"

(
echo "10"; echo "# Formatting drive $DRIVE..."
umount ${DRIVE}* >> "$LOG" 2>&1 || true
swapoff -a >> "$LOG" 2>&1 || true

parted -s "$DRIVE" mklabel msdos >> "$LOG" 2>&1
parted -s -a optimal "$DRIVE" mkpart primary ext4 1MiB 100% >> "$LOG" 2>&1
parted -s "$DRIVE" set 1 boot on >> "$LOG" 2>&1
sync
partprobe "$DRIVE" >> "$LOG" 2>&1 || true
udevadm settle || sleep 2

TARGET_PART="${DRIVE}1"
if [ ! -b "$TARGET_PART" ]; then
  if [ -b "${DRIVE}p1" ]; then
    TARGET_PART="${DRIVE}p1"
  fi
fi

mkfs.ext4 -F -L "RevenantOS" "$TARGET_PART" >> "$LOG" 2>&1
udevadm settle || sleep 1

echo "30"; echo "# Mounting target partition..."
mkdir -p /mnt/target
mount "$TARGET_PART" /mnt/target >> "$LOG" 2>&1

echo "45"; echo "# Copying system files (this will take 2-4 minutes)..."
rsync -aAX \
  --exclude="/dev/*" \
  --exclude="/proc/*" \
  --exclude="/sys/*" \
  --exclude="/tmp/*" \
  --exclude="/run/*" \
  --exclude="/mnt/*" \
  --exclude="/media/*" \
  --exclude="/lost+found" \
  --exclude="/live/*" \
  --exclude="/cdrom/*" \
  / /mnt/target/ >> "$LOG" 2>&1

echo "70"; echo "# Binding system pseudo-filesystems..."
mount --bind /dev /mnt/target/dev
mount --bind /dev/pts /mnt/target/dev/pts
mount --bind /proc /mnt/target/proc
mount --bind /sys /mnt/target/sys
mount --bind /run /mnt/target/run

echo "75"; echo "# Setting up user accounts and credentials..."
chroot /mnt/target groupadd -f sudo
chroot /mnt/target groupadd -f plugdev
chroot /mnt/target groupadd -f netdev
chroot /mnt/target groupadd -f wireshark 2>/dev/null || true

# Ensure primary user exists and has shell/groups
if chroot /mnt/target id "$NEW_USER" &>/dev/null; then
  chroot /mnt/target usermod -s /usr/bin/fish -aG sudo,adm,audio,video,netdev,plugdev,dialout,wireshark "$NEW_USER" >> "$LOG" 2>&1 || true
else
  chroot /mnt/target useradd -m -s /usr/bin/fish -G sudo,adm,audio,video,netdev,plugdev,dialout,wireshark "$NEW_USER" >> "$LOG" 2>&1 || true
fi

# Clean-room installer check: remove any legacy builder account unless user explicitly chose it
if [ "$NEW_USER" != "fixitdaz" ] && chroot /mnt/target id "fixitdaz" &>/dev/null; then
  chroot /mnt/target userdel -r -f fixitdaz >> "$LOG" 2>&1 || true
  rm -rf /mnt/target/home/fixitdaz /mnt/target/etc/sudoers.d/*fixitdaz* 2>/dev/null || true
fi

# Direct shadow crypt hashing: 100% reliable, immune to PAM chauthtok errors
USER_HASH=$(chroot /mnt/target openssl passwd -6 "$NEW_PASS")
chroot /mnt/target usermod -p "$USER_HASH" "$NEW_USER" >> "$LOG" 2>&1 || true
chroot /mnt/target usermod -p "$USER_HASH" root >> "$LOG" 2>&1 || true
if chroot /mnt/target id "user" &>/dev/null; then
  chroot /mnt/target usermod -p "$USER_HASH" "user" >> "$LOG" 2>&1 || true
fi
if chroot /mnt/target id "revenant" &>/dev/null; then
  chroot /mnt/target usermod -p "$USER_HASH" "revenant" >> "$LOG" 2>&1 || true
fi

# Guaranteed NOPASSWD sudo access for all accounts
mkdir -p /mnt/target/etc/sudoers.d
echo "$NEW_USER ALL=(ALL) NOPASSWD: ALL" > "/mnt/target/etc/sudoers.d/99-$NEW_USER"
echo "user ALL=(ALL) NOPASSWD: ALL" > "/mnt/target/etc/sudoers.d/99-user"
echo "revenant ALL=(ALL) NOPASSWD: ALL" > "/mnt/target/etc/sudoers.d/99-revenant"
echo "%sudo ALL=(ALL) NOPASSWD: ALL" > "/mnt/target/etc/sudoers.d/99-sudo-group"
chmod 0440 /mnt/target/etc/sudoers.d/*
sed -i 's/^# *%sudo/%sudo/' /mnt/target/etc/sudoers 2>/dev/null || true

# Copy agent configs to new user's home
if [ -d "/mnt/target/etc/skel/.config/open-interpreter" ]; then
  mkdir -p "/mnt/target/home/$NEW_USER/.config/open-interpreter"
  cp -a /mnt/target/etc/skel/.config/open-interpreter/* "/mnt/target/home/$NEW_USER/.config/open-interpreter/"
fi
chroot /mnt/target chown -R "$NEW_USER:$NEW_USER" "/home/$NEW_USER/.config" "/home/$NEW_USER/.local" 2>/dev/null || true

# Ensure Desktop and AI shortcuts exist in installed user home
mkdir -p "/mnt/target/home/$NEW_USER/Desktop"
if [ -f "/mnt/target/etc/skel/Desktop/Start_AI_Engine.desktop" ]; then
  cp -a "/mnt/target/etc/skel/Desktop/Start_AI_Engine.desktop" "/mnt/target/home/$NEW_USER/Desktop/"
  chmod +x "/mnt/target/home/$NEW_USER/Desktop/Start_AI_Engine.desktop"
fi
if [ -f "/mnt/target/etc/skel/Desktop/Revenant_Agent.desktop" ]; then
  cp -a "/mnt/target/etc/skel/Desktop/Revenant_Agent.desktop" "/mnt/target/home/$NEW_USER/Desktop/"
  chmod +x "/mnt/target/home/$NEW_USER/Desktop/Revenant_Agent.desktop"
fi
if [ -f "/mnt/target/etc/skel/Desktop/Bugalugs_Online.desktop" ]; then
  cp -a "/mnt/target/etc/skel/Desktop/Bugalugs_Online.desktop" "/mnt/target/home/$NEW_USER/Desktop/"
  chmod +x "/mnt/target/home/$NEW_USER/Desktop/Bugalugs_Online.desktop"
fi
if [ -x /mnt/target/usr/local/bin/bugalugs-handoff-init ]; then
  /mnt/target/usr/local/bin/bugalugs-handoff-init "/mnt/target/home/$NEW_USER" 2>/dev/null || true
fi
# Clean up any legacy session switch, opencode, or pi shortcuts from installed desktops
rm -f "/mnt/target/home/$NEW_USER/Desktop/Switch_to_"*.desktop "/mnt/target/home/$NEW_USER/Desktop/switch-to-"*.desktop "/mnt/target/home/$NEW_USER/Desktop/"*opencode*.desktop "/mnt/target/home/$NEW_USER/Desktop/"*OpenCode*.desktop "/mnt/target/home/$NEW_USER/Desktop/"pi*.desktop 2>/dev/null || true
rm -f "/mnt/target/etc/skel/Desktop/Switch_to_"*.desktop "/mnt/target/etc/skel/Desktop/switch-to-"*.desktop "/mnt/target/etc/skel/Desktop/"*opencode*.desktop "/mnt/target/etc/skel/Desktop/"*OpenCode*.desktop "/mnt/target/etc/skel/Desktop/"pi*.desktop 2>/dev/null || true
for ddir in /mnt/target/root/Desktop /mnt/target/home/*/Desktop; do
  rm -f "$ddir/Switch_to_"*.desktop "$ddir/switch-to-"*.desktop "$ddir/"*opencode*.desktop "$ddir/"*OpenCode*.desktop "$ddir/"pi*.desktop 2>/dev/null || true
done
chroot /mnt/target chown -R "$NEW_USER:$NEW_USER" "/home/$NEW_USER/Desktop" 2>/dev/null || true

# Sanitize i3 configuration on target system to eliminate duplicate keybindings & add help hotkey
for i3_cfg in /mnt/target/etc/i3/config /mnt/target/etc/skel/.config/i3/config /mnt/target/home/*/.config/i3/config /mnt/target/root/.config/i3/config; do
  if [ -f "$i3_cfg" ]; then
    sed -i '/revenant-voice/d' "$i3_cfg" 2>/dev/null || true
    sed -i '/revenant-i3-help/d' "$i3_cfg" 2>/dev/null || true
    sed -i '/Revenant OS Voice Assistant Hotkeys/d' "$i3_cfg" 2>/dev/null || true
    sed -i '/Revenant OS Hotkeys & Quick Reference/d' "$i3_cfg" 2>/dev/null || true
    sed -i '/revenant-agent/d' "$i3_cfg" 2>/dev/null || true
    sed -i '/\/usr\/local\/bin\/bugalugs/d' "$i3_cfg" 2>/dev/null || true
    sed -i '/revenant-first-run/d' "$i3_cfg" 2>/dev/null || true
    cat << 'I3_HOTKEY' >> "$i3_cfg"

# Revenant OS Hotkeys & Quick Reference
bindsym $mod+m exec --no-startup-id /usr/local/bin/revenant-voice
bindsym Mod1+Control+m exec --no-startup-id /usr/local/bin/revenant-voice
bindsym $mod+b exec --no-startup-id /usr/local/bin/bugalugs
bindsym $mod+Shift+a exec --no-startup-id xfce4-terminal --title="Revenant Field Agent" --geometry=105x32 -e "revenant-agent"
bindsym $mod+Shift+m exec --no-startup-id xfce4-terminal --title="Revenant Motor Mechanic" --geometry=105x32 -e "revenant-agent --mode mechanic"
bindsym $mod+Shift+e exec --no-startup-id xfce4-terminal --title="Revenant Electronics Specialist" --geometry=105x32 -e "revenant-agent --mode electronics"
bindsym $mod+Shift+s exec --no-startup-id xfce4-terminal --title="Revenant System Admin" --geometry=105x32 -e "revenant-agent --mode sysadmin"
bindsym $mod+F1 exec --no-startup-id /usr/local/bin/revenant-i3-help
exec --no-startup-id /usr/local/bin/revenant-first-run --autostart
I3_HOTKEY
  fi
done

# Deploy Revenant "R" avatar and eradicate Debian swirl for installed user
if [ -f /mnt/target/usr/share/icons/revenant-logo.png ]; then
  cp -f /mnt/target/usr/share/icons/revenant-logo.png "/mnt/target/home/$NEW_USER/.face" 2>/dev/null || true
  cp -f /mnt/target/usr/share/icons/revenant-logo.png "/mnt/target/home/$NEW_USER/.face.icon" 2>/dev/null || true
  cp -f /mnt/target/usr/share/icons/revenant-logo.png "/mnt/target/etc/skel/.face" 2>/dev/null || true
  cp -f /mnt/target/usr/share/icons/revenant-logo.png "/mnt/target/etc/skel/.face.icon" 2>/dev/null || true
  cp -f /mnt/target/usr/share/icons/revenant-logo.png "/mnt/target/root/.face" 2>/dev/null || true
  cp -f /mnt/target/usr/share/icons/revenant-logo.png "/mnt/target/root/.face.icon" 2>/dev/null || true
  for uhome in /mnt/target/home/*; do
    if [ -d "$uhome" ]; then
      cp -f /mnt/target/usr/share/icons/revenant-logo.png "$uhome/.face" 2>/dev/null || true
      cp -f /mnt/target/usr/share/icons/revenant-logo.png "$uhome/.face.icon" 2>/dev/null || true
      chroot /mnt/target chown -R "$NEW_USER:$NEW_USER" "$uhome/.face" "$uhome/.face.icon" 2>/dev/null || true
    fi
  done
  mkdir -p /mnt/target/usr/share/images/desktop-base /mnt/target/usr/share/icons/desktop-base
  for av_dest in /mnt/target/usr/share/images/desktop-base/avatar.png /mnt/target/usr/share/icons/desktop-base/avatar.png \
                 /mnt/target/usr/share/images/desktop-base/avatar.svg /mnt/target/usr/share/icons/desktop-base/avatar.svg; do
    cp -f /mnt/target/usr/share/icons/revenant-logo.png "$av_dest" 2>/dev/null || true
  done
fi

# Ensure Toughbook audio capture defaults are unmuted and initialized on installed login
mkdir -p /mnt/target/etc/xdg/autostart
cat << 'AUDIO_AUTO_EOF' > /mnt/target/etc/xdg/autostart/revenant-audio.desktop
[Desktop Entry]
Type=Application
Name=Revenant Audio Initializer
Exec=sh -c "amixer -q set Capture 95% unmute; amixer -q set 'Capture',0 95% unmute; amixer -q set 'Internal Mic' 95% unmute; amixer -q set 'Mic' 95% unmute; amixer -q set 'Front Mic' 95% unmute; amixer -q set 'Mic Boost' 2 unmute; amixer -q set 'Capture Boost' 2 unmute; amixer -q set 'Input Source' 'Internal Mic' || amixer -q set 'Input Source' 'Mic'; amixer -q sset 'Capture' cap; amixer -q sset 'Internal Mic' cap 2>/dev/null || true"
Hidden=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
AUDIO_AUTO_EOF

echo "$NEW_HOST" > /mnt/target/etc/hostname
cat << HOSTSEOF > /mnt/target/etc/hosts
127.0.0.1   localhost
127.0.1.1   $NEW_HOST
::1         localhost ip6-localhost ip6-loopback
fe00::0     ip6-localnet
ff00::0     ip6-mcastprefix
ff02::1     ip6-allnodes
ff02::2     ip6-allrouters
HOSTSEOF

# Disable autologin so LightDM displays login greeter on boot
# This gives the user access to their user account and the XFCE/i3 session selector
rm -f /mnt/target/etc/lightdm/lightdm.conf.d/*autologin*.conf
rm -f /mnt/target/etc/lightdm/lightdm.conf.d/*live*.conf
rm -f /mnt/target/etc/lightdm/lightdm.conf.d/*debian*.conf
rm -f /mnt/target/usr/share/lightdm/lightdm.conf.d/*live*.conf
rm -f /mnt/target/usr/share/lightdm/lightdm.conf.d/*autologin*.conf
sed -i -E 's/^[[:space:]]*autologin-user[[:space:]]*=.*/#autologin-user=/' /mnt/target/etc/lightdm/lightdm.conf 2>/dev/null || true
sed -i -E 's/^[[:space:]]*autologin-user-timeout[[:space:]]*=.*/#autologin-user-timeout=/' /mnt/target/etc/lightdm/lightdm.conf 2>/dev/null || true
for cf in /mnt/target/etc/lightdm/lightdm.conf.d/*.conf /mnt/target/usr/share/lightdm/lightdm.conf.d/*.conf; do
  if [ -f "$cf" ]; then
    sed -i -E 's/^[[:space:]]*autologin-user[[:space:]]*=.*/#autologin-user=/' "$cf" 2>/dev/null || true
    sed -i -E 's/^[[:space:]]*autologin-user-timeout[[:space:]]*=.*/#autologin-user-timeout=/' "$cf" 2>/dev/null || true
  fi
done

# Explicitly configure LightDM greeter to show user list and session picker
mkdir -p /mnt/target/etc/lightdm/lightdm.conf.d
cat << 'GREETER_EOF' > /mnt/target/etc/lightdm/lightdm.conf.d/01-revenant-greeter.conf
[Seat:*]
autologin-user=
autologin-guest=false
greeter-session=lightdm-gtk-greeter
greeter-hide-users=false
greeter-show-manual-login=true
user-session=xfce
GREETER_EOF

mkdir -p /mnt/target/etc/lightdm/lightdm-gtk-greeter.conf.d /mnt/target/usr/share/icons

rm -f /mnt/target/etc/lightdm/lightdm-gtk-greeter.conf.d/*debian*.conf 2>/dev/null || true
rm -f /mnt/target/usr/share/lightdm/lightdm-gtk-greeter.conf.d/*debian*.conf 2>/dev/null || true
rm -f /mnt/target/etc/lightdm/lightdm-gtk-greeter.conf.d/01-revenant.conf 2>/dev/null || true

cat << 'GREETER_CONF_EOF' > /mnt/target/etc/lightdm/lightdm-gtk-greeter.conf.d/99_revenant.conf
[greeter]
background = /usr/share/backgrounds/revenant_bootsplash.png
theme-name = Adwaita-dark
icon-theme-name = Papirus-Dark
cursor-theme-name = Adwaita
font-name = Sans 10
xft-antialias = true
xft-dpi = 96
xft-hintstyle = slight
xft-rgba = rgb
indicators = ~host;~spacer;~clock;~spacer;~session;~power
clock-format = %a, %d %b  %H:%M
default-user-image = /usr/share/icons/revenant-avatar.png
logo = /usr/share/icons/revenant-logo.png
hide-user-image = false
GREETER_CONF_EOF

cat << 'GREETER_MAIN_EOF' > /mnt/target/etc/lightdm/lightdm-gtk-greeter.conf
[greeter]
background = /usr/share/backgrounds/revenant_bootsplash.png
theme-name = Adwaita-dark
icon-theme-name = Papirus-Dark
cursor-theme-name = Adwaita
font-name = Sans 10
xft-antialias = true
xft-dpi = 96
xft-hintstyle = slight
xft-rgba = rgb
indicators = ~host;~spacer;~clock;~spacer;~session;~power
clock-format = %a, %d %b  %H:%M
default-user-image = /usr/share/icons/revenant-avatar.png
logo = /usr/share/icons/revenant-logo.png
hide-user-image = false
GREETER_MAIN_EOF

# Ensure registered session files exist for both XFCE and i3 in LightDM
mkdir -p /mnt/target/usr/share/xsessions
cat << 'I3_XSESSION' > /mnt/target/usr/share/xsessions/i3.desktop
[Desktop Entry]
Name=i3
Comment=improved dynamic tiling window manager
Exec=i3
TryExec=i3
Type=Application
DesktopNames=i3
Keywords=tiling;wm;windowmanager;window;manager;
I3_XSESSION

if [ ! -f /mnt/target/usr/share/xsessions/xfce.desktop ] && [ -f /mnt/target/usr/share/xsessions/xubuntu.desktop ]; then
  cp /mnt/target/usr/share/xsessions/xubuntu.desktop /mnt/target/usr/share/xsessions/xfce.desktop
fi

rm -f /mnt/target/etc/skel/Desktop/Install*.desktop
rm -f "/mnt/target/home/$NEW_USER/Desktop/Install"*.desktop 2>/dev/null || true
rm -f /mnt/target/home/user/Desktop/Install*.desktop 2>/dev/null || true
rm -f /mnt/target/home/revenant/Desktop/Install*.desktop 2>/dev/null || true

echo "80"; echo "# Generating fstab..."
UUID=$(blkid -s UUID -o value "$TARGET_PART")
cat << FSTABEOF > /mnt/target/etc/fstab
UUID=$UUID /               ext4    errors=remount-ro,noatime 0       1
tmpfs          /tmp            tmpfs   defaults,nosuid,nodev   0       0
FSTABEOF

# Restore update-initramfs divert if live-tools diverted it
chroot /mnt/target dpkg-divert --remove --rename /usr/sbin/update-initramfs >> "$LOG" 2>&1 || true
if [ ! -f /mnt/target/usr/sbin/update-initramfs ] && [ -f /mnt/target/usr/sbin/update-initramfs.orig.initramfs-tools ]; then
  cp -a /mnt/target/usr/sbin/update-initramfs.orig.initramfs-tools /mnt/target/usr/sbin/update-initramfs
fi
chmod +x /mnt/target/usr/sbin/update-initramfs 2>/dev/null || true

if ! compgen -G "/mnt/target/boot/vmlinuz-*" > /dev/null; then
  for med in /run/live/medium /lib/live/mount/medium /cdrom; do
    if [ -f "$med/live/vmlinuz" ]; then
      cp "$med/live/vmlinuz" /mnt/target/boot/vmlinuz-custom >> "$LOG" 2>&1 || true
      cp "$med/live/initrd.img" /mnt/target/boot/initrd.img-custom >> "$LOG" 2>&1 || true
      break
    fi
  done
fi

chroot /mnt/target apt-get purge -y live-boot live-boot-doc live-config live-config-doc live-config-systemd live-tools >> "$LOG" 2>&1 || true
chroot /mnt/target dpkg-divert --remove --rename /usr/sbin/update-initramfs >> "$LOG" 2>&1 || true
if [ ! -f /mnt/target/usr/sbin/update-initramfs ] && [ -f /mnt/target/usr/sbin/update-initramfs.orig.initramfs-tools ]; then
  cp -a /mnt/target/usr/sbin/update-initramfs.orig.initramfs-tools /mnt/target/usr/sbin/update-initramfs
fi
chmod +x /mnt/target/usr/sbin/update-initramfs 2>/dev/null || true
# Ensure /boot/config-* exists on installed disk so update-initramfs never fails on missing CONFIG_RD_*
for kimg in /mnt/target/boot/vmlinuz-*; do
  if [ -f "$kimg" ]; then
    kver=$(basename "$kimg" | sed 's/^vmlinuz-//')
    cat << 'CFG_EOF' > "/mnt/target/boot/config-$kver"
CONFIG_RD_GZIP=y
CONFIG_RD_BZIP2=y
CONFIG_RD_LZMA=y
CONFIG_RD_XZ=y
CONFIG_RD_LZO=y
CONFIG_RD_LZ4=y
CONFIG_RD_ZSTD=y
CFG_EOF
  fi
done
cat << 'CFG_EOF' > "/mnt/target/boot/config-6.1.0-50-amd64"
CONFIG_RD_GZIP=y
CONFIG_RD_BZIP2=y
CONFIG_RD_LZMA=y
CONFIG_RD_XZ=y
CONFIG_RD_LZO=y
CONFIG_RD_LZ4=y
CONFIG_RD_ZSTD=y
CFG_EOF

chroot /mnt/target update-initramfs -u -k all >> "$LOG" 2>&1 || true

echo "88"; echo "# Configuring hardened firewall (UFW; SSH disabled by default)..."
chroot /mnt/target ufw default deny incoming >> "$LOG" 2>&1 || true
chroot /mnt/target ufw default allow outgoing >> "$LOG" 2>&1 || true
chroot /mnt/target ufw delete allow 22/tcp >> "$LOG" 2>&1 || true
chroot /mnt/target ufw --force enable >> "$LOG" 2>&1 || true
chroot /mnt/target systemctl enable ufw >> "$LOG" 2>&1 || true
chroot /mnt/target mkdir -p /etc/fail2ban >> "$LOG" 2>&1 || true
if [ -d /mnt/target/etc/fail2ban ] && [ ! -f /mnt/target/etc/fail2ban/jail.local ]; then
  cat << 'F2B_EOF' > /mnt/target/etc/fail2ban/jail.local
[sshd]
enabled = true
backend = systemd
F2B_EOF
  chmod 0644 /mnt/target/etc/fail2ban/jail.local
fi
chroot /mnt/target systemctl enable fail2ban >> "$LOG" 2>&1 || true
chroot /mnt/target systemctl disable ssh ssh.socket >> "$LOG" 2>&1 || true
if [ ! -f /mnt/target/var/lib/tailscale/tailscaled.state ]; then
  chroot /mnt/target systemctl disable tailscaled >> "$LOG" 2>&1 || true
fi
mkdir -p /mnt/target/var/lib/tailscale
chown root:root /mnt/target/var/lib/tailscale
chmod 0700 /mnt/target/var/lib/tailscale

echo "90"; echo "# Installing GRUB bootloader..."
grub-install --target=i386-pc --boot-directory=/mnt/target/boot --recheck "$DRIVE" >> "$LOG" 2>&1 || true
chroot /mnt/target grub-install --target=i386-pc --recheck "$DRIVE" >> "$LOG" 2>&1 || true
chroot /mnt/target update-grub >> "$LOG" 2>&1 || true

echo "95"; echo "# Writing guaranteed bootloader configuration..."
shopt -s nullglob
VMLINUZ_FILES=(/mnt/target/boot/vmlinuz-*)
INITRD_FILES=(/mnt/target/boot/initrd.img-*)
shopt -u nullglob

if [ ${#VMLINUZ_FILES[@]} -gt 0 ] && [ ${#INITRD_FILES[@]} -gt 0 ]; then
  VMLINUZ=$(basename "${VMLINUZ_FILES[-1]}")
  INITRD=$(basename "${INITRD_FILES[-1]}")

  mkdir -p /mnt/target/boot/grub
  cat << GRUBCFG > /mnt/target/boot/grub/grub.cfg
set default="0"
set timeout=5

insmod part_msdos
insmod ext2
set root='hd0,msdos1'
search --no-floppy --fs-uuid --set=root $UUID

menuentry "Revenant OS 1.2 (Build 22.1) - Agentic Linux" --class debian --class gnu-linux --class gnu --class os {
    insmod gzio
    insmod part_msdos
    insmod ext2
    search --no-floppy --fs-uuid --set=root $UUID
    linux /boot/$VMLINUZ root=UUID=$UUID ro quiet splash
    initrd /boot/$INITRD
}

menuentry "Revenant OS 1.2 (Build 22.1) (Recovery Mode)" --class debian --class gnu-linux --class gnu --class os {
    insmod gzio
    insmod part_msdos
    insmod ext2
    search --no-floppy --fs-uuid --set=root $UUID
    linux /boot/$VMLINUZ root=UUID=$UUID ro single
    initrd /boot/$INITRD
}
GRUBCFG
fi

echo "98"; echo "# Finalizing and unmounting..."
sync
mkdir -p /mnt/target/var/log
cp "$LOG" /mnt/target/var/log/revenant_install.log 2>/dev/null || true

umount -l /mnt/target/run 2>/dev/null || true
umount -l /mnt/target/sys 2>/dev/null || true
umount -l /mnt/target/proc 2>/dev/null || true
umount -l /mnt/target/dev/pts 2>/dev/null || true
umount -l /mnt/target/dev 2>/dev/null || true
umount -l /mnt/target 2>/dev/null || true

echo "100"; echo "# Installation Complete!"
) | zenity --progress --title="Installing Revenant OS 1.2 (Build 22.1)" --text="Starting installation..." --percentage=0 --auto-close

if [ -f "$LOG" ] && grep -iq "Installing for i386-pc platform" "$LOG"; then
  zenity --info --title="Success" \
    --text="<b>Revenant OS 1.2 (Build 22.1) has been successfully installed to $DRIVE!</b>\n\nYou can now reboot and remove the USB drive."
else
  zenity --error --title="Error" \
    --text="An error occurred during installation. Check /tmp/revenant_install.log or the target drive."
fi
INSTALLER_FIX_EOF
chmod +x "$PATCH_ROOT/usr/local/bin/Install_Revenant_OS.sh"

echo "[*] Updating version manifest, os-release, and updater tool..."
mkdir -p "$PATCH_ROOT/etc/revenant" "$PATCH_ROOT/usr/local/bin"
cp "$SCRIPT_DIR/version.json" "$PATCH_ROOT/etc/revenant/version.json"
python3 - "$SCRIPT_DIR/version.json" "$PATCH_ROOT/etc/os-release" << 'OSREL_EOF'
import json, pathlib, sys
ver_data = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
ver = ver_data.get("version", "1.2.0")
bld = ver_data.get("build", "22.1")
content = (
    'NAME="Revenant OS"\n'
    f'VERSION_ID="{ver}"\n'
    f'VERSION="{ver} (Build {bld})"\n'
    f'PRETTY_NAME="Revenant OS {ver} (Build {bld})"\n'
    'VERSION_CODENAME=bookworm\n'
    'ID=revenant\n'
    'ID_LIKE=debian\n'
    'HOME_URL="https://sourceforge.net/projects/revenant-os/"\n'
    'SUPPORT_URL="https://sourceforge.net/p/revenant-os/wiki/Home/"\n'
    'BUG_REPORT_URL="https://github.com/Fixitdaz/revenant-os/issues"\n'
)
pathlib.Path(sys.argv[2]).write_text(content, encoding="utf-8")
OSREL_EOF
chmod 0644 "$PATCH_ROOT/etc/os-release"
cp "$SCRIPT_DIR/tools/revenant-update" "$PATCH_ROOT/usr/local/bin/revenant-update"
chmod +x "$PATCH_ROOT/usr/local/bin/revenant-update"

echo "[*] Bundling offline field skills, DTC databases, and Workshop-Manuals directory..."
mkdir -p "$PATCH_ROOT/usr/share/revenant/skills" "$PATCH_ROOT/usr/share/revenant/automotive" "$PATCH_ROOT/etc/skel/Workshop-Manuals"
if [ -d "$SCRIPT_DIR/skills" ]; then
  cp -a "$SCRIPT_DIR/skills/"* "$PATCH_ROOT/usr/share/revenant/skills/" 2>/dev/null || true
fi
curl -fsSL --connect-timeout 10 "https://raw.githubusercontent.com/Wal33D/dtc-database/main/data/dtc_codes.db" -o "$PATCH_ROOT/usr/share/revenant/automotive/dtc_codes.db" 2>/dev/null || true
curl -fsSL --connect-timeout 10 "https://raw.githubusercontent.com/foerbsnavi/OBDex/main/data/generic.min.json" -o "$PATCH_ROOT/usr/share/revenant/automotive/obdex_generic.json" 2>/dev/null || true
cat << 'WMAN_EOF' > "$PATCH_ROOT/etc/skel/Workshop-Manuals/README.txt"
Revenant OS — Private Workshop Manuals Library (Bring Your Own Manual)
======================================================================
Place your legally owned Haynes, OEM, or workshop PDF/TXT/MD manuals here.
Then inside revenant-agent, run:
  /manual import ~/Workshop-Manuals/your-manual.pdf my-tag
  /manual search "head bolt torque"
  /manual list
WMAN_EOF

echo "[*] Installing Amateur Radio launcher, ~/Ham-Logs, and field utilities..."
cat << 'WRAP_HAM' > "$PATCH_ROOT/usr/local/bin/ham"
#!/usr/bin/env bash
exec /usr/local/bin/revenant-agent --mode ham "$@"
WRAP_HAM
chmod +x "$PATCH_ROOT/usr/local/bin/ham"
mkdir -p "$PATCH_ROOT/etc/skel/Ham-Logs"
cat << 'HAM_EOF' > "$PATCH_ROOT/etc/skel/Ham-Logs/README.txt"
Revenant OS — Amateur Radio ADIF 3.1 Field Logs
=================================================
Portable QSOs logged via `revenant-agent` (/qso) are saved here in:
  revenant_field_log.adi

Import directly into QRZ.com, LoTW, POTA, or SOTA!
HAM_EOF
mount --bind /proc "$PATCH_ROOT/proc" 2>/dev/null || true
mount --bind /sys "$PATCH_ROOT/sys" 2>/dev/null || true
mount --bind /dev "$PATCH_ROOT/dev" 2>/dev/null || true
cp /etc/resolv.conf "$PATCH_ROOT/etc/resolv.conf" 2>/dev/null || true
mkdir -p "$PATCH_ROOT/usr/sbin" "$PATCH_ROOT/usr/share/keyrings" "$PATCH_ROOT/etc/apt/sources.list.d"
printf '#!/bin/sh\nexit 101\n' > "$PATCH_ROOT/usr/sbin/policy-rc.d"
chmod +x "$PATCH_ROOT/usr/sbin/policy-rc.d"
curl -fsSL --connect-timeout 15 "https://pkgs.tailscale.com/stable/debian/bookworm.noarmor.gpg" -o "$PATCH_ROOT/usr/share/keyrings/tailscale-archive-keyring.gpg" 2>/dev/null || true
curl -fsSL --connect-timeout 15 "https://pkgs.tailscale.com/stable/debian/bookworm.tailscale-keyring.list" -o "$PATCH_ROOT/etc/apt/sources.list.d/tailscale.list" 2>/dev/null || true
DEBIAN_FRONTEND=noninteractive timeout 180 chroot "$PATCH_ROOT" bash -c "apt-get -o Acquire::http::Timeout=15 update -qq && apt-get -o Acquire::http::Timeout=15 install -y --no-install-recommends libhamlib-utils rtl-sdr direwolf gpsd gpsd-clients chrony tailscale && apt-get clean && rm -rf /var/lib/apt/lists/*" </dev/null >/dev/null 2>&1 || true
rm -f "$PATCH_ROOT/usr/sbin/policy-rc.d"
chroot "$PATCH_ROOT" systemctl disable tailscaled 2>/dev/null || true
mkdir -p "$PATCH_ROOT/var/lib/tailscale"
chown root:root "$PATCH_ROOT/var/lib/tailscale"
chmod 0700 "$PATCH_ROOT/var/lib/tailscale"
rm -f "$PATCH_ROOT/var/lib/tailscale/tailscaled.state" 2>/dev/null || true
if [ -d "$PATCH_ROOT/etc/fail2ban" ] && [ ! -f "$PATCH_ROOT/etc/fail2ban/jail.local" ]; then
  cat << 'F2B_EOF' > "$PATCH_ROOT/etc/fail2ban/jail.local"
[sshd]
enabled = true
backend = systemd
F2B_EOF
  chmod 0644 "$PATCH_ROOT/etc/fail2ban/jail.local"
fi
umount -l "$PATCH_ROOT/dev" 2>/dev/null || true
umount -l "$PATCH_ROOT/sys" 2>/dev/null || true
umount -l "$PATCH_ROOT/proc" 2>/dev/null || true

echo "[*] Running Clean-Room Privacy Sanitization Pass on SquashFS..."
# Remove any leftover personal builder accounts, home directories, Wi-Fi creds, SSH keys, and histories
chroot "$PATCH_ROOT" userdel -r -f fixitdaz 2>/dev/null || true
rm -rf "$PATCH_ROOT/home/fixitdaz" "$PATCH_ROOT/etc/sudoers.d/"*fixitdaz* 2>/dev/null || true
echo "revenant" > "$PATCH_ROOT/etc/hostname"
cat << 'HOSTS_EOF' > "$PATCH_ROOT/etc/hosts"
127.0.0.1	localhost
127.0.1.1	revenant
::1		localhost ip6-localhost ip6-loopback
HOSTS_EOF
rm -f "$PATCH_ROOT/etc/NetworkManager/system-connections/"* 2>/dev/null || true
rm -rf "$PATCH_ROOT/root/.ssh/"* "$PATCH_ROOT/home/"*/.ssh/* 2>/dev/null || true
rm -f "$PATCH_ROOT/root/.bash_history" "$PATCH_ROOT/home/"*/.bash_history 2>/dev/null || true
rm -f "$PATCH_ROOT/root/.local/share/fish/fish_history" "$PATCH_ROOT/home/"*/.local/share/fish/fish_history 2>/dev/null || true
for rev_dir in "$PATCH_ROOT/root/.revenant" "$PATCH_ROOT/home/"*/.revenant "$PATCH_ROOT/etc/skel/.revenant"; do
  if [ -d "$rev_dir" ]; then
    rm -f "$rev_dir/cloud.conf" "$rev_dir/dvsa_mot.json" "$rev_dir/manuals.db" "$rev_dir/agent_history" "$rev_dir/agent_memory.json" 2>/dev/null || true
    rm -rf "$rev_dir/sessions/"* 2>/dev/null || true
  fi
done
rm -f "$PATCH_ROOT/var/log/"*.log "$PATCH_ROOT/var/log/apt/"*.log 2>/dev/null || true
rm -rf "$PATCH_ROOT/root/.npm" "$PATCH_ROOT/root/.cache" "$PATCH_ROOT/home/"*/.npm "$PATCH_ROOT/home/"*/.cache "$PATCH_ROOT/tmp/"* 2>/dev/null || true

echo "[*] Writing GRUB bootloader configuration for ISO..."
cat << 'EOF' > "$WORKSPACE_DIR/image/boot/grub/grub.cfg"
set default="0"
set timeout=5

insmod png
insmod part_msdos
insmod ext2

if background_image /boot/grub/splash.png; then
  set color_normal=light-gray/black
  set color_highlight=cyan/black
fi

menuentry "Revenant OS 1.2 (Build 22.1) - Unified Field Agent (Offline Voice + Local AI + OpenViking Memory)" {
    linux /live/vmlinuz boot=live components username=user hostname=revenant quiet splash
    initrd /live/initrd.img
}

menuentry "Revenant OS 1.2 (Build 22.1) (Safe Graphics / Failsafe)" {
    linux /live/vmlinuz boot=live components username=user hostname=revenant nomodeset
    initrd /live/initrd.img
}
EOF

echo "[*] Packaging patched SquashFS (xz compression)..."
mksquashfs "$PATCH_ROOT" "$WORKSPACE_DIR/image/live/filesystem.squashfs" -comp xz -b 1M

check_iso_size_budget() {
  local sqfs_path="$1"
  local warn_bytes=3758096384   # 3.50 GiB
  local fail_bytes=4133906022   # 3.85 GiB
  local limit_bytes=4294967295  # 4.00 GiB ISO-9660 single-file ceiling
  local sz_bytes="${REVENANT_TEST_SQUASHFS_BYTES:-}"
  if [ -z "$sz_bytes" ]; then
    sz_bytes=$(stat -c '%s' "$sqfs_path")
  fi
  local headroom_mb=$(( (limit_bytes - sz_bytes) / 1048576 ))
  local sz_mb=$(( sz_bytes / 1048576 ))
  echo "[*] SquashFS size: ${sz_mb} MiB (${sz_bytes} bytes) | Headroom before 4 GiB ceiling: ${headroom_mb} MiB"
  if [ "$sz_bytes" -ge "$fail_bytes" ]; then
    echo "[!] ERROR: SquashFS exceeds 3.85 GiB budget (${sz_bytes} >= ${fail_bytes}). Move large packages into optional packs before building." >&2
    return 1
  elif [ "$sz_bytes" -ge "$warn_bytes" ]; then
    echo "[!] WARNING: SquashFS exceeds 3.50 GiB warning threshold (${sz_bytes} >= ${warn_bytes})." >&2
  fi
  return 0
}
check_iso_size_budget "$WORKSPACE_DIR/image/live/filesystem.squashfs"

if [ -x "$SCRIPT_DIR/tools/revenant-build-record" ]; then
  SQFS_BYTES=$(stat -c '%s' "$WORKSPACE_DIR/image/live/filesystem.squashfs" 2>/dev/null || echo 0)
  python3 "$SCRIPT_DIR/tools/revenant-build-record" --repo "$SCRIPT_DIR" --out-dir "$SCRIPT_DIR/docs/build-records" --models-dir "$PATCH_ROOT/opt/models" --dpkg-status "$PATCH_ROOT/var/lib/dpkg/status" --squashfs-bytes "$SQFS_BYTES" 2>/dev/null || true
fi

echo "[*] Building 1.2 Build 22.1 ISO with hybrid bootloader..."
TMP_ISO="/var/tmp/revenant_os_1.2_build22.1.iso"
grub-mkrescue -o "$TMP_ISO" "$WORKSPACE_DIR/image" --product-name="Revenant OS" --product-version="1.2 (Build 22.1)"
cp -f "$TMP_ISO" "$ISO_TARGET"
cp -f "$TMP_ISO" "$ISO_ALIAS"
rm -f "$TMP_ISO"

echo "[*] Cleaning up workspace..."
rm -rf "$WORKSPACE_DIR" "$PATCH_ROOT"

echo "[*] Build Complete! Revenant OS 1.2 (Build 22.1) ISO ready at: $ISO_TARGET"
ls -lh "$ISO_TARGET" "$ISO_ALIAS"

