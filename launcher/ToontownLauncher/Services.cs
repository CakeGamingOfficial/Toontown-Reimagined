using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Net;
using System.Net.Http;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

namespace ToontownLauncher
{
    sealed class LauncherConfig
    {
        public string Address;
        public int Port;
        public string Release;
        public string MainRelease;
        public string ExperimentalRelease;
        public string Branch;
        public string InstalledBranch;
        public string WindowMode;
        public int Width;
        public int Height;
        public List<SavedServer> Servers = new List<SavedServer>();
        // What the launcher does once the game is open: return, minimize or close.
        public string AfterStart = "return";
        public bool Music = true;
        // A launcher in a release that turned out not to be newer than this one.
        public string LauncherSkip = "";
        // The release each channel had before its last update, for What's New.
        public string MainBefore = "";
        public string ExperimentalBefore = "";
        // The main release that somebody on Experimental was last told about.
        public string MoveTold = "";

        public LauncherConfig()
        {
            Address = "";
            Port = 4343;
            Release = "";
            MainRelease = "";
            ExperimentalRelease = "";
            Branch = "main";
            InstalledBranch = "";
            WindowMode = "windowed";
            Width = 0;
            Height = 0;
        }

        public static LauncherConfig Load(string path)
        {
            var config = new LauncherConfig();
            if (!File.Exists(path))
                return config;
            var hadMain = false;
            var hadExperimental = false;
            try
            {
                var serializer = new JavaScriptSerializer();
                var root = serializer.DeserializeObject(File.ReadAllText(path)) as Dictionary<string, object>;
                if (root == null)
                    return config;
                if (root.ContainsKey("address") && root["address"] != null)
                    config.Address = root["address"].ToString();
                if (root.ContainsKey("port") && root["port"] != null)
                    config.Port = Convert.ToInt32(root["port"]);
                if (root.ContainsKey("release") && root["release"] != null)
                    config.Release = root["release"].ToString();
                if (root.ContainsKey("mainRelease") && root["mainRelease"] != null)
                {
                    hadMain = true;
                    config.MainRelease = root["mainRelease"].ToString();
                }
                if (root.ContainsKey("experimentalRelease") && root["experimentalRelease"] != null)
                {
                    hadExperimental = true;
                    config.ExperimentalRelease = root["experimentalRelease"].ToString();
                }
                if (root.ContainsKey("branch") && root["branch"] != null && ReleaseClient.IsBranchName(root["branch"].ToString()))
                    config.Branch = ReleaseClient.Channel(root["branch"].ToString().Trim());
                if (root.ContainsKey("installedBranch") && root["installedBranch"] != null && ReleaseClient.IsBranchName(root["installedBranch"].ToString()))
                    config.InstalledBranch = ReleaseClient.Channel(root["installedBranch"].ToString().Trim());
                if (root.ContainsKey("window") && root["window"] != null)
                {
                    var mode = root["window"].ToString();
                    if (mode == "windowed" || mode == "borderless" || mode == "fullscreen")
                        config.WindowMode = mode;
                }
                if (root.ContainsKey("width") && root["width"] != null)
                    config.Width = Convert.ToInt32(root["width"]);
                if (root.ContainsKey("height") && root["height"] != null)
                    config.Height = Convert.ToInt32(root["height"]);
                if (root.ContainsKey("afterStart") && root["afterStart"] != null)
                {
                    var after = root["afterStart"].ToString();
                    if (after == "return" || after == "minimize" || after == "close")
                        config.AfterStart = after;
                }
                if (root.ContainsKey("music") && root["music"] is bool)
                    config.Music = (bool)root["music"];
                if (root.ContainsKey("launcherSkip") && root["launcherSkip"] != null)
                    config.LauncherSkip = root["launcherSkip"].ToString();
                if (root.ContainsKey("mainBefore") && root["mainBefore"] != null)
                    config.MainBefore = root["mainBefore"].ToString();
                if (root.ContainsKey("experimentalBefore") && root["experimentalBefore"] != null)
                    config.ExperimentalBefore = root["experimentalBefore"].ToString();
                if (root.ContainsKey("moveTold") && root["moveTold"] != null)
                    config.MoveTold = root["moveTold"].ToString();
                var servers = root.ContainsKey("servers") ? root["servers"] as IList : null;
                if (servers != null)
                    foreach (var item in servers)
                    {
                        var row = item as Dictionary<string, object>;
                        if (row == null || !row.ContainsKey("name") || !row.ContainsKey("address") || row["name"] == null || row["address"] == null)
                            continue;
                        var server = new SavedServer();
                        server.Name = row["name"].ToString();
                        server.Address = row["address"].ToString();
                        if (row.ContainsKey("port"))
                            server.Port = Convert.ToInt32(row["port"]);
                        config.Servers.Add(server);
                    }
            }
            catch (Exception)
            {
            }
            if (config.Port < 1 || config.Port > 65535)
                config.Port = 4343;
            if (!hadMain && !hadExperimental && !string.IsNullOrEmpty(config.Release))
            {
                if (ReleaseClient.IsExperimental(config.InstalledBranch))
                    config.ExperimentalRelease = config.Release;
                else
                    config.MainRelease = config.Release;
            }
            if (!ReleaseClient.IsBranchName(config.Branch))
                config.Branch = "main";
            if (config.InstalledBranch != null && config.InstalledBranch.Length > 0 && !ReleaseClient.IsBranchName(config.InstalledBranch))
                config.InstalledBranch = "";
            if (config.WindowMode != "windowed" && config.WindowMode != "borderless" && config.WindowMode != "fullscreen")
                config.WindowMode = "windowed";
            if (config.Width < 640 || config.Height < 480)
            {
                config.Width = 0;
                config.Height = 0;
            }
            return config;
        }

