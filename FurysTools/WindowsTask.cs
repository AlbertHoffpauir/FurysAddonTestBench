// Tasks in Windows' Task Scheduler, for the tools that run by themselves. They belong to this Windows user only, need
// no administrator, and start the copy of Fury's Tools in the shared folder.
using System;
using System.IO;
using System.Security;
using System.Threading;

namespace FurysTools
{
    sealed class WindowsTask
    {
        public string Name, About, ToolId;
        public string Every = "";        // extra trigger XML; every task starts at sign-in
        public string Limit = "PT0S";    // no time limit

        static dynamic Folder()
        {
            dynamic service = Activator.CreateInstance(Type.GetTypeFromProgID("Schedule.Service", true));
            service.Connect();
            return service.GetFolder("\\");
        }

        // The program it starts, or null when there is no such task.
        string Starts
        {
            get
            {
                try { return (string)Folder().GetTask(Name).Definition.Actions[1].Path; }
                catch (Exception) { return null; }
            }
        }

        public bool Exists { get { return Starts != null; } }
        public bool IsOurs { get { return SyncFolder.Same(Starts, Places.SharedProgram); } }

        // The script versions use the same task names, so there is never one of each.
        public bool IsOlder
        {
            get
            {
                string program = Starts;
                return program != null && !SyncFolder.Same(program, Places.SharedProgram);
            }
        }

        // Adds the task, or puts it in the older one's place.
        public void Save()
        {
            const int CreateOrUpdate = 6, SignedInUser = 3;
            Folder().RegisterTask(Name, Text(), CreateOrUpdate, null, null, SignedInUser, null);
        }

        public static void NeedsSharedProgram(string tool)
        {
            if (File.Exists(Places.SharedProgram)) return;
            throw new ToolProblem(tool + " starts the copy of Fury's Tools in its own folder. Click Set it up first.");
        }

        public void Start() { Folder().GetTask(Name).Run(null); }

        // Windows takes a moment to notice that a program ended.
        public void WaitUntilEnded()
        {
            const int Running = 4;
            for (int i = 0; i < 50 && (int)Folder().GetTask(Name).State == Running; i++) Thread.Sleep(100);
        }

        public void Delete()
        {
            if (!Exists) return;
            dynamic folder = Folder();
            folder.GetTask(Name).Stop(0);
            folder.DeleteTask(Name, 0);
        }

        string Text()
        {
            string user = SecurityElement.Escape(Environment.UserDomainName + "\\" + Environment.UserName);
            return "<Task version=\"1.2\" xmlns=\"http://schemas.microsoft.com/windows/2004/02/mit/task\">" +
                "<RegistrationInfo><Description>" + SecurityElement.Escape(About) + "</Description></RegistrationInfo>" +
                "<Triggers>" + Every + "<LogonTrigger><UserId>" + user + "</UserId></LogonTrigger></Triggers>" +
                "<Principals><Principal id=\"Author\"><UserId>" + user + "</UserId><LogonType>InteractiveToken</LogonType>" +
                "<RunLevel>LeastPrivilege</RunLevel></Principal></Principals>" +
                "<Settings><MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>" +
                "<DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries><StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>" +
                "<ExecutionTimeLimit>" + Limit + "</ExecutionTimeLimit></Settings>" +
                "<Actions Context=\"Author\"><Exec><Command>" + SecurityElement.Escape(Places.SharedProgram) + "</Command>" +
                "<Arguments>-Tool " + ToolId + "</Arguments>" +
                "<WorkingDirectory>" + SecurityElement.Escape(Places.Shared) + "</WorkingDirectory></Exec></Actions></Task>";
        }
    }
}
