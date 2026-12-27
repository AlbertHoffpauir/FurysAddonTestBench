// Account Sync's thinking part: what is in the saved files, and what copying would change. Nothing is written here.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;

namespace FurysTools
{
    enum FileKind { Settings, Except, Unknown, Data, Own, Shared, PerCharacter, Empty, Unreadable }

    // One saved part of a file and how it is laid out for the accounts on this PC.
    sealed class SavedPart
    {
        public SyncRule Rule;
        public bool Wide, PerCharacter;   // some account has an account-wide part / parts per character
    }

    sealed class SyncFile
    {
        public SavedFile Saved;
        public List<SavedPart> Parts = new List<SavedPart>();
        public FileKind Kind;

        public string Name { get { return Saved.Name; } }
        public bool CanTick { get { return IsSettings || Kind == FileKind.Unknown; } }
        public bool IsSettings { get { return Kind == FileKind.Settings || Kind == FileKind.Except; } }

        public string KindText
        {
            get
            {
                switch (Kind)
                {
                    case FileKind.Settings: return "Settings: copied";
                    case FileKind.Except: return "Settings: copied (its stats, logs and data stay)";
                    case FileKind.Data: return "Data: never copied" + Why;
                    case FileKind.Own: return "Skipped" + Why;
                    case FileKind.Shared: return "Already shared by every account";
                    case FileKind.PerCharacter: return "Kept per character: not copied";
                    case FileKind.Unknown: return "Unknown: skipped unless ticked";
                    case FileKind.Unreadable: return "Left alone: " + Saved.Error;
                    default: return "Nothing to copy";
                }
            }
        }

        string Why
        {
            get
            {
                string why = Parts.Select(p => p.Rule.Why).FirstOrDefault(w => w != null);
                return why == null ? "" : " (" + why + ")";
            }
        }

        // A file can hold several parts: settings are copied, data in the same file is always left alone. Only parts
        // with an account-wide section can be copied.
        public void FindKind()
        {
            if (!Saved.Ok) Kind = FileKind.Unreadable;
            else if (Parts.Count == 0) Kind = FileKind.Empty;
            else if (HasWide(RuleKind.Except)) Kind = FileKind.Except;
            else if (HasWide(RuleKind.Settings)) Kind = Has(RuleKind.Data) || Has(RuleKind.Unknown) ? FileKind.Except : FileKind.Settings;
            else if (Has(RuleKind.Own)) Kind = FileKind.Own;
            else if (Has(RuleKind.Data)) Kind = FileKind.Data;
            else if (HasWide(RuleKind.Unknown)) Kind = FileKind.Unknown;
            else Kind = Parts.Any(p => p.PerCharacter) ? FileKind.PerCharacter : FileKind.Shared;
        }

        bool Has(RuleKind kind) { return Parts.Any(p => p.Rule.Kind == kind); }
        bool HasWide(RuleKind kind) { return Parts.Any(p => p.Wide && p.Rule.Kind == kind); }
    }

    // Every saved file in a folder, and the accounts on this PC.
    sealed class SyncFolder
    {
        public const string Wide = "\"$AccountWide\"", GameFile = "ZO_Ingame.lua", GamePart = "ZO_Ingame_SavedVariables";

        public List<SyncFile> Files;
        public List<string> Accounts;

        public static string Quote(string s) { return "\"" + s + "\""; }
        public static string Unquote(string s) { return s.Length >= 2 && s[0] == '"' ? s.Substring(1, s.Length - 2) : s; }

        public static SyncFolder Read(string savedVariables)
        {
            string[] paths = Directory.GetFiles(savedVariables, "*.lua").OrderBy(p => p, StringComparer.CurrentCultureIgnoreCase).ToArray();
            SavedFile[] read = SavedFile.ReadAll(paths);
            var folder = new SyncFolder { Accounts = FindAccounts(read) };
            folder.Files = read.Select(folder.Describe).ToList();
            return folder;
        }

        SyncFile Describe(SavedFile saved)
        {
            var file = new SyncFile { Saved = saved };
            if (saved.Ok) file.Parts = saved.Names.Select((name, i) => DescribePart(SyncRule.For(name), saved.Roots[i])).ToList();
            file.FindKind();
            return file;
        }

        SavedPart DescribePart(SyncRule rule, Node root)
        {
            var part = new SavedPart { Rule = rule, Wide = rule.Harvest };
            foreach (Node profile in Tables(root))
            {
                foreach (Node account in Accounts.Select(a => profile.Table(Quote(a))).Where(n => n != null))
                {
                    for (int i = 0; i < account.Keys.Count; i++)
                    {
                        if (!account.Values[i].IsTable) continue;
                        if (account.Keys[i] == Wide) part.Wide = true;
                        else part.PerCharacter = true;
                    }
                }
            }
            return part;
        }

