<#
.SYNOPSIS
    AI-NoPoop (AI 禁止拉屎) v1.2.0 - Windows 原生暗色桌面图形版 (Zero-Dependency WPF GUI)
.DESCRIPTION
    纯明文零依赖 Windows 原生 WPF 桌面客户端（兼容 Windows 10/11 原生 PowerShell 5.1 与 PowerShell 7+）：
    - 顶部 4 张可视化统计卡片（AI 类别 / 累计占用 / 48h 偷写内鬼 / 绿档可安全释放）
    - 左侧 6 大功能一键触发（藏屎地图 / 一键擦屁股 / 去别处拉 / 实时监控摄像头 / 自动擦屁股 / HTML 战报）
    - 中间 3 大明细标签页，双击任意行可直接用资源管理器打开对应隐藏目录
    - 后台异步线程执行扫描与监控摄像头，界面永不卡死
#>
param(
    [switch]$SelfTest
)

# Ensure STA apartment for WPF
if ([System.Threading.Thread]::CurrentThread.ApartmentState -ne 'STA' -and -not $SelfTest) {
    $exe = if ($PSVersionTable.PSEdition -eq 'Core') { (Get-Command pwsh).Source } else { "powershell.exe" }
    Start-Process -FilePath $exe -ArgumentList "-STA -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit 0
}

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

$AppVersion = "1.2.0"
$ScriptPath = $PSCommandPath
$ScriptDir  = Split-Path -Parent $ScriptPath
$CliScript  = Join-Path $ScriptDir "ai_nopoop.ps1"

