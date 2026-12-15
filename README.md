<p align="center">
  <img src="assets/logo.svg" width="140" alt="AI-NoPoop Logo" />
</p>

<h1 align="center">AI-NoPoop · 🚫💩 AI 禁止拉屎</h1>

<p align="center">
  <b>专治 Windows / macOS 上 AI 软件到处拉屎：藏屎地图 + 一键擦屁股 + 去别处拉 + 监控摄像头 + 自动擦屁股。</b>
</p>

<p align="center">
  <b>简体中文</b> ·
  <a href="README_EN.md">English</a> ·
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

## 为什么做这个工具？

电脑上装了几个 AI 工具（Cursor、Antigravity、ChatGPT、Claude、Ollama、豆包、WorkBuddy、Playwright……）后：

- **到处藏文件还不告诉你**：`~/.xxx`、`AppData`、`~/Library/Application Support` 到处建文件夹，C 盘 / Mac 寸土寸金的硬盘莫名蒸发几十 GB；
- **关了窗口还在后台偷偷写 SSD**：部分客户端常驻后台刷缓存、刷索引、刷日志；
- **卸载不干净**：卸载后仍留下一堆几百 MB 的死缓存。

**AI-NoPoop** 是纯明文、零依赖、可逐行审计的开源工具（兼容 **Windows PowerShell 5.1/7+** 与 **macOS 原生 Bash/Zsh**），不做破坏系统稳定性的黑科技。

---

## 核心功能（六件套闭环）

1. **🗺️ 藏屎地图（只读雷达 + 48h 偷写抓内鬼）**
   - 自动扫描 **30+ 款国内外主流 AI 软件** 散落各处的隐藏目录，统计总占用与文件数，并揪出 **48 小时内仍在后台活跃写盘的软件**。
2. **🧻 一键擦屁股（绿档白名单安全清缓存）**
   - 严格白名单 + 路径防呆护栏，只清理 `Cache`、`Code Cache`、`logs`、`traces`、`Temp` 等纯缓存，**绝不触碰**登录 Cookie、聊天数据库、本地模型与项目代码；支持演习预览与 `Y` 二次确认。
3. **💩➡️📦 去别处拉（官方环境变量结构化收口）**
   - 走官方原生环境变量（`OLLAMA_MODELS`、`HF_HOME`、`PIP_CACHE_DIR`、`UV_CACHE_DIR`、`NPM_CONFIG_CACHE`、`PLAYWRIGHT_BROWSERS_PATH`），自动备份原配置后一键将大体积模型与开发缓存收口到其他数据盘（Windows）或外接 SSD（macOS `/Volumes/...`）。
4. **📹 按个监控摄像头（实时蹲守抓现行）**
   - 纯只读实时监控模式：每 5 秒刷新全机物理 SSD 真实写入速率，当场抓包哪个 AI 目录刚刚冒出新增写入，按 `Ctrl+C` 随时停。
5. **🤖 自动擦屁股（零常驻定时 + 超阈值才清，默认关闭）**
   - 基于 Windows 计划任务 / macOS `launchd`（0 后台内存占用），自定义**每隔 N 天检查一次且仅当绿档缓存 ≥ 阈值（默认 2 GB）才自动清理**，支持一键卸载。
6. **📊 可视化 HTML 体检战报**
   - 生成独立单文件网页报告：深浅色一键切换、关键词搜索/筛选标签、**一键复制脱敏战报**（自动隐去路径与用户名，发帖晒图不怕泄密）。

---

## 快速上手（小白绿色软件 + 极客命令行双形态）

### 🟢 方式一：小白直接下载绿色单文件软件（最推荐！）
- **Windows（仅 168 KB，免安装、自带 🚫💩 图标，内置 7 国语言自动识别与实时切换）**：直接点击下载 👉 **[AI-NoPoop-Windows.exe](https://github.com/daguov6-beep/AI-NoPoop/releases/latest/download/AI-NoPoop-Windows.exe)**
  - 下载完就这**一个软件文件**，双击直接打开傻瓜式暗色图形界面（自动体检、大白话 3 步引导、双击打开隐藏文件夹、一键检查更新、右上角直达 GitHub 主页）；
  - *注：因未购买商业签名证书，首次双击若 Windows SmartScreen 提示「未知发布者」，点「更多信息 → 仍要运行」即可；软件由微软原生 `csc.exe` 零加壳编译，也可运行 `build/build_release.ps1` 自行从源码编译。*
- **macOS（Intel / Apple Silicon）**：下载 👉 **[AI-NoPoop-macOS.zip](https://github.com/daguov6-beep/AI-NoPoop/releases/latest/download/AI-NoPoop-macOS.zip)**，解压后右键 `AI-NoPoop.app` → 打开。
- **官方主页**：https://daguov6-beep.github.io/AI-NoPoop/

### 💻 方式二：极客纯明文脚本版（零编译、右键记事本逐行审计）
- **Windows**：双击 `点我打开_AI禁止拉屎(图形界面).bat` 或 `启动_AI禁止拉屎.bat`，或在 PowerShell 中运行：
```powershell
.\ai_nopoop.ps1 -Mode Audit                # 🗺️ 扫描藏屎地图
.\ai_nopoop.ps1 -Mode Clean -DryRun        # 🧻 演习预览一键擦屁股
.\ai_nopoop.ps1 -Mode Watch                # 📹 开启监控摄像头实时抓现行
.\ai_nopoop.ps1 -Mode Report               # 📊 导出可视化 HTML 战报
```

- **macOS**：
```bash
chmod +x ./ai_nopoop_mac.sh
./ai_nopoop_mac.sh audit                   # 🗺️ 扫描藏屎地图
./ai_nopoop_mac.sh clean --dry-run         # 🧻 演习预览一键擦屁股
./ai_nopoop_mac.sh watch                   # 📹 开启监控摄像头
./ai_nopoop_mac.sh report                  # 📊 导出 HTML 战报
```

---

## 护盘提醒与安全承诺

- **不要天天清缓存！** 清空网页/Electron 缓存后软件下次启动会重新下载写盘，**频繁清理反而加重 SSD 损耗**。建议每 **1~2 个月** 或开启「超 2 GB 自动擦屁股」即可。
- **纯明文零黑盒**：全仓库无任何编译二进制，右键记事本即可逐行审计；全离线运行，不联网、不收集遥测。

## 开源协议与版权监管声明

本项目采用 **[GNU General Public License v3.0 (GPLv3)](LICENSE)** 强传染开源协议：
- ✅ 个人与社区完全免费使用、学习与开源协作；
- 🔒 **强监管与防闭源保护**：任何二次改编、打包或再分发，**必须保留原作者署名（`daguov6-beep`）、明确标注全部修改内容，并以相同的 GPLv3 协议完整公开修改后的源代码**；严禁闭源魔改或去掉原作者署名后私自套壳分发。
- 📩 如需商业合作或例外授权，请通过本仓库 GitHub Issue 联系原作者。

> 详细更新记录请见 [CHANGELOG.md](CHANGELOG.md)
