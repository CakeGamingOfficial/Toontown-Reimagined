using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;

namespace ToontownLauncher
{
    // One saved copy of the player's Toons.
    sealed class ToonCopy
    {
        public string Path;
        public DateTime Made;
        public int Toons;
        public bool Before;

        public string Words()
        {
            var text = Made.ToString("MMM d, yyyy  h:mm tt", CultureInfo.InvariantCulture) + "  -  " + (Toons == 1 ? "1 Toon" : Toons + " Toons");
            return Before ? text + "  (before a restore)" : text;
        }
    }

    // Copies the game's saves into one zip, and puts them back.
    static class ToonBackup
    {
        static readonly Regex Ours = new Regex(@"^([a-z_]+)\.(json|cfg)(\.bak)?$", RegexOptions.CultureInvariant);
        // The street Cogs, the chat log and this computer's screen are not part of a Toon.
        static readonly string[] Leave = { "chat_log", "street_state", "invasion_state", "stream_status", "display" };
        const string Mark = " before a restore";

        static string _saves;
        static string _shelf;

        public static string Saves
        {
            get { return _saves ?? Path.GetDirectoryName(DisplayFile.PathForGame()); }
        }

        public static string Shelf
        {
            get { return _shelf ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments), "Toontown Reimagined Backups"); }
        }

#if TESTS
        public static void Use(string saves, string shelf)
        {
            _saves = saves;
            _shelf = shelf;
        }