#region --- XAML Modern Dark UI Definition ---
[xml]$Xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AI-NoPoop v1.2.0 · AI 禁止拉屎 (Windows 桌面图形版)"
        Width="1120" Height="740" MinWidth="920" MinHeight="620"
        WindowStartupLocation="CenterScreen"
        Background="#0B1120" Foreground="#F8FAFC"
        FontFamily="Segoe UI, Microsoft YaHei UI">

  <Window.Resources>
    <Style x:Key="SideBtn" TargetType="Button">
      <Setter Property="Background" Value="#17223B"/>
      <Setter Property="Foreground" Value="#E2E8F0"/>
      <Setter Property="BorderBrush" Value="#263554"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Padding" Value="14,11"/>
      <Setter Property="Margin" Value="0,0,0,9"/>
      <Setter Property="HorizontalContentAlignment" Value="Left"/>
      <Setter Property="FontSize" Value="13.5"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="10" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#1E3054"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#38BDF8"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="bd" Property="Opacity" Value="0.45"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="PrimaryBtn" TargetType="Button" BasedOn="{StaticResource SideBtn}">
      <Setter Property="Background" Value="#0284C7"/>
      <Setter Property="BorderBrush" Value="#38BDF8"/>
      <Setter Property="Foreground" Value="#FFFFFF"/>
    </Style>

    <Style x:Key="GreenBtn" TargetType="Button" BasedOn="{StaticResource SideBtn}">
      <Setter Property="Background" Value="#15803D"/>
      <Setter Property="BorderBrush" Value="#22C55E"/>
      <Setter Property="Foreground" Value="#FFFFFF"/>
    </Style>

    <Style x:Key="CardBorder" TargetType="Border">
      <Setter Property="Background" Value="#111A2E"/>
      <Setter Property="BorderBrush" Value="#263554"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="14"/>
      <Setter Property="Padding" Value="16,13"/>
    </Style>

    <Style TargetType="DataGrid">
      <Setter Property="Background" Value="#111A2E"/>
      <Setter Property="Foreground" Value="#F8FAFC"/>
      <Setter Property="BorderBrush" Value="#263554"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="RowBackground" Value="#111A2E"/>
      <Setter Property="AlternatingRowBackground" Value="#16213A"/>
      <Setter Property="GridLinesVisibility" Value="Horizontal"/>
      <Setter Property="HorizontalGridLinesBrush" Value="#1E293B"/>
      <Setter Property="HeadersVisibility" Value="Column"/>
      <Setter Property="AutoGenerateColumns" Value="False"/>
      <Setter Property="IsReadOnly" Value="True"/>
      <Setter Property="SelectionMode" Value="Single"/>
      <Setter Property="RowHeight" Value="34"/>
      <Setter Property="FontSize" Value="13"/>
    </Style>

    <Style TargetType="DataGridColumnHeader">
      <Setter Property="Background" Value="#0F172A"/>
      <Setter Property="Foreground" Value="#94A3B8"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Padding" Value="10,9"/>
      <Setter Property="BorderBrush" Value="#263554"/>
      <Setter Property="BorderThickness" Value="0,0,0,1"/>
    </Style>

    <Style TargetType="DataGridCell">
      <Setter Property="Padding" Value="10,6"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="VerticalAlignment" Value="Center"/>
      <Style.Triggers>
        <Trigger Property="IsSelected" Value="True">
          <Setter Property="Background" Value="#1E3A5F"/>
          <Setter Property="Foreground" Value="#FFFFFF"/>
        </Trigger>
      </Style.Triggers>
    </Style>

    <Style TargetType="TabControl">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="BorderThickness" Value="0"/>
    </Style>

    <Style TargetType="TabItem">
      <Setter Property="Foreground" Value="#94A3B8"/>
      <Setter Property="FontSize" Value="13.5"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="14,8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TabItem">
            <Border x:Name="tabBd" Background="#111A2E" BorderBrush="#263554" BorderThickness="1" CornerRadius="10,10,0,0" Margin="0,0,6,0" Padding="{TemplateBinding Padding}">
              <ContentPresenter ContentSource="Header" HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="tabBd" Property="Background" Value="#1D4ED8"/>
                <Setter TargetName="tabBd" Property="BorderBrush" Value="#38BDF8"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid Margin="18">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="138"/>
    </Grid.RowDefinitions>

    <!-- Row 0: Header -->
    <Border Grid.Row="0" Background="#111A2E" BorderBrush="#263554" BorderThickness="1" CornerRadius="16" Padding="18,14" Margin="0,0,0,14">
      <Grid>
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="Auto"/>
          <ColumnDefinition Width="*"/>
          <ColumnDefinition Width="Auto"/>
        </Grid.ColumnDefinitions>

        <!-- Custom Vector Badge Icon -->
        <Viewbox Width="48" Height="48" Margin="0,0,14,0">
          <Canvas Width="100" Height="100">
            <Border Width="100" Height="100" CornerRadius="22" Background="#1E293B" BorderBrush="#334155" BorderThickness="3"/>
            <Path Data="M50,24 C56,24 60,30 56,35 C63,36 68,42 64,48 C72,50 76,58 72,64 C78,67 79,76 71,80 C64,84 36,84 29,80 C21,76 22,67 28,64 C24,58 28,50 36,48 C32,42 37,36 44,35 C44,30 46,24 50,24 Z" Fill="#8B4F24"/>
            <Ellipse Canvas.Left="39" Canvas.Top="52" Width="8" Height="8" Fill="#FFFFFF"/>
            <Ellipse Canvas.Left="53" Canvas.Top="52" Width="8" Height="8" Fill="#FFFFFF"/>
            <Ellipse Canvas.Left="41" Canvas.Top="54" Width="4" Height="4" Fill="#0F172A"/>
            <Ellipse Canvas.Left="55" Canvas.Top="54" Width="4" Height="4" Fill="#0F172A"/>
            <Ellipse Canvas.Left="12" Canvas.Top="12" Width="76" Height="76" Stroke="#EF4444" StrokeThickness="8"/>
            <Line X1="24" Y1="24" X2="76" Y2="76" Stroke="#EF4444" StrokeThickness="8" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
          </Canvas>
        </Viewbox>

        <StackPanel Grid.Column="1" VerticalAlignment="Center">
          <TextBlock Text="AI-NoPoop · AI 禁止拉屎 (v1.2.0)" FontSize="20" FontWeight="Bold" Foreground="#F8FAFC"/>
          <TextBlock Text="一眼看清 30+ 款 AI 软件藏在哪 · 安全擦屁股 · 官方环境变量去别处拉 · 实时监控 SSD 写盘" FontSize="12.5" Foreground="#94A3B8" Margin="0,3,0,0"/>
        </StackPanel>

        <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center">
          <Border Background="#090F1D" BorderBrush="#263554" BorderThickness="1" CornerRadius="10" Padding="12,7" Margin="0,0,8,0">
            <TextBlock x:Name="TxtStatusBadge" Text="状态：正在自动体检..." FontSize="12.5" Foreground="#38BDF8" FontWeight="SemiBold"/>
          </Border>
          <Button x:Name="BtnHelp" Content="? 新手怎么用" Style="{StaticResource SideBtn}" Margin="0,0,8,0" Padding="12,7" FontSize="12.5"/>
          <Button x:Name="BtnGitHub" Content="GitHub 主页" Style="{StaticResource SideBtn}" Margin="0" Padding="12,7" FontSize="12.5"/>
        </StackPanel>
      </Grid>
    </Border>

    <!-- Row 1: Beginner-Friendly Smart Advice Banner + 4 KPI Stat Cards -->
    <StackPanel Grid.Row="1" Margin="0,0,0,14">
      <Border x:Name="BannerGuide" Background="#0F2942" BorderBrush="#0284C7" BorderThickness="1" CornerRadius="12" Padding="14,10" Margin="0,0,0,12">
        <TextBlock x:Name="TxtGuideBanner" Text="欢迎使用！程序已自动开始帮你扫描电脑里的 AI 软件，请稍等几秒，扫完后会直接用大白话告诉你下一步该点哪个按钮..." FontSize="13" Foreground="#E0F2FE" FontWeight="SemiBold" TextWrapping="Wrap"/>
      </Border>
      <UniformGrid Columns="4">
        <Border Style="{StaticResource CardBorder}" Margin="0,0,10,0">
          <StackPanel>
            <TextBlock Text="电脑里装了多少 AI 软件" FontSize="12" Foreground="#94A3B8"/>
            <TextBlock x:Name="KpiApps" Text="-- 类" FontSize="26" FontWeight="ExtraBold" Foreground="#38BDF8" Margin="0,4,0,0"/>
          </StackPanel>
        </Border>
        <Border Style="{StaticResource CardBorder}" Margin="0,0,10,0">
          <StackPanel>
            <TextBlock Text="AI 软件一共占了多少硬盘" FontSize="12" Foreground="#94A3B8"/>
            <TextBlock x:Name="KpiTotalGB" Text="-- GB" FontSize="26" FontWeight="ExtraBold" Foreground="#F8FAFC" Margin="0,4,0,0"/>
          </StackPanel>
        </Border>
        <Border Style="{StaticResource CardBorder}" Margin="0,0,10,0">
          <StackPanel>
            <TextBlock Text="这两天在后台偷写硬盘的" FontSize="12" Foreground="#94A3B8"/>
            <TextBlock x:Name="KpiHot" Text="-- 类" FontSize="26" FontWeight="ExtraBold" Foreground="#FB7185" Margin="0,4,0,0"/>
          </StackPanel>
        </Border>
        <Border Style="{StaticResource CardBorder}">
          <StackPanel>
            <TextBlock Text="现在就能放心删掉的垃圾" FontSize="12" Foreground="#94A3B8"/>
            <TextBlock x:Name="KpiCleanMB" Text="-- MB" FontSize="26" FontWeight="ExtraBold" Foreground="#4ADE80" Margin="0,4,0,0"/>
          </StackPanel>
        </Border>
      </UniformGrid>
    </StackPanel>

    <!-- Row 2: Sidebar + Data Tabs -->
    <Grid Grid.Row="2" Margin="0,0,0,12">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="262"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <!-- Left Action Sidebar (Plain-language two-line buttons) -->
      <Border Grid.Column="0" Background="#111A2E" BorderBrush="#263554" BorderThickness="1" CornerRadius="14" Padding="14" Margin="0,0,14,0">
        <DockPanel>
          <StackPanel DockPanel.Dock="Top">
            <TextBlock Text="小白跟着按顺序点就行" FontSize="12" Foreground="#38BDF8" FontWeight="Bold" Margin="2,0,0,10"/>
            <Button x:Name="BtnScan" Style="{StaticResource PrimaryBtn}" Padding="12,9">
              <StackPanel>
                <TextBlock Text="第一步：重新全面体检" FontSize="13.5" FontWeight="Bold"/>
                <TextBlock Text="查清 30+ 款 AI 软件到底把文件藏在哪" FontSize="11" Foreground="#DBEAFE" Margin="0,2,0,0"/>
              </StackPanel>
            </Button>
            <Button x:Name="BtnClean" Style="{StaticResource GreenBtn}" Padding="12,9">
              <StackPanel>
                <TextBlock Text="第二步：一键安全清理垃圾" FontSize="13.5" FontWeight="Bold"/>
                <TextBlock Text="只删纯缓存和日志，绝不丢账号和聊天记录" FontSize="11" Foreground="#DCFCE7" Margin="0,2,0,0"/>
              </StackPanel>
            </Button>
            <Button x:Name="BtnHub" Style="{StaticResource SideBtn}" Padding="12,9">
              <StackPanel>
                <TextBlock Text="第三步：把大文件搬出 C 盘" FontSize="13.5" FontWeight="Bold"/>
                <TextBlock Text="选个 D 盘目录，让模型/缓存去别处拉" FontSize="11" Foreground="#94A3B8" Margin="0,2,0,0"/>
              </StackPanel>
            </Button>
            <Button x:Name="BtnWatch" Style="{StaticResource SideBtn}" Padding="12,9">
              <StackPanel>
                <TextBlock x:Name="TxtWatchTitle" Text="实时监控摄像头（抓偷写）" FontSize="13.5" FontWeight="Bold"/>
                <TextBlock Text="打开就能实时看哪个软件正在疯狂写盘" FontSize="11" Foreground="#94A3B8" Margin="0,2,0,0"/>
              </StackPanel>
            </Button>
            <Button x:Name="BtnSchedule" Style="{StaticResource SideBtn}" Padding="12,9">
              <StackPanel>
                <TextBlock Text="省心自动擦屁股（可选）" FontSize="13.5" FontWeight="Bold"/>
                <TextBlock Text="每 30 天且垃圾超 2GB 才自动清，不伤盘" FontSize="11" Foreground="#94A3B8" Margin="0,2,0,0"/>
              </StackPanel>
            </Button>
            <Button x:Name="BtnHtmlReport" Style="{StaticResource SideBtn}" Padding="12,9" Margin="0">
              <StackPanel>
                <TextBlock Text="生成漂亮网页战报（可晒图）" FontSize="13.5" FontWeight="Bold"/>
                <TextBlock Text="自动打码防泄密，发小红书/朋友圈专用" FontSize="11" Foreground="#94A3B8" Margin="0,2,0,0"/>
              </StackPanel>
            </Button>
          </StackPanel>

          <Border DockPanel.Dock="Bottom" VerticalAlignment="Bottom" Background="#090F1D" BorderBrush="#1E293B" BorderThickness="1" CornerRadius="10" Padding="10">
            <TextBlock TextWrapping="Wrap" FontSize="11.5" Foreground="#94A3B8">
              <Run Text="防误删保障：" Foreground="#4ADE80" FontWeight="Bold"/>
              <Run Text="开源纯明文 (GPLv3)，绝不碰登录态、聊天记录与代码。双击右侧任意一行可直接打开对应文件夹！"/>
            </TextBlock>
          </Border>
        </DockPanel>
      </Border>

      <!-- Right Main Tabbed DataGrids -->
      <TabControl Grid.Column="1" x:Name="MainTabs">
        <TabItem Header="AI 藏屎地图（双击打开目录）">
          <DataGrid x:Name="GridApps" Margin="0,4,0,0">
            <DataGrid.Columns>
              <DataGridTextColumn Header="AI 软件类别" Binding="{Binding Software}" Width="210"/>
              <DataGridTextColumn Header="占用 (GB)" Binding="{Binding TotalGB}" Width="88"/>
              <DataGridTextColumn Header="文件数" Binding="{Binding Files}" Width="82"/>
              <DataGridTextColumn Header="48h写入(MB)" Binding="{Binding Mod48MB}" Width="100"/>
              <DataGridTextColumn Header="写盘状态" Binding="{Binding SneakyTag}" Width="105"/>
              <DataGridTextColumn Header="主要隐藏路径（双击打开）" Binding="{Binding MainPath}" Width="*"/>
            </DataGrid.Columns>
          </DataGrid>
        </TabItem>

        <TabItem Header="绿档可清缓存明细">
          <DataGrid x:Name="GridCaches" Margin="0,4,0,0">
            <DataGrid.Columns>
              <DataGridTextColumn Header="缓存项目（纯缓存/日志）" Binding="{Binding Name}" Width="200"/>
              <DataGridTextColumn Header="大小 (MB)" Binding="{Binding SizeMB}" Width="95"/>
              <DataGridTextColumn Header="文件数" Binding="{Binding Files}" Width="85"/>
              <DataGridTextColumn Header="完整路径（双击打开）" Binding="{Binding Path}" Width="*"/>
            </DataGrid.Columns>
          </DataGrid>
        </TabItem>

        <TabItem Header="去别处拉 · 环境变量状态">
          <DataGrid x:Name="GridHub" Margin="0,4,0,0">
            <DataGrid.Columns>
              <DataGridTextColumn Header="官方环境变量" Binding="{Binding EnvVar}" Width="210"/>
              <DataGridTextColumn Header="当前收口路径" Binding="{Binding Target}" Width="*"/>
              <DataGridTextColumn Header="状态" Binding="{Binding Status}" Width="90"/>
              <DataGridTextColumn Header="当前占用(MB)" Binding="{Binding SizeMB}" Width="110"/>
            </DataGrid.Columns>
          </DataGrid>
        </TabItem>
      </TabControl>
    </Grid>

    <!-- Row 3: Live Output & Camera Log Box -->
    <Border Grid.Row="3" Background="#090F1D" BorderBrush="#263554" BorderThickness="1" CornerRadius="12" Padding="12">
      <DockPanel>
        <Grid DockPanel.Dock="Top" Margin="0,0,0,6">
          <TextBlock Text="实时运行日志 &amp; 监控摄像头画面" FontSize="12" Foreground="#64748B" FontWeight="Bold"/>
          <TextBlock x:Name="TxtDiskSpeed" Text="物理 SSD 实时写入：待开启监控" HorizontalAlignment="Right" FontSize="12" Foreground="#38BDF8" FontWeight="SemiBold"/>
        </Grid>
        <TextBox x:Name="TxtLog" Background="Transparent" Foreground="#CBD5E1" BorderThickness="0"
                 IsReadOnly="True" VerticalScrollBarVisibility="Auto" TextWrapping="Wrap"
                 FontFamily="Consolas, Microsoft YaHei UI" FontSize="12"/>
      </DockPanel>
    </Border>
  </Grid>
