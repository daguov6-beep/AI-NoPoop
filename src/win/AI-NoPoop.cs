using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Text;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Threading;
using WinForms = System.Windows.Forms;

[assembly: AssemblyTitle("AI-NoPoop")]
[assembly: AssemblyDescription("Stop AI Apps From Pooping Everywhere (Windows Desktop Edition)")]
[assembly: AssemblyProduct("AI-NoPoop")]
[assembly: AssemblyVersion("1.4.0.0")]
[assembly: AssemblyFileVersion("1.4.0.0")]

namespace AiNoPoop
{
    public class AppRow
    {
        public string Software { get; set; }
        public double TotalGB { get; set; }
        public double TotalMB { get; set; }
        public int Files { get; set; }
        public double Mod48MB { get; set; }
        public bool IsHot { get; set; }
        public string SneakyTag { get; set; }
        public string MainPath { get; set; }
        public List<PathDetail> Details { get; set; }
    }

    public class PathDetail
    {
        public string Path { get; set; }
        public double MB { get; set; }
        public int Files { get; set; }
        public double Mod48MB { get; set; }
    }

    public class CacheRow
    {
        public string Name { get; set; }
        public double SizeMB { get; set; }
        public int Files { get; set; }
        public string Path { get; set; }
    }

    public class HubRow
    {
        public string EnvVar { get; set; }
        public string Target { get; set; }
        public string Status { get; set; }
        public double SizeMB { get; set; }
    }

    public class AuditResult
    {
        public List<AppRow> Apps { get; set; }
        public List<CacheRow> Caches { get; set; }
        public double GrandGB { get; set; }
        public int HotCount { get; set; }
        public double CleanMB { get; set; }
        public string ScannedAt { get; set; }
    }

    public static class I18n
    {
        public static string CurrentLang = "zh";
        public static readonly string[] SupportedCodes = { "zh", "en", "ja", "ko", "es", "fr", "de" };
        public static readonly Dictionary<string, string> LangLabels = new Dictionary<string, string>
        {
            { "zh", "简体中文" }, { "en", "English" }, { "ja", "日本語" },
            { "ko", "한국어" }, { "es", "Español" }, { "fr", "Français" }, { "de", "Deutsch" }
        };

