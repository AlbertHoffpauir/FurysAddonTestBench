// What a line of the combined file looks like on the page: the tick box it belongs to, its label and color, and the
// words for an event. Changing the words here changes old lines too, because the file keeps an event's parts.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Text.RegularExpressions;

namespace FurysTools
{
    // The tick box a line belongs to, and how its label looks.
    sealed class ChatKind
    {
        public string Group, Box, Label;
        public Color Color;
        public bool Event;

        public string Key { get { return Group + ChatLine.Tab + Box; } }
    }

    static class ChatWords
    {
        public const string Channels = "Channels", Guilds = "Guilds", Events = "Events";
        public const string Tells = "Tells", Npcs = "NPCs";
        public static readonly string[] Groups = { Channels, Guilds, Events };

        static Color C(string hex) { return ColorTranslator.FromHtml("#" + hex); }

        public static readonly Color Say = C("ECEAF6"), Zone = C("C7B36B"), Group = C("8FB4FF"), Tell = C("E79AD6"), TellEdge = C("8A5A80");
        public static readonly Color Game = C("D8D28A"), Guild = C("7FD4B2"), Officer = C("B7E08A"), Happened = C("F2C94C"), Npc = C("A9A3C8");

        static ChatKind Channel(string box, string label, Color color) { return new ChatKind { Group = Channels, Box = box, Label = label, Color = color }; }
        static ChatKind Event(string box, string label) { return new ChatKind { Group = Events, Box = box, Label = label, Color = Happened, Event = true }; }

        const string Talk = "Say, yell, emote";

        static readonly Dictionary<string, ChatKind> Fixed = new Dictionary<string, ChatKind>
        {
            { "say", Channel(Talk, "Say", Say) }, { "yell", Channel(Talk, "Yell", Say) }, { "emote", Channel(Talk, "Emote", Say) },
            { "other", Channel(Talk, "Chat", Say) }, { "zone", Channel("Zone", "Zone", Zone) }, { "group", Channel("Group", "Group", Group) },
            { "tell-in", Channel(Tells, "Tells", Tell) }, { "tell-out", Channel(Tells, "Tells", Tell) },
            { "system", Channel("System messages", "System", Game) }, { "npc", Channel(Npcs, "NPC", Npc) },
            { "found", Event("Achievements and leads", "Found") }, { "death", Event("Deaths", "Died") },
            { "group-member", Event("Group members", "Group") }, { "guild-member", Event("Guild members", "Guild") },
            { "level", Event("Levels", "Level") }, { "loot", Event("Loot and gold", "Loot") }, { "gold", Event("Loot and gold", "Loot") },
            { "mail", Event("Mail", "Mail") }, { "mail-item", Event("Mail", "Mail") }, { "place", Event("Places", "Place") },
            { "play", Event("Play times", "Play") }, { "quest", Event("Quests", "Quest") }, { "run", Event("Runs", "Runs") },
            { "event", Event("Other events", "Event") }
        };

        // A guild whose name nothing noted is known by its place in the account's list.
        public static string GuildName(string where) { return where.StartsWith("#", StringComparison.Ordinal) ? "Guild " + where.Substring(1) : where; }

        public static ChatKind Kind(string kind, string where)
        {
            ChatKind found;
            if (Fixed.TryGetValue(kind, out found)) return found;
            string name = GuildName(where);
            if (kind == "officer") return new ChatKind { Group = Guilds, Box = name + " officers", Label = name + " officers", Color = Officer };
            if (kind == "guild") return new ChatKind { Group = Guilds, Box = name, Label = name, Color = Guild };
            return Fixed["other"];
        }

        // ---- links ----

        static readonly Regex Link = new Regex(@"\|H\d?:?([a-z_]*)[^|]*\|h([^|]*)\|h", RegexOptions.Compiled);
        static readonly Regex Dress = new Regex(@"\|c[0-9a-fA-F]{6}|\|r|\|t[^|]*\|t|\|u[^|]*\|u", RegexOptions.Compiled);

        // Colors and pictures out of a text; the links stay.
        public static string Undress(string text) { return text.IndexOf('|') < 0 ? text : Dress.Replace(text, ""); }

        // A link as its name in brackets; a linked player or guild as the bare name.
        public static string Plain(string text)
        {
            if (text.IndexOf('|') < 0) return text;
            return Link.Replace(text, m =>
            {
                string kind = m.Groups[1].Value, name = m.Groups[2].Value;
                if (name == "") return "[" + (kind == "" ? "link" : kind) + "]";
                return kind == "display" || kind == "character" || kind == "guild" || name.StartsWith("[", StringComparison.Ordinal) ? name : "[" + name + "]";
            });
        }

        // ---- a line's words ----

        public static string Who(ChatLine l) { return l.Kind == "tell-out" ? "To " + l.Who : l.Who; }

        public static string Text(ChatLine l)
        {
            Func<string[], string> words;
            return EventWords.TryGetValue(l.Kind, out words) ? words(l.Text.Split(';')) : Plain(l.Text);
        }

        static string Part(string[] p, int i) { return i < p.Length ? p[i] : ""; }

        // The last part may hold a ";" itself.
        static string Rest(string[] p, int i) { return i < p.Length ? string.Join(";", p, i, p.Length - i) : ""; }