</Window>
"@
#endregion

$Reader = New-Object System.Xml.XmlNodeReader $Xaml
$Window = [Windows.Markup.XamlReader]::Load($Reader)

if ($SelfTest) {
    Write-Output "WPF_XAML_LOAD_OK"
    $Window.Close()
    exit 0
}

# Bind controls
$TxtStatusBadge = $Window.FindName("TxtStatusBadge")
$TxtGuideBanner = $Window.FindName("TxtGuideBanner")
$TxtWatchTitle  = $Window.FindName("TxtWatchTitle")
$KpiApps        = $Window.FindName("KpiApps")
$KpiTotalGB     = $Window.FindName("KpiTotalGB")
$KpiHot         = $Window.FindName("KpiHot")
$KpiCleanMB     = $Window.FindName("KpiCleanMB")
$BtnHelp        = $Window.FindName("BtnHelp")
$BtnGitHub      = $Window.FindName("BtnGitHub")
$BtnScan        = $Window.FindName("BtnScan")
$BtnClean       = $Window.FindName("BtnClean")
$BtnHub         = $Window.FindName("BtnHub")
$BtnWatch       = $Window.FindName("BtnWatch")
$BtnSchedule    = $Window.FindName("BtnSchedule")
$BtnHtmlReport  = $Window.FindName("BtnHtmlReport")
$GridApps       = $Window.FindName("GridApps")
$GridCaches     = $Window.FindName("GridCaches")
$GridHub        = $Window.FindName("GridHub")
$MainTabs       = $Window.FindName("MainTabs")
$TxtLog         = $Window.FindName("TxtLog")
$TxtDiskSpeed   = $Window.FindName("TxtDiskSpeed")