        public void Save(string path)
        {
            var root = new Dictionary<string, object>();
            root["address"] = Address ?? "";
            root["port"] = Port;
            root["release"] = TagFor(Branch);
            root["mainRelease"] = MainRelease ?? "";
            root["experimentalRelease"] = ExperimentalRelease ?? "";
            root["branch"] = Branch ?? "main";
            root["installedBranch"] = InstalledBranch ?? "";
            root["window"] = WindowMode ?? "windowed";
            root["width"] = Width;
            root["height"] = Height;
            root["afterStart"] = AfterStart ?? "return";
            root["music"] = Music;
            root["launcherSkip"] = LauncherSkip ?? "";
            root["mainBefore"] = MainBefore ?? "";
            root["experimentalBefore"] = ExperimentalBefore ?? "";
            root["moveTold"] = MoveTold ?? "";
            var servers = new List<object>();
            foreach (var server in Servers)
            {
                var row = new Dictionary<string, object>();
                row["name"] = server.Name;
                row["address"] = server.Address;
                row["port"] = server.Port;
                servers.Add(row);
            }
            root["servers"] = servers;
            var serializer = new JavaScriptSerializer();
            File.WriteAllText(path, serializer.Serialize(root));
        }

        public string TagFor(string channel)
        {
            if (ReleaseClient.IsExperimental(channel))
                return ExperimentalRelease ?? "";
            return MainRelease ?? "";
        }

        public string CameFrom(string channel)
        {
            return (ReleaseClient.IsExperimental(channel) ? ExperimentalBefore : MainBefore) ?? "";
        }

        public void SetCameFrom(string channel, string tag)
        {
            if (ReleaseClient.IsExperimental(channel))
                ExperimentalBefore = tag;
            else
                MainBefore = tag;
        }

        public void SetTag(string channel, string tag)
        {
            if (tag == null)
                tag = "";
            if (ReleaseClient.IsExperimental(channel))
                ExperimentalRelease = tag;
            else
                MainRelease = tag;
            Release = tag;
            InstalledBranch = ReleaseClient.Channel(channel);
        }
    }

