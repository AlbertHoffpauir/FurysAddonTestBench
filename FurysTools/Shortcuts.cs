// The Start menu entry and the desktop shortcut. Both start the copy that is set up on this PC, so they still work after an update.
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
using System.Text;

namespace FurysTools
{
    static class Shortcuts
    {
        const string FileName = Program.Title + ".lnk";

        // Windows remembers a program's picture by its path and keeps showing the old one after an update. Asking for the
        // icon by its own number, and telling Windows that icons changed, makes it look again.
        const int ProgramIcon = -32512;           // the number the compiler gives <ApplicationIcon>
        const int IconsChanged = 0x08000000;      // SHCNE_ASSOCCHANGED

        public static string StartMenu { get { return In(Environment.SpecialFolder.Programs); } }
        public static string Desktop { get { return In(Environment.SpecialFolder.DesktopDirectory); } }

        static string In(Environment.SpecialFolder folder) { return Path.Combine(Environment.GetFolderPath(folder), FileName); }

        public static void Add(string file)
        {
            object link = new ShellLink();
            try
            {
                var shell = (IShellLink)link;
                shell.SetPath(Places.InstalledProgram);
                shell.SetWorkingDirectory(Places.ProgramFolder);
                shell.SetDescription("Every Windows tool for Fury's addons in one place");
                shell.SetIconLocation(Places.InstalledProgram, ProgramIcon);
                ((IPersistFile)link).Save(file, true);
            }
            finally { Marshal.ReleaseComObject(link); }
            SHChangeNotify(IconsChanged, 0, IntPtr.Zero, IntPtr.Zero);
        }

        [DllImport("shell32.dll")]
        static extern void SHChangeNotify(int what, uint flags, IntPtr item1, IntPtr item2);

        // Windows' own shortcut maker. The methods must stay in this order: Windows finds them by their place.
        [ComImport, Guid("00021401-0000-0000-C000-000000000046")]
        class ShellLink { }

        [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("000214F9-0000-0000-C000-000000000046")]
        interface IShellLink
        {
            void GetPath([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder file, int size, IntPtr data, uint flags);
            void GetIDList(out IntPtr list);
            void SetIDList(IntPtr list);
            void GetDescription([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder text, int size);
            void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string text);
            void GetWorkingDirectory([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder folder, int size);
            void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string folder);
            void GetArguments([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder arguments, int size);
            void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string arguments);
            void GetHotkey(out short key);
            void SetHotkey(short key);
            void GetShowCmd(out int how);
            void SetShowCmd(int how);
            void GetIconLocation([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder file, int size, out int index);
            void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string file, int index);
            void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string file, uint reserved);
            void Resolve(IntPtr window, uint flags);
            void SetPath([MarshalAs(UnmanagedType.LPWStr)] string file);
        }
    }
}
