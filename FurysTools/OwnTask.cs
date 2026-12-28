// A tool that runs by itself: a task in Windows' Task Scheduler. It belongs to this Windows user only, needs no
// administrator, and starts the copy of Fury's Tools in the shared folder. (The Microsoft Store version has
// Store/OwnTask.cs in this file's place.)
using System;
using System.IO;
using System.Security;
using System.Threading;

namespace FurysTools
{
    sealed class OwnTask
    {
        public string Name, About, ToolId;
        public string Every = "";        // extra trigger XML; every task starts at sign-in
        public string Limit = "PT0S";    // no time limit

        public bool IsOurs { get { return SyncFolder.Same(Scheduler.Starts(Name), Places.SharedProgram); } }

        // The script versions use the same task names, so there is never one of each.
        public bool IsOlder
        {
            get
            {
                string program = Scheduler.Starts(Name);
                return program != null && !SyncFolder.Same(program, Places.SharedProgram);
            }
        }

        // Adds the task, or puts it in the older one's place.
        public void Save()
        {
            const int CreateOrUpdate = 6, SignedInUser = 3;
            Scheduler.Folder().RegisterTask(Name, Text(), CreateOrUpdate, null, null, SignedInUser, null);
        }

        public static void NeedsSharedProgram(string tool)
        {
            if (File.Exists(Places.SharedProgram)) return;
            throw new ToolProblem(tool + " starts the copy of Fury's Tools in its own folder. Click Set it up first.");
        }

        public void Start() { Scheduler.Folder().GetTask(Name).Run(null); }

        // Windows takes a moment to notice that a program ended.
        public void WaitUntilEnded()
        {
            const int Running = 4;
            for (int i = 0; i < 50 && (int)Scheduler.Folder().GetTask(Name).State == Running; i++) Thread.Sleep(100);
        }

        public void Delete() { Scheduler.Delete(Name); }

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
