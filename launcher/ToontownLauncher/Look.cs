using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows.Forms;

namespace ToontownLauncher
{
    // The launcher's paint box. Everything is drawn as if the window were 1024 by 760,
    // then made larger or smaller by Scale to suit the screen.
    static class Look
    {
        public static readonly Color Ink = Color.FromArgb(28, 18, 40);
        public static readonly Color Cream = Color.FromArgb(255, 248, 222);
        public static readonly Color Brown = Color.FromArgb(96, 66, 40);
        public static readonly Color Yellow = Color.FromArgb(255, 206, 40);
        public static readonly Color Green = Color.FromArgb(66, 200, 62);
        public static readonly Color Blue = Color.FromArgb(44, 146, 246);
        public static readonly Color Red = Color.FromArgb(236, 62, 72);
        public static readonly Color Paper = Color.FromArgb(250, 236, 198);

        public static float Scale = 1f;
        static readonly List<GCHandle> _pins = new List<GCHandle>();
        static readonly List<PrivateFontCollection> _collections = new List<PrivateFontCollection>();
        static FontFamily _loud;
        static FontFamily _plain;
        static Graphics _ruler;

        public static int U(float value)
        {
            return (int)Math.Round(value * Scale);
        }

        public static void Place(Control control, float x, float y, float width, float height)
        {
            control.SetBounds(U(x), U(y), U(x + width) - U(x), U(y + height) - U(y));
        }

        // The map's lettering, for names and big buttons.
        public static Font Loud(float size)
        {
            if (_loud == null)
                _loud = Family("LilitaOne.ttf");
            return Make(_loud, size);
        }

        // The game's lettering, for everything else.
        public static Font Plain(float size)
        {
            if (_plain == null)
                _plain = Family("ImpressBT.ttf");
            return Make(_plain, size);
        }

        static Font Make(FontFamily family, float size)
        {
            var style = family.IsStyleAvailable(FontStyle.Regular) ? FontStyle.Regular : FontStyle.Bold;
            return new Font(family, size, style, GraphicsUnit.Pixel);
        }

        static FontFamily Family(string name)
        {
            var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(name);
            if (stream == null)
                return FontFamily.GenericSansSerif;
            byte[] bytes;
            using (stream)
            using (var copy = new MemoryStream())
            {
                stream.CopyTo(copy);
                bytes = copy.ToArray();
            }
            var pin = GCHandle.Alloc(bytes, GCHandleType.Pinned);
            var fonts = new PrivateFontCollection();
            fonts.AddMemoryFont(pin.AddrOfPinnedObject(), bytes.Length);
            _pins.Add(pin);
            _collections.Add(fonts);
            return fonts.Families.Length == 0 ? FontFamily.GenericSansSerif : fonts.Families[0];
        }

        public static Image Picture(string name)
        {
            var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(name);
            if (stream == null)
                return null;
            using (stream)
            using (var image = Image.FromStream(stream))
                return new Bitmap(image);
        }

        public static void Smooth(Graphics g)
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.TextRenderingHint = TextRenderingHint.AntiAlias;
        }

        public static GraphicsPath Round(RectangleF r, float radius)
        {
            var path = new GraphicsPath();
            var d = Math.Min(radius * 2f, Math.Min(r.Width, r.Height));
            if (d < 1f)
            {
                path.AddRectangle(r);
                return path;
            }
            path.AddArc(r.Left, r.Top, d, d, 180, 90);
            path.AddArc(r.Right - d, r.Top, d, d, 270, 90);
            path.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
            path.AddArc(r.Left, r.Bottom - d, d, d, 90, 90);
            path.CloseFigure();
            return path;
        }

        public static Color Mix(Color a, Color b, float t)
        {
            return Color.FromArgb((int)(a.R + (b.R - a.R) * t), (int)(a.G + (b.G - a.G) * t), (int)(a.B + (b.B - a.B) * t));
        }

        public static void Shape(Graphics g, RectangleF r, float radius, Color top, Color bottom, float line)
        {
            using (var path = Round(r, radius))
            using (var brush = new LinearGradientBrush(new RectangleF(r.X, r.Y - 1, r.Width, r.Height + 2), top, bottom, 90f))
            using (var pen = new Pen(Ink, line))
            {
                pen.LineJoin = LineJoin.Round;
                g.FillPath(brush, path);
                if (line > 0f)
                    g.DrawPath(pen, path);
            }
        }

        public static float Width(string text, Font font)
        {
            if (_ruler == null)
            {
                _ruler = Graphics.FromImage(new Bitmap(4, 4));
                _ruler.TextRenderingHint = TextRenderingHint.AntiAlias;
            }
            using (var format = new StringFormat(StringFormat.GenericTypographic))
            {
                format.FormatFlags |= StringFormatFlags.MeasureTrailingSpaces | StringFormatFlags.NoWrap;
                return _ruler.MeasureString(text, font, 100000, format).Width;
            }
        }

