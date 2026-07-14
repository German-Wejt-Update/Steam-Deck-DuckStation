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

# --- 1. MENÜINSTALLATION ---
if [ -z "$1" ]; then
  mkdir -p ~/.local/share/kio/servicemenus
  echo "[Desktop Entry]"
Type=Service
ServiceTypes=KonqPopupMenu/Plugin
MimeType=application/x-cd-image;model/x.iti.iso;application/x-cue;
Actions=unpackAuto;unpackChangePath;
X-KDE-Submenu=DuckStation-Manager
X-KDE-Priority=TopLevel
Icon=drive-removable-media-usb

[Desktop Action unpackAuto]
Name=Spiel verschieben
Icon=archive-extract
Exec=konsole -e \"$REAL_SCRIPT_PATH\" %u --auto

[Desktop Action unpackChangePath]
Name=Spiel verschieben nach...
Icon=document-export
Exec=konsole -e \"$REAL_SCRIPT_PATH\" %u --change-path" > ~/.local/share/kio/servicemenus/duck_unpacker.desktop

  mkdir -p ~/.local/share/kservices5/ServiceMenus/ 2>/dev/null
  cp ~/.local/share/kio/servicemenus/duck_unpacker.desktop ~/.local/share/kservices5/ServiceMenus/ 2>/dev/null
  chmod +x ~/.local/share/kio/servicemenus/duck_unpacker.desktop 2>/dev/null

  kdialog --msgbox "DuckStation-Manager aktiviert." &
  exit 0
fi

if [ ! -f "$REAL_PATH" ] && [ "$MODE" != "--change-path" ]; then
  exit 1
fi

BASE_NAME=$(basename "$REAL_PATH" | sed -r 's/\.(iso|cue|bin)//g')
CONFIG_FILE="$HOME/.duckstation_mover_config.conf"

G='\033[0;32m' && B='\033[0;34m' && Y='\033[1;33m' && NC='\033[0m'

# --- PFADVERWALTUNG ---
SAVED_PATH=$(grep "^TARGET_DIR=" "$CONFIG_FILE" | tail -n 1 | cut -d'=' -f2-)

if [ "$MODE" == "--change-path" ] || [ -z "$SAVED_PATH" ] || [ ! -d "$SAVED_PATH" ]; then
  USER_PATH=$(kdialog --title "Ordner für DuckStation-Spiele auswählen" --getexistingdirectory "$HOME")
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

# --- INITIALISIERUNG DER FENSTEROBERFLÄCHE ---
LINES=$(tput lines)
SCROLL_REGION=$((LINES - 4))
printf "\033[1;%dr" "$SCROLL_REGION"

echo -e "${B}======================================================================${NC}"
echo -e "${Y} Spielübertragung v1.3 (DuckStation) ${NC}"
echo -e "${B}======================================================================${NC}"
echo -e "${B}ZIEL:${NC} ${G}${BASE_NAME}${NC}"

mkdir -p "$FINAL_DEST_DIR"
chmod 777 "$FINAL_DEST_DIR" 2>/dev/null

# --- FUNKTION FÜR SCHÖNEN STATUS (OBERFLÄCHENVERSCHIEBUNG-FIX) ---
process_output() {
  local last_p="0"
  while read -d $'\r' -r line || read -r line; do
    if [[ "$line" =~ ([0-9]{1,3})\% ]]; then
      last_p="${BASH_REMATCH}"
    else
      # Müll der rsync-Fortschrittsanzeige abschneiden, nur reine Dateinamen ausgeben
      clean_line=$(echo "$line" | sed -r 's/[0-9]{1,3}%//g; s/[0-9:.]+ *[A-Za-z\/s]*$//g' | tr -d '\r' | xargs)
      if [[ -n "$clean_line" && "$clean_line" != "..." && ! "$clean_line" =~ ^[0-9]+$ ]]; then
        printf "\033[%d;1H\033[K${G}KOPIEREN:${NC} %s\n" "$((SCROLL_REGION - 1))" "$clean_line"
      fi
    fi

    # Strikt fixierte Fußzeile ohne Scrollen der Kopfzeile aktualisieren
    printf "\033[%d;1H${B}======================================================================${NC}" "$((SCROLL_REGION + 1))"
    printf "\033[%d;1H\033[K${B} STATUS:${NC} ${G}SPIEL WIRD ÜBERTRAGEN [${last_p}%%]${NC}" "$((SCROLL_REGION + 2))"
    printf "\033[%d;1H${B}======================================================================${NC}" "$((SCROLL_REGION + 3))"
    printf "\033[%d;1H" "$((SCROLL_REGION - 1))"
  done
}