        private static readonly Dictionary<string, Dictionary<string, string>> Dict = new Dictionary<string, Dictionary<string, string>>
        {
            { "zh", new Dictionary<string, string> {
                { "winTitle", "AI-NoPoop v1.4.0 · AI 禁止拉屎 (Windows 独立绿色版)" },
                { "heroTitle", "AI-NoPoop · AI 禁止拉屎 (v1.4.0)" },
                { "heroSub", "下载即用单文件软件 · 一眼查清 30+ 款 AI 隐藏目录 · 安全清垃圾 · 实时抓偷写硬盘" },
                { "btnHelp", "? 新手怎么用" }, { "btnUpdate", "检查更新" }, { "btnGitHub", "GitHub 主页" },
                { "statusPrefix", "状态：" }, { "stScanning", "正在自动体检..." }, { "stDone", "体检完成" }, { "stWatching", "实时监控中..." }, { "stStopped", "监控已停止" },
                { "guideScanning", "欢迎使用！软件已自动开始扫描 AI 软件目录，请稍等几秒，扫完后会直接用大白话告诉你下一步该点哪里..." },
                { "guideCleanFmt", "体检完成！共发现 {0} 类 AI 软件占了 {1} GB，其中 {2} MB 纯垃圾缓存可放心删 -> 点左侧绿色按钮「第二步：一键安全清理垃圾」即可！" },
                { "guideHealthyFmt", "体检完成！你的电脑很干净（可清垃圾仅 {0} MB，暂时不用清，护盘省寿命）。双击下方任意一行即可打开对应隐藏文件夹！" },
                { "kpi1", "电脑里装了多少 AI 软件" }, { "kpi2", "AI 软件一共占了多少硬盘" }, { "kpi3", "这两天在后台偷写硬盘的" }, { "kpi4", "现在就能放心删掉的垃圾" },
                { "unitCat", "类" }, { "sideHeader", "小白跟着按顺序点就行" },
                { "b1t", "第一步：重新全面体检" }, { "b1s", "查清 30+ 款 AI 软件把文件藏在哪" },
                { "b2t", "第二步：一键安全清理垃圾" }, { "b2s", "只删纯缓存和日志，绝不丢账号和聊天" },
                { "b3t", "第三步：把大文件搬出 C 盘" }, { "b3s", "选个 D 盘文件夹，让模型去别处拉" },
                { "b4t", "实时监控摄像头（抓偷写）" }, { "b4tStop", "⏹ 点击停止监控摄像头" }, { "b4s", "打开实时看谁在疯狂磨损你的 SSD" },
                { "b5t", "省心自动擦屁股（可选）" }, { "b5s", "每 30 天且超 2GB 才自动清，最护盘" },
                { "b6t", "生成漂亮网页战报（可晒图）" }, { "b6s", "自动打码防泄密，发朋友圈/小红书用" },
                { "safeBadge", "防误删保障：" }, { "safeNote", "开源绿色软件 (GPLv3)，绝不碰登录、聊天与代码。双击右侧列表可直接打开文件夹！" },
                { "tab1", "AI 藏屎地图（双击打开文件夹）" }, { "tab2", "绿档可清垃圾明细" }, { "tab3", "去别处拉 · 环境变量状态" },
                { "colApp", "AI 软件类别" }, { "colGB", "占用(GB)" }, { "colFiles", "文件数" }, { "col48h", "48h写(MB)" }, { "colState", "状态" }, { "colPath", "主要隐藏路径（双击打开）" },
                { "colCache", "缓存项目（纯缓存/日志）" }, { "colMB", "大小(MB)" }, { "colFullPath", "完整路径（双击打开）" },
                { "colEnv", "官方环境变量" }, { "colTarget", "当前收口路径" },
                { "logTitle", "实时运行日志 & 监控摄像头画面" }, { "diskIdle", "物理 SSD 实时写入：待开启监控" }, { "diskPrefix", "物理 SSD 实时写入：" },
                { "tagHot", "48h 活跃写盘" }, { "tagCool", "静态/低频" },
                { "helpBody", "AI-NoPoop 新手 3 步极简指南：\n\n【第 1 步 · 看清谁占了硬盘】\n软件打开后自动扫描，右侧列表按体积列出所有 AI 软件。双击任意一行就能直接打开隐藏文件夹！\n\n【第 2 步 · 放心清垃圾】\n点左侧绿色按钮「一键安全清理垃圾」，只删无用网页缓存与日志，绝不删登录态、聊天记录、本地模型和代码！\n\n【第 3 步 · 以后不再塞爆 C 盘】\n点「把大文件搬出 C 盘」，选一个 D/E 盘文件夹，以后新下载的模型和开发缓存自动存到那里。\n\n护盘提示：每 1~2 个月清一次最护固态硬盘，不要天天清！" },
                { "updLatest", "当前已是最新版本 ({0})，无需更新！" }, { "updNew", "发现新版本：{0}（当前版本：{1}）！\n\n是否立即打开 GitHub 下载最新绿色版？" }, { "updErr", "暂时无法连接到 GitHub 检查更新（可能需要代理）。\n是否直接打开 Releases 页面查看？" },
                { "cleanConfirm", "即将安全清理绿档纯缓存，预计最多释放 {0} MB。\n\n只清理：网页 Cache / JS 缓存 / 日志 / pip·uv·npm 缓存 / Temp\n绝不触碰：登录账号、聊天记录、本地大模型和代码项目！\n\n确认开始清理吗？" },
                { "cleanDone", "清理完成！\n共释放：{0} MB\nC 盘可用空间：{1} GB -> {2} GB" }
            }},
            { "en", new Dictionary<string, string> {
                { "winTitle", "AI-NoPoop v1.4.0 · Stop AI Apps From Pooping Everywhere" },
                { "heroTitle", "AI-NoPoop · Stop AI Pooping (v1.4.0)" },
                { "heroSub", "Portable 1-file app · Map 30+ messy AI apps · Safe cache wipe · Live SSD write monitor" },
                { "btnHelp", "? How to Use" }, { "btnUpdate", "Check Update" }, { "btnGitHub", "GitHub" },
                { "statusPrefix", "Status: " }, { "stScanning", "Scanning..." }, { "stDone", "Scan Complete" }, { "stWatching", "Camera Live..." }, { "stStopped", "Camera Stopped" },
                { "guideScanning", "Welcome! Auto-scanning 30+ AI app directories in the background. In a few seconds we'll show what's safe to clean..." },
                { "guideCleanFmt", "Done! Found {0} AI categories using {1} GB, including {2} MB of safe junk caches -> Click the green Step 2 button on the left to clean!" },
                { "guideHealthyFmt", "Done! Your PC looks clean (only {0} MB of cache — no need to wipe yet to protect SSD health). Double-click any row to open its folder!" },
                { "kpi1", "AI App Categories" }, { "kpi2", "Total AI Footprint" }, { "kpi3", "48h Active Writers" }, { "kpi4", "Safe Cleanable Cache" },
                { "unitCat", "Apps" }, { "sideHeader", "Follow Steps 1 -> 2 -> 3" },
                { "b1t", "Step 1: Full AI Storage Scan" }, { "b1s", "Map hidden folders across 30+ AI tools" },
                { "b2t", "Step 2: One-Click Safe Wipe" }, { "b2s", "Caches & logs only; never touches logins/chats" },
                { "b3t", "Step 3: Move Caches Off C:" }, { "b3s", "Redirect models/caches to D: via official env vars" },
                { "b4t", "Live SSD Surveillance Camera" }, { "b4tStop", "⏹ Stop Surveillance Camera" }, { "b4s", "Catch apps writing to your SSD every 5s" },
                { "b5t", "Smart Auto-Wipe (Optional)" }, { "b5s", "Every 30d & only if >=2GB (SSD-friendly)" },
                { "b6t", "Export Visual HTML Report" }, { "b6s", "Offline chart with privacy-safe share summary" },
                { "safeBadge", "Safety Guarantee: " }, { "safeNote", "Open-source (GPLv3). Never touches logins, chats, models, or code. Double-click any row to open folder!" },
                { "tab1", "AI Storage Map (Double-click to open)" }, { "tab2", "Safe Cleanable Caches" }, { "tab3", "Official Env Var Hub" },
                { "colApp", "AI Category" }, { "colGB", "Size (GB)" }, { "colFiles", "Files" }, { "col48h", "48h Write(MB)" }, { "colState", "Activity" }, { "colPath", "Main Hidden Path (Double-click)" },
                { "colCache", "Cache Item (Pure Cache/Logs)" }, { "colMB", "Size (MB)" }, { "colFullPath", "Full Path (Double-click)" },
                { "colEnv", "Official Env Var" }, { "colTarget", "Redirect Target Path" },
                { "logTitle", "Live Activity Log & SSD Surveillance Feed" }, { "diskIdle", "Physical SSD Write: Camera Standby" }, { "diskPrefix", "Physical SSD Write: " },
                { "tagHot", "48h Active Writer" }, { "tagCool", "Static / Low" },
                { "helpBody", "AI-NoPoop 3-Step Beginner Guide:\n\n[Step 1 · See What Eats Your Drive]\nThe app scans automatically on launch. Double-click any row to jump directly to that hidden folder!\n\n[Step 2 · Safe One-Click Wipe]\nClick the green button to clean ONLY pure browser caches & logs. Logins, chats, local models, and code are NEVER touched.\n\n[Step 3 · Keep C: Clean Forever]\nClick Step 3 to pick a D:/E: folder so future models & dev caches stay organized off C:.\n\nSSD Tip: Clean once every 1-2 months, not daily!" },
                { "updLatest", "You are already on the latest version ({0})!" }, { "updNew", "New version available: {0} (current: {1})!\n\nOpen GitHub Releases to download now?" }, { "updErr", "Could not reach GitHub API.\nOpen the Releases page in your browser instead?" },
                { "cleanConfirm", "Ready to safely clean up to {0} MB of pure green-tier caches.\n\nCleans ONLY: Cache / Code Cache / logs / pip·uv·npm / Temp\nNEVER touches: Logins, chats, local models, or code!\n\nProceed?" },
                { "cleanDone", "Safe wipe complete!\nFreed: {0} MB\nC: Free Space: {1} GB -> {2} GB" }
            }},
            { "ja", new Dictionary<string, string> {
                { "winTitle", "AI-NoPoop v1.4.0 · AIキャッシュ散乱防止ツール" },
                { "heroTitle", "AI-NoPoop · AIキャッシュ整理 (v1.4.0)" },
                { "heroSub", "インストール不要の単体アプリ · 30以上のAIフォルダを可視化 · 安全削除 · SSD監視" },
                { "btnHelp", "? 使い方" }, { "btnUpdate", "更新確認" }, { "btnGitHub", "GitHub" },
                { "statusPrefix", "状態: " }, { "stScanning", "スキャン中..." }, { "stDone", "スキャン完了" }, { "stWatching", "監視カメラ稼働中..." }, { "stStopped", "監視停止" },
                { "guideScanning", "ようこそ！30以上のAIアプリの隠しフォルダを自動スキャン中です。少々お待ちください..." },
                { "guideCleanFmt", "完了！{0}種類のAIアプリが {1} GB を占有（うち安全なキャッシュ {2} MB）→ 左の緑ボタン「ステップ2」で安全に削除できます！" },
                { "guideHealthyFmt", "完了！PCはとても綺麗です（削除対象 {0} MBのみ）。各行をダブルクリックするとフォルダを開けます！" },
                { "kpi1", "検出AIカテゴリ" }, { "kpi2", "AI合計占有容量" }, { "kpi3", "48h書き込み検知" }, { "kpi4", "安全に削除可能" },
                { "unitCat", "種" }, { "sideHeader", "初心者向け 3ステップ操作" },
                { "b1t", "ステップ1：全体スキャン" }, { "b1s", "30以上のAIツールの隠し場所を特定" },
                { "b2t", "ステップ2：ワンクリック安全削除" }, { "b2s", "キャッシュのみ削除・ログイン等は保護" },
                { "b3t", "ステップ3：Cドライブ外へ集約" }, { "b3s", "公式環境変数でモデル/キャッシュを移動" },
                { "b4t", "リアルタイムSSD監視カメラ" }, { "b4tStop", "⏹ 監視カメラを停止" }, { "b4s", "5秒ごとにSSDへの裏書き込みを検知" },
                { "b5t", "自動クリーン設定（任意）" }, { "b5s", "30日ごと＆2GB超過時のみ実行（SSD保護）" },
                { "b6t", "HTMLレポートを出力" }, { "b6s", "オフライン図表＆匿名シェア対応" },
                { "safeBadge", "安全保証: " }, { "safeNote", "オープンソース(GPLv3)。ログイン・チャット・コードは一切削除しません。行をダブルクリックで開きます！" },
                { "tab1", "AIストレージマップ（ダブルクリック）" }, { "tab2", "安全削除キャッシュ一覧" }, { "tab3", "環境変数リダイレクト状態" },
                { "colApp", "AIアプリ" }, { "colGB", "容量(GB)" }, { "colFiles", "ファイル数" }, { "col48h", "48h書込(MB)" }, { "colState", "状態" }, { "colPath", "主なパス（ダブルクリック）" },
                { "colCache", "キャッシュ項目" }, { "colMB", "容量(MB)" }, { "colFullPath", "フルパス（ダブルクリック）" },
                { "colEnv", "公式環境変数" }, { "colTarget", "保存先パス" },
                { "logTitle", "リアルタイムログ & SSD監視フィード" }, { "diskIdle", "物理SSD書込速度: 待機中" }, { "diskPrefix", "物理SSD書込速度: " },
                { "tagHot", "48h高頻度書込" }, { "tagCool", "静的/低頻度" },
                { "helpBody", "AI-NoPoop 3ステップ使い方ガイド：\n1. 起動と同時に自動スキャン。行をダブルクリックで隠しフォルダを開けます。\n2. 緑のボタンでキャッシュとログのみ安全削除（ログイン・会話・コードは保持）。\n3. ステップ3でDドライブ等を選ぶと、今後のモデルやキャッシュを整理できます。\n※SSD保護のため1〜2ヶ月に1回の掃除が最適です。" },
                { "updLatest", "最新バージョン ({0}) を使用中です！" }, { "updNew", "新バージョン {0} が公開されました（現在 {1}）！\nGitHubダウンロードページを開きますか？" }, { "updErr", "GitHubに接続できませんでした。\nブラウザでリリースページを開きますか？" },
                { "cleanConfirm", "安全な純粋キャッシュを最大 {0} MB 削除します。\nログイン・会話履歴・モデルは一切触れません。\n実行しますか？" },
                { "cleanDone", "クリーン完了！\n解放容量: {0} MB\nCドライブ空き容量: {1} GB -> {2} GB" }
            }},
            { "ko", new Dictionary<string, string> {
                { "winTitle", "AI-NoPoop v1.4.0 · AI 캐시 무단 투기 방지" },
                { "heroTitle", "AI-NoPoop · AI 캐시 정리 (v1.4.0)" },
                { "heroSub", "무설치 단일 파일 앱 · 30+ AI 숨김 폴더 탐색 · 안전 캐시 정리 · 실시간 SSD 감시" },
                { "btnHelp", "? 사용법" }, { "btnUpdate", "업데이트 확인" }, { "btnGitHub", "GitHub" },
                { "statusPrefix", "상태: " }, { "stScanning", "스캔 중..." }, { "stDone", "스캔 완료" }, { "stWatching", "감시 카메라 작동 중..." }, { "stStopped", "감시 중지됨" },
                { "guideScanning", "환영합니다! 30개 이상의 AI 앱 숨김 폴더를 자동 스캔하고 있습니다. 잠시만 기다려 주세요..." },
                { "guideCleanFmt", "완료! {0}개 AI 카테고리가 {1} GB 사용 중 (안전 캐시 {2} MB) -> 왼쪽 녹색 버튼(2단계)을 눌러 안전하게 정리하세요!" },
                { "guideHealthyFmt", "완료! PC가 매우 깔끔합니다 (정리 가능 {0} MB). 아래 항목을 더블 클릭하면 해당 폴더가 열립니다!" },
                { "kpi1", "감지된 AI 앱" }, { "kpi2", "AI 총 점유 용량" }, { "kpi3", "48h 활성 쓰기" }, { "kpi4", "안전 정리 가능" },
                { "unitCat", "종" }, { "sideHeader", "초보자용 3단계 순서" },
                { "b1t", "1단계: 전체 AI 용량 스캔" }, { "b1s", "30+ AI 도구의 숨겨진 경로 파악" },
                { "b2t", "2단계: 원클릭 안전 정리" }, { "b2s", "캐시/로그만 삭제 (로그인/채팅 보호)" },
                { "b3t", "3단계: C 드라이브 밖으로 이동" }, { "b3s", "공식 환경변수로 모델/캐시 통합" },
                { "b4t", "실시간 SSD 감시 카메라" }, { "b4tStop", "⏹ 감시 카메라 중지" }, { "b4s", "5초마다 몰래 SSD 쓰는 앱 포착" },
                { "b5t", "스마트 자동 정리 (선택)" }, { "b5s", "30일마다 2GB 초과 시에만 자동 정리" },
                { "b6t", "HTML 시각화 리포트 생성" }, { "b6s", "개인정보 가림 공유 기능 지원" },
                { "safeBadge", "안전 보장: " }, { "safeNote", "오픈소스(GPLv3). 로그인·대화·코드는 절대 건드리지 않습니다. 항목을 더블 클릭해 폴더를 여세요!" },
                { "tab1", "AI 저장소 지도 (더블 클릭)" }, { "tab2", "안전 정리 가능 캐시" }, { "tab3", "환경변수 통합 상태" },
                { "colApp", "AI 앱 분류" }, { "colGB", "용량(GB)" }, { "colFiles", "파일 수" }, { "col48h", "48h쓰기(MB)" }, { "colState", "상태" }, { "colPath", "주요 숨김 경로 (더블 클릭)" },
                { "colCache", "캐시 항목" }, { "colMB", "용량(MB)" }, { "colFullPath", "전체 경로 (더블 클릭)" },
                { "colEnv", "공식 환경변수" }, { "colTarget", "저장 대상 경로" },
                { "logTitle", "실시간 로그 & SSD 감시 피드" }, { "diskIdle", "물리 SSD 쓰기 속도: 대기 중" }, { "diskPrefix", "물리 SSD 쓰기 속도: " },
                { "tagHot", "48h 활성 쓰기" }, { "tagCool", "정적/저빈도" },
                { "helpBody", "AI-NoPoop 초보자 3단계 가이드:\n1. 실행 시 자동 스캔되며 항목을 더블 클릭하면 폴더가 바로 열립니다.\n2. 녹색 버튼은 순수 캐시/로그만 삭제하며 로그인·채팅·코드는 안전합니다.\n3. 3단계에서 D 드라이브 폴더를 지정하면 앞으로 C 드라이브가 차지 않습니다." },
                { "updLatest", "이미 최신 버전({0})입니다!" }, { "updNew", "새 버전 {0}이 출시되었습니다 (현재 {1})!\nGitHub 다운로드 페이지를 여시겠습니까?" }, { "updErr", "GitHub에 연결할 수 없습니다.\n브라우저에서 Releases 페이지를 여시겠습니까?" },
                { "cleanConfirm", "순수 캐시 최대 {0} MB를 안전하게 정리합니다.\n로그인·대화 기록·모델은 절대 삭제되지 않습니다.\n진행할까요?" },
                { "cleanDone", "정리 완료!\n확보된 공간: {0} MB\nC 드라이브 여유 공간: {1} GB -> {2} GB" }
            }},
            { "es", new Dictionary<string, string> {
                { "winTitle", "AI-NoPoop v1.4.0 · Evita que la IA ensucie tu disco" },
                { "heroTitle", "AI-NoPoop · Limpiador de IA (v1.4.0)" },
                { "heroSub", "App portátil sin instalación · Mapea 30+ apps de IA · Limpieza segura · Cámara SSD en vivo" },
                { "btnHelp", "? Cómo usar" }, { "btnUpdate", "Buscar versión" }, { "btnGitHub", "GitHub" },
                { "statusPrefix", "Estado: " }, { "stScanning", "Escaneando..." }, { "stDone", "Escaneo listo" }, { "stWatching", "Cámara activa..." }, { "stStopped", "Cámara detenida" },
                { "guideScanning", "¡Bienvenido! Escaneando 30+ carpetas ocultas de IA en segundo plano..." },
                { "guideCleanFmt", "¡Listo! {0} apps de IA usan {1} GB ({2} MB de caché segura) -> ¡Pulsa el botón verde Paso 2 a la izquierda!" },
                { "guideHealthyFmt", "¡Listo! Tu PC está limpio (solo {0} MB de caché). Haz doble clic en cualquier fila para abrir su carpeta." },
                { "kpi1", "Apps de IA" }, { "kpi2", "Espacio total IA" }, { "kpi3", "Activas (48h)" }, { "kpi4", "Limpieza segura" },
                { "unitCat", "Apps" }, { "sideHeader", "Sigue los pasos 1 -> 2 -> 3" },
                { "b1t", "Paso 1: Escaneo completo" }, { "b1s", "Encuentra carpetas ocultas de 30+ apps IA" },
                { "b2t", "Paso 2: Limpieza segura 1-clic" }, { "b2s", "Solo cachés/logs; nunca sesiones ni chats" },
                { "b3t", "Paso 3: Mover fuera de C:" }, { "b3s", "Redirige modelos/cachés con variables oficiales" },
                { "b4t", "Cámara SSD en vivo" }, { "b4tStop", "⏹ Detener cámara SSD" }, { "b4s", "Detecta escrituras en disco cada 5s" },
                { "b5t", "Autolimpieza inteligente" }, { "b5s", "Cada 30 días solo si supera 2 GB" },
                { "b6t", "Exportar informe HTML" }, { "b6s", "Panel visual sin conexión y resumen privado" },
                { "safeBadge", "Seguridad: " }, { "safeNote", "Código abierto (GPLv3). Nunca borra sesiones, chats, modelos ni código. Doble clic abre la carpeta." },
                { "tab1", "Mapa de IA (Doble clic abre carpeta)" }, { "tab2", "Cachés seguras" }, { "tab3", "Variables oficiales" },
                { "colApp", "App de IA" }, { "colGB", "Tamaño(GB)" }, { "colFiles", "Archivos" }, { "col48h", "Escrito 48h" }, { "colState", "Actividad" }, { "colPath", "Ruta principal (Doble clic)" },
                { "colCache", "Elemento de caché" }, { "colMB", "Tamaño(MB)" }, { "colFullPath", "Ruta completa (Doble clic)" },
                { "colEnv", "Variable oficial" }, { "colTarget", "Ruta de destino" },
                { "logTitle", "Registro en vivo & Cámara SSD" }, { "diskIdle", "Escritura SSD física: En espera" }, { "diskPrefix", "Escritura SSD física: " },
                { "tagHot", "Activa 48h" }, { "tagCool", "Estática" },
                { "helpBody", "Guía rápida en 3 pasos:\n1. Escanea automáticamente al abrir; haz doble clic en una fila para abrir la carpeta.\n2. Pulsa el botón verde para borrar solo cachés y logs.\n3. Usa el Paso 3 para redirigir futuros modelos y cachés fuera de C:." },
                { "updLatest", "¡Ya tienes la última versión ({0})!" }, { "updNew", "Nueva versión disponible: {0} (actual: {1}).\n¿Abrir GitHub Releases?" }, { "updErr", "No se pudo conectar con GitHub.\n¿Abrir la página de Releases?" },
                { "cleanConfirm", "¿Limpiar hasta {0} MB de cachés seguras?\nNunca toca inicios de sesión, chats ni código." },
                { "cleanDone", "¡Limpieza completada!\nLiberado: {0} MB\nEspacio libre C:: {1} GB -> {2} GB" }
            }},
            { "fr", new Dictionary<string, string> {
                { "winTitle", "AI-NoPoop v1.4.0 · Gardez votre SSD propre des caches IA" },
                { "heroTitle", "AI-NoPoop · Radar IA (v1.4.0)" },
                { "heroSub", "App portable sans installation · 30+ outils IA · Nettoyage sûr · Caméra SSD en direct" },
                { "btnHelp", "? Aide" }, { "btnUpdate", "Mises à jour" }, { "btnGitHub", "GitHub" },
                { "statusPrefix", "Statut : " }, { "stScanning", "Analyse..." }, { "stDone", "Analyse terminée" }, { "stWatching", "Caméra active..." }, { "stStopped", "Caméra arrêtée" },
                { "guideScanning", "Bienvenue ! Analyse automatique de 30+ dossiers IA cachés en arrière-plan..." },
                { "guideCleanFmt", "Terminé ! {0} apps IA occupent {1} Go ({2} Mo de caches sûrs) -> Cliquez sur le bouton vert Étape 2 !" },
                { "guideHealthyFmt", "Terminé ! Votre PC est propre (seulement {0} Mo de cache). Double-cliquez sur une ligne pour ouvrir le dossier." },
                { "kpi1", "Apps IA détectées" }, { "kpi2", "Espace total IA" }, { "kpi3", "Actives (48h)" }, { "kpi4", "Nettoyable sans risque" },
                { "unitCat", "Apps" }, { "sideHeader", "Étapes simples 1 -> 2 -> 3" },
                { "b1t", "Étape 1 : Scan complet IA" }, { "b1s", "Localise les dossiers cachés de 30+ apps IA" },
                { "b2t", "Étape 2 : Nettoyage sûr 1-clic" }, { "b2s", "Caches/logs seuls ; jamais sessions ni chats" },
                { "b3t", "Étape 3 : Déplacer hors de C:" }, { "b3s", "Redirige modèles/caches via variables officielles" },
                { "b4t", "Caméra SSD en direct" }, { "b4tStop", "⏹ Arrêter la caméra SSD" }, { "b4s", "Détecte les écritures SSD toutes les 5s" },
                { "b5t", "Nettoyage auto intelligent" }, { "b5s", "Tous les 30j seulement si >= 2 Go" },
                { "b6t", "Exporter rapport HTML" }, { "b6s", "Tableau hors-ligne & résumé anonymisé" },
                { "safeBadge", "Sécurité : " }, { "safeNote", "Open-source (GPLv3). Ne touche jamais vos comptes, chats ou code. Double-clic ouvre le dossier." },
                { "tab1", "Carte IA (Double-clic pour ouvrir)" }, { "tab2", "Caches sûrs" }, { "tab3", "Variables officielles" },
                { "colApp", "Catégorie IA" }, { "colGB", "Taille(Go)" }, { "colFiles", "Fichiers" }, { "col48h", "Écrit 48h" }, { "colState", "Activité" }, { "colPath", "Chemin principal (Double-clic)" },
                { "colCache", "Élément de cache" }, { "colMB", "Taille(Mo)" }, { "colFullPath", "Chemin complet (Double-clic)" },
                { "colEnv", "Variable officielle" }, { "colTarget", "Dossier cible" },
                { "logTitle", "Journal en direct & Caméra SSD" }, { "diskIdle", "Écriture SSD physique : Veille" }, { "diskPrefix", "Écriture SSD physique : " },
                { "tagHot", "Active 48h" }, { "tagCool", "Statique" },
                { "helpBody", "Guide en 3 étapes :\n1. Scan auto au lancement. Double-cliquez sur une ligne pour ouvrir le dossier.\n2. Bouton vert : supprime uniquement les caches et logs.\n3. Étape 3 : redirige les futurs modèles/caches hors de C:." },
                { "updLatest", "Vous avez déjà la dernière version ({0}) !" }, { "updNew", "Nouvelle version disponible : {0} (actuelle : {1}).\nOuvrir GitHub Releases ?" }, { "updErr", "Impossible de joindre GitHub.\nOuvrir la page Releases ?" },
                { "cleanConfirm", "Nettoyer jusqu'à {0} Mo de caches sûrs ?\nVos sessions, chats et modèles restent intacts." },
                { "cleanDone", "Nettoyage terminé !\nLibéré : {0} Mo\nEspace libre C: : {1} Go -> {2} Go" }
            }},
            { "de", new Dictionary<string, string> {
                { "winTitle", "AI-NoPoop v1.4.0 · Schluss mit KI-Datenmüll auf der SSD" },
                { "heroTitle", "AI-NoPoop · KI-Speicher-Radar (v1.4.0)" },
                { "heroSub", "Portable Einzeldatei · 30+ KI-Apps scannen · Sicher bereinigen · Live-SSD-Kamera" },
                { "btnHelp", "? Hilfe" }, { "btnUpdate", "Update prüfen" }, { "btnGitHub", "GitHub" },
                { "statusPrefix", "Status: " }, { "stScanning", "Scanne..." }, { "stDone", "Scan fertig" }, { "stWatching", "Kamera aktiv..." }, { "stStopped", "Kamera aus" },
                { "guideScanning", "Willkommen! 30+ versteckte KI-Ordner werden im Hintergrund gescannt..." },
                { "guideCleanFmt", "Fertig! {0} KI-Apps belegen {1} GB ({2} MB sicherer Cache) -> Grünen Button Schritt 2 klicken!" },
                { "guideHealthyFmt", "Fertig! Dein PC ist sauber (nur {0} MB Cache). Doppelklick auf eine Zeile öffnet den Ordner." },
                { "kpi1", "Erkannte KI-Apps" }, { "kpi2", "KI-Gesamtspeicher" }, { "kpi3", "Aktiv (48h)" }, { "kpi4", "Sicher bereinigbar" },
                { "unitCat", "Apps" }, { "sideHeader", "Einfache 3 Schritte" },
                { "b1t", "Schritt 1: Vollständiger Scan" }, { "b1s", "Findet versteckte Ordner von 30+ KI-Tools" },
                { "b2t", "Schritt 2: Sicherer 1-Klick-Wipe" }, { "b2s", "Nur Caches/Logs; nie Logins oder Chats" },
                { "b3t", "Schritt 3: Weg von C: umleiten" }, { "b3s", "Modelle/Caches über offizielle Variablen" },
                { "b4t", "Live-SSD-Überwachungskamera" }, { "b4tStop", "⏹ SSD-Kamera stoppen" }, { "b4s", "Erkennt SSD-Schreibvorgänge alle 5s" },
                { "b5t", "Smart Auto-Wipe (Optional)" }, { "b5s", "Alle 30 Tage nur bei >= 2 GB" },
                { "b6t", "HTML-Bericht exportieren" }, { "b6s", "Offline-Dashboard & anonymer Share-Text" },
                { "safeBadge", "Sicherheit: " }, { "safeNote", "Open-Source (GPLv3). Löscht nie Logins, Chats, Modelle oder Code. Doppelklick öffnet Ordner." },
                { "tab1", "KI-Speicherkarte (Doppelklick)" }, { "tab2", "Sichere Caches" }, { "tab3", "Umgebungsvariablen" },
                { "colApp", "KI-Kategorie" }, { "colGB", "Größe(GB)" }, { "colFiles", "Dateien" }, { "col48h", "48h(MB)" }, { "colState", "Status" }, { "colPath", "Hauptpfad (Doppelklick)" },
                { "colCache", "Cache-Eintrag" }, { "colMB", "Größe(MB)" }, { "colFullPath", "Vollständiger Pfad (Doppelklick)" },
                { "colEnv", "Offizielle Variable" }, { "colTarget", "Zielordner" },
                { "logTitle", "Live-Protokoll & SSD-Kamera" }, { "diskIdle", "Physische SSD-Schreibrate: Bereit" }, { "diskPrefix", "Physische SSD-Schreibrate: " },
                { "tagHot", "48h Aktiv" }, { "tagCool", "Statisch" },
                { "helpBody", "AI-NoPoop 3-Schritte-Anleitung:\n1. Scannt automatisch beim Start. Doppelklick öffnet den versteckten Ordner.\n2. Grüner Button löscht nur reine Caches & Logs.\n3. Schritt 3 leitet künftige Modelle/Caches von C: weg." },
                { "updLatest", "Du nutzt bereits die neueste Version ({0})!" }, { "updNew", "Neue Version verfügbar: {0} (aktuell: {1}).\nGitHub Releases öffnen?" }, { "updErr", "GitHub API nicht erreichbar.\nReleases-Seite im Browser öffnen?" },
                { "cleanConfirm", "Bis zu {0} MB reine Caches sicher bereinigen?\nLogins, Chats, Modelle und Code bleiben unberührt." },
                { "cleanDone", "Bereinigung abgeschlossen!\nFreigegeben: {0} MB\nFreier C:-Speicher: {1} GB -> {2} GB" }
            }}
        };