        // Breaks text at spaces so that no line is wider than the space for it.
        public static List<string> Wrap(string text, Font font, float width)
        {
            var lines = new List<string>();
            foreach (var row in Clean(text).Split('\n'))
            {
                var line = "";
                foreach (var word in row.Split(' '))
                {
                    var next = line.Length == 0 ? word : line + " " + word;
                    if (line.Length > 0 && Width(next, font) > width)
                    {
                        lines.Add(line);
                        next = word;
                    }
                    while (next.Length > 1 && Width(next, font) > width)
                    {
                        var cut = next.Length - 1;
                        while (cut > 1 && Width(next.Substring(0, cut), font) > width)
                            cut--;
                        lines.Add(next.Substring(0, cut));
                        next = next.Substring(cut);
                    }
                    line = next;
                }
                lines.Add(line);
            }
            return lines;
        }

        // The game's lettering has no curly quotes, long dashes or emoji.
        public static string Clean(string text)
        {
            var clean = new StringBuilder();
            foreach (var c in (text ?? "").Replace("\r", ""))
            {
                if (c == '\u2018' || c == '\u2019')
                    clean.Append('\'');
                else if (c == '\u201c' || c == '\u201d')
                    clean.Append('"');
                else if (c == '\u2013' || c == '\u2014')
                    clean.Append('-');
                else if (c == '\u2026')
                    clean.Append("...");
                else if (c == '\u2192')
                    clean.Append("to");
                else if (c == '\t' || c == '\u00a0')
                    clean.Append(' ');
                else if (c == '\n' || (c >= ' ' && c < '\u0100'))
                    clean.Append(c);
            }
            return clean.ToString();
        }

        // Words with an ink edge round them when line is more than 0.
        public static void Words(Graphics g, string text, Font font, Color color, RectangleF r, ContentAlignment align, float line)
        {
            var rows = Wrap(text, font, r.Width);
            var step = font.Size * 1.2f;
            var most = Math.Max(1, (int)((r.Height + step * 0.25f) / step));
            if (rows.Count > most)
            {
                rows = rows.GetRange(0, most);
                var last = rows[most - 1];
                while (last.Length > 1 && Width(last + "...", font) > r.Width)
                    last = last.Substring(0, last.Length - 1);
                rows[most - 1] = last.TrimEnd() + "...";
            }
            var top = align == ContentAlignment.TopLeft || align == ContentAlignment.TopCenter;
            var y = top ? r.Y : r.Y + (r.Height - rows.Count * step) / 2f;
            foreach (var row in rows)
            {
                var x = r.X;
                if (align == ContentAlignment.MiddleCenter || align == ContentAlignment.TopCenter)
                    x = r.X + (r.Width - Width(row, font)) / 2f;
                else if (align == ContentAlignment.MiddleRight)
                    x = r.Right - Width(row, font);
                Row(g, row, font, color, x, y, line);
                y += step;
            }
        }

        public static void Row(Graphics g, string text, Font font, Color color, float x, float y, float line)
        {
            if (string.IsNullOrEmpty(text))
                return;
            using (var format = new StringFormat(StringFormat.GenericTypographic))
            using (var brush = new SolidBrush(color))
            {
                format.FormatFlags |= StringFormatFlags.MeasureTrailingSpaces | StringFormatFlags.NoWrap;
                if (line <= 0f)
                {
                    g.DrawString(text, font, brush, x, y, format);
                    return;
                }
                using (var path = new GraphicsPath())
                using (var pen = new Pen(Ink, line * 2f))
                {
                    path.AddString(text, font.FontFamily, (int)font.Style, font.Size, new PointF(x, y), format);
                    pen.LineJoin = LineJoin.Round;
                    g.TranslateTransform(0f, line * 0.6f);
                    g.DrawPath(pen, path);
                    g.TranslateTransform(0f, -line * 0.6f);
                    g.DrawPath(pen, path);
                    g.FillPath(brush, path);
                }
            }
        }

        // A sheet of parchment with a roll at the top and the bottom.
        public static void Scroll(Graphics g, RectangleF r)
        {
            Shadow(g, r, 14f);
            var sheet = new RectangleF(r.X + 10, r.Y + 12, r.Width - 20, r.Height - 24);
            Shape(g, sheet, 2f, Color.FromArgb(255, 245, 214), Paper, 3.5f);
            using (var edge = new LinearGradientBrush(new RectangleF(sheet.X, sheet.Y, sheet.Width, 10), Color.Black, Color.Black, 0f))
            {
                var blend = new ColorBlend();
                blend.Colors = new[] { Color.FromArgb(70, 176, 124, 60), Color.FromArgb(0, 176, 124, 60), Color.FromArgb(0, 176, 124, 60), Color.FromArgb(70, 176, 124, 60) };
                blend.Positions = new[] { 0f, 0.09f, 0.91f, 1f };
                edge.InterpolationColors = blend;
                g.FillRectangle(edge, sheet.X + 2, sheet.Y, sheet.Width - 4, sheet.Height);
            }
            for (var i = 0; i < 2; i++)
            {
                var y = i == 0 ? r.Y : r.Bottom - 28;
                using (var under = new LinearGradientBrush(new RectangleF(0, y + (i == 0 ? 26 : -11), 10, 13), Color.FromArgb(i == 0 ? 90 : 0, 120, 78, 34), Color.FromArgb(i == 0 ? 0 : 90, 120, 78, 34), 90f))
                    g.FillRectangle(under, sheet.X + 2, y + (i == 0 ? 27 : -10), sheet.Width - 4, 11);
                Shape(g, new RectangleF(r.X, y, r.Width, 28), 14f, Color.FromArgb(255, 250, 226), Color.FromArgb(226, 194, 136), 3.5f);
                using (var shine = new Pen(Color.FromArgb(150, 255, 255, 255), 3f))
                    g.DrawLine(shine, r.X + 20, y + 8, r.Right - 20, y + 8);
                using (var pen = new Pen(Ink, 2.5f))
                    foreach (var x in new[] { r.X + 8, r.Right - 20 })
                        g.DrawArc(pen, x, y + 8, 12, 12, x < r.X + 50 ? 200 : 60, 260);
            }
        }