        static IEnumerable<Node> Tables(Node n) { return n != null && n.IsTable ? n.Values.Where(v => v.IsTable) : new Node[0]; }

        // The base game's own file lists every account that logged in here. Addons also keep "@name" keys in places
        // that aren't accounts, so without that file only real account-wide sections count.
        static List<string> FindAccounts(SavedFile[] files)
        {
            var found = new HashSet<string>();
            SavedFile game = files.FirstOrDefault(f => f.Ok && Same(f.Name, GameFile));
            if (game != null) AddAccounts(found, game.Root(GamePart), n => true);
            if (found.Count == 0)
            {
                foreach (Node root in files.Where(f => f.Ok).SelectMany(f => f.Roots)) AddAccounts(found, root, n => n.Get(Wide) != null);
            }
            return found.OrderBy(a => a, StringComparer.CurrentCultureIgnoreCase).ToList();
        }

        static void AddAccounts(HashSet<string> found, Node root, Func<Node, bool> counts)
        {
            foreach (Node profile in Tables(root))
            {
                for (int i = 0; i < profile.Keys.Count; i++)
                {
                    Node n = profile.Values[i];
                    if (profile.Keys[i].StartsWith("\"@", StringComparison.Ordinal) && n.IsTable && counts(n)) found.Add(Unquote(profile.Keys[i]));
                }
            }
        }

        public static bool Same(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); }

        Node Root(string file, string part)
        {
            SyncFile f = Files.FirstOrDefault(x => x.Saved.Ok && Same(x.Name, file));
            return f == null ? null : f.Saved.Root(part);
        }

        // The characters an account has in the base game's file.
        public List<string> Characters(string account)
        {
            Node root = Root(GameFile, GamePart), profile = root == null ? null : root.Table("\"Default\"");
            Node node = profile == null ? null : profile.Table(Quote(account));
            if (node == null) return new List<string>();
            return node.Keys.Where(k => k != Wide).Select(Unquote).OrderBy(c => c, StringComparer.CurrentCultureIgnoreCase).ToList();
        }

