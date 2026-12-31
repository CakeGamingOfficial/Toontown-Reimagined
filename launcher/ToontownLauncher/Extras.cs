using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Net;
using System.Net.Http;
using System.Net.Sockets;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace ToontownLauncher
{
    // One server the player keeps on the Join tab.
    sealed class SavedServer
    {
        public string Name = "";
        public string Address = "";
        public int Port = 4343;
    }

    sealed class ServerAnswer
    {
        public bool Up;
        public int Toons = -1;

        public string Words()
        {
            if (!Up)
                return "Not answering";
            if (Toons < 0)
                return "Open";
            return Toons == 1 ? "Open - 1 Toon on" : "Open - " + Toons + " Toons on";
        }
    }

    // Asks a server if it is open. New servers say how many Toons are on over TCP.
    // Older ones, and friends who host, only answer the game's own first hello.
    static class ServerCheck
    {
        const int Patience = 2500;
        static readonly Regex Count = new Regex("\"toons\"\\s*:\\s*(\\d+)", RegexOptions.CultureInvariant);

        public static Task<ServerAnswer> AskAsync(string address, int port)
        {
            return Task.Run(delegate { return Ask(address, port); });
        }

        static ServerAnswer Ask(string address, int port)
        {
            var answer = new ServerAnswer();
            var ip = Find(address);
            if (ip == null || port < 1 || port > 65535)
                return answer;
            var said = Listen(ip, port);
            var count = Count.Match(said);
            if (count.Success && said.IndexOf("\"toontown\"", StringComparison.Ordinal) >= 0)
            {
                answer.Up = true;
                int toons;
                if (int.TryParse(count.Groups[1].Value, out toons))
                    answer.Toons = toons;
                return answer;
            }
            answer.Up = Knock(ip, port);
            return answer;
        }

        static IPAddress Find(string address)
        {
            try
            {
                IPAddress ip;
                if (IPAddress.TryParse(address, out ip))
                    return ip;
                IPAddress other = null;
                foreach (var found in Dns.GetHostAddresses(address))
                {
                    if (found.AddressFamily == AddressFamily.InterNetwork)
                        return found;
                    other = other ?? found;
                }
                return other;
            }
            catch (Exception)
            {
                return null;
            }
        }

        static string Listen(IPAddress ip, int port)
        {
            try
            {
                using (var tcp = new TcpClient(ip.AddressFamily))
                {
                    var wait = tcp.BeginConnect(ip, port, null, null);
                    if (!wait.AsyncWaitHandle.WaitOne(Patience))
                        return "";
                    tcp.EndConnect(wait);
                    tcp.ReceiveTimeout = Patience;
                    var heard = new byte[256];
                    var got = 0;
                    while (got < heard.Length)
                    {
                        var read = tcp.GetStream().Read(heard, got, heard.Length - got);
                        if (read <= 0)
                            break;
                        got += read;
                        if (Array.IndexOf(heard, (byte)'\n', 0, got) >= 0)
                            break;
                    }
                    return Encoding.UTF8.GetString(heard, 0, got);
                }
            }
            catch (Exception)
            {
                return "";
            }
        }

        // The first packet of an ENet connection. The server answers it, and then a
        // goodbye frees the seat again. No Toon ever joins.
        static bool Knock(IPAddress ip, int port)
        {
            try
            {
                using (var udp = new UdpClient(ip.AddressFamily))
                {
                    udp.Connect(ip, port);
                    udp.Client.ReceiveTimeout = 900;
                    var mark = new byte[4];
                    using (var random = RandomNumberGenerator.Create())
                        random.GetBytes(mark);
                    var hello = new List<byte>();
                    Put(hello, 0x8FFF, 2);
                    Put(hello, 1, 2);
                    hello.Add(0x82);
                    hello.Add(0xFF);
                    Put(hello, 1, 2);
                    Put(hello, 0, 2);
                    hello.Add(0xFF);
                    hello.Add(0xFF);
                    Put(hello, 1392, 4);
                    Put(hello, 65536, 4);
                    Put(hello, 3, 4);
                    Put(hello, 0, 4);
                    Put(hello, 0, 4);
                    Put(hello, 5000, 4);
                    Put(hello, 2, 4);
                    Put(hello, 2, 4);
                    hello.AddRange(mark);
                    Put(hello, 0x7FFFFFFF, 4);
                    var packet = hello.ToArray();
                    for (var tries = 0; tries < 3; tries++)
                    {
                        udp.Send(packet, packet.Length);
                        try
                        {
                            IPEndPoint from = null;
                            while (true)
                            {
                                var back = udp.Receive(ref from);
                                if (Greeted(back, mark, udp))
                                    return true;
                            }
                        }
                        catch (SocketException problem)
                        {
                            if (problem.SocketErrorCode != SocketError.TimedOut)
                                return false;
                        }
                    }
                }
            }
            catch (Exception)
            {
            }
            return false;
        }

        static bool Greeted(byte[] back, byte[] mark, UdpClient udp)
        {
            var at = back.Length > 1 && (back[0] & 0x80) != 0 ? 4 : 2;
            while (at + 4 <= back.Length)
            {
                var kind = back[at] & 0x0F;
                if (kind == 1)
                {
                    at += 8;
                    continue;
                }
                if (kind != 3 || at + 44 > back.Length)
                    return false;
                for (var i = 0; i < 4; i++)
                    if (back[at + 40 + i] != mark[i])
                        return false;
                var bye = new List<byte>();
                Put(bye, (back[at + 4] << 8 | back[at + 5]) & 0xFFF | (back[at + 7] & 3) << 12, 2);
                bye.Add(0x44);
                bye.Add(0xFF);
                Put(bye, 1, 2);
                Put(bye, 0, 4);
                udp.Send(bye.ToArray(), bye.Count);
                return true;
            }
            return false;
        }

        static void Put(List<byte> to, int value, int size)
        {
            for (var i = size - 1; i >= 0; i--)
                to.Add((byte)(value >> i * 8));
        }
    }

    // The connection failed, so it is worth another try. Anything else is not.
    sealed class NetTrouble : Exception
    {
        public NetTrouble(string message) : base(message)
        {
        }
    }

    // Counts what has come down over all the files, how fast, and how long is left.
    sealed class DownloadMeter
    {
        readonly Queue<KeyValuePair<double, long>> _recent = new Queue<KeyValuePair<double, long>>();
        readonly Stopwatch _clock = Stopwatch.StartNew();
        public long Total;
        public long Finished;
        public long Current;

        public long Done
        {
            get { return Finished + Current; }
        }

        public int Percent
        {
            get { return Total <= 0 ? 0 : (int)Math.Min(100L, Done * 100L / Total); }
        }

        // The speed over the last eight seconds, in bytes a second.
        public double Speed(double now)
        {
            _recent.Enqueue(new KeyValuePair<double, long>(now, Done));
            while (_recent.Count > 2 && now - _recent.Peek().Key > 8)
                _recent.Dequeue();
            var first = _recent.Peek();
            var took = now - first.Key;
            return took < 0.5 ? 0 : Math.Max(0, (Done - first.Value) / took);
        }

        public void Forget()
        {
            _recent.Clear();
        }

        public string Words()
        {
            var speed = Speed(_clock.Elapsed.TotalSeconds);
            var text = Amounts(Done, Total);
            if (speed <= 0)
                return text;
            text += "  -  " + Size((long)speed) + " a second";
            return text + "  -  " + Left((Total - Done) / speed);
        }

        public static string Amounts(long done, long total)
        {
            return Size(done) + " of " + Size(total);
        }

        public static string Size(long bytes)
        {
            if (bytes >= 1000000000L)
                return (bytes / 1000000000.0).ToString("0.0") + " GB";
            if (bytes >= 10000000L)
                return (bytes / 1000000.0).ToString("0") + " MB";
            return (bytes / 1000000.0).ToString("0.0") + " MB";
        }

        public static string Left(double seconds)
        {
            if (seconds < 50)
                return "less than a minute left";
            var minutes = (int)Math.Round(seconds / 60);
            if (minutes < 60)
                return minutes <= 1 ? "about 1 minute left" : "about " + minutes + " minutes left";
            var hours = minutes / 60;
            return "about " + (hours == 1 ? "1 hour" : hours + " hours") + (minutes % 60 == 0 ? "" : " " + minutes % 60 + " min") + " left";
        }
    }

    // Brings one file down. What already came is kept, so it can carry on later.
    static class Downloader
    {
        const int Tries = 6;
        const int Quiet = 30000;

        public static string PartialFor(string dest, ReleasePack pack)
        {
            return dest + "." + (pack.Sha256.Length >= 12 ? pack.Sha256.Substring(0, 12).ToLowerInvariant() : "new") + ".partial";
        }

        public static async Task GetAsync(ReleasePack pack, string partial, DownloadMeter meter, Action<string> say, CancellationToken cancel)
        {
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
            // Without a fingerprint there is no way to tell what an old piece belongs to.
            if (File.Exists(partial) && (pack.Sha256.Length == 0 || pack.Size <= 0 || new FileInfo(partial).Length > pack.Size))
                File.Delete(partial);
            var failed = 0;
            while (true)
            {
                var before = File.Exists(partial) ? new FileInfo(partial).Length : 0;
                meter.Current = before;
                if (pack.Size > 0 && before == pack.Size)
                    return;
                NetTrouble trouble = null;
                try
                {
                    await Take(pack, partial, before, meter, cancel);
                    if (pack.Size <= 0 || new FileInfo(partial).Length == pack.Size)
                        return;
                    trouble = new NetTrouble("The download did not finish.");
                }
                catch (NetTrouble problem)
                {
                    trouble = problem;
                }
                var after = File.Exists(partial) ? new FileInfo(partial).Length : 0;
                failed = after > before ? 1 : failed + 1;
                if (failed >= Tries)
                    throw new InvalidOperationException(trouble.Message + " What came so far is kept, so it carries on next time.");
                meter.Forget();
                say("The connection dropped. Trying again...");
                await Task.Delay(Math.Min(15000, 1000 << failed), cancel);
            }
        }

        static async Task Take(ReleasePack pack, string partial, long from, DownloadMeter meter, CancellationToken cancel)
        {
            using (var http = new HttpClient())
            {
                http.Timeout = TimeSpan.FromSeconds(40);
                var request = new HttpRequestMessage(HttpMethod.Get, pack.Url);
                request.Headers.TryAddWithoutValidation("User-Agent", "ToontownLauncher");
                request.Headers.TryAddWithoutValidation("Accept", "application/octet-stream");
                if (from > 0)
                    request.Headers.Range = new System.Net.Http.Headers.RangeHeaderValue(from, null);
                HttpResponseMessage response;
                try
                {
                    response = await http.SendAsync(request, HttpCompletionOption.ResponseHeadersRead, cancel);
                }
                catch (HttpRequestException)
                {
                    throw new NetTrouble("Could not reach GitHub.");
                }
                catch (OperationCanceledException)
                {
                    if (cancel.IsCancellationRequested)
                        throw;
                    throw new NetTrouble("GitHub did not answer.");
                }
                using (response)
                {
                    var code = (int)response.StatusCode;
                    if (code == 416)
                    {
                        File.Delete(partial);
                        throw new NetTrouble("The download has to start over.");
                    }
                    if (code >= 500 || code == 429)
                        throw new NetTrouble("GitHub returned an error (" + code + ").");
                    if (!response.IsSuccessStatusCode)
                        throw new InvalidOperationException("GitHub returned an error (" + code + ") for " + pack.Name + ".");
                    // Some networks ignore the request to carry on and send it all.
                    var range = response.Content.Headers.ContentRange;
                    var carries = code == 206 && range != null && range.From == from;
                    if (code == 206 && !carries)
                    {
                        File.Delete(partial);
                        throw new NetTrouble("The download has to start over.");
                    }
                    using (var output = new FileStream(partial, carries ? FileMode.Append : FileMode.Create, FileAccess.Write, FileShare.Read))
                    {
                        meter.Current = output.Position;
                        Stream input;
                        try { input = await response.Content.ReadAsStreamAsync(); }
                        catch (Exception problem) { throw Lost(problem); }
                        using (input)
                        {
                            var buffer = new byte[1024 * 128];
                            while (true)
                            {
                                cancel.ThrowIfCancellationRequested();
                                int read;
                                try
                                {
                                    var reading = input.ReadAsync(buffer, 0, buffer.Length, cancel);
                                    if (await Task.WhenAny(reading, Task.Delay(Quiet, cancel)) != reading)
                                    {
                                        // Looked at later, so a late failure is not left unseen.
                                        var ignored = reading.ContinueWith(delegate (Task<int> late) { return late.Exception; });
                                        cancel.ThrowIfCancellationRequested();
                                        throw new NetTrouble("The download stopped moving.");
                                    }
                                    read = await reading;
                                }
                                catch (NetTrouble) { throw; }
                                catch (OperationCanceledException) { throw; }
                                catch (Exception problem) { throw Lost(problem); }
                                if (read <= 0)
                                    return;
                                await output.WriteAsync(buffer, 0, read);
                                meter.Current += read;
                            }
                        }
                    }
                }
            }
        }

        static NetTrouble Lost(Exception problem)
        {
            return new NetTrouble("The connection was lost.");
        }
    }

    // Swaps this program for the newer one in the release.
    static class SelfUpdate
    {
        static string Here
        {
            get { return Application.ExecutablePath; }
        }

        // The program this one replaced. Windows would not let go of it until now.
        public static void Sweep()
        {
            Remove(Here + ".old");
        }

        public static bool IsNewer(string file)
        {
            try
            {
                return AssemblyName.GetAssemblyName(file).Version > Assembly.GetExecutingAssembly().GetName().Version
                    && AssemblyName.GetAssemblyName(file).Name == Assembly.GetExecutingAssembly().GetName().Name;
            }
            catch (Exception)
            {
                return false;
            }
        }

        public static Task<bool> SameAsync(ReleasePack launcher)
        {
            return PackFile.MatchesAsync(Here, launcher, null, CancellationToken.None);
        }

        // True when the new program is in place and only has to be started.
        public static bool Swap(string fresh)
        {
            var old = Here + ".old";
            try
            {
                Remove(old);
                File.Move(Here, old);
            }
            catch (Exception)
            {
                return false;
            }
            try
            {
                File.Move(fresh, Here);
                return true;
            }
            catch (Exception)
            {
                try { File.Move(old, Here); }
                catch (Exception) { }
                return false;
            }
        }

        // Antivirus can take the new program away before it starts. The old one goes back.
        public static void PutBack()
        {
            var old = Here + ".old";
            try
            {
                if (!File.Exists(Here) && File.Exists(old))
                    File.Move(old, Here);
            }
            catch (Exception)
            {
            }
        }

        public static void Remove(string file)
        {
            try
            {
                if (File.Exists(file))
                    File.Delete(file);
            }
            catch (Exception)
            {
            }
        }
    }

    // The Toontown theme, played quietly over and over.
    static class Music
    {
        const string Name = "toontownlaunchertheme";
        static bool _open;

        [DllImport("winmm.dll", CharSet = CharSet.Unicode)]
        static extern int mciSendString(string command, StringBuilder answer, int size, IntPtr window);

        static bool Tell(string command)
        {
            return mciSendString(command, null, 0, IntPtr.Zero) == 0;
        }

        public static bool Play(int volume)
        {
            try
            {
                if (!_open)
                {
                    var file = Path.Combine(Path.GetTempPath(), "ToontownLauncher-theme.mp3");
                    using (var tune = Assembly.GetExecutingAssembly().GetManifestResourceStream("theme.mp3"))
                    {
                        if (tune == null)
                            return false;
                        if (!File.Exists(file) || new FileInfo(file).Length != tune.Length)
                            using (var output = File.Create(file))
                                tune.CopyTo(output);
                    }
                    _open = Tell("open \"" + file + "\" type mpegvideo alias " + Name);
                }
                if (!_open)
                    return false;
                Tell("setaudio " + Name + " volume to " + volume);
                return Tell("play " + Name + " repeat");
            }
            catch (Exception)
            {
                return false;
            }
        }

        public static void Stop()
        {
            if (!_open)
                return;
            Tell("close " + Name);
            _open = false;
        }

        public static string State()
        {
            var answer = new StringBuilder(64);
            return mciSendString("status " + Name + " mode", answer, 64, IntPtr.Zero) == 0 ? answer.ToString() : "closed";
        }
    }

    // A little lamp with words beside it: green for open, red for no answer.
    sealed class Lamp : Painted
    {
        readonly Font _loud;
        readonly Font _plain;
        readonly bool _onWood;
        string _state = "";
        string _words = "";

        public Lamp(bool onWood)
        {
            _onWood = onWood;
            _loud = Look.Loud(18f);
            _plain = Look.Plain(15f);
            AccessibleRole = AccessibleRole.StaticText;
        }

        public string State
        {
            get { return _state; }
        }

        public string Said
        {
            get { return _words; }
        }

        public void Checking()
        {
            _state = "";
            _words = "Checking...";
            Invalidate();
        }

        public void Show(ServerAnswer answer)
        {
            _state = answer.Up ? "up" : "down";
            _words = answer.Words();
            AccessibleName = Text + " " + _words;
            Invalidate();
        }

        protected override void Draw(Graphics g)
        {
            var color = _state == "up" ? Color.FromArgb(70, 214, 66) : _state == "down" ? Look.Red : Color.FromArgb(170, 172, 186);
            var y = H / 2f;
            using (var glow = new SolidBrush(Color.FromArgb(70, color)))
                g.FillEllipse(glow, 1, y - 13, 26, 26);
            using (var path = new GraphicsPath())
            {
                path.AddEllipse(5, y - 9, 18, 18);
                using (var fill = new LinearGradientBrush(new RectangleF(4, y - 10, 20, 20), Look.Mix(color, Color.White, 0.35f), Look.Mix(color, Look.Ink, 0.12f), 90f))
                    g.FillPath(fill, path);
                using (var pen = new Pen(Look.Ink, 2.6f))
                    g.DrawPath(pen, path);
            }
            using (var shine = new SolidBrush(Color.FromArgb(190, 255, 255, 255)))
                g.FillEllipse(shine, 9, y - 6, 6, 4);
            var ink = _onWood ? Color.White : Look.Ink;
            var soft = _onWood ? Color.FromArgb(255, 236, 170) : Look.Brown;
            var line = _onWood ? 1.6f : 0f;
            var left = ContentAlignment.MiddleLeft;
            if (Text.Length == 0)
            {
                Look.Words(g, _words, _plain, ink, new RectangleF(34, 0, W - 36, H), left, line);
                return;
            }
            Look.Words(g, Text, _loud, ink, new RectangleF(34, y - 21, W - 36, 23), left, line);
            Look.Words(g, _words, _plain, soft, new RectangleF(34, y + 1, W - 36, 19), left, line);
        }
    }
}