        static string Number(string digits)
        {
            long n;
            return long.TryParse(digits, out n) ? n.ToString("N0") : digits;
        }

        static string Times(string count) { return count == "" || count == "1" ? "" : " x" + Number(count); }

        static readonly Dictionary<string, Func<string[], string>> EventWords = new Dictionary<string, Func<string[], string>>
        {
            { "loot", p => "Looted [" + Rest(p, 3) + "]" + Times(Part(p, 0)) },
            { "mail-item", p => "Attached: [" + Rest(p, 3) + "]" + Times(Part(p, 0)) },
            { "gold", Gold }, { "run", Run }, { "found", Found }, { "level", Level }, { "group-member", GroupMember },
            { "mail", Mail }, { "guild-member", GuildMember }, { "play", Play },
            { "death", p => "Died to " + Part(p, 1) + (Rest(p, 2) == "" ? "" : ", " + Rest(p, 2)) + (Part(p, 0) == "" ? "" : " (" + Number(Part(p, 0)) + " damage)") },
            { "place", p => "Arrived in " + Rest(p, 0) },
            { "quest", p => (Part(p, 0) == "done" ? "Finished the quest " : "Started the quest ") + Rest(p, 1) }
        };

        // The game's number for why a currency changed. Only the ones that are sure.
        static readonly Dictionary<string, string> Why = new Dictionary<string, string>
        {
            { "0", "loot" }, { "1", "merchant" }, { "2", "mail" }, { "3", "trade" }, { "4", "quest reward" }, { "19", "wayshrine" }, { "29", "repairs" }
        };

        static string Gold(string[] p)
        {
            string change = Part(p, 0), name = Rest(p, 2), why;
            if (name == "Gold") name = "gold";
            bool less = change.StartsWith("-", StringComparison.Ordinal);
            return (less ? "Spent " : "Got ") + Number(change.TrimStart('-')) + " " + name + (Why.TryGetValue(Part(p, 1), out why) ? " (" + why + ")" : "");
        }

        static string Length(string milliseconds)
        {
            long ms;
            if (!long.TryParse(milliseconds, out ms)) return "";
            long seconds = ms / 1000;
            return " in " + (seconds >= 3600 ? seconds / 3600 + ":" + (seconds / 60 % 60).ToString("00") : (seconds / 60).ToString()) + ":" + (seconds % 60).ToString("00");
        }

        static string Run(string[] p)
        {
            string what = Part(p, 0), name = Rest(p, 3), score = Part(p, 1) == "" ? "" : ": " + Number(Part(p, 1)) + " points";
            switch (what)
            {
                case "in": return "Went into " + name + (Part(p, 1) == "2" ? ", veteran" : Part(p, 1) == "1" ? ", normal" : "");
                case "out": return "Left " + name;
                case "start": return "Started " + name;
                case "failed": return "Failed " + name + score;
                default: return "Finished " + name + score + Length(Part(p, 2));
            }
        }

        static string Found(string[] p)
        {
            string what = Part(p, 0), extra = Part(p, 1), name = Rest(p, 2);
            switch (what)
            {
                case "achievement": return "Achievement: " + name + (extra == "" ? "" : " (" + Number(extra) + " points)");
                case "collectible": return "Collectible: " + name;
                case "lead": return "Lead: " + name;
                default: return "Motif: " + name + (extra == "" ? "" : ", " + extra);
            }
        }

        static string Level(string[] p)
        {
            switch (Part(p, 0))
            {
                case "level": return "Reached level " + Part(p, 1);
                case "champion": return "Reached " + Number(Part(p, 1)) + " champion points";
                default: return "Research finished: " + Part(p, 1) + (Rest(p, 2) == "" ? "" : ", " + Rest(p, 2));
            }
        }

        static string Member(string account, string character) { return character == "" ? account : account + " (" + character + ")"; }

        static string GroupMember(string[] p)
        {
            string who = Member(Part(p, 1), Rest(p, 2));
            switch (Part(p, 0))
            {
                case "in": return "You joined a group";
                case "out": return "You left the group";
                case "with": return "In your group: " + who;
                case "joined": return who + " joined your group";
                default: return who + " left your group";
            }
        }

        static string Mail(string[] p)
        {
            if (Part(p, 0) == "sent") return "Mail sent to " + Part(p, 2);
            string gold = Part(p, 3), cod = Part(p, 4), subject = Rest(p, 5);
            return "Mail from " + Part(p, 2) + (subject == "" ? "" : ": " + subject) + (gold == "" || gold == "0" ? "" : ", " + Number(gold) + " gold") +
                (cod == "" || cod == "0" ? "" : ", " + Number(cod) + " gold to pay on delivery");
        }

        static string GuildMember(string[] p)
        {
            string who = Part(p, 1), guild = Rest(p, 3);
            switch (Part(p, 0))
            {
                case "joined": return who + " joined " + guild;
                case "left": return who + " left " + guild;
                default: return who + " is now " + Part(p, 2) + " in " + guild;
            }
        }

        static string Play(string[] p)
        {
            return Part(p, 0) == "end" ? "Stopped playing" : "Started playing" + (Rest(p, 1) == "" ? "" : " on " + Rest(p, 1));
        }
    }
}