        // The main account the in-game addon was told about, or null. Its older versions kept it at the top.
        public string MainFromAddon()
        {
            Node root = Root("FurysAccountSync.lua", "FurysAccountSync_SV");
            if (root == null) return null;
            Node inner = root;
            foreach (string key in new[] { "\"Default\"", "\"$AllAccounts\"", Wide }) inner = inner == null ? null : inner.Table(key);
            Node main = (inner ?? root).Get("\"main\"");
            return main == null || main.IsTable ? null : Unquote(main.Raw);
        }
    }

    // What the player asked for.
    sealed class SyncOrder
    {
        public string Main;
        public List<string> Others = new List<string>();
        public List<string> Files = new List<string>();
        public string LayoutFrom;   // the main's character whose chat window and meters are copied; null = not asked
    }

    // One file that would change.
    sealed class FileChange
    {
        public string Name, Path, OldText, NewText;
        public List<string> Notes;
    }

    // Works out the changes on copies in memory.
    sealed class SyncPlan
    {
        // The chat and window layout in the base game's file: kept per character, and once per account.
        static readonly string[] CharacterLayout = { "\"Chat\"", "\"PerformanceMeters\"", "\"ZO_HUDTracker_Manager\"" };
        const string HudLayout = "\"ZO_HUDManager\"";

        readonly SyncOrder order;
        readonly string mainKey;
        List<string> notes;

        SyncPlan(SyncOrder order)
        {
            this.order = order;
            mainKey = SyncFolder.Quote(order.Main);
        }

        public static List<FileChange> Make(SyncFolder folder, SyncOrder order)
        {
            var plan = new SyncPlan(order);
            return folder.Files.Where(f => f.Saved.Ok).Select(plan.Change).Where(c => c != null).ToList();
        }

        FileChange Change(SyncFile file)
        {
            bool wanted = file.CanTick && order.Files.Contains(file.Name, StringComparer.OrdinalIgnoreCase);
            bool layout = order.LayoutFrom != null && SyncFolder.Same(file.Name, SyncFolder.GameFile);
            if (!wanted && !layout) return null;
            notes = new List<string>();
            SavedFile work = SavedFile.Parse(file.Saved.Text);   // a fresh copy to change
            for (int i = 0; i < work.Names.Count; i++)
            {
                if (!work.Roots[i].IsTable) continue;
                if (layout && work.Names[i] == SyncFolder.GamePart) CopyLayout(work.Roots[i]);
                else if (wanted) CopyPart(file, work, i);
            }
            if (notes.Count == 0) return null;
            return new FileChange { Name = file.Name, Path = file.Saved.Path, OldText = file.Saved.Text, NewText = work.Write(), Notes = notes };
        }

        // ---- the base game's chat and window layout ----

        void CopyLayout(Node root)
        {
            Node profile = root.Table("\"Default\"");
            Node main = profile == null ? null : profile.Table(mainKey);
            Node from = main == null ? null : main.Table(SyncFolder.Quote(order.LayoutFrom));
            if (from == null) return;
            Node hud = main.Table(SyncFolder.Wide) == null ? null : main.Table(SyncFolder.Wide).Get(HudLayout);
            foreach (string other in order.Others)
            {
                Node account = profile.Table(SyncFolder.Quote(other));
                if (account == null) continue;
                if (hud != null) CopyHud(hud, account, other);
                CopyCharacters(from, account, other);
            }
            CopyCharacters(from, main, order.Main);   // the main account's other characters
        }

        void CopyHud(Node hud, Node account, string name)
        {
            Node wide = account.Table(SyncFolder.Wide);
            if (wide == null) account.Set(SyncFolder.Wide, wide = Node.NewTable());
            if (Node.Same(hud, wide.Get(HudLayout))) return;
            wide.Set(HudLayout, hud.Clone());
            notes.Add(name + ": HUD positions");
        }

        void CopyCharacters(Node from, Node account, string name)
        {
            for (int i = 0; i < account.Keys.Count; i++)
            {
                Node character = account.Values[i];
                if (account.Keys[i] == SyncFolder.Wide || character == from || !character.IsTable) continue;
                foreach (string part in CharacterLayout)
                {
                    Node source = from.Get(part);
                    if (source == null || Node.Same(source, character.Get(part))) continue;
                    character.Set(part, source.Clone());
                    notes.Add(name + " / " + SyncFolder.Unquote(account.Keys[i]) + ": " + SyncFolder.Unquote(part));
                }
            }
        }

        // ---- addon settings ----

        void CopyPart(SyncFile file, SavedFile work, int index)
        {
            SyncRule rule = SyncRule.For(work.Names[index]);
            if (rule.Kind == RuleKind.Data || rule.Kind == RuleKind.Own) return;
            if (rule.Kind == RuleKind.Unknown && file.Kind != FileKind.Unknown) return;
            Node root = work.Roots[index];
            if (rule.Harvest)
            {
                CopyHarvest(root);
                return;
            }
            string label = work.Names.Count > 1 ? ", " + work.Names[index] : "";
            foreach (Node profile in root.Values.Where(v => v.IsTable))
            {
                Node main = profile.Table(mainKey), wide = main == null ? null : main.Table(SyncFolder.Wide);
                if (wide == null) continue;
                foreach (string other in order.Others) CopyWide(rule, wide, profile, other, label);
            }
        }

        // The main's account-wide section goes to the other account, except the parts that stay as they are there.
        void CopyWide(SyncRule rule, Node mainWide, Node profile, string other, string label)
        {
            string key = SyncFolder.Quote(other);
            Node account = profile.Get(key);
            if (account != null && !account.IsTable) return;
            Node old = account == null ? null : account.Get(SyncFolder.Wide), fresh = mainWide.Clone();
            foreach (string keep in rule.Keep.Select(SyncFolder.Quote))
            {
                Node own = old == null ? null : old.Get(keep);
                if (own == null) fresh.Remove(keep);
                else fresh.Set(keep, own.Clone());
            }
            if (Node.Same(fresh, old)) return;
            bool added = account == null;
            if (added) profile.Set(key, account = Node.NewTable());
            int gone = old != null && old.IsTable ? old.Keys.Count(k => fresh.Get(k) == null) : 0;
            account.Set(SyncFolder.Wide, fresh);
            notes.Add(other + label + ": " + Note(added, Different(fresh, old) + gone));
        }

        // HarvestMap keeps account.<name without @>. It only uses these settings when its own "account-wide
        // settings" option is on, so nothing is copied while the main has it off.
        void CopyHarvest(Node root)
        {
            Node accounts = root.Table("\"account\"");
            Node main = accounts == null ? null : accounts.Table(HarvestKey(order.Main));
            Node on = main == null ? null : main.Get("\"accountWideSettings\"");
            if (on == null || on.Raw != "true") return;
            foreach (string other in order.Others)
            {
                Node old = accounts.Get(HarvestKey(other));
                if (Node.Same(main, old)) continue;
                notes.Add(other + ": " + Note(old == null, Different(main, old)));
                accounts.Set(HarvestKey(other), main.Clone());
            }
        }

        static string HarvestKey(string account) { return SyncFolder.Quote(account.TrimStart('@')); }

        static int Different(Node fresh, Node old)
        {
            return fresh.Keys.Count(k => !Node.Same(fresh.Get(k), old == null ? null : old.Get(k)));
        }

        static string Note(bool added, int parts) { return added ? "added" : parts == 1 ? "1 part changed" : parts + " parts changed"; }
    }
}
