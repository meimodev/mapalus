#!/usr/bin/env bash
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Detect flutter command (fvm flutter vs flutter)
if command -v fvm &>/dev/null && [ -f "$SCRIPT_DIR/.fvmrc" ]; then
  FLUTTER="fvm flutter"
else
  FLUTTER="flutter"
fi

usage() {
  echo "Usage: $0 [<app> <platform>]"
  echo ""
  echo "  app:      mapalus | mapalus_partner"
  echo "  platform: android | ios"
  echo ""
  echo "  Without arguments, runs in interactive mode."
  echo "  With both arguments, skips prompts and auto-selects the first available device."
  exit 1
}

# ── Parse arguments ──────────────────────────────────────────────────
NONINTERACTIVE=false
if [ $# -eq 2 ]; then
  NONINTERACTIVE=true
  case "$1" in
    mapalus) APP="mapalus"; APP_DIR="$SCRIPT_DIR/apps/mapalus" ;;
    mapalus_partner) APP="mapalus_partner"; APP_DIR="$SCRIPT_DIR/apps/mapalus_partner" ;;
    *) echo -e "${RED}Unknown app: $1${NC}"; echo ""; usage ;;
  esac
  case "$2" in
    android) PLATFORM="android"; PLATFORM_LABEL="Android"; EMU_PLATFORM="android" ;;
    ios) PLATFORM="ios"; PLATFORM_LABEL="iOS"; EMU_PLATFORM="ios" ;;
    *) echo -e "${RED}Unknown platform: $2${NC}"; echo ""; usage ;;
  esac
elif [ $# -gt 0 ]; then
  usage
fi

echo -e "${BOLD}${CYAN}╔══════════════════════════════════════╗${NC}"
echo -e "${BOLD}${CYAN}║        Mapalus App Launcher          ║${NC}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════╝${NC}"
echo ""

# ── Helper: parse flutter device/emulator lines into arrays ────────
# Each line format: "  NAME • ID • ..."
# Sets global DEVICE_NAMES[] and DEVICE_IDS[]
parse_lines() {
  local platform_filter="$1"
  local output="$2"
  DEVICE_NAMES=()
  DEVICE_IDS=()

  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    [[ "$line" =~ ^(Found|No|Id|To run|$) ]] && continue
    if [[ "$line" == *"•"* ]]; then
      IFS='•' read -ra PARTS <<< "$line"
      DEV_NAME=$(echo "${PARTS[0]}" | xargs)
      DEV_ID=$(echo "${PARTS[1]}" | xargs)
      DEV_PLATFORM=$(echo "${PARTS[2]}" | xargs)

      if [[ -z "$platform_filter" ]] || [[ "$DEV_PLATFORM" == "$platform_filter"* ]]; then
        DEVICE_NAMES+=("$DEV_NAME")
        DEVICE_IDS+=("$DEV_ID")
      fi
    fi
  done <<< "$output"
}

# ── Helper: numbered menu selection (uses global DEVICE_NAMES/DEVICE_IDS) ─
select_from_list() {
  local prompt="$1"
  local count=${#DEVICE_NAMES[@]}

  for i in $(seq 0 $((count - 1))); do
    echo -e "  ${GREEN}$((i+1))${NC}) ${DEVICE_NAMES[$i]} ${CYAN}(${DEVICE_IDS[$i]})${NC}" >&2
  done
  echo "" >&2
  while true; do
    read -r -p "$(echo -e "${YELLOW}${prompt} [1-${count}]:${NC} ")" choice
    if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "$count" ]; then
      echo "${DEVICE_IDS[$((choice-1))]}"
      return 0
    fi
    echo -e "${RED}Invalid choice. Please enter 1-${count}.${NC}" >&2
  done
}

# ── Step 1: Select app (interactive only) ───────────────────────────
if [ "$NONINTERACTIVE" = false ]; then
  echo -e "${BOLD}Select app:${NC}"
  echo -e "  ${GREEN}1${NC}) mapalus"
  echo -e "  ${GREEN}2${NC}) mapalus_partner"
  echo ""
  while true; do
    read -r -p "$(echo -e "${YELLOW}Enter choice [1-2]:${NC} ")" app_choice
    case "$app_choice" in
      1) APP="mapalus"; APP_DIR="$SCRIPT_DIR/apps/mapalus"; break ;;
      2) APP="mapalus_partner"; APP_DIR="$SCRIPT_DIR/apps/mapalus_partner"; break ;;
      *) echo -e "${RED}Invalid choice. Please enter 1 or 2.${NC}" ;;
    esac
  done
  echo -e "${GREEN}✓ Selected app: ${BOLD}$APP${NC}"
  echo ""
fi

# ── Step 2: Select platform (interactive only) ──────────────────────
if [ "$NONINTERACTIVE" = false ]; then
  echo -e "${BOLD}Select platform:${NC}"
  echo -e "  ${GREEN}1${NC}) Android"
  echo -e "  ${GREEN}2${NC}) iOS"
  echo ""
  while true; do
    read -r -p "$(echo -e "${YELLOW}Enter choice [1-2]:${NC} ")" plat_choice
    case "$plat_choice" in
      1) PLATFORM="android"; PLATFORM_LABEL="Android"; EMU_PLATFORM="android"; break ;;
      2) PLATFORM="ios"; PLATFORM_LABEL="iOS"; EMU_PLATFORM="ios"; break ;;
      *) echo -e "${RED}Invalid choice. Please enter 1 or 2.${NC}" ;;
    esac
  done
  echo -e "${GREEN}✓ Selected platform: ${BOLD}$PLATFORM_LABEL${NC}"
  echo ""
