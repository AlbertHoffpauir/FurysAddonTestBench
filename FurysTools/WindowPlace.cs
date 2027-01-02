// Where a window was and how big, so it opens the same way next time. Kept in Settings\windows.json, one entry per
// window. A place that no longer shows on a screen (another monitor setup, another PC) is not used.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    static class WindowPlace
    {
        public const string FileName = "windows.json";
        const int LeastShown = 200;   // this much of the window has to show on a screen, title bar included

        static string FilePath { get { return Path.Combine(Places.Settings, FileName); } }

        // Call once the window has its usual size. It opens where it was closed, and closing writes that down.
        public static void Keep(Form window, string name)
        {
            Restore(window, name);
            window.FormClosing += (s, e) => Save(window, name);
        }

        static void Restore(Form window, string name)
        {
            try
            {
                object found;
                if (!Read().TryGetValue(name, out found)) return;
                var d = found as Dictionary<string, object>;
                if (d == null) return;
                var place = new Rectangle(Whole(d, "x"), Whole(d, "y"), Whole(d, "width"), Whole(d, "height"));
                if (place.Width < window.MinimumSize.Width || place.Height < window.MinimumSize.Height || !Shows(place)) return;
                window.StartPosition = FormStartPosition.Manual;
                window.Bounds = place;
                object full;
                if (d.TryGetValue("maximized", out full) && full is bool && (bool)full) window.WindowState = FormWindowState.Maximized;
            }
            catch (Exception) { }   // a file that can't be read: the window opens the usual way
        }

        static bool Shows(Rectangle place)
        {
            return Screen.AllScreens.Select(s => s.WorkingArea).Any(screen =>
            {
                Rectangle seen = Rectangle.Intersect(screen, place);
                return seen.Width >= LeastShown && seen.Height >= LeastShown && place.Top >= screen.Top - 8;
            });
        }

        static int Whole(Dictionary<string, object> d, string key) { return Convert.ToInt32(d[key], CultureInfo.InvariantCulture); }

        static Dictionary<string, object> Read()
        {
            if (!File.Exists(FilePath)) return new Dictionary<string, object>();
            return Json.Parse(File.ReadAllText(FilePath, Encoding.UTF8)) as Dictionary<string, object> ?? new Dictionary<string, object>();
        }

        static void Save(Form window, string name)
        {
            try
            {
                Dictionary<string, object> all;
                try { all = Read(); }
                catch (FormatException) { all = new Dictionary<string, object>(); }
                bool usual = window.WindowState == FormWindowState.Normal;
                Rectangle place = usual ? window.Bounds : window.RestoreBounds;
                if (place.Width <= 0 || place.Height <= 0) return;
                all[name] = new Dictionary<string, object>
                {
                    { "x", place.X }, { "y", place.Y }, { "width", place.Width }, { "height", place.Height },
                    { "maximized", window.WindowState == FormWindowState.Maximized }
                };
                var lines = all.Where(e => e.Value is Dictionary<string, object>).OrderBy(e => e.Key, StringComparer.Ordinal)
                    .Select(e => "  " + Json.Quote(e.Key) + ": " + Entry((Dictionary<string, object>)e.Value));
                Helper.WriteFile(FilePath, "{\r\n" + string.Join(",\r\n", lines) + "\r\n}\r\n");
            }
            catch (IOException) { }                    // not kept this time: the window opens where it last was kept
            catch (UnauthorizedAccessException) { }
        }

        static string Entry(Dictionary<string, object> d)
        {
            return "{" + string.Join(", ", d.Select(e => Json.Quote(e.Key) + ": " + (e.Value is bool ? ((bool)e.Value ? "true" : "false")
                : Convert.ToInt32(e.Value, CultureInfo.InvariantCulture).ToString(CultureInfo.InvariantCulture)))) + "}";
        }
    }
}
