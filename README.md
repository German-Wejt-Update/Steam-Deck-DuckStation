<p align="center">
  <img src="docs/media/banner.png" alt="Unpacker DuckStation" width="100%">
</p>

<p align="center">
  <a href="https://github.com/German-Wejt-Update/Steam-Deck-DuckStation/releases/latest"><img src="https://img.shields.io/github/v/release/German-Wejt-Update/Steam-Deck-DuckStation?label=download&style=for-the-badge&color=f5a623" alt="Download"></a>
  <img src="https://img.shields.io/badge/Steam%20Deck-SteamOS-1a9fff?style=for-the-badge&logo=steamdeck&logoColor=white" alt="Steam Deck">
  <img src="https://img.shields.io/badge/license-MIT-blue?style=for-the-badge" alt="MIT">
</p>

<p align="center">
  <a href="#english">English</a> · <a href="#russian">Русский</a> · <a href="#german">Deutsch</a>
</p>

<p align="center">
  <img src="docs/media/demo.gif" alt="Unpacker DuckStation in action" width="100%">
</p>

---

<a id="english"></a>

## English

**Unpacker DuckStation** is a Bash script for Steam Deck that adds a Dolphin right-click menu for PS1 games. Two clicks, and the game goes straight into your DuckStation games folder: no manual copying, no broken `.cue` files.