# --- VERARBEITUNG FÜR CUE- / BIN-DATEIEN ---
FILE_EXT="${REAL_PATH##*.}"
FILE_EXT_LOWER=$(echo "$FILE_EXT" | tr '[:upper:]' '[:lower:]')

if [[ "$FILE_EXT_LOWER" == "cue" || "$FILE_EXT_LOWER" == "bin" ]]; then
  DIR_SOURCE=$(dirname "$REAL_PATH")
  NO_EXT_NAME=$(basename "$REAL_PATH" ."$FILE_EXT")

  cd "$DIR_SOURCE" || exit 1

  # Spieltracks kopieren
  rsync -ah --progress "${NO_EXT_NAME}"* "$FINAL_DEST_DIR/" 2>&1 | process_output
  sync

  # SCHREIBWEISEN-FIX FÜR LINUX (Synchronisation des Inhalts der .cue mit den Dateien auf der Festplatte)
  TARGET_CUE="$FINAL_DEST_DIR/${NO_EXT_NAME}.cue"
  if [ -f "$TARGET_CUE" ]; then
    # Innerhalb der .cue nach einer Zeile mit FILE suchen und den Dateinamen extrahieren
    CUE_INTERNAL_BIN=$(grep -i "FILE " "$TARGET_CUE" | head -n 1 | sed -r 's/.*FILE "(.*)" BINARY.*/\1/')
    if [ -n "$CUE_INTERNAL_BIN" ]; then
      # Suchen, wie diese .bin-Datei real auf der Festplatte im Zielordner heißt
      REAL_BIN_NAME=$(find "$FINAL_DEST_DIR" -maxdepth 1 -iname "$CUE_INTERNAL_BIN" -printf "%f\n" | head -n 1)
      if [[ -n "$REAL_BIN_NAME" && "$CUE_INTERNAL_BIN" != "$REAL_BIN_NAME" ]]; then
        # Den Namen innerhalb der .cue überschreiben, um ihn an den realen Dateinamen auf der Festplatte anzupassen
        sed -i "s/$CUE_INTERNAL_BIN/$REAL_BIN_NAME/g" "$TARGET_CUE"
      fi
    fi
  fi

# --- VERARBEITUNG FÜR ISO (MOUNTEN) ---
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
      echo "❌ Fehler beim Mounten des virtuellen Datenträgers." | process_output
      udisksctl loop-delete -b "$LOOP_DEV" --no-user-interaction 2>/dev/null
      exit 1
    fi
  else
    echo "❌ Loop-Gerät für ISO konnte nicht erstellt werden." | process_output
    exit 1
  fi
fi

# --- SCROLL-REGION ZURÜCKSETZEN UND ENDGÜLTIGER STATUS ---
printf "\033[r\033[%d;1H\033[J" "$((SCROLL_REGION + 1))"

echo -e "\n${B}======================================================================${NC}"
echo -e "${G}Status: Spiel erfolgreich übertragen!${NC}"
echo -e "${B}======================================================================${NC}"

# Zugriffsrechte für den gesamten Ordner mit allen Spielen
chmod -R 777 "$FINAL_DEST_DIR" 2>/dev/null

# Automatisches Schließen des Fensters
for i in {3..1}; do
  echo -ne "${Y}[Auto-Schließen]: in $i Sek... ${NC}\r"
  sleep 1
done

if [ -n "$KONSOLE_VERSION" ]; then
  kill -9 $PPID 2>/dev/null
else
  exit 0
fi