#endif

        static bool IsOurs(string name)
        {
            var found = Ours.Match(name);
            return found.Success && Array.IndexOf(Leave, found.Groups[1].Value) < 0;
        }

        static List<string> Files()
        {
            var found = new List<string>();
            if (Directory.Exists(Saves))
                foreach (var path in Directory.GetFiles(Saves))
                    if (IsOurs(Path.GetFileName(path)))
                        found.Add(path);
            return found;
        }

        static int Count(string json)
        {
            try
            {
                var root = new JavaScriptSerializer().DeserializeObject(json);
                var row = root as Dictionary<string, object>;
                if (row != null && row.ContainsKey("slots"))
                    root = row["slots"];
                var list = root as IList;
                if (list != null)
                {
                    var toons = 0;
                    foreach (var item in list)
                    {
                        var toon = item as Dictionary<string, object>;
                        if (toon != null && toon.Count > 0)
                            toons++;
                    }
                    return toons;
                }
                row = root as Dictionary<string, object>;
                return row == null ? 0 : row.Count;
            }
            catch (Exception)
            {
                return 0;
            }
        }

        static void NotWhilePlaying()
        {
            if (Process.GetProcessesByName("Toontown").Length > 0)
                throw new InvalidOperationException("Close the game first, then try again.");
        }

        public static ToonCopy Save(bool before)
        {
            if (!before)
                NotWhilePlaying();
            var files = Files();
            if (!files.Exists(delegate (string path) { return Path.GetFileName(path) == "toons.json"; }))
                throw new InvalidOperationException("There are no Toons to back up yet.");
            Directory.CreateDirectory(Shelf);
            var name = "Toons " + DateTime.Now.ToString("yyyy-MM-dd HH.mm.ss", CultureInfo.InvariantCulture) + (before ? Mark : "") + ".zip";
            var target = Path.Combine(Shelf, name);
            var fresh = target + ".partial";
            SelfUpdate.Remove(fresh);
            using (var zip = ZipFile.Open(fresh, ZipArchiveMode.Create))
                foreach (var path in files)
                    zip.CreateEntryFromFile(path, Path.GetFileName(path));
            if (Look_(fresh) == null)
            {
                SelfUpdate.Remove(fresh);
                throw new InvalidOperationException("The backup did not come out right. Try again.");
            }
            SelfUpdate.Remove(target);
            File.Move(fresh, target);
            return Look_(target);
        }

        // Reads a backup all the way through. Nothing when it is not one of ours.
        static ToonCopy Look_(string path)
        {
            try
            {
                using (var zip = ZipFile.OpenRead(path))
                {
                    var copy = new ToonCopy();
                    copy.Path = path;
                    copy.Made = File.GetLastWriteTime(path);
                    copy.Before = Path.GetFileNameWithoutExtension(path).EndsWith(Mark);
                    var good = false;
                    foreach (var entry in zip.Entries)
                    {
                        // A name with a folder in it could land somewhere else.
                        if (!IsOurs(entry.FullName))
                            return null;
                        using (var reader = new StreamReader(entry.Open(), Encoding.UTF8))
                        {
                            var text = reader.ReadToEnd();
                            if (entry.FullName == "toons.json")
                            {
                                good = text.Trim().Length > 1;
                                copy.Toons = Count(text);
                            }
                        }
                    }
                    return good ? copy : null;
                }
            }
            catch (Exception)
            {
                return null;
            }
        }

        // Newest first.
        public static List<ToonCopy> All()
        {
            var found = new List<ToonCopy>();
            if (Directory.Exists(Shelf))
                foreach (var path in Directory.GetFiles(Shelf, "*.zip"))
                {
                    var copy = Look_(path);
                    if (copy != null)
                        found.Add(copy);
                }
            found.Sort(delegate (ToonCopy a, ToonCopy b) { return b.Made.CompareTo(a.Made); });
            return found;
        }

        // The Toons there now are backed up first. If anything goes wrong they come back.
        public static void Restore(ToonCopy copy)
        {
            NotWhilePlaying();
            if (Look_(copy.Path) == null)
                throw new InvalidOperationException("That backup is damaged, so nothing was changed.");
            Directory.CreateDirectory(Saves);
            var now = Files();
            ToonCopy safe = null;
            if (now.Exists(delegate (string path) { return Path.GetFileName(path) == "toons.json"; }))
                safe = Save(true);
            try
            {
                Lay(copy.Path);
            }
            catch (Exception problem)
            {
                if (safe == null)
                    throw;
                Lay(safe.Path);
                throw new InvalidOperationException("That did not work, so your Toons were left as they were. " + problem.Message);
            }
        }

        static void Lay(string path)
        {
            // Saves that are not in the backup have to go, or two sets of Toons would mix.
            foreach (var old in Files())
                File.Delete(old);
            using (var zip = ZipFile.OpenRead(path))
                foreach (var entry in zip.Entries)
                    if (IsOurs(entry.FullName))
                        entry.ExtractToFile(Path.Combine(Saves, entry.FullName), true);
        }
    }

    // What to paste when asking for help. Addresses and the Windows name are taken out.
    static class Report
    {
        const int MostLines = 160;
        const int LongestLine = 400;
        static readonly Regex Home = new Regex(@"([A-Za-z]:[\\/]+Users[\\/]+)[^\\/\r\n""]+", RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
        static readonly Regex Four = new Regex(@"(?<![\d.])\d{1,3}(\.\d{1,3}){3}(?![\d.])", RegexOptions.CultureInvariant);
        static readonly Regex Six = new Regex(@"(?<![0-9A-Za-z:])(?:[0-9A-Fa-f]{0,4}:){3,7}[0-9A-Fa-f]{0,4}(?![0-9A-Za-z:])", RegexOptions.CultureInvariant);
        static readonly Regex Mail = new Regex(@"[\w.+-]+@[\w-]+(\.[\w-]+)+", RegexOptions.CultureInvariant);

        public static string Make(LauncherConfig config, string channel, string folder, string logs)
        {
            var text = new StringBuilder();
            text.AppendLine("Toontown Reimagined report, " + DateTime.Now.ToString("MMM d, yyyy h:mm tt", CultureInfo.InvariantCulture));
            text.AppendLine("Launcher " + Assembly.GetExecutingAssembly().GetName().Version + ", game " + (config.TagFor(channel).Length == 0 ? "not installed" : config.TagFor(channel)) + " (" + channel + ")");
            text.AppendLine("Windows " + Windows() + ", " + Environment.ProcessorCount + " cores, window " + config.WindowMode + " " + config.Width + " x " + config.Height);
            text.AppendLine();
            text.AppendLine("Game files:");
            if (Directory.Exists(folder))
                foreach (var path in Directory.GetFiles(folder))
                    text.AppendLine("  " + Path.GetFileName(path) + "  " + new FileInfo(path).Length.ToString("N0", CultureInfo.InvariantCulture));
            var error = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "launcher-error.txt");
            if (File.Exists(error))
                AddEnd(text, "Launcher error", error);
            // The newest log is from the last game. The one before it helps after a crash.
            var found = new List<string>();
            if (Directory.Exists(logs))
                found.AddRange(Directory.GetFiles(logs, "*.log"));
            found.Sort(delegate (string a, string b) { return File.GetLastWriteTime(b).CompareTo(File.GetLastWriteTime(a)); });
            for (var i = 0; i < Math.Min(2, found.Count); i++)
                AddEnd(text, i == 0 ? "Last game" : "Game before that", found[i]);
            if (found.Count == 0)
                text.AppendLine("\r\nThe game has not left a log yet.");
            return Hide(text.ToString(), config);
        }

        // Windows tells older programs it is an older Windows, so ask the registry.
        static string Windows()
        {
            var build = Microsoft.Win32.Registry.GetValue(@"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion", "CurrentBuildNumber", null);
            return build == null ? Environment.OSVersion.Version.ToString() : "build " + build;
        }

        static void AddEnd(StringBuilder text, string title, string path)
        {
            text.AppendLine();
            text.AppendLine("--- " + title + ", " + File.GetLastWriteTime(path).ToString("MMM d h:mm tt", CultureInfo.InvariantCulture) + " ---");
            var lines = new List<string>();
            try
            {
                // The game may still be writing in it.
                using (var file = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                using (var reader = new StreamReader(file, Encoding.UTF8))
                {
                    string line;
                    while ((line = reader.ReadLine()) != null)
                        lines.Add(line.Length > LongestLine ? line.Substring(0, LongestLine) + "..." : line);
                }
            }
            catch (IOException)
            {
                text.AppendLine("(could not be read)");
                return;
            }
            var from = Math.Max(0, lines.Count - MostLines);
            // The first lines name the graphics card.
            for (var i = 0; i < Math.Min(from, 6); i++)
                text.AppendLine(lines[i]);
            if (from > 6)
                text.AppendLine("... " + (from - 6) + " lines left out ...");
            for (var i = from; i < lines.Count; i++)
                text.AppendLine(lines[i]);
        }

        public static string Hide(string text, LauncherConfig config)
        {
            var words = new List<string>();
            words.Add(config.Address);
            foreach (var server in config.Servers)
            {
                words.Add(server.Address);
                words.Add(server.Name);
            }
            foreach (var word in words)
                if (!string.IsNullOrEmpty(word) && word.Trim().Length > 2)
                    text = Regex.Replace(text, @"(?<!\w)" + Regex.Escape(word.Trim()) + @"(?!\w)", "[server]", RegexOptions.IgnoreCase);
            text = Home.Replace(text, "$1[me]");
            text = Mail.Replace(text, "[email]");
            text = Four.Replace(text, "[address]");
            text = Six.Replace(text, "[address]");
            foreach (var name in new[] { Environment.UserName, Environment.MachineName })
                if (name.Length > 2)
                    text = Regex.Replace(text, @"(?<!\w)" + Regex.Escape(name) + @"(?!\w)", "[me]", RegexOptions.IgnoreCase);
            return text;
        }
    }

    // The launcher's parts for backups, reports and new updates.
    sealed partial class MainForm
    {
        const int MostCopies = 6;
        static readonly RectangleF ToonsAt = new RectangleF(182, 80, 660, 560);
        static readonly RectangleF FreshAt = new RectangleF(252, 210, 520, 300);

        Overlay _toons;
        ToonLabel[] _copyWords;
        ToonButton[] _copyBacks;
        ToonLabel _toonsNote;
        List<ToonCopy> _copies = new List<ToonCopy>();
        int _sure = -1;
        Overlay _fresh;
        ToonLabel _freshWords;
        List<ReleaseNote> _history = new List<ReleaseNote>();
        ReleaseInfo _waiting;
        bool _looking;
        DateTime _lookedAt = DateTime.Now;
        NotifyIcon _tray;
#if TESTS
        double _lookEvery = 4;
#else
        double _lookEvery = 600;
#endif

        Overlay BuildToons()
        {
            var card = MakeOverlay();
            var r = ToonsAt;
            var x = r.X + 28;
            var left = ContentAlignment.MiddleLeft;
            Words(card, "A backup keeps your Toons, their gags, jellybeans, ToonTasks, houses and friends.", Look.Plain(16f), Look.Brown, left, 0f, x, r.Y + 46, 604, 26);
            _copyWords = new ToonLabel[MostCopies];
            _copyBacks = new ToonButton[MostCopies];
            for (var i = 0; i < MostCopies; i++)
            {
                var at = i;
                var y = r.Y + 84 + i * 50;
                _copyWords[i] = Words(card, "", Look.Plain(17f), Look.Ink, left, 0f, x, y, 460, 42);
                _copyBacks[i] = Button(card, "Restore", Look.Blue, 17f, x + 474, y, 130, 42, delegate { RestoreCopy(at); });
            }
            _toonsNote = Words(card, "", Look.Plain(16f), Color.FromArgb(206, 44, 48), left, 0f, x, r.Y + 392, 604, 46);
            Button(card, "Open Folder", Look.Blue, 18f, x, r.Y + 460, 160, 52, OpenShelf);
            Button(card, "Close", Color.FromArgb(150, 156, 176), 20f, x + 204, r.Y + 460, 150, 52, HideOverlays);
            Button(card, "Back Up Now", Look.Green, 21f, x + 394, r.Y + 460, 210, 52, SaveCopy);
            return card;
        }

        void ShowToons()
        {
            _toonsNote.Text = "";
            FillCopies();
            ShowOverlay(_toons, ToonsAt, "My Toons");
        }

        void FillCopies()
        {
            _sure = -1;
            _copies = ToonBackup.All();
            for (var i = 0; i < MostCopies; i++)
            {
                var there = i < _copies.Count;
                _copyBacks[i].Visible = there;
                _copyBacks[i].Text = "Restore";
                _copyBacks[i].Fill = Look.Blue;
                _copyWords[i].Text = there ? _copies[i].Words() : i == 0 ? "No backups yet." : "";
            }
        }

        void SaveCopy()
        {
            try
            {
                ToonBackup.Save(false);
                FillCopies();
                _toonsNote.Text = "Done! Your Toons are backed up in your Documents folder.";
            }
            catch (Exception problem)
            {
                _toonsNote.Text = problem.Message;
            }
        }

        // The first press only asks.
        void RestoreCopy(int at)
        {
            if (_sure != at)
            {
                FillCopies();
                _sure = at;
                _copyBacks[at].Text = "I'm Sure";
                _copyBacks[at].Fill = Look.Red;
                _toonsNote.Text = "This swaps all of your Toons for the ones in this backup. The ones you have now get backed up first.";
                return;
            }
            try
            {
                ToonBackup.Restore(_copies[at]);
                FillCopies();
                _toonsNote.Text = "Done! The Toons from that backup are back.";
            }
            catch (Exception problem)
            {
                FillCopies();
                _toonsNote.Text = problem.Message;
            }
        }

        void OpenShelf()
        {
            try
            {
                Directory.CreateDirectory(ToonBackup.Shelf);
                Process.Start("explorer.exe", "\"" + ToonBackup.Shelf + "\"");
            }
            catch (Exception)
            {
                _toonsNote.Text = "The backup folder could not be opened.";
            }
        }

        void CopyReport()
        {
            try
            {
                Clipboard.SetText(Report.Make(_config, PlayChannel(), ChannelDir(), Path.Combine(ToonBackup.Saves, "logs")));
                _settingsNote.Text = "Report copied! Paste it where you ask for help. Server addresses are left out.";
            }
            catch (Exception)
            {
                _settingsNote.Text = "The report could not be copied. Try again.";
            }
        }

        static readonly RectangleF WhereAt = new RectangleF(202, 190, 620, 350);
        Overlay _where;
        ToonLabel _whereWords;
        Action _go;
        bool _agreed;

        string GameRoot()
        {
            return Path.Combine(_baseDir, "game");
        }

        // A long path keeps its drive and its end.
        static string ShortPath(string path, int most)
        {
            var root = (Path.GetPathRoot(path) ?? "") + "...";
            return path.Length <= most ? path : root + path.Substring(path.Length - (most - root.Length));
        }

        // No game file is here, and none is halfway.
        bool NothingYet()
        {
            return Directory.GetFiles(ChannelDir(), "*.pck*").Length == 0;
        }

        void OpenGameFolder()
        {
            try
            {
                Process.Start("explorer.exe", "\"" + ChannelDir() + "\"");
            }
            catch (Exception)
            {
                _settingsNote.Text = "The game folder could not be opened.";
            }
        }

        // Before the first big download, says where it goes.
        Overlay BuildWhere()
        {
            var card = MakeOverlay();
            var r = WhereAt;
            _whereWords = Words(card, "", Look.Plain(18f), Look.Brown, ContentAlignment.MiddleCenter, 0f, r.X + 30, r.Y + 48, r.Width - 60, 200);
            Button(card, "Not Now", Color.FromArgb(150, 156, 176), 20f, r.X + r.Width / 2 - 176, r.Y + 262, 166, 56, HideOverlays);
            Button(card, "Download", Look.Green, 21f, r.X + r.Width / 2 + 10, r.Y + 262, 166, 56, AgreeWhere);
            return card;
        }

        void AskWhere(List<ReleasePack> needed, Action go)
        {
            long size = 0;
            foreach (var pack in needed)
                size += Math.Max(0, pack.Size);
            _go = go;
            SetPatch("Nothing is downloaded yet.", 0);
            _whereWords.Text = "The game is " + DownloadMeter.Size(size) + ", and it will be saved here:\n\n" + ShortPath(GameRoot(), 58) + "\n\nWant it somewhere else? Close the launcher, move\nToontownLauncher.exe there, and open it again.";
            ShowOverlay(_where, WhereAt, "Download");
        }

        void AgreeWhere()
        {
            _agreed = true;
            HideOverlays();
            _go();
        }

        static readonly RectangleF MoveAt = new RectangleF(202, 180, 620, 372);
        Overlay _move;
        ToonLabel _moveWords;
        string _newerMain = "";

        // Experimental players never see a main release by themselves, so this tells them.
        Overlay BuildMove()
        {
            var card = MakeOverlay();
            var r = MoveAt;
            _moveWords = Words(card, "", Look.Plain(18f), Look.Brown, ContentAlignment.MiddleCenter, 0f, r.X + 30, r.Y + 46, r.Width - 60, 226);
            Button(card, "Stay Here", Color.FromArgb(150, 156, 176), 20f, r.X + r.Width / 2 - 206, r.Y + 284, 180, 56, HideOverlays);
            Button(card, "Switch to Main", Look.Green, 21f, r.X + r.Width / 2 - 10, r.Y + 284, 216, 56, SwitchToMain);
            return card;
        }

        // Once for every main release.
        void TellMove()
        {
            if (_newerMain.Length == 0 || _newerMain == _config.MoveTold || !ReleaseClient.IsExperimental(PlayChannel()))
                return;
            if (_busy || WindowState == FormWindowState.Minimized || OverlayOpen())
                return;
            _config.MoveTold = _newerMain;
            SaveQuietly();
            _moveWords.Text = _newerMain + " is out on Main, and it is newer than what you have.\n\nRegular updates come out on Main from now on. Experimental\nis only for testing big new features and changes.\n\nYour Toons should carry over. Switching downloads\nthe full game one time.";
            ShowOverlay(_move, MoveAt, "We Moved!");
        }

        void SwitchToMain()
        {
            _config.Branch = "main";
            SaveQuietly();
            ForgetRemote();
            _playLocal = false;
            HideOverlays();
            PaintScene();
            ShowVersion();
            CheckForUpdates();
        }

        Overlay BuildFresh()
        {
            var card = MakeOverlay();
            var r = FreshAt;
            _freshWords = Words(card, "", Look.Plain(19f), Look.Brown, ContentAlignment.MiddleCenter, 0f, r.X + 34, r.Y + 56, r.Width - 68, 130);
            Button(card, "Later", Color.FromArgb(150, 156, 176), 20f, r.X + r.Width / 2 - 176, r.Y + 208, 166, 56, HideOverlays);
            Button(card, "Update Now", Look.Green, 21f, r.X + r.Width / 2 + 10, r.Y + 208, 166, 56, delegate { HideOverlays(); CheckForUpdates(); });
            return card;
        }

        // Looks at GitHub now and then while the launcher stays open.
        async void LookForNews()
        {
            if (_waiting != null)
                TellNews();
            else
                TellMove();
            if (_looking || _busy || (DateTime.Now - _lookedAt).TotalSeconds < _lookEvery)
                return;
            _looking = true;
            _lookedAt = DateTime.Now;
            var channel = PlayChannel();
            try
            {
                var info = await ReleaseClient.GetLatestAsync(channel, CancellationToken.None);
                if (IsDisposed || _busy || channel != PlayChannel() || info == null)
                    return;
                _newerMain = info.NewerMain;
                if (info.Tag == _remoteTag)
                    return;
                Remember(info);
                ShowVersion();
                if (info.Tag != _config.TagFor(channel))
                {
                    _waiting = info;
                    if (WindowState == FormWindowState.Minimized)
                        ShowBalloon(info);
                }
            }
            catch (Exception)
            {
                // No internet right now. The next look comes by itself.
            }
            finally
            {
                _looking = false;
            }
        }

        void TellNews()
        {
            // It waits while the player is busy with something else.
            if (_busy || WindowState == FormWindowState.Minimized || OverlayOpen())
                return;
            var info = _waiting;
            _waiting = null;
            if (info.Tag == _config.TagFor(PlayChannel()) || info.Tag != _remoteTag)
                return;
            _freshWords.Text = info.Tag + " just came out!\n\n" + (GameStart.IsRunning(GameExe()) ? "Close the game before you update." : "Update now to keep playing online with everyone.");
            ShowOverlay(_fresh, FreshAt, "New Update!");
        }

        void ShowBalloon(ReleaseInfo info)
        {
            if (_tray == null)
            {
                _tray = new NotifyIcon();
                _tray.Icon = Icon;
                _tray.Text = Text;
                EventHandler back = delegate
                {
                    WindowState = FormWindowState.Normal;
                    Activate();
                };
                _tray.BalloonTipClicked += back;
                _tray.Click += back;
                FormClosed += delegate { _tray.Dispose(); };
            }
            _tray.Visible = true;
            _tray.ShowBalloonTip(10000, "Toontown Reimagined " + info.Tag + " is out!", "Click here to open the launcher and update.", ToolTipIcon.None);
        }

        // The release the player had before the notes they have not read.
        string NotesSince()
        {
            var installed = _config.TagFor(PlayChannel());
            return installed.Length > 0 && installed != _remoteTag ? installed : _config.CameFrom(PlayChannel());
        }

        // Every update since then, newest first.
        List<ReleaseNote> Missed()
        {
            var since = NotesSince();
            var at = _history.FindIndex(delegate (ReleaseNote note) { return note.Tag == since; });
            return at < 0 ? new List<ReleaseNote>() : _history.GetRange(0, at);
        }

        string AllNotes()
        {
            var missed = Missed();
            if (missed.Count < 2)
                return _remoteNotes;
            var text = new StringBuilder();
            foreach (var note in missed)
            {
                text.Append("# ~ ").Append(note.Tag).Append(", ").Append(note.Published.ToLocalTime().ToString("MMMM d", CultureInfo.InvariantCulture)).Append(" ~\n");
                text.Append(string.IsNullOrEmpty(note.Body) ? "This release has no patch notes." : note.Body).Append("\n\n");
            }
            return text.ToString();
        }
    }
}
