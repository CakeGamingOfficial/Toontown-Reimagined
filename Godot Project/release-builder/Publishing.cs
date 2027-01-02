using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;

// Everything that has to do with GitHub: what the last full release holds, and
// putting a new one up. Uploading goes through GitHub's own program, gh.exe, which
// keeps the sign-in. This app never sees a password or a key.
namespace ReleaseBuilder
{
    sealed class HubFile
    {
        public string Name;
        public string Url;
        public string Sha256 = "";
        public long Size;
    }

    sealed class HubRelease
    {
        public string Tag;
        public bool Draft;
        public bool Early;
        public DateTime Published;
        public readonly List<HubFile> Files = new List<HubFile>();

        public HubFile Find(string name)
        {
            return Files.Find(delegate(HubFile file) { return string.Equals(file.Name, name, StringComparison.OrdinalIgnoreCase); });
        }

        public HubFile Update
        {
            get { return Files.Find(delegate(HubFile file) { return Hub.IsUpdate(file.Name); }); }
        }

        // The whole game, that a small update can go on top of.
        public bool Full
        {
            get { return !Draft && Update == null && Find("Toontown.pck") != null && Find("Toontown.exe") != null && Find("phase_3.pck") != null; }
        }
    }

    static class Hub
    {
        public const string Repo = "CakeGamingOfficial/Toontown-Reimagined";
        public const string Branch = "main";
        public static string Api = "https://api.github.com/repos/" + Repo + "/releases?per_page=100";
        public static string Program;

        public static bool IsUpdate(string name)
        {
            return Regex.IsMatch(name, @"^update_.+\.pck$", RegexOptions.IgnoreCase);
        }

        // The release a small update was made for.
        public static string BaseOf(string name)
        {
            return Regex.Match(name, @"^update_(.+)\.pck$", RegexOptions.IgnoreCase).Groups[1].Value;
        }

        public static List<HubRelease> Releases()
        {
            return Read(Encoding.UTF8.GetString(Get(Api, -1, -1)));
        }

        public static List<HubRelease> Read(string json)
        {
            var reader = new JavaScriptSerializer();
            reader.MaxJsonLength = int.MaxValue;
            var made = new List<HubRelease>();
            var rows = reader.DeserializeObject(json) as IList;
            if (rows == null)
                throw new Trouble("GitHub's answer made no sense. Try again in a minute.");
            foreach (var item in rows)
            {
                var row = item as Dictionary<string, object>;
                if (row == null)
                    continue;
                var release = new HubRelease();
                release.Tag = Word(row, "tag_name");
                release.Draft = Word(row, "draft") == "True";
                release.Early = Word(row, "prerelease") == "True";
                DateTime.TryParse(Word(row, "published_at"), CultureInfo.InvariantCulture, DateTimeStyles.AdjustToUniversal | DateTimeStyles.AssumeUniversal, out release.Published);
                var files = row.ContainsKey("assets") ? row["assets"] as IList : null;
                if (files != null)
                    foreach (Dictionary<string, object> file in files)
                    {
                        var one = new HubFile();
                        one.Name = Word(file, "name");
                        one.Url = Word(file, "browser_download_url");
                        one.Sha256 = Word(file, "digest").Replace("sha256:", "");
                        long.TryParse(Word(file, "size"), out one.Size);
                        release.Files.Add(one);
                    }
                made.Add(release);
            }
            made.Sort(delegate(HubRelease a, HubRelease b) { return b.Published.CompareTo(a.Published); });
            return made;
        }

        static string Word(Dictionary<string, object> row, string key)
        {
            return row.ContainsKey(key) && row[key] != null ? Convert.ToString(row[key], CultureInfo.InvariantCulture) : "";
        }

        public static HubRelease NewestFull(List<HubRelease> all)
        {
            return all.Find(delegate(HubRelease release) { return release.Full; });
        }

