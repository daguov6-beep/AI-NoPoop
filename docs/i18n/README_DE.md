<p align="center">
  <img src="../../assets/logo.svg" width="140" alt="AI-NoPoop Logo" />
</p>

<h1 align="center">AI-NoPoop · 🚫💩 Schluss mit verstreutem KI-Datenmüll</h1>

<p align="center">
  <b>Abhängigkeitsfreies Open-Source-Tool für Windows &amp; macOS: kartiert über 30 KI-Apps, erkennt heimliche SSD-Schreibvorgänge live, bereinigt Caches sicher und bündelt Modelle/Caches über offizielle Umgebungsvariablen.</b>
</p>

<p align="center">
  <a href="../../README.md">简体中文</a> ·
  <a href="../../README_EN.md">English</a> ·
  <a href="README_JA.md">日本語</a> ·
  <a href="README_KO.md">한국어</a> ·
  <a href="README_ES.md">Español</a> ·
  <a href="README_FR.md">Français</a> ·
  <b>Deutsch</b>
</p>

<p align="center">
  <img src="../../assets/preview.svg" width="840" alt="AI-NoPoop Visual Preview" />
</p>

---

## Warum AI-NoPoop?

Mit ein paar KI-Tools (Cursor, Antigravity, ChatGPT, Claude, Ollama, LM Studio, Playwright…) verschwinden schnell dutzende Gigabyte auf dem Systemlaufwerk:

- **Versteckte Ordner überall**: verteilt auf `~/.xxx`, `AppData` und `~/Library/Application Support`.
- **Heimliche SSD-Schreibvorgänge**: manche Apps schreiben im Hintergrund ständig Caches, Logs und Indizes.
- **Reste nach Deinstallation**: hunderte Megabyte verwaiste Caches bleiben zurück.

**AI-NoPoop** besteht zu 100 % aus lesbarem Klartext (PowerShell 5.1/7+ & macOS Bash/Zsh) — ohne Binärdateien, ohne Telemetrie, komplett offline.

---

## Kernfunktionen

1. **🗺️ Speicher-Radar & 48h-Schreib-Detektor**: erfasst über 30 KI-Apps und markiert aktive Hintergrund-Schreiber.
2. **🧻 Sicherer Ein-Klick-Wipe (strenge Allowlist)**: löscht nur reine Caches/Logs (`Cache`, `Code Cache`, `logs`, `Temp`) — niemals Logins, Cookies, Chats, Modelle oder Code. Mit Trockenlauf (`-DryRun` / `--dry-run`).
3. **💩➡️📦 Offizielle Umleitung (Env-Var-Hub)**: leitet `OLLAMA_MODELS`, `HF_HOME`, `PIP/UV/NPM` und `PLAYWRIGHT` nach automatischem Backup sauber auf eine zweite Festplatte (`D:\AI_Hub`) oder eine externe macOS-SSD (`/Volumes/...`) um.
4. **📹 Live-Überwachungskamera**: zeigt alle 5 Sekunden die reale SSD-Schreibrate und ertappt live schreibende KI-Ordner (`Ctrl+C` zum Beenden).
5. **🤖 Smart Auto-Wipe (standardmäßig AUS, 0 Hintergrund-RAM)**: nutzt Windows-Aufgabenplanung / macOS `launchd` und bereinigt nur, wenn der Cache deinen Schwellenwert überschreitet (z. B. 2 GB alle 30 Tage).
6. **📊 Visueller HTML-Bericht**: Offline-Dashboard mit Hell/Dunkel-Modus, Suche/Filter und anonymisierter Teilen-Funktion.

---

## Schnellstart

- **Windows**: ZIP entpacken und `启动_AI禁止拉屎.bat` doppelklicken (oder `.\ai_nopoop.ps1 -Mode Audit`).
- **macOS**: ZIP entpacken und `启动_AI禁止拉屎.command` doppelklicken (oder `chmod +x ./ai_nopoop_mac.sh && ./ai_nopoop_mac.sh audit`).

> 💡 **SSD-Tipp**: Caches nicht täglich leeren — Apps laden sie beim nächsten Start neu herunter und erhöhen so die SSD-Abnutzung. Alle 1–2 Monate oder schwellenwertbasiert ist optimal.

---

## Lizenz (GNU GPLv3)

Veröffentlicht unter der **[GNU General Public License v3.0 (GPLv3)](../../LICENSE)**. Jede Änderung oder Weiterverbreitung **muss den Originalautor (`daguov6-beep`) nennen, Änderungen dokumentieren und den gesamten geänderten Quellcode ebenfalls unter GPLv3 veröffentlichen** (kein Closed-Source-Repackaging).
