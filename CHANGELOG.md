# 更新日志 (Changelog)

## v1.1.1 (2026-12-15)

### 协议与合规升级
- 将开源协议从 MIT 正式升级为 **[GNU General Public License v3.0 (GPLv3)](LICENSE)** 强传染开源协议：保留开源免费属性与全球开源榜单全兼容性，同时强制要求任何二次改编/分发必须保留原作者署名、注明修改内容并以同协议公开全部源码，严禁闭源魔改。
- 同步更新全部 7 国语言 README（简体中文 / English / 日本語 / 한국어 / Español / Français / Deutsch）的协议徽章与版权监管声明。

---

## v1.1.0 (2026-12-15)

### 新增
- **🍎 全新原生 macOS 版**（`ai_nopoop_mac.sh` + 双击启动器 `启动_AI禁止拉屎.command`）：严格遵循 macOS 自带 Bash 3.2 与 BSD 命令规范（支持 Intel & Apple Silicon），完整覆盖藏屎地图、绿档一键擦屁股、外接 SSD 官方环境变量收口（`~/.zshrc` 自动备份+幂等写入）、`launchd` 自动擦屁股与 HTML 体检战报。
- **📹 新增「按个监控摄像头」实时抓现行模式**（`-Mode Watch` / `./ai_nopoop_mac.sh watch`）：纯只读每 5 秒蹲守全机物理 SSD 写入速率与高频 AI 目录新增写盘，按 `Ctrl+C` 随时停止。
- **💩➡️📦 升级「去别处拉」收口体验**：支持自动探测可用数据盘（兼容单 C 盘电脑）及 macOS 外接硬盘路径。
- **🌍 全面国际化（7 国语言 README）**：新增 简体中文、English、日本語、한국어、Español、Français、Deutsch 文档及可视化预览图 `assets/preview.svg`。
- **📊 HTML 体检战报界面大升级**：新增深浅色一键切换、搜索框、分类筛选标签（全部 / 48h 活跃写盘 / 绿档可清缓存）以及一键复制脱敏战报（防晒图泄密）。

### 修复与安全加固
- 修复 Windows PowerShell 5.1 默认终端无 UTF-8 BOM 解析中文报错的问题（统一以 UTF-8 BOM 保存 `.ps1`，以 Unix LF 保存 `.sh`/`.command`）。
- 修复 `v1.0.0` 中「自动擦屁股」计划任务函数内 `$MyInvocation.MyCommand.Path` 取值为空导致注册路径缺失的 Bug，并显式指定普通用户低权限运行避免无谓 UAC 报错。
- 新增 `Test-SafeToClean` / `is_safe_to_clean` 双端硬安全护栏，严防用户错误配置环境变量时误删根目录、用户主目录或系统目录。

---

## v1.0.0 (2026-12-15)
- 发布 Windows 首个正式开源版本，包含 AI 藏屎地图、绿档一键擦屁股、超阈值自动擦屁股、官方环境变量收口与基础 HTML 体检报告。