        public static HubRelease Newest(List<HubRelease> all)
        {
            return all.Find(delegate(HubRelease release) { return !release.Draft; });
        }

        static byte[] Get(string url, long from, long to)
        {
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
            for (var attempt = 1; ; attempt++)
            {
                try
                {
                    var request = (HttpWebRequest)WebRequest.Create(url);
                    request.UserAgent = "ToontownReleaseBuilder";
                    request.Timeout = 30000;
                    request.ReadWriteTimeout = 30000;
                    if (from >= 0)
                        request.AddRange(from, to);
                    using (var response = (HttpWebResponse)request.GetResponse())
                    {
                        // Never take a whole phase file by accident.
                        if (from >= 0 && response.StatusCode != HttpStatusCode.PartialContent)
                            throw new Trouble("GitHub would not send part of a file. Try again later, or make the full game.");
                        using (var stream = response.GetResponseStream())
                        using (var all = new MemoryStream())
                        {
                            stream.CopyTo(all);
                            if (from >= 0 && all.Length != to - from + 1)
                                throw new IOException("GitHub sent too little.");
                            return all.ToArray();
                        }
                    }
                }
                catch (Exception problem)
                {
                    if (problem is Trouble)
                        throw;
                    if (attempt >= 3)
                        throw new Trouble("Could not reach GitHub. Check the internet, then try again.\n" + problem.Message);
                    Thread.Sleep(1000 * attempt);
                }
            }
        }

        // A pack keeps a list of its files at its end, with a fingerprint of each. Reading
        // only those lists says everything about a release without downloading it.
        public static void SaveContents(HubRelease full, string path, Action<double, string> tell)
        {
            var packs = new Dictionary<string, object>();
            var phases = full.Files.FindAll(delegate(HubFile file) { return Regex.IsMatch(file.Name, @"^phase_[\d.]+\.pck$"); });
            for (var index = 0; index < phases.Count; index++)
            {
                var phase = phases[index];
                tell((double)index / phases.Count, "Looking at " + phase.Name + " in " + full.Tag + "...");
                var head = Get(phase.Url, 0, 111);
                var version = BitConverter.ToUInt32(head, 4);
                if (Encoding.ASCII.GetString(head, 0, 4) != "GDPC" || (version != 3 && version != 4))
                    throw new Trouble("I can't read " + phase.Name + " from " + full.Tag + ". Make the full game this time.");
                var list = Get(phase.Url, BitConverter.ToInt64(head, 32), phase.Size - 1);
                var files = new Dictionary<string, object>();
                var count = BitConverter.ToInt32(list, 0);
                var at = 4;
                for (var number = 0; number < count; number++)
                {
                    var length = BitConverter.ToInt32(list, at);
                    var name = Encoding.UTF8.GetString(list, at + 4, length).TrimEnd('\0');
                    at += 4 + length;
                    files[name] = BitConverter.ToString(list, at + 16, 16).Replace("-", "").ToLowerInvariant();
                    at += 36;
                }
                if (at != list.Length || files.Count != count)
                    throw new Trouble("I can't read " + phase.Name + " from " + full.Tag + ". Make the full game this time.");
                var row = new Dictionary<string, object>();
                row["size"] = phase.Size;
                row["files"] = files;
                packs[phase.Name] = row;
            }
            var plan = new Dictionary<string, object>();
            plan["tag"] = full.Tag;
            plan["packs"] = packs;
            var writer = new JavaScriptSerializer();
            writer.MaxJsonLength = int.MaxValue;
            File.WriteAllText(path, writer.Serialize(plan));
        }

        public static string Sum(string path)
        {
            using (var sha = SHA256.Create())
            using (var file = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.Read, 1 << 20, FileOptions.SequentialScan))
                return BitConverter.ToString(sha.ComputeHash(file)).Replace("-", "").ToLowerInvariant();
        }

