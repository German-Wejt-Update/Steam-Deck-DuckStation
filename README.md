# Steam Deck DuckStation Manager Script

A Bash script that integrates into the Dolphin context menu to automatically unpack, mount, and transfer PS1 game images to your emulator folder in two clicks.

🔗 Full guide and discussion on Reddit [(https://reddit.com)]

🔗 Link to the YouTube video demonstrating how the script works [(https://youtu.be/3xMX0rM-zkM?is=vpn2vcLXf3haQZc9)]

## 🛠️ How it works:

1. **On Click:** The script integrates directly into the Dolphin right-click context menu under "Менеджер DuckStation".
2. **Path Setup:** On the first launch via "Перенести игру", it asks once where your PS1 games folder is, remembers it, and copies everything without extra windows.
3. **Flexible Reassignment:** If your directory changes, the "Перенести игру в..." option allows you to reassign a new target path in just one click.
4. **Smart Formats Handling:** Works perfectly with `.BIN` / `.CUE` file pairs, automatically synchronizing internal file declarations inside `.cue` files to fix Linux case-sensitivity issues.
5. **Background Transfer:** Safely moves data via `rsync` with a visual progress bar and cleanly auto-closes the console window when complete.


## 🛠️ Installation:

### Method 1: Via Terminal (Fastest)
Open **Konsole** and run this command to automatically download and configure the script:
```bash
mkdir -p ~/.local/bin && wget -O ~/.local/bin/duck_unpacker.sh https://githubusercontent.com/German-Wejt-Update/Steam-Deck-DuckStation/blob/main/duck_unpacker.sh && chmod +x ~/.local/bin/duck_unpacker.sh
```

### Method 2: Manual Download (.ZIP)
1. Download the ZIP archive from [Releases](https://github.com) and extract it.
2. Move the extracted `duck_unpacker.sh` file into the `/home/deck/.local/bin/` folder.
3. Open **Konsole** and run this command to make the script executable:
   ```bash
   chmod +x ~/.local/bin/duck_unpacker.sh
   ```

### Final Step:
Open the folder `/home/deck/.local/bin/` via Dolphin file manager and **double-click** the `duck_unpacker.sh` file to initialize the right-click context menu.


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
5.  **Фоновый перенос:** Безопасно переносит файлы с помощью `rsync`, выводит прогресс-бар и сам закрывает окно консоли по завершении.

### 🛠️ Инструкция:

### Способ 1: Через терминал (Быстрый)
Откройте **Konsole** и выполните эту команду, чтобы автоматически скачать и настроить скрипт:
```bash
mkdir -p ~/.local/bin && wget -O ~/.local/bin/duck_unpacker.sh ://githubusercontent.com/German-Wejt-Update/Steam-Deck-DuckStation/main/duck_unpacker.sh && chmod +x ~/.local/bin/duck_unpacker.sh
```

### Способ 2: Вручную (.ZIP)
1. Скачайте ZIP-архив из раздела [Releases](https://github.com) и распакуйте его.
2. Перенесите распакованный файл `duck_unpacker.sh` в папку `/home/deck/.local/bin/`.
3. Откройте **Konsole** и выполните эту команду, чтобы сделать скрипт исполняемым:
   ```bash
   chmod +x ~/.local/bin/duck_unpacker.sh
   ```

### Финальный шаг:
Откройте папку `/home/deck/.local/bin/` через проводник Dolphin и **дважды нажмите** на файл `duck_unpacker.sh`, чтобы активировать меню правого клика.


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
5. **Schnelle Übertragung:** Überträgt Daten sicher per `rsync`, zeigt eine schicke Fortschrittsanzeige im Terminal an und schließt das Konsolenfenster nach Abschluss automatisch.

   
### 🛠️ Anleitung:

### Methode 1: Über das Terminal (Am schnellsten)
Öffnen Sie **Konsole** und führen Sie diesen Befehl aus, um das Skript automatisch herunterzuladen und zu konfigurieren:
```bash
mkdir -p ~/.local/bin && wget -O ~/.local/bin/duck_unpacker_de.sh https://raw.githubusercontent.com/German-Wejt-Update/Steam-Deck-DuckStation/refs/heads/main/duck_unpacker_de.sh && chmod +x ~/.local/bin/duck_unpacker_de.sh
```

### Methode 2: Manueller Download (.ZIP)
1. Laden Sie das ZIP-Archiv aus dem Bereich [Releases](https://github.com) herunter und entpacken Sie es.
2. Verschieben Sie die entpackte Datei `duck_unpacker.sh` in den Ordner `/home/deck/.local/bin/`.
3. Öffnen Sie **Konsole** und führen Sie diesen Befehl aus, um das Skript ausführbar zu machen:
   ```bash
   chmod +x ~/.local/bin/duck_unpacker.sh
   ```

### Letzter Schritt:
Öffnen Sie den Ordner `/home/deck/.local/bin/` über den Dolphin-Dateimanager und **doppelklicken** Sie auf die Datei `duck_unpacker.sh`, um das Kontextmenü zu initialisieren.

