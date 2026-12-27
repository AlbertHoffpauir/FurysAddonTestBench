// An optional personal list of other programs to start from the window. It is a plain text file in the Windows
// user's own app folder, never in the shared folder: %LOCALAPPDATA%\Fury's Tools\my-programs.txt, one program per
// line, "Name<TAB>full path". Nothing about it goes into the log or into Copy details for help.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using FurysAddonChecker;

namespace FurysTools
{
    sealed class PersonalProgram
    {
        public string Name, Path;
    }

    static class PersonalList
    {
        // The tests put their own folder in the FURYS_TOOLS_DATA variable.
        static string FilePath
        {
            get
            {
                string own = Environment.GetEnvironmentVariable("FURYS_TOOLS_DATA");
                string folder = !string.IsNullOrEmpty(own) ? own
                    : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Fury's Tools");
                return Path.Combine(folder, "my-programs.txt");
            }
        }

        public static bool Exists { get { return File.Exists(FilePath); } }

        public static List<PersonalProgram> Read()
        {
            if (!Exists) return new List<PersonalProgram>();
            return File.ReadAllLines(FilePath, Encoding.UTF8)
                .Select(line => line.Split('\t'))
                .Where(parts => parts.Length >= 2 && parts[0].Trim() != "" && parts[1].Trim() != "")
                .Select(parts => new PersonalProgram { Name = parts[0].Trim(), Path = parts[1].Trim().Trim('"') })
                .OrderBy(p => p.Name, StringComparer.CurrentCultureIgnoreCase)
                .ToList();
        }

        public static void Write(IEnumerable<PersonalProgram> programs)
        {
            Helper.WriteFile(FilePath, string.Concat(programs.Select(p => p.Name + "\t" + p.Path + "\r\n")));
        }
    }
}
