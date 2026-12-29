// The Calendar Helper: downloads each guild's sesh calendar with the link you gave Guild Toolset in game, and writes the
// events into its Data\Calendar.lua. It never changes the game, your guild or sesh.
//
// Its own data stays out of the shared folder, in %LOCALAPPDATA%\Fury's Guild Toolset Calendar: the last calendars and
// sign-ups read, and the sesh sign-in. The older Calendar helper (the script version) uses the same folder.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    static class Calendar
    {
        public const string ReadId = "calendar-read", LogFile = "calendar-log.txt", Addon = "FurysGuildToolset";
        const string OnlyOne = "FurysToolsCalendarRead";
        public const int EveryMinutes = 15;
        const int PastDays = 7, AheadDays = 62, MaxEvents = 400;   // events kept, for each guild

        static readonly OwnTask Task = new OwnTask
        {
            Name = "Fury's Guild Toolset Calendar", About = "Reads your guilds' sesh calendars for Fury's Guild Toolset every " + EveryMinutes + " minutes.",
            ToolId = ReadId, Limit = "PT5M",
            Every = "<TimeTrigger><Repetition><Interval>PT" + EveryMinutes + "M</Interval></Repetition><StartBoundary>2026-01-01T00:00:00</StartBoundary></TimeTrigger>"
        };

        // ---- running by itself ----

        public static bool IsOn { get { return Task.IsOurs; } }
        public static bool OlderIsOn { get { return Task.IsOlder; } }

        // What runs it now when this copy doesn't: the script version, or this program's other version (someone can
        // have the one from the website and the one from the Microsoft Store). Only the script version and the
        // website version keep their data in the same folder.
        public static bool OlderIsFurysTools { get { return Scheduler.StartsFurysTools(Task.Name); } }
        public static string Older { get { return OlderIsFurysTools ? "Your other Fury's Tools" : "Your older Calendar helper"; } }
#if STORE
        public static bool OlderSharesSignIn { get { return false; } }
#else
        public static bool OlderSharesSignIn { get { return OlderIsOn; } }
#endif

        public static string Note
        {
            get
            {
                return IsOn ? "\nReads sesh every 15 minutes."
                    : OlderIsOn ? "\n" + Older + " runs by itself now. It stays until you switch." : "";
            }
        }

        public static void RunByItself(bool on)
        {
            if (on)
            {
                OwnTask.NeedsSharedProgram("The Calendar Helper");
                Task.Save();
                Task.Start();   // the first read, right away
            }
            else if (IsOn) Task.Delete();   // never the older helper's
        }

        // ---- folders ----

        public static string DataFolder { get { return Path.Combine(DataRoot, "Fury's Guild Toolset Calendar"); } }

        // The tests put their own folder in the FURYS_TOOLS_DATA variable.
        public static string DataRoot
        {
            get
            {
                string own = Environment.GetEnvironmentVariable("FURYS_TOOLS_DATA");
                return !string.IsNullOrEmpty(own) ? own : AppData;
            }
        }

#if STORE
        // The app's own folder, which Windows deletes with the app. Edge runs outside the app, so it needs the real path.
        static string AppData { get { return Windows.Storage.ApplicationData.Current.LocalFolder.Path; } }
#else
        static string AppData { get { return Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData); } }
