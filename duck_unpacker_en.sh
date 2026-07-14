#!/bin/bash
#
# ==============================================================================
# PROJECT: DuckStation ISO/BIN/CUE Unpacker & Mover (VFS-Engine)
# STATUS: FINAL FIX (CUE REGISTER REPAIR & TERMINAL IFACE FIXED)
#
# ==============================================================================

export DISPLAY=:0
export XDG_RUNTIME_DIR=/run/user/$(id -u)
REAL_SCRIPT_PATH=$(realpath "${BASH_SOURCE}")
RAW_URL="$1"
MODE="$2"
PATH_ENC="${RAW_URL#file://}"
REAL_PATH=$(printf '%b' "${PATH_ENC//%/\\x}")

# --- 1. MENU INSTALLATION ---
if [ -z "$1" ]; then
  mkdir -p ~/.local/share/kio/servicemenus
  echo "[Desktop Entry]"
Type=Service
ServiceTypes=KonqPopupMenu/Plugin
MimeType=application/x-cd-image;model/x.iti.iso;application/x-cue;
Actions=unpackAuto;unpackChangePath;
X-KDE-Submenu=DuckStation Manager
X-KDE-Priority=TopLevel
Icon=drive-removable-media-usb

[Desktop Action unpackAuto]
Name=Move game
Icon=archive-extract
Exec=konsole -e \"$REAL_SCRIPT_PATH\" %u --auto

[Desktop Action unpackChangePath]
Name=Move game to...
Icon=document-export
Exec=konsole -e \"$REAL_SCRIPT_PATH\" %u --change-path" > ~/.local/share/kio/servicemenus/duck_unpacker.desktop

  mkdir -p ~/.local/share/kservices5/ServiceMenus/ 2>/dev/null
  cp ~/.local/share/kio/servicemenus/duck_unpacker.desktop ~/.local/share/kservices5/ServiceMenus/ 2>/dev/null
  chmod +x ~/.local/share/kio/servicemenus/duck_unpacker.desktop 2>/dev/null

  kdialog --msgbox "DuckStation Manager activated." &
  exit 0
fi

if [ ! -f "$REAL_PATH" ] && [ "$MODE" != "--change-path" ]; then
  exit 1
fi

BASE_NAME=$(basename "$REAL_PATH" | sed -r 's/\.(iso|cue|bin)//g')
CONFIG_FILE="$HOME/.duckstation_mover_config.conf"

G='\033[0;32m' && B='\033[0;34m' && Y='\033[1;33m' && NC='\033[0m'

# --- PATH MANAGEMENT ---
SAVED_PATH=$(grep "^TARGET_DIR=" "$CONFIG_FILE" | tail -n 1 | cut -d'=' -f2-)

if [ "$MODE" == "--change-path" ] || [ -z "$SAVED_PATH" ] || [ ! -d "$SAVED_PATH" ]; then
  USER_PATH=$(kdialog --title "Select folder for DuckStation games" --getexistingdirectory "$HOME")
  if [ -n "$USER_PATH" ]; then
    sed -i '/^TARGET_DIR=/d' "$CONFIG_FILE" 2>/dev/null
    echo "TARGET_DIR=$USER_PATH" >> "$CONFIG_FILE"
    SAVED_PATH="$USER_PATH"
    if [ "$MODE" == "--change-path" ]; then
      MODE="--auto"
    fi
  else
    exit 1
  fi
fi

FINAL_DEST_DIR="$SAVED_PATH"
clear

# --- WINDOW INTERFACE INITIALIZATION ---
LINES=$(tput lines)
SCROLL_REGION=$((LINES - 4))
printf "\033[1;%dr" "$SCROLL_REGION"

echo -e "${B}======================================================================${NC}"
echo -e "${Y} Game Transfer v1.3 (DuckStation) ${NC}"
echo -e "${B}======================================================================${NC}"
echo -e "${B}TARGET:${NC} ${G}${BASE_NAME}${NC}"

mkdir -p "$FINAL_DEST_DIR"
chmod 777 "$FINAL_DEST_DIR" 2>/dev/null

