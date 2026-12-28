// Adds sign-ups to the calendar's events. By itself the Calendar Helper asks sesh for each event once an hour, and at every
// run for events within a day. In between it writes the last answer again. Read now asks for all of them.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using FurysAddonChecker;

namespace FurysTools
{
    // The last answer for one event. Roles is null when sesh had no sign-ups for it.
    sealed class SignUpAnswer
    {
        public long At;
        public List<SignUpRole> Roles;
    }

    // signups.json in the Calendar Helper's data folder.
    static class SignUpMemory
    {
        static string FilePath { get { return Path.Combine(Calendar.DataFolder, "signups.json"); } }

        public static void Delete() { File.Delete(FilePath); }

        // Missing or broken = everything is asked again.
        public static Dictionary<string, SignUpAnswer> Read()
        {
            var answers = new Dictionary<string, SignUpAnswer>();
            try
            {
                if (!File.Exists(FilePath)) return answers;
                var d = Json.Parse(File.ReadAllText(FilePath, Encoding.UTF8)) as Dictionary<string, object>;
                Dictionary<string, object> events = Json.Obj(d, "events");
                if (events == null || Json.Text(d, "state", "") != "ok") return answers;
                foreach (string id in events.Keys)
                {
                    Dictionary<string, object> e = Json.Obj(events, id);
                    if (e == null) continue;
                    List<SignUpRole> roles = Sesh.Items(e, "roles").OfType<Dictionary<string, object>>().Select(r => new SignUpRole
                    {
                        Name = Sesh.Plain(r, "name"), Limit = (int)Sesh.Number(r, "limit"), People = Sesh.Items(r, "people").OfType<string>().ToList()
                    }).ToList();
                    answers[id] = new SignUpAnswer { At = Sesh.Number(e, "at"), Roles = roles.Count > 0 ? roles : null };
                }
            }
            catch (Exception e) when (e is FormatException || e is IOException) { answers.Clear(); }
            return answers;
        }

        public static void Write(string state, Dictionary<string, SignUpAnswer> answers)
        {
            Helper.WriteFile(FilePath, "{\"state\":" + Json.Quote(state) + ",\"events\":{" +
                string.Join(",", answers.Select(a => Json.Quote(a.Key) + ":{\"at\":" + a.Value.At + Roles(a.Value.Roles) + "}")) + "}}");
        }

        static string Roles(List<SignUpRole> roles)
        {
            if (roles == null) return ",\"none\":true";
            return ",\"roles\":[" + string.Join(",", roles.Select(r => "{\"name\":" + Json.Quote(r.Name) + ",\"limit\":" + r.Limit +
                ",\"people\":[" + string.Join(",", r.People.Select(Json.Quote)) + "]}")) + "]";
        }
    }

    sealed class SignUpReader
    {
        const int Hour = 3600, Day = 24 * Hour, PastDays = 1, AheadDays = 14, StartedHours = 3;
        const int GoodFor = 55 * 60;   // a little under an hour, so every fourth run asks again

        readonly SeshSignIn signIn;
        readonly long now;
        readonly Action<string> say;
        readonly Dictionary<string, SignUpAnswer> before, answers = new Dictionary<string, SignUpAnswer>();
        int asked, kept;

        public string State { get; private set; }   // none, ok or expired: Guild Toolset shows it

        public SignUpReader(SeshSignIn signIn, DateTime nowUtc, bool askAll, Action<string> say)
        {
            this.signIn = signIn;
            this.say = say;
            now = CalendarFeed.Unix(nowUtc);
            State = signIn == null ? "none" : "ok";
            before = signIn == null || askAll ? new Dictionary<string, SignUpAnswer>() : SignUpMemory.Read();
        }

        public void AddTo(IEnumerable<CalendarEvent> events)
        {
            foreach (CalendarEvent e in events.Where(e => e.Id != "" && e.Start >= now - PastDays * Day && e.Start <= now + AheadDays * Day))
            {
                if (State != "ok") return;
                SignUpAnswer last;
                if (before.TryGetValue(e.Id, out last) && StillGood(e, last)) kept += last.Roles == null ? 0 : 1;
                else last = Ask(e);
                if (last == null) continue;
                answers[e.Id] = last;
                e.Roles = last.Roles;
            }
        }

        bool StillGood(CalendarEvent e, SignUpAnswer last)
        {
            bool soon = e.Start >= now - StartedHours * Hour && e.Start <= now + Day;
            return !soon && last.At <= now && now - last.At < GoodFor;
        }

        // Null when it couldn't be asked, so the next run tries again.
        SignUpAnswer Ask(CalendarEvent e)
        {
            bool failed = false;
            foreach (string server in signIn.Servers)
            {
                try
                {
                    List<SignUpRole> roles = Sesh.SignUps(signIn, server, e.Id);
                    if (roles == null) continue;
                    asked++;
                    return new SignUpAnswer { At = now, Roles = roles };
                }
                catch (SignInExpired)
                {
                    State = "expired";
                    say("The sesh sign-in has run out. It lasts 7 days. Click Sign in to sesh to renew it.");
                    return null;
                }
                catch (Exception x) when (x is WebException || x is IOException || x is FormatException)
                {
                    failed = true;
                    say("Sign-ups for " + e.Title + ": " + x.Message);
                }
            }
            return failed ? null : new SignUpAnswer { At = now };
        }

        public void Finish()
        {
            if (signIn == null) return;
            say("Sign-ups read for " + Calendar.Count(asked, "event") + ", kept from the last hour for " + kept + ".");
            SignUpMemory.Write(State, answers);
            if (State != "ok" || signIn.Expires != null) return;
            signIn.Expires = Sesh.AskExpiry(signIn);
            if (signIn.Expires != null) signIn.Save();
        }
    }
}