fi

cd "$APP_DIR"

# ── Step 3: List & select device ────────────────────────────────────
echo -e "${BOLD}Fetching connected devices...${NC}"
echo ""

DEVICES_RAW=$($FLUTTER devices 2>&1) || {
  echo -e "${RED}Failed to get device list. Is Flutter set up correctly?${NC}"
  exit 1
}

parse_lines "$PLATFORM" "$DEVICES_RAW"
DEV_COUNT=${#DEVICE_NAMES[@]}

if [ "$DEV_COUNT" -eq 0 ]; then
  echo -e "${YELLOW}No $PLATFORM_LABEL device currently connected.${NC}"
  echo ""

  # Check for available emulators
  EMULATORS_RAW=$($FLUTTER emulators 2>&1) || true
  parse_lines "$EMU_PLATFORM" "$EMULATORS_RAW"
  EMU_COUNT=${#DEVICE_NAMES[@]}

  if [ "$EMU_COUNT" -eq 0 ]; then
    echo -e "${RED}No $PLATFORM_LABEL emulators found either.${NC}"
    echo -e "${YELLOW}Please connect a device or create an emulator, then re-run.${NC}"
    exit 1
  fi

  echo -e "${BOLD}Available emulators to launch:${NC}"
  echo -e "  ${GREEN}0${NC}) Cancel / quit"
  for i in "${!DEVICE_NAMES[@]}"; do
    echo -e "  ${GREEN}$((i+1))${NC}) Launch ${DEVICE_NAMES[$i]} ${CYAN}(${DEVICE_IDS[$i]})${NC}"
  done
  echo ""

  while true; do
    read -r -p "$(echo -e "${YELLOW}Launch emulator [0-${EMU_COUNT}]:${NC} ")" emu_choice
    if [ "$emu_choice" == "0" ]; then
      echo -e "${RED}Cancelled.${NC}"
      exit 0
    fi
    if [[ "$emu_choice" =~ ^[0-9]+$ ]] && [ "$emu_choice" -ge 1 ] && [ "$emu_choice" -le "$EMU_COUNT" ]; then
      EMU_ID="${DEVICE_IDS[$((emu_choice-1))]}"
      EMU_NAME="${DEVICE_NAMES[$((emu_choice-1))]}"
      break
    fi
    echo -e "${RED}Invalid choice. Please enter 0-${EMU_COUNT}.${NC}"
  done

  echo ""
  echo -e "${CYAN}Launching emulator: $EMU_NAME...${NC}"
  $FLUTTER emulators --launch "$EMU_ID" &
  EMULATOR_PID=$!

  echo -e "${YELLOW}Waiting for emulator to boot (this may take 30-60s)...${NC}"

  MAX_WAIT=90
  WAITED=0
  while [ "$WAITED" -lt "$MAX_WAIT" ]; do
    sleep 3
    WAITED=$((WAITED + 3))
    DEVICES_RAW=$($FLUTTER devices 2>&1) || true
    parse_lines "$PLATFORM" "$DEVICES_RAW"
    for dev_id in "${DEVICE_IDS[@]}"; do
      if [[ "$dev_id" == emulator-* ]] || [[ "$dev_id" == adb-* ]]; then
        SELECTED_DEVICE="$dev_id"
        SELECTED_NAME="${DEVICE_NAMES[0]}"
        break 2
      fi
    done
    echo -ne "${YELLOW}  Still waiting... (${WAITED}s)${NC}\r"
  done
  echo ""

  if [ -z "${SELECTED_DEVICE:-}" ]; then
    echo -e "${RED}Emulator did not appear in device list within ${MAX_WAIT}s.${NC}"
    kill "$EMULATOR_PID" 2>/dev/null || true
    exit 1
  fi

  echo -e "${GREEN}✓ Emulator ready: ${BOLD}$SELECTED_DEVICE${NC}"
  echo ""
else
  if [ "$NONINTERACTIVE" = true ]; then
    SELECTED_DEVICE="${DEVICE_IDS[0]}"
    SELECTED_NAME="${DEVICE_NAMES[0]}"
    echo -e "${GREEN}✓ Auto-selected device: ${BOLD}$SELECTED_NAME${NC}"
    echo ""
  else
    echo -e "${BOLD}Select device:${NC}"
    SELECTED_DEVICE=$(select_from_list "Enter choice")
    SELECTED_NAME=""
    for i in "${!DEVICE_IDS[@]}"; do
      if [ "${DEVICE_IDS[$i]}" == "$SELECTED_DEVICE" ]; then
        SELECTED_NAME="${DEVICE_NAMES[$i]}"
        break
      fi
    done
    echo -e "${GREEN}✓ Selected device: ${BOLD}$SELECTED_NAME${NC}"
    echo ""
  fi
fi

# ── Step 4: Run ─────────────────────────────────────────────────────
echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}  App:${NC}      $APP"
echo -e "${BOLD}  Platform:${NC} $PLATFORM_LABEL"
echo -e "${BOLD}  Device:${NC}   $SELECTED_NAME ($SELECTED_DEVICE)"
echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "${GREEN}Launching $APP on $SELECTED_DEVICE...${NC}"
echo ""

exec $FLUTTER run -d "$SELECTED_DEVICE"
