// Updates: reads the newest version from toolset.furyous.me, downloads it, checks it and puts it in this program's place.
// Nothing here runs until the player clicks Check for updates, and nothing is replaced until they say yes.
//
// The site has FurysTools.exe and, beside it, FurysTools.json: {"version": "2026.12.29.01", "size": 123, "sha256": "..."}.
// A download is used only if its size and SHA-256 are the ones in that file.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    // The update could not be done, with a reason the player can read. The program they have still works.
    sealed class UpdateProblem : Exception
    {
        public UpdateProblem(string message, Exception inner = null) : base(message, inner) { }
    }

    sealed class Release
    {
        public Version Version;
        public long Size;
        public string Sha256;

        public bool IsNewer { get { return Version > new Version(Program.Version); } }

        public static Release Parse(string json)
        {
            try
            {
                var d = (Dictionary<string, object>)Json.Parse(json);
                var r = new Release
                {
                    Version = new Version((string)d["version"]),
                    Size = Convert.ToInt64(d["size"], CultureInfo.InvariantCulture),
                    Sha256 = (string)d["sha256"]
                };
                if (r.Sha256.Length == 64 && r.Size > 0 && r.Version.Revision >= 0) return r;
            }
            catch (Exception) { }   // every kind of broken file ends in the same message
            throw new UpdateProblem("The version file on toolset.furyous.me can't be read right now.");
        }
    }

    static class Updater
    {
        public const string NewEnding = ".new", OldEnding = ".old";
        const int Timeout = 20000, MaxJson = 10000, MaxProgram = 50000000;

        // The tests put a server on this PC in FURYS_TOOLS_SITE. Any other address in it is ignored.
        static readonly Uri Site = FindSite();

        // Opened when the update can't be done here: the page where the same file can be downloaded by hand.
        public static string Page { get { return new Uri(Site, "windows-tools/").AbsoluteUri; } }

        static string Exe { get { return Application.ExecutablePath; } }
        static string NewFile { get { return Exe + NewEnding; } }
        static string OldFile { get { return Exe + OldEnding; } }

        static Uri FindSite()
        {
            Uri own;
            if (Uri.TryCreate(Environment.GetEnvironmentVariable("FURYS_TOOLS_SITE"), UriKind.Absolute, out own) && own.IsLoopback) return own;
            return new Uri("https://toolset.furyous.me/");
        }

        public static Release Newest()
        {
            using (var text = new MemoryStream())
            {
                Get("FurysTools.json", text, MaxJson);
                return Release.Parse(Encoding.UTF8.GetString(text.ToArray()).TrimStart('\uFEFF'));
            }
        }

        // Downloads the new program beside this one and checks it. A file that fails the check is deleted.
        public static void Download(Release r)
        {
            if (r.Size > MaxProgram) throw new UpdateProblem("The version file on toolset.furyous.me doesn't look right.");
            bool good = false;
            try
            {
                using (FileStream file = File.Create(NewFile)) Get("FurysTools.exe", file, r.Size);
                good = new FileInfo(NewFile).Length == r.Size && string.Equals(Hash(NewFile), r.Sha256, StringComparison.OrdinalIgnoreCase);
            }
            catch (Exception e) when (e is UnauthorizedAccessException || e is IOException)
            {
                throw new UpdateProblem("The new version couldn't be downloaded and saved beside this program.", e);
            }
            finally { if (!good) TryDelete(NewFile); }
            if (!good) throw new UpdateProblem("The download didn't match the version file, so it was thrown away. A new version may be going up right now.");
        }

        // Windows lets a running program be renamed but not overwritten, so this one steps aside first.
        public static void Swap()
        {
            try
            {
                TryDelete(OldFile);
                File.Move(Exe, OldFile);
                try { File.Move(NewFile, Exe); }
                catch (Exception)
                {
                    File.Move(OldFile, Exe);
                    throw;
                }
            }
            catch (Exception e) when (e is UnauthorizedAccessException || e is IOException)
            {
                TryDelete(NewFile);
                throw new UpdateProblem("Windows didn't let the new version take this one's place.", e);
            }
        }

        // The version before the last update stays until it is no longer running.
        public static void CleanUp() { TryDelete(OldFile); }

        static void TryDelete(string file)
        {
            try { File.Delete(file); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }

        static string Hash(string file)
        {
            using (SHA256 sha = SHA256.Create())
            using (FileStream s = File.OpenRead(file)) return BitConverter.ToString(sha.ComputeHash(s)).Replace("-", "");
        }

        // Reads one file of the site, up to one byte over the limit: a longer one then fails its check.
        static void Get(string name, Stream to, long limit)
        {
            try
            {
                var request = (HttpWebRequest)WebRequest.Create(new Uri(Site, name));
                request.AllowAutoRedirect = false;   // only the address above is trusted
                request.Timeout = request.ReadWriteTimeout = Timeout;
                request.UserAgent = "FurysTools";
                request.Headers[HttpRequestHeader.CacheControl] = "no-cache";
                using (var answer = (HttpWebResponse)request.GetResponse())
                using (Stream from = answer.GetResponseStream())
                {
                    if (answer.StatusCode != HttpStatusCode.OK) throw new UpdateProblem("toolset.furyous.me doesn't have the new version ready.");
                    var part = new byte[65536];
                    long left = limit + 1;
                    int n;
                    while (left > 0 && (n = from.Read(part, 0, (int)Math.Min(part.Length, left))) > 0)
                    {
                        to.Write(part, 0, n);
                        left -= n;
                    }
                }
            }
            catch (WebException e)
            {
                throw new UpdateProblem(e.Response == null ? "toolset.furyous.me couldn't be reached." : "toolset.furyous.me doesn't have the new version ready.", e);
            }
        }
    }
}