        // A red ribbon like the one on the Shticker Book's map.
        public static void Ribbon(Graphics g, float cx, float cy, float width, string text, Font font)
        {
            var half = width / 2f;
            using (var pen = new Pen(Ink, 3.5f))
            {
                pen.LineJoin = LineJoin.Round;
                foreach (var s in new[] { -1f, 1f })
                {
                    var tail = new[] { new PointF(cx + s * (half - 24), cy - 10), new PointF(cx + s * (half + 34), cy - 6), new PointF(cx + s * (half + 18), cy + 12), new PointF(cx + s * (half + 34), cy + 30), new PointF(cx + s * (half - 24), cy + 26) };
                    using (var dark = new SolidBrush(Color.FromArgb(190, 36, 58)))
                        g.FillPolygon(dark, tail);
                    g.DrawPolygon(pen, tail);
                }
                using (var path = new GraphicsPath())
                {
                    path.AddBezier(cx - half, cy - 17, cx - half / 2, cy - 25, cx + half / 2, cy - 25, cx + half, cy - 17);
                    path.AddBezier(cx + half, cy + 21, cx + half / 2, cy + 13, cx - half / 2, cy + 13, cx - half, cy + 21);
                    path.CloseFigure();
                    using (var red = new LinearGradientBrush(new RectangleF(cx - half, cy - 26, width, 50), Color.FromArgb(255, 92, 98), Color.FromArgb(226, 48, 66), 90f))
                        g.FillPath(red, path);
                    g.DrawPath(pen, path);
                }
                using (var gold = new Pen(Yellow, 2.5f))
                {
                    g.DrawBezier(gold, cx - half + 5, cy - 12, cx - half / 2, cy - 19, cx + half / 2, cy - 19, cx + half - 5, cy - 12);
                    g.DrawBezier(gold, cx - half + 5, cy + 15, cx - half / 2, cy + 8, cx + half / 2, cy + 8, cx + half - 5, cy + 15);
                }
            }
            Bouncy(g, text, font, Color.FromArgb(255, 242, 160), new RectangleF(cx - half, cy - 22, width, 38), 2.6f);
            Star(g, cx - half - 4, cy + 4, 11f, -16f);
            Star(g, cx + half + 4, cy + 4, 11f, 16f);
        }

        // The wooden sign the buttons sit on, with a gold star in each corner.
        public static void Board(Graphics g, RectangleF r)
        {
            Shadow(g, r, 26f);
            Shape(g, r, 26f, Color.FromArgb(214, 132, 62), Color.FromArgb(150, 78, 34), 4f);
            using (var path = Round(r, 26f))
            {
                var saved = g.Save();
                g.SetClip(path, CombineMode.Intersect);
                var random = new Random(5);
                var plank = r.Height / 4f;
                for (var row = 0; row < 4; row++)
                {
                    var top = r.Y + row * plank;
                    using (var tint = new SolidBrush(Color.FromArgb(row % 2 == 0 ? 26 : 0, 255, 214, 140)))
                        g.FillRectangle(tint, r.X, top, r.Width, plank);
                    using (var pen = new Pen(Color.FromArgb(58, 84, 36, 14), 1.8f))
                        for (var n = 0; n < 16; n++)
                        {
                            var x = r.X + (float)random.NextDouble() * r.Width - 40;
                            var y = top + 6 + (float)random.NextDouble() * (plank - 12);
                            var wide = 60 + (float)random.NextDouble() * 170;
                            g.DrawBezier(pen, x, y, x + wide * 0.3f, y - 3, x + wide * 0.7f, y + 3, x + wide, y);
                        }
                    if (row == 0)
                        continue;
                    using (var pen = new Pen(Color.FromArgb(150, 70, 30, 14), 2.6f))
                        g.DrawBezier(pen, r.X, top, r.X + r.Width * 0.3f, top - 2, r.X + r.Width * 0.7f, top + 2, r.Right, top);
                    using (var pen = new Pen(Color.FromArgb(70, 255, 220, 160), 1.6f))
                        g.DrawBezier(pen, r.X, top + 2.4f, r.X + r.Width * 0.3f, top + 0.4f, r.X + r.Width * 0.7f, top + 4.4f, r.Right, top + 2.4f);
                }
                g.Restore(saved);
                using (var pen = new Pen(Ink, 4f))
                    g.DrawPath(pen, path);
            }
            using (var path = Round(new RectangleF(r.X + 7, r.Y + 7, r.Width - 14, r.Height - 14), 20f))
            using (var gold = new Pen(Yellow, 3f))
                g.DrawPath(gold, path);
            Star(g, r.X + 12, r.Y + 12, 13f, -14f);
            Star(g, r.Right - 12, r.Y + 12, 13f, 14f);
            Star(g, r.X + 12, r.Bottom - 12, 13f, 12f);
            Star(g, r.Right - 12, r.Bottom - 12, 13f, -12f);
        }