        public static void DetectSystemLanguage()
        {
            string iso = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName.ToLowerInvariant();
            CurrentLang = Dict.ContainsKey(iso) ? iso : "en";
        }

        public static string T(string key)
        {
            Dictionary<string, string> d;
            if (Dict.TryGetValue(CurrentLang, out d) && d.ContainsKey(key)) return d[key];
            if (Dict["en"].ContainsKey(key)) return Dict["en"][key];
            return key;
        }
    }

    public static class CoreEngine
    {
        public const string Version = "1.4.0";
        public static readonly string UserHome = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
        public static readonly string LocalApp = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
        public static readonly string RoamApp  = Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);
        public static readonly string AppDataDir = Path.Combine(LocalApp, "AI-NoPoop");

        public static bool IsSafeToClean(string targetPath)
        {
            if (string.IsNullOrWhiteSpace(targetPath)) return false;
            string norm = targetPath.TrimEnd('\\', '/').ToLowerInvariant();
            if (norm.Length <= 2 || (norm.Length == 2 && norm[1] == ':')) return false;
            string[] segs = norm.Split(new[] { '\\' }, StringSplitOptions.RemoveEmptyEntries);
            if (segs.Length < 3) return false;

            string[] forbidden = {
                UserHome.TrimEnd('\\').ToLowerInvariant(),
                LocalApp.TrimEnd('\\').ToLowerInvariant(),
                RoamApp.TrimEnd('\\').ToLowerInvariant(),
                Environment.GetFolderPath(Environment.SpecialFolder.Windows).TrimEnd('\\').ToLowerInvariant(),
                @"c:\program files", @"c:\program files (x86)", @"c:\users"
            };
            return !forbidden.Contains(norm);
        }

        private static List<string> FindPackages(params string[] prefixes)
        {
            var res = new List<string>();
            string root = Path.Combine(LocalApp, "Packages");
            if (!Directory.Exists(root)) return res;
            try
            {
                foreach (var dir in Directory.GetDirectories(root))
                {
                    string name = Path.GetFileName(dir);
                    foreach (var p in prefixes)
                    {
                        if (name.StartsWith(p, StringComparison.OrdinalIgnoreCase)) { res.Add(dir); break; }
                    }
                }
            }
            catch { }
            return res;
        }

        private static List<string> FindExtraDrives(params string[] folderNames)
        {
            var res = new List<string>();
            foreach (var d in DriveInfo.GetDrives())
            {
                try
                {
                    if (!d.IsReady || d.DriveType != DriveType.Fixed) continue;
                    if (d.Name.StartsWith("C:", StringComparison.OrdinalIgnoreCase)) continue;
                    foreach (var fn in folderNames)
                    {
                        string cand = Path.Combine(d.RootDirectory.FullName, fn);
                        if (Directory.Exists(cand)) res.Add(cand);
                    }
                }
                catch { }
            }
            return res;
        }

        public static void ScanDirectoryRecursive(string root, DateTime cutoff48h, out long totalBytes, out int fileCount, out long mod48Bytes, out int mod48Files)
        {
            totalBytes = 0; fileCount = 0; mod48Bytes = 0; mod48Files = 0;
            if (string.IsNullOrEmpty(root) || !Directory.Exists(root)) return;

            var stack = new Stack<string>();
            stack.Push(root);
            while (stack.Count > 0)
            {
                string current = stack.Pop();
                try
                {
                    foreach (string f in Directory.GetFiles(current))
                    {
                        try
                        {
                            var fi = new FileInfo(f);
                            totalBytes += fi.Length;
                            fileCount++;
                            if (fi.LastWriteTime >= cutoff48h) { mod48Bytes += fi.Length; mod48Files++; }
                        }
                        catch { }
                    }
                    foreach (string sub in Directory.GetDirectories(current))
                    {
                        try
                        {
                            var di = new DirectoryInfo(sub);
                            if ((di.Attributes & FileAttributes.ReparsePoint) != 0) continue;
                            stack.Push(sub);
                        }
                        catch { }
                    }
                }
                catch { }
            }
        }