# --- PRETTY STATUS FUNCTION (INTERFACE SHIFT FIX) ---
process_output() {
  local last_p="0"
  while read -d $'\r' -r line || read -r line; do
    if [[ "$line" =~ ([0-9]{1,3})\% ]]; then
      last_p="${BASH_REMATCH}"
    else
      # Cut off rsync progress bar garbage, output clean filenames only
      clean_line=$(echo "$line" | sed -r 's/[0-9]{1,3}%//g; s/[0-9:.]+ *[A-Za-z\/s]*$//g' | tr -d '\r' | xargs)
      if [[ -n "$clean_line" && "$clean_line" != "..." && ! "$clean_line" =~ ^[0-9]+$ ]]; then
        printf "\033[%d;1H\033[K${G}COPYING:${NC} %s\n" "$((SCROLL_REGION - 1))" "$clean_line"
      fi
    fi

    # Update strictly fixed footer without header scrolling
    printf "\033[%d;1H${B}======================================================================${NC}" "$((SCROLL_REGION + 1))"
    printf "\033[%d;1H\033[K${B} STATUS:${NC} ${G}TRANSFERRING GAME [${last_p}%%]${NC}" "$((SCROLL_REGION + 2))"
    printf "\033[%d;1H${B}======================================================================${NC}" "$((SCROLL_REGION + 3))"
    printf "\033[%d;1H" "$((SCROLL_REGION - 1))"
  done
}

# --- PROCESSING FOR CUE / BIN FILES ---
FILE_EXT="${REAL_PATH##*.}"
FILE_EXT_LOWER=$(echo "$FILE_EXT" | tr '[:upper:]' '[:lower:]')

if [[ "$FILE_EXT_LOWER" == "cue" || "$FILE_EXT_LOWER" == "bin" ]]; then
  DIR_SOURCE=$(dirname "$REAL_PATH")
  NO_EXT_NAME=$(basename "$REAL_PATH" ."$FILE_EXT")

  cd "$DIR_SOURCE" || exit 1

  # Copy game tracks
  rsync -ah --progress "${NO_EXT_NAME}"* "$FINAL_DEST_DIR/" 2>&1 | process_output
  sync

  # CASE FIX FOR LINUX (Synchronizing .cue contents with files on disk)
  TARGET_CUE="$FINAL_DEST_DIR/${NO_EXT_NAME}.cue"
  if [ -f "$TARGET_CUE" ]; then
    # Look inside .cue for a line mentioning FILE and extract the filename
    CUE_INTERNAL_BIN=$(grep -i "FILE " "$TARGET_CUE" | head -n 1 | sed -r 's/.*FILE "(.*)" BINARY.*/\1/')
    if [ -n "$CUE_INTERNAL_BIN" ]; then
      # Look for how this .bin file is actually named on disk in the target folder
      REAL_BIN_NAME=$(find "$FINAL_DEST_DIR" -maxdepth 1 -iname "$CUE_INTERNAL_BIN" -printf "%f\n" | head -n 1)
      if [[ -n "$REAL_BIN_NAME" && "$CUE_INTERNAL_BIN" != "$REAL_BIN_NAME" ]]; then
        # Overwrite the name inside .cue, matching the real filename on disk
        sed -i "s/$CUE_INTERNAL_BIN/$REAL_BIN_NAME/g" "$TARGET_CUE"
      fi
    fi
  fi

# --- PROCESSING FOR ISO (MOUNTING) ---
elif [[ "$FILE_EXT_LOWER" == "iso" ]]; then
  LOOP_DEV=$(udisksctl loop-setup -f "$REAL_PATH" --no-user-interaction 2>/dev/null | grep -o '/dev/loop[0-9]*')

  if [ -n "$LOOP_DEV" ]; then
    MOUNT_INFO=$(udisksctl mount -b "$LOOP_DEV" --no-user-interaction 2>/dev/null)
    ACTUAL_MOUNT=$(echo "$MOUNT_INFO" | grep -o '/run/media/[^ ]*')

    if [ -d "$ACTUAL_MOUNT" ]; then
      cd "$ACTUAL_MOUNT" || exit 1
      rsync -ah --progress ./ "$FINAL_DEST_DIR/" 2>&1 | process_output
      sync

      udisksctl unmount -b "$LOOP_DEV" --no-user-interaction 2>/dev/null
      udisksctl loop-delete -b "$LOOP_DEV" --no-user-interaction 2>/dev/null
    else
      echo "❌ Virtual disk mount error." | process_output
      udisksctl loop-delete -b "$LOOP_DEV" --no-user-interaction 2>/dev/null
      exit 1
    fi
  else
    echo "❌ Failed to create loop device for ISO." | process_output
    exit 1
  fi
fi

# --- RESET SCROLL REGION AND FINAL STATUS ---
printf "\033[r\033[%d;1H\033[J" "$((SCROLL_REGION + 1))"

echo -e "\n${B}======================================================================${NC}"
echo -e "${G}Status: Game successfully transferred!${NC}"
echo -e "${B}======================================================================${NC}"

# Access rights for the entire folder with all games
chmod -R 777 "$FINAL_DEST_DIR" 2>/dev/null

# Window autoclose
for i in {3..1}; do
  echo -ne "${Y}[Autoclose]: in $i sec... ${NC}\r"
  sleep 1
done

if [ -n "$KONSOLE_VERSION" ]; then
  kill -9 $PPID 2>/dev/null
else
  exit 0
fi
