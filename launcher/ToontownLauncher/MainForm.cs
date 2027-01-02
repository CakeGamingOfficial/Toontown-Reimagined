using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Net;
using System.Net.Http;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

namespace ToontownLauncher
{
    sealed partial class MainForm : Form, IPainted
    {
        const int Wide = 1024;
        const int Tall = 760;
        static readonly RectangleF NewsAt = new RectangleF(598, 74, 408, 460);
        static readonly RectangleF BoardAt = new RectangleF(16, 552, 992, 194);
        const int MostServers = 6;
        static readonly RectangleF SettingsAt = new RectangleF(188, 42, 648, 690);
        static readonly RectangleF ServersAt = new RectangleF(202, 70, 620, 590);
        static readonly RectangleF NotesAt = new RectangleF(152, 64, 720, 620);
        static readonly RectangleF CreditsAt = new RectangleF(252, 190, 520, 356);
        static readonly Color Tab = Color.FromArgb(70, 158, 236);

        readonly string _baseDir;
        readonly string _configPath;
        readonly LauncherConfig _config;
        readonly Image _logo;
        readonly Image _pie;
        readonly Dictionary<string, Image> _scenes = new Dictionary<string, Image>();
        Bitmap _behind;
        bool _roundedByWindows;

        ToonLabel _releaseCaption;
        ToonLabel _releaseName;
        NotesView _news;
        ToonLabel _modeBody;
        ToonLabel _addressLabel;
        ToonField _addressBox;
        ToonLabel _portLabel;
        ToonField _portBox;
        ToonButton _soloTab;
        ToonButton _hostTab;
        ToonButton _joinTab;
        ToonButton _musicButton;
        ToonButton _serversButton;
        Lamp _lamp;
        Overlay _servers;
        Lamp[] _serverLamps;
        ToonButton[] _serverPicks;
        ToonButton[] _serverDrops;
        ToonLabel _serverNote;
        ToonField _serverName;
        ToonField _serverAddress;
        ToonField _serverPort;
        ToonButton[] _afterButtons;
        string _afterChoice = "return";
        ToonLabel _patchStatus;
        ToonLabel _patchPercent;
        PieBar _bar;
        ToonButton _play;
        ToonButton[] _lock;
        Overlay[] _overlays;
        Overlay _settings;
        Overlay _credits;
        Overlay _notesCard;
        ToonField _settingsPort;
        ToonLabel _settingsNote;
        ToonButton _winWindowed;
        ToonButton _winBorder;
        ToonButton _winFull;
        ToonLabel _resValue;
        SceneButton _channelMain;
        SceneButton _channelExperimental;
        string _windowMode = "windowed";
        string _branchChoice = "main";
        List<Size> _resolutions;
        int _resIndex;
        ToonLabel _notesTitle;
        NotesView _notesBox;
        string _mode = "solo";
        string _remoteTag;
        string _remoteName;
        string _remotePage;
        string _remoteNotes;
        bool _busy;
        bool _playLocal;
        bool _dragging;
        Point _drag;
        CancellationTokenSource _cancel;
        System.Windows.Forms.Timer _handOff;
        System.Windows.Forms.Timer _stripes;
        int _handOffTries;
        int _seenAt;
        System.Windows.Forms.Timer _asking;
        DownloadMeter _meter;
        string _meterLabel;
        string _askedFor = "";
        string _typed = "";
        DateTime _askedAt = DateTime.MinValue;
        Process _game;
        bool _musicPlaying;

        public MainForm()
        {
            _baseDir = AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\', '/');
            _configPath = Path.Combine(_baseDir, "launcher.json");
            _config = LauncherConfig.Load(_configPath);
            DisplayFile.ReadInto(_config);
            PlaceLegacyGame();
            SelfUpdate.Sweep();
            Look.Scale = FitScale();
            _logo = CropLogo(Look.Picture("logo.png"));
            _pie = Look.Picture("pie.png");

            Text = "Toontown Reimagined";
            AutoScaleMode = AutoScaleMode.None;
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = Look.Blue;
            DoubleBuffered = true;
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer, true);
            ClientSize = new Size(Look.U(Wide), Look.U(Tall));

            var iconStream = Assembly.GetExecutingAssembly().GetManifestResourceStream("logo.ico");
            if (iconStream != null)
            {
                using (iconStream)
                    Icon = new Icon(iconStream);
            }
            Build();
            ApplyMode();
            PaintScene();
            ShowVersion();
            _stripes = new System.Windows.Forms.Timer();
            _stripes.Interval = 40;
            _stripes.Tick += delegate { if (_busy) _bar.Nudge(); };
            _stripes.Start();
            _asking = new System.Windows.Forms.Timer();
            _asking.Interval = 500;
            _asking.Tick += delegate { OnHalfSecond(); };
            _asking.Start();
        }

        // Follows the size Windows is set to, but never past the edge of the screen.
        static float FitScale()
        {
            float dpi;
            using (var g = Graphics.FromHwnd(IntPtr.Zero))
                dpi = g.DpiX / 96f;
            var area = Screen.PrimaryScreen == null ? new Rectangle(0, 0, 1920, 1080) : Screen.PrimaryScreen.WorkingArea;
            return FitScale(dpi, area.Size);
        }

        static float FitScale(float dpi, Size area)
        {
            var most = Math.Min(area.Width * 0.98f / Wide, area.Height * 0.98f / Tall);
            return Math.Max(0.6f, Math.Min(Math.Max(1f, dpi), most));
        }

        public Bitmap Behind
        {
            get { return _behind; }
        }

        protected override CreateParams CreateParams
        {
            get
            {
                // Lets the taskbar button minimize the window, and gives it a shadow.
                var made = base.CreateParams;
                made.Style |= 0x20000;
                made.ClassStyle |= 0x20000;
                return made;
            }
        }