        public static List<Tuple<string, string>> GetGreenCacheTargets()
        {
            var raw = new List<Tuple<string, string>>
            {
                Tuple.Create("Chrome Cache",          Path.Combine(LocalApp, @"Google\Chrome\User Data\Default\Cache")),
                Tuple.Create("Chrome Code Cache",     Path.Combine(LocalApp, @"Google\Chrome\User Data\Default\Code Cache")),
                Tuple.Create("Edge Cache",            Path.Combine(LocalApp, @"Microsoft\Edge\User Data\Default\Cache")),
                Tuple.Create("Edge Code Cache",       Path.Combine(LocalApp, @"Microsoft\Edge\User Data\Default\Code Cache")),
                Tuple.Create("Antigravity Cache",     Path.Combine(RoamApp,  @"Antigravity\Cache")),
                Tuple.Create("Antigravity Code Cache",Path.Combine(RoamApp,  @"Antigravity\Code Cache")),
                Tuple.Create("Cursor Cache",          Path.Combine(RoamApp,  @"Cursor\Cache")),
                Tuple.Create("Cursor Code Cache",     Path.Combine(RoamApp,  @"Cursor\Code Cache")),
                Tuple.Create("Windsurf Cache",        Path.Combine(RoamApp,  @"Windsurf\Cache")),
                Tuple.Create("Trae Cache",            Path.Combine(RoamApp,  @"Trae\Cache")),
                Tuple.Create("VS Code Cache",         Path.Combine(RoamApp,  @"Code\Cache")),
                Tuple.Create("VS Code CachedData",    Path.Combine(RoamApp,  @"Code\CachedData")),
                Tuple.Create("Claude Cache",          Path.Combine(RoamApp,  @"Claude\Cache")),
                Tuple.Create("Gemini Desktop Cache",  Path.Combine(RoamApp,  @"gemini\Cache")),
                Tuple.Create("Gemini Code Cache",     Path.Combine(RoamApp,  @"gemini\Code Cache")),
                Tuple.Create("WorkBuddy Logs",        Path.Combine(UserHome, @".workbuddy\logs")),
                Tuple.Create("WorkBuddy Traces",      Path.Combine(UserHome, @".workbuddy\traces")),
                Tuple.Create("WorkBuddy Cache",       Path.Combine(UserHome, @".workbuddy\cache")),
                Tuple.Create("pip Default Cache",     Path.Combine(LocalApp, @"pip\cache")),
                Tuple.Create("uv Default Cache",      Path.Combine(LocalApp, @"uv\cache")),
                Tuple.Create("npm Default Cache",     Path.Combine(LocalApp, @"npm-cache")),
                Tuple.Create("Windows Temp",          Path.Combine(LocalApp, @"Temp"))
            };

            string pipC = Environment.GetEnvironmentVariable("PIP_CACHE_DIR", EnvironmentVariableTarget.User);
            string uvC  = Environment.GetEnvironmentVariable("UV_CACHE_DIR", EnvironmentVariableTarget.User);
            string npmC = Environment.GetEnvironmentVariable("NPM_CONFIG_CACHE", EnvironmentVariableTarget.User);
            if (!string.IsNullOrWhiteSpace(pipC)) raw.Add(Tuple.Create("Custom pip Cache", pipC));
            if (!string.IsNullOrWhiteSpace(uvC))  raw.Add(Tuple.Create("Custom uv Cache", uvC));
            if (!string.IsNullOrWhiteSpace(npmC)) raw.Add(Tuple.Create("Custom npm Cache", npmC));

            var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            var dedup = new List<Tuple<string, string>>();
            foreach (var item in raw)
            {
                if (!IsSafeToClean(item.Item2)) continue;
                string norm = item.Item2.TrimEnd('\\');
                if (seen.Add(norm)) dedup.Add(item);
            }
            return dedup;
        }

        public static AuditResult RunAudit()
        {
            DateTime cutoff = DateTime.Now.AddHours(-48);
            string ollamaEnv = Environment.GetEnvironmentVariable("OLLAMA_MODELS", EnvironmentVariableTarget.User);
            string hfEnv     = Environment.GetEnvironmentVariable("HF_HOME", EnvironmentVariableTarget.User);
            string pwEnv     = Environment.GetEnvironmentVariable("PLAYWRIGHT_BROWSERS_PATH", EnvironmentVariableTarget.User);

            var ledger = new Dictionary<string, List<string>>
            {
                { "Antigravity", new List<string> { Path.Combine(UserHome, ".gemini"), Path.Combine(LocalApp, @"Programs\antigravity"), Path.Combine(RoamApp, "Antigravity"), Path.Combine(LocalApp, "antigravity-updater"), Path.Combine(LocalApp, "agy") } },
                { "Cursor", new List<string> { Path.Combine(UserHome, ".cursor"), Path.Combine(LocalApp, @"Programs\cursor"), Path.Combine(RoamApp, "Cursor"), Path.Combine(LocalApp, "cursor-updater") } },
                { "Windsurf", new List<string> { Path.Combine(UserHome, ".codeium"), Path.Combine(LocalApp, @"Programs\Windsurf"), Path.Combine(RoamApp, "Windsurf") } },
                { "Trae", new List<string> { Path.Combine(UserHome, ".trae"), Path.Combine(LocalApp, @"Programs\Trae"), Path.Combine(RoamApp, "Trae") } },
                { "VS Code & Copilot", new List<string> { Path.Combine(UserHome, ".vscode"), Path.Combine(RoamApp, "Code"), Path.Combine(UserHome, ".aitk") } },
                { "OpenAI ChatGPT / Codex", new List<string> { Path.Combine(UserHome, ".codex"), Path.Combine(LocalApp, "OpenAI"), Path.Combine(RoamApp, "OpenAI") }.Concat(FindPackages("OpenAI.ChatGPT", "OpenAI.Codex")).ToList() },
                { "Claude Desktop / Code", new List<string> { Path.Combine(UserHome, ".claude"), Path.Combine(UserHome, ".claude-web-profile"), Path.Combine(RoamApp, "Claude"), Path.Combine(LocalApp, "AnthropicClaude") }.Concat(FindPackages("Claude")).ToList() },
                { "Google & Gemini", new List<string> { Path.Combine(LocalApp, @"Google\Google"), Path.Combine(LocalApp, @"Google\Gemini"), Path.Combine(RoamApp, "gemini") } },
                { "WorkBuddy / CodeBuddy", new List<string> { Path.Combine(UserHome, ".workbuddy"), Path.Combine(UserHome, "WorkBuddy"), Path.Combine(LocalApp, "WorkBuddy"), Path.Combine(LocalApp, "WorkBuddyExtension"), Path.Combine(UserHome, ".codebuddy") }.Concat(FindExtraDrives("workbuddy", "work Buddy", "WorkBuddyData")).ToList() },
                { "Ollama Local LLMs", new List<string> { Path.Combine(UserHome, ".ollama"), Path.Combine(LocalApp, "Ollama"), ollamaEnv }.Concat(FindExtraDrives("ollama", "ollama model", "OllamaModels")).ToList() },
                { "LM Studio / Jan / AnythingLLM", new List<string> { Path.Combine(UserHome, ".lmstudio"), Path.Combine(UserHome, @".cache\lm-studio"), Path.Combine(RoamApp, "LM Studio"), Path.Combine(UserHome, "jan"), Path.Combine(RoamApp, "anythingllm-desktop") } },
                { "HuggingFace & PyTorch", new List<string> { Path.Combine(UserHome, @".cache\huggingface"), Path.Combine(UserHome, @".cache\torch"), hfEnv } },
                { "Cherry Studio / Chatbox", new List<string> { Path.Combine(RoamApp, "CherryStudio"), Path.Combine(RoamApp, "xyz.chatboxapp.app") } },
                { "Doubao (豆包)", new List<string> { Path.Combine(LocalApp, "Doubao"), Path.Combine(RoamApp, "Doubao") } },
                { "Kimi / Qwen / DeepSeek", new List<string> { Path.Combine(UserHome, ".kimi-work"), Path.Combine(RoamApp, "Kimi"), Path.Combine(RoamApp, "Qwen"), Path.Combine(UserHome, ".dsh"), Path.Combine(RoamApp, "@deepseek-ai") }.Concat(FindExtraDrives("deepharness")).ToList() },
                { "ima.copilot / OpenFilm", new List<string> { Path.Combine(LocalApp, "ima.copilot"), Path.Combine(RoamApp, "OpenFilm"), Path.Combine(UserHome, ".openfilm") }.Concat(FindExtraDrives("ima.copilot", "openfilm")).ToList() },
                { "Playwright AI Browsers", new List<string> { Path.Combine(LocalApp, "ms-playwright"), pwEnv } },
                { "Other AI (Speechify/Aider/Agents)", new List<string> { Path.Combine(UserHome, ".speechify"), Path.Combine(UserHome, ".continue"), Path.Combine(UserHome, ".aider"), Path.Combine(UserHome, ".agents") } }
            };

            var appRows = new List<AppRow>();
            long grandBytes = 0;
            int hotCount = 0;

            foreach (var kv in ledger)
            {
                var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                long ab = 0, am = 0, biggestB = -1;
                int af = 0, amf = 0;
                string biggestPath = "";
                var details = new List<PathDetail>();

                foreach (string p in kv.Value)
                {
                    if (string.IsNullOrWhiteSpace(p)) continue;
                    string norm = p.TrimEnd('\\');
                    if (!seen.Add(norm) || !Directory.Exists(norm)) continue;

                    long b, m; int f, mf;
                    ScanDirectoryRecursive(norm, cutoff, out b, out f, out m, out mf);
                    if (b > 0 || f > 0)
                    {
                        ab += b; af += f; am += m; amf += mf;
                        if (b > biggestB) { biggestB = b; biggestPath = norm; }
                        details.Add(new PathDetail { Path = norm, MB = Math.Round(b / 1048576.0, 1), Files = f, Mod48MB = Math.Round(m / 1048576.0, 1) });
                    }
                }

                if (ab > 0 || af > 0)
                {
                    grandBytes += ab;
                    bool hot = (am >= 20L * 1048576L || amf >= 50);
                    if (hot) hotCount++;
                    appRows.Add(new AppRow
                    {
                        Software = kv.Key,
                        TotalGB = Math.Round(ab / 1073741824.0, 2),
                        TotalMB = Math.Round(ab / 1048576.0, 1),
                        Files = af,
                        Mod48MB = Math.Round(am / 1048576.0, 1),
                        IsHot = hot,
                        SneakyTag = hot ? I18n.T("tagHot") : I18n.T("tagCool"),
                        MainPath = biggestPath,
                        Details = details
                    });
                }
            }

            var cacheRows = new List<CacheRow>();
            long cleanBytes = 0;
            foreach (var c in GetGreenCacheTargets())
            {
                if (!Directory.Exists(c.Item2)) continue;
                long b, m; int f, mf;
                ScanDirectoryRecursive(c.Item2, cutoff, out b, out f, out m, out mf);
                if (b > 0)
                {
                    cleanBytes += b;
                    cacheRows.Add(new CacheRow { Name = c.Item1, SizeMB = Math.Round(b / 1048576.0, 1), Files = f, Path = c.Item2 });
                }
            }

            return new AuditResult
            {
                Apps = appRows.OrderByDescending(x => x.TotalMB).ToList(),
                Caches = cacheRows.OrderByDescending(x => x.SizeMB).ToList(),
                GrandGB = Math.Round(grandBytes / 1073741824.0, 2),
                HotCount = hotCount,
                CleanMB = Math.Round(cleanBytes / 1048576.0, 1),
                ScannedAt = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
            };
        }

        public static long WipeDirectoryContentsSafe(string dirPath)
        {
            if (!IsSafeToClean(dirPath) || !Directory.Exists(dirPath)) return 0;
            long before, m; int f, mf;
            ScanDirectoryRecursive(dirPath, DateTime.MinValue, out before, out f, out m, out mf);
            foreach (string file in Directory.GetFiles(dirPath)) { try { File.Delete(file); } catch { } }
            foreach (string sub in Directory.GetDirectories(dirPath)) { try { Directory.Delete(sub, true); } catch { } }
            long after;
            ScanDirectoryRecursive(dirPath, DateTime.MinValue, out after, out f, out m, out mf);
            return Math.Max(0, before - after);
        }

        public static void RunHeadlessAutoWipe(int thresholdMB)
        {
            Directory.CreateDirectory(AppDataDir);
            string logFile = Path.Combine(AppDataDir, "autowipe.log");
            string ts = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss");
            var targets = GetGreenCacheTargets();
            long totalBytes = 0;
            foreach (var t in targets)
            {
                if (!Directory.Exists(t.Item2)) continue;
                long b, m; int f, mf;
                ScanDirectoryRecursive(t.Item2, DateTime.MinValue, out b, out f, out m, out mf);
                totalBytes += b;
            }
            double totalMB = Math.Round(totalBytes / 1048576.0, 1);
            if (totalMB < thresholdMB)
            {
                File.AppendAllText(logFile, string.Format("[{0}] [AutoWipe] {1} MB < {2} MB, skipped.\r\n", ts, totalMB, thresholdMB), Encoding.UTF8);
                return;
            }
            long freed = 0;
            foreach (var t in targets) freed += WipeDirectoryContentsSafe(t.Item2);
            File.AppendAllText(logFile, string.Format("[{0}] [AutoWipe] Triggered ({1} MB >= {2} MB), freed {3} MB.\r\n", ts, totalMB, thresholdMB, Math.Round(freed / 1048576.0, 1)), Encoding.UTF8);
        }

