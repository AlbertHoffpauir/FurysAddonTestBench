// Sign-ups aren't in sesh's calendar feed. The sesh website reads them with your sesh sign-in, a Discord sign-in that
// lasts 7 days, so this does the same once you click Sign in to sesh. It is not an official sesh API and can stop working.
//
// The sign-in is kept on this PC only, scrambled by Windows so that only your Windows user can read it. It is sent to
// sesh.fyi, and to discord.com to ask when it runs out, and nowhere else.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using FurysAddonChecker;

namespace FurysTools
{
    // One choice of a sesh event, such as Tank, with who picked it.
    sealed class SignUpRole
    {
        public string Name;
        public int Limit;
        public List<string> People = new List<string>();
    }

    // sesh no longer takes the sign-in.
    sealed class SignInExpired : Exception { }

    sealed class SeshSignIn
    {
        public string Kind, Token;                     // what the sesh website calls token_type and access_token
        public List<string> Servers = new List<string>();
        public DateTime? Expires;                      // UTC, when Discord told it
        public string Saved;

        static string FilePath { get { return Path.Combine(Calendar.DataFolder, "sesh-signin.dat"); } }

        // Null when there is none, or when another Windows user saved it.
        public static SeshSignIn Read()
        {
            try
            {
                if (!File.Exists(FilePath)) return null;
                string hex = File.ReadAllText(FilePath).Trim();
                byte[] scrambled = Enumerable.Range(0, hex.Length / 2).Select(i => Convert.ToByte(hex.Substring(i * 2, 2), 16)).ToArray();
                string json = Encoding.Unicode.GetString(ProtectedData.Unprotect(scrambled, null, DataProtectionScope.CurrentUser));
                var d = (Dictionary<string, object>)Json.Parse(json);
                var s = new SeshSignIn
                {
                    Kind = Json.Text(d, "t", ""), Token = Json.Text(d, "a", ""), Saved = Json.Text(d, "saved", ""),
                    Servers = Sesh.Items(d, "servers").OfType<string>().ToList(), Expires = Sesh.Time(Json.Text(d, "expires", ""))
                };
                return s.Kind != "" && s.Token != "" ? s : null;
            }
            catch (Exception e) when (e is CryptographicException || e is FormatException || e is InvalidCastException || e is IOException) { return null; }
        }

        // The older Calendar helper reads the same file, so either one can sign in for both.
        public void Save()
        {
            string json = "{\"t\":" + Json.Quote(Kind) + ",\"a\":" + Json.Quote(Token) + ",\"servers\":[" + string.Join(",", Servers.Select(Json.Quote)) +
                "],\"saved\":" + Json.Quote(Saved) + ",\"expires\":" + Json.Quote(Expires == null ? "" : Stamp(Expires.Value)) + "}";
            byte[] scrambled = ProtectedData.Protect(Encoding.Unicode.GetBytes(json), null, DataProtectionScope.CurrentUser);
            Helper.WriteFile(FilePath, BitConverter.ToString(scrambled).Replace("-", "").ToLowerInvariant());
        }

        public static string Stamp(DateTime utc) { return utc.ToString("o", CultureInfo.InvariantCulture); }

        public static void Delete() { File.Delete(FilePath); }
    }

    static class Sesh
    {
        const int Timeout = 20000;

        // The tests put a server on this PC in FURYS_TOOLS_SESH. Any other address in it is ignored.
        public static readonly Uri Site = Own() ?? new Uri("https://sesh.fyi/");
        static readonly Uri Discord = Own() ?? new Uri("https://discord.com/");

        static Uri Own()
        {
            Uri own;
            return Uri.TryCreate(Environment.GetEnvironmentVariable("FURYS_TOOLS_SESH"), UriKind.Absolute, out own) && own.IsLoopback ? own : null;
        }

        // Reads a web address as text. One that carries the sign-in is never followed to another address.
        public static string Get(Uri address, WebHeaderCollection signIn = null)
        {
            var request = (HttpWebRequest)WebRequest.Create(address);
            if (signIn != null)
            {
                request.Headers = signIn;
                request.AllowAutoRedirect = false;
            }
            request.Timeout = request.ReadWriteTimeout = Timeout;
            request.UserAgent = "FurysTools/" + Program.Version;
            using (WebResponse answer = request.GetResponse())
            using (var text = new StreamReader(answer.GetResponseStream(), Encoding.UTF8)) return text.ReadToEnd();
        }

