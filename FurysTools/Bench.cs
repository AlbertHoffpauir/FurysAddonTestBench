// What the Addon Test Bench's own Program.cs gives its window. That file is not part of this program, because
// this program has its own start.
namespace FurysAddonChecker
{
    static class Program
    {
        public const string Title = "Fury's Addon Test Bench";
        // The checker's own number. The in-game addon compares it to tell when newer checks are out, and fix lists show it.
        public const string Version = "1.7.3";
    }
}
