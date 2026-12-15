<#
.SYNOPSIS
    AI-NoPoop (AI 禁止拉屎) v1.1.0 - Windows AI 软件存储雷达、偷写抓内鬼与绿档安全清理工具
.DESCRIPTION
    纯明文零依赖 PowerShell 工具（完整兼容 Windows PowerShell 5.1 与 PowerShell 7+）：
    1. 自动扫描本机 30+ 款主流 AI 软件在各磁盘散落的所有目录，统计体积、文件数与 48 小时活跃写盘；
    2. 严格白名单「一键擦屁股」（仅清纯缓存/日志/临时文件，绝不碰登录态、对话数据库、模型与代码）；
    3. 「自动擦屁股」零常驻计划任务（按周期 + 超阈值 MB 才自动触发，默认关闭，支持一键卸载）；
    4. 官方环境变量一键收口向导（自动探测可用数据盘、改前自动备份）；
    5. 一键导出高颜值可视化 HTML 体检报告（支持深浅色切换、筛选、脱敏战报一键复制）。
#>
param(
    [ValidateSet("Menu", "Audit", "Clean", "AutoWipe", "Schedule", "Hub", "Watch", "Report")]
    [string]$Mode = "Menu",
    [int]$ThresholdMB = 2048,
    [int]$WatchSeconds = 0,
    [switch]$DryRun
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$AppVersion = "1.1.1"
$ScriptPath = $PSCommandPath
if (-not $ScriptPath) { $ScriptPath = $MyInvocation.MyCommand.Path }
$ScriptDir  = Split-Path -Parent $ScriptPath
$UserHome   = $env:USERPROFILE
$LocalApp   = $env:LOCALAPPDATA
$RoamApp    = $env:APPDATA
$Cutoff48h  = (Get-Date).AddHours(-48)

# Hard safety guard: refuse to delete drive roots, user home, Windows, Program Files, or AppData roots
function Test-SafeToClean([string]$TargetPath) {
    if ([string]::IsNullOrWhiteSpace($TargetPath)) { return $false }
    $norm = $TargetPath.TrimEnd('\').ToLowerInvariant()
    if ($norm -match '^[a-z]:$') { return $false }
    $segments = ($norm -split '\\') | Where-Object { $_ -ne '' }
    if ($segments.Count -lt 3) { return $false }

    $forbidden = @(
        $UserHome.TrimEnd('\').ToLowerInvariant(),
        $LocalApp.TrimEnd('\').ToLowerInvariant(),
        $RoamApp.TrimEnd('\').ToLowerInvariant(),
        ($env:SystemRoot.TrimEnd('\').ToLowerInvariant()),
        "c:\program files",
        "c:\program files (x86)",
        "c:\users"
    )
    if ($forbidden -contains $norm) { return $false }
    return $true
}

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

function Get-DefaultHubRoot {
    $nonC = Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^[D-Z]$' -and $_.Free -gt 5GB } | Sort-Object Name | Select-Object -First 1
    if ($nonC) { return "$($nonC.Name):\AI_Hub" }
    return "C:\AI_Hub"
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
    if ($pipCache) { $list += @{ Name="自定义 pip 缓存"; Path=$pipCache } }
    if ($uvCache)  { $list += @{ Name="自定义 uv 缓存";  Path=$uvCache } }
    if ($npmCache) { $list += @{ Name="自定义 npm 缓存"; Path=$npmCache } }

    $seen = @{}
    $dedup = @()
    foreach ($item in $list) {
        if (-not (Test-SafeToClean $item.Path)) { continue }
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
                IsHot      = $isActiveWriter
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

    $hotCount = ($apps | Where-Object { $_.IsHot } | Measure-Object).Count

    return @{
        Apps        = @($apps | Sort-Object TotalMB -Descending)
        HotCount    = $hotCount
        GrandGB     = [math]::Round($grandBytes / 1GB, 2)
        GrandMB     = [math]::Round($grandBytes / 1MB, 1)
        Caches      = @($caches | Sort-Object SizeMB -Descending)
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
    Write-Host ("检测到 {0} 类 AI 软件（其中 {1} 类近 48h 活跃写盘），合计占用: {2} GB`n" -f $data.Apps.Count, $data.HotCount, $data.GrandGB) -ForegroundColor Yellow

    Write-Host "--- 各软件隐藏路径明细 ---" -ForegroundColor Cyan
    foreach ($app in $data.Apps) {
        $color = if ($app.IsHot) { "Yellow" } else { "Green" }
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
    Write-Host "  AI-NoPoop | 一键擦屁股（严格白名单，绝不碰登录与对话）" -ForegroundColor Green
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
        if (-not (Test-SafeToClean $p.Path)) { continue }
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
        if (-not (Test-SafeToClean $c.Path)) { continue }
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
    Write-Host "  AI-NoPoop | 自动擦屁股（零常驻计划任务 + 超阈值才清）" -ForegroundColor Magenta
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
            $argStr = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$ScriptPath`" -Mode AutoWipe -ThresholdMB $limit"

            try {
                $action    = New-ScheduledTaskAction -Execute $exe -Argument $argStr
                $trigger   = New-ScheduledTaskTrigger -Daily -DaysInterval $days -At 12:30PM
                $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited
                $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable

                Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description "AI-NoPoop AutoWipe: check every $days days, clean when green cache >= $limit MB" -Force -ErrorAction Stop | Out-Null
                Write-Host "`n[OK] 自动擦屁股已启用！每 $days 天静默检查一次，仅当绿档纯缓存 >= $limit MB 时自动清理（日志记在 local_backups\autowipe.log）。" -ForegroundColor Green
            } catch {
                Write-Host "`n[失败] 注册计划任务失败：$($_.Exception.Message)" -ForegroundColor Red
                Write-Host "提示：请尝试右键「以管理员身份运行」后再开启计划任务。" -ForegroundColor Yellow
            }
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
    Write-Host "  AI-NoPoop | 去别处拉（官方环境变量收口，结构化迁出 C 盘）" -ForegroundColor Cyan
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

    $ans = Read-Host "是否要配置/修改统一收口根目录？输入 Y 继续，其他键返回"
    if ($ans -notin @("Y", "y")) { return }

    $defaultHub = Get-DefaultHubRoot
    $hubRoot = Read-Host "请输入目标收口根目录（直接回车默认 $defaultHub）"
    if ([string]::IsNullOrWhiteSpace($hubRoot)) { $hubRoot = $defaultHub }
    $hubRoot = $hubRoot.TrimEnd('\')

    if ($hubRoot -match '^([A-Za-z]):') {
        $drvLetter = $Matches[1]
        if (-not (Test-Path "${drvLetter}:\")) {
            Write-Host "[错误] 磁盘 ${drvLetter}: 不存在，已取消操作。" -ForegroundColor Red
            return
        }
    }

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

function Invoke-SurveillanceCamera([int]$MaxSeconds = 0) {
    Write-Host "`n================================================================" -ForegroundColor Red
    Write-Host "  AI-NoPoop | 监控摄像头已开启（实时抓现行：谁正在偷写 SSD！）" -ForegroundColor Red
    Write-Host "  按 Ctrl+C 随时停止监控（纯只读，零改动）" -ForegroundColor Gray
    Write-Host "================================================================`n" -ForegroundColor Red

    $watchTargets = @(
        @{ App="Antigravity"; Path="$RoamApp\Antigravity" },
        @{ App="Antigravity(.gemini)"; Path="$UserHome\.gemini" },
        @{ App="WorkBuddy"; Path="$UserHome\.workbuddy" },
        @{ App="OpenAI/Codex"; Path="$UserHome\.codex" },
        @{ App="Cursor"; Path="$RoamApp\Cursor" },
        @{ App="Claude"; Path="$RoamApp\Claude" },
        @{ App="Google助手"; Path="$LocalApp\Google\Google" },
        @{ App="Gemini桌面端"; Path="$RoamApp\gemini" },
        @{ App="Chrome缓存"; Path="$LocalApp\Google\Chrome\User Data\Default\Cache" },
        @{ App="Windows Temp"; Path="$LocalApp\Temp" }
    ) | Where-Object { Test-Path $_.Path }

    $interval = 5
    $elapsed  = 0
    $lastMark = Get-Date
    $prevDiskBytes = $null
    try {
        $d0 = Get-CimInstance Win32_PerfRawData_PerfDisk_PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq "_Total" }
        if ($d0) { $prevDiskBytes = [double]$d0.DiskWriteBytesPersec }
    } catch {}

    Write-Host ("正在蹲守 {0} 个高频 AI 目录（每 {1} 秒刷新一次）..." -f $watchTargets.Count, $interval) -ForegroundColor Cyan

    while ($true) {
        Start-Sleep -Seconds $interval
        $elapsed += $interval
        $now = Get-Date
        $ts  = $now.ToString("HH:mm:ss")

        # 1. Measure true physical SSD write rate
        $diskRateText = "N/A"
        try {
            $d1 = Get-CimInstance Win32_PerfRawData_PerfDisk_PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq "_Total" }
            if ($d1 -and $null -ne $prevDiskBytes) {
                $curBytes = [double]$d1.DiskWriteBytesPersec
                $diff = [math]::Max(0, $curBytes - $prevDiskBytes)
                $mbps = [math]::Round(($diff / $interval) / 1MB, 2)
                $diskRateText = "$mbps MB/s"
                $prevDiskBytes = $curBytes
            }
        } catch {}

        # 2. Catch any AI folder modified since $lastMark
        $caught = @()
        foreach ($wt in $watchTargets) {
            $recent = Get-ChildItem -Path $wt.Path -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $lastMark }
            if ($recent) {
                $cnt = ($recent | Measure-Object).Count
                $mb  = [math]::Round((($recent | Measure-Object Length -Sum).Sum) / 1MB, 2)
                $caught += "$($wt.App) (+${cnt}文件 / ${mb}MB)"
            }
        }

        if ($caught.Count -gt 0) {
            Write-Host ("[$ts] [抓到现行!] 全机物理SSD写入: $diskRateText | 活跃写盘 -> " + ($caught -join " ; ")) -ForegroundColor Yellow
        } else {
            Write-Host "[$ts] [风平浪静] 全机物理SSD写入: $diskRateText | 监控中的 AI 目录无新增写入" -ForegroundColor DarkGray
        }

        $lastMark = $now
        if ($MaxSeconds -gt 0 -and $elapsed -ge $MaxSeconds) { break }
    }
}

function Export-HtmlReport {
    Write-Host "`n正在扫描并生成可视化 HTML 体检报告..." -ForegroundColor Cyan
    $data = Collect-AuditData
    $logoPath = Join-Path $ScriptDir "assets\logo.svg"
    $logoSvg  = if (Test-Path $logoPath) { Get-Content -Raw -Path $logoPath -Encoding UTF8 } else { "" }

    $maxMB = if ($data.Apps.Count -gt 0) { [math]::Max(1, ($data.Apps | Measure-Object TotalMB -Maximum).Maximum) } else { 1 }
    $cardsHtml = New-Object System.Text.StringBuilder
    $shareLines = New-Object System.Collections.Generic.List[string]
    $shareLines.Add("AI-NoPoop 体检战报：共扫出 $($data.Apps.Count) 类 AI 软件，合计占用 $($data.GrandGB) GB（其中 $($data.HotCount) 类 48h 内活跃写盘），绿档可安全释放 $($data.CleanMB) MB！")
    $rank = 1

    foreach ($app in $data.Apps) {
        $pct = [math]::Min(100, [math]::Round(($app.TotalMB / $maxMB) * 100, 1))
        $hotAttr = if ($app.IsHot) { "hot" } else { "cool" }
        $badge = if ($app.IsHot) {
            "<span class='badge hot'>48h 活跃写盘 · $($app.Mod48MB) MB</span>"
        } else {
            "<span class='badge cool'>静态 / 低频</span>"
        }
        if ($rank -le 5) {
            $shareLines.Add("$rank. $($app.Software): $($app.TotalGB) GB ($($app.Files) 文件)")
            $rank++
        }
        $detailLis = New-Object System.Text.StringBuilder
        foreach ($d in $app.Details) {
            $safePath = [System.Net.WebUtility]::HtmlEncode($d.Path)
            $m48Tag = if ($d.Mod48MB -gt 0) { " · 48h写 $($d.Mod48MB) MB" } else { "" }
            $null = $detailLis.Append("<li><code>$safePath</code> <span>$($d.MB) MB · $($d.Files) 文件$m48Tag</span></li>")
        }
        $safeName = [System.Net.WebUtility]::HtmlEncode($app.Software)
        $null = $cardsHtml.Append(@"
        <details class="app-card" data-status="$hotAttr" data-name="$safeName">
          <summary>
            <div class="row-top">
              <div class="app-title">$safeName $badge</div>
              <div class="app-size">$($app.TotalGB) GB <small>($($app.TotalMB) MB · $($app.Files) 文件)</small></div>
            </div>
            <div class="bar-bg"><div class="bar-fill $hotAttr" style="width:${pct}%"></div></div>
          </summary>
          <ul class="path-list">$($detailLis.ToString())</ul>
        </details>
"@)
    }

    $cacheLis = New-Object System.Text.StringBuilder
    foreach ($c in $data.Caches) {
        $safeP = [System.Net.WebUtility]::HtmlEncode($c.Path)
        $safeN = [System.Net.WebUtility]::HtmlEncode($c.Name)
        $null = $cacheLis.Append("<li><div><strong>$safeN</strong><br><code>$safeP</code></div><span class='cache-mb'>$($c.SizeMB) MB</span></li>")
    }

    $shareLines.Add("工具地址：https://github.com/daguov6-beep/AI-NoPoop")
    $shareTextJson = ($shareLines -join "`n") | ConvertTo-Json

    $html = @"
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>AI-NoPoop v$AppVersion · AI 藏屎地图体检报告</title>
<style>
  :root {
    --bg:#0b1120; --surface:#111a2e; --card:#17223b; --border:#263554;
    --text:#f8fafc; --muted:#94a3b8; --accent:#38bdf8; --danger:#f43f5e; --ok:#22c55e; --code-bg:#090f1d;
  }
  body.light {
    --bg:#f1f5f9; --surface:#ffffff; --card:#ffffff; --border:#cbd5e1;
    --text:#0f172a; --muted:#475569; --accent:#0284c7; --danger:#e11d48; --ok:#16a34a; --code-bg:#f8fafc;
  }
  * { box-sizing:border-box; }
  body { margin:0; padding:28px 16px 48px; background:var(--bg); color:var(--text); font-family:"Segoe UI","PingFang SC","Microsoft YaHei",system-ui,sans-serif; transition:background .2s,color .2s; }
  .wrap { max-width:960px; margin:0 auto; }
  .hero { display:flex; align-items:center; justify-content:space-between; gap:20px; flex-wrap:wrap; background:var(--surface); border:1px solid var(--border); border-radius:20px; padding:22px 24px; margin-bottom:18px; box-shadow:0 10px 30px rgba(0,0,0,.18); }
  .hero-left { display:flex; align-items:center; gap:18px; }
  .hero svg { width:72px; height:72px; flex-shrink:0; }
  .hero h1 { margin:0 0 6px; font-size:23px; letter-spacing:-0.3px; }
  .hero p { margin:0; color:var(--muted); font-size:13px; }
  .hero-actions { display:flex; gap:10px; flex-wrap:wrap; }
  .btn { border:1px solid var(--border); background:var(--card); color:var(--text); padding:9px 14px; border-radius:10px; cursor:pointer; font-size:13px; font-weight:600; transition:all .15s; }
  .btn:hover { border-color:var(--accent); transform:translateY(-1px); }
  .btn.primary { background:linear-gradient(135deg,#0ea5e9,#2563eb); border:none; color:#fff; }
  .stats { display:grid; grid-template-columns:repeat(auto-fit,minmax(200px,1fr)); gap:14px; margin-bottom:20px; }
  .stat { background:var(--surface); border:1px solid var(--border); border-radius:16px; padding:18px 20px; }
  .stat .label { color:var(--muted); font-size:12px; margin-bottom:6px; text-transform:uppercase; letter-spacing:.5px; }
  .stat .val { font-size:28px; font-weight:800; color:var(--accent); }
  .stat .val.hot { color:var(--danger); }
  .stat .val.ok { color:var(--ok); }
  .toolbar { display:flex; gap:10px; flex-wrap:wrap; align-items:center; justify-content:space-between; margin-bottom:16px; }
  .pills { display:flex; gap:8px; flex-wrap:wrap; }
  .pill { padding:7px 14px; border-radius:999px; border:1px solid var(--border); background:var(--surface); color:var(--muted); font-size:13px; font-weight:600; cursor:pointer; }
  .pill.active { background:var(--accent); color:#fff; border-color:var(--accent); }
  .search { padding:8px 14px; border-radius:10px; border:1px solid var(--border); background:var(--surface); color:var(--text); font-size:13px; min-width:220px; outline:none; }
  .app-card { background:var(--card); border:1px solid var(--border); border-radius:14px; padding:14px 18px; margin-bottom:11px; transition:border-color .15s; }
  .app-card:hover { border-color:var(--accent); }
  .app-card summary { cursor:pointer; list-style:none; }
  .app-card summary::-webkit-details-marker { display:none; }
  .row-top { display:flex; justify-content:space-between; align-items:center; gap:12px; flex-wrap:wrap; margin-bottom:10px; }
  .app-title { font-weight:700; font-size:15px; display:flex; align-items:center; gap:8px; flex-wrap:wrap; }
  .app-size { font-weight:700; font-size:15px; }
  .app-size small { font-weight:400; color:var(--muted); }
  .badge { font-size:11px; padding:2px 9px; border-radius:999px; font-weight:600; }
  .badge.hot { background:rgba(244,63,94,.16); color:#fb7185; border:1px solid rgba(244,63,94,.38); }
  .badge.cool { background:rgba(34,197,94,.14); color:#4ade80; border:1px solid rgba(34,197,94,.32); }
  .bar-bg { height:8px; background:var(--code-bg); border-radius:999px; overflow:hidden; }
  .bar-fill { height:100%; background:linear-gradient(90deg,#38bdf8,#6366f1); border-radius:999px; }
  .bar-fill.hot { background:linear-gradient(90deg,#fb923c,#f43f5e); }
  .path-list { margin:12px 0 0; padding:12px 0 0; border-top:1px dashed var(--border); list-style:none; }
  .path-list li { display:flex; justify-content:space-between; gap:12px; padding:5px 0; font-size:12.5px; color:var(--muted); flex-wrap:wrap; }
  .path-list code { background:var(--code-bg); padding:2px 7px; border-radius:6px; color:var(--accent); word-break:break-all; }
  .cache-box { display:none; background:var(--card); border:1px solid var(--border); border-radius:14px; padding:16px 20px; }
  .cache-box.show { display:block; }
  .cache-list { list-style:none; margin:0; padding:0; }
  .cache-list li { display:flex; justify-content:space-between; align-items:center; gap:12px; padding:10px 0; border-bottom:1px dashed var(--border); }
  .cache-list li:last-child { border-bottom:none; }
  .cache-list code { font-size:12px; color:var(--muted); word-break:break-all; }
  .cache-mb { font-weight:800; color:var(--ok); white-space:nowrap; }
  .footer { text-align:center; color:var(--muted); font-size:12px; margin-top:28px; }
</style>
</head>
<body>
<div class="wrap">
  <div class="hero">
    <div class="hero-left">
      $logoSvg
      <div>
        <h1>AI-NoPoop · AI 藏屎地图体检报告</h1>
        <p>Windows 版 v$AppVersion · 扫描时间：$($data.ScannedAt) · 全离线本地生成，绝不上传任何数据</p>
      </div>
    </div>
    <div class="hero-actions">
      <button class="btn" onclick="document.body.classList.toggle('light')">切换深/浅色</button>
      <button class="btn primary" id="copyBtn" onclick="copyShare()">复制脱敏战报（防泄密晒图）</button>
    </div>
  </div>
  <div class="stats">
    <div class="stat"><div class="label">扫出 AI 软件类别</div><div class="val">$($data.Apps.Count) 类</div></div>
    <div class="stat"><div class="label">AI 累计占用空间</div><div class="val">$($data.GrandGB) GB</div></div>
    <div class="stat"><div class="label">48h 活跃写盘内鬼</div><div class="val hot">$($data.HotCount) 类</div></div>
    <div class="stat"><div class="label">绿档可安全释放</div><div class="val ok">$($data.CleanMB) MB</div></div>
  </div>
  <div class="toolbar">
    <div class="pills">
      <button class="pill active" onclick="setTab('all',this)">全部 AI 软件</button>
      <button class="pill" onclick="setTab('hot',this)">48h 活跃写盘</button>
      <button class="pill" onclick="setTab('cache',this)">绿档可清缓存 ($($data.CleanMB) MB)</button>
    </div>
    <input class="search" id="searchBox" placeholder="搜索软件名..." oninput="filterCards()">
  </div>
  <div id="appsWrap">
    $($cardsHtml.ToString())
  </div>
  <div id="cacheWrap" class="cache-box">
    <h3 style="margin:0 0 12px;font-size:15px;">绿档白名单可安全释放纯缓存（绝不碰登录态、对话与代码）</h3>
    <ul class="cache-list">$($cacheLis.ToString())</ul>
  </div>
  <div class="footer">Generated by AI-NoPoop v$AppVersion · 护盘提醒：每 1~2 个月清理一次最护 SSD，请勿天天清空缓存</div>
</div>
<script>
const shareText = $shareTextJson;
let currentTab = 'all';
function setTab(tab, el) {
  currentTab = tab;
  document.querySelectorAll('.pill').forEach(p => p.classList.remove('active'));
  el.classList.add('active');
  document.getElementById('appsWrap').style.display = tab === 'cache' ? 'none' : 'block';
  document.getElementById('cacheWrap').classList.toggle('show', tab === 'cache');
  filterCards();
}
function filterCards() {
  const q = (document.getElementById('searchBox').value || '').toLowerCase();
  document.querySelectorAll('.app-card').forEach(card => {
    const matchQ = card.dataset.name.toLowerCase().includes(q);
    const matchTab = currentTab === 'all' || (currentTab === 'hot' && card.dataset.status === 'hot');
    card.style.display = (matchQ && matchTab) ? 'block' : 'none';
  });
}
function copyShare() {
  navigator.clipboard.writeText(shareText).then(() => {
    const b = document.getElementById('copyBtn');
    b.textContent = '已复制脱敏战报！';
    setTimeout(() => b.textContent = '复制脱敏战报（防泄密晒图）', 2200);
  });
}
</script>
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
if ($Mode -eq "Watch")    { Invoke-SurveillanceCamera -MaxSeconds $WatchSeconds; exit 0 }
if ($Mode -eq "Report")   { Export-HtmlReport; exit 0 }

while ($true) {
    Write-Host "`n================ AI-NoPoop v$AppVersion (AI 禁止拉屎) ================" -ForegroundColor Cyan
    Write-Host "  [1] 扫描 AI 藏屎地图（只读体检 + 48h 偷写抓内鬼）"
    Write-Host "  [2] 一键擦屁股（绿档白名单安全清缓存，确认 Y 才删）"
    Write-Host "  [3] 去别处拉（官方环境变量收口，结构化迁出 C 盘）"
    Write-Host "  [4] 按个监控摄像头（实时蹲守谁在偷写 SSD）"
    Write-Host "  [5] 自动擦屁股（按天数 + 超阈值自动清理开关）"
    Write-Host "  [6] 导出可视化 HTML 体检战报（深浅色/筛选/脱敏晒图）"
    Write-Host "  [0] 退出"
    $choice = Read-Host "请选择功能编号"
    switch ($choice) {
        "1" { Show-Audit }
        "2" { Invoke-GreenClean }
        "3" { Invoke-HubWizard }
        "4" { Invoke-SurveillanceCamera }
        "5" { Invoke-ScheduleManager }
        "6" { Export-HtmlReport }
        "0" { break }
        default { Write-Host "无效输入，请输入 0-6。" -ForegroundColor Red }
    }
}