        // When a sign-in runs out: Discord tells the end date of its own sign-ins. Null when it doesn't.
        public static DateTime? AskExpiry(SeshSignIn s)
        {
            try
            {
                string text = Get(new Uri(Discord, "api/oauth2/@me"), new WebHeaderCollection { { "Authorization", s.Kind + " " + s.Token } });
                return Time(Json.Text((Dictionary<string, object>)Json.Parse(text), "expires", ""));
            }
            catch (Exception e) when (e is WebException || e is IOException || e is FormatException || e is InvalidCastException) { return null; }
        }

        public static DateTime? Time(string text)
        {
            DateTimeOffset time;
            return DateTimeOffset.TryParse(text, CultureInfo.InvariantCulture, DateTimeStyles.AssumeUniversal, out time) ? time.UtcDateTime : (DateTime?)null;
        }

        // Who signed up for an event. Null when this server has no such event or it takes no sign-ups.
        public static List<SignUpRole> SignUps(SeshSignIn s, string server, string id)
        {
            string of = "\"guild_id\":" + Json.Quote(server) + ",\"message_id\":" + Json.Quote(id);
            object about = Data(Ask(s, "event.getListItem", new[] { "{" + of + "}" }), 0);
            var options = Items(about as Dictionary<string, object>, "rsvp_options").OfType<Dictionary<string, object>>()
                .OrderBy(o => Number(o, "index")).ToList();
            if (options.Count == 0) return null;
            string calls = string.Join(",", options.Select(o => "event.rsvpedUsers"));
            List<object> answers = Ask(s, calls, options.Select(o => "{" + of + ",\"rsvp_option_id\":" + Json.Quote(Plain(o, "id")) + "}"));
            return options.Select((o, i) => new SignUpRole
            {
                Name = Plain(o, "name"), Limit = (int)Number(o, "limit"),
                People = List(Data(answers, i)).OfType<Dictionary<string, object>>().Select(p => Plain(p, "name")).Where(n => n != "").ToList()
            }).ToList();
        }

        // The sesh website asks several things at once: the names in the address, what each needs in "input".
        static List<object> Ask(SeshSignIn s, string calls, IEnumerable<string> inputs)
        {
            string input = "{" + string.Join(",", inputs.Select((text, i) => "\"" + i + "\":" + text)) + "}";
            var address = new Uri(Site, "trpc/" + calls + "?batch=1&input=" + Uri.EscapeDataString(input));
            try { return List(Json.Parse(Get(address, new WebHeaderCollection { { "access_token", s.Token }, { "token_type", s.Kind } }))); }
            catch (WebException e) when (IsRefused(e)) { throw new SignInExpired(); }
        }

        static bool IsRefused(WebException e)
        {
            var answer = e.Response as HttpWebResponse;
            return answer != null && answer.StatusCode == HttpStatusCode.Unauthorized;
        }

        static object Data(List<object> answers, int i)
        {
            Dictionary<string, object> result = i < answers.Count ? Json.Obj(answers[i] as Dictionary<string, object>, "result") : null;
            object data = null;
            if (result != null) result.TryGetValue("data", out data);
            return data;
        }

        // ---- reading JSON from others ----

        static List<object> List(object value) { return value as List<object> ?? (value == null ? new List<object>() : new List<object> { value }); }

        // A list of one may come without its brackets.
        public static List<object> Items(Dictionary<string, object> d, string key)
        {
            object value = null;
            if (d != null) d.TryGetValue(key, out value);
            return List(value);
        }

        public static string Plain(Dictionary<string, object> d, string key)
        {
            object value;
            return d.TryGetValue(key, out value) ? Convert.ToString(value, CultureInfo.InvariantCulture) : "";
        }

        public static long Number(Dictionary<string, object> d, string key)
        {
            double number;
            return double.TryParse(Plain(d, key), NumberStyles.Float, CultureInfo.InvariantCulture, out number) ? (long)number : 0;
        }
    }
}
