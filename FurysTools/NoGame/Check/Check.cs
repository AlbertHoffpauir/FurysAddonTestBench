// Runs the no-game test without its window, for check.py.   Check <AddOns folder> <addon folder>...
using System;
using System.IO;
using System.Linq;
using System.Threading;

namespace FurysTools
{
    static class Check
    {
        static int Main(string[] args)
        {
            if (!NoGame.HasCode) NoGame.GetCode(Console.Error.WriteLine, CancellationToken.None);
            foreach (string folder in args.Skip(1))
            {
                string name = Path.GetFileName(folder.TrimEnd('/'));
                try
                {
                    RunResult r = NoGameRun.Test(folder.TrimEnd('/'), args[0], t => { }, CancellationToken.None);
                    foreach (StepResult s in r.Steps)
                    {
                        foreach (Finding f in s.Found.Concat(s.Along)) Console.WriteLine(string.Join("\t", name, s.Step.Title, f.Kind, f.Times, f.Where, f.Text.Replace("\n", " ")));
                        foreach (string gap in s.NotTested) Console.WriteLine(string.Join("\t", name, s.Step.Title, "gap", 1, "", gap.Replace("\n", " ")));
                        if (s.Stopped != null) Console.WriteLine(string.Join("\t", name, s.Step.Title, "stopped", 1, "", s.Stopped.Replace("\n", " ")));
                    }
                    Console.WriteLine(name + "\tRESULT\t" + r.Summary);
                }
                catch (ToolProblem p) { Console.WriteLine(name + "\tRESULT\t" + p.Message.Replace("\n", " ")); }
            }
            return 0;
        }
    }
}
