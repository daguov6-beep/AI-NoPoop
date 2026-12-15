<p align="center">
  <img src="assets/logo.svg" width="140" alt="AI-NoPoop Logo" />
</p>

<h1 align="center">AI-NoPoop · 🚫💩 AI 禁止拉屎</h1>

<p align="center">
  <b>专治 Windows AI 软件到处拉屎：一键查清 30+ 款 AI 工具把文件藏在哪、谁在后台偷偷写 SSD，绿档安全清缓存 + 官方环境变量一键收口。</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?style=flat-square" alt="Windows" />
  <img src="https://img.shields.io/badge/PowerShell-5.1%20%2F%207+-5391FE?style=flat-square" alt="PowerShell" />
  <img src="https://img.shields.io/badge/Dependency-Zero%20(Plain%20Text)-22C55E?style=flat-square" alt="Zero Dependency" />
  <img src="https://img.shields.io/badge/License-MIT-F59E0B?style=flat-square" alt="MIT License" />
</p>

---

## 为什么做这个工具？

现在电脑上随便装几个 AI 工具（Cursor、Antigravity、ChatGPT、Claude、Ollama、豆包、WorkBuddy、Playwright……），很快就会发现：

- **到处藏文件还不告诉你**：`C:\Users\你\.xxx` 建一个、`AppData\Local` 建一个、`AppData\Roaming` 再建一个，C 盘莫名其妙蒸发几十 GB；
- **关了窗口还在后台偷偷写 SSD**：有些 AI 客户端开机自启常驻，每天静默刷几百 MB 日志/缓存/索引；
- **卸载不干净**：自带卸载程序根本不删残留目录，留下一堆几百 MB 的死缓存。

**AI-NoPoop** 是一个**纯明文、零依赖、可逐行审计**的 Windows PowerShell 工具，不做破坏系统稳定性的黑科技，只用最稳妥的方式帮你把电脑理清楚。

---

## 核心功能

1. **🗺️ AI 藏屎地图（只读雷达体检 + 48h 偷写抓内鬼）**
   - 自动扫描国内外 **30+ 款主流 AI 软件** 在 `C:` / `D:` 等磁盘散落的所有目录，按软件归类汇总体积与文件数；
   - 自动标出 **最近 48 小时仍在后台活跃写盘的软件**，谁在偷磨损 SSD 一眼现形。
2. **🧻 一键擦屁股（绿档白名单安全清缓存）**
   - **严格白名单**：只清理 `Cache`、`Code Cache`、`logs`、`traces`、`Temp` 等纯缓存目录，**绝不触碰**账号登录 Cookie、聊天数据库、本地模型文件与项目代码；
   - 支持 `-DryRun` 演习预览，正式清理前必须输入 `Y` 二次确认，自动跳过正在运行的占用文件。
3. **🤖 自动擦屁股（按周期 + 超阈值自动清理，默认关闭）**
   - 基于 Windows 原生计划任务（**0 常驻后台、0 内存占用**），支持自定义**每 N 天检查一次（默认 30 天）**且**仅当绿档缓存 ≥ 阈值（默认 2 GB）时才自动清理**，未超标直接跳过；菜单内支持一键开启或彻底卸载。
4. **📦 官方环境变量一键收口向导**
   - 不搞易崩溃的 `AppData` 硬改软链接，走软件**官方原生支持的环境变量**（`OLLAMA_MODELS`、`HF_HOME`、`PIP_CACHE_DIR`、`UV_CACHE_DIR`、`NPM_CONFIG_CACHE`、`PLAYWRIGHT_BROWSERS_PATH`），一键将大体积模型与开发缓存统一收口到指定数据盘（如 `D:\AI_Hub`），修改前自动备份原环境变量。
5. **📊 一键导出可视化 HTML 体检报告**
   - 生成独立单文件 HTML 图表报告（柱状图 + 可展开路径清单 + 48h 写盘标记），全本地运行不联网、不上传任何数据。

---

## 已覆盖的 AI 生态（30+ 款）

| 分类 | 已支持软件 / 组件 |
| :--- | :--- |
| **AI IDE & 编程 Agent** | Antigravity、Cursor、Windsurf、Trae、VS Code & Copilot、Claude Desktop / Code、OpenAI ChatGPT / Codex、WorkBuddy / CodeBuddy、Continue、Aider |
| **本地大模型 & 推理** | Ollama、LM Studio、Jan、AnythingLLM、HuggingFace Cache、PyTorch Cache、Playwright |
| **主流 AI 桌面客户端** | Google 桌面助手 & Gemini、Cherry Studio、Chatbox、豆包、Kimi、通义千问、DeepSeek、腾讯 ima / 元宝、OpenFilm、Speechify |
| **高频配套缓存** | Chrome、Edge、pip、uv、npm、Windows Temp |

---

## 快速上手

1. 点击右上角 **Code → Download ZIP**（或 `git clone https://github.com/daguov6-beep/AI-NoPoop.git`）；
2. 解压后直接双击 **`启动_AI禁止拉屎.bat`** 即可进入交互菜单。

也支持命令行直接调用：

```powershell
# 1. 只读体检（扫描 AI 藏屎地图 + 48h 写盘抓内鬼）
.\ai_nopoop.ps1 -Mode Audit

# 2. 演习预览「一键擦屁股」可清缓存（不删任何文件）
.\ai_nopoop.ps1 -Mode Clean -DryRun

# 3. 演习测试「自动擦屁股」阈值判断（超过 2048 MB 才触发）
.\ai_nopoop.ps1 -Mode AutoWipe -ThresholdMB 2048 -DryRun

# 4. 导出可视化 HTML 体检报告
.\ai_nopoop.ps1 -Mode Report

# 5. 查看当前环境变量收口状态
.\ai_nopoop.ps1 -Mode Hub
```

---

## 护盘提醒（别踩反效果的坑）

- **不要天天清缓存！** 浏览器和 Electron AI 客户端的 `Cache` 清空后，下次打开会重新下载几百 MB 写回磁盘，**频繁清理反而会加重 SSD 写入损耗**。建议 **每 1~2 个月** 或 C 盘偏紧时清理一次即可。
- **零黑盒安全承诺**：整个工具只有明文 `.ps1` 和 `.bat`，右键记事本即可逐行查看；不联网、不收集遥测、不修改系统核心文件。

---

## 更新日志与协议

- 版本迭代记录请见 [CHANGELOG.md](CHANGELOG.md)
- 本项目采用 [MIT License](LICENSE) 开源，欢迎提 Issue 补充更多“爱拉屎”的 AI 软件路径！
