```bash

#!/bin/bash
# ==============================================================================
# PROJECT: DuckStation ISO/BIN/CUE Unpacker & Mover (VFS-Engine)
# STATUS: FINAL FIX (CUE REGISTER REPAIR & TERMINAL IFACE FIXED)
# ==============================================================================

export DISPLAY=:0
export XDG_RUNTIME_DIR=/run/user/$(id -u)
REAL_SCRIPT_PATH=$(realpath "${BASH_SOURCE}")
RAW_URL="$1"
MODE="$2"
PATH_ENC="${RAW_URL#file://}"
REAL_PATH=$(printf '%b' "${PATH_ENC//%/\\x}")

# --- 1. УСТАНОВКА МЕНЮ ---
if [ -z "$1" ]; then
    mkdir -p ~/.local/share/kio/servicemenus
    echo "[Desktop Entry]
Type=Service
ServiceTypes=KonqPopupMenu/Plugin
MimeType=application/x-cd-image;model/x.iti.iso;application/x-cue;
Actions=unpackAuto;unpackChangePath;
X-KDE-Submenu=Менеджер DuckStation
X-KDE-Priority=TopLevel
Icon=drive-removable-media-usb

[Desktop Action unpackAuto]
Name=Перенести игру
Icon=archive-extract
Exec=konsole -e \"$REAL_SCRIPT_PATH\" %u --auto

[Desktop Action unpackChangePath]
Name=Перенести игру в...
Icon=document-export
Exec=konsole -e \"$REAL_SCRIPT_PATH\" %u --change-path" > ~/.local/share/kio/servicemenus/duck_unpacker.desktop

    mkdir -p ~/.local/share/kservices5/ServiceMenus/ 2>/dev/null
    cp ~/.local/share/kio/servicemenus/duck_unpacker.desktop ~/.local/share/kservices5/ServiceMenus/ 2>/dev/null
    chmod +x ~/.local/share/kio/servicemenus/duck_unpacker.desktop 2>/dev/null

    kdialog --msgbox "Менеджер DuckStation активирован." &
    exit 0
fi

if [ ! -f "$REAL_PATH" ] && [ "$MODE" != "--change-path" ]; then
    exit 1
fi

BASE_NAME=$(basename "$REAL_PATH" | sed -r 's/\.(iso|cue|bin)//g')
CONFIG_FILE="$HOME/.duckstation_mover_config.conf"

G='\033[0;32m' && B='\033[0;34m' && Y='\033[1;33m' && NC='\033[0m'

# --- УПРАВЛЕНИЕ ПУТЯМИ ---
SAVED_PATH=$(grep "^TARGET_DIR=" "$CONFIG_FILE" | tail -n 1 | cut -d'=' -f2-)

if [ "$MODE" == "--change-path" ] || [ -z "$SAVED_PATH" ] || [ ! -d "$SAVED_PATH" ]; then
    USER_PATH=$(kdialog --title "Выберите папку для игр DuckStation" --getexistingdirectory "$HOME")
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

# --- ИНИЦИАЛИЗАЦИЯ ИНТЕРФЕЙСА ОКНА ---
LINES=$(tput lines)
SCROLL_REGION=$((LINES - 4))
printf "\033[1;%dr" "$SCROLL_REGION"

echo -e "${B}======================================================================${NC}"
echo -e "${Y} Перенос игры v1.3 (DuckStation) ${NC}"
echo -e "${B}======================================================================${NC}"
echo -e "${B}ЦЕЛЬ:${NC} ${G}${BASE_NAME}${NC}"

mkdir -p "$FINAL_DEST_DIR"
chmod 777 "$FINAL_DEST_DIR" 2>/dev/null

# --- ФУНКЦИЯ КРАСИВОГО СТАТУСА (ФИКС СДВИГА ИНТЕРФЕЙСА) ---
process_output() {
    local last_p="0"
    while read -d $'\r' -r line || read -r line; do
        if [[ "$line" =~ ([0-9]{1,3})\% ]]; then
            last_p="${BASH_REMATCH[1]}"
        else
            # Отсекаем мусор прогресс-бара rsync, выводим только чистые имена файлов
            clean_line=$(echo "$line" | sed -r 's/[0-9]{1,3}%//g; s/[0-9:.]+ *[A-Za-z\/s]*$//g' | tr -d '\r' | xargs)
            if [[ -n "$clean_line" && "$clean_line" != "..." && ! "$clean_line" =~ ^[0-9]+$ ]]; then
                printf "\033[%d;1H\033[K${G}КОПИРОВАНИЕ:${NC} %s\n" "$((SCROLL_REGION - 1))" "$clean_line"
            fi
        fi

        # Обновляем строго фиксированный футер без скролла шапки
        printf "\033[%d;1H${B}======================================================================${NC}" "$((SCROLL_REGION + 1))"
        printf "\033[%d;1H\033[K${B} СТАТУС:${NC} ${G}ИГРА ПЕРЕНОСИТСЯ [${last_p}%%]${NC}" "$((SCROLL_REGION + 2))"
        printf "\033[%d;1H${B}======================================================================${NC}" "$((SCROLL_REGION + 3))"
        printf "\033[%d;1H" "$((SCROLL_REGION - 1))"
    done
}

# --- ОБРАБОТКА ДЛЯ CUE / BIN ФАЙЛОВ ---
FILE_EXT="${REAL_PATH##*.}"
FILE_EXT_LOWER=$(echo "$FILE_EXT" | tr '[:upper:]' '[:lower:]')

if [[ "$FILE_EXT_LOWER" == "cue" || "$FILE_EXT_LOWER" == "bin" ]]; then
    DIR_SOURCE=$(dirname "$REAL_PATH")
    NO_EXT_NAME=$(basename "$REAL_PATH" ."$FILE_EXT")

    cd "$DIR_SOURCE" || exit 1

    # Копируем треки игры
    rsync -ah --progress "${NO_EXT_NAME}"* "$FINAL_DEST_DIR/" 2>&1 | process_output
    sync

    # ФИКС РЕГИСТРА ДЛЯ LINUX (Синхронизация содержимого .cue с файлами на диске)
    TARGET_CUE="$FINAL_DEST_DIR/${NO_EXT_NAME}.cue"
    if [ -f "$TARGET_CUE" ]; then
        # Ищем внутри .cue строку с упоминанием FILE и извлекаем имя файла
        CUE_INTERNAL_BIN=$(grep -i "FILE " "$TARGET_CUE" | head -n 1 | sed -r 's/.*FILE "(.*)" BINARY.*/\1/')
        if [ -n "$CUE_INTERNAL_BIN" ]; then
            # Ищем, как этот .bin файл реально называется на диске в целевой папке
            REAL_BIN_NAME=$(find "$FINAL_DEST_DIR" -maxdepth 1 -iname "$CUE_INTERNAL_BIN" -printf "%f\n" | head -n 1)
            if [[ -n "$REAL_BIN_NAME" && "$CUE_INTERNAL_BIN" != "$REAL_BIN_NAME" ]]; then
                # Перезаписываем имя внутри .cue, приводя к реальному имени файла на диске
                sed -i "s/$CUE_INTERNAL_BIN/$REAL_BIN_NAME/g" "$TARGET_CUE"
            fi
        fi
    fi

# --- ОБРАБОТКА ДЛЯ ISO (МОНТИРОВАНИЕ) ---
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
            echo "❌ Ошибка монтирования виртуального диска." | process_output
            udisksctl loop-delete -b "$LOOP_DEV" --no-user-interaction 2>/dev/null
            exit 1
        fi
    else
        echo "❌ Не удалось создать loop-устройство для ISO." | process_output
        exit 1
    fi
fi

# --- СБРОС РЕГИОНА ПРОКРУТКИ И ФИНАЛЬНЫЙ СТАТУС ---
printf "\033[r\033[%d;1H\033[J" "$((SCROLL_REGION + 1))"

echo -e "\n${B}======================================================================${NC}"
echo -e "${G}Статус: Игра успешно перенесена!${NC}"
echo -e "${B}======================================================================${NC}"

# Права доступа на всю папку со всеми играми
chmod -R 777 "$FINAL_DEST_DIR" 2>/dev/null

# Автозакрытие окна
for i in {3..1}; do
    echo -ne "${Y}[Автозакрытие]: через $i сек... ${NC}\r"
    sleep 1
done

if [ -n "$KONSOLE_VERSION" ]; then
    kill -9 $PPID 2>/dev/null
else
    exit 0
fi```
