// The folders everything lives in, the choices, and the log.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text;
using FurysAddonChecker;

namespace FurysTools
{
    // Where the tools write. The self test sends all of it to its own folder.
    sealed class Places
    {
        public string EsoFolder, Desktop;

        public static Places Default()
        {
            return new Places { EsoFolder = Eso, Desktop = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory) };
        }

        // Documents\Elder Scrolls Online, also when Documents sits in OneDrive.
        // The tests put their own folder in the FURYS_TOOLS_ESO variable.
        public static string Eso
        {
            get
            {
                string own = Environment.GetEnvironmentVariable("FURYS_TOOLS_ESO");
                if (!string.IsNullOrEmpty(own)) return own;
                string addOns = Helper.FindAddOns();
                if (addOns != "") return Path.GetDirectoryName(Path.GetDirectoryName(addOns));
                return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments), "Elder Scrolls Online");
            }
        }

        // The shared folder: the same place for everyone.
        public static string Shared { get { return Path.Combine(Eso, "Fury's Tools"); } }
        public static string SharedProgram { get { return Path.Combine(Shared, "FurysTools.exe"); } }

        static readonly string[] Servers = { "live", "liveeu" };

        // An addon's saved data in the NA and the EU game folder.
        public static List<string> SavedData(string addon)
        {
            return Servers.Select(s => Path.Combine(Eso, s, "SavedVariables", addon + ".lua")).ToList();
        }

        public static bool HasAddon(string addon)
        {
            return Servers.Concat(new[] { "pts" }).Any(s => Directory.Exists(Path.Combine(Eso, s, "AddOns", addon)));
        }

        // The game folder that has the addon.
        public static string GameFolder(string addon)
        {
            return Servers.Select(s => Path.Combine(Eso, s)).FirstOrDefault(f => Directory.Exists(Path.Combine(f, "AddOns", addon))) ?? Path.Combine(Eso, "live");
        }

        // Opens a file, folder or web page the way Windows does when you double-click it.
        public static void Open(string target)
        {
            using (Process.Start(new ProcessStartInfo(target) { UseShellExecute = true })) { }
        }
    }

    // What the player turned on. Nothing is on until they click.
    sealed class Choices
    {
        public readonly HashSet<string> On = new HashSet<string>();
        public bool SetUpAsked, StartMenuDone, UpdateByItself;

        public const string FileName = "choices.json";

        static string FilePath { get { return Path.Combine(Places.Shared, FileName); } }

        // Missing or broken = nothing turned on.
        public static Choices Read()
        {
            var c = new Choices();
            try
            {
                if (!File.Exists(FilePath)) return c;
                var d = Json.Parse(File.ReadAllText(FilePath, Encoding.UTF8)) as Dictionary<string, object>;
                if (d == null) return c;
                foreach (string id in Json.List(d, "on").OfType<string>()) c.On.Add(id);
                c.SetUpAsked = Flag(d, "setUpAsked");
                c.StartMenuDone = Flag(d, "startMenuDone");
                c.UpdateByItself = Flag(d, "updateByItself");
            }
            catch (Exception) { return new Choices(); }
            return c;
        }

        static bool Flag(Dictionary<string, object> d, string key)
        {
            object value;
            return d.TryGetValue(key, out value) && value is bool && (bool)value;
        }

        static string Line(string key, bool value) { return ",\r\n  " + Json.Quote(key) + ": " + (value ? "true" : "false"); }

        public void Save()
        {
            string on = string.Join(", ", On.OrderBy(id => id, StringComparer.Ordinal).Select(Json.Quote));
            Helper.WriteFile(FilePath, "{\r\n  \"on\": [" + on + "]" + Line("setUpAsked", SetUpAsked) + Line("startMenuDone", StartMenuDone) +
                Line("updateByItself", UpdateByItself) + "\r\n}\r\n");
        }
    }

    // log.txt in the shared folder: what ran and what went wrong. It keeps its newest 500 lines once it passes 200 KB.
    static class ToolLog
    {
        public const string Own = "log.txt";
        const int MaxBytes = 204800, KeepLines = 500;

        static string FilePath { get { return Path.Combine(Places.Shared, Own); } }

        public static void Add(string text) { AddTo(Own, text); }

        // Adds a line to a log in the shared folder.
        public static void AddTo(string name, string text)
        {
            string file = Path.Combine(Places.Shared, name);
            try
            {
                Directory.CreateDirectory(Places.Shared);
                if (File.Exists(file) && new FileInfo(file).Length > MaxBytes)
                {
                    string[] old = File.ReadAllLines(file);
                    File.WriteAllLines(file, old.Skip(Math.Max(0, old.Length - KeepLines)));
                }
                File.AppendAllText(file, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss  ") + text + "\r\n", Helper.Utf8);
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }

        public static IEnumerable<string> Newest(int lines)
        {
            try
            {
                if (!File.Exists(FilePath)) return new string[0];
                string[] all = File.ReadAllLines(FilePath);
                return all.Skip(Math.Max(0, all.Length - lines));
            }
            catch (IOException) { return new[] { "(log.txt is in use)" }; }
        }
    }
}