#endif

        static string LinksFile { get { return Path.Combine(Places.GameFolder(Addon), "SavedVariables", Addon + ".lua"); } }
        public static string EventsFile { get { return Path.Combine(Places.GameFolder(Addon), "AddOns", Addon, "Data", "Calendar.lua"); } }

        public static string Count(int n, string what) { return n + " " + what + (n == 1 ? "" : "s"); }

        public static string Show(DateTime utc) { return utc.ToLocalTime().ToString("ddd MMM d, h:mm tt", CultureInfo.InvariantCulture); }

        // ---- the sign-in ----

        // Keeps a new sign-in, together with the servers picked before.
        public static void Keep(SeshSignIn found)
        {
            SeshSignIn before = SeshSignIn.Read();
            if (before != null) found.Servers = found.Servers.Union(before.Servers).ToList();
            found.Saved = SeshSignIn.Stamp(DateTime.UtcNow);
            found.Expires = Sesh.AskExpiry(found);
            found.Save();
            File.Delete(ReminderFile);
        }

        // Also deletes the sign-in window's own browser profile, which holds a Discord login.
        public static void SignOut()
        {
            SeshSignIn.Delete();
            SignUpMemory.Delete();
            if (Directory.Exists(SeshWindow.Profile)) Directory.Delete(SeshWindow.Profile, true);
        }

        // For Uninstall: nothing stays, unless the older helper still uses it.
        public static void DeleteData()
        {
            if (!OlderIsOn && Directory.Exists(DataFolder)) Directory.Delete(DataFolder, true);
        }

        // ---- reading ----

        // What the Windows task starts. It never shows a window over the game: a problem only goes into the log.
        public static int ReadByItself()
        {
            Action<string> log = text => ToolLog.AddTo(LogFile, text);
            try
            {
                string state = Read(false, log);
                Remind(state, log);
                return 0;
            }
            catch (Exception e)
            {
                log(e.Message);
                return 1;
            }
#if !STORE
            finally { Updater.ByItselfQuietly(true); }   // only when Update by itself is on, and once a day
#endif
        }

        // Reads every guild's calendar and writes the file for the game. Returns the state of the sesh sign-in: none, ok or expired.
        public static string Read(bool allSignUps, Action<string> say)
        {
            using (var one = new Mutex(false, OnlyOne))
            {
                try
                {
                    if (!one.WaitOne(TimeSpan.FromMinutes(1))) throw new ToolProblem("The Calendar Helper is already reading sesh. Try again in a minute.");
                }
                catch (AbandonedMutexException) { }   // the one before was cut off; this one has it now
                try { return ReadAll(allSignUps, say); }
                finally { one.ReleaseMutex(); }
            }
        }

        static string ReadAll(bool allSignUps, Action<string> say)
        {
            Dictionary<long, string> links = Links();
            DateTime now = DateTime.UtcNow;
            var signUps = new SignUpReader(SeshSignIn.Read(), now, allSignUps, say);
            var guilds = new List<GuildCalendar>();
            foreach (KeyValuePair<long, string> link in links)
            {
                GuildCalendar g = ReadGuild(link.Key, link.Value, now, say);
                signUps.AddTo(g.Events);
                guilds.Add(g);
                say("Guild " + g.Guild + ": " + Count(g.Events.Count, "event") + ".");
            }
            CalendarFile.Write(EventsFile, now, signUps.State, guilds);
            signUps.Finish();
            say("Wrote " + Count(guilds.Sum(g => g.Events.Count), "event") + " for " + Count(guilds.Count, "guild") +
                ". The game shows them at your next login or /reloadui.");
            return signUps.State;
        }

        // The sesh link of each guild from Guild Toolset's saved settings. The first one found for a guild counts.
        static Dictionary<long, string> Links()
        {
            if (!Places.HasAddon(Addon)) throw new ToolProblem("Fury's Guild Toolset isn't on this PC. Install it first.");
            var links = new Dictionary<long, string>();
            string saved = File.Exists(LinksFile) ? File.ReadAllText(LinksFile, Encoding.UTF8) : "";
            foreach (Match block in Regex.Matches(saved, @"\[""seshLinks""\]\s*=\s*\{([^{}]*)\}"))
            {
                foreach (Match m in Regex.Matches(block.Groups[1].Value, @"\[([0-9]+)\]\s*=\s*""((?:[^""\\]|\\.)*)"""))
                {
                    long guild = long.Parse(m.Groups[1].Value, CultureInfo.InvariantCulture);
                    string link = Regex.Replace(Regex.Replace(m.Groups[2].Value, @"\\(.)", "$1"), "^webcal://", "https://");
                    if (Regex.IsMatch(link, "^https?://") && !links.ContainsKey(guild)) links[guild] = link;
                }
            }
            if (links.Count > 0) return links;
            throw new ToolProblem("No sesh link found. In Discord, type /link in your guild's server. In game, open the Guild Toolset window, " +
                "Calendar tab, Sesh link..., paste the link and say yes to the reload.");
        }

        static GuildCalendar ReadGuild(long guild, string link, DateTime now, Action<string> say)
        {
            var g = new GuildCalendar { Guild = guild };
            string last = Path.Combine(DataFolder, "cache", guild + ".ics"), ics = "";
            try
            {
                ics = Sesh.Get(new Uri(link));
                if (!ics.Contains("BEGIN:VCALENDAR")) throw new ToolProblem("That link didn't give a calendar. Check it is the link from /link.");
                Helper.WriteFile(last, ics);
            }
            catch (Exception e) when (e is WebException || e is IOException || e is UriFormatException || e is ToolProblem)
            {
                g.Problem = Regex.Replace(e.GetBaseException().Message, "[\r\n]+", " ");
                say("Guild " + guild + ": couldn't read sesh: " + g.Problem);
                ics = File.Exists(last) ? File.ReadAllText(last, Encoding.UTF8) : "";
                if (ics != "") say("Using the last calendar read instead.");
            }
            int unread;
            g.Events = CalendarFeed.Read(ics, now.AddDays(-PastDays), now.AddDays(AheadDays), out unread).Take(MaxEvents).ToList();
            if (unread > 0) say("Guild " + guild + ": " + Count(unread, "event") + " left out, no readable date.");
            return g;
        }

        // ---- reminders ----

        static string ReminderFile { get { return Path.Combine(DataFolder, "reminded.txt"); } }

        // A Windows notification when the sign-in is about to run out, and when it has. At most one a day for each.
        static void Remind(string state, Action<string> log)
        {
            SeshSignIn s = SeshSignIn.Read();
            if (s == null) return;
            bool over = state == "expired" || s.Expires <= DateTime.UtcNow;
            if (!over && !(s.Expires <= DateTime.UtcNow.AddDays(1))) return;
            string key = (over ? "expired " : "soon ") + DateTime.Now.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
            if (File.Exists(ReminderFile) && File.ReadAllText(ReminderFile).Trim() == key) return;
            Helper.WriteFile(ReminderFile, key);
            string text = (over ? "Your sesh sign-in has run out, so sign-ups aren't read." : "Your sesh sign-in runs out " + Show(s.Expires.Value) + ".") +
                " Open the Calendar Helper in " + Program.Title + " and sign in to sesh again.";
            log(text);
            Notify(text);
        }

        static void Notify(string text)
        {
            const int ShowFor = 10000;
            using (Icon icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath))
            using (var note = new NotifyIcon { Icon = icon, Text = "Guild Toolset Calendar Helper", Visible = true })
            using (var end = new System.Windows.Forms.Timer { Interval = ShowFor })
            {
                end.Tick += (s, e) => Application.ExitThread();
                note.ShowBalloonTip(ShowFor, "Guild Toolset Calendar Helper", text, ToolTipIcon.Info);
                end.Start();
                Application.Run();
            }
        }
    }
}
