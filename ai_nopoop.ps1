<#
.SYNOPSIS
    AI-NoPoop (🚫💩 AI 禁止拉屎) - Windows AI 软件存储雷达、偷写抓内鬼与绿档安全清理工具
.DESCRIPTION
    纯明文零依赖 PowerShell 工具：
    1. 自动扫描本机 30+ 款主流 AI 软件在 C/D 盘散落的所有目录，统计体积、文件数与 48 小时活跃写盘；
    2. 严格白名单绿档安全清理（仅清纯缓存/日志/临时文件，绝不碰登录态、对话数据库、模型与代码）；
    3. 官方环境变量一键收口向导（将 Ollama/HF/pip/uv/npm/Playwright 统一收口至指定数据盘，改前自动备份）；
    4. 一键导出可视化 HTML 体检报告。
.EXAMPLE
    .\ai_nopoop.ps1
    .\ai_nopoop.ps1 -Mode Audit
    .\ai_nopoop.ps1 -Mode Clean -DryRun
    .\ai_nopoop.ps1 -Mode Report
#>
param(
    [ValidateSet("Menu", "Audit", "Clean", "AutoWipe", "Schedule", "Hub", "Report")]
    [string]$Mode = "Menu",
    [int]$ThresholdMB = 2048,
    [switch]$DryRun
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$AppVersion = "1.0.0"
$ScriptDir  = Split-Path -Parent $MyInvocation.MyCommand.Path
$UserHome   = $env:USERPROFILE
$LocalApp   = $env:LOCALAPPDATA
$RoamApp    = $env:APPDATA
$Cutoff48h  = (Get-Date).AddHours(-48)

# Dynamically discover WindowsApps LocalState folders by prefix (no hardcoded user/machine package IDs)
function Find-PackageDirs([string[]]$Patterns) {
    $pkgRoot = Join-Path $LocalApp "Packages"
    if (-not (Test-Path $pkgRoot)) { return @() }
    $found = @()
    foreach ($pat in $Patterns) {
        $matches = Get-ChildItem -Path $pkgRoot -Directory -Filter $pat -ErrorAction SilentlyContinue
        foreach ($m in $matches) { $found += $m.FullName }
    }
    return $found
}

# Dynamically discover common AI folders on non-system drives (e.g. D:\, E:\) if present
function Find-ExtraDriveDirs([string[]]$FolderNames) {
    $found = @()
    $drives = Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^[D-Z]$' -and $_.Used -gt 0 }
    foreach ($drv in $drives) {
        foreach ($fn in $FolderNames) {
            $candidate = Join-Path ($drv.Root) $fn
            if (Test-Path $candidate) { $found += $candidate }
        }
    }
    return $found
}

function Get-AppLedger {
    $ollamaEnv = [Environment]::GetEnvironmentVariable("OLLAMA_MODELS", "User")
    $hfEnv     = [Environment]::GetEnvironmentVariable("HF_HOME", "User")
    $pwEnv     = [Environment]::GetEnvironmentVariable("PLAYWRIGHT_BROWSERS_PATH", "User")

    $ollamaPaths = @("$UserHome\.ollama", "$LocalApp\Ollama", "$LocalApp\Programs\Ollama")
    if ($ollamaEnv) { $ollamaPaths += $ollamaEnv }
    $ollamaPaths += Find-ExtraDriveDirs @("ollama", "ollama model", "OllamaModels")

    $hfPaths = @("$UserHome\.cache\huggingface", "$UserHome\.cache\torch")
    if ($hfEnv) { $hfPaths += $hfEnv }

    $pwPaths = @("$LocalApp\ms-playwright")
    if ($pwEnv) { $pwPaths += $pwEnv }

    $openaiPaths = @("$UserHome\.codex", "$LocalApp\OpenAI", "$RoamApp\OpenAI") + (Find-PackageDirs @("OpenAI.ChatGPT*", "OpenAI.Codex*"))
    $claudePaths = @("$UserHome\.claude", "$UserHome\.claude-web-profile", "$RoamApp\Claude", "$LocalApp\AnthropicClaude", "$LocalApp\Claude-3p") + (Find-PackageDirs @("Claude*"))
    $wbPaths     = @("$UserHome\.workbuddy", "$UserHome\WorkBuddy", "$LocalApp\WorkBuddy", "$LocalApp\WorkBuddyExtension", "$RoamApp\WorkBuddy", "$UserHome\.codebuddy", "$UserHome\.codebuddycn") + (Find-ExtraDriveDirs @("workbuddy", "work Buddy", "WorkBuddyData"))

    return [ordered]@{
        "Antigravity (反重力)" = @(
            "$UserHome\.gemini", "$LocalApp\Programs\antigravity", "$RoamApp\Antigravity", "$LocalApp\antigravity-updater", "$LocalApp\agy"
        )
        "Cursor" = @(
            "$UserHome\.cursor", "$LocalApp\Programs\cursor", "$RoamApp\Cursor", "$LocalApp\cursor-updater"
        )
        "Windsurf" = @(
            "$UserHome\.codeium", "$LocalApp\Programs\Windsurf", "$RoamApp\Windsurf"
        )
        "Trae" = @(
            "$UserHome\.trae", "$LocalApp\Programs\Trae", "$RoamApp\Trae"
        )
        "VS Code & Copilot" = @(
            "$UserHome\.vscode", "$RoamApp\Code", "$UserHome\.aitk"
        )
        "OpenAI ChatGPT / Codex" = $openaiPaths
        "Claude Desktop / Code"  = $claudePaths
        "Google 助手 & Gemini" = @(
            "$LocalApp\Google\Google", "$LocalApp\Google\Gemini", "$RoamApp\gemini"
        )
        "WorkBuddy / CodeBuddy"  = $wbPaths
        "Ollama 本地大模型"      = $ollamaPaths
        "LM Studio / Jan / AnythingLLM" = @(
            "$UserHome\.lmstudio", "$UserHome\.cache\lm-studio", "$RoamApp\LM Studio",
            "$UserHome\jan", "$RoamApp\Jan", "$RoamApp\anythingllm-desktop"
        )
        "HuggingFace & PyTorch 缓存" = $hfPaths
        "Cherry Studio / Chatbox" = @(
            "$RoamApp\CherryStudio", "$LocalApp\Programs\Cherry Studio", "$RoamApp\xyz.chatboxapp.app"
        )
        "豆包 (Doubao)" = @(
            "$LocalApp\Doubao", "$RoamApp\Doubao"
        )
        "Kimi / 通义千问 / DeepSeek" = @(
            "$UserHome\.kimi-work", "$UserHome\.kimi-webbridge", "$RoamApp\Kimi",
            "$RoamApp\Qwen", "$LocalApp\qwen-updater",
            "$UserHome\.dsh", "$RoamApp\@deepseek-ai"
        ) + (Find-ExtraDriveDirs @("deepharness"))
        "腾讯 ima / 元宝 / OpenFilm" = @(
            "$LocalApp\ima.copilot", "$RoamApp\ima.copilot", "$LocalApp\Yuanbao",
            "$UserHome\.openfilm", "$RoamApp\OpenFilm"
        ) + (Find-ExtraDriveDirs @("ima.copilot", "openfilm"))
        "Playwright AI 浏览器内核" = $pwPaths
        "其他 AI 辅助 (Speechify / Aider / Continue)" = @(
            "$UserHome\.speechify", "$UserHome\.continue", "$UserHome\.aider", "$UserHome\.agents"
        )
    }
}

# Strict allowlist of pure cache / log / temp directories ONLY
function Get-GreenCacheList {
    $pipCache = [Environment]::GetEnvironmentVariable("PIP_CACHE_DIR", "User")
    $uvCache  = [Environment]::GetEnvironmentVariable("UV_CACHE_DIR", "User")
    $npmCache = [Environment]::GetEnvironmentVariable("NPM_CONFIG_CACHE", "User")

    $list = @(
        @{ Name="Chrome 网页缓存";          Path="$LocalApp\Google\Chrome\User Data\Default\Cache" },
        @{ Name="Chrome JS 缓存";           Path="$LocalApp\Google\Chrome\User Data\Default\Code Cache" },
        @{ Name="Edge 网页缓存";            Path="$LocalApp\Microsoft\Edge\User Data\Default\Cache" },
        @{ Name="Edge JS 缓存";             Path="$LocalApp\Microsoft\Edge\User Data\Default\Code Cache" },
        @{ Name="Antigravity 网页缓存";     Path="$RoamApp\Antigravity\Cache" },
        @{ Name="Antigravity JS 缓存";      Path="$RoamApp\Antigravity\Code Cache" },
        @{ Name="Cursor 网页缓存";          Path="$RoamApp\Cursor\Cache" },
        @{ Name="Cursor JS 缓存";           Path="$RoamApp\Cursor\Code Cache" },
        @{ Name="Windsurf 网页缓存";        Path="$RoamApp\Windsurf\Cache" },
        @{ Name="Trae 网页缓存";            Path="$RoamApp\Trae\Cache" },
        @{ Name="VS Code 网页缓存";         Path="$RoamApp\Code\Cache" },
        @{ Name="VS Code CachedData";       Path="$RoamApp\Code\CachedData" },
        @{ Name="Claude 网页缓存";          Path="$RoamApp\Claude\Cache" },
        @{ Name="Gemini 桌面端网页缓存";    Path="$RoamApp\gemini\Cache" },
        @{ Name="Gemini 桌面端 JS 缓存";    Path="$RoamApp\gemini\Code Cache" },
        @{ Name="WorkBuddy 日志 (logs)";    Path="$UserHome\.workbuddy\logs" },
        @{ Name="WorkBuddy 追踪 (traces)";  Path="$UserHome\.workbuddy\traces" },
        @{ Name="WorkBuddy 纯缓存";         Path="$UserHome\.workbuddy\cache" },
        @{ Name="pip 默认缓存";             Path="$LocalApp\pip\cache" },
        @{ Name="uv 默认缓存";              Path="$LocalApp\uv\cache" },
        @{ Name="npm 默认缓存";             Path="$LocalApp\npm-cache" },
        @{ Name="Windows 临时目录 (Temp)";  Path="$LocalApp\Temp" }
    )
    if ($pipCache) { $list += @{ Name="自定义 pip 缓存 ($pipCache)"; Path=$pipCache } }
    if ($uvCache)  { $list += @{ Name="自定义 uv 缓存 ($uvCache)";   Path=$uvCache } }
    if ($npmCache) { $list += @{ Name="自定义 npm 缓存 ($npmCache)"; Path=$npmCache } }

    # Deduplicate by normalized path
    $seen = @{}
    $dedup = @()
    foreach ($item in $list) {
        $norm = $item.Path.TrimEnd('\').ToLowerInvariant()
        if (-not $seen.ContainsKey($norm)) {
            $seen[$norm] = $true
            $dedup += $item
        }
    }
    return $dedup
}

function Get-FolderStats([string]$Path) {
    if (-not $Path -or -not (Test-Path $Path)) {
        return @{ Exists=$false; Bytes=0L; Files=0; Mod48Bytes=0L; Mod48Files=0 }
    }
    $files = Get-ChildItem -Path $Path -Recurse -File -Force -ErrorAction SilentlyContinue
    $sum = 0L; $m48b = 0L; $m48c = 0
    foreach ($f in $files) {
        $sum += $f.Length
        if ($f.LastWriteTime -ge $Cutoff48h) {
            $m48b += $f.Length
            $m48c++
        }
    }
    return @{ Exists=$true; Bytes=$sum; Files=$files.Count; Mod48Bytes=$m48b; Mod48Files=$m48c }
}

function Collect-AuditData {
    $ledger = Get-AppLedger
    $apps = @()
    $grandBytes = 0L

    foreach ($app in $ledger.Keys) {
        $seenPath = @{}
        $appBytes = 0L; $appFiles = 0; $appM48B = 0L; $appM48F = 0
        $details = @()

        foreach ($p in $ledger[$app]) {
            if (-not $p) { continue }
            $norm = $p.TrimEnd('\').ToLowerInvariant()
            if ($seenPath.ContainsKey($norm)) { continue }
            $seenPath[$norm] = $true

            $st = Get-FolderStats $p
            if ($st.Exists -and ($st.Bytes -gt 0 -or $st.Files -gt 0)) {
                $appBytes += $st.Bytes
                $appFiles += $st.Files
                $appM48B  += $st.Mod48Bytes
                $appM48F  += $st.Mod48Files
                $details += [PSCustomObject]@{
                    Path       = $p
                    MB         = [math]::Round($st.Bytes / 1MB, 1)
                    Files      = $st.Files
                    Mod48MB    = [math]::Round($st.Mod48Bytes / 1MB, 1)
                    Mod48Files = $st.Mod48Files
                }
            }
        }

        if ($appBytes -gt 0 -or $appFiles -gt 0) {
            $grandBytes += $appBytes
            $isActiveWriter = ($appM48B -ge 20MB -or $appM48F -ge 50)
            $apps += [PSCustomObject]@{
                Software   = $app
                TotalGB    = [math]::Round($appBytes / 1GB, 2)
                TotalMB    = [math]::Round($appBytes / 1MB, 1)
                Files      = $appFiles
                Mod48MB    = [math]::Round($appM48B / 1MB, 1)
                Mod48Files = $appM48F
                SneakyTag  = if ($isActiveWriter) { "48h活跃写盘" } else { "静态/低频" }
                Details    = $details
            }
        }
    }

    $caches = @()
    $cleanBytes = 0L
    foreach ($c in (Get-GreenCacheList)) {
        $st = Get-FolderStats $c.Path
        if ($st.Exists -and $st.Bytes -gt 0) {
            $cleanBytes += $st.Bytes
            $caches += [PSCustomObject]@{
                Name   = $c.Name
                SizeMB = [math]::Round($st.Bytes / 1MB, 1)
                Files  = $st.Files
                Path   = $c.Path
            }
        }
    }

    return @{
        Apps        = ($apps | Sort-Object TotalMB -Descending)
        GrandGB     = [math]::Round($grandBytes / 1GB, 2)
        GrandMB     = [math]::Round($grandBytes / 1MB, 1)
        Caches      = ($caches | Sort-Object SizeMB -Descending)
        CleanMB     = [math]::Round($cleanBytes / 1MB, 1)
        CleanGB     = [math]::Round($cleanBytes / 1GB, 2)
        ScannedAt   = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    }
}

function Show-Audit {
    Write-Host "`n================================================================" -ForegroundColor Cyan
    Write-Host "  AI-NoPoop v$AppVersion | AI 藏屎地图（只读雷达体检，不改任何文件）" -ForegroundColor Cyan
    Write-Host "================================================================`n" -ForegroundColor Cyan

    $data = Collect-AuditData
    if ($data.Apps.Count -eq 0) {
        Write-Host "未检测到已安装的主流 AI 软件数据目录，你的电脑非常干净！" -ForegroundColor Green
        return
    }

    $data.Apps | Select-Object Software, TotalGB, TotalMB, Files, Mod48MB, SneakyTag | Format-Table -AutoSize
    Write-Host ("检测到 {0} 类 AI 软件，合计占用空间: {1} GB`n" -f $data.Apps.Count, $data.GrandGB) -ForegroundColor Yellow

    Write-Host "--- 各软件隐藏路径明细 ---" -ForegroundColor Cyan
    foreach ($app in $data.Apps) {
        $color = if ($app.SneakyTag -eq "48h活跃写盘") { "Yellow" } else { "Green" }
        Write-Host ("[{0}] 共 {1} MB | {2}" -f $app.Software, $app.TotalMB, $app.SneakyTag) -ForegroundColor $color
        foreach ($d in $app.Details) {
            $m48 = if ($d.Mod48MB -gt 0) { " | 48h写 $($d.Mod48MB) MB" } else { "" }
            Write-Host ("    - {0} ({1} MB, {2} 文件{3})" -f $d.Path, $d.MB, $d.Files, $m48)
        }
    }

    Write-Host "`n--- 绿档可安全清理纯缓存（不碰登录/对话/代码） ---" -ForegroundColor Cyan
    if ($data.Caches.Count -gt 0) {
        $data.Caches | Select-Object Name, SizeMB, Files, Path | Format-Table -AutoSize
        Write-Host ("当前绿档可释放空间约: {0} MB ({1} GB)" -f $data.CleanMB, $data.CleanGB) -ForegroundColor Green
    } else {
        Write-Host "当前绿档缓存非常干净（< 1 MB）。" -ForegroundColor Green
    }
}

function Invoke-GreenClean([switch]$IsDryRun) {
    Write-Host "`n================================================================" -ForegroundColor Green
    Write-Host "  AI-NoPoop | 绿档安全清缓存（严格白名单，绝不碰登录与对话）" -ForegroundColor Green
    Write-Host "================================================================`n" -ForegroundColor Green

    $caches = Get-GreenCacheList
    $preview = @()
    $totalBytes = 0L
    foreach ($c in $caches) {
        $st = Get-FolderStats $c.Path
        if ($st.Exists -and $st.Bytes -gt 0) {
            $totalBytes += $st.Bytes
            $preview += [PSCustomObject]@{ Name=$c.Name; SizeMB=[math]::Round($st.Bytes/1MB, 1); Files=$st.Files; Path=$c.Path }
        }
    }

    if ($preview.Count -eq 0) {
        Write-Host "所有绿档纯缓存均已干净，无需清理！" -ForegroundColor Green
        return
    }

    $preview | Sort-Object SizeMB -Descending | Format-Table -AutoSize
    Write-Host ("预计最多释放: {0} MB" -f [math]::Round($totalBytes/1MB, 1)) -ForegroundColor Yellow
    Write-Host "护盘提示：请勿天天清缓存！每 1~2 个月清一次最护 SSD，频繁清缓存反而会引发软件重复写盘。" -ForegroundColor DarkYellow

    if ($IsDryRun) {
        Write-Host "`n[DryRun 演习模式] 仅预览以上清单，未执行任何删除操作。" -ForegroundColor Cyan
        return
    }

    $ans = Read-Host "`n确认开始清理以上绿档纯缓存？输入 Y 确认，其他任意键取消"
    if ($ans -notin @("Y", "y")) {
        Write-Host "已取消，未删除任何文件。" -ForegroundColor Gray
        return
    }

    $cBefore = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
    $report = @()
    $freedTotal = 0L
    foreach ($p in $preview) {
        $before = (Get-FolderStats $p.Path).Bytes
        Get-ChildItem -Path $p.Path -Force -ErrorAction SilentlyContinue | ForEach-Object {
            Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
        }
        $after = (Get-FolderStats $p.Path).Bytes
        $freed = [math]::Max(0L, $before - $after)
        $freedTotal += $freed
        $report += [PSCustomObject]@{
            Target   = $p.Name
            BeforeMB = [math]::Round($before/1MB, 1)
            AfterMB  = [math]::Round($after/1MB, 1)
            FreedMB  = [math]::Round($freed/1MB, 1)
        }
    }
    $cAfter = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
    $report | Format-Table -AutoSize
    Write-Host ("清理完成！共释放 {0} MB | C 盘可用空间: {1} GB -> {2} GB" -f [math]::Round($freedTotal/1MB, 1), $cBefore, $cAfter) -ForegroundColor Green
}

function Invoke-AutoWipe([int]$LimitMB = 2048, [switch]$IsDryRun) {
    $caches = Get-GreenCacheList
    $totalBytes = 0L
    foreach ($c in $caches) {
        $st = Get-FolderStats $c.Path
        if ($st.Exists) { $totalBytes += $st.Bytes }
    }
    $totalMB = [math]::Round($totalBytes / 1MB, 1)

    $logDir = Join-Path $ScriptDir "local_backups"
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    $logFile = Join-Path $logDir "autowipe.log"
    $ts = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")

    if ($totalMB -lt $LimitMB) {
        $msg = "[$ts] [AutoWipe] 当前绿档缓存 ${totalMB} MB < 阈值 ${LimitMB} MB，跳过清理（护盘节能）。"
        Add-Content -Path $logFile -Value $msg -Encoding UTF8
        Write-Host $msg -ForegroundColor Green
        return
    }

    if ($IsDryRun) {
        Write-Host "[$ts] [AutoWipe-DryRun] 当前绿档缓存 ${totalMB} MB >= 阈值 ${LimitMB} MB，演习模式下不执行删除。" -ForegroundColor Cyan
        return
    }

    $freedTotal = 0L
    foreach ($c in $caches) {
        $before = (Get-FolderStats $c.Path).Bytes
        if ($before -gt 0 -and (Test-Path $c.Path)) {
            Get-ChildItem -Path $c.Path -Force -ErrorAction SilentlyContinue | ForEach-Object {
                Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
        $after = (Get-FolderStats $c.Path).Bytes
        $freedTotal += [math]::Max(0L, $before - $after)
    }
    $freedMB = [math]::Round($freedTotal / 1MB, 1)
    $msg = "[$ts] [AutoWipe] 触发阈值 (${totalMB} MB >= ${LimitMB} MB)，自动擦屁股完成，共释放 ${freedMB} MB。"
    Add-Content -Path $logFile -Value $msg -Encoding UTF8
    Write-Host $msg -ForegroundColor Green
}

function Invoke-ScheduleManager {
    $taskName = "AI-NoPoop-AutoWipe"
    Write-Host "`n================================================================" -ForegroundColor Magenta
    Write-Host "  AI-NoPoop | 🤖 自动擦屁股（零常驻计划任务 + 超阈值才清）" -ForegroundColor Magenta
    Write-Host "================================================================`n" -ForegroundColor Magenta

    $existing = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($existing) {
        Write-Host "当前状态：已启用 ($taskName)" -ForegroundColor Green
        $info = Get-ScheduledTaskInfo -TaskName $taskName -ErrorAction SilentlyContinue
        if ($info) {
            Write-Host ("  上次运行: {0} | 下次运行: {1}" -f $info.LastRunTime, $info.NextRunTime)
        }
    } else {
        Write-Host "当前状态：未启用（默认关闭，不占任何后台资源）" -ForegroundColor Yellow
    }

    Write-Host "`n  [1] 开启 / 更新自动擦屁股（自定义天数 + 体积阈值，如每 30 天且超 2048 MB 才清）"
    Write-Host "  [2] 立即演习测试一次自动擦屁股判断逻辑（不删文件）"
    Write-Host "  [3] 关闭并彻底卸载自动擦屁股计划任务"
    Write-Host "  [0] 返回主菜单"
    $sub = Read-Host "请选择"

    switch ($sub) {
        "1" {
            $daysIn = Read-Host "每隔多少天检查一次？（建议 14~60，直接回车默认 30 天）"
            $days = 30
            if (-not [string]::IsNullOrWhiteSpace($daysIn) -and [int]::TryParse($daysIn, [ref]$days)) {
                $days = [math]::Max(1, $days)
            }
            $mbIn = Read-Host "绿档缓存超过多少 MB 才触发自动清理？（直接回车默认 2048 MB，即 2 GB）"
            $limit = 2048
            if (-not [string]::IsNullOrWhiteSpace($mbIn) -and [int]::TryParse($mbIn, [ref]$limit)) {
                $limit = [math]::Max(100, $limit)
            }

            $exe = if (Get-Command pwsh -ErrorAction SilentlyContinue) { (Get-Command pwsh).Source } else { "powershell.exe" }
            $scriptPath = $MyInvocation.MyCommand.Path
            $argStr = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`" -Mode AutoWipe -ThresholdMB $limit"

            $action  = New-ScheduledTaskAction -Execute $exe -Argument $argStr
            $trigger = New-ScheduledTaskTrigger -Daily -DaysInterval $days -At 12:30PM
            $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable

            Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Description "AI-NoPoop 自动擦屁股：每 $days 天检查，绿档缓存 >= $limit MB 时安全清理" -Force | Out-Null
            Write-Host "`n[OK] 自动擦屁股已启用！每 $days 天静默检查一次，仅当绿档纯缓存 >= $limit MB 时自动清理（日志记在 local_backups\autowipe.log）。" -ForegroundColor Green
        }
        "2" {
            Invoke-AutoWipe -LimitMB $ThresholdMB -IsDryRun
        }
        "3" {
            if ($existing) {
                Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
                Write-Host "[OK] 已关闭并彻底移除自动擦屁股计划任务。" -ForegroundColor Green
            } else {
                Write-Host "当前本来就未启用自动擦屁股。" -ForegroundColor Gray
            }
        }
        default { return }
    }
}

function Invoke-HubWizard {
    Write-Host "`n================================================================" -ForegroundColor Cyan
    Write-Host "  AI-NoPoop | 官方环境变量统一收口向导（把大缓存迁出 C 盘）" -ForegroundColor Cyan
    Write-Host "================================================================`n" -ForegroundColor Cyan

    $vars = @("OLLAMA_MODELS", "HF_HOME", "PIP_CACHE_DIR", "UV_CACHE_DIR", "NPM_CONFIG_CACHE", "PLAYWRIGHT_BROWSERS_PATH")
    Write-Host "当前用户环境变量状态：" -ForegroundColor Yellow
    $rows = foreach ($v in $vars) {
        $val = [Environment]::GetEnvironmentVariable($v, "User")
        $st  = if ($val) { Get-FolderStats $val } else { @{ Exists=$false; Bytes=0L } }
        [PSCustomObject]@{ EnvVar=$v; Target=$(if ($val) { $val } else { "(未设置，默认落在 C 盘)" }); Exists=$st.Exists; SizeMB=[math]::Round($st.Bytes/1MB, 1) }
    }
    $rows | Format-Table -AutoSize

    if ($Mode -eq "Hub") { return }

    $ans = Read-Host "是否要配置/修改统一收口根目录（如 D:\AI_Hub）？输入 Y 继续，其他键返回"
    if ($ans -notin @("Y", "y")) { return }

    $hubRoot = Read-Host "请输入目标收口根目录（直接回车默认 D:\AI_Hub）"
    if ([string]::IsNullOrWhiteSpace($hubRoot)) { $hubRoot = "D:\AI_Hub" }
    $hubRoot = $hubRoot.TrimEnd('\')

    # Auto backup existing user env vars locally (gitignored)
    $bakDir = Join-Path $ScriptDir "local_backups"
    New-Item -ItemType Directory -Path $bakDir -Force | Out-Null
    $ts = (Get-Date).ToString("yyyyMMdd_HHmmss")
    $curEnv = [Environment]::GetEnvironmentVariables("User")
    $dict = @{}
    foreach ($k in $curEnv.Keys) { $dict[$k] = $curEnv[$k] }
    $bakFile = Join-Path $bakDir "User_Env_backup_$ts.json"
    $dict | ConvertTo-Json -Depth 4 | Set-Content -Path $bakFile -Encoding UTF8
    Write-Host "已自动备份原环境变量至: $bakFile" -ForegroundColor Green

    $existingOllama = [Environment]::GetEnvironmentVariable("OLLAMA_MODELS", "User")
    $targetMap = [ordered]@{
        "OLLAMA_MODELS"            = if ($existingOllama) { $existingOllama } else { "$hubRoot\Models\ollama" }
        "HF_HOME"                  = "$hubRoot\Models\huggingface"
        "PIP_CACHE_DIR"            = "$hubRoot\Caches\pip"
        "UV_CACHE_DIR"             = "$hubRoot\Caches\uv"
        "NPM_CONFIG_CACHE"         = "$hubRoot\Caches\npm"
        "PLAYWRIGHT_BROWSERS_PATH" = "$hubRoot\Caches\ms-playwright"
    }

    foreach ($kv in $targetMap.GetEnumerator()) {
        New-Item -ItemType Directory -Path $kv.Value -Force | Out-Null
        [Environment]::SetEnvironmentVariable($kv.Key, $kv.Value, "User")
        Write-Host ("  [OK] {0} -> {1}" -f $kv.Key, $kv.Value) -ForegroundColor Green
    }
    Write-Host "`n设置完成！重启终端或对应 AI 软件后自动生效（不破坏任何现有系统文件）。" -ForegroundColor Cyan
}

function Export-HtmlReport {
    Write-Host "`n正在扫描并生成可视化 HTML 体检报告..." -ForegroundColor Cyan
    $data = Collect-AuditData
    $logoPath = Join-Path $ScriptDir "assets\logo.svg"
    $logoSvg  = if (Test-Path $logoPath) { Get-Content -Raw -Path $logoPath -Encoding UTF8 } else { "" }

    $maxMB = if ($data.Apps.Count -gt 0) { [math]::Max(1, ($data.Apps | Measure-Object TotalMB -Maximum).Maximum) } else { 1 }
    $cardsHtml = New-Object System.Text.StringBuilder

    foreach ($app in $data.Apps) {
        $pct = [math]::Min(100, [math]::Round(($app.TotalMB / $maxMB) * 100, 1))
        $badge = if ($app.SneakyTag -eq "48h活跃写盘") {
            "<span class='badge hot'>48h 活跃写盘 ($($app.Mod48MB) MB)</span>"
        } else {
            "<span class='badge cool'>静态 / 低频</span>"
        }
        $detailLis = New-Object System.Text.StringBuilder
        foreach ($d in $app.Details) {
            $safePath = [System.Net.WebUtility]::HtmlEncode($d.Path)
            $null = $detailLis.Append("<li><code>$safePath</code> <span>$($d.MB) MB · $($d.Files) 文件</span></li>")
        }
        $safeName = [System.Net.WebUtility]::HtmlEncode($app.Software)
        $null = $cardsHtml.Append(@"
        <details class="app-card">
          <summary>
            <div class="row-top">
              <div class="app-title">$safeName $badge</div>
              <div class="app-size">$($app.TotalGB) GB <small>($($app.TotalMB) MB · $($app.Files) 文件)</small></div>
            </div>
            <div class="bar-bg"><div class="bar-fill" style="width:${pct}%"></div></div>
          </summary>
          <ul class="path-list">$($detailLis.ToString())</ul>
        </details>
"@)
    }

    $html = @"
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>AI-NoPoop 体检报告 | AI 藏屎地图</title>
<style>
  :root { --bg:#0f172a; --card:#1e293b; --text:#f8fafc; --muted:#94a3b8; --accent:#38bdf8; --danger:#f43f5e; --ok:#22c55e; }
  * { box-sizing:border-box; }
  body { margin:0; padding:32px 16px; background:var(--bg); color:var(--text); font-family:"Segoe UI","Microsoft YaHei",system-ui,sans-serif; }
  .wrap { max-width:920px; margin:0 auto; }
  .hero { display:flex; align-items:center; gap:20px; background:linear-gradient(135deg,#1e293b,#0f172a); border:1px solid #334155; border-radius:20px; padding:24px; margin-bottom:20px; }
  .hero svg { width:76px; height:76px; flex-shrink:0; }
  .hero h1 { margin:0 0 6px; font-size:24px; }
  .hero p { margin:0; color:var(--muted); font-size:14px; }
  .stats { display:grid; grid-template-columns:repeat(auto-fit,minmax(200px,1fr)); gap:14px; margin-bottom:24px; }
  .stat { background:var(--card); border:1px solid #334155; border-radius:16px; padding:18px; }
  .stat .label { color:var(--muted); font-size:13px; margin-bottom:6px; }
  .stat .val { font-size:28px; font-weight:700; color:var(--accent); }
  .stat .val.ok { color:var(--ok); }
  .app-card { background:var(--card); border:1px solid #334155; border-radius:14px; padding:14px 18px; margin-bottom:12px; }
  .app-card summary { cursor:pointer; list-style:none; }
  .app-card summary::-webkit-details-marker { display:none; }
  .row-top { display:flex; justify-content:space-between; align-items:center; gap:12px; flex-wrap:wrap; margin-bottom:10px; }
  .app-title { font-weight:600; font-size:15px; display:flex; align-items:center; gap:8px; }
  .app-size { font-weight:700; color:#e2e8f0; }
  .app-size small { font-weight:400; color:var(--muted); }
  .badge { font-size:11px; padding:2px 8px; border-radius:999px; font-weight:600; }
  .badge.hot { background:rgba(244,63,94,.18); color:#fda4af; border:1px solid rgba(244,63,94,.4); }
  .badge.cool { background:rgba(34,197,94,.15); color:#86efac; border:1px solid rgba(34,197,94,.3); }
  .bar-bg { height:8px; background:#0f172a; border-radius:999px; overflow:hidden; }
  .bar-fill { height:100%; background:linear-gradient(90deg,#38bdf8,#f43f5e); border-radius:999px; }
  .path-list { margin:12px 0 0; padding:12px 0 0; border-top:1px dashed #334155; list-style:none; }
  .path-list li { display:flex; justify-content:space-between; gap:12px; padding:5px 0; font-size:13px; color:#cbd5e1; flex-wrap:wrap; }
  .path-list code { background:#0f172a; padding:2px 6px; border-radius:6px; color:#7dd3fc; word-break:break-all; }
  .footer { text-align:center; color:var(--muted); font-size:12px; margin-top:28px; }
</style>
</head>
<body>
<div class="wrap">
  <div class="hero">
    $logoSvg
    <div>
      <h1>AI-NoPoop · AI 藏屎地图体检报告</h1>
      <p>生成时间：$($data.ScannedAt) · 纯本地只读扫描，不上传任何数据 · 点击卡片可展开具体隐藏路径</p>
    </div>
  </div>
  <div class="stats">
    <div class="stat"><div class="label">检测到 AI 软件类别</div><div class="val">$($data.Apps.Count) 类</div></div>
    <div class="stat"><div class="label">AI 软件累计占用空间</div><div class="val">$($data.GrandGB) GB</div></div>
    <div class="stat"><div class="label">绿档可安全释放缓存</div><div class="val ok">$($data.CleanMB) MB</div></div>
  </div>
  $($cardsHtml.ToString())
  <div class="footer">Generated by AI-NoPoop v$AppVersion · 专治 Windows AI 软件到处拉屎</div>
</div>
</body>
</html>
"@

    $outPath = Join-Path $ScriptDir "AI-NoPoop-Report.html"
    Set-Content -Path $outPath -Value $html -Encoding UTF8
    Write-Host "可视化 HTML 体检报告已生成: $outPath" -ForegroundColor Green
    if ($Mode -eq "Menu") { Start-Process $outPath }
}

if ($Mode -eq "Audit")    { Show-Audit; exit 0 }
if ($Mode -eq "Clean")    { Invoke-GreenClean -IsDryRun:$DryRun; exit 0 }
if ($Mode -eq "AutoWipe") { Invoke-AutoWipe -LimitMB $ThresholdMB -IsDryRun:$DryRun; exit 0 }
if ($Mode -eq "Schedule") { Invoke-ScheduleManager; exit 0 }
if ($Mode -eq "Hub")      { Invoke-HubWizard; exit 0 }
if ($Mode -eq "Report")   { Export-HtmlReport; exit 0 }

while ($true) {
    Write-Host "`n================ AI-NoPoop v$AppVersion (🚫💩 AI 禁止拉屎) ================" -ForegroundColor Cyan
    Write-Host "  [1] 🗺️  扫描 AI 藏屎地图（只读体检 + 48h 偷写抓内鬼）"
    Write-Host "  [2] 🧻 一键擦屁股（绿档安全清缓存，确认 Y 才删）"
    Write-Host "  [3] 📦 官方环境变量一键收口向导（把大缓存迁出 C 盘）"
    Write-Host "  [4] 📊 导出可视化 HTML 体检报告（浏览器查看/晒图）"
    Write-Host "  [5] 🤖 自动擦屁股（按天数 + 超阈值自动清理开关）"
    Write-Host "  [0] 退出"
    $choice = Read-Host "请选择功能编号"
    switch ($choice) {
        "1" { Show-Audit }
        "2" { Invoke-GreenClean }
        "3" { Invoke-HubWizard }
        "4" { Export-HtmlReport }
        "5" { Invoke-ScheduleManager }
        "0" { break }
        default { Write-Host "无效输入，请输入 0-5。" -ForegroundColor Red }
    }
}
