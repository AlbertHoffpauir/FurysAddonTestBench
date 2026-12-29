// Sign in to sesh: opens the sesh website in a small Microsoft Edge (or Chrome) window of its own. You log in with Discord
// there and click your server. The program then reads the sesh sign-in from that one page and closes the window.
//
// The window keeps its own browser profile in the Calendar Helper's data folder, apart from your normal browser, so next
// week it still knows your Discord login. Its remote control listens on this PC only, while the window is open.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Net.WebSockets;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using FurysAddonChecker;

namespace FurysTools
{
    static class SeshWindow
    {
        const int WaitMinutes = 5, LookEvery = 2000, AnswerTimeout = 10000;
        const string ReadSignIn = "JSON.stringify({t:localStorage.token_type||'',a:localStorage.access_token||''," +
            "s:location.pathname.split('/')[2]||''})";

        static readonly string Dashboard = new Uri(Sesh.Site, "dashboard").AbsoluteUri;

        public static string Profile { get { return Path.Combine(Calendar.DataFolder, "browser"); } }

        // Waits until the player has picked their server. Null when they closed the window or the time ran out.
        public static SeshSignIn SignIn(CancellationToken stop)
        {
            string browser = FindBrowser();
            if (browser == null) throw new ToolProblem("This needs Microsoft Edge or Google Chrome, and neither was found on this PC.");
            int port = FreePort();
            // No extensions: one that Windows adds to every browser profile can open a page of its own in this window.
            string arguments = "--remote-debugging-port=" + port + " --remote-debugging-address=127.0.0.1 --user-data-dir=\"" + Profile +
                "\" --no-first-run --no-default-browser-check --disable-extensions --window-size=560,780 --app=" + Dashboard;
            using (Process.Start(new ProcessStartInfo(browser, arguments) { UseShellExecute = false })) { }
            try { return WaitForSignIn(port, stop); }
            finally { CloseWindow(port); }
        }

        static SeshSignIn WaitForSignIn(int port, CancellationToken stop)
        {
            DateTime end = DateTime.UtcNow.AddMinutes(WaitMinutes);
            bool opened = false;
            while (DateTime.UtcNow < end && !stop.WaitHandle.WaitOne(LookEvery))
            {
                List<object> pages;
                try { pages = Json.Parse(Local(port, "json")) as List<object>; }
                catch (WebException)
                {
                    if (opened) return null;   // the window was closed
                    continue;
                }
                opened = true;
                foreach (var page in (pages ?? new List<object>()).OfType<Dictionary<string, object>>().Where(IsDashboard))
                {
                    SeshSignIn found = ReadPage(Json.Text(page, "webSocketDebuggerUrl", ""));
                    if (found != null) return found;
                }
            }
            return null;
        }

        // Only the sesh dashboard is read, never another page.
        static bool IsDashboard(Dictionary<string, object> page)
        {
            string address = Json.Text(page, "url", "");
            return Json.Text(page, "type", "") == "page" && (address == Dashboard || address.StartsWith(Dashboard + "/", StringComparison.Ordinal));
        }

        static SeshSignIn ReadPage(string address)
        {
            try
            {
                string answer = Tell(address, "Runtime.evaluate", "{\"expression\":" + Json.Quote(ReadSignIn) + ",\"returnByValue\":true}", true);
                var result = Json.Obj(Json.Obj((Dictionary<string, object>)Json.Parse(answer), "result"), "result");
                var d = (Dictionary<string, object>)Json.Parse(Json.Text(result, "value", "{}"));
                string server = Json.Text(d, "s", "");
                var found = new SeshSignIn { Kind = Json.Text(d, "t", ""), Token = Json.Text(d, "a", ""), Servers = { server } };
                return found.Kind != "" && found.Token != "" && Regex.IsMatch(server, "^[0-9]{15,22}$") ? found : null;
            }
            // The page may be loading or going to another address right now. The next look tries again.
            catch (Exception e) when (e is AggregateException || e is FormatException || e is InvalidCastException) { return null; }
        }

        static void CloseWindow(int port)
        {
            try
            {
                var about = (Dictionary<string, object>)Json.Parse(Local(port, "json/version"));
                Tell(Json.Text(about, "webSocketDebuggerUrl", ""), "Browser.close", "{}", false);
            }
            catch (Exception e) when (e is WebException || e is AggregateException || e is FormatException) { }   // closed already
        }

        static string Local(int port, string page) { return Sesh.Get(new Uri("http://127.0.0.1:" + port + "/" + page)); }

        // One command to the window, and its answer when there is one to wait for.
        static string Tell(string address, string command, string settings, bool answers)
        {
            using (var socket = new ClientWebSocket())
            using (var timeout = new CancellationTokenSource(AnswerTimeout))
            {
                socket.ConnectAsync(new Uri(address), timeout.Token).Wait();
                byte[] message = Encoding.UTF8.GetBytes("{\"id\":1,\"method\":\"" + command + "\",\"params\":" + settings + "}");
                socket.SendAsync(new ArraySegment<byte>(message), WebSocketMessageType.Text, true, timeout.Token).Wait();
                if (!answers) return "";
                var part = new byte[65536];
                using (var all = new MemoryStream())
                {
                    WebSocketReceiveResult got;
                    do
                    {
                        got = socket.ReceiveAsync(new ArraySegment<byte>(part), timeout.Token).Result;
                        all.Write(part, 0, got.Count);
                    }
                    while (!got.EndOfMessage);
                    return Encoding.UTF8.GetString(all.ToArray());
                }
            }
        }

        static int FreePort()
        {
            var listener = new TcpListener(IPAddress.Loopback, 0);
            listener.Start();
            int port = ((IPEndPoint)listener.LocalEndpoint).Port;
            listener.Stop();
            return port;
        }

        // The tests put a browser of their own in the FURYS_TOOLS_BROWSER variable.
        static string FindBrowser()
        {
            var folders = new[] { Environment.SpecialFolder.ProgramFilesX86, Environment.SpecialFolder.ProgramFiles, Environment.SpecialFolder.LocalApplicationData };
            var programs = new[] { @"Microsoft\Edge\Application\msedge.exe", @"Google\Chrome\Application\chrome.exe" };
            return new[] { Environment.GetEnvironmentVariable("FURYS_TOOLS_BROWSER") }
                .Concat(programs.SelectMany(p => folders.Select(f => Path.Combine(Environment.GetFolderPath(f), p))))
                .FirstOrDefault(File.Exists);
        }
    }
}