        public static bool FindProgram()
        {
            if (Program != null && File.Exists(Program))
                return true;
            var places = new List<string>();
            places.Add(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "GitHub CLI"));
            places.AddRange((Environment.GetEnvironmentVariable("PATH") ?? "").Split(';'));
            foreach (var place in places)
            {
                try
                {
                    var path = Path.Combine(place.Trim().Trim('"'), "gh.exe");
                    if (File.Exists(path))
                    {
                        Program = path;
                        return true;
                    }
                }
                catch (ArgumentException) { }
            }
            return false;
        }

        public static string Quote(string text)
        {
            return "\"" + Regex.Replace(Regex.Replace(text, "(\\\\*)\"", "$1$1\\\""), @"(\\+)$", "$1$1") + "\"";
        }

        // Runs a program out of sight and hands back what it said.
        public static int Run(string program, string line, string folder, out string said, Action<Process> began)
        {
            var info = new ProcessStartInfo(program, line);
            info.UseShellExecute = false;
            info.CreateNoWindow = true;
            info.RedirectStandardOutput = true;
            info.RedirectStandardError = true;
            info.StandardOutputEncoding = Encoding.UTF8;
            info.StandardErrorEncoding = Encoding.UTF8;
            info.EnvironmentVariables["GH_PROMPT_DISABLED"] = "1";
            info.EnvironmentVariables["GIT_TERMINAL_PROMPT"] = "0";
            if (folder != null)
                info.WorkingDirectory = folder;
            var output = new StringBuilder();
            var errors = new StringBuilder();
            using (var process = new Process())
            {
                process.StartInfo = info;
                process.OutputDataReceived += delegate(object sender, DataReceivedEventArgs e) { if (e.Data != null) output.AppendLine(e.Data); };
                process.ErrorDataReceived += delegate(object sender, DataReceivedEventArgs e) { if (e.Data != null) errors.AppendLine(e.Data); };
                process.Start();
                if (began != null)
                    began(process);
                process.BeginOutputReadLine();
                process.BeginErrorReadLine();
                process.WaitForExit();
                said = process.ExitCode == 0 ? output.ToString() : (errors.ToString().Trim() + "\n" + output).Trim();
                return process.ExitCode;
            }
        }

        public static bool SignedIn()
        {
            string said;
            return Run(Program, "auth status -h github.com", null, out said, null) == 0;
        }
    }

    // What the person filled in before pressing Publish.
    sealed class Plan
    {
        public string Tag;
        public string Title;
        public string Notes;
        public bool Main;
        public string Folder;
        public readonly List<string> Files = new List<string>();

        public long Bytes
        {
            get
            {
                long all = 0;
                foreach (var file in Files)
                    all += new FileInfo(file).Length;
                return all;
            }
        }

        // Only ever these. Anything else in the folder, such as launcher.json with the
        // home address in it, stays on this computer.
        public static List<string> Find(string folder, bool small)
        {
            var found = new List<string>();
            if (!Directory.Exists(folder))
                return found;
            foreach (var path in Directory.GetFiles(folder))
            {
                var name = Path.GetFileName(path);
                if (Regex.IsMatch(name, @"^(Toontown\.exe|ToontownLauncher\.exe|Toontown\.pck|phase_[\d.]+\.pck)$", RegexOptions.IgnoreCase) || (small && Hub.IsUpdate(name)))
                    found.Add(path);
            }
            found.Sort(StringComparer.OrdinalIgnoreCase);
            return found;
        }

        // What is missing, in words, or nothing when the folder is ready to go up.
        public static string Missing(string folder, bool small)
        {
            if (Directory.Exists(Path.Combine(folder, "building")))
                return "A build isn't finished in that folder.";
            var names = Find(folder, small).ConvertAll(delegate(string path) { return Path.GetFileName(path).ToLowerInvariant(); });
            var wanted = new List<string>(new[] { "toontown.pck", "toontownlauncher.exe" });
            if (!small)
            {
                wanted.Add("toontown.exe");
                wanted.AddRange(Array.ConvertAll("3 3.5 4 5 5.5 6 7 8 9 10 11 12 13 14".Split(' '), delegate(string number) { return "phase_" + number + ".pck"; }));
            }
            foreach (var name in wanted)
                if (!names.Contains(name))
                    return "Build it first. " + name + " isn't there yet.";
            if (small && names.FindAll(Hub.IsUpdate).Count != 1)
                return "Build it first. The small update isn't there yet.";
            return null;
        }
    }

    // Puts a release up. It stays a hidden draft until every file is there and checked,
    // so players never see half of one.
    sealed class Publisher
    {
        public double Part;
        public string Doing = "";
        public bool Running;
        public bool Stopping;
        public bool Finished;
        public string Problem;
        public readonly Plan Plan;

        readonly object _lock = new object();
        readonly Action<string> _say;
        Process _process;
        bool _public;

        public Publisher(Plan plan, Action<string> say)
        {
            Plan = plan;
            _say = say;
        }

        public void Start()
        {
            Running = true;
            var thread = new Thread(Run);
            thread.IsBackground = true;
            thread.Start();
        }

        public void Stop()
        {
            lock (_lock)
            {
                // Too late to call it off once GitHub was told to show it.
                if (_public)
                    return;
                Stopping = true;
                Doing = "Stopping...";
                try
                {
                    if (_process != null && !_process.HasExited)
                        _process.Kill();
                }
                catch (InvalidOperationException) { }
                catch (System.ComponentModel.Win32Exception) { }
            }
        }

        void Run()
        {
            var notes = Path.Combine(Path.GetTempPath(), "toontown-notes-" + Guid.NewGuid().ToString("N") + ".md");
            try
            {
                Everything(notes);
                Part = 1;
                Finished = true;
            }
            catch (Exception problem)
            {
                Problem = Stopping ? "Stopped. Nothing went public. Publish " + Plan.Tag + " again to carry on where it left off." : problem.Message;
                _say(problem.Message);
            }
            try { File.Delete(notes); }
            catch (IOException) { }
            Running = false;
        }

        void Everything(string notes)
        {
            File.WriteAllText(notes, Plan.Notes, new UTF8Encoding(false));
            Tell(0.005, "Asking GitHub about " + Plan.Tag + "...");
            var there = Look();
            if (there != null && !there.Draft)
                throw new Trouble(Plan.Tag + " is already published. Pick a new version number.");
            var kind = " --title " + Hub.Quote(Plan.Title) + " --notes-file " + Hub.Quote(notes) + " --target " + Hub.Branch + " --prerelease=" + (Plan.Main ? "false" : "true");
            Gh("release " + (there == null ? "create " : "edit ") + Hub.Quote(Plan.Tag) + " --draft" + kind);
            if (there != null)
                foreach (var file in there.Files)
                    if (!Plan.Files.Exists(delegate(string path) { return string.Equals(Path.GetFileName(path), file.Name, StringComparison.OrdinalIgnoreCase); }))
                        Gh("release delete-asset " + Hub.Quote(Plan.Tag) + " " + Hub.Quote(file.Name) + " --yes");

            double all = Math.Max(1, Plan.Bytes), done = 0;
            var sums = new Dictionary<string, string>();
            for (var index = 0; index < Plan.Files.Count; index++)
            {
                var path = Plan.Files[index];
                var name = Path.GetFileName(path);
                Tell(0.01 + 0.96 * done / all, "Uploading " + name + " (" + (index + 1) + " of " + Plan.Files.Count + ", " + MainForm.SizeText(new FileInfo(path).Length) + ")");
                sums[name] = Hub.Sum(path);
                // From an upload that was stopped or lost its connection.
                var have = there == null ? null : there.Find(name);
                if (have == null || !string.Equals(have.Sha256, sums[name], StringComparison.OrdinalIgnoreCase))
                    for (var attempt = 1; ; attempt++)
                    {
                        try
                        {
                            Gh("release upload " + Hub.Quote(Plan.Tag) + " " + Hub.Quote(path) + " --clobber");
                            break;
                        }
                        catch (Trouble)
                        {
                            if (Stopping || attempt >= 3)
                                throw;
                            _say("Trying " + name + " again.");
                            Thread.Sleep(3000 * attempt);
                        }
                    }
                done += new FileInfo(path).Length;
            }

            Tell(0.975, "Checking that every file arrived whole...");
            there = Look();
            foreach (var name in sums.Keys)
            {
                var file = there == null ? null : there.Find(name);
                if (file == null || !string.Equals(file.Sha256, sums[name], StringComparison.OrdinalIgnoreCase))
                    throw new Trouble(name + " did not arrive whole. Nothing went public. Publish again to carry on.");
            }
            if (there.Files.Count != sums.Count)
                throw new Trouble("The draft on GitHub has other files in it. Nothing went public. Look at it on GitHub first.");
            lock (_lock)
            {
                if (Stopping)
                    throw new Trouble("Stopped.");
                _public = true;
            }
            Tell(0.99, "Making it public...");
            Gh("release edit " + Hub.Quote(Plan.Tag) + " --draft=false --prerelease=" + (Plan.Main ? "false --latest" : "true"));
        }

        // Drafts only show to whoever is signed in, so this one goes through gh as well.
        HubRelease Look()
        {
            var all = Hub.Read(Gh("api \"repos/" + Hub.Repo + "/releases?per_page=100\""));
            return all.Find(delegate(HubRelease release) { return string.Equals(release.Tag, Plan.Tag, StringComparison.OrdinalIgnoreCase); });
        }

        void Tell(double part, string doing)
        {
            Part = part;
            lock (_lock)
                if (!Stopping)
                    Doing = doing;
            _say(doing);
        }

        string Gh(string line)
        {
            string said;
            if (Stopping)
                throw new Trouble("Stopped.");
            var code = Hub.Run(Hub.Program, line.StartsWith("api ") ? line : line + " -R " + Hub.Repo, null, out said, delegate(Process process)
            {
                lock (_lock)
                {
                    _process = process;
                    if (Stopping)
                        process.Kill();
                }
            });
            lock (_lock)
                _process = null;
            if (Stopping)
                throw new Trouble("Stopped.");
            if (code != 0)
                throw new Trouble("GitHub said no: " + (said.Length > 300 ? said.Substring(0, 300) : said));
            return said;
        }
    }

    // The last look before a release goes out.
    sealed class PublishForm : Form
    {
        public Plan Plan;
        readonly TextBox _tag = new TextBox();
        readonly TextBox _title = new TextBox();
        readonly TextBox _notes = new TextBox();
        readonly RadioButton _early = new RadioButton();
        readonly RadioButton _main = new RadioButton();
        readonly string _folder;
        readonly bool _small;
        readonly string _notesFolder;
        readonly List<HubRelease> _all;
        bool _filling;
        bool _titleTyped;
        bool _notesTyped;

        public PublishForm(string folder, bool small, string notesFolder, List<HubRelease> all, bool unpushed, Font toon)
        {
            _folder = folder;
            _small = small;
            _notesFolder = notesFolder;
            _all = all;
            var ui = new Font("Segoe UI", 14f, FontStyle.Regular, GraphicsUnit.Pixel);
            var bold = new Font("Segoe UI", 14f, FontStyle.Bold, GraphicsUnit.Pixel);
            Text = "Publish a release";
            AutoScaleMode = AutoScaleMode.None;
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = MinimizeBox = ShowInTaskbar = false;
            StartPosition = FormStartPosition.CenterParent;
            BackColor = Color.FromArgb(244, 250, 255);
            ForeColor = MainForm.Outline;
            Font = ui;
            ClientSize = new Size(700, 650);

            Say("Version", bold, 24, 20, 90);
            _tag.Bounds = new Rectangle(120, 18, 140, 28);
            Say("Name", bold, 290, 20, 60);
            _title.Bounds = new Rectangle(350, 18, 326, 28);

            _early.Text = "Pre-release. Players on Experimental get it.";
            _early.Bounds = new Rectangle(120, 62, 540, 26);
            _main.Checked = true;
            _main.Text = "Main release. Players on Main get it.";
            _main.Bounds = new Rectangle(120, 90, 540, 26);
            Say("Goes to", bold, 24, 64, 90);

            Say("Patch notes", bold, 24, 130, 120);
            var pick = new ToonButton(ui, Color.FromArgb(214, 234, 252), MainForm.Outline);
            pick.Text = "Open a file";
            pick.Bounds = new Rectangle(556, 124, 120, 32);
            pick.Click += delegate { PickNotes(); };
            _notes.Multiline = true;
            _notes.AcceptsReturn = true;
            _notes.ScrollBars = ScrollBars.Vertical;
            _notes.MaxLength = 0;
            _notes.Bounds = new Rectangle(24, 162, 652, 288);

            var files = Plan_Files();
            long bytes = 0;
            var made = DateTime.MinValue;
            var names = new List<string>();
            foreach (var path in files)
            {
                bytes += new FileInfo(path).Length;
                names.Add(Path.GetFileName(path));
                if (path.EndsWith("Toontown.pck", StringComparison.OrdinalIgnoreCase))
                    made = File.GetLastWriteTime(path);
            }
            var about = (small ? "Small update: " + string.Join(", ", names.ToArray()) : "Full game: " + files.Count + " files") + ", " + MainForm.SizeText(bytes) + ", built " + made.ToString("MMM d 'at' h:mm tt", CultureInfo.InvariantCulture) + ".";
            if (small)
            {
                var full = Hub.BaseOf(names.Find(Hub.IsUpdate));
                about += "\nKeep " + full + " on GitHub. This update still needs its files.";
            }
            else
                about += "\nSmall updates after this go on top of it, so keep it on GitHub.";
            if (unpushed)
                about += "\nCareful: this PC and GitHub don't have the same newest changes. Push first, so your server gets them too.";
            var label = Say(about, ui, 24, 462, 652);
            label.Height = 100;

            var go = new ToonButton(toon, Color.FromArgb(40, 209, 56), Color.White);
            go.Text = "Publish";
            go.Bounds = new Rectangle(516, 582, 160, 50);
            go.Click += delegate { Publish(); };
            var no = new ToonButton(toon, Color.FromArgb(214, 234, 252), MainForm.Outline);
            no.Text = "Not yet";
            no.Bounds = new Rectangle(344, 582, 160, 50);
            no.Click += delegate { DialogResult = DialogResult.Cancel; };
            Controls.AddRange(new Control[] { _tag, _title, _early, _main, pick, _notes, go, no });

            _tag.TextChanged += delegate { Follow(); };
            _title.TextChanged += delegate { if (!_filling) _titleTyped = true; };
            _notes.TextChanged += delegate { if (!_filling) _notesTyped = true; };
            _tag.Text = Next(all);
        }

        List<string> Plan_Files()
        {
            return ReleaseBuilder.Plan.Find(_folder, _small);
        }

        Label Say(string text, Font font, int x, int y, int wide)
        {
            var label = new Label();
            label.Text = text;
            label.Font = font;
            label.UseMnemonic = false;
            label.Bounds = new Rectangle(x, y, wide, 24);
            Controls.Add(label);
            return label;
        }

        // v2.0 is followed by v2.0.1, and that by v2.0.2. A number that was used before is
        // skipped: v2.0.0 came out after v2.0.5, so v2.0.6 follows it.
        public static string Next(List<HubRelease> all)
        {
            var newest = Hub.Newest(all);
            var found = newest == null ? null : Regex.Match(newest.Tag, @"^v(\d+)\.(\d+)(?:\.(\d+))?$");
            if (found == null || !found.Success)
                return "v";
            var last = found.Groups[3].Success ? int.Parse(found.Groups[3].Value) : 0;
            var start = "v" + found.Groups[1].Value + "." + found.Groups[2].Value + ".";
            foreach (var release in all)
            {
                int number;
                if (release.Tag.StartsWith(start) && int.TryParse(release.Tag.Substring(start.Length), out number))
                    last = Math.Max(last, number);
            }
            return start + (last + 1);
        }

        // The name and the notes go with the version until somebody types their own.
        void Follow()
        {
            _filling = true;
            if (!_titleTyped)
                _title.Text = _tag.Text.Trim();
            if (!_notesTyped && Regex.IsMatch(_tag.Text.Trim(), @"^v[\d.]+$"))
            {
                var path = Path.Combine(_notesFolder, "patch-notes-" + _tag.Text.Trim() + ".md");
                _notes.Text = File.Exists(path) ? Lines(File.ReadAllText(path)) : "";
            }
            _filling = false;
        }

        static string Lines(string text)
        {
            return text.Replace("\r\n", "\n").Replace("\n", "\r\n");
        }

        void PickNotes()
        {
            using (var pick = new OpenFileDialog())
            {
                pick.Title = "Choose the patch notes";
                pick.Filter = "Patch notes|*.md;*.txt";
                if (Directory.Exists(_notesFolder))
                    pick.InitialDirectory = _notesFolder;
                if (pick.ShowDialog(this) != DialogResult.OK)
                    return;
                _notes.Text = Lines(File.ReadAllText(pick.FileName));
            }
        }

        void Warn(string text)
        {
            MessageBox.Show(this, text, Text, MessageBoxButtons.OK, MessageBoxIcon.Warning);
        }

        void Publish()
        {
            var tag = _tag.Text.Trim();
            if (!Regex.IsMatch(tag, @"^v\d+\.\d+(\.\d+)?$"))
            {
                Warn("The version should look like v2.0.2.");
                return;
            }
            if (_all.Exists(delegate(HubRelease release) { return !release.Draft && string.Equals(release.Tag, tag, StringComparison.OrdinalIgnoreCase); }))
            {
                Warn(tag + " is already published. Pick a new version number.");
                return;
            }
            if (_notes.Text.Trim() == "" && MessageBox.Show(this, "There are no patch notes. Carry on without them?", Text, MessageBoxButtons.YesNo, MessageBoxIcon.Question, MessageBoxDefaultButton.Button2) != DialogResult.Yes)
                return;
            var who = _main.Checked ? "a main release, for everyone on Main" : "a pre-release, for everyone on Experimental";
            if (MessageBox.Show(this, "Upload " + tag + " and publish it as " + who + "?\n\nIt goes public by itself when the upload is done.", Text, MessageBoxButtons.YesNo, MessageBoxIcon.Question, MessageBoxDefaultButton.Button2) != DialogResult.Yes)
                return;
            Plan = new Plan();
            Plan.Tag = tag;
            Plan.Title = _title.Text.Trim() == "" ? tag : _title.Text.Trim();
            Plan.Notes = _notes.Text.Replace("\r\n", "\n");
            Plan.Main = _main.Checked;
            Plan.Folder = _folder;
            Plan.Files.AddRange(Plan_Files());
            DialogResult = DialogResult.OK;
        }

#if SHOTS
        public void Press(bool main, string tag)
        {
            _main.Checked = main;
            if (tag != null)
                _tag.Text = tag;
        }

        public Plan Take()
        {
            Plan = new Plan();
            Plan.Tag = _tag.Text;
            Plan.Title = _title.Text;
            Plan.Notes = _notes.Text.Replace("\r\n", "\n");
            Plan.Main = _main.Checked;
            Plan.Folder = _folder;
            Plan.Files.AddRange(Plan_Files());
            return Plan;
        }
#endif
    }
}