$script:LastAuditData = $null
$script:WatchRunning  = $false
$script:WatchPS       = $null
$script:WatchHandle   = $null
$script:WatchTimer    = $null

function Add-UiLog([string]$Msg) {
    $ts = (Get-Date).ToString("HH:mm:ss")
    $Window.Dispatcher.Invoke([action]{
        $TxtLog.AppendText("[$ts] $Msg`r`n")
        $TxtLog.ScrollToEnd()
    })
}

function Set-UiStatus([string]$Text, [string]$ColorHex = "#38BDF8") {
    $Window.Dispatcher.Invoke([action]{
        $TxtStatusBadge.Text = "状态：$Text"
        $TxtStatusBadge.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFromString($ColorHex)
    })
}

# Refresh official env var Hub tab (fast, runs directly)
function Refresh-HubGrid {
    $vars = @("OLLAMA_MODELS", "HF_HOME", "PIP_CACHE_DIR", "UV_CACHE_DIR", "NPM_CONFIG_CACHE", "PLAYWRIGHT_BROWSERS_PATH")
    $rows = foreach ($v in $vars) {
        $val = [Environment]::GetEnvironmentVariable($v, "User")
        $exists = if ($val) { Test-Path $val } else { $false }
        $sz = 0.0
        if ($exists) {
            $sum = (Get-ChildItem -Path $val -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
            if ($sum) { $sz = [math]::Round($sum / 1MB, 1) }
        }
        [PSCustomObject]@{
            EnvVar = $v
            Target = if ($val) { $val } else { "(未设置，默认落 C 盘)" }
            Status = if ($val -and $exists) { "已收口" } elseif ($val) { "目录待建" } else { "默认" }
            SizeMB = $sz
        }
    }
    $GridHub.ItemsSource = @($rows)
}

# Background Runspace scan so GUI never freezes
function Start-BackgroundScan {
    $BtnScan.IsEnabled  = $false
    $BtnClean.IsEnabled = $false
    Set-UiStatus "正在后台扫描 30+ 款 AI 目录..." "#FBBF24"
    Add-UiLog "开始后台全盘扫描 AI 软件目录与 48h 写盘状态..."

    $rs = [RunspaceFactory]::CreateRunspace()
    $rs.Open()
    $ps = [PowerShell]::Create()
    $ps.Runspace = $rs

    $scanCode = {
        param($UserHome, $LocalApp, $RoamApp)
        $Cutoff48h = (Get-Date).AddHours(-48)

        function Test-SafeClean([string]$TargetPath) {
            if ([string]::IsNullOrWhiteSpace($TargetPath)) { return $false }
            $norm = $TargetPath.TrimEnd('\').ToLowerInvariant()
            if ($norm -match '^[a-z]:$') { return $false }
            $segs = ($norm -split '\\') | Where-Object { $_ -ne '' }
            if ($segs.Count -lt 3) { return $false }
            $forb = @($UserHome.TrimEnd('\').ToLowerInvariant(), $LocalApp.TrimEnd('\').ToLowerInvariant(), $RoamApp.TrimEnd('\').ToLowerInvariant(), "c:\windows", "c:\program files", "c:\program files (x86)", "c:\users")
            return ($forb -notcontains $norm)
        }
        function Find-Pkgs([string[]]$Pats) {
            $r = Join-Path $LocalApp "Packages"
            if (-not (Test-Path $r)) { return @() }
            $f = @()
            foreach ($p in $Pats) { Get-ChildItem $r -Directory -Filter $p -ErrorAction SilentlyContinue | ForEach-Object { $f += $_.FullName } }
            return $f
        }
        function Find-Drives([string[]]$Names) {
            $f = @()
            Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^[D-Z]$' -and $_.Used -gt 0 } | ForEach-Object {
                foreach ($n in $Names) { $c = Join-Path $_.Root $n; if (Test-Path $c) { $f += $c } }
            }
            return $f
        }
        function Stat-Dir([string]$P) {
            if (-not $P -or -not (Test-Path $P)) { return @{ Exists=$false; Bytes=0L; Files=0; M48B=0L; M48F=0 } }
            $files = Get-ChildItem -Path $P -Recurse -File -Force -ErrorAction SilentlyContinue
            $b = 0L; $m = 0L; $mc = 0
            foreach ($fi in $files) {
                $b += $fi.Length
                if ($fi.LastWriteTime -ge $Cutoff48h) { $m += $fi.Length; $mc++ }
            }
            return @{ Exists=$true; Bytes=$b; Files=$files.Count; M48B=$m; M48F=$mc }
        }

        $ollamaEnv = [Environment]::GetEnvironmentVariable("OLLAMA_MODELS", "User")
        $hfEnv     = [Environment]::GetEnvironmentVariable("HF_HOME", "User")
        $pwEnv     = [Environment]::GetEnvironmentVariable("PLAYWRIGHT_BROWSERS_PATH", "User")

        $ledger = [ordered]@{
            "Antigravity (反重力)" = @("$UserHome\.gemini", "$LocalApp\Programs\antigravity", "$RoamApp\Antigravity", "$LocalApp\antigravity-updater", "$LocalApp\agy")
            "Cursor"               = @("$UserHome\.cursor", "$LocalApp\Programs\cursor", "$RoamApp\Cursor", "$LocalApp\cursor-updater")
            "Windsurf"             = @("$UserHome\.codeium", "$LocalApp\Programs\Windsurf", "$RoamApp\Windsurf")
            "Trae"                 = @("$UserHome\.trae", "$LocalApp\Programs\Trae", "$RoamApp\Trae")
            "VS Code & Copilot"    = @("$UserHome\.vscode", "$RoamApp\Code", "$UserHome\.aitk")
            "OpenAI ChatGPT/Codex" = @("$UserHome\.codex", "$LocalApp\OpenAI", "$RoamApp\OpenAI") + (Find-Pkgs @("OpenAI.ChatGPT*", "OpenAI.Codex*"))
            "Claude Desktop/Code"  = @("$UserHome\.claude", "$UserHome\.claude-web-profile", "$RoamApp\Claude", "$LocalApp\AnthropicClaude") + (Find-Pkgs @("Claude*"))
            "Google 助手 & Gemini" = @("$LocalApp\Google\Google", "$LocalApp\Google\Gemini", "$RoamApp\gemini")
            "WorkBuddy / CodeBuddy"= @("$UserHome\.workbuddy", "$UserHome\WorkBuddy", "$LocalApp\WorkBuddy", "$LocalApp\WorkBuddyExtension", "$UserHome\.codebuddy") + (Find-Drives @("workbuddy", "work Buddy", "WorkBuddyData"))
            "Ollama 本地大模型"    = (@("$UserHome\.ollama", "$LocalApp\Ollama") + $(if ($ollamaEnv) { @($ollamaEnv) } else { @() }) + (Find-Drives @("ollama", "ollama model", "OllamaModels")))
            "LM Studio / Jan"      = @("$UserHome\.lmstudio", "$UserHome\.cache\lm-studio", "$RoamApp\LM Studio", "$UserHome\jan", "$RoamApp\anythingllm-desktop")
            "HuggingFace / Torch"  = (@("$UserHome\.cache\huggingface", "$UserHome\.cache\torch") + $(if ($hfEnv) { @($hfEnv) } else { @() }))
            "Cherry Studio/Chatbox"= @("$RoamApp\CherryStudio", "$RoamApp\xyz.chatboxapp.app")
            "豆包 (Doubao)"        = @("$LocalApp\Doubao", "$RoamApp\Doubao")
            "Kimi / Qwen / DeepSeek" = @("$UserHome\.kimi-work", "$RoamApp\Kimi", "$RoamApp\Qwen", "$UserHome\.dsh", "$RoamApp\@deepseek-ai") + (Find-Drives @("deepharness"))
            "腾讯 ima / OpenFilm"  = @("$LocalApp\ima.copilot", "$RoamApp\OpenFilm", "$UserHome\.openfilm") + (Find-Drives @("ima.copilot", "openfilm"))
            "Playwright 浏览器内核"= (@("$LocalApp\ms-playwright") + $(if ($pwEnv) { @($pwEnv) } else { @() }))
            "其他 AI 辅助"         = @("$UserHome\.speechify", "$UserHome\.continue", "$UserHome\.aider", "$UserHome\.agents")
        }

        $apps = @(); $grandBytes = 0L; $hotCount = 0
        foreach ($app in $ledger.Keys) {
            $seen = @{}; $ab = 0L; $af = 0; $am = 0L; $amf = 0; $biggestPath = ""; $biggestB = -1L
            foreach ($p in $ledger[$app]) {
                if (-not $p) { continue }
                $n = $p.TrimEnd('\').ToLowerInvariant()
                if ($seen.ContainsKey($n)) { continue }
                $seen[$n] = $true
                $st = Stat-Dir $p
                if ($st.Exists -and ($st.Bytes -gt 0 -or $st.Files -gt 0)) {
                    $ab += $st.Bytes; $af += $st.Files; $am += $st.M48B; $amf += $st.M48F
                    if ($st.Bytes -gt $biggestB) { $biggestB = $st.Bytes; $biggestPath = $p }
                }
            }
            if ($ab -gt 0 -or $af -gt 0) {
                $grandBytes += $ab
                $isHot = ($am -ge 20MB -or $amf -ge 50)
                if ($isHot) { $hotCount++ }
                $apps += [PSCustomObject]@{
                    Software  = $app
                    TotalGB   = [math]::Round($ab / 1GB, 2)
                    TotalMB   = [math]::Round($ab / 1MB, 1)
                    Files     = $af
                    Mod48MB   = [math]::Round($am / 1MB, 1)
                    SneakyTag = if ($isHot) { "48h 活跃写盘" } else { "静态/低频" }
                    MainPath  = $biggestPath
                }
            }
        }

        $pipC = [Environment]::GetEnvironmentVariable("PIP_CACHE_DIR", "User")
        $uvC  = [Environment]::GetEnvironmentVariable("UV_CACHE_DIR", "User")
        $npmC = [Environment]::GetEnvironmentVariable("NPM_CONFIG_CACHE", "User")
        $cList = @(
            @{ Name="Chrome 网页缓存";         Path="$LocalApp\Google\Chrome\User Data\Default\Cache" },
            @{ Name="Chrome JS 缓存";          Path="$LocalApp\Google\Chrome\User Data\Default\Code Cache" },
            @{ Name="Edge 网页缓存";           Path="$LocalApp\Microsoft\Edge\User Data\Default\Cache" },
            @{ Name="Antigravity 网页缓存";    Path="$RoamApp\Antigravity\Cache" },
            @{ Name="Antigravity JS 缓存";     Path="$RoamApp\Antigravity\Code Cache" },
            @{ Name="Cursor 网页缓存";         Path="$RoamApp\Cursor\Cache" },
            @{ Name="VS Code 网页缓存";        Path="$RoamApp\Code\Cache" },
            @{ Name="VS Code CachedData";      Path="$RoamApp\Code\CachedData" },
            @{ Name="Claude 网页缓存";         Path="$RoamApp\Claude\Cache" },
            @{ Name="Gemini 桌面端网页缓存";   Path="$RoamApp\gemini\Cache" },
            @{ Name="Gemini 桌面端 JS 缓存";   Path="$RoamApp\gemini\Code Cache" },
            @{ Name="WorkBuddy 日志/追踪";     Path="$UserHome\.workbuddy\logs" },
            @{ Name="WorkBuddy 追踪 (traces)"; Path="$UserHome\.workbuddy\traces" },
            @{ Name="WorkBuddy 纯缓存";        Path="$UserHome\.workbuddy\cache" },
            @{ Name="pip 默认缓存";            Path="$LocalApp\pip\cache" },
            @{ Name="uv 默认缓存";             Path="$LocalApp\uv\cache" },
            @{ Name="npm 默认缓存";            Path="$LocalApp\npm-cache" },
            @{ Name="Windows 临时目录";        Path="$LocalApp\Temp" }
        )
        if ($pipC) { $cList += @{ Name="自定义 pip 缓存"; Path=$pipC } }
        if ($uvC)  { $cList += @{ Name="自定义 uv 缓存";  Path=$uvC } }
        if ($npmC) { $cList += @{ Name="自定义 npm 缓存"; Path=$npmC } }

        $caches = @(); $cleanBytes = 0L; $seenC = @{}
        foreach ($c in $cList) {
            if (-not (Test-SafeClean $c.Path)) { continue }
            $nc = $c.Path.TrimEnd('\').ToLowerInvariant()
            if ($seenC.ContainsKey($nc)) { continue }
            $seenC[$nc] = $true
            $st = Stat-Dir $c.Path
            if ($st.Exists -and $st.Bytes -gt 0) {
                $cleanBytes += $st.Bytes
                $caches += [PSCustomObject]@{ Name=$c.Name; SizeMB=[math]::Round($st.Bytes/1MB,1); Files=$st.Files; Path=$c.Path }
            }
        }

        return @{
            Apps     = @($apps | Sort-Object TotalMB -Descending)
            Caches   = @($caches | Sort-Object SizeMB -Descending)
            GrandGB  = [math]::Round($grandBytes / 1GB, 2)
            HotCount = $hotCount
            CleanMB  = [math]::Round($cleanBytes / 1MB, 1)
        }
    }

    $null = $ps.AddScript($scanCode).AddArgument($env:USERPROFILE).AddArgument($env:LOCALAPPDATA).AddArgument($env:APPDATA)
    $handle = $ps.BeginInvoke()

    $poll = New-Object System.Windows.Threading.DispatcherTimer
    $poll.Interval = [TimeSpan]::FromMilliseconds(250)
    $poll.Add_Tick({
        if ($handle.IsCompleted) {
            $poll.Stop()
            try {
                $res = $ps.EndInvoke($handle) | Select-Object -Last 1
                $script:LastAuditData = $res
                $KpiApps.Text    = "$($res.Apps.Count) 类"
                $KpiTotalGB.Text = "$($res.GrandGB) GB"
                $KpiHot.Text     = "$($res.HotCount) 类"
                $KpiCleanMB.Text = "$($res.CleanMB) MB"
                $GridApps.ItemsSource   = $res.Apps
                $GridCaches.ItemsSource = $res.Caches
                Refresh-HubGrid
                Set-UiStatus "体检完成" "#4ADE80"
                if ($res.CleanMB -ge 200) {
                    $TxtGuideBanner.Text = "体检完成！共发现 $($res.Apps.Count) 类 AI 软件占了 $($res.GrandGB) GB，其中有 $($res.CleanMB) MB 纯垃圾缓存可以立刻放心删掉 -> 直接点左侧绿色按钮「第二步：一键安全清理垃圾」即可！"
                } else {
                    $TxtGuideBanner.Text = "体检完成！你的电脑很干净（可清垃圾仅 $($res.CleanMB) MB，暂时不用清，护盘省寿命）。想看谁藏在哪直接双击下面列表就能打开文件夹！"
                }
                Add-UiLog ("扫描完成：共发现 {0} 类 AI 软件（累计 {1} GB，其中 {2} 类近 48h 活跃写盘），绿档可安全释放 {3} MB。" -f $res.Apps.Count, $res.GrandGB, $res.HotCount, $res.CleanMB)
            } catch {
                Set-UiStatus "扫描异常" "#FB7185"
                Add-UiLog "扫描出错：$($_.Exception.Message)"
            } finally {
                $ps.Dispose(); $rs.Dispose()
                $BtnScan.IsEnabled  = $true
                $BtnClean.IsEnabled = $true
            }
        }
    }.GetNewClosure())
    $poll.Start()
}

# Double-click on DataGrid row -> open folder in File Explorer
$GridApps.Add_MouseDoubleClick({
    $sel = $GridApps.SelectedItem
    if ($sel -and $sel.MainPath -and (Test-Path $sel.MainPath)) {
        Start-Process explorer.exe "`"$($sel.MainPath)`""
        Add-UiLog "已在资源管理器打开：$($sel.MainPath)"
    }
})
$GridCaches.Add_MouseDoubleClick({
    $sel = $GridCaches.SelectedItem
    if ($sel -and $sel.Path -and (Test-Path $sel.Path)) {
        Start-Process explorer.exe "`"$($sel.Path)`""
        Add-UiLog "已在资源管理器打开：$($sel.Path)"
    }
})

# Button 1: Scan
$BtnScan.Add_Click({ Start-BackgroundScan })

# Button 2: Safe One-Click Wipe
$BtnClean.Add_Click({
    if (-not $script:LastAuditData -or $script:LastAuditData.Caches.Count -eq 0) {
        [System.Windows.MessageBox]::Show("当前没有需要清理的绿档纯缓存（或请先点击「一键扫描」）。", "AI-NoPoop 提示", "OK", "Information") | Out-Null
        return
    }
    $mb = $script:LastAuditData.CleanMB
    $msg = "即将安全清理绿档纯缓存，预计最多释放 $mb MB。`n`n" +
           "✅ 只清理：网页 Cache / JS 缓存 / 运行日志 / pip·uv·npm 缓存 / Temp`n" +
           "🔒 绝不触碰：账号登录态、聊天记录、本地大模型与你的代码项目！`n" +
           "💡 护盘提示：建议每 1~2 个月清一次，不要天天清。`n`n确认开始「一键擦屁股」吗？"
    $ans = [System.Windows.MessageBox]::Show($msg, "确认一键擦屁股", "YesNo", "Question")
    if ($ans -ne "Yes") { return }

    Set-UiStatus "正在安全清理绿档缓存..." "#4ADE80"
    $freedBytes = 0L
    $cBefore = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
    foreach ($item in $script:LastAuditData.Caches) {
        if (-not (Test-Path $item.Path)) { continue }
        $b = (Get-ChildItem $item.Path -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
        if (-not $b) { $b = 0L }
        Get-ChildItem $item.Path -Force -ErrorAction SilentlyContinue | ForEach-Object {
            Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
        }
        $a = (Get-ChildItem $item.Path -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
        if (-not $a) { $a = 0L }
        $freedBytes += [math]::Max(0L, $b - $a)
    }
    $cAfter = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
    $freedMB = [math]::Round($freedBytes / 1MB, 1)
    Add-UiLog "一键擦屁股完成！共释放 $freedMB MB（C 盘可用空间：$cBefore GB -> $cAfter GB）"
    [System.Windows.MessageBox]::Show("一键擦屁股完成！`n共释放：$freedMB MB`nC 盘可用空间：$cBefore GB -> $cAfter GB", "清理完成", "OK", "Information") | Out-Null
    Start-BackgroundScan
})

# Button 3: Go Poop Elsewhere (Visual Folder Picker + Auto Backup)
$BtnHub.Add_Click({
    $MainTabs.SelectedIndex = 2
    $fbd = New-Object System.Windows.Forms.FolderBrowserDialog
    $fbd.Description = "请选择一个数据盘根目录作为统一的 AI_Hub 收口文件夹（例如 D:\AI_Hub）"
    $fbd.ShowNewFolderButton = $true
    if ($fbd.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }

    $hubRoot = $fbd.SelectedPath.TrimEnd('\')
    if (-not $hubRoot.EndsWith("AI_Hub")) { $hubRoot = Join-Path $hubRoot "AI_Hub" }

    $confirm = [System.Windows.MessageBox]::Show("将自动备份当前环境变量，并把以下官方环境变量统一收口到：`n$hubRoot`n`n• HF_HOME / OLLAMA_MODELS (若未设置)`n• PIP_CACHE_DIR / UV_CACHE_DIR / NPM_CONFIG_CACHE`n• PLAYWRIGHT_BROWSERS_PATH`n`n确认应用吗？", "确认「去别处拉」收口", "YesNo", "Question")
    if ($confirm -ne "Yes") { return }

    $bakDir = Join-Path $ScriptDir "local_backups"
    New-Item -ItemType Directory -Path $bakDir -Force | Out-Null
    $curEnv = [Environment]::GetEnvironmentVariables("User")
    $dict = @{}
    foreach ($k in $curEnv.Keys) { $dict[$k] = $curEnv[$k] }
    $bakFile = Join-Path $bakDir ("User_Env_backup_" + (Get-Date).ToString("yyyyMMdd_HHmmss") + ".json")
    $dict | ConvertTo-Json -Depth 4 | Set-Content -Path $bakFile -Encoding UTF8

    $existingOllama = [Environment]::GetEnvironmentVariable("OLLAMA_MODELS", "User")
    $map = [ordered]@{
        "OLLAMA_MODELS"            = if ($existingOllama) { $existingOllama } else { "$hubRoot\Models\ollama" }
        "HF_HOME"                  = "$hubRoot\Models\huggingface"
        "PIP_CACHE_DIR"            = "$hubRoot\Caches\pip"
        "UV_CACHE_DIR"             = "$hubRoot\Caches\uv"
        "NPM_CONFIG_CACHE"         = "$hubRoot\Caches\npm"
        "PLAYWRIGHT_BROWSERS_PATH" = "$hubRoot\Caches\ms-playwright"
    }
    foreach ($kv in $map.GetEnumerator()) {
        New-Item -ItemType Directory -Path $kv.Value -Force | Out-Null
        [Environment]::SetEnvironmentVariable($kv.Key, $kv.Value, "User")
    }
    Refresh-HubGrid
    Add-UiLog "去别处拉设置完成！原环境变量已备份至 $bakFile，重启终端/软件生效。"
    [System.Windows.MessageBox]::Show("收口成功！`n所有官方开发/模型环境变量已指向：$hubRoot`n原环境变量已自动备份在 local_backups 目录。", "去别处拉已完成", "OK", "Information") | Out-Null
})

# Button 4: Toggle Live Surveillance Camera (Non-blocking DispatcherTimer + physical SSD rate)
$script:CamPrevBytes = $null
$script:CamLastMark  = $null
$BtnWatch.Add_Click({
    if ($script:WatchRunning) {
        $script:WatchRunning = $false
        if ($script:WatchTimer) { $script:WatchTimer.Stop() }
        $TxtWatchTitle.Text = "实时监控摄像头（抓偷写）"
        $BtnWatch.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFromString("#17223B")
        $TxtDiskSpeed.Text = "物理 SSD 实时写入：已停止监控"
        Set-UiStatus "监控已停止" "#38BDF8"
        Add-UiLog "监控摄像头已关闭。"
        return
    }

    $script:WatchRunning = $true
    $TxtWatchTitle.Text = "⏹ 点击停止监控摄像头"
    $BtnWatch.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFromString("#BE123C")
    Set-UiStatus "实时监控摄像头运行中..." "#FB7185"
    Add-UiLog "📹 监控摄像头已开启（每 5 秒抓包全机物理 SSD 真实写入 + AI 偷写目录）..."

    $script:CamLastMark = Get-Date
    $script:CamPrevBytes = $null
    try {
        $d0 = Get-CimInstance Win32_PerfRawData_PerfDisk_PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq "_Total" }
        if ($d0) { $script:CamPrevBytes = [double]$d0.DiskWriteBytesPersec }
    } catch {}

    $script:WatchTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:WatchTimer.Interval = [TimeSpan]::FromSeconds(5)
    $script:WatchTimer.Add_Tick({
        if (-not $script:WatchRunning) { return }
        $now = Get-Date
        $mbpsText = "N/A"
        try {
            $d1 = Get-CimInstance Win32_PerfRawData_PerfDisk_PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq "_Total" }
            if ($d1 -and $null -ne $script:CamPrevBytes) {
                $cur = [double]$d1.DiskWriteBytesPersec
                $diff = [math]::Max(0, $cur - $script:CamPrevBytes)
                $mbps = [math]::Round(($diff / 5.0) / 1MB, 2)
                $mbpsText = "$mbps MB/s"
                $script:CamPrevBytes = $cur
            }
        } catch {}
        $TxtDiskSpeed.Text = "物理 SSD 实时写入：$mbpsText"

        $watchList = @(
            @{ App="Antigravity"; Path="$env:APPDATA\Antigravity" },
            @{ App="Antigravity(.gemini)"; Path="$env:USERPROFILE\.gemini" },
            @{ App="WorkBuddy"; Path="$env:USERPROFILE\.workbuddy" },
            @{ App="OpenAI/Codex"; Path="$env:USERPROFILE\.codex" },
            @{ App="Cursor"; Path="$env:APPDATA\Cursor" },
            @{ App="Claude"; Path="$env:APPDATA\Claude" },
            @{ App="Google助手"; Path="$env:LOCALAPPDATA\Google\Google" },
            @{ App="Chrome缓存"; Path="$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache" }
        ) | Where-Object { Test-Path $_.Path }

        $caught = @()
        foreach ($w in $watchList) {
            $recent = Get-ChildItem -Path $w.Path -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $script:CamLastMark }
            if ($recent) {
                $cnt = ($recent | Measure-Object).Count
                $mb  = [math]::Round((($recent | Measure-Object Length -Sum).Sum) / 1MB, 2)
                $caught += "$($w.App) (+${cnt}文件/${mb}MB)"
            }
        }
        $script:CamLastMark = $now
        if ($caught.Count -gt 0) {
            Add-UiLog ("🚨 [抓到现行!] SSD 写入 $mbpsText | 活跃写盘 -> " + ($caught -join " ; "))
        } else {
            Add-UiLog "[风平浪静] 全机物理 SSD 写入：$mbpsText | 监控 AI 目录无新增写入"
        }
    })
    $script:WatchTimer.Start()
})

# Button 5: Auto-Wipe Schedule Manager
$BtnSchedule.Add_Click({
    $taskName = "AI-NoPoop-AutoWipe"
    $existing = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($existing) {
        $ans = [System.Windows.MessageBox]::Show("「自动擦屁股」计划任务当前已开启（0 后台常驻内存）。`n`n点「是(Yes)」：关闭并彻底卸载计划任务`n点「否(No)」：保持当前状态不变", "自动擦屁股设置", "YesNo", "Question")
        if ($ans -eq "Yes") {
            Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
            Add-UiLog "已关闭并卸载「自动擦屁股」计划任务。"
            [System.Windows.MessageBox]::Show("已关闭并彻底移除自动擦屁股任务。", "操作成功", "OK", "Information") | Out-Null
        }
    } else {
        $ans = [System.Windows.MessageBox]::Show("开启「自动擦屁股」零常驻护盘计划任务？`n`n• 频率：每 30 天静默检查一次`n• 安全阈值：仅当绿档纯缓存 >= 2048 MB (2 GB) 时才自动清理`n• 0 后台内存占用，绝不碰登录态与聊天记录`n`n确认开启吗？", "开启自动擦屁股", "YesNo", "Question")
        if ($ans -eq "Yes") {
            try {
                $exe = if (Get-Command pwsh -ErrorAction SilentlyContinue) { (Get-Command pwsh).Source } else { "powershell.exe" }
                $argStr = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$CliScript`" -Mode AutoWipe -ThresholdMB 2048"
                $action    = New-ScheduledTaskAction -Execute $exe -Argument $argStr
                $trigger   = New-ScheduledTaskTrigger -Daily -DaysInterval 30 -At 12:30PM
                $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited
                $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
                Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description "AI-NoPoop AutoWipe (30d / >=2048MB)" -Force -ErrorAction Stop | Out-Null
                Add-UiLog "已启用「自动擦屁股」：每 30 天检查一次，绿档缓存 >= 2 GB 时自动安全清理。"
                [System.Windows.MessageBox]::Show("自动擦屁股已启用！（每 30 天且超 2 GB 才清）", "开启成功", "OK", "Information") | Out-Null
            } catch {
                Add-UiLog "开启自动擦屁股失败：$($_.Exception.Message)"
                [System.Windows.MessageBox]::Show("注册计划任务失败：$($_.Exception.Message)`n可右键以管理员身份运行重试。", "提示", "OK", "Warning") | Out-Null
            }
        }
    }
})

# Button 6: Export & Open HTML Visual Report
$BtnHtmlReport.Add_Click({
    if (-not (Test-Path $CliScript)) {
        [System.Windows.MessageBox]::Show("未找到同目录下的 ai_nopoop.ps1！", "错误", "OK", "Error") | Out-Null
        return
    }
    Set-UiStatus "正在生成可视化 HTML 战报..." "#38BDF8"
    Add-UiLog "正在调用核心引擎生成高颜值 HTML 体检战报..."
    $exe = if (Get-Command pwsh -ErrorAction SilentlyContinue) { (Get-Command pwsh).Source } else { "powershell.exe" }
    Start-Process -FilePath $exe -ArgumentList "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$CliScript`" -Mode Report" -Wait
    $reportPath = Join-Path $ScriptDir "AI-NoPoop-Report.html"
    if (Test-Path $reportPath) {
        Start-Process $reportPath
        Set-UiStatus "HTML 战报已打开" "#4ADE80"
        Add-UiLog "HTML 战报已生成并在浏览器中打开：$reportPath"
    }
})

$BtnHelp.Add_Click({
    $guide = "AI-NoPoop 新手 3 步极简指南：`n`n" +
             "【第 1 步 · 看清谁占了硬盘】`n软件一打开就会自动帮你扫描，右侧列表里从大到小排好了所有 AI 软件。双击任意一行，就能直接打开那个隐藏文件夹！`n`n" +
             "【第 2 步 · 放心清垃圾】`n点左侧绿色按钮「一键安全清理垃圾」，它只删无用的网页缓存和运行日志，绝对不会删你的账号登录、聊天记录、本地模型和代码！`n`n" +
             "【第 3 步 · 以后不再塞爆 C 盘】`n点「把大文件搬出 C 盘」，选一个 D 盘或 E 盘文件夹，以后新下载的模型和开发缓存就会自动存到那里。`n`n" +
             "💡 护盘小贴士：每 1~2 个月清一次缓存最护固态硬盘，不要天天清哦！"
    [System.Windows.MessageBox]::Show($guide, "新手怎么用 - AI-NoPoop", "OK", "Information") | Out-Null
})

$BtnGitHub.Add_Click({ Start-Process "https://github.com/daguov6-beep/AI-NoPoop" })

$Window.Add_Loaded({
    Add-UiLog "欢迎使用 AI-NoPoop v$AppVersion 桌面图形版！正在自动执行首次只读体检..."
    Start-BackgroundScan
})

$Window.Add_Closing({
    $script:WatchRunning = $false
    if ($script:WatchTimer) { $script:WatchTimer.Stop() }
})

$null = $Window.ShowDialog()