        [DllImport("dwmapi.dll")]
        static extern int DwmSetWindowAttribute(IntPtr hwnd, int attribute, ref int value, int size);

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            // Windows 11 rounds the corners smoothly. Older ones need them cut out.
            try
            {
                var round = 2;
                _roundedByWindows = DwmSetWindowAttribute(Handle, 33, ref round, 4) == 0;
            }
            catch (Exception)
            {
                _roundedByWindows = false;
            }
            CutCorners();
            if (_behind != null)
                PaintScene();
        }

        void CutCorners()
        {
            if (_roundedByWindows)
            {
                Region = null;
                return;
            }
            using (var path = Look.Round(new RectangleF(0, 0, Width, Height), Look.U(22)))
                Region = new Region(path);
        }

        protected override void OnSizeChanged(EventArgs e)
        {
            base.OnSizeChanged(e);
            if (!IsHandleCreated || WindowState != FormWindowState.Normal)
                return;
            PlayMusic();
            CutCorners();
            if (_behind != null && _behind.Size != ClientSize)
                PaintScene();
        }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            _play.Focus();
            PlayMusic();
            BeginCheckVersion();
        }

        protected override void OnPaintBackground(PaintEventArgs e)
        {
            if (_behind != null)
                e.Graphics.DrawImageUnscaled(_behind, 0, 0);
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Left)
            {
                _dragging = true;
                _drag = e.Location;
            }
            base.OnMouseDown(e);
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            if (_dragging && e.Button == MouseButtons.Left)
            {
                var cursor = PointToScreen(e.Location);
                Location = new Point(cursor.X - _drag.X, cursor.Y - _drag.Y);
            }
            base.OnMouseMove(e);
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            _dragging = false;
            base.OnMouseUp(e);
        }

        protected override bool ProcessCmdKey(ref Message message, Keys keys)
        {
            if (keys == Keys.Escape && OverlayOpen())
            {
                HideOverlays();
                return true;
            }
            return base.ProcessCmdKey(ref message, keys);
        }

        Image Scene(string channel)
        {
            var name = channel == "main" ? "scene_main.jpg" : "scene_experimental.jpg";
            Image scene;
            if (!_scenes.TryGetValue(name, out scene))
            {
                scene = Look.Picture(name);
                _scenes[name] = scene;
            }
            return scene;
        }

        // Paints everything that sits behind the buttons. Each version has its own scene.
        void PaintScene()
        {
            var fresh = new Bitmap(ClientSize.Width, ClientSize.Height, PixelFormat.Format32bppPArgb);
            using (var g = Graphics.FromImage(fresh))
            {
                Look.Smooth(g);
                g.Clear(Look.Blue);
                var scene = Scene(PlayChannel());
                if (scene != null)
                    using (var edges = new ImageAttributes())
                    {
                        edges.SetWrapMode(WrapMode.TileFlipXY);
                        g.DrawImage(scene, new Rectangle(0, 0, fresh.Width, fresh.Height), 0, 0, scene.Width, scene.Height, GraphicsUnit.Pixel, edges);
                    }
                g.ScaleTransform(Look.Scale, Look.Scale);
                if (_logo != null)
                    g.DrawImage(_logo, new RectangleF(141, 10, 310, 248));
                Look.Scroll(g, NewsAt);
                using (var font = Look.Loud(25f))
                    Look.Ribbon(g, NewsAt.X + NewsAt.Width / 2, NewsAt.Y + 32, 236, "What's New", font);
                Look.Board(g, BoardAt);
                if (!_roundedByWindows)
                    using (var path = Look.Round(new RectangleF(1.5f, 1.5f, Wide - 3, Tall - 3), 21f))
                    using (var pen = new Pen(Look.Ink, 4f))
                        g.DrawPath(pen, path);
            }
            var old = _behind;
            _behind = fresh;
            if (old != null)
                old.Dispose();
            Invalidate(true);
        }

        T Add<T>(Control parent, T control, float x, float y, float width, float height) where T : Control
        {
            Look.Place(control, x, y, width, height);
            control.Parent = parent;
            return control;
        }

        ToonButton Button(Control parent, string caption, Color fill, float size, float x, float y, float width, float height, Action click)
        {
            var button = new ToonButton(Look.Loud(size), fill);
            button.Text = caption;
            button.Click += delegate { click(); };
            return Add(parent, button, x, y, width, height);
        }

        ToonLabel Words(Control parent, string text, Font font, Color color, ContentAlignment align, float line, float x, float y, float width, float height)
        {
            var label = new ToonLabel(font, color, align, line);
            label.Text = text;
            return Add(parent, label, x, y, width, height);
        }

        void Build()
        {
            var left = ContentAlignment.MiddleLeft;
            var middle = ContentAlignment.MiddleCenter;
            Button(this, "Screenshots", Look.Blue, 17f, 456, 14, 114, 40, OpenScreenshots);
            _musicButton = Button(this, _config.Music ? "music" : "no music", Look.Yellow, 17f, 576, 14, 38, 40, FlipMusic);
            _musicButton.AccessibleName = "Music";
            var settings = Button(this, "Settings", Look.Yellow, 17f, 620, 14, 104, 40, ShowSettings);
            var credits = Button(this, "Credits", Look.Blue, 17f, 730, 14, 94, 40, ShowCredits);
            var github = Button(this, "GitHub", Look.Blue, 17f, 830, 14, 90, 40, delegate { OpenPage("https://github.com/CakeGamingOfficial/Toontown-Reimagined/releases"); });
            Button(this, "-", Look.Yellow, 17f, 928, 14, 38, 40, delegate { WindowState = FormWindowState.Minimized; }).AccessibleName = "Minimize";
            Button(this, "x", Look.Red, 17f, 970, 14, 38, 40, Close).AccessibleName = "Close";

            _releaseName = Words(this, "", Look.Loud(27f), Look.Ink, middle, 0f, 624, 136, 356, 34);
            _releaseCaption = Words(this, "", Look.Plain(15f), Color.FromArgb(206, 44, 48), middle, 0f, 624, 168, 356, 20);
            _news = Add(this, new NotesView(15f, false), 630, 198, 344, 250);
            var notes = Button(this, "Read All", Color.FromArgb(246, 158, 40), 17f, 632, 456, 160, 42, ShowNotes);
            var check = Button(this, "Check Updates", Look.Blue, 17f, 812, 456, 160, 42, CheckForUpdates);

            _soloTab = Button(this, "Solo", Tab, 20f, 36, 568, 128, 44, delegate { Choose("solo"); });
            _hostTab = Button(this, "Host", Tab, 20f, 172, 568, 128, 44, delegate { Choose("host"); });
            _joinTab = Button(this, "Join", Tab, 20f, 308, 568, 128, 44, delegate { Choose("join"); });
            _modeBody = Words(this, "", Look.Plain(16f), Color.White, left, 1.6f, 36, 618, 660, 44);
            _addressLabel = Words(this, "Address", Look.Plain(17f), Color.White, left, 1.6f, 36, 620, 76, 40);
            _addressBox = Add(this, new ToonField("Address"), 112, 620, 296, 40);
            _addressBox.Box.Text = _config.Address;
            _serversButton = Button(this, "Servers", Color.FromArgb(246, 158, 40), 18f, 574, 618, 128, 44, ShowServers);
            _lamp = Add(this, new Lamp(true), 450, 570, 256, 40);
            _portLabel = Words(this, "Port", Look.Plain(17f), Color.White, left, 1.6f, 422, 620, 44, 40);
            _portBox = Add(this, new ToonField("Port"), 510, 620, 92, 40);
            _portBox.Box.Text = _config.Port.ToString();
            _play = Button(this, "PLAY!", Look.Green, 50f, 716, 568, 272, 96, PlayCurrent);
            _patchStatus = Words(this, "", Look.Plain(16f), Color.White, left, 1.6f, 36, 667, 860, 24);
            _patchPercent = Words(this, "", Look.Loud(20f), Color.FromArgb(255, 226, 90), ContentAlignment.MiddleRight, 2f, 906, 666, 82, 26);
            _bar = Add(this, new PieBar(_pie), 30, 692, 964, 42);

            _lock = new[] { _soloTab, _hostTab, _joinTab, _play, notes, check, github, settings, credits, _serversButton };
            _settings = BuildSettings();
            _credits = BuildCredits();
            _notesCard = BuildNotes();
            _servers = BuildServers();
            _toons = BuildToons();
            _fresh = BuildFresh();
            _where = BuildWhere();
            _move = BuildMove();
            _overlays = new[] { _settings, _credits, _notesCard, _servers, _toons, _fresh, _where, _move };
        }

        Overlay MakeOverlay()
        {
            var overlay = Add(this, new Overlay(), 0, 0, Wide, Tall);
            overlay.BringToFront();
            return overlay;
        }

        Overlay BuildSettings()
        {
            var card = MakeOverlay();
            var left = ContentAlignment.MiddleLeft;
            var x = SettingsAt.X + 28;
            var y = SettingsAt.Y;
            var head = Look.Loud(19f);
            Words(card, "Game version", head, Look.Ink, left, 0f, x, y + 50, 300, 26);
            _channelMain = new SceneButton("Main", "Latest full release", Scene("main"));
            _channelExperimental = new SceneButton("Experimental", "Newest pre-release", Scene("experimental"));
            Add(card, _channelMain, x, y + 74, 290, 128);
            Add(card, _channelExperimental, x + 302, y + 74, 290, 128);
            _channelMain.Click += delegate { ChooseChannel("main"); };
            _channelExperimental.Click += delegate { ChooseChannel("experimental"); };
            Words(card, "Window", head, Look.Ink, left, 0f, x, y + 206, 300, 26);
            _winWindowed = Button(card, "Windowed", Tab, 18f, x, y + 232, 190, 42, delegate { ChooseWindow("windowed"); });
            _winBorder = Button(card, "Borderless", Tab, 18f, x + 201, y + 232, 190, 42, delegate { ChooseWindow("borderless"); });
            _winFull = Button(card, "Fullscreen", Tab, 18f, x + 402, y + 232, 190, 42, delegate { ChooseWindow("fullscreen"); });
            Words(card, "Resolution", head, Look.Ink, left, 0f, x, y + 280, 300, 26);
            Button(card, "<", Look.Yellow, 18f, x, y + 306, 46, 42, delegate { StepResolution(-1); }).AccessibleName = "Smaller";
            _resValue = Words(card, "", Look.Loud(20f), Look.Brown, ContentAlignment.MiddleCenter, 0f, x + 50, y + 306, 290, 40);
            Button(card, ">", Look.Yellow, 18f, x + 345, y + 306, 46, 42, delegate { StepResolution(1); }).AccessibleName = "Larger";
            Words(card, "Port", head, Look.Ink, left, 0f, x + 402, y + 280, 150, 26);
            _settingsPort = Add(card, new ToonField("Port"), x + 402, y + 306, 190, 42);
            Words(card, "When the game starts, the launcher should", head, Look.Ink, left, 0f, x, y + 354, 592, 26);
            _afterButtons = new[]
            {
                Button(card, "Return After", Tab, 18f, x, y + 380, 190, 42, delegate { ChooseAfter("return"); }),
                Button(card, "Minimize", Tab, 18f, x + 201, y + 380, 190, 42, delegate { ChooseAfter("minimize"); }),
                Button(card, "Close", Tab, 18f, x + 402, y + 380, 190, 42, delegate { ChooseAfter("close"); })
            };
            Words(card, "Game files and help", head, Look.Ink, left, 0f, x, y + 428, 300, 26);
            Button(card, "Repair Game", Color.FromArgb(246, 158, 40), 18f, x, y + 454, 190, 42, RepairGame);
            Button(card, "My Toons", Look.Blue, 18f, x + 201, y + 454, 190, 42, ShowToons);
            Button(card, "Copy Report", Look.Blue, 18f, x + 402, y + 454, 190, 42, CopyReport);
            Words(card, "Repair fixes broken files. My Toons makes backups. A report helps when you ask for help.", Look.Plain(15f), Look.Brown, left, 0f, x, y + 498, 592, 24);
            _settingsNote = Words(card, "", Look.Plain(15f), Look.Brown, left, 0f, x, y + 526, 592, 26);
            Words(card, "Game folder: " + ShortPath(GameRoot(), 66), Look.Plain(15f), Look.Brown, left, 0f, x, y + 552, 592, 26);
            Button(card, "Open Game Folder", Look.Blue, 18f, x, y + 606, 230, 52, OpenGameFolder);
            Button(card, "Cancel", Color.FromArgb(150, 156, 176), 20f, x + 268, y + 606, 156, 52, HideOverlays);
            Button(card, "Save", Look.Green, 22f, x + 436, y + 606, 156, 52, SaveSettings);
            return card;
        }

        Overlay BuildCredits()
        {
            var card = MakeOverlay();
            var r = CreditsAt;
            Words(card, "Built in Godot.\nPacks come from GitHub Releases.\n\nA fan-made tribute inspired by Disney's Toontown Online.\nNot affiliated with The Walt Disney Company.", Look.Plain(18f), Look.Brown, ContentAlignment.TopCenter, 0f, r.X + 24, r.Y + 76, r.Width - 48, 170);
            Button(card, "Close", Look.Green, 22f, r.X + r.Width / 2 - 80, r.Y + 272, 160, 52, HideOverlays);
            return card;
        }

        Overlay BuildNotes()
        {
            var card = MakeOverlay();
            var r = NotesAt;
            _notesTitle = Words(card, "", Look.Loud(26f), Look.Ink, ContentAlignment.MiddleCenter, 0f, r.X + 40, r.Y + 58, r.Width - 80, 34);
            _notesBox = Add(card, new NotesView(17f, true), r.X + 40, r.Y + 104, r.Width - 74, 406);
            Button(card, "GitHub", Look.Blue, 20f, r.X + r.Width / 2 - 166, r.Y + 526, 156, 50, OpenReleasePage);
            Button(card, "Close", Look.Green, 20f, r.X + r.Width / 2 + 10, r.Y + 526, 156, 50, HideOverlays);
            return card;
        }

        void PaintTab(ToonButton button, bool on)
        {
            button.Fill = on ? Color.FromArgb(255, 92, 128) : Tab;
            button.On = on;
        }

        void ApplyMode()
        {
            PaintTab(_soloTab, _mode == "solo");
            PaintTab(_hostTab, _mode == "host");
            PaintTab(_joinTab, _mode == "join");
            _modeBody.Visible = _mode != "join";
            _addressLabel.Visible = _mode == "join";
            _addressBox.Visible = _mode == "join";
            _portLabel.Visible = _mode != "solo";
            _portBox.Visible = _mode != "solo";
            _serversButton.Visible = _mode == "join";
            _lamp.Visible = _mode == "join" && Address().Length > 0;
            if (_mode == "solo")
            {
                _modeBody.Text = "Play on this computer.";
                Look.Place(_modeBody, 36, 618, 660, 44);
            }
            else if (_mode == "host")
            {
                var lines = LanLines();
                _modeBody.Text = lines.Length == 0 ? "No local address was found. On this computer, use 127.0.0.1." : "Friends join: " + string.Join(", ", lines) + "\nOn this computer, use 127.0.0.1.";
                Look.Place(_portLabel, 36, 620, 44, 40);
                Look.Place(_portBox, 80, 620, 92, 40);
                Look.Place(_modeBody, 184, 618, 520, 44);
            }
            else
            {
                Look.Place(_portLabel, 422, 620, 44, 40);
                Look.Place(_portBox, 464, 620, 92, 40);
            }
        }

        static string ChannelName(string channel)
        {
            return channel == "main" ? "Main" : "Experimental";
        }

        void ShowVersion()
        {
            var tag = CurrentTag();
            _releaseCaption.Text = ChannelName(PlayChannel()) + (string.IsNullOrEmpty(tag) ? "" : "  -  " + tag);
            ShowNews();
            if (!_busy)
                ShowReady();
        }

        void ShowNews()
        {
            var tag = CurrentTag();
            _releaseName.Text = !string.IsNullOrEmpty(_remoteName) ? _remoteName : string.IsNullOrEmpty(tag) ? "Toontown Reimagined" : tag;
            if (!string.IsNullOrEmpty(AllNotes()))
                _news.Text = AllNotes();
            else if (!string.IsNullOrEmpty(_remoteTag))
                _news.Text = "This release has no patch notes yet.";
            else
                _news.Text = "Press Play and the launcher looks for a new release, downloads what changed, then starts the game.";
        }

        void ShowReady()
        {
            var installed = _config.TagFor(PlayChannel());
            if (HasPartials())
                SetPatch("A download is waiting. Press Play to carry on where it stopped.", 0);
            else if (!File.Exists(GameExe()) || !File.Exists(PackPath()))
                SetPatch("Press Play to download the game.", 0);
            else if (!string.IsNullOrEmpty(_remoteTag) && _remoteTag != installed)
                SetPatch("Release " + _remoteTag + " is out! Press Play to update.", 0);
            else if (string.IsNullOrEmpty(installed))
                SetPatch("Ready to play.", 100);
            else
                SetPatch("Ready to play release " + installed + ".", 100);
        }

        void SetPatch(string status, int percent)
        {
            percent = Math.Max(0, Math.Min(100, percent));
            _patchStatus.Text = status;
            _patchPercent.Text = percent + "%";
            _bar.Value = percent;
        }

        void SetPlayBusy(bool busy)
        {
            _play.Text = busy ? "Updating..." : "PLAY!";
            _play.Fill = busy ? Look.Yellow : Look.Green;
        }

        void ApplyChannelChoice()
        {
            var channel = ReleaseClient.Channel(_branchChoice);
            _channelMain.On = channel == "main";
            _channelExperimental.On = channel == "experimental";
        }

        void ShowSettings()
        {
            _branchChoice = PlayChannel();
            ApplyChannelChoice();
            _windowMode = _config.WindowMode;
            if (_windowMode != "windowed" && _windowMode != "borderless" && _windowMode != "fullscreen")
                _windowMode = "windowed";
            _resolutions = BuildResolutions();
            _resIndex = 0;
            for (var i = 0; i < _resolutions.Count; i++)
            {
                if (_resolutions[i].Width == _config.Width && _resolutions[i].Height == _config.Height)
                {
                    _resIndex = i;
                    break;
                }
            }
            _afterChoice = _config.AfterStart;
            ApplyAfterChoice();
            ApplyWindowChoice();
            ShowResolution();
            _settingsPort.Box.Text = _portBox.Box.Text;
            _settingsNote.Text = "Host and Join use this UDP port. The game default is 4343.";
            ShowOverlay(_settings, SettingsAt, "Settings");
        }

        void ShowCredits()
        {
            ShowOverlay(_credits, CreditsAt, "Credits");
        }

        bool OverlayOpen()
        {
            foreach (var overlay in _overlays)
                if (overlay.Visible)
                    return true;
            return false;
        }

        // The card sits on a darkened picture of the window.
        void ShowOverlay(Overlay overlay, RectangleF at, string title)
        {
            HideOverlays();
            var picture = new Bitmap(ClientSize.Width, ClientSize.Height, PixelFormat.Format32bppPArgb);
            DrawToBitmap(picture, new Rectangle(0, 0, picture.Width, picture.Height));
            using (var g = Graphics.FromImage(picture))
            {
                Look.Smooth(g);
                using (var dark = new SolidBrush(Color.FromArgb(150, 16, 20, 60)))
                    g.FillRectangle(dark, 0, 0, picture.Width, picture.Height);
                g.ScaleTransform(Look.Scale, Look.Scale);
                Look.Card(g, at);
                using (var font = Look.Loud(28f))
                    Look.Ribbon(g, at.X + at.Width / 2, at.Y + 8, 260, title, font);
            }
            overlay.Behind = picture;
            overlay.Visible = true;
            overlay.BringToFront();
            overlay.SelectNextControl(null, true, true, true, false);
        }

        void HideOverlays()
        {
            foreach (var overlay in _overlays)
                overlay.Visible = false;
            _play.Focus();
        }

        void ShowNotes()
        {
            ShowOverlay(_notesCard, NotesAt, "Patch Notes");
            if (string.IsNullOrEmpty(_remoteNotes))
            {
                _notesTitle.Text = "";
                _notesBox.Text = "Loading patch notes...";
                LoadNotes();
                return;
            }
            FillNotes();
        }

        async void LoadNotes()
        {
            var channel = PlayChannel();
            try
            {
                var info = await ReleaseClient.GetLatestAsync(channel, CancellationToken.None);
                if (IsDisposed || info == null || channel != PlayChannel())
                    return;
                Remember(info);
                ShowVersion();
                FillNotes();
            }
            catch (Exception ex)
            {
                if (!IsDisposed)
                    _notesBox.Text = "Patch notes could not be loaded. " + Friendly(ex);
            }
        }

        void FillNotes()
        {
            var tag = CurrentTag();
            var missed = Missed().Count;
            _notesTitle.Text = missed > 1 ? missed + " updates since " + NotesSince() : !string.IsNullOrEmpty(_remoteName) ? _remoteName : string.IsNullOrEmpty(tag) ? "" : tag;
            _notesBox.Text = string.IsNullOrEmpty(AllNotes()) ? "This release has no patch notes yet." : AllNotes();
        }

        async void BeginCheckVersion()
        {
            // The player may pick another version while GitHub answers.
            var channel = PlayChannel();
            try
            {
                var info = await ReleaseClient.GetLatestAsync(channel, CancellationToken.None);
                if (IsDisposed || channel != PlayChannel() || info == null || string.IsNullOrEmpty(info.Tag))
                    return;
                Action apply = delegate
                {
                    if (IsDisposed)
                        return;
                    Remember(info);
                    ShowVersion();
                    UpdateLauncher(info.Launcher);
                };
                if (InvokeRequired)
                    BeginInvoke(apply);
                else
                    apply();
            }
            catch (Exception ex)
            {
                var message = Friendly(ex);
                if (channel != PlayChannel() || _busy)
                    return;
                if (message.IndexOf("no pre-release") < 0 && message.IndexOf("no full release") < 0)
                    return;
                Action apply = delegate
                {
                    if (!IsDisposed)
                        
                    {
                        SetPatch(message, 0);
                        ShowNews();
                    }
                };
                if (InvokeRequired)
                    BeginInvoke(apply);
                else
                    apply();
            }
        }

        string PlayChannel()
        {
            return ReleaseClient.Channel(_config.Branch);
        }

        string CurrentTag()
        {
            if (!string.IsNullOrEmpty(_remoteTag))
                return _remoteTag;
            return _config.TagFor(PlayChannel());
        }

        void CheckForUpdates()
        {
            RunUpdate(false, false);
        }

        void PlayCurrent()
        {
            if (!FieldsOk(_mode))
                return;
            SaveFields();
            RunUpdate(true, false);
        }

        void RepairGame()
        {
            HideOverlays();
            RunUpdate(false, true);
        }

        // With repair on, every file is read and checked, not only the missing ones.
        async void RunUpdate(bool launch, bool repair)
        {
            if (_busy)
                return;
            var mode = _mode;
            if (launch && !FieldsOk(mode))
                return;
            if (launch)
                SaveFields();
            if (_playLocal && launch)
            {
                _playLocal = false;
                Launch(mode);
                return;
            }
            _playLocal = false;
            EnsureExe();
            _busy = true;
            SetBusy(true);
            SetPlayBusy(true);
            if (_cancel != null)
                _cancel.Dispose();
            _cancel = new CancellationTokenSource();
            try
            {
                SetPatch("Checking GitHub for a newer release...", 8);
                var info = await ReleaseClient.GetLatestAsync(PlayChannel(), _cancel.Token);
                Remember(info);
                ShowVersion();
                var needed = await PacksToDownload(info, repair);
                if (needed.Count == 0)
                {
                    DropOldUpdates(info);
                    RememberInstalled(info.Tag);
                    ClearPartials(null);
                    SetPatch(repair ? "Every file is in good shape. Nothing needed a repair." : "Up to date (" + info.Tag + ").", 100);
                    FinishUpdate(launch, mode);
                    return;
                }
                if (GameStart.IsRunning(GameExe()))
                    throw new InvalidOperationException("Close the game first, then try again.");
                if (!_agreed && NothingYet())
                {
                    FinishUpdate(false, mode);
                    AskWhere(needed, delegate { RunUpdate(launch, repair); });
                    return;
                }
                await DownloadAll(needed);
                DropOldUpdates(info);
                RememberInstalled(info.Tag);
                ShowVersion();
                ClearPartials(null);
                SetPatch(repair ? "Repaired " + (needed.Count == 1 ? "1 file." : needed.Count + " files.") : "Updated to " + info.Tag + ".", 100);
                FinishUpdate(launch, mode);
            }
            catch (OperationCanceledException)
            {
                _busy = false;
                SetPlayBusy(false);
                SetBusy(false);
            }
            catch (Exception ex)
            {
                if (NoRelease(ex) && File.Exists(GameExe()) && File.Exists(PackPath()))
                {
                    SetPatch("Up to date.", 100);
                    ShowVersion();
                    FinishUpdate(launch, mode);
                    return;
                }
                Fail(Friendly(ex));
            }
        }

        void FinishUpdate(bool launch, string mode)
        {
            _busy = false;
            SetPlayBusy(false);
            SetBusy(false);
            if (launch)
                Launch(mode);
        }

        void Launch(string mode)
        {
            EnsureExe();
            var exe = GameExe();
            if (!File.Exists(exe))
            {
                Fail("game/" + PlayChannel() + "/Toontown.exe was not found, and this release does not hold one.");
                return;
            }
            if (!File.Exists(PackPath()))
            {
                Fail("game/Toontown.pck was not found.");
                return;
            }
            var arguments = "";
            if (mode == "host")
                arguments = "-- --host " + _config.Port;
            else if (mode == "join")
                arguments = "-- --join " + QuoteArg(_config.Address) + " " + _config.Port;
            try { DisplayFile.Write(_config); }
            catch (Exception) { }
            if (!GameStart.Open(exe, arguments, ChannelDir()))
            {
                _busy = false;
                SetPlayBusy(false);
                SetBusy(false);
                SetPatch("The game did not start.", 0);
                return;
            }
            SetPatch("The game is open.", 100);
            BeginHandOff();
        }

        void BeginHandOff()
        {
            _handOffTries = 0;
            _seenAt = 0;
            if (_handOff == null)
            {
                _handOff = new System.Windows.Forms.Timer();
                _handOff.Interval = 200;
                _handOff.Tick += delegate { OnHandOff(); };
            }
            _handOff.Start();
        }

        void OnHandOff()
        {
            _handOffTries++;
            var hwnd = GameStart.FindGameWindow();
            if (hwnd != IntPtr.Zero)
            {
                if (_seenAt == 0)
                    _seenAt = _handOffTries;
                if (_handOffTries - _seenAt < 5)
                    return;
                GameStart.HandToGame(hwnd);
                _handOff.Stop();
                Music.Stop();
                if (_config.AfterStart == "close")
                    Close();
                else
                    StepAside(GameStart.WindowProcessId(hwnd), _config.AfterStart != "minimize");
                return;
            }
            if (_handOffTries >= 75)
                _handOff.Stop();
        }

        void Fail(string message)
        {
            _busy = false;
            SetPlayBusy(false);
            SetBusy(false);
            if (File.Exists(GameExe()) && File.Exists(PackPath()))
            {
                _playLocal = true;
                SetPatch(message + " Play again to launch this copy.", 100);
                return;
            }
            SetPatch(message, 0);
        }

        static bool NoRelease(Exception ex)
        {
            var invalid = ex as InvalidOperationException;
            return invalid != null && invalid.Message == "GitHub has no release yet.";
        }

        static string Friendly(Exception ex)
        {
            var web = ex as HttpRequestException;
            if (web != null)
                return "Could not reach GitHub.";
            if (ex is WebException)
                return "Could not reach GitHub.";
            if (ex.Message != null && ex.Message.Length > 0)
                return ex.Message;
            return "The download did not finish.";
        }

        bool FieldsOk(string mode)
        {
            var port = Port();
            if (port < 1 || port > 65535)
            {
                SetPatch("Type a port from 1 to 65535.", 0);
                return false;
            }
            if (mode == "join" && Address().Length == 0)
            {
                SetPatch("Type the host computer's address.", 0);
                return false;
            }
            return true;
        }

        void SaveFields()
        {
            _config.Address = Address();
            _config.Port = Port();
            try { _config.Save(_configPath); }
            catch (Exception) { }
        }

        string Address()
        {
            return _addressBox.Box.Text.Trim();
        }

        int Port()
        {
            int port;
            if (!int.TryParse(_portBox.Box.Text.Trim(), out port))
                return 0;
            return port;
        }

        void SetBusy(bool busy)
        {
            foreach (var button in _lock)
                button.Enabled = !busy;
        }

        void ChooseChannel(string channel)
        {
            _branchChoice = ReleaseClient.Channel(channel);
            ApplyChannelChoice();
        }

        void RememberInstalled(string tag)
        {
            var had = _config.TagFor(PlayChannel());
            if (had.Length > 0 && had != tag)
                _config.SetCameFrom(PlayChannel(), had);
            _config.SetTag(PlayChannel(), tag ?? "");
            try { _config.Save(_configPath); }
            catch (Exception) { }
        }

        void ChooseWindow(string mode)
        {
            _windowMode = mode;
            ApplyWindowChoice();
            ShowResolution();
        }

        void ApplyWindowChoice()
        {
            PaintTab(_winWindowed, _windowMode == "windowed");
            PaintTab(_winBorder, _windowMode == "borderless");
            PaintTab(_winFull, _windowMode == "fullscreen");
        }

        void StepResolution(int delta)
        {
            if (_resolutions == null || _resolutions.Count == 0)
                return;
            _resIndex = _resIndex + delta;
            if (_resIndex < 0)
                _resIndex = _resolutions.Count - 1;
            else if (_resIndex >= _resolutions.Count)
                _resIndex = 0;
            ShowResolution();
        }

        void ShowResolution()
        {
            var size = Size.Empty;
            if (_resolutions != null && _resIndex >= 0 && _resIndex < _resolutions.Count)
                size = _resolutions[_resIndex];
            if (size.Width < 640 || size.Height < 480)
                _resValue.Text = _windowMode == "windowed" ? "Current window" : "This screen";
            else
                _resValue.Text = size.Width + " x " + size.Height;
        }

        List<Size> BuildResolutions()
        {
            var list = new List<Size>();
            list.Add(Size.Empty);
            var screen = ScreenSize();
            var widths = new[] { 640, 800, 1024, 1280, 1280, 1366, 1440, 1600, 1680, 1920, 1920, 2560, 2560, 3440, 3840 };
            var heights = new[] { 480, 600, 768, 720, 800, 768, 900, 900, 1050, 1080, 1200, 1080, 1440, 1440, 2160 };
            for (var i = 0; i < widths.Length; i++)
            {
                if (widths[i] <= screen.Width && heights[i] <= screen.Height)
                    list.Add(new Size(widths[i], heights[i]));
            }
            if (screen.Width >= 640 && screen.Height >= 480 && !HasSize(list, screen))
                list.Add(screen);
            var saved = new Size(_config.Width, _config.Height);
            if (saved.Width >= 640 && saved.Height >= 480 && !HasSize(list, saved))
                list.Add(saved);
            return list;
        }

        static bool HasSize(List<Size> list, Size size)
        {
            foreach (var item in list)
            {
                if (item.Width == size.Width && item.Height == size.Height)
                    return true;
            }
            return false;
        }

        Size ScreenSize()
        {
            var screen = IsHandleCreated ? Screen.FromControl(this) : Screen.PrimaryScreen;
            if (screen == null)
                return new Size(1920, 1080);
            return screen.Bounds.Size;
        }

        void SaveSettings()
        {
            _portBox.Box.Text = _settingsPort.Box.Text.Trim();
            if (Port() < 1 || Port() > 65535)
            {
                _settingsNote.Text = "Type a port from 1 to 65535.";
                return;
            }
            var size = Size.Empty;
            if (_resolutions != null && _resIndex >= 0 && _resIndex < _resolutions.Count)
                size = _resolutions[_resIndex];
            _config.WindowMode = _windowMode;
            _config.AfterStart = _afterChoice;
            _config.Width = size.Width < 640 || size.Height < 480 ? 0 : size.Width;
            _config.Height = size.Width < 640 || size.Height < 480 ? 0 : size.Height;
            var nextChannel = ReleaseClient.Channel(_branchChoice);
            var channelChanged = !string.Equals(nextChannel, PlayChannel(), StringComparison.OrdinalIgnoreCase);
            _config.Branch = nextChannel;
            SaveFields();
            if (channelChanged)
                ForgetRemote();
            try
            {
                DisplayFile.Write(_config);
            }
            catch (Exception)
            {
                _settingsNote.Text = "The window settings could not be saved.";
                return;
            }
            HideOverlays();
            if (channelChanged)
            {
                _playLocal = false;
                PaintScene();
            }
            ShowVersion();
            if (channelChanged && !_busy)
                BeginCheckVersion();
        }

        void ForgetRemote()
        {
            _remoteTag = "";
            _remoteName = "";
            _remotePage = "";
            _remoteNotes = "";
            _history = new List<ReleaseNote>();
            _waiting = null;
            _newerMain = "";
        }

        void Remember(ReleaseInfo info)
        {
            if (info == null)
                return;
            _remoteTag = info.Tag;
            _remoteName = info.Name;
            _remotePage = info.Page;
            _remoteNotes = info.Body;
            _history = info.History;
            _newerMain = info.NewerMain;
        }

        void OpenReleasePage()
        {
            if (!string.IsNullOrEmpty(_remotePage))
                OpenPage(_remotePage);
            else
                OpenPage("https://github.com/CakeGamingOfficial/Toontown-Reimagined/releases");
        }

        static void OpenPage(string url)
        {
            Process.Start(url);
        }

        string ChannelDir()
        {
            var dir = Path.Combine(_baseDir, "game", PlayChannel());
            if (!Directory.Exists(dir))
                Directory.CreateDirectory(dir);
            return dir;
        }

        string GameExe()
        {
            return Path.Combine(ChannelDir(), "Toontown.exe");
        }

        string PackPath()
        {
            return Path.Combine(ChannelDir(), "Toontown.pck");
        }

        void PlaceLegacyGame()
        {
            var root = Path.Combine(_baseDir, "game");
            var legacyPack = Path.Combine(root, "Toontown.pck");
            var legacyExe = Path.Combine(root, "Toontown.exe");
            if (!File.Exists(legacyPack) && !File.Exists(legacyExe))
                return;
            var channel = ReleaseClient.Channel(_config.InstalledBranch);
            if (string.IsNullOrEmpty(_config.TagFor(channel)) && !string.IsNullOrEmpty(_config.Release))
                _config.SetTag(channel, _config.Release);
            var destDir = Path.Combine(root, channel);
            if (!Directory.Exists(destDir))
                Directory.CreateDirectory(destDir);
            var moved = MoveIfAbsent(legacyExe, Path.Combine(destDir, "Toontown.exe"));
            if (Directory.Exists(root))
            {
                foreach (var pack in Directory.GetFiles(root, "*.pck"))
                {
                    if (MoveIfAbsent(pack, Path.Combine(destDir, Path.GetFileName(pack))))
                        moved = true;
                }
            }
            if (moved)
            {
                try { _config.Save(_configPath); }
                catch (Exception) { }
            }
        }

        void EnsureExe()
        {
            var dest = Path.Combine(ChannelDir(), "Toontown.exe");
            if (File.Exists(dest))
                return;
            var root = Path.Combine(_baseDir, "game");
            var sources = new[]
            {
                Path.Combine(root, "Toontown.exe"),
                Path.Combine(root, "main", "Toontown.exe"),
                Path.Combine(root, "experimental", "Toontown.exe")
            };
            foreach (var source in sources)
            {
                if (!File.Exists(source) || string.Equals(source, dest, StringComparison.OrdinalIgnoreCase))
                    continue;
                File.Copy(source, dest);
                return;
            }
        }

        static bool MoveIfAbsent(string source, string dest)
        {
            if (!File.Exists(source) || File.Exists(dest))
                return false;
            File.Move(source, dest);
            return true;
        }

        async System.Threading.Tasks.Task<System.Collections.Generic.List<ReleasePack>> PacksToDownload(ReleaseInfo info, bool all)
        {
            var needed = new System.Collections.Generic.List<ReleasePack>();
            // Progress messages can land after the check ends. This drops those.
            var checking = true;
            var saved = _config.TagFor(PlayChannel());
            var sameRelease = saved.Length > 0 && saved == info.Tag;
            foreach (var pack in info.Packs)
            {
                var dest = Path.Combine(ChannelDir(), pack.Name);
                if (sameRelease && !all && File.Exists(dest))
                    continue;
                // A new release often holds a pack that did not change. Keep that one.
                var label = pack.Name + " (" + (info.Packs.IndexOf(pack) + 1) + " of " + info.Packs.Count + ")";
                var progress = new Progress<int>(delegate (int pct)
                {
                    if (!checking)
                        return;
                    SetPatch("Checking " + label + "...", pct);
                });
                if (!await PackFile.KnownAsync(dest, pack, all, progress, _cancel.Token))
                    needed.Add(pack);
            }
            // Toontown.exe is checked even when the release is already installed. An
            // older launcher took the packs and left the old one behind.
            if (info.Game != null)
            {
                var dest = Path.Combine(ChannelDir(), info.Game.Name);
                var current = File.Exists(dest);
                if (current && info.Game.Sha256.Length > 0)
                    current = await PackFile.MatchesAsync(dest, info.Game, null, _cancel.Token);
                else if (current)
                    current = sameRelease;
                if (!current)
                    needed.Add(info.Game);
            }
            checking = false;
            return needed;
        }

        // A small update that this release does not use only takes up room.
        void DropOldUpdates(ReleaseInfo info)
        {
            foreach (var path in Directory.GetFiles(ChannelDir(), "update_*.pck"))
            {
                var name = Path.GetFileName(path);
                if (ReleaseClient.UpdateName.IsMatch(name) && !info.Packs.Exists(delegate (ReleasePack pack) { return string.Equals(pack.Name, name, StringComparison.OrdinalIgnoreCase); }))
                    SelfUpdate.Remove(path);
            }
        }

        bool HasPartials()
        {
            return Directory.GetFiles(ChannelDir(), "*.partial").Length > 0;
        }

        // Throws out half-finished files, except the ones this release still needs.
        void ClearPartials(ICollection<string> keep)
        {
            foreach (var partial in Directory.GetFiles(ChannelDir(), "*.partial"))
                if (keep == null || !keep.Contains(partial))
                    SelfUpdate.Remove(partial);
        }

        async System.Threading.Tasks.Task DownloadAll(List<ReleasePack> needed)
        {
            var dir = ChannelDir();
            var keep = new List<string>();
            _meter = new DownloadMeter();
            long have = 0;
            foreach (var pack in needed)
            {
                var partial = Downloader.PartialFor(Path.Combine(dir, pack.Name), pack);
                keep.Add(partial);
                _meter.Total += Math.Max(0, pack.Size);
                if (File.Exists(partial))
                    have += new FileInfo(partial).Length;
            }
            ClearPartials(keep);
            CheckRoom(dir, _meter.Total - have);
            try
            {
                for (var i = 0; i < needed.Count; i++)
                {
                    var pack = needed[i];
                    var dest = Path.Combine(dir, pack.Name);
                    _meterLabel = needed.Count == 1 ? "Downloading: " : "Downloading file " + (i + 1) + " of " + needed.Count + ": ";
                    await Downloader.GetAsync(pack, keep[i], _meter, delegate (string words) { _meterLabel = null; SetPatch(words, _meter.Percent); }, _cancel.Token);
                    _meterLabel = null;
                    if (pack.Sha256.Length > 0)
                    {
                        SetPatch("Checking " + pack.Name + "...", _meter.Percent);
                        if (!await PackFile.MatchesAsync(keep[i], pack, null, _cancel.Token))
                        {
                            SelfUpdate.Remove(keep[i]);
                            throw new InvalidOperationException("The download of " + pack.Name + " was damaged. Try again.");
                        }
                    }
                    PackFile.Replace(keep[i], dest);
                    if (pack.Sha256.Length > 0)
                        PackFile.WriteSeen(dest, pack);
                    _meter.Finished += Math.Max(0, pack.Size);
                    _meter.Current = 0;
                }
            }
            finally
            {
                _meter = null;
                _meterLabel = null;
            }
        }

        static void CheckRoom(string dir, long needed)
        {
            long free;
            try { free = new DriveInfo(Path.GetPathRoot(dir)).AvailableFreeSpace; }
            catch (Exception) { return; }
            // A little is left over for the computer itself.
            var missing = needed + 200000000L - free;
            if (missing > 0)
                throw new InvalidOperationException("This drive is too full. Free up " + DownloadMeter.Size(missing) + " more, then try again.");
        }

        // Runs twice a second: the download line, and the server lamp on the Join tab.
        void OnHalfSecond()
        {
            if (!Visible)
                return;
            LookForNews();
            if (_meter != null && _meterLabel != null)
                SetPatch(_meterLabel + _meter.Words(), _meter.Percent);
            if (WindowState == FormWindowState.Minimized)
                return;
            if (_servers.Visible)
            {
                if ((DateTime.Now - _askedAt).TotalSeconds > 15)
                    AskAll();
                return;
            }
            if (_mode != "join")
                return;
            var now = Address() + " " + Port();
            _lamp.Visible = Address().Length > 0;
            // Waits until the typing stops.
            var still = now == _typed;
            _typed = now;
            if (!still || Address().Length == 0 || (now == _askedFor && (DateTime.Now - _askedAt).TotalSeconds < 15))
                return;
            if (now != _askedFor)
                _lamp.Checking();
            _askedFor = now;
            _askedAt = DateTime.Now;
            AskOne(_lamp, Address(), Port(), delegate { return _askedFor == now; });
        }

        async void AskOne(Lamp lamp, string address, int port, Func<bool> wanted)
        {
            var answer = await ServerCheck.AskAsync(address, port);
            if (!IsDisposed && wanted())
                lamp.Show(answer);
        }

        Overlay BuildServers()
        {
            var card = MakeOverlay();
            var r = ServersAt;
            var x = r.X + 28;
            _serverLamps = new Lamp[MostServers];
            _serverPicks = new ToonButton[MostServers];
            _serverDrops = new ToonButton[MostServers];
            for (var i = 0; i < MostServers; i++)
            {
                var at = i;
                var y = r.Y + 54 + i * 52;
                _serverLamps[i] = Add(card, new Lamp(false), x, y, 380, 46);
                _serverPicks[i] = Button(card, "Pick", Look.Green, 18f, x + 396, y + 2, 112, 42, delegate { PickServer(at); });
                _serverDrops[i] = Button(card, "x", Look.Red, 17f, x + 518, y + 2, 42, 42, delegate { DropServer(at); });
            }
            var left = ContentAlignment.MiddleLeft;
            var low = r.Y + 384;
            _serverNote = Words(card, "", Look.Plain(16f), Look.Brown, left, 0f, x, low - 16, 564, 24);
            var head = Look.Loud(17f);
            Words(card, "Name", head, Look.Ink, left, 0f, x, low + 14, 180, 24);
            Words(card, "Address", head, Look.Ink, left, 0f, x + 200, low + 14, 180, 24);
            Words(card, "Port", head, Look.Ink, left, 0f, x + 466, low + 14, 90, 24);
            _serverName = Add(card, new ToonField("Server name"), x, low + 40, 190, 42);
            _serverName.Box.MaxLength = 28;
            _serverAddress = Add(card, new ToonField("Server address"), x + 200, low + 40, 256, 42);
            _serverPort = Add(card, new ToonField("Server port"), x + 466, low + 40, 98, 42);
            Button(card, "Close", Color.FromArgb(150, 156, 176), 20f, r.X + r.Width / 2 - 166, r.Y + 506, 156, 52, HideOverlays);
            Button(card, "Add", Look.Green, 22f, r.X + r.Width / 2 + 10, r.Y + 506, 156, 52, AddServer);
            return card;
        }

        void ShowServers()
        {
            var known = false;
            foreach (var server in _config.Servers)
                known |= server.Address == Address() && server.Port == Port();
            _serverName.Box.Text = "";
            _serverAddress.Box.Text = known ? "" : Address();
            _serverPort.Box.Text = known || Port() == 0 ? "4343" : Port().ToString();
            FillServers();
            ShowOverlay(_servers, ServersAt, "Servers");
        }

        void FillServers()
        {
            for (var i = 0; i < MostServers; i++)
            {
                var there = i < _config.Servers.Count;
                _serverLamps[i].Visible = _serverPicks[i].Visible = _serverDrops[i].Visible = there;
                if (there)
                    _serverLamps[i].Text = _config.Servers[i].Name;
            }
            _serverNote.Text = _config.Servers.Count == 0 ? "No servers yet. Give one a name and add it here." : "";
            AskAll();
        }

        void AskAll()
        {
            _askedAt = DateTime.Now;
            for (var i = 0; i < Math.Min(MostServers, _config.Servers.Count); i++)
            {
                var at = i;
                var server = _config.Servers[i];
                if (_serverLamps[i].State.Length == 0)
                    _serverLamps[i].Checking();
                AskOne(_serverLamps[i], server.Address, server.Port, delegate { return at < _config.Servers.Count && _config.Servers[at] == server; });
            }
        }

        void PickServer(int at)
        {
            var server = _config.Servers[at];
            _addressBox.Box.Text = server.Address;
            _portBox.Box.Text = server.Port.ToString();
            _askedFor = "";
            SaveFields();
            HideOverlays();
        }

        void DropServer(int at)
        {
            _config.Servers.RemoveAt(at);
            foreach (var lamp in _serverLamps)
                lamp.Checking();
            SaveQuietly();
            FillServers();
        }

        void AddServer()
        {
            var server = new SavedServer();
            server.Name = _serverName.Box.Text.Trim();
            server.Address = _serverAddress.Box.Text.Trim();
            int port;
            if (!int.TryParse(_serverPort.Box.Text.Trim(), out port) || port < 1 || port > 65535)
            {
                _serverNote.Text = "Type a port from 1 to 65535.";
                return;
            }
            server.Port = port;
            if (server.Name.Length == 0 || server.Address.Length == 0)
            {
                _serverNote.Text = server.Name.Length == 0 ? "Give the server a name first." : "Type the server's address first.";
                return;
            }
            var at = _config.Servers.FindIndex(delegate (SavedServer known) { return string.Equals(known.Name, server.Name, StringComparison.OrdinalIgnoreCase); });
            if (at < 0 && _config.Servers.Count >= MostServers)
            {
                _serverNote.Text = "The list is full. Take one off with its red x first.";
                return;
            }
            if (at < 0)
                _config.Servers.Add(server);
            else
            {
                _config.Servers[at] = server;
                _serverLamps[at].Checking();
            }
            SaveQuietly();
            _serverName.Box.Text = "";
            _serverAddress.Box.Text = "";
            FillServers();
        }

        void SaveQuietly()
        {
            try { _config.Save(_configPath); }
            catch (Exception) { }
        }

        // A newer launcher in the release takes this one's place and starts.
        async void UpdateLauncher(ReleasePack launcher)
        {
            if (_busy || launcher == null || launcher.Sha256.Length == 0 || launcher.Size <= 0 || launcher.Sha256 == _config.LauncherSkip)
                return;
            var fresh = Application.ExecutablePath + ".new";
            _busy = true;
            SetBusy(true);
            var swapped = false;
            try
            {
                if (!await SelfUpdate.SameAsync(launcher))
                {
                    SetPatch("Getting the newest launcher...", 0);
                    _cancel = new CancellationTokenSource();
                    SelfUpdate.Remove(fresh);
                    await Downloader.GetAsync(launcher, fresh, new DownloadMeter(), delegate { }, _cancel.Token);
                    if (await PackFile.MatchesAsync(fresh, launcher, null, _cancel.Token))
                    {
                        if (SelfUpdate.IsNewer(fresh))
                            swapped = SelfUpdate.Swap(fresh);
                        else
                        {
                            _config.LauncherSkip = launcher.Sha256;
                            SaveQuietly();
                        }
                    }
                }
            }
            catch (Exception)
            {
                // The launcher that is open still works, so the player can go on.
            }
            if (IsDisposed)
                return;
            SelfUpdate.Remove(fresh);
            _busy = false;
            SetBusy(false);
            if (swapped)
            {
                try
                {
                    Process.Start(Application.ExecutablePath);
                    Close();
                    return;
                }
                catch (Exception)
                {
                    SelfUpdate.PutBack();
                }
            }
            ShowReady();
        }

        void PlayMusic()
        {
            if (_config.Music && !_musicPlaying && _game == null && WindowState != FormWindowState.Minimized)
                _musicPlaying = Music.Play(220);
        }

        void FlipMusic()
        {
            _config.Music = !_config.Music;
            _musicButton.Text = _config.Music ? "music" : "no music";
            if (!_config.Music)
            {
                Music.Stop();
                _musicPlaying = false;
            }
            PlayMusic();
            SaveQuietly();
        }

        // F9 in the game puts its pictures in this folder.
        void OpenScreenshots()
        {
            var pictures = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyPictures), "Toontown Reimagined");
            try
            {
                Directory.CreateDirectory(pictures);
                Process.Start("explorer.exe", "\"" + pictures + "\"");
            }
            catch (Exception)
            {
                SetPatch("The screenshots folder could not be opened.", 0);
            }
        }

        void ApplyAfterChoice()
        {
            PaintTab(_afterButtons[0], _afterChoice == "return");
            PaintTab(_afterButtons[1], _afterChoice == "minimize");
            PaintTab(_afterButtons[2], _afterChoice == "close");
        }

        void ChooseAfter(string choice)
        {
            _afterChoice = choice;
            ApplyAfterChoice();
        }

        // Waits until the game closes, in the taskbar or out of sight.
        void StepAside(int gameId, bool hide)
        {
            _musicPlaying = false;
            if (hide)
                Hide();
            else
                WindowState = FormWindowState.Minimized;
            try
            {
                var game = Process.GetProcessById(gameId);
                _game = game;
                game.EnableRaisingEvents = true;
                game.Exited += delegate
                {
                    if (!IsDisposed && IsHandleCreated)
                        BeginInvoke((Action)GameOver);
                };
                if (game.HasExited)
                    GameOver();
            }
            catch (Exception)
            {
                GameOver();
            }
        }

        void GameOver()
        {
            _game = null;
            if (!Visible)
            {
                Show();
                Activate();
            }
            ShowVersion();
            PlayMusic();
        }

        static string QuoteArg(string text)
        {
            if (text.IndexOf(' ') < 0 && text.IndexOf('"') < 0)
                return text;
            return "\"" + text.Replace("\"", "") + "\"";
        }

        static string[] LanLines()
        {
            var lines = new System.Collections.Generic.List<string>();
            foreach (var nic in NetworkInterface.GetAllNetworkInterfaces())
            {
                if (nic.OperationalStatus != OperationalStatus.Up)
                    continue;
                foreach (var uni in nic.GetIPProperties().UnicastAddresses)
                {
                    if (uni.Address.AddressFamily != AddressFamily.InterNetwork)
                        continue;
                    var address = uni.Address.ToString();
                    if (address == "127.0.0.1" || address.StartsWith("169.254."))
                        continue;
                    if (!lines.Contains(address))
                        lines.Add(address);
                }
            }
            return lines.ToArray();
        }

        void Choose(string mode)
        {
            if (_busy)
                return;
            _mode = mode;
            ApplyMode();
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (_cancel != null)
                _cancel.Cancel();
            if (_handOff != null)
                _handOff.Stop();
            if (_stripes != null)
                _stripes.Stop();
            if (_asking != null)
                _asking.Stop();
            Music.Stop();
            base.OnFormClosing(e);
        }

        static Image CropLogo(Image source)
        {
            if (source == null)
                return null;
            var crop = new Rectangle(28, 86, 978, 782);
            if (crop.Right > source.Width || crop.Bottom > source.Height)
                return source;
            var bitmap = new Bitmap(crop.Width, crop.Height);
            using (var graphics = Graphics.FromImage(bitmap))
            {
                graphics.DrawImage(source, new Rectangle(0, 0, crop.Width, crop.Height), crop, GraphicsUnit.Pixel);
            }
            source.Dispose();
            return bitmap;
        }
    }
}