🎬 [Video on YouTube](https://youtu.be/3xMX0rM-zkM?is=vpn2vcLXf3haQZc9) · 💬 [Guide and discussion on Reddit](https://www.reddit.com/r/SteamDeck/comments/1uwjwa0/simplify_retrogaming_on_steam_deck_copy_ps1_games/)

### Features
- **Dolphin menu:** right-click a `.cue`, `.bin` or `.iso` → **DuckStation Manager** → **Move game** / **Move to...**
- **Remembers your folder:** asks once where your PS1 games live, then moves everything without extra windows. **Move to...** picks a new folder.
- **Only the right files:** copies exactly the tracks listed in the `.cue`. A game named "Crash Bandicoot" no longer takes "Crash Bandicoot 2" with it. Clicking a `.bin` finds its `.cue` automatically.
- **CUE case fix:** Linux is case-sensitive. Track names inside the `.cue` are matched to the real files, so DuckStation finds every track.
- **ISO support:** the image is mounted and its contents are copied.
- **PS1-style terminal:** animated 3D title, a pixel duck carrying folders, stages △ ○ ✕ □, progress bar with speed and time left.
- **Safe for SteamOS updates:** everything lives in your home folder; nothing is installed into the system.

### Install
1. Download the ZIP for your language from **[Releases](https://github.com/German-Wejt-Update/Steam-Deck-DuckStation/releases/latest)** and unpack it.
2. Put `duck_unpacker.sh` into `/home/deck/.local/bin/` (in Dolphin press **Ctrl+H** to see hidden folders).
3. Right-click the file → **Properties** → **Permissions** → tick **Is executable**.
4. Double-click `duck_unpacker.sh` once: the right-click menu is installed.

**Updating from v1.x:** replace the old `duck_unpacker.sh` with the new one. The menu updates itself the first time you use it, and your saved games folder is kept.

> Tip: maximise the Konsole window to see the big animated title with the duck.

---

<a id="russian"></a>

## Русский

**Unpacker DuckStation** — Bash-скрипт для Steam Deck, который добавляет в меню правой кнопки Dolphin пункты для игр PS1. Два нажатия, и игра сразу оказывается в папке игр DuckStation: без ручного копирования и без сломанных `.cue`.

🎬 [Видео на YouTube](https://youtu.be/3xMX0rM-zkM?is=vpn2vcLXf3haQZc9) · 💬 [Гайд и обсуждение на Reddit](https://www.reddit.com/r/SteamDeck/comments/1uwjwa0/simplify_retrogaming_on_steam_deck_copy_ps1_games/)

### Возможности
- **Меню Dolphin:** правой кнопкой по `.cue`, `.bin` или `.iso` → **Менеджер DuckStation** → **Переместить игру** / **Переместить в...**
- **Запоминает папку:** один раз спрашивает, где лежат игры PS1, и дальше переносит без лишних окон. **Переместить в...** — выбрать новую папку.
- **Только нужные файлы:** копируются ровно те треки, что записаны в `.cue`. Игра «Crash Bandicoot» больше не прихватывает «Crash Bandicoot 2». Если нажать на `.bin`, скрипт сам найдёт его `.cue`.
- **Исправление регистра в .cue:** в Linux регистр букв важен. Имена треков внутри `.cue` приводятся к настоящим именам файлов, и DuckStation находит все треки.
- **Поддержка ISO:** образ монтируется, его содержимое копируется.
- **Терминал в стиле PS1:** анимированная 3D-надпись, пиксельная утка, которая носит папки, этапы △ ○ ✕ □, полоса прогресса со скоростью и оставшимся временем.
- **Не боится обновлений SteamOS:** всё лежит в домашней папке, в систему ничего не ставится.

### Установка
1. Скачайте ZIP на своём языке в разделе **[Releases](https://github.com/German-Wejt-Update/Steam-Deck-DuckStation/releases/latest)** и распакуйте.
2. Положите `duck_unpacker.sh` в `/home/deck/.local/bin/` (в Dolphin нажмите **Ctrl+H**, чтобы увидеть скрытые папки).
3. Правой кнопкой по файлу → **Свойства** → **Права** → галочка **Является исполняемым**.
4. Один раз дважды нажмите на `duck_unpacker.sh`: меню правой кнопки установится.

**Обновление с версии 1.x:** замените старый `duck_unpacker.sh` новым. Меню обновится само при первом использовании, сохранённая папка с играми останется.

> Совет: разверните окно Konsole на весь экран, тогда будет видна большая анимированная надпись с уткой.

---

<a id="german"></a>

## Deutsch

**Unpacker DuckStation** ist ein Bash-Skript für das Steam Deck, das im Rechtsklick-Menü von Dolphin Einträge für PS1-Spiele hinzufügt. Zwei Klicks, und das Spiel landet direkt im DuckStation-Spieleordner: ohne manuelles Kopieren und ohne kaputte `.cue`-Dateien.

🎬 [Video auf YouTube](https://youtu.be/3xMX0rM-zkM?is=vpn2vcLXf3haQZc9) · 💬 [Anleitung und Diskussion auf Reddit](https://www.reddit.com/r/SteamDeck/comments/1uwjwa0/simplify_retrogaming_on_steam_deck_copy_ps1_games/)

### Funktionen
- **Dolphin-Menü:** Rechtsklick auf `.cue`, `.bin` oder `.iso` → **DuckStation-Manager** → **Spiel verschieben** / **Verschieben nach...**
- **Merkt sich den Ordner:** fragt einmal nach dem PS1-Spieleordner und verschiebt danach ohne weitere Fenster. **Verschieben nach...** wählt einen neuen Ordner.
- **Nur die richtigen Dateien:** kopiert genau die Tracks aus der `.cue`. „Crash Bandicoot“ nimmt „Crash Bandicoot 2“ nicht mehr mit. Ein Klick auf eine `.bin` findet die passende `.cue` automatisch.
- **CUE-Schreibweise-Fix:** Linux unterscheidet Groß- und Kleinschreibung. Tracknamen in der `.cue` werden an die echten Dateien angepasst.
- **ISO-Unterstützung:** das Abbild wird eingehängt und sein Inhalt kopiert.
- **Terminal im PS1-Stil:** animierter 3D-Titel, eine Pixel-Ente, die Ordner trägt, Schritte △ ○ ✕ □, Fortschrittsbalken mit Tempo und Restzeit.
- **Sicher bei SteamOS-Updates:** alles liegt im Home-Ordner, nichts wird ins System installiert.

### Installation
1. ZIP in deiner Sprache unter **[Releases](https://github.com/German-Wejt-Update/Steam-Deck-DuckStation/releases/latest)** herunterladen und entpacken.
2. `duck_unpacker.sh` nach `/home/deck/.local/bin/` legen (in Dolphin **Strg+H** für versteckte Ordner).
3. Rechtsklick auf die Datei → **Eigenschaften** → **Berechtigungen** → **Ausführbar** anhaken.
4. `duck_unpacker.sh` einmal doppelklicken: das Rechtsklick-Menü wird installiert.

**Update von v1.x:** alte `duck_unpacker.sh` durch die neue ersetzen. Das Menü aktualisiert sich bei der ersten Benutzung selbst, der gespeicherte Spieleordner bleibt erhalten.

---

### Files / Файлы / Dateien
| File | Language |
|---|---|
| `duck_unpacker.sh` | Русский |
| `duck_unpacker_en.sh` | English |
| `duck_unpacker_de.sh` | Deutsch |

### License
[MIT](LICENSE). DuckStation is a separate project by its authors; this script is not affiliated with it. PlayStation is a trademark of Sony Interactive Entertainment.
