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

        // Waits until no other copy is inside the same lock, at most that long, and keeps the others out until it is disposed.
        public static IDisposable Lock(string name, int milliseconds) { return new Locked(name, milliseconds); }

        sealed class Locked : IDisposable
        {
            readonly Mutex mutex;
            readonly bool mine;

            public Locked(string name, int milliseconds)
            {
                mutex = new Mutex(false, name);
                try { mine = mutex.WaitOne(milliseconds); }
                catch (AbandonedMutexException) { mine = true; }   // the copy that had it ended without letting go
            }

            public void Dispose()
            {
                if (mine) mutex.ReleaseMutex();
                mutex.Dispose();
            }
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
