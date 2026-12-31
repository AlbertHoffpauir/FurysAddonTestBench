// Windows' Task Scheduler, as far as the tools need it.
using System;

namespace FurysTools
{
    static class Scheduler
    {
        public static dynamic Folder()
        {
            dynamic service = Activator.CreateInstance(Type.GetTypeFromProgID("Schedule.Service", true));
            service.Connect();
            return service.GetFolder("\\");
        }

        // The program a task starts, or null when there is no such task.
        public static string Starts(string name)
        {
            try { return (string)Folder().GetTask(name).Definition.Actions[1].Path; }
            catch (Exception) { return null; }
        }

        // True when the task starts a copy of this program (its other version), not a script.
        public static bool StartsFurysTools(string name)
        {
            string program = (Starts(name) ?? "").Trim('"');
            return program.EndsWith("\\FurysTools.exe", StringComparison.OrdinalIgnoreCase);
        }

        // Takes the task away and lets what it started run on.
        public static void Remove(string name) { Folder().DeleteTask(name, 0); }

        public static void Delete(string name)
        {
            if (Starts(name) == null) return;
            dynamic folder = Folder();
            folder.GetTask(name).Stop(0);
            folder.DeleteTask(name, 0);
        }
    }
}