        public static string ExportHtmlReport(AuditResult data)
        {
            double maxMB = data.Apps.Count > 0 ? Math.Max(1.0, data.Apps.Max(a => a.TotalMB)) : 1.0;
            var cards = new StringBuilder();
            var share = new StringBuilder();
            share.AppendLine(string.Format("AI-NoPoop v{0} Report: {1} AI apps using {2} GB ({3} active in 48h), {4} MB safe cleanable!",
                Version, data.Apps.Count, data.GrandGB, data.HotCount, data.CleanMB));

            int rank = 1;
            foreach (var app in data.Apps)
            {
                double pct = Math.Min(100.0, Math.Round((app.TotalMB / maxMB) * 100.0, 1));
                string st = app.IsHot ? "hot" : "cool";
                string badge = app.IsHot
                    ? string.Format("<span class='badge hot'>{0} · {1} MB</span>", WebUtility.HtmlEncode(I18n.T("tagHot")), app.Mod48MB)
                    : string.Format("<span class='badge cool'>{0}</span>", WebUtility.HtmlEncode(I18n.T("tagCool")));
                if (rank <= 5) { share.AppendLine(string.Format("{0}. {1}: {2} GB ({3} files)", rank++, app.Software, app.TotalGB, app.Files)); }

                var lis = new StringBuilder();
                foreach (var d in app.Details)
                {
                    string m48 = d.Mod48MB > 0 ? string.Format(" · 48h: {0} MB", d.Mod48MB) : "";
                    lis.AppendFormat("<li><code>{0}</code> <span>{1} MB · {2} files{3}</span></li>", WebUtility.HtmlEncode(d.Path), d.MB, d.Files, m48);
                }
                cards.AppendFormat(
                    "<details class='app-card' data-status='{0}' data-name='{1}'><summary><div class='row-top'><div class='app-title'>{1} {2}</div><div class='app-size'>{3} GB <small>({4} MB · {5} files)</small></div></div><div class='bar-bg'><div class='bar-fill {0}' style='width:{6}%'></div></div></summary><ul class='path-list'>{7}</ul></details>",
                    st, WebUtility.HtmlEncode(app.Software), badge, app.TotalGB, app.TotalMB, app.Files, pct, lis);
            }
            share.Append("https://daguov6-beep.github.io/AI-NoPoop/");

            var cacheLis = new StringBuilder();
            foreach (var c in data.Caches)
                cacheLis.AppendFormat("<li><div><strong>{0}</strong><br><code>{1}</code></div><span class='cache-mb'>{2} MB</span></li>", WebUtility.HtmlEncode(c.Name), WebUtility.HtmlEncode(c.Path), c.SizeMB);

            string shareEscaped = share.ToString().Replace("\\", "\\\\").Replace("'", "\\'").Replace("\r", "").Replace("\n", "\\n");
            var h = new StringBuilder();
            h.Append(@"<!DOCTYPE html><html><head><meta charset='UTF-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>AI-NoPoop Report</title>
<style>
:root{--bg:#0b1120;--surface:#111a2e;--card:#17223b;--border:#263554;--text:#f8fafc;--muted:#94a3b8;--accent:#38bdf8;--danger:#f43f5e;--ok:#22c55e;--code-bg:#090f1d}
body.light{--bg:#f1f5f9;--surface:#fff;--card:#fff;--border:#cbd5e1;--text:#0f172a;--muted:#475569;--accent:#0284c7;--danger:#e11d48;--ok:#16a34a;--code-bg:#f8fafc}
*{box-sizing:border-box}body{margin:0;padding:28px 16px 48px;background:var(--bg);color:var(--text);font-family:'Segoe UI','Microsoft YaHei',sans-serif}
.wrap{max-width:960px;margin:0 auto}.hero{display:flex;align-items:center;justify-content:space-between;gap:16px;flex-wrap:wrap;background:var(--surface);border:1px solid var(--border);border-radius:18px;padding:20px 24px;margin-bottom:18px}
.btn{border:1px solid var(--border);background:var(--card);color:var(--text);padding:9px 14px;border-radius:10px;cursor:pointer;font-size:13px;font-weight:600}
.btn.primary{background:linear-gradient(135deg,#0ea5e9,#2563eb);border:none;color:#fff}
.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:14px;margin-bottom:18px}
.stat{background:var(--surface);border:1px solid var(--border);border-radius:14px;padding:16px 18px}.stat .label{color:var(--muted);font-size:12px;margin-bottom:4px}.stat .val{font-size:26px;font-weight:800;color:var(--accent)}.stat .val.hot{color:var(--danger)}.stat .val.ok{color:var(--ok)}
.app-card{background:var(--card);border:1px solid var(--border);border-radius:14px;padding:14px 18px;margin-bottom:10px}.app-card summary{cursor:pointer;list-style:none}
.row-top{display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap;margin-bottom:9px}.app-title{font-weight:700;font-size:15px}
.badge{font-size:11px;padding:2px 8px;border-radius:999px;font-weight:600;margin-left:6px}.badge.hot{background:rgba(244,63,94,.18);color:#fb7185}.badge.cool{background:rgba(34,197,94,.16);color:#4ade80}
.bar-bg{height:8px;background:var(--code-bg);border-radius:999px;overflow:hidden}.bar-fill{height:100%;background:linear-gradient(90deg,#38bdf8,#6366f1)}.bar-fill.hot{background:linear-gradient(90deg,#fb923c,#f43f5e)}
.path-list{margin:10px 0 0;padding:10px 0 0;border-top:1px dashed var(--border);list-style:none}.path-list li{display:flex;justify-content:space-between;gap:10px;padding:4px 0;font-size:12.5px;color:var(--muted);flex-wrap:wrap}
.path-list code{background:var(--code-bg);padding:2px 6px;border-radius:6px;color:var(--accent);word-break:break-all}
.cache-box{background:var(--card);border:1px solid var(--border);border-radius:14px;padding:16px 20px;margin-top:18px}.cache-list{list-style:none;margin:0;padding:0}
.cache-list li{display:flex;justify-content:space-between;align-items:center;padding:8px 0;border-bottom:1px dashed var(--border)}.cache-mb{font-weight:800;color:var(--ok)}
</style></head><body><div class='wrap'>");
            h.AppendFormat("<div class='hero'><div><h1 style='margin:0 0 6px;font-size:22px'>{0}</h1><p style='margin:0;color:var(--muted);font-size:13px'>v{1} · {2} · 100% Offline</p></div>", WebUtility.HtmlEncode(I18n.T("heroTitle")), Version, data.ScannedAt);
            h.Append("<div style='display:flex;gap:8px'><button class='btn' onclick=\"document.body.classList.toggle('light')\">Light / Dark</button><button class='btn primary' id='cb' onclick='cp()'>Copy Anonymized Summary</button></div></div>");
            h.AppendFormat("<div class='stats'><div class='stat'><div class='label'>{0}</div><div class='val'>{4}</div></div><div class='stat'><div class='label'>{1}</div><div class='val'>{5} GB</div></div><div class='stat'><div class='label'>{2}</div><div class='val hot'>{6}</div></div><div class='stat'><div class='label'>{3}</div><div class='val ok'>{7} MB</div></div></div>",
                WebUtility.HtmlEncode(I18n.T("kpi1")), WebUtility.HtmlEncode(I18n.T("kpi2")), WebUtility.HtmlEncode(I18n.T("kpi3")), WebUtility.HtmlEncode(I18n.T("kpi4")),
                data.Apps.Count, data.GrandGB, data.HotCount, data.CleanMB);
            h.Append(cards.ToString());
            h.AppendFormat("<div class='cache-box'><h3 style='margin:0 0 10px;font-size:15px'>{0}</h3><ul class='cache-list'>", WebUtility.HtmlEncode(I18n.T("tab2")));
            h.Append(cacheLis.ToString());
            h.Append("</ul></div></div><script>const st='");
            h.Append(shareEscaped);
            h.Append("';function cp(){navigator.clipboard.writeText(st).then(()=>{const b=document.getElementById('cb');b.textContent='Copied!';setTimeout(()=>b.textContent='Copy Anonymized Summary',2000);});}</script></body></html>");

            Directory.CreateDirectory(AppDataDir);
            string outPath = Path.Combine(AppDataDir, "AI-NoPoop-Report.html");
            File.WriteAllText(outPath, h.ToString(), Encoding.UTF8);
            return outPath;
        }
    }

    public class Program
    {
        private static Window _win;
        private static ComboBox _cmbLang;
        private static TextBlock _txtHeroTitle, _txtHeroSub, _txtStatus, _txtGuide, _txtSideHeader, _txtLogTitle, _txtDiskSpeed;
        private static TextBlock _lblKpi1, _lblKpi2, _lblKpi3, _lblKpi4, _kpiApps, _kpiTotal, _kpiHot, _kpiClean;
        private static TextBlock _b1t, _b1s, _b2t, _b2s, _b3t, _b3s, _b4t, _b4s, _b5t, _b5s, _b6t, _b6s;
        private static System.Windows.Documents.Run _runSafeBadge, _runSafeNote;
        private static Button _btnScan, _btnClean, _btnHub, _btnWatch, _btnSchedule, _btnReport, _btnHelp, _btnUpdate, _btnGitHub;
        private static TabItem _tab1, _tab2, _tab3;
        private static DataGrid _gridApps, _gridCaches, _gridHub;
        private static TabControl _tabs;
        private static TextBox _txtLog;

        private static AuditResult _lastAudit;
        private static bool _watchOn = false;
        private static DispatcherTimer _watchTimer;
        private static PerformanceCounter _diskCounter;
        private static DateTime _camMark;

        private const string WindowXaml = @"
<Window xmlns='http://schemas.microsoft.com/winfx/2006/xaml/presentation'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='AI-NoPoop v1.4.0'
        Width='1160' Height='765' MinWidth='960' MinHeight='640'
        WindowStartupLocation='CenterScreen'
        Background='#0B1120' Foreground='#F8FAFC'
        FontFamily='Segoe UI, Microsoft YaHei UI'>
  <Window.Resources>
    <Style x:Key='SideBtn' TargetType='Button'>
      <Setter Property='Background' Value='#17223B'/>
      <Setter Property='Foreground' Value='#E2E8F0'/>
      <Setter Property='BorderBrush' Value='#263554'/>
      <Setter Property='BorderThickness' Value='1'/>
      <Setter Property='Padding' Value='12,9'/>
      <Setter Property='Margin' Value='0,0,0,9'/>
      <Setter Property='HorizontalContentAlignment' Value='Left'/>
      <Setter Property='Cursor' Value='Hand'/>
      <Setter Property='Template'>
        <Setter.Value>
          <ControlTemplate TargetType='Button'>
            <Border x:Name='bd' Background='{TemplateBinding Background}' BorderBrush='{TemplateBinding BorderBrush}'
                    BorderThickness='{TemplateBinding BorderThickness}' CornerRadius='10' Padding='{TemplateBinding Padding}'>
              <ContentPresenter HorizontalAlignment='{TemplateBinding HorizontalContentAlignment}' VerticalAlignment='Center'/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property='IsMouseOver' Value='True'>
                <Setter TargetName='bd' Property='Background' Value='#1E3054'/>
                <Setter TargetName='bd' Property='BorderBrush' Value='#38BDF8'/>
              </Trigger>
              <Trigger Property='IsEnabled' Value='False'>
                <Setter TargetName='bd' Property='Opacity' Value='0.45'/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key='PrimaryBtn' TargetType='Button' BasedOn='{StaticResource SideBtn}'>
      <Setter Property='Background' Value='#0284C7'/>
      <Setter Property='BorderBrush' Value='#38BDF8'/>
      <Setter Property='Foreground' Value='#FFFFFF'/>
    </Style>
    <Style x:Key='GreenBtn' TargetType='Button' BasedOn='{StaticResource SideBtn}'>
      <Setter Property='Background' Value='#15803D'/>
      <Setter Property='BorderBrush' Value='#22C55E'/>
      <Setter Property='Foreground' Value='#FFFFFF'/>
    </Style>
    <Style x:Key='Card' TargetType='Border'>
      <Setter Property='Background' Value='#111A2E'/>
      <Setter Property='BorderBrush' Value='#263554'/>
      <Setter Property='BorderThickness' Value='1'/>
      <Setter Property='CornerRadius' Value='14'/>
      <Setter Property='Padding' Value='16,13'/>
    </Style>
    <Style TargetType='DataGrid'>
      <Setter Property='Background' Value='#111A2E'/>
      <Setter Property='Foreground' Value='#F8FAFC'/>
      <Setter Property='BorderBrush' Value='#263554'/>
      <Setter Property='BorderThickness' Value='1'/>
      <Setter Property='RowBackground' Value='#111A2E'/>
      <Setter Property='AlternatingRowBackground' Value='#16213A'/>
      <Setter Property='GridLinesVisibility' Value='Horizontal'/>
      <Setter Property='HorizontalGridLinesBrush' Value='#1E293B'/>
      <Setter Property='HeadersVisibility' Value='Column'/>
      <Setter Property='AutoGenerateColumns' Value='False'/>
      <Setter Property='IsReadOnly' Value='True'/>
      <Setter Property='SelectionMode' Value='Single'/>
      <Setter Property='RowHeight' Value='34'/>
      <Setter Property='FontSize' Value='13'/>
    </Style>
    <Style TargetType='DataGridColumnHeader'>
      <Setter Property='Background' Value='#0F172A'/>
      <Setter Property='Foreground' Value='#94A3B8'/>
      <Setter Property='FontWeight' Value='Bold'/>
      <Setter Property='Padding' Value='10,9'/>
      <Setter Property='BorderBrush' Value='#263554'/>
      <Setter Property='BorderThickness' Value='0,0,0,1'/>
    </Style>
    <Style TargetType='DataGridCell'>
      <Setter Property='Padding' Value='10,6'/>
      <Setter Property='BorderThickness' Value='0'/>
      <Setter Property='VerticalAlignment' Value='Center'/>
      <Style.Triggers>
        <Trigger Property='IsSelected' Value='True'>
          <Setter Property='Background' Value='#1E3A5F'/>
          <Setter Property='Foreground' Value='#FFFFFF'/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style TargetType='TabItem'>
      <Setter Property='Foreground' Value='#94A3B8'/>
      <Setter Property='FontSize' Value='13.5'/>
      <Setter Property='FontWeight' Value='SemiBold'/>
      <Setter Property='Padding' Value='14,8'/>
      <Setter Property='Cursor' Value='Hand'/>
      <Setter Property='Template'>
        <Setter.Value>
          <ControlTemplate TargetType='TabItem'>
            <Border x:Name='tb' Background='#111A2E' BorderBrush='#263554' BorderThickness='1' CornerRadius='10,10,0,0' Margin='0,0,6,0' Padding='{TemplateBinding Padding}'>
              <ContentPresenter ContentSource='Header' HorizontalAlignment='Center' VerticalAlignment='Center'/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property='IsSelected' Value='True'>
                <Setter TargetName='tb' Property='Background' Value='#1D4ED8'/>
                <Setter TargetName='tb' Property='BorderBrush' Value='#38BDF8'/>
                <Setter Property='Foreground' Value='#FFFFFF'/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid Margin='18'>
    <Grid.RowDefinitions>
      <RowDefinition Height='Auto'/>
      <RowDefinition Height='Auto'/>
      <RowDefinition Height='*'/>
      <RowDefinition Height='136'/>
    </Grid.RowDefinitions>

    <Border Grid.Row='0' Background='#111A2E' BorderBrush='#263554' BorderThickness='1' CornerRadius='16' Padding='16,13' Margin='0,0,0,14'>
      <Grid>
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width='Auto'/>
          <ColumnDefinition Width='*'/>
          <ColumnDefinition Width='Auto'/>
        </Grid.ColumnDefinitions>
        <Viewbox Width='46' Height='46' Margin='0,0,14,0'>
          <Canvas Width='100' Height='100'>
            <Border Width='100' Height='100' CornerRadius='22' Background='#1E293B' BorderBrush='#334155' BorderThickness='3'/>
            <Path Data='M50,24 C56,24 60,30 56,35 C63,36 68,42 64,48 C72,50 76,58 72,64 C78,67 79,76 71,80 C64,84 36,84 29,80 C21,76 22,67 28,64 C24,58 28,50 36,48 C32,42 37,36 44,35 C44,30 46,24 50,24 Z' Fill='#8B4F24'/>
            <Ellipse Canvas.Left='39' Canvas.Top='52' Width='8' Height='8' Fill='#FFFFFF'/>
            <Ellipse Canvas.Left='53' Canvas.Top='52' Width='8' Height='8' Fill='#FFFFFF'/>
            <Ellipse Canvas.Left='41' Canvas.Top='54' Width='4' Height='4' Fill='#0F172A'/>
            <Ellipse Canvas.Left='55' Canvas.Top='54' Width='4' Height='4' Fill='#0F172A'/>
            <Ellipse Canvas.Left='12' Canvas.Top='12' Width='76' Height='76' Stroke='#EF4444' StrokeThickness='8'/>
            <Line X1='24' Y1='24' X2='76' Y2='76' Stroke='#EF4444' StrokeThickness='8' StrokeStartLineCap='Round' StrokeEndLineCap='Round'/>
          </Canvas>
        </Viewbox>
        <StackPanel Grid.Column='1' VerticalAlignment='Center'>
          <TextBlock x:Name='TxtHeroTitle' FontSize='19.5' FontWeight='Bold' Foreground='#F8FAFC'/>
          <TextBlock x:Name='TxtHeroSub' FontSize='12.2' Foreground='#94A3B8' Margin='0,3,0,0'/>
        </StackPanel>
        <StackPanel Grid.Column='2' Orientation='Horizontal' VerticalAlignment='Center'>
          <Border Background='#090F1D' BorderBrush='#263554' BorderThickness='1' CornerRadius='9' Padding='10,6' Margin='0,0,7,0'>
            <TextBlock x:Name='TxtStatus' FontSize='12' Foreground='#38BDF8' FontWeight='SemiBold'/>
          </Border>
          <ComboBox x:Name='CmbLang' Width='96' Height='31' Margin='0,0,7,0' FontSize='12' VerticalContentAlignment='Center'/>
          <Button x:Name='BtnHelp' Style='{StaticResource SideBtn}' Margin='0,0,7,0' Padding='10,6' FontSize='12'/>
          <Button x:Name='BtnUpdate' Style='{StaticResource SideBtn}' Margin='0,0,7,0' Padding='10,6' FontSize='12'/>
          <Button x:Name='BtnGitHub' Style='{StaticResource SideBtn}' Margin='0' Padding='10,6' FontSize='12'/>
        </StackPanel>
      </Grid>
    </Border>

    <StackPanel Grid.Row='1' Margin='0,0,0,14'>
      <Border Background='#0F2942' BorderBrush='#0284C7' BorderThickness='1' CornerRadius='12' Padding='14,10' Margin='0,0,0,12'>
        <TextBlock x:Name='TxtGuide' FontSize='13' Foreground='#E0F2FE' FontWeight='SemiBold' TextWrapping='Wrap'/>
      </Border>
      <UniformGrid Columns='4'>
        <Border Style='{StaticResource Card}' Margin='0,0,10,0'><StackPanel><TextBlock x:Name='LblKpi1' FontSize='12' Foreground='#94A3B8'/><TextBlock x:Name='KpiApps' Text='--' FontSize='26' FontWeight='ExtraBold' Foreground='#38BDF8' Margin='0,4,0,0'/></StackPanel></Border>
        <Border Style='{StaticResource Card}' Margin='0,0,10,0'><StackPanel><TextBlock x:Name='LblKpi2' FontSize='12' Foreground='#94A3B8'/><TextBlock x:Name='KpiTotal' Text='-- GB' FontSize='26' FontWeight='ExtraBold' Foreground='#F8FAFC' Margin='0,4,0,0'/></StackPanel></Border>
        <Border Style='{StaticResource Card}' Margin='0,0,10,0'><StackPanel><TextBlock x:Name='LblKpi3' FontSize='12' Foreground='#94A3B8'/><TextBlock x:Name='KpiHot' Text='--' FontSize='26' FontWeight='ExtraBold' Foreground='#FB7185' Margin='0,4,0,0'/></StackPanel></Border>
        <Border Style='{StaticResource Card}'><StackPanel><TextBlock x:Name='LblKpi4' FontSize='12' Foreground='#94A3B8'/><TextBlock x:Name='KpiClean' Text='-- MB' FontSize='26' FontWeight='ExtraBold' Foreground='#4ADE80' Margin='0,4,0,0'/></StackPanel></Border>
      </UniformGrid>
    </StackPanel>

    <Grid Grid.Row='2' Margin='0,0,0,12'>
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width='278'/>
        <ColumnDefinition Width='*'/>
      </Grid.ColumnDefinitions>

      <Border Grid.Column='0' Background='#111A2E' BorderBrush='#263554' BorderThickness='1' CornerRadius='14' Padding='14' Margin='0,0,14,0'>
        <DockPanel>
          <StackPanel DockPanel.Dock='Top'>
            <TextBlock x:Name='TxtSideHeader' FontSize='12' Foreground='#38BDF8' FontWeight='Bold' Margin='2,0,0,10'/>
            <Button x:Name='BtnScan' Style='{StaticResource PrimaryBtn}'><StackPanel><TextBlock x:Name='B1t' FontSize='13.2' FontWeight='Bold'/><TextBlock x:Name='B1s' FontSize='11' Foreground='#DBEAFE' Margin='0,2,0,0'/></StackPanel></Button>
            <Button x:Name='BtnClean' Style='{StaticResource GreenBtn}'><StackPanel><TextBlock x:Name='B2t' FontSize='13.2' FontWeight='Bold'/><TextBlock x:Name='B2s' FontSize='11' Foreground='#DCFCE7' Margin='0,2,0,0'/></StackPanel></Button>
            <Button x:Name='BtnHub' Style='{StaticResource SideBtn}'><StackPanel><TextBlock x:Name='B3t' FontSize='13.2' FontWeight='Bold'/><TextBlock x:Name='B3s' FontSize='11' Foreground='#94A3B8' Margin='0,2,0,0'/></StackPanel></Button>
            <Button x:Name='BtnWatch' Style='{StaticResource SideBtn}'><StackPanel><TextBlock x:Name='B4t' FontSize='13.2' FontWeight='Bold'/><TextBlock x:Name='B4s' FontSize='11' Foreground='#94A3B8' Margin='0,2,0,0'/></StackPanel></Button>
            <Button x:Name='BtnSchedule' Style='{StaticResource SideBtn}'><StackPanel><TextBlock x:Name='B5t' FontSize='13.2' FontWeight='Bold'/><TextBlock x:Name='B5s' FontSize='11' Foreground='#94A3B8' Margin='0,2,0,0'/></StackPanel></Button>
            <Button x:Name='BtnReport' Style='{StaticResource SideBtn}' Margin='0'><StackPanel><TextBlock x:Name='B6t' FontSize='13.2' FontWeight='Bold'/><TextBlock x:Name='B6s' FontSize='11' Foreground='#94A3B8' Margin='0,2,0,0'/></StackPanel></Button>
          </StackPanel>
          <Border DockPanel.Dock='Bottom' VerticalAlignment='Bottom' Background='#090F1D' BorderBrush='#1E293B' BorderThickness='1' CornerRadius='10' Padding='10'>
            <TextBlock TextWrapping='Wrap' FontSize='11.5' Foreground='#94A3B8'>
              <Run x:Name='RunSafeBadge' Foreground='#4ADE80' FontWeight='Bold'/>
              <Run x:Name='RunSafeNote'/>
            </TextBlock>
          </Border>
        </DockPanel>
      </Border>

      <TabControl Grid.Column='1' x:Name='MainTabs' Background='Transparent' BorderThickness='0'>
        <TabItem x:Name='Tab1'>
          <DataGrid x:Name='GridApps' Margin='0,4,0,0'>
            <DataGrid.Columns>
              <DataGridTextColumn Binding='{Binding Software}' Width='210'/>
              <DataGridTextColumn Binding='{Binding TotalGB}' Width='85'/>
              <DataGridTextColumn Binding='{Binding Files}' Width='80'/>
              <DataGridTextColumn Binding='{Binding Mod48MB}' Width='95'/>
              <DataGridTextColumn Binding='{Binding SneakyTag}' Width='115'/>
              <DataGridTextColumn Binding='{Binding MainPath}' Width='*'/>
            </DataGrid.Columns>
          </DataGrid>
        </TabItem>
        <TabItem x:Name='Tab2'>
          <DataGrid x:Name='GridCaches' Margin='0,4,0,0'>
            <DataGrid.Columns>
              <DataGridTextColumn Binding='{Binding Name}' Width='210'/>
              <DataGridTextColumn Binding='{Binding SizeMB}' Width='90'/>
              <DataGridTextColumn Binding='{Binding Files}' Width='85'/>
              <DataGridTextColumn Binding='{Binding Path}' Width='*'/>
            </DataGrid.Columns>
          </DataGrid>
        </TabItem>
        <TabItem x:Name='Tab3'>
          <DataGrid x:Name='GridHub' Margin='0,4,0,0'>
            <DataGrid.Columns>
              <DataGridTextColumn Binding='{Binding EnvVar}' Width='210'/>
              <DataGridTextColumn Binding='{Binding Target}' Width='*'/>
              <DataGridTextColumn Binding='{Binding Status}' Width='90'/>
              <DataGridTextColumn Binding='{Binding SizeMB}' Width='100'/>
            </DataGrid.Columns>
          </DataGrid>
        </TabItem>
      </TabControl>
    </Grid>

    <Border Grid.Row='3' Background='#090F1D' BorderBrush='#263554' BorderThickness='1' CornerRadius='12' Padding='12'>
      <DockPanel>
        <Grid DockPanel.Dock='Top' Margin='0,0,0,6'>
          <TextBlock x:Name='TxtLogTitle' FontSize='12' Foreground='#64748B' FontWeight='Bold'/>
          <TextBlock x:Name='TxtDiskSpeed' HorizontalAlignment='Right' FontSize='12' Foreground='#38BDF8' FontWeight='SemiBold'/>
        </Grid>
        <TextBox x:Name='TxtLog' Background='Transparent' Foreground='#CBD5E1' BorderThickness='0' IsReadOnly='True'
                 VerticalScrollBarVisibility='Auto' TextWrapping='Wrap' FontFamily='Consolas, Microsoft YaHei UI' FontSize='12'/>
      </DockPanel>
    </Border>
  </Grid>
</Window>";

        private static void ApplyLanguage()
        {
            _win.Title = I18n.T("winTitle");
            _txtHeroTitle.Text = I18n.T("heroTitle");
            _txtHeroSub.Text   = I18n.T("heroSub");
            _btnHelp.Content   = I18n.T("btnHelp");
            _btnUpdate.Content = I18n.T("btnUpdate");
            _btnGitHub.Content = I18n.T("btnGitHub");
            _lblKpi1.Text = I18n.T("kpi1"); _lblKpi2.Text = I18n.T("kpi2"); _lblKpi3.Text = I18n.T("kpi3"); _lblKpi4.Text = I18n.T("kpi4");
            _txtSideHeader.Text = I18n.T("sideHeader");
            _b1t.Text = I18n.T("b1t"); _b1s.Text = I18n.T("b1s");
            _b2t.Text = I18n.T("b2t"); _b2s.Text = I18n.T("b2s");
            _b3t.Text = I18n.T("b3t"); _b3s.Text = I18n.T("b3s");
            _b4t.Text = _watchOn ? I18n.T("b4tStop") : I18n.T("b4t"); _b4s.Text = I18n.T("b4s");
            _b5t.Text = I18n.T("b5t"); _b5s.Text = I18n.T("b5s");
            _b6t.Text = I18n.T("b6t"); _b6s.Text = I18n.T("b6s");
            _runSafeBadge.Text = I18n.T("safeBadge"); _runSafeNote.Text = I18n.T("safeNote");
            _tab1.Header = I18n.T("tab1"); _tab2.Header = I18n.T("tab2"); _tab3.Header = I18n.T("tab3");

            _gridApps.Columns[0].Header = I18n.T("colApp");
            _gridApps.Columns[1].Header = I18n.T("colGB");
            _gridApps.Columns[2].Header = I18n.T("colFiles");
            _gridApps.Columns[3].Header = I18n.T("col48h");
            _gridApps.Columns[4].Header = I18n.T("colState");
            _gridApps.Columns[5].Header = I18n.T("colPath");

            _gridCaches.Columns[0].Header = I18n.T("colCache");
            _gridCaches.Columns[1].Header = I18n.T("colMB");
            _gridCaches.Columns[2].Header = I18n.T("colFiles");
            _gridCaches.Columns[3].Header = I18n.T("colFullPath");

            _gridHub.Columns[0].Header = I18n.T("colEnv");
            _gridHub.Columns[1].Header = I18n.T("colTarget");
            _gridHub.Columns[2].Header = I18n.T("colState");
            _gridHub.Columns[3].Header = I18n.T("colMB");

            _txtLogTitle.Text = I18n.T("logTitle");
            if (!_watchOn) _txtDiskSpeed.Text = I18n.T("diskIdle");

            if (_lastAudit == null)
            {
                _txtGuide.Text = I18n.T("guideScanning");
                _txtStatus.Text = I18n.T("statusPrefix") + I18n.T("stScanning");
            }
            else
            {
                foreach (var a in _lastAudit.Apps) a.SneakyTag = a.IsHot ? I18n.T("tagHot") : I18n.T("tagCool");
                _gridApps.Items.Refresh();
                _kpiApps.Text = _lastAudit.Apps.Count + " " + I18n.T("unitCat");
                _kpiHot.Text  = _lastAudit.HotCount + " " + I18n.T("unitCat");
                _txtStatus.Text = I18n.T("statusPrefix") + (_watchOn ? I18n.T("stWatching") : I18n.T("stDone"));
                _txtGuide.Text = _lastAudit.CleanMB >= 200
                    ? string.Format(I18n.T("guideCleanFmt"), _lastAudit.Apps.Count, _lastAudit.GrandGB, _lastAudit.CleanMB)
                    : string.Format(I18n.T("guideHealthyFmt"), _lastAudit.CleanMB);
            }
        }

        [STAThread]
        public static int Main(string[] args)
        {
            I18n.DetectSystemLanguage();

            if (args.Length > 0)
            {
                if (string.Equals(args[0], "--autowipe", StringComparison.OrdinalIgnoreCase))
                {
                    int limit = 2048;
                    if (args.Length > 1) int.TryParse(args[1], out limit);
                    CoreEngine.RunHeadlessAutoWipe(Math.Max(100, limit));
                    return 0;
                }
                if (string.Equals(args[0], "--selftest", StringComparison.OrdinalIgnoreCase))
                {
                    var w = (Window)XamlReader.Parse(WindowXaml);
                    bool safeRoot = CoreEngine.IsSafeToClean(@"C:\");
                    bool safeHome = CoreEngine.IsSafeToClean(CoreEngine.UserHome);
                    bool safeCache = CoreEngine.IsSafeToClean(Path.Combine(CoreEngine.LocalApp, "Temp"));
                    foreach (var code in I18n.SupportedCodes)
                    {
                        I18n.CurrentLang = code;
                        if (string.IsNullOrEmpty(I18n.T("heroTitle"))) { w.Close(); return 3; }
                    }
                    w.Close();
                    if (safeRoot || safeHome || !safeCache) return 2;
                    return 0;
                }
            }

            var app = new Application();
            _win = (Window)XamlReader.Parse(WindowXaml);

            _cmbLang      = (ComboBox)_win.FindName("CmbLang");
            _txtHeroTitle = (TextBlock)_win.FindName("TxtHeroTitle");
            _txtHeroSub   = (TextBlock)_win.FindName("TxtHeroSub");
            _txtStatus    = (TextBlock)_win.FindName("TxtStatus");
            _txtGuide     = (TextBlock)_win.FindName("TxtGuide");
            _txtSideHeader= (TextBlock)_win.FindName("TxtSideHeader");
            _txtLogTitle  = (TextBlock)_win.FindName("TxtLogTitle");
            _txtDiskSpeed = (TextBlock)_win.FindName("TxtDiskSpeed");
            _lblKpi1      = (TextBlock)_win.FindName("LblKpi1");
            _lblKpi2      = (TextBlock)_win.FindName("LblKpi2");
            _lblKpi3      = (TextBlock)_win.FindName("LblKpi3");
            _lblKpi4      = (TextBlock)_win.FindName("LblKpi4");
            _kpiApps      = (TextBlock)_win.FindName("KpiApps");
            _kpiTotal     = (TextBlock)_win.FindName("KpiTotal");
            _kpiHot       = (TextBlock)_win.FindName("KpiHot");
            _kpiClean     = (TextBlock)_win.FindName("KpiClean");
            _b1t = (TextBlock)_win.FindName("B1t"); _b1s = (TextBlock)_win.FindName("B1s");
            _b2t = (TextBlock)_win.FindName("B2t"); _b2s = (TextBlock)_win.FindName("B2s");
            _b3t = (TextBlock)_win.FindName("B3t"); _b3s = (TextBlock)_win.FindName("B3s");
            _b4t = (TextBlock)_win.FindName("B4t"); _b4s = (TextBlock)_win.FindName("B4s");
            _b5t = (TextBlock)_win.FindName("B5t"); _b5s = (TextBlock)_win.FindName("B5s");
            _b6t = (TextBlock)_win.FindName("B6t"); _b6s = (TextBlock)_win.FindName("B6s");
            _runSafeBadge = (System.Windows.Documents.Run)_win.FindName("RunSafeBadge");
            _runSafeNote  = (System.Windows.Documents.Run)_win.FindName("RunSafeNote");
            _btnScan      = (Button)_win.FindName("BtnScan");
            _btnClean     = (Button)_win.FindName("BtnClean");
            _btnHub       = (Button)_win.FindName("BtnHub");
            _btnWatch     = (Button)_win.FindName("BtnWatch");
            _btnSchedule  = (Button)_win.FindName("BtnSchedule");
            _btnReport    = (Button)_win.FindName("BtnReport");
            _btnHelp      = (Button)_win.FindName("BtnHelp");
            _btnUpdate    = (Button)_win.FindName("BtnUpdate");
            _btnGitHub    = (Button)_win.FindName("BtnGitHub");
            _tab1         = (TabItem)_win.FindName("Tab1");
            _tab2         = (TabItem)_win.FindName("Tab2");
            _tab3         = (TabItem)_win.FindName("Tab3");
            _gridApps     = (DataGrid)_win.FindName("GridApps");
            _gridCaches   = (DataGrid)_win.FindName("GridCaches");
            _gridHub      = (DataGrid)_win.FindName("GridHub");
            _tabs         = (TabControl)_win.FindName("MainTabs");
            _txtLog       = (TextBox)_win.FindName("TxtLog");

            foreach (var code in I18n.SupportedCodes)
                _cmbLang.Items.Add(new ComboBoxItem { Content = I18n.LangLabels[code], Tag = code });
            _cmbLang.SelectedIndex = Array.IndexOf(I18n.SupportedCodes, I18n.CurrentLang);
            _cmbLang.SelectionChanged += (s, e) => {
                var item = _cmbLang.SelectedItem as ComboBoxItem;
                if (item != null && item.Tag != null) { I18n.CurrentLang = item.Tag.ToString(); ApplyLanguage(); }
            };
            ApplyLanguage();

            _gridApps.MouseDoubleClick += (s, e) => {
                var row = _gridApps.SelectedItem as AppRow;
                if (row != null && !string.IsNullOrEmpty(row.MainPath) && Directory.Exists(row.MainPath))
                {
                    Process.Start("explorer.exe", "\"" + row.MainPath + "\"");
                    Log("Opened: " + row.MainPath);
                }
            };
            _gridCaches.MouseDoubleClick += (s, e) => {
                var row = _gridCaches.SelectedItem as CacheRow;
                if (row != null && !string.IsNullOrEmpty(row.Path) && Directory.Exists(row.Path))
                {
                    Process.Start("explorer.exe", "\"" + row.Path + "\"");
                    Log("Opened: " + row.Path);
                }
            };

            _btnScan.Click     += (s, e) => StartScanAsync();
            _btnClean.Click    += (s, e) => RunCleanInteractive();
            _btnHub.Click      += (s, e) => RunHubInteractive();
            _btnWatch.Click    += (s, e) => ToggleCamera();
            _btnSchedule.Click += (s, e) => ManageAutoWipeTask();
            _btnReport.Click   += (s, e) => OpenHtmlReport();
            _btnUpdate.Click   += (s, e) => CheckForUpdatesAsync();
            _btnGitHub.Click   += (s, e) => Process.Start("https://github.com/daguov6-beep/AI-NoPoop");
            _btnHelp.Click     += (s, e) => MessageBox.Show(I18n.T("helpBody"), "AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information);

            _win.Loaded  += (s, e) => { Log("AI-NoPoop v" + CoreEngine.Version + " ready (" + I18n.LangLabels[I18n.CurrentLang] + "). Starting scan..."); StartScanAsync(); };
            _win.Closing += (s, e) => { StopCamera(); };

            app.Run(_win);
            return 0;
        }

        private static void Log(string msg)
        {
            _win.Dispatcher.BeginInvoke((Action)(() => {
                _txtLog.AppendText("[" + DateTime.Now.ToString("HH:mm:ss") + "] " + msg + "\r\n");
                _txtLog.ScrollToEnd();
            }));
        }

        private static void SetStatus(string text, string hex)
        {
            _win.Dispatcher.BeginInvoke((Action)(() => {
                _txtStatus.Text = I18n.T("statusPrefix") + text;
                _txtStatus.Foreground = (Brush)new BrushConverter().ConvertFromString(hex);
            }));
        }

        private static void RefreshHubGrid()
        {
            string[] vars = { "OLLAMA_MODELS", "HF_HOME", "PIP_CACHE_DIR", "UV_CACHE_DIR", "NPM_CONFIG_CACHE", "PLAYWRIGHT_BROWSERS_PATH" };
            var rows = new List<HubRow>();
            foreach (var v in vars)
            {
                string val = Environment.GetEnvironmentVariable(v, EnvironmentVariableTarget.User);
                bool exists = !string.IsNullOrEmpty(val) && Directory.Exists(val);
                double mb = 0;
                if (exists)
                {
                    long b, m; int f, mf;
                    CoreEngine.ScanDirectoryRecursive(val, DateTime.MinValue, out b, out f, out m, out mf);
                    mb = Math.Round(b / 1048576.0, 1);
                }
                rows.Add(new HubRow
                {
                    EnvVar = v,
                    Target = string.IsNullOrEmpty(val) ? "(Default C:)" : val,
                    Status = !string.IsNullOrEmpty(val) ? (exists ? "OK" : "Pending") : "Default",
                    SizeMB = mb
                });
            }
            _gridHub.ItemsSource = rows;
        }

        private static void StartScanAsync()
        {
            _btnScan.IsEnabled = false;
            _btnClean.IsEnabled = false;
            SetStatus(I18n.T("stScanning"), "#FBBF24");

            Task.Run(() => CoreEngine.RunAudit()).ContinueWith(t => {
                _win.Dispatcher.Invoke(() => {
                    try
                    {
                        _lastAudit = t.Result;
                        _kpiApps.Text  = _lastAudit.Apps.Count + " " + I18n.T("unitCat");
                        _kpiTotal.Text = _lastAudit.GrandGB + " GB";
                        _kpiHot.Text   = _lastAudit.HotCount + " " + I18n.T("unitCat");
                        _kpiClean.Text = _lastAudit.CleanMB + " MB";
                        _gridApps.ItemsSource   = _lastAudit.Apps;
                        _gridCaches.ItemsSource = _lastAudit.Caches;
                        RefreshHubGrid();
                        SetStatus(I18n.T("stDone"), "#4ADE80");
                        _txtGuide.Text = _lastAudit.CleanMB >= 200
                            ? string.Format(I18n.T("guideCleanFmt"), _lastAudit.Apps.Count, _lastAudit.GrandGB, _lastAudit.CleanMB)
                            : string.Format(I18n.T("guideHealthyFmt"), _lastAudit.CleanMB);
                        Log(string.Format("Scan complete: {0} apps ({1} GB, {2} active in 48h), {3} MB cleanable.",
                            _lastAudit.Apps.Count, _lastAudit.GrandGB, _lastAudit.HotCount, _lastAudit.CleanMB));
                    }
                    catch (Exception ex) { Log("Scan error: " + ex.Message); }
                    finally { _btnScan.IsEnabled = true; _btnClean.IsEnabled = true; }
                });
            });
        }

        private static void RunCleanInteractive()
        {
            if (_lastAudit == null || _lastAudit.Caches.Count == 0)
            {
                MessageBox.Show("0 MB cleanable!", "AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information);
                return;
            }
            var ans = MessageBox.Show(string.Format(I18n.T("cleanConfirm"), _lastAudit.CleanMB), "AI-NoPoop", MessageBoxButton.YesNo, MessageBoxImage.Question);
            if (ans != MessageBoxResult.Yes) return;

            _btnClean.IsEnabled = false;
            double cBefore = Math.Round(new DriveInfo("C").AvailableFreeSpace / 1073741824.0, 2);
            Task.Run(() => {
                long freed = 0;
                foreach (var item in _lastAudit.Caches) freed += CoreEngine.WipeDirectoryContentsSafe(item.Path);
                return freed;
            }).ContinueWith(t => {
                _win.Dispatcher.Invoke(() => {
                    double freedMB = Math.Round(t.Result / 1048576.0, 1);
                    double cAfter = Math.Round(new DriveInfo("C").AvailableFreeSpace / 1073741824.0, 2);
                    Log(string.Format("Cleaned {0} MB (C: {1} GB -> {2} GB)", freedMB, cBefore, cAfter));
                    MessageBox.Show(string.Format(I18n.T("cleanDone"), freedMB, cBefore, cAfter), "AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information);
                    StartScanAsync();
                });
            });
        }

        private static void RunHubInteractive()
        {
            _tabs.SelectedIndex = 2;
            using (var fbd = new WinForms.FolderBrowserDialog())
            {
                fbd.Description = "Select a target drive/folder for unified AI_Hub (e.g. D:\\AI_Hub)";
                fbd.ShowNewFolderButton = true;
                if (fbd.ShowDialog() != WinForms.DialogResult.OK) return;

                string hubRoot = fbd.SelectedPath.TrimEnd('\\');
                if (!hubRoot.EndsWith("AI_Hub", StringComparison.OrdinalIgnoreCase)) hubRoot = Path.Combine(hubRoot, "AI_Hub");

                var ans = MessageBox.Show("Backup existing user env vars and redirect official caches/models to:\n" + hubRoot + "\n\nApply now?", "AI-NoPoop", MessageBoxButton.YesNo, MessageBoxImage.Question);
                if (ans != MessageBoxResult.Yes) return;

                Directory.CreateDirectory(Path.Combine(CoreEngine.AppDataDir, "backups"));
                var sb = new StringBuilder();
                foreach (System.Collections.DictionaryEntry de in Environment.GetEnvironmentVariables(EnvironmentVariableTarget.User))
                    sb.AppendLine(de.Key + "=" + de.Value);
                string bak = Path.Combine(CoreEngine.AppDataDir, "backups", "env_backup_" + DateTime.Now.ToString("yyyyMMdd_HHmmss") + ".txt");
                File.WriteAllText(bak, sb.ToString(), Encoding.UTF8);

                string existingOllama = Environment.GetEnvironmentVariable("OLLAMA_MODELS", EnvironmentVariableTarget.User);
                var map = new Dictionary<string, string>
                {
                    { "OLLAMA_MODELS",            string.IsNullOrWhiteSpace(existingOllama) ? Path.Combine(hubRoot, @"Models\ollama") : existingOllama },
                    { "HF_HOME",                  Path.Combine(hubRoot, @"Models\huggingface") },
                    { "PIP_CACHE_DIR",            Path.Combine(hubRoot, @"Caches\pip") },
                    { "UV_CACHE_DIR",             Path.Combine(hubRoot, @"Caches\uv") },
                    { "NPM_CONFIG_CACHE",         Path.Combine(hubRoot, @"Caches\npm") },
                    { "PLAYWRIGHT_BROWSERS_PATH", Path.Combine(hubRoot, @"Caches\ms-playwright") }
                };
                foreach (var kv in map) { Directory.CreateDirectory(kv.Value); Environment.SetEnvironmentVariable(kv.Key, kv.Value, EnvironmentVariableTarget.User); }
                RefreshHubGrid();
                Log("Env Hub configured -> " + hubRoot + " (backup: " + bak + ")");
                MessageBox.Show("Done! Backup saved to:\n" + bak, "AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information);
            }
        }

        private static void StopCamera()
        {
            _watchOn = false;
            if (_watchTimer != null) _watchTimer.Stop();
            if (_diskCounter != null) { try { _diskCounter.Dispose(); } catch { } _diskCounter = null; }
        }

        private static void ToggleCamera()
        {
            if (_watchOn)
            {
                StopCamera();
                _b4t.Text = I18n.T("b4t");
                _btnWatch.Background = (Brush)new BrushConverter().ConvertFromString("#17223B");
                _txtDiskSpeed.Text = I18n.T("diskIdle");
                SetStatus(I18n.T("stStopped"), "#38BDF8");
                Log("Surveillance camera stopped.");
                return;
            }

            _watchOn = true;
            _b4t.Text = I18n.T("b4tStop");
            _btnWatch.Background = (Brush)new BrushConverter().ConvertFromString("#BE123C");
            SetStatus(I18n.T("stWatching"), "#FB7185");
            Log("Live SSD Surveillance Camera started (5s interval)...");

            _camMark = DateTime.Now;
            try { _diskCounter = new PerformanceCounter("PhysicalDisk", "Disk Write Bytes/sec", "_Total"); _diskCounter.NextValue(); } catch { _diskCounter = null; }

            var watchList = new List<Tuple<string, string>>
            {
                Tuple.Create("Antigravity", Path.Combine(CoreEngine.RoamApp, "Antigravity")),
                Tuple.Create("Antigravity(.gemini)", Path.Combine(CoreEngine.UserHome, ".gemini")),
                Tuple.Create("WorkBuddy", Path.Combine(CoreEngine.UserHome, ".workbuddy")),
                Tuple.Create("OpenAI/Codex", Path.Combine(CoreEngine.UserHome, ".codex")),
                Tuple.Create("Cursor", Path.Combine(CoreEngine.RoamApp, "Cursor")),
                Tuple.Create("Claude", Path.Combine(CoreEngine.RoamApp, "Claude")),
                Tuple.Create("Google", Path.Combine(CoreEngine.LocalApp, @"Google\Google")),
                Tuple.Create("ChromeCache", Path.Combine(CoreEngine.LocalApp, @"Google\Chrome\User Data\Default\Cache"))
            }.Where(x => Directory.Exists(x.Item2)).ToList();

            _watchTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(5) };
            _watchTimer.Tick += (s, e) => {
                if (!_watchOn) return;
                DateTime mark = _camMark; _camMark = DateTime.Now;
                Task.Run(() => {
                    string speed = "N/A";
                    if (_diskCounter != null) { try { speed = Math.Round(_diskCounter.NextValue() / 1048576.0, 2) + " MB/s"; } catch { } }
                    var caught = new List<string>();
                    foreach (var w in watchList)
                    {
                        long b, m; int f, mf;
                        CoreEngine.ScanDirectoryRecursive(w.Item2, mark, out b, out f, out m, out mf);
                        if (mf > 0) caught.Add(string.Format("{0} (+{1} files / {2} MB)", w.Item1, mf, Math.Round(m / 1048576.0, 2)));
                    }
                    return Tuple.Create(speed, caught);
                }).ContinueWith(t => {
                    if (!_watchOn) return;
                    _win.Dispatcher.BeginInvoke((Action)(() => {
                        _txtDiskSpeed.Text = I18n.T("diskPrefix") + t.Result.Item1;
                        if (t.Result.Item2.Count > 0) Log("[CAUGHT!] SSD " + t.Result.Item1 + " | " + string.Join(" ; ", t.Result.Item2));
                        else Log("[Quiet] SSD " + t.Result.Item1 + " | No new AI folder writes");
                    }));
                });
            };
            _watchTimer.Start();
        }

        private static void ManageAutoWipeTask()
        {
            const string taskName = "AI-NoPoop-AutoWipe";
            var check = Process.Start(new ProcessStartInfo("schtasks.exe", "/Query /TN \"" + taskName + "\"") { CreateNoWindow = true, UseShellExecute = false });
            check.WaitForExit();
            if (check.ExitCode == 0)
            {
                if (MessageBox.Show("Auto-Wipe is currently ENABLED (0 background RAM).\n\nClick YES to disable & remove it.", "AI-NoPoop", MessageBoxButton.YesNo, MessageBoxImage.Question) == MessageBoxResult.Yes)
                {
                    var del = Process.Start(new ProcessStartInfo("schtasks.exe", "/Delete /TN \"" + taskName + "\" /F") { CreateNoWindow = true, UseShellExecute = false });
                    del.WaitForExit();
                    Log("Auto-Wipe scheduled task removed.");
                }
            }
            else
            {
                if (MessageBox.Show("Enable SSD-friendly Auto-Wipe?\n• Checks every 30 days (0 background RAM)\n• Wipes ONLY if green cache >= 2 GB\n• Never touches logins, chats, models, or code", "AI-NoPoop", MessageBoxButton.YesNo, MessageBoxImage.Question) == MessageBoxResult.Yes)
                {
                    string exePath = Assembly.GetExecutingAssembly().Location;
                    string tr = string.Format("\\\"{0}\\\" --autowipe 2048", exePath);
                    var add = Process.Start(new ProcessStartInfo("schtasks.exe", string.Format("/Create /SC DAILY /MO 30 /ST 12:30 /TN \"{0}\" /TR \"{1}\" /F", taskName, tr)) { CreateNoWindow = true, UseShellExecute = false });
                    add.WaitForExit();
                    if (add.ExitCode == 0) { Log("Auto-Wipe enabled (every 30d / >=2048MB)."); MessageBox.Show("Auto-Wipe enabled!", "AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information); }
                    else MessageBox.Show("Could not register task (try Run as Administrator).", "AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Warning);
                }
            }
        }

        private static void CheckForUpdatesAsync()
        {
            _btnUpdate.IsEnabled = false;
            Log("Checking GitHub Releases for latest version...");
            Task.Run(() => {
                ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
                var req = (HttpWebRequest)WebRequest.Create("https://api.github.com/repos/daguov6-beep/AI-NoPoop/releases/latest");
                req.UserAgent = "AI-NoPoop/" + CoreEngine.Version;
                req.Timeout = 8000;
                using (var resp = (HttpWebResponse)req.GetResponse())
                using (var sr = new StreamReader(resp.GetResponseStream(), Encoding.UTF8))
                {
                    string json = sr.ReadToEnd();
                    var m = System.Text.RegularExpressions.Regex.Match(json, "\"tag_name\"\\s*:\\s*\"([^\"]+)\"");
                    return m.Success ? m.Groups[1].Value : "";
                }
            }).ContinueWith(t => {
                _win.Dispatcher.Invoke(() => {
                    _btnUpdate.IsEnabled = true;
                    if (t.IsFaulted)
                    {
                        Log("Update check failed (network/proxy).");
                        if (MessageBox.Show(I18n.T("updErr"), "AI-NoPoop", MessageBoxButton.YesNo, MessageBoxImage.Information) == MessageBoxResult.Yes)
                            Process.Start("https://github.com/daguov6-beep/AI-NoPoop/releases/latest");
                        return;
                    }
                    string latest = (t.Result ?? "").Trim();
                    string curTag = "v" + CoreEngine.Version;
                    if (string.IsNullOrEmpty(latest) || string.Equals(latest, curTag, StringComparison.OrdinalIgnoreCase))
                    {
                        Log("Up to date (" + curTag + ").");
                        MessageBox.Show(string.Format(I18n.T("updLatest"), curTag), "AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information);
                    }
                    else
                    {
                        Log("New release found: " + latest);
                        if (MessageBox.Show(string.Format(I18n.T("updNew"), latest, curTag), "AI-NoPoop", MessageBoxButton.YesNo, MessageBoxImage.Information) == MessageBoxResult.Yes)
                            Process.Start("https://github.com/daguov6-beep/AI-NoPoop/releases/latest");
                    }
                });
            });
        }

        private static void OpenHtmlReport()
        {
            if (_lastAudit == null) return;
            string path = CoreEngine.ExportHtmlReport(_lastAudit);
            Log("Report opened: " + path);
            Process.Start(path);
        }
    }
}
