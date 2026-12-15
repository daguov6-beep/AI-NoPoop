<p align="center">
  <img src="../../assets/logo.svg" width="140" alt="AI-NoPoop Logo" />
</p>

<h1 align="center">AI-NoPoop · 🚫💩 Empêchez vos apps IA d'encombrer votre disque</h1>

<p align="center">
  <b>Utilitaire open-source sans dépendance pour Windows et macOS : cartographie 30+ outils IA, repère les écritures SSD cachées en temps réel, nettoie les caches sans risque et centralise modèles/caches via variables officielles.</b>
</p>

<p align="center">
  <a href="../../README.md">简体中文</a> ·
  <a href="../../README_EN.md">English</a> ·
  <a href="README_JA.md">日本語</a> ·
  <a href="README_KO.md">한국어</a> ·
  <a href="README_ES.md">Español</a> ·
  <b>Français</b> ·
  <a href="README_DE.md">Deutsch</a>
</p>

<p align="center">
  <img src="../../assets/preview.svg" width="840" alt="AI-NoPoop Visual Preview" />
</p>

---

## Pourquoi AI-NoPoop ?

Dès que vous installez plusieurs outils IA (Cursor, Antigravity, ChatGPT, Claude, Ollama, LM Studio, Playwright…), votre disque système fond à vue d'œil :

- **Dossiers cachés partout** : éparpillés entre `~/.xxx`, `AppData` et `~/Library/Application Support`.
- **Écritures SSD silencieuses** : certaines applications continuent d'écrire caches, journaux et index en arrière-plan.
- **Désinstallations incomplètes** : des centaines de Mo de caches orphelins restent sur le disque.

**AI-NoPoop** est 100 % en texte clair (PowerShell 5.1/7+ et Bash/Zsh macOS), auditable ligne par ligne, hors-ligne et sans télémétrie.

---

## Fonctionnalités clés

1. **🗺️ Radar de stockage & détecteur 48h** : recense plus de 30 apps IA et signale celles qui écrivent activement sur le disque.
2. **🧻 Nettoyage sécurisé en un clic (liste blanche stricte)** : supprime uniquement `Cache`, `Code Cache`, `logs` et `Temp` — jamais vos connexions, cookies, historiques, modèles ou projets. Mode simulation (`-DryRun` / `--dry-run`) inclus.
3. **💩➡️📦 Redirection officielle (Hub d'environnement)** : centralise `OLLAMA_MODELS`, `HF_HOME`, `PIP/UV/NPM` et `PLAYWRIGHT` vers un second disque (`D:\AI_Hub`) ou un SSD externe macOS (`/Volumes/...`) avec sauvegarde automatique.
4. **📹 Caméra de surveillance en direct** : surveille toutes les 5 secondes le débit d'écriture SSD réel et identifie en direct le dossier IA actif (`Ctrl+C` pour arrêter).
5. **🤖 Nettoyage automatique intelligent (désactivé par défaut, 0 RAM résidente)** : via le Planificateur Windows ou `launchd` macOS, ne nettoie que si le cache dépasse votre seuil (ex. 2 Go tous les 30 jours).
6. **📊 Rapport HTML visuel** : tableau de bord hors-ligne avec thème clair/sombre, filtres et copie de résumé anonymisé.

---

## Démarrage rapide

- **Windows** : extrayez le ZIP et double-cliquez sur `启动_AI禁止拉屎.bat` (ou `.\ai_nopoop.ps1 -Mode Audit`).
- **macOS** : extrayez le ZIP et double-cliquez sur `启动_AI禁止拉屎.command` (ou `chmod +x ./ai_nopoop_mac.sh && ./ai_nopoop_mac.sh audit`).

> 💡 **Conseil SSD** : évitez de vider les caches chaque jour (les apps les retéléchargent aussitôt, ce qui augmente l'usure du SSD). Tous les 1 à 2 mois ou par seuil automatique est optimal.

---

## Licence (GNU GPLv3)

Distribué sous **[GNU General Public License v3.0 (GPLv3)](../../LICENSE)**. Toute modification ou redistribution **doit conserver l'attribution de l'auteur original (`daguov6-beep`), documenter les changements et publier l'intégralité du code source modifié sous GPLv3** (repackaging propriétaire interdit).