        // A fat gold star, turned a little.
        public static void Star(Graphics g, float x, float y, float size, float turn)
        {
            var points = new PointF[10];
            for (var i = 0; i < 10; i++)
            {
                var reach = i % 2 == 0 ? size : size * 0.56f;
                var angle = (turn + i * 36f - 90f) * Math.PI / 180.0;
                points[i] = new PointF(x + (float)Math.Cos(angle) * reach, y + (float)Math.Sin(angle) * reach);
            }
            using (var pen = new Pen(Ink, 5.5f))
            using (var fill = new LinearGradientBrush(new RectangleF(x - size, y - size - 1, size * 2, size * 2 + 2), Color.FromArgb(255, 240, 120), Color.FromArgb(255, 184, 28), 90f))
            using (var round = new Pen(fill, 1.5f))
            {
                pen.LineJoin = round.LineJoin = LineJoin.Round;
                g.DrawPolygon(pen, points);
                g.FillPolygon(fill, points);
                g.DrawPolygon(round, points);
            }
            using (var shine = new SolidBrush(Color.FromArgb(200, 255, 255, 240)))
                g.FillEllipse(shine, x - size * 0.34f, y - size * 0.42f, size * 0.36f, size * 0.26f);
        }

        // Big words whose letters hop up and down, like the ones on a Toontown sign.
        public static void Bouncy(Graphics g, string text, Font font, Color color, RectangleF r, float line)
        {
            var x = r.X + (r.Width - Width(text, font)) / 2f;
            var tall = font.Size * 1.2f;
            var y = r.Y + (r.Height - tall) / 2f;
            var count = 0;
            for (var i = 0; i < text.Length; i++)
            {
                var letter = text.Substring(i, 1);
                var wide = Width(letter, font);
                if (letter != " ")
                {
                    var up = count++ % 2 == 0;
                    var saved = g.Save();
                    g.TranslateTransform(x + wide / 2f, y + tall / 2f + font.Size * (up ? -0.045f : 0.045f));
                    g.RotateTransform(up ? -5f : 5f);
                    Row(g, letter, font, color, -wide / 2f, -tall / 2f, line);
                    g.Restore(saved);
                }
                x += wide;
            }
        }

        public static void Card(Graphics g, RectangleF r)
        {
            Shadow(g, r, 26f);
            Shape(g, r, 26f, Color.FromArgb(255, 252, 234), Paper, 4f);
            using (var path = Round(new RectangleF(r.X + 8, r.Y + 8, r.Width - 16, r.Height - 16), 19f))
            using (var gold = new Pen(Color.FromArgb(238, 178, 60), 2.5f))
                g.DrawPath(gold, path);
        }

