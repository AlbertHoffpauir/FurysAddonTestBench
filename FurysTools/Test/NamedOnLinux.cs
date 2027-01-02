// Only for tests on Linux with mono, never in a build that goes out: a stand-in for Named.cs, because mono can't open
// a mutex or an event by name. Build with:  dotnet build -c Release -p:TestNamed=Test/NamedOnLinux.cs -o <folder>
// A mutex is a file with the holder's process number, an event is a file that Set makes and Wait takes away.
using System;
using System.Diagnostics;
using System.IO;
using System.Threading;

namespace FurysTools
{
    static class Named
    {
        public static string File(string name) { return Path.Combine(Path.GetTempPath(), "furys-tools-test-" + name); }

        public static IDisposable Hold(string name, out bool first)
        {
            first = !Held(name);
            return first ? new Holder(File(name)) : null;
        }

        public static bool Held(string name)
        {
            try { return Directory.Exists("/proc/" + System.IO.File.ReadAllText(File(name)).Trim()); }
            catch (IOException) { return false; }
        }

        public static IDisposable Lock(string name, int milliseconds)
        {
            string file = File(name) + ".lock";
            for (int waited = 0; waited <= milliseconds; waited += 50)
            {
                try
                {
                    using (var made = new FileStream(file, FileMode.CreateNew))
                    {
                        byte[] id = System.Text.Encoding.ASCII.GetBytes(Process.GetCurrentProcess().Id.ToString());
                        made.Write(id, 0, id.Length);
                    }
                    return new Holder(file, false);
                }
                catch (IOException)
                {
                    try { if (!Directory.Exists("/proc/" + System.IO.File.ReadAllText(file).Trim())) System.IO.File.Delete(file); }
                    catch (IOException) { }
                    Thread.Sleep(50);
                }
            }
            return null;
        }

        public static bool Set(string name)
        {
            if (!System.IO.File.Exists(File(name) + ".waits")) return false;
            System.IO.File.WriteAllText(File(name) + ".set", "");
            return true;
        }

        sealed class Holder : IDisposable
        {
            readonly string file;

            public Holder(string path, bool write = true)
            {
                file = path;
                if (write) System.IO.File.WriteAllText(file, Process.GetCurrentProcess().Id.ToString());
            }

            public void Dispose() { System.IO.File.Delete(file); }
        }
    }

    sealed class Signal : IDisposable
    {
        readonly string file;

        public Signal(string name)
        {
            file = Named.File(name);
            File.Delete(file + ".set");
            File.WriteAllText(file + ".waits", "");
        }

        public bool Wait(int milliseconds) { return Wait(TimeSpan.FromMilliseconds(milliseconds)); }

        public bool Wait(TimeSpan time)
        {
            DateTime until = DateTime.UtcNow + time;
            do
            {
                if (File.Exists(file + ".set"))
                {
                    File.Delete(file + ".set");
                    return true;
                }
                if (time > TimeSpan.Zero) Thread.Sleep(100);
            }
            while (DateTime.UtcNow < until);
            return false;
        }

        public void Dispose() { File.Delete(file + ".waits"); }
    }
}
