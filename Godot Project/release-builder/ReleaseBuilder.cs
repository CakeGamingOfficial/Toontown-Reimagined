using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;

// Builds everything for a release and shows how far along it is. It does the
// same four steps as "Build release.bat". build.bat beside this file makes the
// exe with the compiler that comes with Windows, which only knows C# 5.
namespace ReleaseBuilder
{
    static class Program
    {
        [STAThread]
        static void Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            bool first;
            using (var only = new Mutex(true, "ToontownReleaseBuilder", out first))
            {
                if (!first)
                {
                    MessageBox.Show("The release builder is already open.", "Toontown Release Builder");
                    return;
                }
                Application.Run(new MainForm(args));
            }
        }
    }

    // What the app remembers: the folders, and how long each step took last time.
    sealed class Settings
    {
        public static readonly string Home = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "ToontownReleaseBuilder");
        static readonly string File_ = Path.Combine(Home, "settings.txt");

        public string Release = "";
        public string Godot = "";
        // Set when a folder was only given for one run, to keep the usual one.
        public string Usual;
        public double[] Took = { 550, 40, 12, 1 };

        public static Settings Load()
        {
            var made = new Settings();
            try
            {
                foreach (var line in File.ReadAllLines(File_))
                {
                    var at = line.IndexOf('=');
                    if (at < 1)
                        continue;
                    var name = line.Substring(0, at);
                    var value = line.Substring(at + 1);
                    if (name == "release") made.Release = value;
                    if (name == "godot") made.Godot = value;
                    int step;
                    double took;
                    if (name.StartsWith("step") && int.TryParse(name.Substring(4), out step) && step >= 0 && step < 4
                        && double.TryParse(value, NumberStyles.Float, CultureInfo.InvariantCulture, out took) && took > 0.5)
                        made.Took[step] = took;
                }
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            if (made.Release == "")
                made.Release = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), @"Toontown-Reimagined\release");
            if (made.Godot == "")
                made.Godot = @"C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe";
            return made;
        }

        public void Save()
        {
            var lines = new List<string>();
            lines.Add("release=" + (Usual ?? Release));
            lines.Add("godot=" + Godot);
            for (var step = 0; step < Took.Length; step++)
                lines.Add("step" + step + "=" + Took[step].ToString("0.0", CultureInfo.InvariantCulture));
            try
            {
                Directory.CreateDirectory(Home);
                File.WriteAllLines(File_, lines.ToArray());
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }
    }

    // A problem that can be told to the person as it is.
    sealed class Trouble : Exception
    {
        public Trouble(string message) : base(message) { }
    }

    sealed class Made
    {
        public string Name;
        public long Size;
    }

    // The work itself. It runs on its own thread, and the window reads the
    // public fields a few times a second.
    sealed class Builder
    {
        public readonly object Lock = new object();
        public int Step = -1;
        public double Part;
        public string Doing = "";
        public bool Running;
        public bool Stopping;
        public bool Finished;
        public string Problem;
        public readonly double[] Took = new double[4];
        public readonly List<Made> Files = new List<Made>();
        public readonly Queue<string> Fresh = new Queue<string>();
        public DateTime StepBegan;
        public DateTime Began;

        readonly string _project;
        readonly string _launcher;
        readonly string _godot;
        readonly string _release;
        readonly string _work;
        readonly List<string> _errors = new List<string>();
        readonly Queue<string> _last = new Queue<string>();
        Process _process;
        StreamWriter _log;

        int _done;
        int _total;
        string _writing;
        long _writingBytes;
        int _writingFiles;

        static readonly Regex Colors = new Regex("\u001b\\[[0-9;]*[A-Za-z]");
        static readonly Regex Percent = new Regex(@"^\s*\[\s*(\d+)%\s*\]\s*(\S+)\s*\|?\s*(.*)$");

        public Builder(string project, string launcher, string godot, string release)
        {
            _project = project;
            _launcher = launcher;
            _godot = godot;
            _release = release;
            _work = Path.Combine(release, "building");
        }

        public void Start()
        {
            Running = true;
            Began = DateTime.Now;
            var thread = new Thread(Run);
            thread.IsBackground = true;
            thread.Start();
        }

        public void Stop()
        {
            lock (Lock)
            {
                Stopping = true;
                Doing = "Stopping...";
                KillProcess();
            }
        }

        void KillProcess()
        {
            try
            {
                if (_process != null && !_process.HasExited)
                    _process.Kill();
            }
            catch (InvalidOperationException) { }
            catch (System.ComponentModel.Win32Exception) { }
        }

        void Run()
        {
            try
            {
                Directory.CreateDirectory(Settings.Home);
                _log = new StreamWriter(Path.Combine(Settings.Home, "last-build.log"), false, Encoding.UTF8);
                _log.AutoFlush = true;
                Everything();
                lock (Lock)
                {
                    Took[3] = (DateTime.Now - StepBegan).TotalSeconds;
                    Step = 4;
                    Finished = true;
                }
            }
            catch (Trouble trouble)
            {
                Problem = trouble.Message;
            }
            catch (Exception other)
            {
                Problem = other.Message;
                Say(other.ToString());
            }
            if (Problem != null || Stopping)
                ClearWork();
            if (_log != null)
                _log.Dispose();
            Running = false;
        }

        void Everything()
        {
            var tools = Path.Combine(_project, "tools");
            var packer = Path.Combine(tools, "packer");
            var script = Path.Combine(tools, "pack_phases.gd");
            var export = Path.Combine(_work, "export");
            var done = Path.Combine(_work, "done");
            var game = Path.Combine(export, "Toontown.exe");
            var pack = Path.Combine(export, "Toontown.pck");

            Directory.CreateDirectory(_release);
            // Better to hear this now than after ten minutes.
            CheckFree();
            ClearWork();
            Directory.CreateDirectory(export);
            Directory.CreateDirectory(done);

            Begin(0, "Opening the project in Godot...");
            Godot(new[] { "--headless", "--path", _project, "--export-release", "Windows Desktop", game }, ReadExport);
            if (!File.Exists(game) || !File.Exists(pack))
                throw new Trouble("Godot could not export the game.\n" + LastErrors());

            Begin(1, "Looking through the game's files...");
            var code = Godot(new[] { "--headless", "--path", packer, "--script", script, "--", "--progress", "--from=" + pack, "--out=" + done }, ReadPacker);
            if (code != 0)
                throw new Trouble("The game could not be split into phase files.\n" + LastErrors());

            Begin(2, "Opening the finished files...");
            code = Godot(new[] { "--headless", "--path", packer, "--script", script, "--", "--progress", "--check", "--out=" + done }, ReadPacker);
            if (code != 0)
                throw new Trouble("The finished files did not pass the check.\n" + LastErrors());

            Begin(3, "Moving the files into your folder...");
            CheckFree();
            var moves = new List<string>();
            moves.Add(game);
            moves.AddRange(Directory.GetFiles(done, "*.pck"));
            for (var index = 0; index < moves.Count; index++)
            {
                var name = Path.GetFileName(moves[index]);
                var target = Path.Combine(_release, name);
                Doing = "Moving " + name;
                if (File.Exists(target))
                    File.Delete(target);
                File.Move(moves[index], target);
                AddFile(name, new FileInfo(target).Length);
                Part = (index + 1.0) / (moves.Count + 1.0);
            }
            // The launcher goes in the same upload, so have it ready there too.
            if (File.Exists(_launcher))
            {
                var target = Path.Combine(_release, Path.GetFileName(_launcher));
                if (!string.Equals(Path.GetFullPath(_launcher), Path.GetFullPath(target), StringComparison.OrdinalIgnoreCase))
                    File.Copy(_launcher, target, true);
                AddFile(Path.GetFileName(_launcher), new FileInfo(target).Length);
            }
            // The two packs that the phase files replaced.
            foreach (var old in new[] { "Toontown-clips.pck", "Toontown-anims.pck" })
                File.Delete(Path.Combine(_release, old));
            ClearWork();
        }

        void Begin(int step, string doing)
        {
            lock (Lock)
            {
                if (Stopping)
                    throw new Trouble("Stopped. The files from your last build are still there.");
                var now = DateTime.Now;
                if (step > 0)
                    Took[step - 1] = (now - StepBegan).TotalSeconds;
                Step = step;
                StepBegan = now;
                Part = 0;
                Doing = doing;
                _done = 0;
                _total = 0;
                _writing = null;
                _errors.Clear();
                _last.Clear();
            }
        }

        // A running game or launcher holds its own files open.
        void CheckFree()
        {
            var names = new List<string>();
            if (Directory.Exists(_release))
            {
                names.AddRange(Directory.GetFiles(_release, "*.pck"));
                names.AddRange(Directory.GetFiles(_release, "Toontown*.exe"));
            }
            foreach (var name in names)
            {
                try
                {
                    using (File.Open(name, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }
                }
                catch (IOException)
                {
                    throw new Trouble(Path.GetFileName(name) + " is being used by something. Close the game and the launcher, then try again.");
                }
                catch (UnauthorizedAccessException)
                {
                    throw new Trouble("Windows will not let me change " + Path.GetFileName(name) + ". Close the game, or choose another folder.");
                }
            }
        }

        // Only ever the "building" folder that this app makes inside the release folder.
        void ClearWork()
        {
            for (var attempt = 0; attempt < 10; attempt++)
            {
                try
                {
                    if (Directory.Exists(_work))
                        Directory.Delete(_work, true);
                    return;
                }
                catch (IOException) { }
                catch (UnauthorizedAccessException) { }
                Thread.Sleep(300);
            }
        }

        int Godot(string[] args, Action<string> read)
        {
            var line = new StringBuilder();
            foreach (var arg in args)
            {
                if (line.Length > 0)
                    line.Append(' ');
                line.Append('"').Append(arg.TrimEnd('\\')).Append('"');
            }
            var info = new ProcessStartInfo(_godot, line.ToString());
            info.UseShellExecute = false;
            info.CreateNoWindow = true;
            info.RedirectStandardOutput = true;
            info.RedirectStandardError = true;
            info.StandardOutputEncoding = Encoding.UTF8;
            info.StandardErrorEncoding = Encoding.UTF8;
            var process = new Process();
            process.StartInfo = info;
            process.OutputDataReceived += delegate(object sender, DataReceivedEventArgs e) { Hear(e.Data, read, false); };
            process.ErrorDataReceived += delegate(object sender, DataReceivedEventArgs e) { Hear(e.Data, read, true); };
            lock (Lock)
            {
                if (Stopping)
                    throw new Trouble("Stopped. The files from your last build are still there.");
                process.Start();
                _process = process;
            }
            process.BeginOutputReadLine();
            process.BeginErrorReadLine();
            while (!process.WaitForExit(200))
                WatchWriting();
            process.WaitForExit();
            var code = process.ExitCode;
            lock (Lock)
            {
                _process = null;
                process.Dispose();
                if (Stopping)
                    throw new Trouble("Stopped. The files from your last build are still there.");
            }
            return code;
        }

        void Hear(string text, Action<string> read, bool error)
        {
            if (text == null)
                return;
            text = Colors.Replace(text, "").TrimEnd();
            if (text.Length == 0)
                return;
            lock (Lock)
            {
                if (error && _errors.Count < 200)
                    _errors.Add(text.Trim());
                _last.Enqueue(text.Trim());
                while (_last.Count > 12)
                    _last.Dequeue();
                read(text);
                if (!text.StartsWith("@"))
                    Say(text);
            }
        }

        void Say(string text)
        {
            lock (Lock)
            {
                if (_log != null)
                    _log.WriteLine(text);
                Fresh.Enqueue(text);
                while (Fresh.Count > 2000)
                    Fresh.Dequeue();
            }
        }

        string LastErrors()
        {
            lock (Lock)
            {
                var from = _errors.Count > 0 ? _errors : new List<string>(_last);
                var count = Math.Min(from.Count, 4);
                return string.Join("\n", from.GetRange(from.Count - count, count).ToArray());
            }
        }

        // Godot opens the project first, and saving the pack is nearly all of the rest.
        void ReadExport(string text)
        {
            var found = Percent.Match(text);
            if (!found.Success)
                return;
            var percent = int.Parse(found.Groups[1].Value) / 100.0;
            var task = found.Groups[2].Value;
            var detail = found.Groups[3].Value.Trim();
            if (task == "savepack")
            {
                Part = Math.Max(Part, 0.08 + 0.91 * percent);
                Doing = "Packing the game" + (detail.StartsWith("Storing File:") ? ": " + detail.Substring(13).Trim().Replace("res://", "") : "...");
            }
            else if (task == "export")
            {
                Part = Math.Max(Part, 0.07);
                Doing = "Exporting the game...";
            }
            else
            {
                Part = Math.Max(Part, 0.01 + 0.05 * percent);
                Doing = "Getting the project ready...";
            }
        }

        void ReadPacker(string text)
        {
            if (text.StartsWith("@ "))
            {
                var bits = text.Split(' ');
                if (bits.Length == 3 && int.TryParse(bits[1], out _done) && int.TryParse(bits[2], out _total) && _total > 0)
                {
                    _writing = null;
                    Part = Math.Max(Part, Math.Min(1.0, (double)_done / _total));
                    if (Step == 2)
                        Doing = string.Format(CultureInfo.CurrentCulture, "Checked {0:N0} of {1:N0} files", _done, _total);
                    else if (!Doing.StartsWith("Writing"))
                        Doing = "Reading the game's files...";
                }
            }
            else if (text.StartsWith("@write "))
            {
                var bits = text.Split(new[] { ' ' }, 4);
                if (bits.Length == 4)
                {
                    int.TryParse(bits[1], out _writingFiles);
                    long.TryParse(bits[2], out _writingBytes);
                    _writing = bits[3];
                    Doing = "Writing " + _writing;
                }
            }
            else
            {
                var made = Regex.Match(text, @"^\s+(\S+\.pck)\s+(\d+) files\s+([\d.]+) MB");
                if (made.Success)
                {
                    AddFile(made.Groups[1].Value, (long)(double.Parse(made.Groups[3].Value, CultureInfo.InvariantCulture) * 1000000.0));
                    Doing = "Reading the game's files...";
                }
            }
        }

        // Writing a big phase file takes a while with nothing said, so watch it grow.
        void WatchWriting()
        {
            string name;
            lock (Lock)
                name = _writing;
            if (name == null || _total < 1 || _writingBytes < 1)
                return;
            try
            {
                var file = new FileInfo(Path.Combine(Path.Combine(_work, "done"), name));
                if (!file.Exists)
                    return;
                var share = Math.Min(1.0, (double)file.Length / _writingBytes);
                lock (Lock)
                    if (_writing == name)
                        Part = Math.Max(Part, Math.Min(1.0, (_done + _writingFiles * share) / _total));
            }
            catch (IOException) { }
        }

        void AddFile(string name, long size)
        {
            lock (Lock)
            {
                foreach (var have in Files)
                    if (have.Name == name)
                    {
                        have.Size = size;
                        return;
                    }
                var made = new Made();
                made.Name = name;
                made.Size = size;
                Files.Add(made);
            }
        }
    }

    sealed class MainForm : Form
    {
        public static readonly Color Outline = Color.FromArgb(18, 38, 74);
        static readonly Color Yellow = Color.FromArgb(255, 208, 0);
        static readonly Color Green = Color.FromArgb(40, 209, 56);
        static readonly Color GreenDark = Color.FromArgb(14, 120, 30);
        static readonly Color Blue = Color.FromArgb(30, 144, 255);
        static readonly Color Red = Color.FromArgb(240, 45, 45);
        static readonly Color Soft = Color.FromArgb(90, 108, 136);
        static readonly Color Card = Color.FromArgb(244, 250, 255);
        static readonly Color SkyTop = Color.FromArgb(124, 224, 255);
        static readonly Color SkyMid = Color.FromArgb(42, 164, 244);
        static readonly Color SkyBot = Color.FromArgb(13, 75, 156);

        static readonly string[] Names = { "Export the game", "Split it into phase files", "Check every file", "Put them in your folder" };
        static readonly string[] Hints = {
            "Godot packs everything up. This is the longest part.",
            "So players only download what changed.",
            "Makes sure nothing got lost on the way.",
            "Your old files stay until the new ones are ready.",
        };

        readonly Settings _settings = Settings.Load();
        readonly Image _logo;
        readonly PrivateFontCollection _fonts = new PrivateFontCollection();
        GCHandle _fontPin;
        readonly Font _big;
        readonly Font _toon;
        readonly Font _toonSmall;
        readonly Font _ui;
        readonly Font _uiBold;
        readonly Font _small;
        readonly ToonButton _go;
        readonly ToonButton _open;
        readonly ToonButton _change;
        readonly ToonButton _details;
        readonly TextBox _log;
        readonly System.Windows.Forms.Timer _timer = new System.Windows.Forms.Timer();
        readonly string _project;
        readonly string _launcher;
        Builder _builder;
        bool _told;
        int _spin;
        double _shown;
        readonly bool _startNow;
        const string Name_ = "Toontown Release Builder";

        [DllImport("user32.dll")]
        static extern bool FlashWindow(IntPtr handle, bool invert);

        public MainForm(string[] args)
        {
            var here = AppDomain.CurrentDomain.BaseDirectory;
            _project = Path.Combine(here, "project-toontown");
            _launcher = Path.GetFullPath(Path.Combine(here, @"..\launcher\ToontownLauncher\bin\ToontownLauncher.exe"));
            foreach (var arg in args)
            {
                if (arg == "--start")
                    _startNow = true;
                else if (arg.StartsWith("--release="))
                {
                    _settings.Usual = _settings.Release;
                    _settings.Release = arg.Substring(10);
                }
#if SHOTS
                else if (arg.StartsWith("--shots="))
                    _shots = arg.Substring(8);
                else if (arg.StartsWith("--stopat="))
                    _stopAt = int.Parse(arg.Substring(9));
#endif
            }
            _logo = LoadImage("logo.png");
            var family = LoadToonFont();
            _big = new Font(family, 34f, FontStyle.Regular, GraphicsUnit.Pixel);
            _toon = new Font(family, 22f, FontStyle.Regular, GraphicsUnit.Pixel);
            _toonSmall = new Font(family, 18f, FontStyle.Regular, GraphicsUnit.Pixel);
            _ui = new Font("Segoe UI", 14f, FontStyle.Regular, GraphicsUnit.Pixel);
            _uiBold = new Font("Segoe UI", 14f, FontStyle.Bold, GraphicsUnit.Pixel);
            _small = new Font("Segoe UI", 12.5f, FontStyle.Regular, GraphicsUnit.Pixel);

            Text = Name_;
            var icon = Assembly.GetExecutingAssembly().GetManifestResourceStream("logo.ico");
            if (icon != null)
                Icon = new Icon(icon);
            AutoScaleMode = AutoScaleMode.None;
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            ClientSize = new Size(960, 700);
            BackColor = SkyMid;
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer, true);

            _go = new ToonButton(_toon, Green, Color.White);
            _go.Bounds = new Rectangle(706, 40, 222, 64);
            _go.Click += delegate { GoOrStop(); };
            _open = new ToonButton(_toonSmall, Blue, Color.White);
            _open.Bounds = new Rectangle(808, 147, 120, 38);
            _open.Text = "Open";
            _open.Click += delegate { OpenFolder(); };
            _change = new ToonButton(_toonSmall, Yellow, Outline);
            _change.Bounds = new Rectangle(680, 147, 120, 38);
            _change.Text = "Change";
            _change.Click += delegate { ChangeFolder(); };
            _details = new ToonButton(_small, Color.FromArgb(214, 234, 252), Outline);
            _details.Bounds = new Rectangle(810, 218, 104, 28);
            _details.Text = "Show details";
            _details.Click += delegate { ToggleDetails(); };
            _log = new TextBox();
            _log.Multiline = true;
            _log.ReadOnly = true;
            _log.WordWrap = false;
            _log.ScrollBars = ScrollBars.Both;
            _log.BorderStyle = BorderStyle.FixedSingle;
            _log.BackColor = Color.FromArgb(16, 28, 48);
            _log.ForeColor = Color.FromArgb(206, 226, 246);
            _log.Font = new Font("Consolas", 12f, FontStyle.Regular, GraphicsUnit.Pixel);
            _log.Bounds = new Rectangle(596, 254, 318, 294);
            _log.Visible = false;
            _log.MaxLength = 0;
            Controls.AddRange(new Control[] { _go, _open, _change, _details, _log });

            _timer.Interval = 100;
            _timer.Tick += delegate { Tick(); };
            _timer.Start();
            SetButtons();
        }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            if (_startNow)
                GoOrStop();
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (_builder != null && _builder.Running)
            {
                if (e.CloseReason == CloseReason.UserClosing
                    && MessageBox.Show(this, "The release isn't finished. Stop and close?", Name_, MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes)
                {
                    e.Cancel = true;
                    return;
                }
                _builder.Stop();
                for (var wait = 0; wait < 50 && _builder.Running; wait++)
                    Thread.Sleep(100);
            }
            base.OnFormClosing(e);
        }

        void GoOrStop()
        {
            if (_builder != null && _builder.Running)
            {
                if (MessageBox.Show(this, "Stop building? The files from your last build stay as they are.", Name_, MessageBoxButtons.YesNo, MessageBoxIcon.Question) == DialogResult.Yes && _builder.Running)
                    _builder.Stop();
                return;
            }
            if (!File.Exists(Path.Combine(_project, "project.godot")))
            {
                MessageBox.Show(this, "I can't find the game's project. Keep this app in the \"Godot Project\" folder, next to \"project-toontown\".", Name_, MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }
            if (!File.Exists(_settings.Godot) && !FindGodot())
                return;
            _builder = new Builder(_project, _launcher, _settings.Godot, _settings.Release);
            _told = false;
            _shown = 0;
            _log.Clear();
            _builder.Start();
            SetButtons();
            Invalidate();
        }

        bool FindGodot()
        {
            MessageBox.Show(this, "I can't find Godot. Show me where its .exe is, and I'll remember it.", Name_, MessageBoxButtons.OK, MessageBoxIcon.Information);
            using (var pick = new OpenFileDialog())
            {
                pick.Title = "Where is Godot?";
                pick.Filter = "Godot|*.exe";
                if (pick.ShowDialog(this) != DialogResult.OK)
                    return false;
                _settings.Godot = pick.FileName;
                _settings.Save();
                return true;
            }
        }

        void ChangeFolder()
        {
            using (var pick = new FolderBrowserDialog())
            {
                pick.Description = "Choose where the finished release files go.";
                pick.ShowNewFolderButton = true;
                if (Directory.Exists(_settings.Release))
                    pick.SelectedPath = _settings.Release;
                if (pick.ShowDialog(this) != DialogResult.OK)
                    return;
                var chosen = Path.GetFullPath(pick.SelectedPath).TrimEnd('\\');
                // Files put inside the project would be packed into the next release.
                if ((chosen + "\\").StartsWith(Path.GetFullPath(_project) + "\\", StringComparison.OrdinalIgnoreCase))
                {
                    MessageBox.Show(this, "That folder is inside the game's project, so the release would get packed into the next one. Please choose another.", Name_, MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    return;
                }
                if (chosen.EndsWith(":"))
                    chosen += "\\Toontown release";
                _settings.Release = chosen;
                _settings.Usual = null;
                _settings.Save();
                Invalidate();
            }
        }

        void OpenFolder()
        {
            try
            {
                Directory.CreateDirectory(_settings.Release);
                Process.Start("explorer.exe", "\"" + _settings.Release + "\"");
            }
            catch (Exception problem)
            {
                MessageBox.Show(this, problem.Message, Name_, MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        void ToggleDetails()
        {
            _log.Visible = !_log.Visible;
            _details.Text = _log.Visible ? "Show files" : "Show details";
            Invalidate();
        }

        void SetButtons()
        {
            var running = _builder != null && _builder.Running;
            _go.Fill = running ? Red : Green;
            _go.Text = running ? "Stop" : _builder != null && _builder.Finished ? "Build again" : "Build release";
            _go.Enabled = !(running && _builder.Stopping);
            _change.Enabled = !running;
            _go.Invalidate();
            _change.Invalidate();
        }

        void Tick()
        {
            if (_builder == null)
                return;
            var fresh = new StringBuilder();
            lock (_builder.Lock)
                while (_builder.Fresh.Count > 0)
                    fresh.AppendLine(_builder.Fresh.Dequeue());
            if (fresh.Length > 0)
            {
                if (_log.TextLength > 400000)
                    _log.Clear();
                _log.AppendText(fresh.ToString());
            }
            if (!_builder.Running && _told)
                return;
            _spin = (_spin + 30) % 360;
            var whole = Whole();
            _shown = whole < _shown ? whole : _shown + (whole - _shown) * 0.35;
            if (_builder.Finished)
                _shown = 1;
            Text = _builder.Running ? (int)(_shown * 100) + "% - " + Name_ : Name_;
            Invalidate();
#if SHOTS
            Shot();
#endif
            if (_builder.Running)
            {
                if (_builder.Stopping && _go.Enabled)
                    SetButtons();
                return;
            }
            _told = true;
            SetButtons();
            if (_builder.Finished)
            {
                for (var step = 0; step < 4; step++)
                    _settings.Took[step] = Math.Max(_builder.Took[step], 0.6);
                _settings.Save();
                System.Media.SystemSounds.Asterisk.Play();
            }
            else if (!_builder.Stopping)
                System.Media.SystemSounds.Exclamation.Play();
            FlashWindow(Handle, true);
        }

        // Each step gets as much of the bar as it took last time.
        double Whole()
        {
            if (_builder == null)
                return 0;
            if (_builder.Finished)
                return 1;
            double all = 0, done = 0;
            for (var step = 0; step < 4; step++)
            {
                all += _settings.Took[step];
                if (step < _builder.Step)
                    done += _settings.Took[step];
                else if (step == _builder.Step)
                    done += _settings.Took[step] * Math.Min(1.0, _builder.Part);
            }
            return Math.Min(0.995, done / all);
        }

        static string Clock(double seconds)
        {
            var span = TimeSpan.FromSeconds(Math.Max(0, seconds));
            return span.TotalHours >= 1 ? span.ToString(@"h\:mm\:ss") : span.ToString(@"m\:ss");
        }

        string LeftText()
        {
            var gone = (DateTime.Now - _builder.Began).TotalSeconds;
            var text = Clock(gone) + " so far";
            if (gone < 15 || _shown < 0.04)
                return text;
            var left = gone * (1 - _shown) / _shown;
            if (left < 50)
                return text + ", less than a minute left";
            var minutes = (int)Math.Ceiling(left / 60.0);
            return text + ", about " + minutes + (minutes == 1 ? " minute left" : " minutes left");
        }

        static string SizeText(long bytes)
        {
            return bytes >= 1000000000 ? (bytes / 1000000000.0).ToString("0.00") + " GB" : (bytes / 1000000.0).ToString("0.0") + " MB";
        }

        protected override void OnPaintBackground(PaintEventArgs e)
        {
            var area = ClientRectangle;
            if (area.Width < 1 || area.Height < 1)
                return;
            using (var sky = new LinearGradientBrush(area, SkyTop, SkyBot, LinearGradientMode.Vertical))
            {
                var blend = new ColorBlend();
                blend.Colors = new[] { SkyTop, SkyMid, SkyBot };
                blend.Positions = new[] { 0f, 0.5f, 1f };
                sky.InterpolationColors = blend;
                e.Graphics.FillRectangle(sky, area);
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            if (_logo != null)
                g.DrawImage(_logo, new Rectangle(32, 3, 164, 131), new Rectangle(20, 78, 995, 795), GraphicsUnit.Pixel);
            Outlined(g, "Release Builder", _big, Color.White, 224, 38);
            Text_(g, "Makes the game files your players download.", _uiBold, Color.White, new Rectangle(228, 82, 460, 24));

            Shape.Card(g, new Rectangle(24, 138, 912, 56), Card);
            Text_(g, "Send files to", _toonSmall, Outline, new Rectangle(42, 138, 120, 56));
            Text_(g, _settings.Release, _ui, Outline, new Rectangle(164, 138, 504, 56), TextFormatFlags.PathEllipsis);

            Shape.Card(g, new Rectangle(24, 206, 536, 354), Card);
            for (var step = 0; step < 4; step++)
                DrawStep(g, step, 218 + step * 84);

            Shape.Card(g, new Rectangle(576, 206, 360, 354), Card);
            Text_(g, _log.Visible ? "Details" : "Finished files", _toonSmall, Outline, new Rectangle(596, 214, 200, 36));
            if (!_log.Visible)
                DrawFiles(g);

            DrawBar(g, new Rectangle(24, 574, 912, 46));
            DrawNote(g, new Rectangle(28, 624, 904, 70));
        }

        void DrawStep(Graphics g, int step, int top)
        {
            var at = _builder == null ? -1 : _builder.Step;
            var now = at == step;
            var done = at > step;
            var failed = now && !_builder.Running && !_builder.Finished;
            if (now)
                using (var path = Shape.Round(new Rectangle(34, top, 516, 78), 12))
                using (var brush = new SolidBrush(failed ? Color.FromArgb(255, 226, 226) : Color.FromArgb(255, 246, 200)))
                    g.FillPath(brush, path);
            var circle = new Rectangle(46, top + 17, 44, 44);
            var fill = done ? Green : failed ? Red : now ? Yellow : Color.FromArgb(206, 220, 236);
            using (var brush = new SolidBrush(fill))
                g.FillEllipse(brush, circle);
            using (var pen = new Pen(Outline, 2.5f))
                g.DrawEllipse(pen, circle);
            if (done)
                using (var pen = new Pen(Color.White, 5f))
                {
                    pen.StartCap = pen.EndCap = LineCap.Round;
                    pen.LineJoin = LineJoin.Round;
                    g.DrawLines(pen, new[] { new Point(58, top + 40), new Point(65, top + 47), new Point(79, top + 31) });
                }
            else if (failed)
                using (var pen = new Pen(Color.White, 5f))
                {
                    pen.StartCap = pen.EndCap = LineCap.Round;
                    g.DrawLine(pen, 60, top + 31, 76, top + 47);
                    g.DrawLine(pen, 76, top + 31, 60, top + 47);
                }
            else
                Text_(g, (step + 1).ToString(), _toon, now ? Outline : Soft, circle, TextFormatFlags.HorizontalCenter);
            if (now && !failed)
                using (var pen = new Pen(Blue, 5f))
                {
                    pen.StartCap = pen.EndCap = LineCap.Round;
                    g.DrawArc(pen, Rectangle.Inflate(circle, 6, 6), _spin, 90);
                }
            var name = now || done ? Outline : Soft;
            Text_(g, Names[step], _toon, name, new Rectangle(106, top + 8, 330, 32));
            Text_(g, now ? _builder.Doing : Hints[step], _small, now ? Outline : Soft, new Rectangle(107, top + 40, 432, 26), TextFormatFlags.EndEllipsis);
            var right = new Rectangle(440, top + 8, 98, 32);
            if (done)
                Text_(g, Clock(_builder.Took[step]), _uiBold, GreenDark, right, TextFormatFlags.Right);
            else if (now && !failed)
                Text_(g, (int)(Math.Min(1.0, _builder.Part) * 100) + "%", _toon, Outline, right, TextFormatFlags.Right);
        }

        void DrawFiles(Graphics g)
        {
            var files = new List<Made>();
            if (_builder != null)
                lock (_builder.Lock)
                    foreach (var made in _builder.Files)
                    {
                        var copy = new Made();
                        copy.Name = made.Name;
                        copy.Size = made.Size;
                        files.Add(copy);
                    }
            if (files.Count == 0)
            {
                Text_(g, "Each file shows up here as it's made.", _ui, Soft, new Rectangle(596, 256, 320, 30));
                return;
            }
            var tall = Math.Min(24f, 264f / files.Count);
            long all = 0;
            for (var index = 0; index < files.Count; index++)
            {
                var top = (int)(252 + index * tall);
                using (var brush = new SolidBrush(Green))
                    g.FillEllipse(brush, 598, top + tall / 2 - 4, 8, 8);
                Text_(g, files[index].Name, _small, Outline, new Rectangle(612, top, 200, (int)tall));
                Text_(g, SizeText(files[index].Size), _small, Soft, new Rectangle(812, top, 102, (int)tall), TextFormatFlags.Right);
                all += files[index].Size;
            }
            using (var pen = new Pen(Color.FromArgb(200, 216, 234), 1.5f))
                g.DrawLine(pen, 598, 524, 914, 524);
            Text_(g, files.Count + (files.Count == 1 ? " file" : " files"), _uiBold, Outline, new Rectangle(596, 526, 160, 28));
            Text_(g, SizeText(all), _uiBold, Outline, new Rectangle(756, 526, 158, 28), TextFormatFlags.Right);
        }

        void DrawBar(Graphics g, Rectangle area)
        {
            using (var path = Shape.Round(area, area.Height / 2))
            using (var brush = new SolidBrush(Outline))
                g.FillPath(brush, path);
            var inner = Rectangle.Inflate(area, -4, -4);
            var failed = _builder != null && !_builder.Running && !_builder.Finished;
            var wide = (int)(inner.Width * _shown);
            if (wide > 0)
            {
                var bar = new Rectangle(inner.X, inner.Y, Math.Max(wide, inner.Height), inner.Height);
                using (var path = Shape.Round(bar, inner.Height / 2))
                using (var brush = new LinearGradientBrush(bar, failed ? Color.FromArgb(255, 140, 140) : Color.FromArgb(150, 245, 120), failed ? Red : Green, LinearGradientMode.Vertical))
                    g.FillPath(brush, path);
                var shine = new Rectangle(bar.X + 10, bar.Y + 5, bar.Width - 20, 8);
                if (shine.Width > 10)
                    using (var path = Shape.Round(shine, 4))
                    using (var brush = new SolidBrush(Color.FromArgb(110, 255, 255, 255)))
                        g.FillPath(brush, path);
            }
            var caption = _builder == null ? "Ready when you are!"
                : _builder.Finished ? "All done!"
                : _builder.Running ? (int)(_shown * 100) + "%"
                : _builder.Stopping ? "Stopped" : "It didn't finish";
            var size = TextRenderer.MeasureText(caption, _toon);
            Outlined(g, caption, _toon, Color.White, area.X + (area.Width - size.Width) / 2, area.Y + (area.Height - size.Height) / 2);
        }

        void DrawNote(Graphics g, Rectangle area)
        {
            string text;
            if (_builder == null)
                text = "This takes about ten minutes. You can keep using your PC, but close the game and the launcher first.";
            else if (_builder.Running)
                text = LeftText();
            else if (_builder.Finished)
                text = "It took " + Clock(_builder.Took[0] + _builder.Took[1] + _builder.Took[2] + _builder.Took[3]) + ". Now make a new release on GitHub with a new version number, and upload everything in this folder.";
            else
                text = _builder.Problem ?? "Something went wrong.";
            TextRenderer.DrawText(g, text, _uiBold, area, Color.White, TextFormatFlags.HorizontalCenter | TextFormatFlags.Top | TextFormatFlags.WordBreak | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPrefix);
        }

        static void Text_(Graphics g, string text, Font font, Color color, Rectangle area, TextFormatFlags extra = TextFormatFlags.Default)
        {
            TextRenderer.DrawText(g, text, font, area, color, TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding | extra);
        }

        static void Outlined(Graphics g, string text, Font font, Color fill, int x, int y)
        {
            using (var path = new GraphicsPath())
            {
                path.AddString(text, font.FontFamily, (int)font.Style, font.Size, new Point(x, y), StringFormat.GenericTypographic);
                using (var pen = new Pen(Outline, font.Size * 0.2f))
                {
                    pen.LineJoin = LineJoin.Round;
                    g.DrawPath(pen, path);
                }
                using (var brush = new SolidBrush(fill))
                    g.FillPath(brush, path);
            }
        }

        static Image LoadImage(string name)
        {
            var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(name);
            return stream == null ? null : Image.FromStream(stream);
        }

        FontFamily LoadToonFont()
        {
            var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("ImpressBT.ttf");
            if (stream == null)
                return new FontFamily("Segoe UI");
            var bytes = new byte[stream.Length];
            var read = 0;
            while (read < bytes.Length)
            {
                var more = stream.Read(bytes, read, bytes.Length - read);
                if (more <= 0)
                    break;
                read += more;
            }
            _fontPin = GCHandle.Alloc(bytes, GCHandleType.Pinned);
            _fonts.AddMemoryFont(_fontPin.AddrOfPinnedObject(), bytes.Length);
            uint count = 0;
            AddFontMemResourceEx(_fontPin.AddrOfPinnedObject(), (uint)bytes.Length, IntPtr.Zero, ref count);
            return _fonts.Families[0];
        }

        [DllImport("gdi32.dll")]
        static extern IntPtr AddFontMemResourceEx(IntPtr font, uint size, IntPtr reserved, ref uint count);

#if SHOTS
        string _shots;
        int _shotAt;
        int _stopAt;
        void Shot()
        {
            if (_stopAt > 0 && (DateTime.Now - _builder.Began).TotalSeconds > _stopAt && !_builder.Stopping && _builder.Running)
                _builder.Stop();
            if (_shots == null || (_shotAt++ % 50 != 0 && _builder.Running))
                return;
            using (var picture = new Bitmap(ClientSize.Width, ClientSize.Height))
            {
                using (var g = Graphics.FromImage(picture))
                {
                    OnPaintBackground(new PaintEventArgs(g, ClientRectangle));
                    OnPaint(new PaintEventArgs(g, ClientRectangle));
                }
                foreach (Control control in Controls)
                    if (control.Visible)
                        control.DrawToBitmap(picture, control.Bounds);
                picture.Save(Path.Combine(_shots, (_builder.Running ? (_shotAt / 50).ToString("000") : "end") + ".png"), ImageFormat.Png);
            }
        }
#endif
    }

    static class Shape
    {
        public static GraphicsPath Round(Rectangle area, int radius)
        {
            var path = new GraphicsPath();
            var size = Math.Max(1, Math.Min(radius * 2, Math.Min(area.Width, area.Height)));
            path.AddArc(area.X, area.Y, size, size, 180, 90);
            path.AddArc(area.Right - size, area.Y, size, size, 270, 90);
            path.AddArc(area.Right - size, area.Bottom - size, size, size, 0, 90);
            path.AddArc(area.X, area.Bottom - size, size, size, 90, 90);
            path.CloseFigure();
            return path;
        }

        public static void Card(Graphics g, Rectangle area, Color fill)
        {
            using (var path = Round(area, 16))
            using (var brush = new SolidBrush(fill))
            using (var pen = new Pen(MainForm.Outline, 3f))
            {
                g.FillPath(brush, path);
                g.DrawPath(pen, path);
            }
        }
    }

    sealed class ToonButton : Control
    {
        public Color Fill;
        bool _hot;
        bool _down;

        public ToonButton(Font font, Color fill, Color text)
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.SupportsTransparentBackColor | ControlStyles.ResizeRedraw, true);
            BackColor = Color.Transparent;
            Font = font;
            Fill = fill;
            ForeColor = text;
            Cursor = Cursors.Hand;
        }

        protected override void OnTextChanged(EventArgs e) { base.OnTextChanged(e); Invalidate(); }
        protected override void OnEnabledChanged(EventArgs e) { base.OnEnabledChanged(e); Invalidate(); }
        protected override void OnMouseEnter(EventArgs e) { base.OnMouseEnter(e); _hot = true; Invalidate(); }
        protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); _hot = false; _down = false; Invalidate(); }
        protected override void OnMouseDown(MouseEventArgs e) { base.OnMouseDown(e); _down = true; Invalidate(); }
        protected override void OnMouseUp(MouseEventArgs e) { base.OnMouseUp(e); _down = false; Invalidate(); }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            var fill = !Enabled ? Color.FromArgb(186, 196, 208) : _hot && !_down ? ControlPaint.Light(Fill, 0.2f) : Fill;
            var area = new Rectangle(2, 2, Width - 5, Height - 5);
            using (var path = Shape.Round(area, 12))
            using (var brush = new SolidBrush(fill))
            using (var pen = new Pen(MainForm.Outline, 2.5f))
            {
                g.FillPath(brush, path);
                g.DrawPath(pen, path);
            }
            var words = new Rectangle(0, _down ? 1 : 0, Width, Height);
            TextRenderer.DrawText(g, Text, Font, words, Enabled ? ForeColor : Color.FromArgb(110, 122, 138), TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix);
        }
    }
}
