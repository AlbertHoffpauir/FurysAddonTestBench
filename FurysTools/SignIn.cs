// "Start when I sign in to Windows": a line under Run in the registry of this Windows user, which starts the copy
// without a window (Background.cs). Off until you turn it on. Windows lists it under Settings > Apps > Startup, where
// it can be turned off too. (The Microsoft Store version has Store/SignIn.cs in this file's place.)
using System;
using Microsoft.Win32;

namespace FurysTools
{
    static class SignIn
    {
        const string Key = @"Software\Microsoft\Windows\CurrentVersion\Run";

        static string Command { get { return "\"" + Places.InstalledProgram + "\" " + ByItself.Argument; } }

        public static bool IsOn
        {
            get
            {
                using (RegistryKey key = Registry.CurrentUser.OpenSubKey(Key))
                {
                    return key != null && string.Equals(key.GetValue(Program.Title) as string, Command, StringComparison.OrdinalIgnoreCase);
                }
            }
        }

        public static void Switch(bool on)
        {
            if (on) ByItself.NeedsProgram("Starting at sign-in");
            using (RegistryKey key = Registry.CurrentUser.CreateSubKey(Key))
            {
                if (on) key.SetValue(Program.Title, Command);
                else key.DeleteValue(Program.Title, false);
            }
        }
    }
}
