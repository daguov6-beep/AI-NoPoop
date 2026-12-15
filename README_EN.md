<p align="center">
  <img src="assets/logo.svg" width="140" alt="AI-NoPoop Logo" />
</p>

<h1 align="center">AI-NoPoop · 🚫💩 Stop AI Apps From Pooping Everywhere</h1>

<p align="center">
  <b>A zero-dependency Windows &amp; macOS utility to map 30+ messy AI apps, catch sneaky SSD writers live, safely wipe caches, and redirect models/caches to one clean hub.</b>
</p>

<p align="center">
  <a href="README.md">简体中文</a> ·
  <b>English</b> ·
  <a href="docs/i18n/README_JA.md">日本語</a> ·
  <a href="docs/i18n/README_KO.md">한국어</a> ·
  <a href="docs/i18n/README_ES.md">Español</a> ·
  <a href="docs/i18n/README_FR.md">Français</a> ·
  <a href="docs/i18n/README_DE.md">Deutsch</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Windows%20%7C%20macOS-0078D6?style=flat-square" alt="Platform" />
  <img src="https://img.shields.io/badge/Dependency-Zero%20(Plain%20Text)-22C55E?style=flat-square" alt="Zero Dependency" />
  <img src="https://img.shields.io/badge/Version-v1.4.0-38BDF8?style=flat-square" alt="Version" />
  <img src="https://img.shields.io/badge/License-GPLv3-F59E0B?style=flat-square" alt="GPLv3 License" />
</p>

<p align="center">
  <img src="assets/preview.svg" width="840" alt="AI-NoPoop Visual Preview" />
</p>

---

## Why AI-NoPoop?

Install a handful of AI apps (Cursor, Antigravity, ChatGPT/Codex, Claude, Ollama, LM Studio, Playwright...) and your system drive quietly loses tens of gigabytes:

- **Hidden folders everywhere**: Scattered across `~/.xxx`, `AppData\Local/Roaming`, and `~/Library/Application Support` without telling you.
- **Silent background SSD writes**: Some desktop AI wrappers keep writing caches, logs, and indexes even after you close the window.
- **Messy uninstalls**: Built-in uninstallers leave hundreds of megabytes of dead caches behind.

**AI-NoPoop** is 100% plain-text, auditable, offline PowerShell + Bash/Zsh—no sketchy system hacks or fragile `AppData` symlinks.

---

## Core Features

1. **🗺️ Storage Radar & 48h Sneaky-Writer Detector**
   - Maps hidden directories for **30+ popular AI tools** across Windows & macOS and flags apps actively writing to disk in the last 48 hours.
2. **🧻 One-Click Safe Wipe (Strict Green-Tier Allowlist)**
   - Built-in path safety guard cleans **only** pure caches/logs (`Cache`, `Code Cache`, `logs`, `traces`, `Temp`)—**never** touches logins, cookies, chat DBs, models, or code. Supports dry-run previews and explicit confirmation.
3. **💩➡️📦 Go Poop Elsewhere (Official Env Var Hub)**
   - Uses official native environment variables (`OLLAMA_MODELS`, `HF_HOME`, `PIP_CACHE_DIR`, `UV_CACHE_DIR`, `NPM_CONFIG_CACHE`, `PLAYWRIGHT_BROWSERS_PATH`) with automatic backup to redirect heavy models & caches to a secondary drive (`D:\AI_Hub`) or external macOS SSD (`/Volumes/...`).
4. **📹 Live Surveillance Camera**
   - Read-only real-time watcher that reports physical SSD write speed and catches which AI folder is actively writing new files every 5 seconds. Press `Ctrl+C` anytime.
5. **🤖 Smart Auto-Wipe (Zero Background RAM, Off by Default)**
   - Uses native Windows Task Scheduler / macOS `launchd` to check every N days (default: 30) and wipe **only** if green-tier caches exceed your threshold (default: 2 GB)—protecting SSD endurance.
6. **📊 Visual HTML Report**
   - Generates a standalone offline HTML dashboard with Light/Dark theme toggle, search/filter pills, and a one-click privacy-redacted summary button for easy sharing.

---

## Quick Start (Standalone Portable App + Plain-Text CLI)

### 🟢 Standalone Portable App (Recommended — Zero Setup!)
- **Windows (`168 KB` single `.exe`, native WPF dark GUI, custom 🚫💩 icon, built-in 7-language auto-detect & live switcher, Check Update)**:
  👉 Download **[AI-NoPoop-Windows.exe](https://github.com/daguov6-beep/AI-NoPoop/releases/latest/download/AI-NoPoop-Windows.exe)** and double-click!
  *(Compiled natively with Microsoft `csc.exe` from open-source `src/win/AI-NoPoop.cs`. If Windows SmartScreen warns about an unsigned indie app on first launch, click "More info → Run anyway", or build it yourself via `build/build_release.ps1`.)*
- **macOS (Intel & Apple Silicon)**:
  👉 Download **[AI-NoPoop-macOS.zip](https://github.com/daguov6-beep/AI-NoPoop/releases/latest/download/AI-NoPoop-macOS.zip)**, extract, and right-click `AI-NoPoop.app` → Open.
- **Official Website**: https://daguov6-beep.github.io/AI-NoPoop/

### 💻 Plain-Text CLI Edition (Zero Binaries)
```powershell
# Windows PowerShell
.\ai_nopoop.ps1 -Mode Audit
.\ai_nopoop.ps1 -Mode Clean -DryRun
.\ai_nopoop.ps1 -Mode Watch
```
```bash
# macOS Terminal
chmod +x ./ai_nopoop_mac.sh
./ai_nopoop_mac.sh audit
./ai_nopoop_mac.sh clean --dry-run
./ai_nopoop_mac.sh watch
```

---

## SSD Health Tip & Trust Guarantee

- **Don't wipe caches daily!** Clearing browser/Electron caches forces apps to re-download and rewrite hundreds of MBs on next launch, *increasing* SSD wear. Once every 1–2 months (or threshold-based Auto-Wipe) is ideal.
- **Zero black boxes**: 100% readable scripts, zero binaries, zero telemetry, zero network requests.

## License & Copyleft Notice

Licensed under **[GNU General Public License v3.0 (GPLv3)](LICENSE)**:
- Free for personal use and open-source collaboration.
- **Copyleft & Attribution Required**: Any modified version or redistribution **must retain the original author's attribution (`daguov6-beep`), document all changes made, and release the full modified source code under GPLv3**. Closed-source repackaging or stripping author credit is strictly prohibited.
- For special licensing inquiries, please open a GitHub Issue to contact the original author.

See [CHANGELOG.md](CHANGELOG.md)
