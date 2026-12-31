// Windows' named mutexes and events: how the copies of this program see each other and tell each other to stop.
// (For tests on Linux, Test/NamedOnLinux.cs takes this file's place: mono can't open them by name.)
using System;
using System.Threading;

namespace FurysTools
{
    static class Named
    {
        // Held until it is disposed. first: nobody else holds it.
        public static IDisposable Hold(string name, out bool first) { return new Mutex(false, name, out first); }

        public static bool Held(string name)
        {
            Mutex other;
            if (!Mutex.TryOpenExisting(name, out other)) return false;
            other.Dispose();
            return true;
        }

        // Sets a signal someone waits for. False when nobody has it.
        public static bool Set(string name)
        {
            EventWaitHandle signal;
            if (!EventWaitHandle.TryOpenExisting(name, out signal)) return false;
            using (signal) signal.Set();
            return true;
        }
    }

    // A signal to wait for. One Set ends one Wait.
    sealed class Signal : IDisposable
    {
        readonly EventWaitHandle handle;

        public Signal(string name) { handle = new EventWaitHandle(false, EventResetMode.AutoReset, name); }

        // True when it was set within that time.
        public bool Wait(TimeSpan time) { return handle.WaitOne(time); }
        public bool Wait(int milliseconds) { return handle.WaitOne(milliseconds); }

        public void Dispose() { handle.Dispose(); }
    }
}
