<p align="center">
  <img src="../../assets/logo.svg" width="140" alt="AI-NoPoop Logo" />
</p>

<h1 align="center">AI-NoPoop · 🚫💩 AIアプリのキャッシュ散乱を徹底防止</h1>

<p align="center">
  <b>Windows / macOS 対応・依存ゼロのAIストレージ管理ツール：30以上のAIツールの隠しフォルダを可視化し、SSDへの裏書き込みを監視、安全なキャッシュ削除と公式環境変数の一括整理を実現。</b>
</p>

<p align="center">
  <a href="../../README.md">简体中文</a> ·
  <a href="../../README_EN.md">English</a> ·
  <b>日本語</b> ·
  <a href="README_KO.md">한국어</a> ·
  <a href="README_ES.md">Español</a> ·
  <a href="README_FR.md">Français</a> ·
  <a href="README_DE.md">Deutsch</a>
</p>

<p align="center">
  <img src="../../assets/preview.svg" width="840" alt="AI-NoPoop Visual Preview" />
</p>

---

## なぜ AI-NoPoop が必要か？

Cursor、Antigravity、ChatGPT、Claude、Ollama、LM Studio、Playwright などのAIアプリをいくつか入れると、システムドライブ（Cドライブ / Macの内蔵SSD）から気づかないうちに数十GBが消えていきます：

- **隠しフォルダが散乱**：`~/.xxx`、`AppData`、`~/Library/Application Support` に無断でキャッシュを大量生成。
- **バックグラウンドでのSSD書き込み**：ウィンドウを閉じても裏でキャッシュやインデックスを書き続けるアプリがある。
- **アンインストール後のゴミ残留**：標準アンインストーラーでは数百MBのキャッシュが残る。

**AI-NoPoop** は**完全プレーンテキスト・依存なし・オフライン動作**のオープンソースツール（PowerShell 5.1/7+ & macOS Bash/Zsh）です。システムを壊す危険なハックは一切行いません。

---

## 主な機能

1. **🗺️ AIストレージマップ & 48時間アクティブ書き込み検知**
   - 30以上の主要AIアプリの隠しディレクトリを横断スキャンし、容量・ファイル数・直近48時間に書き込みが発生したアプリを一覧化。
2. **🧻 ワンクリック安全クリーン（厳格ホワイトリスト）**
   - `Cache` / `Code Cache` / `logs` / `Temp` のみを安全削除。ログイン情報・Cookie・チャット履歴・モデル・コードには一切触れません（ドライラン & 確認プロンプト付き）。
3. **💩➡️📦 保存先の一括リダイレクト（公式環境変数ウィザード）**
   - `OLLAMA_MODELS`、`HF_HOME`、`PIP_CACHE_DIR`、`UV_CACHE_DIR`、`NPM_CONFIG_CACHE`、`PLAYWRIGHT_BROWSERS_PATH` を自動バックアップ付きでデータドライブやMacの外付けSSD（`/Volumes/...`）へ整理。
4. **📹 リアルタイム監視カメラモード**
   - 読み取り専用で5秒ごとに物理SSD書き込み速度と、書き込みが発生したAIディレクトリをリアルタイム検知（`Ctrl+C` でいつでも停止）。
5. **🤖 スマート自動クリーン（常駐メモリ0・デフォルトOFF）**
   - Windowsタスクスケジューラ / macOS `launchd` を利用し、指定日数ごと（既定30日）にキャッシュが閾値（既定2GB）を超えた場合のみ自動削除。SSD寿命を守ります。
6. **📊 ビジュアルHTMLレポート**
   - ライト/ダーク切替、検索・絞り込み、プライバシー保護済みのシェア用サマリーコピー機能を備えたオフラインHTMLレポートを生成。

---

## クイックスタート

- **Windows**：ZIPを展開し `启动_AI禁止拉屎.bat` をダブルクリック（または `.\ai_nopoop.ps1 -Mode Audit`）
- **macOS**：ZIPを展開し `启动_AI禁止拉屎.command` をダブルクリック（または `chmod +x ./ai_nopoop_mac.sh && ./ai_nopoop_mac.sh audit`）

> ⚠️ **SSD保護のヒント**：キャッシュを毎日削除すると次回起動時に再ダウンロードが発生し、かえってSSD書き込みが増えます。1〜2ヶ月に1回、または閾値ベースの自動クリーンがおすすめです。

---

## ライセンス（GNU GPLv3）

本プロジェクトは **[GNU General Public License v3.0 (GPLv3)](../../LICENSE)** の下で公開されています。改変・再配布を行う場合は、**原作者（`daguov6-beep`）のクレジット表記、変更点の明示、および同一の GPLv3 でのソースコード公開**が必須です（クローズドソース化は禁止）。
