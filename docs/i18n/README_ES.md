<p align="center">
  <img src="../../assets/logo.svg" width="140" alt="AI-NoPoop Logo" />
</p>

<h1 align="center">AI-NoPoop · 🚫💩 Evita que las apps de IA ensucien tu disco</h1>

<p align="center">
  <b>Herramienta gratuita y sin dependencias para Windows y macOS: mapea más de 30 apps de IA, detecta escrituras ocultas en tu SSD en vivo, limpia cachés de forma segura y centraliza modelos/cachés mediante variables oficiales.</b>
</p>

<p align="center">
  <a href="../../README.md">简体中文</a> ·
  <a href="../../README_EN.md">English</a> ·
  <a href="README_JA.md">日本語</a> ·
  <a href="README_KO.md">한국어</a> ·
  <b>Español</b> ·
  <a href="README_FR.md">Français</a> ·
  <a href="README_DE.md">Deutsch</a>
</p>

<p align="center">
  <img src="../../assets/preview.svg" width="840" alt="AI-NoPoop Visual Preview" />
</p>

---

## ¿Por qué AI-NoPoop?

Al instalar varias herramientas de IA (Cursor, Antigravity, ChatGPT, Claude, Ollama, LM Studio, Playwright...), tu disco del sistema pierde decenas de gigabytes sin avisar:

- **Carpetas ocultas por todas partes**: dispersas en `~/.xxx`, `AppData` y `~/Library/Application Support`.
- **Escrituras silenciosas en el SSD**: algunas apps siguen escribiendo cachés y registros en segundo plano.
- **Desinstalaciones incompletas**: dejan cientos de megabytes de caché muerta.

**AI-NoPoop** está escrito en texto plano 100 % auditable (PowerShell 5.1/7+ y macOS Bash/Zsh), sin binarios ocultos ni telemetría.

---

## Funciones principales

1. **🗺️ Radar de almacenamiento + detector de escrituras (48h)**: analiza más de 30 apps de IA e identifica cuáles siguen escribiendo en el disco.
2. **🧻 Limpieza segura en un clic (lista blanca estricta)**: borra solo `Cache`, `Code Cache`, `logs` y `Temp`. Nunca toca sesiones, cookies, chats, modelos ni código. Incluye modo `--dry-run`.
3. **💩➡️📦 Redirección oficial (Hub de variables de entorno)**: centraliza `OLLAMA_MODELS`, `HF_HOME`, `PIP/UV/NPM` y `PLAYWRIGHT` en otro disco (`D:\AI_Hub`) o SSD externo en macOS (`/Volumes/...`), con copia de seguridad automática.
4. **📹 Cámara de vigilancia en vivo**: observa cada 5 segundos la velocidad real de escritura del SSD y qué carpeta de IA acaba de escribir archivos (`Ctrl+C` para salir).
5. **🤖 Autolimpieza inteligente (desactivada por defecto, 0 RAM en segundo plano)**: usa el Programador de tareas de Windows o `launchd` de macOS para limpiar solo cuando la caché supere tu límite (p. ej. 2 GB cada 30 días).
6. **📊 Informe visual en HTML**: panel interactivo sin conexión con tema claro/oscuro, filtros y botón para copiar un resumen anonimizado.

---

## Inicio rápido

- **Windows**: descomprime el ZIP y haz doble clic en `启动_AI禁止拉屎.bat` (o ejecuta `.\ai_nopoop.ps1 -Mode Audit`).
- **macOS**: descomprime el ZIP y haz doble clic en `启动_AI禁止拉屎.command` (o ejecuta `chmod +x ./ai_nopoop_mac.sh && ./ai_nopoop_mac.sh audit`).

> 💡 **Consejo para tu SSD**: no limpies la caché todos los días; las apps volverán a descargarla y desgastarán más el SSD. Una vez cada 1–2 meses o con autolimpieza por umbral es lo ideal.

---

## Licencia (GNU GPLv3)

Publicado bajo **[GNU General Public License v3.0 (GPLv3)](../../LICENSE)**. Cualquier modificación o redistribución **debe conservar la atribución al autor original (`daguov6-beep`), indicar los cambios realizados y liberar el código fuente completo bajo GPLv3** (prohibida la redistribución cerrada).
