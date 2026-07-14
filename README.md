# Steam Deck DuckStation Manager Script

A Bash script that integrates into the Dolphin context menu to automatically unpack, mount, and transfer PS1 game images to your emulator folder in two clicks.

🔗 Full guide and discussion on Reddit [(https://reddit.com)]

🔗 Link to the YouTube video demonstrating how the script works [(https://youtu.be/3xMX0rM-zkM?is=vpn2vcLXf3haQZc9)]

## 🛠️ How it works:

1. **On Click:** The script integrates directly into the Dolphin right-click context menu under "Менеджер DuckStation".
2. **Path Setup:** On the first launch via "Перенести игру", it asks once where your PS1 games folder is, remembers it, and copies everything without extra windows.
3. **Flexible Reassignment:** If your directory changes, the "Перенести игру в..." option allows you to reassign a new target path in just one click.
4. **Smart Formats Handling:** Works perfectly with `.BIN` / `.CUE` file pairs, automatically synchronizing internal file declarations inside `.cue` files to fix Linux case-sensitivity issues.
5. **ISO Mount Support:** Mounts `.iso` images using loop devices via `udisksctl`, transfers data safely via `rsync`, and unmounts cleanly with auto-closing console behavior.

## 🛠️ Installation:

1. Save `duck_unpacker.sh` file to `/home/deck/.local/bin/`.
2. Open **Konsole** and make the script executable by running:
   ```bash
   chmod +x /home/deck/.local/bin/duck_unpacker.sh
   ```
3. Close the console, open the folder via Dolphin file manager, and **double-click** the `duck_unpacker.sh` file to automatically initialize the right-click menu!

---

## 🇷🇺 Русская версия (Russian Version)

Этот скрипт решает проблему ручного переноса и распаковки образов игр PlayStation 1 для эмулятора DuckStation на Steam Deck.

🔗 Ссылка на гайд и дискуссию на Reddit [(https://reddit.com)]

🔗 Ссылка на видео с демонстрацией работы данного скрипта [(https://youtu.be/3xMX0rM-zkM?is=vpn2vcLXf3haQZc9)]

### 🛠️ Как это работает:

1. **Интеграция:** Добавляет аккуратное подменю «Менеджер DuckStation» при нажатии ПКМ на файл игры в проводнике Dolphin.
2. **Автоматизация путей:** При первом запуске скрипт один раз спрашивает, где лежит ваша папка с играми PS1, запоминает её и дальше копирует всё без лишних окон.
3. **Переназначение:** Пункт «Перенести игру в...» позволит в один клик переназначить новый путь, если ваша папка с играми изменилась.
4. **Фикс .CUE регистра:** Идеально работает со связками `.BIN` / `.CUE`, автоматически исправляя внутренний регистр букв под строгие требования Linux-системы.
5. **Поддержка ISO:** Безопасно монтирует `.iso` образы через `udisksctl`, переносит файлы с помощью `rsync` и сам закрывает окно консоли по завершении.

### 🛠️ Инструкция:

1. Сохраните файл `duck_unpacker.sh` в папку `/home/deck/.local/bin/`. *(Включите отображение скрытых файлов в Dolphin, если не видно папку .local)*.
2. Откройте **Konsole** и выдайте права командой:
   ```bash
   chmod +x /home/deck/.local/bin/duck_unpacker.sh
   ```
3. Закройте консоль, зайдите в эту папку через проводник Dolphin и сделайте **двойной клик** по файлу `duck_unpacker.sh` для его активации и интеграции в меню ПКМ!

---

## 🇩🇪 Deutsche Version (German Version)

Dieses Skript automatisiert das Entpacken, Mounten und Übertragen von PS1-Spieledateien direkt in den Emulator-Ordner für DuckStation auf dem Steam Deck.

🔗 Link zum Leitfaden und zur Diskussion auf Reddit [(https://reddit.com)]

🔗 Link zum Video, das die Funktionsweise des Skripts zeigt [(https://youtu.be/3xMX0rM-zkM?is=vpn2vcLXf3haQZc9)]

### 🛠️ Wie es funktioniert:

1. **Integration:** Fügt ein dediziertes Untermenü „Менеджер DuckStation“ per Rechtsklick im Dolphin-Dateimanager hinzu.
2. **Pfad-Setup:** Beim ersten Start fragt es einmalig nach dem Pfad zu deinem PS1-Spieleordner, merkt sich diesen und kopiert fortan alles ohne zusätzliche Fenster.
3. **Flexibilität:** Wenn sich dein Ordner geändert hat, kannst du über die Option „Перенести игру в...“ mit nur einem Klick einen neuen Zielpfad festlegen.
4. **Schreibweise-Fix für .CUE:** Funktioniert einwandfrei mit `.BIN` / `.CUE`-Verbindungen und synchronisiert intern deklarierte Dateinamen automatisch, um Linux-Probleme zu vermeiden.
5. **ISO-Unterstützung:** Mountet `.iso`-Abbilder sicher via `udisksctl`, überträgt Daten per `rsync` und schließt das Konsolenfenster nach Abschluss automatisch.

### 🛠️ Anleitung:

1. Speichere die Datei `duck_unpacker.sh` im Pfad `/home/deck/.local/bin/`. *(Aktiviere „Ausgeblendete Dateien anzeigen“ in Dolphin, falls der Ordner .local unsichtbar ist)*.
2. Öffne die **Konsole** und gib folgenden Befehl ein:
   ```bash
   chmod +x /home/deck/.local/bin/duck_unpacker.sh
   ```
3. Schließe die Konsole, öffne den Ordner über Dolphin und mache einen **Doppelklick** auf die Datei `duck_unpacker.s
h`, um sie zu aktivieren!