    static class DisplayFile
    {
        public static string PathForGame()
        {
            return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Godot", "app_userdata", "Toontown-Reimagined", "display.cfg");
        }

        public static void ReadInto(LauncherConfig config)
        {
            var path = PathForGame();
            if (!File.Exists(path))
                return;
            try
            {
                var lines = File.ReadAllLines(path);
                var mode = config.WindowMode;
                var width = config.Width;
                var height = config.Height;
                foreach (var raw in lines)
                {
                    string value;
                    if (Take(raw, "mode", out value))
                    {
                        if (value == "windowed" || value == "borderless" || value == "fullscreen")
                            mode = value;
                    }
                    else if (Take(raw, "width", out value))
                    {
                        int parsed;
                        if (int.TryParse(value, out parsed) && parsed >= 0)
                            width = parsed;
                    }
                    else if (Take(raw, "height", out value))
                    {
                        int parsed;
                        if (int.TryParse(value, out parsed) && parsed >= 0)
                            height = parsed;
                    }
                }
                config.WindowMode = mode;
                if (width < 640 || height < 480)
                {
                    config.Width = 0;
                    config.Height = 0;
                }
                else
                {
                    config.Width = width;
                    config.Height = height;
                }
            }
            catch (Exception)
            {
            }
        }

        public static void Write(LauncherConfig config)
        {
            var path = PathForGame();
            var vsync = "true";
            var extra = new List<string>();
            if (File.Exists(path))
            {
                var lines = File.ReadAllLines(path);
                foreach (var raw in lines)
                {
                    string value;
                    if (Take(raw, "vsync", out value))
                        vsync = value == "false" ? "false" : "true";
                    else if (Take(raw, "mode", out value) || Take(raw, "fullscreen", out value) || Take(raw, "width", out value) || Take(raw, "height", out value))
                        continue;
                    else if (raw.Trim().Length == 0 || raw.Trim().StartsWith("[") || raw.Trim().StartsWith(";"))
                        continue;
                    else
                        extra.Add(raw.Trim());
                }
            }
            var mode = config.WindowMode;
            if (mode != "windowed" && mode != "borderless" && mode != "fullscreen")
                mode = "windowed";
            var width = config.Width;
            var height = config.Height;
            if (width < 640 || height < 480)
            {
                width = 0;
                height = 0;
            }
            var text = new StringBuilder();
            text.Append("[display]\n\n");
            text.Append("mode=\"");
            text.Append(mode);
            text.Append("\"\nfullscreen=");
            text.Append(mode == "windowed" ? "false" : "true");
            text.Append("\nvsync=");
            text.Append(vsync);
            text.Append("\nwidth=");
            text.Append(width);
            text.Append("\nheight=");
            text.Append(height);
            text.Append("\n");
            foreach (var line in extra)
            {
                text.Append(line);
                text.Append("\n");
            }
            var dir = Path.GetDirectoryName(path);
            if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir))
                Directory.CreateDirectory(dir);
            File.WriteAllText(path, text.ToString());
        }

        static bool Take(string raw, string key, out string value)
        {
            value = "";
            var line = raw.Trim();
            if (!line.StartsWith(key))
                return false;
            var rest = line.Substring(key.Length).Trim();
            if (!rest.StartsWith("="))
                return false;
            rest = rest.Substring(1).Trim();
            if (rest.Length >= 2 && rest[0] == '"' && rest[rest.Length - 1] == '"')
                rest = rest.Substring(1, rest.Length - 2);
            value = rest;
            return true;
        }
    }

    sealed class ReleasePack
    {
        public string Name;
        public string Url;
        public long Size = -1;
        public string Sha256 = "";
    }

    // One release's patch notes.
    sealed class ReleaseNote
    {
        public string Tag;
        public string Body;
        public DateTime Published;
    }

    sealed class ReleaseInfo
    {
        // This channel's releases, newest first.
        public List<ReleaseNote> History = new List<ReleaseNote>();
        public string Tag;
        public string Name;
        public string Page;
        public string Body;
        public List<ReleasePack> Packs;
        // Toontown.exe, when the release holds one. A new version of Godot makes
        // packs that an older Toontown.exe can not open.
        public ReleasePack Game;
        // This launcher, when the release holds one.
        public ReleasePack Launcher;
        // A small update holds only what changed since this full release.
        public string Base = "";
        // On Experimental, the main release that came out after the newest pre-release.
        public string NewerMain = "";

        public ReleaseInfo()
        {
            Packs = new List<ReleasePack>();
        }
    }

    static class ReleaseClient
    {
        static string ReleasesUrl = "https://api.github.com/repos/CakeGamingOfficial/Toontown-Reimagined/releases?per_page=100";

#if TESTS
        public static void UseList(string url) { ReleasesUrl = url; }
#endif

        // A small update has a pack with this name. The middle is the full release it goes on.
        public static readonly Regex UpdateName = new Regex(@"^update_(.+)\.pck$", RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

        // Old test pre-releases with -FO in the tag or the name are left out.
        static readonly Regex OverhaulMark = new Regex("-FO(?![A-Za-z])", RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

        public static bool IsBranchName(string name)
        {
            if (string.IsNullOrEmpty(name))
                return false;
            var text = name.Trim();
            return string.Equals(text, "main", StringComparison.OrdinalIgnoreCase) || string.Equals(text, "experimental", StringComparison.OrdinalIgnoreCase) || IsRetired(text);
        }

        public static bool IsExperimental(string branch)
        {
            return string.Equals(branch, "experimental", StringComparison.OrdinalIgnoreCase);
        }

        // The old Facility Overhaul choice. Whoever had it picked gets Experimental.
        static bool IsRetired(string branch)
        {
            return string.Equals(branch, "facility-overhaul", StringComparison.OrdinalIgnoreCase);
        }

        // One of the two channels. Anything else is main.
        public static string Channel(string branch)
        {
            if (IsExperimental(branch) || IsRetired(branch))
                return "experimental";
            return "main";
        }

        static string NoneYet(string branch)
        {
            return IsExperimental(branch) ? "Experimental has no pre-release yet." : "Main has no full release yet.";
        }

        static bool HasOverhaulMark(Dictionary<string, object> row)
        {
            foreach (var key in new[] { "tag_name", "name" })
            {
                if (row.ContainsKey(key) && row[key] != null && OverhaulMark.IsMatch(row[key].ToString()))
                    return true;
            }
            return false;
        }

        public static async Task<ReleaseInfo> GetLatestAsync(string branch, CancellationToken cancel)
        {
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
            using (var http = new HttpClient())
            {
                http.Timeout = TimeSpan.FromSeconds(30);
                var request = new HttpRequestMessage(HttpMethod.Get, ReleasesUrl);
                request.Headers.TryAddWithoutValidation("User-Agent", "ToontownLauncher");
                request.Headers.TryAddWithoutValidation("Accept", "application/vnd.github+json");
                using (var response = await http.SendAsync(request, cancel))
                {
                    if (response.StatusCode == HttpStatusCode.NotFound)
                        throw new InvalidOperationException("GitHub has no release yet.");
                    if (!response.IsSuccessStatusCode)
                        throw new InvalidOperationException("GitHub returned an error (" + (int)response.StatusCode + ").");
                    var json = await response.Content.ReadAsStringAsync();
                    return ParseList(json, branch);
                }
            }
        }

        static ReleaseInfo ParseList(string json, string branch)
        {
            var serializer = new JavaScriptSerializer();
            serializer.MaxJsonLength = int.MaxValue;
            var list = serializer.DeserializeObject(json) as IList;
            var early = IsExperimental(branch);
            if (list == null || list.Count == 0)
                throw new InvalidOperationException(NoneYet(branch));
            var history = new List<ReleaseNote>();
            Dictionary<string, object> newest = null;
            var newestAt = DateTime.MinValue;
            var main = "";
            var mainAt = DateTime.MinValue;
            foreach (var item in list)
            {
                var row = item as Dictionary<string, object>;
                if (row == null || IsTrue(row, "draft"))
                    continue;
                if (early && !IsTrue(row, "prerelease") && PublishedAt(row) > mainAt && row.ContainsKey("tag_name") && row["tag_name"] != null)
                {
                    main = row["tag_name"].ToString().Trim();
                    mainAt = PublishedAt(row);
                }
                if (IsTrue(row, "prerelease") != early)
                    continue;
                if (HasOverhaulMark(row))
                    continue;
                var published = PublishedAt(row);
                if (row.ContainsKey("tag_name") && row["tag_name"] != null)
                {
                    var note = new ReleaseNote();
                    note.Tag = row["tag_name"].ToString().Trim();
                    note.Body = row.ContainsKey("body") && row["body"] != null ? row["body"].ToString().Trim() : "";
                    note.Published = published;
                    history.Add(note);
                }
                if (newest == null || published > newestAt)
                {
                    newest = row;
                    newestAt = published;
                }
            }
            if (newest == null)
                throw new InvalidOperationException(NoneYet(branch));
            var info = ParseRelease(newest);
            history.Sort(delegate (ReleaseNote a, ReleaseNote b) { return b.Published.CompareTo(a.Published); });
            info.History = history;
            if (mainAt > newestAt)
                info.NewerMain = main;
            if (info.Base.Length > 0)
                AddBase(info, list);
            return info;
        }

        // Everything a small update leaves out comes from the full release under it.
        static void AddBase(ReleaseInfo info, IList list)
        {
            foreach (var item in list)
            {
                var row = item as Dictionary<string, object>;
                if (row == null || IsTrue(row, "draft") || !row.ContainsKey("tag_name") || row["tag_name"] == null)
                    continue;
                if (!string.Equals(row["tag_name"].ToString().Trim(), info.Base, StringComparison.OrdinalIgnoreCase))
                    continue;
                var full = ParseRelease(row);
                if (full.Base.Length > 0)
                    break;
                foreach (var pack in full.Packs)
                {
                    if (!info.Packs.Exists(delegate (ReleasePack have) { return string.Equals(have.Name, pack.Name, StringComparison.OrdinalIgnoreCase); }))
                        info.Packs.Add(pack);
                }
                info.Packs.Sort(ComparePacks);
                if (info.Game == null)
                    info.Game = full.Game;
                return;
            }
            throw new InvalidOperationException("This update goes on top of " + info.Base + ", and GitHub no longer has that release.");
        }

        static bool IsTrue(Dictionary<string, object> root, string key)
        {
            if (!root.ContainsKey(key) || root[key] == null)
                return false;
            if (root[key] is bool)
                return (bool)root[key];
            return string.Equals(root[key].ToString(), "true", StringComparison.OrdinalIgnoreCase);
        }

        static DateTime PublishedAt(Dictionary<string, object> root)
        {
            if (!root.ContainsKey("published_at") || root["published_at"] == null)
                return DateTime.MinValue;
            DateTime published;
            if (!DateTime.TryParse(root["published_at"].ToString(), CultureInfo.InvariantCulture, DateTimeStyles.AdjustToUniversal | DateTimeStyles.AssumeUniversal, out published))
                return DateTime.MinValue;
            return published;
        }

        static ReleaseInfo ParseRelease(Dictionary<string, object> root)
        {
            if (root == null || !root.ContainsKey("tag_name") || root["tag_name"] == null)
                throw new InvalidOperationException("GitHub did not return a release.");
            var info = new ReleaseInfo();
            info.Tag = root["tag_name"].ToString().Trim();
            if (info.Tag.Length == 0)
                throw new InvalidOperationException("GitHub did not return a release.");
            if (root.ContainsKey("name") && root["name"] != null)
                info.Name = root["name"].ToString().Trim();
            if (root.ContainsKey("html_url") && root["html_url"] != null)
                info.Page = root["html_url"].ToString().Trim();
            if (root.ContainsKey("body") && root["body"] != null)
                info.Body = root["body"].ToString().Trim();
            var assets = root.ContainsKey("assets") ? root["assets"] as IList : null;
            var seen = new Dictionary<string, bool>(StringComparer.OrdinalIgnoreCase);
            if (assets != null)
            {
                foreach (var item in assets)
                {
                    var asset = item as Dictionary<string, object>;
                    if (asset == null || !asset.ContainsKey("name") || asset["name"] == null)
                        continue;
                    var isGame = string.Equals(asset["name"].ToString().Trim(), "Toontown.exe", StringComparison.OrdinalIgnoreCase);
                    var isLauncher = string.Equals(asset["name"].ToString().Trim(), "ToontownLauncher.exe", StringComparison.OrdinalIgnoreCase);
                    var name = isGame ? "Toontown.exe" : isLauncher ? "ToontownLauncher.exe" : PackName(asset["name"].ToString());
                    if (name.Length == 0 || seen.ContainsKey(name))
                        continue;
                    if (!asset.ContainsKey("browser_download_url") || asset["browser_download_url"] == null)
                        continue;
                    var url = asset["browser_download_url"].ToString().Trim();
                    if (url.Length == 0)
                        continue;
                    var pack = new ReleasePack();
                    pack.Name = name;
                    pack.Url = url;
                    pack.Size = LongOf(asset, "size");
                    pack.Sha256 = Sha256Of(asset);
                    if (isGame)
                        info.Game = pack;
                    else if (isLauncher)
                        info.Launcher = pack;
                    else
                    {
                        info.Packs.Add(pack);
                        var update = UpdateName.Match(name);
                        if (update.Success)
                            info.Base = update.Groups[1].Value;
                    }
                    seen[name] = true;
                }
            }
            info.Packs.Sort(ComparePacks);
            var hasMain = false;
            foreach (var pack in info.Packs)
            {
                if (pack.Name == "Toontown.pck")
                    hasMain = true;
            }
            if (!hasMain)
                throw new InvalidOperationException("The latest release (" + info.Tag + ") has no Toontown.pck.");
            return info;
        }

        static long LongOf(Dictionary<string, object> root, string key)
        {
            long value;
            if (!root.ContainsKey(key) || root[key] == null)
                return -1;
            if (!long.TryParse(Convert.ToString(root[key], CultureInfo.InvariantCulture), NumberStyles.Integer, CultureInfo.InvariantCulture, out value))
                return -1;
            return value;
        }

        // GitHub lists each release file's fingerprint as "sha256:" and 64 letters.
        static string Sha256Of(Dictionary<string, object> asset)
        {
            const string mark = "sha256:";
            if (!asset.ContainsKey("digest") || asset["digest"] == null)
                return "";
            var text = asset["digest"].ToString().Trim();
            if (!text.StartsWith(mark, StringComparison.OrdinalIgnoreCase) || text.Length != mark.Length + 64)
                return "";
            return text.Substring(mark.Length);
        }

        static string PackName(string name)
        {
            if (string.IsNullOrEmpty(name))
                return "";
            var file = Path.GetFileName(name.Trim());
            if (!string.Equals(file, name.Trim(), StringComparison.Ordinal))
                return "";
            if (file.Length < 5 || !file.EndsWith(".pck", StringComparison.OrdinalIgnoreCase))
                return "";
            if (file.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0)
                return "";
            return file;
        }

        static int ComparePacks(ReleasePack a, ReleasePack b)
        {
            var aMain = a.Name == "Toontown.pck";
            var bMain = b.Name == "Toontown.pck";
            if (aMain != bMain)
                return aMain ? -1 : 1;
            return string.Compare(a.Name, b.Name, StringComparison.OrdinalIgnoreCase);
        }
    }

    static class PackFile
    {
        // True when this computer already has the exact file the release holds, so
        // it does not need to come down again. The size is checked first because
        // reading a whole pack takes several seconds.
        public static Task<bool> MatchesAsync(string path, ReleasePack pack, IProgress<int> progress, CancellationToken cancel)
        {
            return Task.Run(delegate { return Matches(path, pack, progress, cancel); }, cancel);
        }

        // Reading every pack takes a while, and most of them stay the same between
        // updates. One that was read before and has not been touched since is not read
        // again. Repair Game skips this and reads them all.
        public static async Task<bool> KnownAsync(string path, ReleasePack pack, bool again, IProgress<int> progress, CancellationToken cancel)
        {
            if (!again && pack.Size > 0 && pack.Sha256.Length > 0 && File.Exists(path) && new FileInfo(path).Length == pack.Size && ReadSeen(path) == Mark(path, pack))
                return true;
            var same = await MatchesAsync(path, pack, progress, cancel);
            if (same)
                WriteSeen(path, pack);
            return same;
        }

        static string Mark(string path, ReleasePack pack)
        {
            return pack.Size + " " + File.GetLastWriteTimeUtc(path).Ticks + " " + pack.Sha256.ToLowerInvariant();
        }

        static string SeenFile(string path)
        {
            return Path.Combine(Path.GetDirectoryName(path), "checked.txt");
        }

        static List<string> SeenLines(string path)
        {
            try
            {
                if (File.Exists(SeenFile(path)))
                    return new List<string>(File.ReadAllLines(SeenFile(path)));
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            return new List<string>();
        }

        static string ReadSeen(string path)
        {
            var start = Path.GetFileName(path) + "|";
            foreach (var line in SeenLines(path))
                if (line.StartsWith(start, StringComparison.OrdinalIgnoreCase))
                    return line.Substring(start.Length);
            return "";
        }

        // Keeps a note that this file was read and is right.
        public static void WriteSeen(string path, ReleasePack pack)
        {
            var start = Path.GetFileName(path) + "|";
            var lines = SeenLines(path);
            lines.RemoveAll(delegate (string line) { return line.StartsWith(start, StringComparison.OrdinalIgnoreCase); });
            try
            {
                lines.Add(start + Mark(path, pack));
                File.WriteAllLines(SeenFile(path), lines.ToArray());
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }

        static bool Matches(string path, ReleasePack pack, IProgress<int> progress, CancellationToken cancel)
        {
            if (pack.Size <= 0 || pack.Sha256.Length == 0 || !File.Exists(path))
                return false;
            try
            {
                if (new FileInfo(path).Length != pack.Size)
                    return false;
                using (var sha = SHA256.Create())
                using (var input = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.Read, 1024 * 1024, FileOptions.SequentialScan))
                {
                    var buffer = new byte[1024 * 1024];
                    long got = 0;
                    var last = -1;
                    while (true)
                    {
                        cancel.ThrowIfCancellationRequested();
                        var read = input.Read(buffer, 0, buffer.Length);
                        if (read <= 0)
                            break;
                        sha.TransformBlock(buffer, 0, read, null, 0);
                        got += read;
                        var pct = (int)(got * 100L / pack.Size);
                        if (progress != null && pct != last)
                        {
                            last = pct;
                            progress.Report(pct);
                        }
                    }
                    sha.TransformFinalBlock(buffer, 0, 0);
                    var found = BitConverter.ToString(sha.Hash).Replace("-", "");
                    return string.Equals(found, pack.Sha256, StringComparison.OrdinalIgnoreCase);
                }
            }
            catch (IOException)
            {
                return false;
            }
            catch (UnauthorizedAccessException)
            {
                return false;
            }
        }

        public static void Replace(string partial, string finalPath)
        {
            if (!File.Exists(partial))
                throw new IOException("The download did not finish.");
            if (!File.Exists(finalPath))
            {
                File.Move(partial, finalPath);
                return;
            }
            var backup = finalPath + ".previous";
            if (File.Exists(backup))
                File.Delete(backup);
            File.Move(finalPath, backup);
            try
            {
                File.Move(partial, finalPath);
            }
            catch
            {
                if (!File.Exists(finalPath) && File.Exists(backup))
                    File.Move(backup, finalPath);
                throw;
            }
            // Windows keeps a program's file while it runs. The new one is already
            // in place, so the old one can wait for the next update.
            try { File.Delete(backup); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }
    }

    static class GameStart
    {
        static readonly object Gate = new object();
        static DateTime Opened = DateTime.MinValue;

        [DllImport("user32.dll")]
        static extern bool AllowSetForegroundWindow(int processId);

        [DllImport("user32.dll")]
        static extern bool SetForegroundWindow(IntPtr hwnd);

        [DllImport("user32.dll")]
        static extern bool IsWindowVisible(IntPtr hwnd);

        [DllImport("user32.dll")]
        static extern bool GetWindowRect(IntPtr hwnd, out RECT rect);

        [DllImport("user32.dll")]
        static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint processId);

        [DllImport("user32.dll")]
        static extern bool EnumWindows(EnumProc callback, IntPtr param);

        delegate bool EnumProc(IntPtr hwnd, IntPtr param);

        struct RECT
        {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }

        public static bool Open(string exe, string arguments, string directory)
        {
            lock (Gate)
            {
                if (Opened != DateTime.MinValue && (DateTime.Now - Opened).TotalSeconds < 3)
                    return true;
                Opened = DateTime.Now;
            }
            try
            {
                AllowSetForegroundWindow(-1);
                var info = new ProcessStartInfo();
                // Straight to the game. Going through a shortcut or Explorer looks like a
                // virus to antivirus programs.
                info.FileName = exe;
                info.Arguments = arguments ?? "";
                info.WorkingDirectory = directory;
                info.UseShellExecute = true;
                Process.Start(info);
                return true;
            }
            catch (Exception)
            {
                lock (Gate)
                    Opened = DateTime.MinValue;
                return false;
            }
        }

        // True when this very copy of the game is open. Its files can not be replaced then.
        public static bool IsRunning(string exe)
        {
            foreach (var process in Process.GetProcessesByName("Toontown"))
            {
                try
                {
                    if (string.Equals(process.MainModule.FileName, exe, StringComparison.OrdinalIgnoreCase))
                        return true;
                }
                catch (Exception)
                {
                }
            }
            return false;
        }

        public static IntPtr FindGameWindow()
        {
            var pids = new List<int>();
            var processes = Process.GetProcessesByName("Toontown");
            foreach (var process in processes)
                pids.Add(process.Id);
            if (pids.Count == 0)
                return IntPtr.Zero;
            IntPtr best = IntPtr.Zero;
            var bestArea = 0;
            EnumWindows(delegate (IntPtr hwnd, IntPtr param)
            {
                uint windowPid;
                GetWindowThreadProcessId(hwnd, out windowPid);
                if (!pids.Contains((int)windowPid) || !IsWindowVisible(hwnd))
                    return true;
                RECT rect;
                if (!GetWindowRect(hwnd, out rect))
                    return true;
                var area = (rect.Right - rect.Left) * (rect.Bottom - rect.Top);
                if (area > bestArea)
                {
                    bestArea = area;
                    best = hwnd;
                }
                return true;
            }, IntPtr.Zero);
            return best;
        }

        public static void HandToGame(IntPtr gameWindow)
        {
            AllowSetForegroundWindow(-1);
            SetForegroundWindow(gameWindow);
        }

        public static int WindowProcessId(IntPtr hwnd)
        {
            uint processId;
            GetWindowThreadProcessId(hwnd, out processId);
            return (int)processId;
        }
    }
}
