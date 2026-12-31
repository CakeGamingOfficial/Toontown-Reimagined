using System;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

// Every build gets a higher number by itself. That is how a launcher knows that the
// one in a release is newer.
[assembly: AssemblyVersion("2.0.*")]
[assembly: AssemblyTitle("Toontown Reimagined Launcher")]
[assembly: AssemblyDescription("Downloads, updates and starts Toontown Reimagined.")]
[assembly: AssemblyCompany("Toontown Reimagined")]
[assembly: AssemblyProduct("Toontown Reimagined")]

namespace ToontownLauncher
{
    static class Program
    {
        [STAThread]
        static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            try
            {
                Application.Run(new MainForm());
            }
            catch (Exception ex)
            {
                File.WriteAllText(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "launcher-error.txt"), ex.ToString());
                MessageBox.Show(ex.Message, "Toontown Launcher");
            }
        }
    }
}
