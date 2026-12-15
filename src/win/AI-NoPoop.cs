using System;
using System.Collections.Generic;
using System.Diagnostics;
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
[assembly: AssemblyVersion("1.3.0.0")]
[assembly: AssemblyFileVersion("1.3.0.0")]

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

    public static class CoreEngine
    {
        public const string Version = "1.3.0";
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
                @"c:\program files",
                @"c:\program files (x86)",
                @"c:\users"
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
                        if (name.StartsWith(p, StringComparison.OrdinalIgnoreCase))
                        {
                            res.Add(dir);
                            break;
                        }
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
                            if (fi.LastWriteTime >= cutoff48h)
                            {
                                mod48Bytes += fi.Length;
                                mod48Files++;
                            }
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
                Tuple.Create("Chrome 网页缓存",          Path.Combine(LocalApp, @"Google\Chrome\User Data\Default\Cache")),
                Tuple.Create("Chrome JS 缓存",           Path.Combine(LocalApp, @"Google\Chrome\User Data\Default\Code Cache")),
                Tuple.Create("Edge 网页缓存",            Path.Combine(LocalApp, @"Microsoft\Edge\User Data\Default\Cache")),
                Tuple.Create("Edge JS 缓存",             Path.Combine(LocalApp, @"Microsoft\Edge\User Data\Default\Code Cache")),
                Tuple.Create("Antigravity 网页缓存",     Path.Combine(RoamApp,  @"Antigravity\Cache")),
                Tuple.Create("Antigravity JS 缓存",      Path.Combine(RoamApp,  @"Antigravity\Code Cache")),
                Tuple.Create("Cursor 网页缓存",          Path.Combine(RoamApp,  @"Cursor\Cache")),
                Tuple.Create("Cursor JS 缓存",           Path.Combine(RoamApp,  @"Cursor\Code Cache")),
                Tuple.Create("Windsurf 网页缓存",        Path.Combine(RoamApp,  @"Windsurf\Cache")),
                Tuple.Create("Trae 网页缓存",            Path.Combine(RoamApp,  @"Trae\Cache")),
                Tuple.Create("VS Code 网页缓存",         Path.Combine(RoamApp,  @"Code\Cache")),
                Tuple.Create("VS Code CachedData",       Path.Combine(RoamApp,  @"Code\CachedData")),
                Tuple.Create("Claude 网页缓存",          Path.Combine(RoamApp,  @"Claude\Cache")),
                Tuple.Create("Gemini 桌面端网页缓存",    Path.Combine(RoamApp,  @"gemini\Cache")),
                Tuple.Create("Gemini 桌面端 JS 缓存",    Path.Combine(RoamApp,  @"gemini\Code Cache")),
                Tuple.Create("WorkBuddy 日志 (logs)",    Path.Combine(UserHome, @".workbuddy\logs")),
                Tuple.Create("WorkBuddy 追踪 (traces)",  Path.Combine(UserHome, @".workbuddy\traces")),
                Tuple.Create("WorkBuddy 纯缓存",         Path.Combine(UserHome, @".workbuddy\cache")),
                Tuple.Create("pip 默认缓存",             Path.Combine(LocalApp, @"pip\cache")),
                Tuple.Create("uv 默认缓存",              Path.Combine(LocalApp, @"uv\cache")),
                Tuple.Create("npm 默认缓存",             Path.Combine(LocalApp, @"npm-cache")),
                Tuple.Create("Windows 临时目录 (Temp)",  Path.Combine(LocalApp, @"Temp"))
            };

            string pipC = Environment.GetEnvironmentVariable("PIP_CACHE_DIR", EnvironmentVariableTarget.User);
            string uvC  = Environment.GetEnvironmentVariable("UV_CACHE_DIR", EnvironmentVariableTarget.User);
            string npmC = Environment.GetEnvironmentVariable("NPM_CONFIG_CACHE", EnvironmentVariableTarget.User);
            if (!string.IsNullOrWhiteSpace(pipC)) raw.Add(Tuple.Create("自定义 pip 缓存", pipC));
            if (!string.IsNullOrWhiteSpace(uvC))  raw.Add(Tuple.Create("自定义 uv 缓存", uvC));
            if (!string.IsNullOrWhiteSpace(npmC)) raw.Add(Tuple.Create("自定义 npm 缓存", npmC));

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
                { "Antigravity (反重力)", new List<string> { Path.Combine(UserHome, ".gemini"), Path.Combine(LocalApp, @"Programs\antigravity"), Path.Combine(RoamApp, "Antigravity"), Path.Combine(LocalApp, "antigravity-updater"), Path.Combine(LocalApp, "agy") } },
                { "Cursor", new List<string> { Path.Combine(UserHome, ".cursor"), Path.Combine(LocalApp, @"Programs\cursor"), Path.Combine(RoamApp, "Cursor"), Path.Combine(LocalApp, "cursor-updater") } },
                { "Windsurf", new List<string> { Path.Combine(UserHome, ".codeium"), Path.Combine(LocalApp, @"Programs\Windsurf"), Path.Combine(RoamApp, "Windsurf") } },
                { "Trae", new List<string> { Path.Combine(UserHome, ".trae"), Path.Combine(LocalApp, @"Programs\Trae"), Path.Combine(RoamApp, "Trae") } },
                { "VS Code & Copilot", new List<string> { Path.Combine(UserHome, ".vscode"), Path.Combine(RoamApp, "Code"), Path.Combine(UserHome, ".aitk") } },
                { "OpenAI ChatGPT / Codex", new List<string> { Path.Combine(UserHome, ".codex"), Path.Combine(LocalApp, "OpenAI"), Path.Combine(RoamApp, "OpenAI") }.Concat(FindPackages("OpenAI.ChatGPT", "OpenAI.Codex")).ToList() },
                { "Claude Desktop / Code", new List<string> { Path.Combine(UserHome, ".claude"), Path.Combine(UserHome, ".claude-web-profile"), Path.Combine(RoamApp, "Claude"), Path.Combine(LocalApp, "AnthropicClaude") }.Concat(FindPackages("Claude")).ToList() },
                { "Google 助手 & Gemini", new List<string> { Path.Combine(LocalApp, @"Google\Google"), Path.Combine(LocalApp, @"Google\Gemini"), Path.Combine(RoamApp, "gemini") } },
                { "WorkBuddy / CodeBuddy", new List<string> { Path.Combine(UserHome, ".workbuddy"), Path.Combine(UserHome, "WorkBuddy"), Path.Combine(LocalApp, "WorkBuddy"), Path.Combine(LocalApp, "WorkBuddyExtension"), Path.Combine(UserHome, ".codebuddy") }.Concat(FindExtraDrives("workbuddy", "work Buddy", "WorkBuddyData")).ToList() },
                { "Ollama 本地大模型", new List<string> { Path.Combine(UserHome, ".ollama"), Path.Combine(LocalApp, "Ollama"), ollamaEnv }.Concat(FindExtraDrives("ollama", "ollama model", "OllamaModels")).ToList() },
                { "LM Studio / Jan / AnythingLLM", new List<string> { Path.Combine(UserHome, ".lmstudio"), Path.Combine(UserHome, @".cache\lm-studio"), Path.Combine(RoamApp, "LM Studio"), Path.Combine(UserHome, "jan"), Path.Combine(RoamApp, "anythingllm-desktop") } },
                { "HuggingFace & PyTorch", new List<string> { Path.Combine(UserHome, @".cache\huggingface"), Path.Combine(UserHome, @".cache\torch"), hfEnv } },
                { "Cherry Studio / Chatbox", new List<string> { Path.Combine(RoamApp, "CherryStudio"), Path.Combine(RoamApp, "xyz.chatboxapp.app") } },
                { "豆包 (Doubao)", new List<string> { Path.Combine(LocalApp, "Doubao"), Path.Combine(RoamApp, "Doubao") } },
                { "Kimi / 通义千问 / DeepSeek", new List<string> { Path.Combine(UserHome, ".kimi-work"), Path.Combine(RoamApp, "Kimi"), Path.Combine(RoamApp, "Qwen"), Path.Combine(UserHome, ".dsh"), Path.Combine(RoamApp, "@deepseek-ai") }.Concat(FindExtraDrives("deepharness")).ToList() },
                { "腾讯 ima / OpenFilm", new List<string> { Path.Combine(LocalApp, "ima.copilot"), Path.Combine(RoamApp, "OpenFilm"), Path.Combine(UserHome, ".openfilm") }.Concat(FindExtraDrives("ima.copilot", "openfilm")).ToList() },
                { "Playwright AI 浏览器内核", new List<string> { Path.Combine(LocalApp, "ms-playwright"), pwEnv } },
                { "其他 AI 辅助 (Speechify/Aider/Agents)", new List<string> { Path.Combine(UserHome, ".speechify"), Path.Combine(UserHome, ".continue"), Path.Combine(UserHome, ".aider"), Path.Combine(UserHome, ".agents") } }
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
                        SneakyTag = hot ? "48h 活跃写盘" : "静态/低频",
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

            foreach (string file in Directory.GetFiles(dirPath))
            {
                try { File.Delete(file); } catch { }
            }
            foreach (string sub in Directory.GetDirectories(dirPath))
            {
                try { Directory.Delete(sub, true); } catch { }
            }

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
            share.AppendLine(string.Format("AI-NoPoop v{0} 体检战报：共扫出 {1} 类 AI 软件，合计占用 {2} GB（其中 {3} 类近 48h 活跃写盘），可安全释放 {4} MB！",
                Version, data.Apps.Count, data.GrandGB, data.HotCount, data.CleanMB));

            int rank = 1;
            foreach (var app in data.Apps)
            {
                double pct = Math.Min(100.0, Math.Round((app.TotalMB / maxMB) * 100.0, 1));
                string st = app.IsHot ? "hot" : "cool";
                string badge = app.IsHot
                    ? string.Format("<span class='badge hot'>48h 活跃写盘 · {0} MB</span>", app.Mod48MB)
                    : "<span class='badge cool'>静态 / 低频</span>";
                if (rank <= 5) { share.AppendLine(string.Format("{0}. {1}: {2} GB ({3} 文件)", rank++, app.Software, app.TotalGB, app.Files)); }

                var lis = new StringBuilder();
                foreach (var d in app.Details)
                {
                    string m48 = d.Mod48MB > 0 ? string.Format(" · 48h写 {0} MB", d.Mod48MB) : "";
                    lis.AppendFormat("<li><code>{0}</code> <span>{1} MB · {2} 文件{3}</span></li>",
                        WebUtility.HtmlEncode(d.Path), d.MB, d.Files, m48);
                }
                cards.AppendFormat(
                    "<details class='app-card' data-status='{0}' data-name='{1}'><summary><div class='row-top'><div class='app-title'>{1} {2}</div><div class='app-size'>{3} GB <small>({4} MB · {5} 文件)</small></div></div><div class='bar-bg'><div class='bar-fill {0}' style='width:{6}%'></div></div></summary><ul class='path-list'>{7}</ul></details>",
                    st, WebUtility.HtmlEncode(app.Software), badge, app.TotalGB, app.TotalMB, app.Files, pct, lis);
            }
            share.Append("官网：https://daguov6-beep.github.io/AI-NoPoop/");

            var cacheLis = new StringBuilder();
            foreach (var c in data.Caches)
            {
                cacheLis.AppendFormat("<li><div><strong>{0}</strong><br><code>{1}</code></div><span class='cache-mb'>{2} MB</span></li>",
                    WebUtility.HtmlEncode(c.Name), WebUtility.HtmlEncode(c.Path), c.SizeMB);
            }

            string shareEscaped = share.ToString().Replace("\\", "\\\\").Replace("'", "\\'").Replace("\r", "").Replace("\n", "\\n");
            var h = new StringBuilder();
            h.Append(@"<!DOCTYPE html><html lang='zh-CN'><head><meta charset='UTF-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>AI-NoPoop 体检战报</title>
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
            h.AppendFormat("<div class='hero'><div><h1 style='margin:0 0 6px;font-size:22px'>AI-NoPoop · AI 藏屎地图体检战报</h1><p style='margin:0;color:var(--muted);font-size:13px'>Windows 独立绿色版 v{0} · 生成时间：{1} · 全离线本地生成</p></div>", Version, data.ScannedAt);
            h.Append("<div style='display:flex;gap:8px'><button class='btn' onclick=\"document.body.classList.toggle('light')\">切换深/浅色</button><button class='btn primary' id='cb' onclick='cp()'>复制脱敏战报（防泄密）</button></div></div>");
            h.AppendFormat("<div class='stats'><div class='stat'><div class='label'>AI 软件类别</div><div class='val'>{0} 类</div></div><div class='stat'><div class='label'>累计占用空间</div><div class='val'>{1} GB</div></div><div class='stat'><div class='label'>48h 偷写内鬼</div><div class='val hot'>{2} 类</div></div><div class='stat'><div class='label'>可安全释放垃圾</div><div class='val ok'>{3} MB</div></div></div>",
                data.Apps.Count, data.GrandGB, data.HotCount, data.CleanMB);
            h.Append(cards.ToString());
            h.Append("<div class='cache-box'><h3 style='margin:0 0 10px;font-size:15px'>绿档白名单可安全清理纯缓存</h3><ul class='cache-list'>");
            h.Append(cacheLis.ToString());
            h.Append("</ul></div></div><script>const st='");
            h.Append(shareEscaped);
            h.Append("';function cp(){navigator.clipboard.writeText(st).then(()=>{const b=document.getElementById('cb');b.textContent='已复制脱敏战报！';setTimeout(()=>b.textContent='复制脱敏战报（防泄密）',2000);});}</script></body></html>");
            string html = h.ToString();

            Directory.CreateDirectory(AppDataDir);
            string outPath = Path.Combine(AppDataDir, "AI-NoPoop-Report.html");
            File.WriteAllText(outPath, html, Encoding.UTF8);
            return outPath;
        }
    }

    public class Program
    {
        private static Window _win;
        private static TextBlock _txtStatus, _txtGuide, _txtWatchTitle, _txtDiskSpeed;
        private static TextBlock _kpiApps, _kpiTotal, _kpiHot, _kpiClean;
        private static Button _btnScan, _btnClean, _btnHub, _btnWatch, _btnSchedule, _btnReport, _btnHelp, _btnUpdate, _btnGitHub;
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
        Title='AI-NoPoop v1.3.0 · AI 禁止拉屎 (Windows 独立绿色版)'
        Width='1140' Height='760' MinWidth='940' MinHeight='640'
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

    <Border Grid.Row='0' Background='#111A2E' BorderBrush='#263554' BorderThickness='1' CornerRadius='16' Padding='18,14' Margin='0,0,0,14'>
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
          <TextBlock Text='AI-NoPoop · AI 禁止拉屎 (v1.3.0 独立绿色版)' FontSize='20' FontWeight='Bold' Foreground='#F8FAFC'/>
          <TextBlock Text='下载即用单文件软件 · 一眼查清 30+ 款 AI 隐藏目录 · 安全清垃圾 · 实时抓偷写硬盘' FontSize='12.5' Foreground='#94A3B8' Margin='0,3,0,0'/>
        </StackPanel>
        <StackPanel Grid.Column='2' Orientation='Horizontal' VerticalAlignment='Center'>
          <Border Background='#090F1D' BorderBrush='#263554' BorderThickness='1' CornerRadius='10' Padding='12,7' Margin='0,0,8,0'>
            <TextBlock x:Name='TxtStatus' Text='状态：正在自动体检...' FontSize='12.5' Foreground='#38BDF8' FontWeight='SemiBold'/>
          </Border>
          <Button x:Name='BtnHelp' Content='? 新手怎么用' Style='{StaticResource SideBtn}' Margin='0,0,8,0' Padding='11,7' FontSize='12.5'/>
          <Button x:Name='BtnUpdate' Content='检查更新' Style='{StaticResource SideBtn}' Margin='0,0,8,0' Padding='11,7' FontSize='12.5'/>
          <Button x:Name='BtnGitHub' Content='GitHub 主页' Style='{StaticResource SideBtn}' Margin='0' Padding='11,7' FontSize='12.5'/>
        </StackPanel>
      </Grid>
    </Border>

    <StackPanel Grid.Row='1' Margin='0,0,0,14'>
      <Border Background='#0F2942' BorderBrush='#0284C7' BorderThickness='1' CornerRadius='12' Padding='14,10' Margin='0,0,0,12'>
        <TextBlock x:Name='TxtGuide' Text='欢迎使用！软件已自动开始后台扫描你的 AI 软件目录，请稍等几秒，扫完后会直接用大白话告诉你下一步该点哪里...' FontSize='13' Foreground='#E0F2FE' FontWeight='SemiBold' TextWrapping='Wrap'/>
      </Border>
      <UniformGrid Columns='4'>
        <Border Style='{StaticResource Card}' Margin='0,0,10,0'><StackPanel><TextBlock Text='电脑里装了多少 AI 软件' FontSize='12' Foreground='#94A3B8'/><TextBlock x:Name='KpiApps' Text='-- 类' FontSize='26' FontWeight='ExtraBold' Foreground='#38BDF8' Margin='0,4,0,0'/></StackPanel></Border>
        <Border Style='{StaticResource Card}' Margin='0,0,10,0'><StackPanel><TextBlock Text='AI 软件一共占了多少硬盘' FontSize='12' Foreground='#94A3B8'/><TextBlock x:Name='KpiTotal' Text='-- GB' FontSize='26' FontWeight='ExtraBold' Foreground='#F8FAFC' Margin='0,4,0,0'/></StackPanel></Border>
        <Border Style='{StaticResource Card}' Margin='0,0,10,0'><StackPanel><TextBlock Text='这两天在后台偷写硬盘的' FontSize='12' Foreground='#94A3B8'/><TextBlock x:Name='KpiHot' Text='-- 类' FontSize='26' FontWeight='ExtraBold' Foreground='#FB7185' Margin='0,4,0,0'/></StackPanel></Border>
        <Border Style='{StaticResource Card}'><StackPanel><TextBlock Text='现在就能放心删掉的垃圾' FontSize='12' Foreground='#94A3B8'/><TextBlock x:Name='KpiClean' Text='-- MB' FontSize='26' FontWeight='ExtraBold' Foreground='#4ADE80' Margin='0,4,0,0'/></StackPanel></Border>
      </UniformGrid>
    </StackPanel>

    <Grid Grid.Row='2' Margin='0,0,0,12'>
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width='268'/>
        <ColumnDefinition Width='*'/>
      </Grid.ColumnDefinitions>

      <Border Grid.Column='0' Background='#111A2E' BorderBrush='#263554' BorderThickness='1' CornerRadius='14' Padding='14' Margin='0,0,14,0'>
        <DockPanel>
          <StackPanel DockPanel.Dock='Top'>
            <TextBlock Text='小白跟着按顺序点就行' FontSize='12' Foreground='#38BDF8' FontWeight='Bold' Margin='2,0,0,10'/>
            <Button x:Name='BtnScan' Style='{StaticResource PrimaryBtn}'>
              <StackPanel><TextBlock Text='第一步：重新全面体检' FontSize='13.5' FontWeight='Bold'/><TextBlock Text='查清 30+ 款 AI 软件把文件藏在哪' FontSize='11' Foreground='#DBEAFE' Margin='0,2,0,0'/></StackPanel>
            </Button>
            <Button x:Name='BtnClean' Style='{StaticResource GreenBtn}'>
              <StackPanel><TextBlock Text='第二步：一键安全清理垃圾' FontSize='13.5' FontWeight='Bold'/><TextBlock Text='只删纯缓存和日志，绝不丢账号和聊天' FontSize='11' Foreground='#DCFCE7' Margin='0,2,0,0'/></StackPanel>
            </Button>
            <Button x:Name='BtnHub' Style='{StaticResource SideBtn}'>
              <StackPanel><TextBlock Text='第三步：把大文件搬出 C 盘' FontSize='13.5' FontWeight='Bold'/><TextBlock Text='选个 D 盘文件夹，让模型去别处拉' FontSize='11' Foreground='#94A3B8' Margin='0,2,0,0'/></StackPanel>
            </Button>
            <Button x:Name='BtnWatch' Style='{StaticResource SideBtn}'>
              <StackPanel><TextBlock x:Name='TxtWatchTitle' Text='实时监控摄像头（抓偷写）' FontSize='13.5' FontWeight='Bold'/><TextBlock Text='打开实时看谁在疯狂磨损你的 SSD' FontSize='11' Foreground='#94A3B8' Margin='0,2,0,0'/></StackPanel>
            </Button>
            <Button x:Name='BtnSchedule' Style='{StaticResource SideBtn}'>
              <StackPanel><TextBlock Text='省心自动擦屁股（可选）' FontSize='13.5' FontWeight='Bold'/><TextBlock Text='每 30 天且超 2GB 才自动清，最护盘' FontSize='11' Foreground='#94A3B8' Margin='0,2,0,0'/></StackPanel>
            </Button>
            <Button x:Name='BtnReport' Style='{StaticResource SideBtn}' Margin='0'>
              <StackPanel><TextBlock Text='生成漂亮网页战报（可晒图）' FontSize='13.5' FontWeight='Bold'/><TextBlock Text='自动打码防泄密，发小红书/朋友圈用' FontSize='11' Foreground='#94A3B8' Margin='0,2,0,0'/></StackPanel>
            </Button>
          </StackPanel>
          <Border DockPanel.Dock='Bottom' VerticalAlignment='Bottom' Background='#090F1D' BorderBrush='#1E293B' BorderThickness='1' CornerRadius='10' Padding='10'>
            <TextBlock TextWrapping='Wrap' FontSize='11.5' Foreground='#94A3B8'>
              <Run Text='防误删保障：' Foreground='#4ADE80' FontWeight='Bold'/>
              <Run Text='开源绿色软件 (GPLv3)，绝不碰登录、聊天与代码。双击右侧列表可直接打开对应文件夹！'/>
            </TextBlock>
          </Border>
        </DockPanel>
      </Border>

      <TabControl Grid.Column='1' x:Name='MainTabs' Background='Transparent' BorderThickness='0'>
        <TabItem Header='AI 藏屎地图（双击打开文件夹）'>
          <DataGrid x:Name='GridApps' Margin='0,4,0,0'>
            <DataGrid.Columns>
              <DataGridTextColumn Header='AI 软件类别' Binding='{Binding Software}' Width='210'/>
              <DataGridTextColumn Header='占用(GB)' Binding='{Binding TotalGB}' Width='85'/>
              <DataGridTextColumn Header='文件数' Binding='{Binding Files}' Width='80'/>
              <DataGridTextColumn Header='48h写(MB)' Binding='{Binding Mod48MB}' Width='95'/>
              <DataGridTextColumn Header='状态' Binding='{Binding SneakyTag}' Width='105'/>
              <DataGridTextColumn Header='主要隐藏路径（双击打开）' Binding='{Binding MainPath}' Width='*'/>
            </DataGrid.Columns>
          </DataGrid>
        </TabItem>
        <TabItem Header='绿档可清垃圾明细'>
          <DataGrid x:Name='GridCaches' Margin='0,4,0,0'>
            <DataGrid.Columns>
              <DataGridTextColumn Header='缓存项目（纯缓存/日志）' Binding='{Binding Name}' Width='210'/>
              <DataGridTextColumn Header='大小(MB)' Binding='{Binding SizeMB}' Width='90'/>
              <DataGridTextColumn Header='文件数' Binding='{Binding Files}' Width='85'/>
              <DataGridTextColumn Header='完整路径（双击打开）' Binding='{Binding Path}' Width='*'/>
            </DataGrid.Columns>
          </DataGrid>
        </TabItem>
        <TabItem Header='去别处拉 · 环境变量状态'>
          <DataGrid x:Name='GridHub' Margin='0,4,0,0'>
            <DataGrid.Columns>
              <DataGridTextColumn Header='官方环境变量' Binding='{Binding EnvVar}' Width='210'/>
              <DataGridTextColumn Header='当前收口路径' Binding='{Binding Target}' Width='*'/>
              <DataGridTextColumn Header='状态' Binding='{Binding Status}' Width='90'/>
              <DataGridTextColumn Header='占用(MB)' Binding='{Binding SizeMB}' Width='100'/>
            </DataGrid.Columns>
          </DataGrid>
        </TabItem>
      </TabControl>
    </Grid>

    <Border Grid.Row='3' Background='#090F1D' BorderBrush='#263554' BorderThickness='1' CornerRadius='12' Padding='12'>
      <DockPanel>
        <Grid DockPanel.Dock='Top' Margin='0,0,0,6'>
          <TextBlock Text='实时运行日志 &amp; 监控摄像头画面' FontSize='12' Foreground='#64748B' FontWeight='Bold'/>
          <TextBlock x:Name='TxtDiskSpeed' Text='物理 SSD 实时写入：待开启监控' HorizontalAlignment='Right' FontSize='12' Foreground='#38BDF8' FontWeight='SemiBold'/>
        </Grid>
        <TextBox x:Name='TxtLog' Background='Transparent' Foreground='#CBD5E1' BorderThickness='0' IsReadOnly='True'
                 VerticalScrollBarVisibility='Auto' TextWrapping='Wrap' FontFamily='Consolas, Microsoft YaHei UI' FontSize='12'/>
      </DockPanel>
    </Border>
  </Grid>
</Window>";

        [STAThread]
        public static int Main(string[] args)
        {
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
                    w.Close();
                    if (safeRoot || safeHome || !safeCache) return 2;
                    return 0;
                }
            }

            var app = new Application();
            _win = (Window)XamlReader.Parse(WindowXaml);

            _txtStatus     = (TextBlock)_win.FindName("TxtStatus");
            _txtGuide      = (TextBlock)_win.FindName("TxtGuide");
            _txtWatchTitle = (TextBlock)_win.FindName("TxtWatchTitle");
            _txtDiskSpeed  = (TextBlock)_win.FindName("TxtDiskSpeed");
            _kpiApps       = (TextBlock)_win.FindName("KpiApps");
            _kpiTotal      = (TextBlock)_win.FindName("KpiTotal");
            _kpiHot        = (TextBlock)_win.FindName("KpiHot");
            _kpiClean      = (TextBlock)_win.FindName("KpiClean");
            _btnScan       = (Button)_win.FindName("BtnScan");
            _btnClean      = (Button)_win.FindName("BtnClean");
            _btnHub        = (Button)_win.FindName("BtnHub");
            _btnWatch      = (Button)_win.FindName("BtnWatch");
            _btnSchedule   = (Button)_win.FindName("BtnSchedule");
            _btnReport     = (Button)_win.FindName("BtnReport");
            _btnHelp       = (Button)_win.FindName("BtnHelp");
            _btnUpdate     = (Button)_win.FindName("BtnUpdate");
            _btnGitHub     = (Button)_win.FindName("BtnGitHub");
            _gridApps      = (DataGrid)_win.FindName("GridApps");
            _gridCaches    = (DataGrid)_win.FindName("GridCaches");
            _gridHub       = (DataGrid)_win.FindName("GridHub");
            _tabs          = (TabControl)_win.FindName("MainTabs");
            _txtLog        = (TextBox)_win.FindName("TxtLog");

            _gridApps.MouseDoubleClick += (s, e) => {
                var row = _gridApps.SelectedItem as AppRow;
                if (row != null && !string.IsNullOrEmpty(row.MainPath) && Directory.Exists(row.MainPath))
                {
                    Process.Start("explorer.exe", "\"" + row.MainPath + "\"");
                    Log("已在资源管理器打开：" + row.MainPath);
                }
            };
            _gridCaches.MouseDoubleClick += (s, e) => {
                var row = _gridCaches.SelectedItem as CacheRow;
                if (row != null && !string.IsNullOrEmpty(row.Path) && Directory.Exists(row.Path))
                {
                    Process.Start("explorer.exe", "\"" + row.Path + "\"");
                    Log("已在资源管理器打开：" + row.Path);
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
            _btnHelp.Click     += (s, e) => MessageBox.Show(
                "AI-NoPoop 新手 3 步极简指南：\n\n" +
                "【第 1 步 · 看清谁占了硬盘】\n软件打开后自动扫描，右侧列表按体积从大到小列出所有 AI 软件。双击任意一行就能直接打开隐藏文件夹！\n\n" +
                "【第 2 步 · 放心清垃圾】\n点左侧绿色按钮「一键安全清理垃圾」，只删无用网页缓存与日志，绝不删登录态、聊天记录、本地模型和代码！\n\n" +
                "【第 3 步 · 以后不再塞爆 C 盘】\n点「把大文件搬出 C 盘」，选一个 D/E 盘文件夹，以后新下载的模型和开发缓存自动存到那里。\n\n" +
                "护盘提示：每 1~2 个月清一次最护固态硬盘，不要天天清！",
                "新手怎么用 - AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information);

            _win.Loaded  += (s, e) => { Log("欢迎使用 AI-NoPoop v" + CoreEngine.Version + " 独立绿色版！正在自动体检..."); StartScanAsync(); };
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
                _txtStatus.Text = "状态：" + text;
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
                    Target = string.IsNullOrEmpty(val) ? "(未设置，默认落 C 盘)" : val,
                    Status = !string.IsNullOrEmpty(val) ? (exists ? "已收口" : "待创建") : "默认",
                    SizeMB = mb
                });
            }
            _gridHub.ItemsSource = rows;
        }

        private static void StartScanAsync()
        {
            _btnScan.IsEnabled = false;
            _btnClean.IsEnabled = false;
            SetStatus("正在后台扫描 30+ 款 AI 目录...", "#FBBF24");

            Task.Run(() => CoreEngine.RunAudit()).ContinueWith(t => {
                _win.Dispatcher.Invoke(() => {
                    try
                    {
                        _lastAudit = t.Result;
                        _kpiApps.Text  = _lastAudit.Apps.Count + " 类";
                        _kpiTotal.Text = _lastAudit.GrandGB + " GB";
                        _kpiHot.Text   = _lastAudit.HotCount + " 类";
                        _kpiClean.Text = _lastAudit.CleanMB + " MB";
                        _gridApps.ItemsSource   = _lastAudit.Apps;
                        _gridCaches.ItemsSource = _lastAudit.Caches;
                        RefreshHubGrid();
                        SetStatus("体检完成", "#4ADE80");
                        if (_lastAudit.CleanMB >= 200)
                        {
                            _txtGuide.Text = string.Format("体检完成！共发现 {0} 类 AI 软件占了 {1} GB，其中有 {2} MB 纯垃圾缓存可以立刻放心删掉 -> 点左侧绿色按钮「第二步：一键安全清理垃圾」即可！",
                                _lastAudit.Apps.Count, _lastAudit.GrandGB, _lastAudit.CleanMB);
                        }
                        else
                        {
                            _txtGuide.Text = string.Format("体检完成！你的电脑很干净（可清垃圾仅 {0} MB，暂时不用清，护盘省寿命）。双击下面任意一行就能打开对应隐藏文件夹！", _lastAudit.CleanMB);
                        }
                        Log(string.Format("扫描完成：共 {0} 类 AI 软件（{1} GB，{2} 类 48h 活跃写盘），可安全释放 {3} MB。",
                            _lastAudit.Apps.Count, _lastAudit.GrandGB, _lastAudit.HotCount, _lastAudit.CleanMB));
                    }
                    catch (Exception ex)
                    {
                        SetStatus("扫描出错", "#FB7185");
                        Log("扫描异常：" + ex.Message);
                    }
                    finally
                    {
                        _btnScan.IsEnabled = true;
                        _btnClean.IsEnabled = true;
                    }
                });
            });
        }

        private static void RunCleanInteractive()
        {
            if (_lastAudit == null || _lastAudit.Caches.Count == 0)
            {
                MessageBox.Show("当前没有需要清理的绿档纯缓存！", "AI-NoPoop 提示", MessageBoxButton.OK, MessageBoxImage.Information);
                return;
            }
            var ans = MessageBox.Show(
                string.Format("即将安全清理绿档纯缓存，预计最多释放 {0} MB。\n\n只清理：网页 Cache / JS 缓存 / 日志 / pip·uv·npm 缓存 / Temp\n绝不触碰：登录账号、聊天记录、本地大模型和代码项目！\n\n确认开始「一键安全清理垃圾」吗？", _lastAudit.CleanMB),
                "确认一键擦屁股", MessageBoxButton.YesNo, MessageBoxImage.Question);
            if (ans != MessageBoxResult.Yes) return;

            _btnClean.IsEnabled = false;
            SetStatus("正在清理绿档纯缓存...", "#4ADE80");
            double cBefore = Math.Round(new DriveInfo("C").AvailableFreeSpace / 1073741824.0, 2);

            Task.Run(() => {
                long freed = 0;
                foreach (var item in _lastAudit.Caches) freed += CoreEngine.WipeDirectoryContentsSafe(item.Path);
                return freed;
            }).ContinueWith(t => {
                _win.Dispatcher.Invoke(() => {
                    double freedMB = Math.Round(t.Result / 1048576.0, 1);
                    double cAfter = Math.Round(new DriveInfo("C").AvailableFreeSpace / 1073741824.0, 2);
                    Log(string.Format("一键擦屁股完成！共释放 {0} MB（C 盘可用：{1} GB -> {2} GB）", freedMB, cBefore, cAfter));
                    MessageBox.Show(string.Format("清理完成！\n共释放：{0} MB\nC 盘可用空间：{1} GB -> {2} GB", freedMB, cBefore, cAfter), "AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information);
                    StartScanAsync();
                });
            });
        }

        private static void RunHubInteractive()
        {
            _tabs.SelectedIndex = 2;
            using (var fbd = new WinForms.FolderBrowserDialog())
            {
                fbd.Description = "请选择一个数据盘文件夹作为统一的 AI_Hub 目录（例如 D:\\AI_Hub）";
                fbd.ShowNewFolderButton = true;
                if (fbd.ShowDialog() != WinForms.DialogResult.OK) return;

                string hubRoot = fbd.SelectedPath.TrimEnd('\\');
                if (!hubRoot.EndsWith("AI_Hub", StringComparison.OrdinalIgnoreCase)) hubRoot = Path.Combine(hubRoot, "AI_Hub");

                var ans = MessageBox.Show(
                    "将自动备份现有环境变量，并把以下官方环境变量收口至：\n" + hubRoot + "\n\n• HF_HOME / OLLAMA_MODELS (若未设置)\n• PIP_CACHE_DIR / UV_CACHE_DIR / NPM_CONFIG_CACHE\n• PLAYWRIGHT_BROWSERS_PATH\n\n确认应用吗？",
                    "确认「把大文件搬出 C 盘」", MessageBoxButton.YesNo, MessageBoxImage.Question);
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
                foreach (var kv in map)
                {
                    Directory.CreateDirectory(kv.Value);
                    Environment.SetEnvironmentVariable(kv.Key, kv.Value, EnvironmentVariableTarget.User);
                }
                RefreshHubGrid();
                Log("去别处拉设置完成！原环境变量已备份至：" + bak);
                MessageBox.Show("设置成功！重启相关 AI 软件或终端后即自动生效。\n原环境变量已备份至：\n" + bak, "完成", MessageBoxButton.OK, MessageBoxImage.Information);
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
                _txtWatchTitle.Text = "实时监控摄像头（抓偷写）";
                _btnWatch.Background = (Brush)new BrushConverter().ConvertFromString("#17223B");
                _txtDiskSpeed.Text = "物理 SSD 实时写入：已停止监控";
                SetStatus("监控已停止", "#38BDF8");
                Log("监控摄像头已关闭。");
                return;
            }

            _watchOn = true;
            _txtWatchTitle.Text = "⏹ 点击停止监控摄像头";
            _btnWatch.Background = (Brush)new BrushConverter().ConvertFromString("#BE123C");
            SetStatus("实时监控摄像头运行中...", "#FB7185");
            Log("监控摄像头已开启（每 5 秒监测全机物理 SSD 真实写入速度 + AI 目录活跃写盘）...");

            _camMark = DateTime.Now;
            try
            {
                _diskCounter = new PerformanceCounter("PhysicalDisk", "Disk Write Bytes/sec", "_Total");
                _diskCounter.NextValue();
            }
            catch { _diskCounter = null; }

            var watchList = new List<Tuple<string, string>>
            {
                Tuple.Create("Antigravity", Path.Combine(CoreEngine.RoamApp, "Antigravity")),
                Tuple.Create("Antigravity(.gemini)", Path.Combine(CoreEngine.UserHome, ".gemini")),
                Tuple.Create("WorkBuddy", Path.Combine(CoreEngine.UserHome, ".workbuddy")),
                Tuple.Create("OpenAI/Codex", Path.Combine(CoreEngine.UserHome, ".codex")),
                Tuple.Create("Cursor", Path.Combine(CoreEngine.RoamApp, "Cursor")),
                Tuple.Create("Claude", Path.Combine(CoreEngine.RoamApp, "Claude")),
                Tuple.Create("Google助手", Path.Combine(CoreEngine.LocalApp, @"Google\Google")),
                Tuple.Create("Chrome缓存", Path.Combine(CoreEngine.LocalApp, @"Google\Chrome\User Data\Default\Cache"))
            }.Where(x => Directory.Exists(x.Item2)).ToList();

            _watchTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(5) };
            _watchTimer.Tick += (s, e) => {
                if (!_watchOn) return;
                DateTime mark = _camMark;
                DateTime now = DateTime.Now;
                _camMark = now;

                Task.Run(() => {
                    string speed = "N/A";
                    if (_diskCounter != null)
                    {
                        try { speed = Math.Round(_diskCounter.NextValue() / 1048576.0, 2) + " MB/s"; } catch { }
                    }
                    var caught = new List<string>();
                    foreach (var w in watchList)
                    {
                        long b, m; int f, mf;
                        CoreEngine.ScanDirectoryRecursive(w.Item2, mark, out b, out f, out m, out mf);
                        if (mf > 0) caught.Add(string.Format("{0} (+{1}文件/{2}MB)", w.Item1, mf, Math.Round(m / 1048576.0, 2)));
                    }
                    return Tuple.Create(speed, caught);
                }).ContinueWith(t => {
                    if (!_watchOn) return;
                    _win.Dispatcher.BeginInvoke((Action)(() => {
                        _txtDiskSpeed.Text = "物理 SSD 实时写入：" + t.Result.Item1;
                        if (t.Result.Item2.Count > 0)
                            Log("[抓到现行!] SSD " + t.Result.Item1 + " | 活跃写盘 -> " + string.Join(" ; ", t.Result.Item2));
                        else
                            Log("[风平浪静] 全机物理 SSD 写入：" + t.Result.Item1 + " | 监控 AI 目录无新增写入");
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
            bool exists = (check.ExitCode == 0);

            if (exists)
            {
                var ans = MessageBox.Show("「省心自动擦屁股」计划任务当前已开启（0 后台常驻）。\n\n点「是(Yes)」：关闭并彻底卸载任务\n点「否(No)」：保持开启", "自动擦屁股设置", MessageBoxButton.YesNo, MessageBoxImage.Question);
                if (ans == MessageBoxResult.Yes)
                {
                    var del = Process.Start(new ProcessStartInfo("schtasks.exe", "/Delete /TN \"" + taskName + "\" /F") { CreateNoWindow = true, UseShellExecute = false });
                    del.WaitForExit();
                    Log("已关闭并彻底卸载「省心自动擦屁股」计划任务。");
                    MessageBox.Show("已关闭自动擦屁股任务。", "AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information);
                }
            }
            else
            {
                var ans = MessageBox.Show("开启「省心自动擦屁股」护盘定时任务？\n\n• 每 30 天静默检查一次（0 后台常驻内存）\n• 仅当绿档纯缓存 >= 2 GB 时才自动清理，否则跳过\n• 绝不碰账号登录、聊天记录与代码\n\n确认开启吗？", "开启自动擦屁股", MessageBoxButton.YesNo, MessageBoxImage.Question);
                if (ans == MessageBoxResult.Yes)
                {
                    string exePath = Assembly.GetExecutingAssembly().Location;
                    string tr = string.Format("\\\"{0}\\\" --autowipe 2048", exePath);
                    var add = Process.Start(new ProcessStartInfo("schtasks.exe", string.Format("/Create /SC DAILY /MO 30 /ST 12:30 /TN \"{0}\" /TR \"{1}\" /F", taskName, tr)) { CreateNoWindow = true, UseShellExecute = false });
                    add.WaitForExit();
                    if (add.ExitCode == 0)
                    {
                        Log("已启用「省心自动擦屁股」：每 30 天检查一次，超 2 GB 自动安全清理。");
                        MessageBox.Show("开启成功！（每 30 天且超 2 GB 才自动清理）", "AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information);
                    }
                    else
                    {
                        MessageBox.Show("创建计划任务失败，可右键以管理员身份运行本软件后再试。", "提示", MessageBoxButton.OK, MessageBoxImage.Warning);
                    }
                }
            }
        }

        private static void CheckForUpdatesAsync()
        {
            _btnUpdate.IsEnabled = false;
            Log("正在向 GitHub 查询最新版本（仅手动点击时联网）...");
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
                        Log("检查更新失败：无法连接 GitHub API（请检查网络/代理）。");
                        var r = MessageBox.Show("暂时无法连接到 GitHub 检查更新（可能需要代理）。\n是否直接用浏览器打开 Releases 页面手动查看？", "检查更新", MessageBoxButton.YesNo, MessageBoxImage.Information);
                        if (r == MessageBoxResult.Yes) Process.Start("https://github.com/daguov6-beep/AI-NoPoop/releases/latest");
                        return;
                    }
                    string latest = (t.Result ?? "").Trim();
                    string curTag = "v" + CoreEngine.Version;
                    if (string.IsNullOrEmpty(latest) || string.Equals(latest, curTag, StringComparison.OrdinalIgnoreCase))
                    {
                        Log("检查更新完成：当前已是最新版本 (" + curTag + ")。");
                        MessageBox.Show("当前已是最新版本 (" + curTag + ")，无需更新！", "检查更新 - AI-NoPoop", MessageBoxButton.OK, MessageBoxImage.Information);
                    }
                    else
                    {
                        Log("发现新版本：" + latest + "（当前 " + curTag + "）！");
                        var r = MessageBox.Show("发现新版本：" + latest + "（当前版本：" + curTag + "）！\n\n是否立即打开 GitHub 下载最新绿色版？", "发现新版本", MessageBoxButton.YesNo, MessageBoxImage.Information);
                        if (r == MessageBoxResult.Yes) Process.Start("https://github.com/daguov6-beep/AI-NoPoop/releases/latest");
                    }
                });
            });
        }

        private static void OpenHtmlReport()
        {
            if (_lastAudit == null)
            {
                MessageBox.Show("请等首次体检扫描完成后再导出战报！", "提示", MessageBoxButton.OK, MessageBoxImage.Information);
                return;
            }
            string path = CoreEngine.ExportHtmlReport(_lastAudit);
            Log("网页战报已生成并打开：" + path);
            Process.Start(path);
        }
    }
}