        static void Shadow(Graphics g, RectangleF r, float radius)
        {
            for (var i = 0; i < 5; i++)
                using (var path = Round(new RectangleF(r.X - 4 + i, r.Y + 2 + i, r.Width + 8 - i * 2, r.Height + 8 - i * 2), radius + 4))
                using (var brush = new SolidBrush(Color.FromArgb(22, Ink)))
                    g.FillPath(brush, path);
        }
    }

    // Something with a picture behind its controls. They copy the part under them.
    interface IPainted
    {
        Bitmap Behind { get; }
    }

    sealed class Overlay : Panel, IPainted
    {
        Bitmap _behind;

        public Overlay()
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer, true);
            Visible = false;
        }

        public Bitmap Behind
        {
            get { return _behind; }
            set
            {
                if (_behind != null)
                    _behind.Dispose();
                _behind = value;
                Invalidate(true);
            }
        }

        protected override void OnPaintBackground(PaintEventArgs e)
        {
            if (_behind != null)
                e.Graphics.DrawImageUnscaled(_behind, 0, 0);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing && _behind != null)
            {
                _behind.Dispose();
                _behind = null;
            }
            base.Dispose(disposing);
        }
    }

    abstract class Painted : Control
    {
        protected Painted()
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.Opaque, true);
            SetStyle(ControlStyles.Selectable, false);
        }

        protected float W { get { return Width / Look.Scale; } }
        protected float H { get { return Height / Look.Scale; } }

        protected abstract void Draw(Graphics g);

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            var under = Parent as IPainted;
            if (under != null && under.Behind != null)
                g.DrawImage(under.Behind, new Rectangle(0, 0, Width, Height), new Rectangle(Left, Top, Width, Height), GraphicsUnit.Pixel);
            else
                g.Clear(Look.Paper);
            Look.Smooth(g);
            g.ScaleTransform(Look.Scale, Look.Scale);
            Draw(g);
        }

        protected override void OnTextChanged(EventArgs e)
        {
            Invalidate();
            base.OnTextChanged(e);
        }
    }

    sealed class ToonLabel : Painted
    {
        readonly Font _font;
        readonly Color _color;
        readonly ContentAlignment _align;
        readonly float _line;

        public ToonLabel(Font font, Color color, ContentAlignment align, float line)
        {
            _font = font;
            _color = color;
            _align = align;
            _line = line;
            AccessibleRole = AccessibleRole.StaticText;
        }

        protected override void Draw(Graphics g)
        {
            Look.Words(g, Text, _font, _color, new RectangleF(_line + 1, 0, W - _line * 2 - 2, H), _align, _line);
        }
    }

    // A shiny jellybean of a button with an ink edge. It sinks when it is pressed.
    class ToonButton : Painted
    {
        readonly Font _font;
        Color _fill;
        bool _on;
        protected bool Hot;
        protected bool Down;

        public ToonButton(Font font, Color fill)
        {
            _font = font;
            _fill = fill;
            SetStyle(ControlStyles.Selectable, true);
            TabStop = true;
            Cursor = Cursors.Hand;
            AccessibleRole = AccessibleRole.PushButton;
        }

        public Color Fill
        {
            get { return _fill; }
            set
            {
                _fill = value;
                Invalidate();
            }
        }

        // The one that is picked, in a row of choices.
        public bool On
        {
            get { return _on; }
            set
            {
                _on = value;
                Invalidate();
            }
        }

        protected override void Draw(Graphics g)
        {
            var fill = _fill;
            if (!Enabled)
                fill = Look.Mix(fill, Color.FromArgb(150, 152, 166), 0.7f);
            else if (Hot)
                fill = Look.Mix(fill, Color.White, 0.18f);
            var lip = H > 60 ? 8f : 5f;
            var radius = Math.Min(H * 0.5f, 40f);
            var line = H > 60 ? 4f : 3f;
            var sink = Down ? lip - 1.5f : 0f;
            var all = new RectangleF(line / 2 + 1, line / 2 + 1 + sink, W - line - 2, H - line - 2 - sink);
            var face = new RectangleF(all.X, all.Y, all.Width, all.Height - lip + sink);
            var dark = Look.Mix(fill, Look.Ink, 0.42f);
            Look.Shape(g, all, radius, dark, dark, line);
            Look.Shape(g, face, radius, Look.Mix(fill, Color.White, 0.22f), fill, 0f);
            var bead = Math.Max(4f, face.Height * 0.2f);
            using (var brush = new SolidBrush(Color.FromArgb(Enabled ? 150 : 60, 255, 255, 255)))
            {
                using (var shine = Look.Round(new RectangleF(face.X + radius * 0.62f, face.Y + 4, Math.Max(bead, face.Width - radius * 1.24f - bead * 1.6f), bead), bead / 2f))
                    g.FillPath(brush, shine);
                g.FillEllipse(brush, face.Right - radius * 0.62f - bead, face.Y + 4, bead, bead);
            }
            using (var path = Look.Round(all, radius))
            using (var pen = new Pen(Look.Ink, line))
                g.DrawPath(pen, path);
            if (Focused && ShowFocusCues)
                using (var ring = Look.Round(new RectangleF(face.X + 4, face.Y + 4, face.Width - 8, face.Height - 8), radius * 0.7f))
                using (var pen = new Pen(Color.White, 2f))
                {
                    pen.DashStyle = DashStyle.Dot;
                    g.DrawPath(pen, ring);
                }
            if (Mark(g, face))
                return;
            var font = _font;
            var size = font.Size;
            while (size > 9f && Look.Width(Text, font) > face.Width - 14f)
            {
                size -= 1f;
                if (font != _font)
                    font.Dispose();
                font = new Font(_font.FontFamily, size, _font.Style, GraphicsUnit.Pixel);
            }
            if (size > 30f)
            {
                Look.Bouncy(g, Text, font, Enabled ? Color.White : Color.FromArgb(226, 226, 232), new RectangleF(face.X, face.Y + 1, face.Width, face.Height), 4f);
                if (Look.Width(Text, font) < face.Width - 90f)
                {
                    Look.Star(g, face.X + 32, face.Y + face.Height / 2f + 2, 14f, -14f);
                    Look.Star(g, face.Right - 32, face.Y + face.Height / 2f + 2, 14f, 14f);
                }
            }
            else
                Look.Words(g, Text, font, Enabled ? Color.White : Color.FromArgb(226, 226, 232), new RectangleF(face.X, face.Y + 1, face.Width, face.Height), ContentAlignment.MiddleCenter, 2.2f);
            if (font != _font)
                font.Dispose();
        }

        // Two joined notes, with a line through them when the music is off.
        static void Note(Graphics g, float x, float y, bool on)
        {
            foreach (var thick in new[] { true, false })
                using (var pen = new Pen(thick ? Look.Ink : Color.White, thick ? 5.6f : 2.4f))
                using (var fill = new SolidBrush(pen.Color))
                {
                    var more = thick ? 1.6f : 0f;
                    pen.StartCap = pen.EndCap = LineCap.Round;
                    pen.LineJoin = LineJoin.Round;
                    g.DrawLines(pen, new[] { new PointF(x - 3.5f, y + 5), new PointF(x - 3.5f, y - 6), new PointF(x + 6f, y - 8), new PointF(x + 6f, y + 3) });
                    g.FillEllipse(fill, x - 9f - more, y + 2f - more, 7f + more * 2, 5.4f + more * 2);
                    g.FillEllipse(fill, x + 0.5f - more, y - more, 7f + more * 2, 5.4f + more * 2);
                }
            if (on)
                return;
            foreach (var thick in new[] { true, false })
                using (var pen = new Pen(thick ? Look.Ink : Look.Red, thick ? 6.5f : 3.4f))
                {
                    pen.StartCap = pen.EndCap = LineCap.Round;
                    g.DrawLine(pen, x - 9, y + 9, x + 9, y - 9);
                }
        }

        bool Mark(Graphics g, RectangleF face)
        {
            PointF[] a;
            PointF[] b = null;
            var x = face.X + face.Width / 2f;
            var y = face.Y + face.Height / 2f;
            if (Text == "<")
                a = new[] { new PointF(x + 3.5f, y - 6), new PointF(x - 3.5f, y), new PointF(x + 3.5f, y + 6) };
            else if (Text == ">")
                a = new[] { new PointF(x - 3.5f, y - 6), new PointF(x + 3.5f, y), new PointF(x - 3.5f, y + 6) };
            else if (Text == "music" || Text == "no music")
            {
                Note(g, x, y, Text == "music");
                return true;
            }
            else if (Text == "-")
                a = new[] { new PointF(x - 6, y), new PointF(x + 6, y) };
            else if (Text == "x")
            {
                a = new[] { new PointF(x - 5, y - 5), new PointF(x + 5, y + 5) };
                b = new[] { new PointF(x + 5, y - 5), new PointF(x - 5, y + 5) };
            }
            else
                return false;
            foreach (var thick in new[] { true, false })
                using (var pen = new Pen(thick ? Look.Ink : Color.White, thick ? 7.5f : 3.5f))
                {
                    pen.StartCap = pen.EndCap = LineCap.Round;
                    pen.LineJoin = LineJoin.Round;
                    g.DrawLines(pen, a);
                    if (b != null)
                        g.DrawLines(pen, b);
                }
            return true;
        }

        protected override void OnMouseEnter(EventArgs e)
        {
            Hot = true;
            Invalidate();
            base.OnMouseEnter(e);
        }

        protected override void OnMouseLeave(EventArgs e)
        {
            Hot = false;
            Down = false;
            Invalidate();
            base.OnMouseLeave(e);
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Left)
            {
                Down = true;
                Focus();
                Invalidate();
            }
            base.OnMouseDown(e);
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            Down = false;
            Invalidate();
            base.OnMouseUp(e);
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter)
            {
                e.Handled = true;
                OnClick(EventArgs.Empty);
            }
            base.OnKeyDown(e);
        }

        protected override void OnGotFocus(EventArgs e)
        {
            Invalidate();
            base.OnGotFocus(e);
        }

        protected override void OnLostFocus(EventArgs e)
        {
            Invalidate();
            base.OnLostFocus(e);
        }

        protected override void OnEnabledChanged(EventArgs e)
        {
            Hot = false;
            Down = false;
            Invalidate();
            base.OnEnabledChanged(e);
        }
    }

    // One version of the game, shown as a small picture of its scene.
    sealed class SceneButton : ToonButton
    {
        readonly Font _name;
        readonly Font _small;
        readonly Image _scene;
        readonly string _note;

        public SceneButton(string caption, string note, Image scene) : base(null, Look.Blue)
        {
            Text = caption;
            _note = note;
            _scene = scene;
            _name = Look.Loud(17f);
            _small = Look.Plain(13f);
        }

        protected override void Draw(Graphics g)
        {
            var r = new RectangleF(4, 4, W - 8, H - 8);
            var picture = new RectangleF(r.X, r.Y, r.Width, r.Height - 44);
            using (var path = Look.Round(r, 14f))
            {
                var saved = g.Save();
                g.SetClip(path, CombineMode.Intersect);
                if (_scene != null)
                    g.DrawImage(_scene, picture, new RectangleF(_scene.Width * 0.02f, _scene.Height * 0.27f, _scene.Width * 0.58f, _scene.Width * 0.58f * picture.Height / picture.Width), GraphicsUnit.Pixel);
                using (var brush = new SolidBrush(On ? Look.Yellow : Color.FromArgb(255, 252, 240)))
                    g.FillRectangle(brush, r.X, picture.Bottom, r.Width, 44);
                if (!On)
                    using (var brush = new SolidBrush(Color.FromArgb(Hot ? 20 : 80, 255, 250, 230)))
                        g.FillRectangle(brush, r);
                g.Restore(saved);
                using (var pen = new Pen(Look.Ink, On ? 5f : 3f))
                    g.DrawPath(pen, path);
                if (On || (Focused && ShowFocusCues))
                    using (var ring = Look.Round(new RectangleF(1.5f, 1.5f, W - 3, H - 3), 16f))
                    using (var pen = new Pen(Color.FromArgb(255, 160, 20), 2.5f))
                        g.DrawPath(pen, ring);
            }
            Look.Words(g, Text, _name, Look.Ink, new RectangleF(r.X, picture.Bottom + 3, r.Width, 22), ContentAlignment.MiddleCenter, 0f);
            Look.Words(g, _note, _small, Look.Brown, new RectangleF(r.X, picture.Bottom + 22, r.Width, 18), ContentAlignment.MiddleCenter, 0f);
        }
    }

    // A place to type, with an ink edge.
    sealed class ToonField : Painted
    {
        public readonly TextBox Box;

        public ToonField(string name)
        {
            Box = new TextBox();
            Box.BorderStyle = BorderStyle.None;
            Box.BackColor = Color.White;
            Box.ForeColor = Look.Ink;
            Box.Font = new Font("Segoe UI", 16f * Look.Scale, FontStyle.Bold, GraphicsUnit.Pixel);
            Box.AccessibleName = name;
            Box.Parent = this;
            Cursor = Cursors.IBeam;
        }

        protected override void OnSizeChanged(EventArgs e)
        {
            base.OnSizeChanged(e);
            if (Box != null)
                Box.SetBounds(Look.U(12), (Height - Box.PreferredHeight) / 2, Math.Max(4, Width - Look.U(24)), Box.PreferredHeight);
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            Box.Focus();
            base.OnMouseDown(e);
        }

        protected override void Draw(Graphics g)
        {
            Look.Shape(g, new RectangleF(2, 2, W - 4, H - 4), 11f, Color.White, Color.White, 3f);
        }
    }

    // The progress bar. A cream pie rolls along the front of it.
    sealed class PieBar : Painted
    {
        readonly Image _pie;
        int _value;
        float _stripe;

        public PieBar(Image pie)
        {
            _pie = pie;
            AccessibleRole = AccessibleRole.ProgressBar;
        }

        public int Value
        {
            get { return _value; }
            set
            {
                if (_value == value)
                    return;
                _value = value;
                Invalidate();
            }
        }

        public void Nudge()
        {
            _stripe = (_stripe + 1.2f) % 24f;
            Invalidate();
        }

        protected override void Draw(Graphics g)
        {
            var track = new RectangleF(12, H / 2 - 11, W - 24, 22);
            Look.Shape(g, track, 11f, Color.FromArgb(86, 40, 18), Color.FromArgb(120, 62, 28), 3f);
            var size = H - 2;
            var x = track.X + 8 + (track.Width - 16) * _value / 100f;
            if (_value > 0)
            {
                var fill = new RectangleF(track.X + 3, track.Y + 3, Math.Max(16f, x - track.X), 16);
                if (fill.Right > track.Right - 3)
                    fill.Width = track.Right - 3 - fill.X;
                using (var path = Look.Round(fill, 8f))
                using (var brush = new LinearGradientBrush(new RectangleF(0, fill.Y - 1, 10, 18), Color.FromArgb(255, 232, 110), Color.FromArgb(250, 168, 30), 90f))
                using (var pen = new Pen(Color.FromArgb(90, 255, 255, 255), 7f))
                {
                    g.FillPath(brush, path);
                    var saved = g.Save();
                    g.SetClip(path, CombineMode.Intersect);
                    for (var s = fill.X - 24 + _stripe; s < fill.Right + 12; s += 24)
                        g.DrawLine(pen, s, fill.Bottom + 2, s + 12, fill.Y - 2);
                    g.Restore(saved);
                }
            }
            if (_pie == null)
                return;
            var state = g.Save();
            g.TranslateTransform(Math.Max(size / 2 + 1, Math.Min(W - size / 2 - 1, x)), H / 2);
            g.RotateTransform((x - track.X) / (size / 2) * 57.3f);
            g.DrawImage(_pie, -size / 2, -size / 2, size, size);
            g.Restore(state);
        }
    }

    // Release notes from GitHub: headings, dots and plain lines. It scrolls if Rolls is on.
    sealed class NotesView : Painted
    {
        sealed class Line
        {
            public string Text;
            public Font Font;
            public Color Color;
            public float X;
            public float Y;
            public bool Dot;
        }

        static readonly Regex Link = new Regex(@"!?\[([^\]]*)\]\([^)]*\)");
        static readonly Regex Slant = new Regex(@"\*(\S[^*]*)\*");
        static readonly Regex Web = new Regex(@"<[^>]+>");
        readonly Font _head;
        readonly Font _body;
        readonly bool _rolls;
        readonly List<Line> _lines = new List<Line>();
        float _tall;
        float _at;
        bool _grab;
        float _grabFrom;

        public NotesView(float size, bool rolls)
        {
            _head = Look.Loud(size + 3f);
            _body = Look.Plain(size);
            _rolls = rolls;
            SetStyle(ControlStyles.Selectable, rolls);
            TabStop = rolls;
        }

        // True when there is more than fits.
        public bool More
        {
            get { return _tall > H; }
        }

        protected override void OnSizeChanged(EventArgs e)
        {
            Lay();
            base.OnSizeChanged(e);
        }

        protected override void OnTextChanged(EventArgs e)
        {
            _at = 0f;
            Lay();
            base.OnTextChanged(e);
        }

        void Lay()
        {
            _lines.Clear();
            var y = 2f;
            var width = W - (_rolls ? 30f : 4f);
            if (width < 40f)
                return;
            foreach (var raw in Look.Clean(Text).Split('\n'))
            {
                var text = Web.Replace(Link.Replace(raw, "$1"), "").Replace("**", "").Replace("__", "").Replace("`", "").TrimEnd();
                text = Slant.Replace(text, "$1");
                var deep = text.Length - text.TrimStart().Length;
                text = text.Trim();
                if (text.Length == 0)
                {
                    y += _body.Size * 0.5f;
                    continue;
                }
                if (text.Trim('-', '*', '_').Length == 0 || text.StartsWith("Full Changelog"))
                    continue;
                var head = text.StartsWith("#");
                var dot = !head && (text.StartsWith("- ") || text.StartsWith("* ") || text.StartsWith("+ "));
                if (head)
                {
                    text = text.TrimStart('#').Trim();
                    if (y > 4f)
                        y += _body.Size * 0.35f;
                }
                if (dot)
                    text = text.Substring(2).Trim();
                var font = head ? _head : _body;
                var x = dot ? 18f + Math.Min(deep, 6) * 5f : 0f;
                var first = true;
                foreach (var row in Look.Wrap(text, font, width - x))
                {
                    var line = new Line();
                    line.Text = row;
                    line.Font = font;
                    line.Color = head ? Color.FromArgb(206, 44, 48) : Look.Brown;
                    line.X = x;
                    line.Y = y;
                    line.Dot = dot && first;
                    _lines.Add(line);
                    first = false;
                    y += font.Size * 1.28f;
                }
                y += _body.Size * 0.18f;
            }
            _tall = y;
            Move(_at);
        }

        new void Move(float to)
        {
            _at = _rolls ? Math.Max(0f, Math.Min(to, _tall - H)) : 0f;
            Invalidate();
        }

        RectangleF Thumb()
        {
            var tall = Math.Max(36f, H * H / _tall);
            return new RectangleF(W - 17, (H - tall) * (_at / Math.Max(1f, _tall - H)), 14, tall);
        }

        protected override void Draw(Graphics g)
        {
            foreach (var line in _lines)
            {
                var y = line.Y - _at;
                var full = y + line.Font.Size * 1.2f;
                if (full < 0f || y > H || (!_rolls && full > H))
                    continue;
                if (line.Dot)
                    using (var brush = new SolidBrush(Color.FromArgb(240, 150, 30)))
                        g.FillEllipse(brush, line.X - 14, y + line.Font.Size * 0.36f, 7.5f, 7.5f);
                Look.Row(g, line.Text, line.Font, line.Color, line.X, y, 0f);
            }
            if (!_rolls || !More)
                return;
            using (var path = Look.Round(new RectangleF(W - 15, 0, 10, H), 5f))
            using (var brush = new SolidBrush(Color.FromArgb(70, Look.Brown)))
                g.FillPath(brush, path);
            var thumb = Thumb();
            thumb.Inflate(-1.5f, -1.5f);
            Look.Shape(g, thumb, 7f, Color.FromArgb(255, 220, 90), Color.FromArgb(246, 176, 40), 2.5f);
        }

        protected override void OnMouseEnter(EventArgs e)
        {
            if (_rolls)
                Focus();
            base.OnMouseEnter(e);
        }

        protected override void OnMouseWheel(MouseEventArgs e)
        {
            Move(_at - e.Delta * 0.45f);
            base.OnMouseWheel(e);
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            var y = e.Y / Look.Scale;
            if (_rolls && More && e.X / Look.Scale > W - 24)
            {
                var thumb = Thumb();
                _grab = true;
                _grabFrom = y >= thumb.Top && y <= thumb.Bottom ? y - thumb.Top : thumb.Height / 2;
                Drag(y);
            }
            base.OnMouseDown(e);
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            if (_grab)
                Drag(e.Y / Look.Scale);
            base.OnMouseMove(e);
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            _grab = false;
            base.OnMouseUp(e);
        }

        void Drag(float y)
        {
            Move((y - _grabFrom) / Math.Max(1f, H - Thumb().Height) * (_tall - H));
        }

        protected override bool IsInputKey(Keys key)
        {
            return key == Keys.Up || key == Keys.Down || base.IsInputKey(key);
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Up || e.KeyCode == Keys.Down)
                Move(_at + (e.KeyCode == Keys.Up ? -40f : 40f));
            else if (e.KeyCode == Keys.PageUp || e.KeyCode == Keys.PageDown)
                Move(_at + (e.KeyCode == Keys.PageUp ? -H : H) * 0.9f);
            base.OnKeyDown(e);
        }
    }
}
