// Objects\<version>\LoteDoc.exe: the whole program in one file, for the GitHub release.
// The first time, it puts the program in a folder called "LoteDoc Portable" beside itself, and opens it. After that it only opens it.
// The batches and templates stay in that folder (bin\Data), also when a newer version is opened in the same place.
// LoteDoc.exe --update <process> <folder>: used by the Update button. Waits for that process to end and replaces the program in that folder.
// Compiled by brand-exe.ps1, which writes the version and adds app.zip.
using System;
using System.Diagnostics;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("LoteDoc")]
[assembly: AssemblyProduct("LoteDoc")]
[assembly: AssemblyCompany("Abdul Cadre Hassamo")]
[assembly: AssemblyVersion("0.0.0")]
[assembly: AssemblyFileVersion("0.0.0")]

static class Portable {
    [DllImport("user32.dll")]
    static extern bool SetProcessDPIAware();

    const string FOLDER = "LoteDoc Portable";
    static readonly bool pt = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "pt";
    static string T(string english, string portuguese) { return pt ? portuguese : english; }

    [STAThread]
    static int Main(string[] args) {
        SetProcessDPIAware();
        Application.EnableVisualStyles();
        // A second click while the files are being written waits for the first one
        using (Mutex one = new Mutex(false, "LoteDocPortable")) {
            try { one.WaitOne(); } catch (AbandonedMutexException) { }
            try {
                bool update = args.Length == 3 && args[0] == "--update";
                string home = update ? args[2] : Home();
                if (update) WaitFor(int.Parse(args[1]));
                // Two lines: the build, different every time, so that a new file always replaces the program of an older one;
                // and the version, so that an old file opened by mistake does not replace a newer program
                string mark = Path.Combine(home, "portable.txt");
                string build = typeof(Portable).Module.ModuleVersionId.ToString();
                Version mine = Assembly.GetExecutingAssembly().GetName().Version;
                string[] there = File.Exists(mark) ? File.ReadAllLines(mark) : new string[0];
                Version installed;
                bool newer = there.Length > 1 && Version.TryParse(there[1], out installed) && installed > mine;
                if (!newer && (there.Length == 0 || there[0].Trim() != build)) {
                    Exception error = Unpack(home);
                    if (error != null) throw error;
                    File.WriteAllText(mark, build + "\r\n" + mine);
                }
                ProcessStartInfo start = new ProcessStartInfo(Path.Combine(home, "LoteDoc.exe"));
                start.WorkingDirectory = home;
                start.UseShellExecute = false;
                // The Update button puts the new file here
                start.EnvironmentVariables["LOTEDOC_EXE"] = Application.ExecutablePath;
                Process.Start(start);
                return 0;
            } catch (Exception e) {
                MessageBox.Show(T("LoteDoc could not be opened. If it is already open, close it and try again.",
                    "Não foi possível abrir o LoteDoc. Se já estiver aberto, feche-o e tente de novo.") + "\n\n" + e.Message,
                    "LoteDoc", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return 1;
            } finally { one.ReleaseMutex(); }
        }
    }

    static void WaitFor(int process) {
        try {
            using (Process p = Process.GetProcessById(process)) p.WaitForExit(60000);
        } catch (Exception) { }  // Already closed
    }

    // Windows, or the antivirus, may hold a file for a moment after the program closes
    static FileStream Create(string path) {
        for (int i = 0; ; i++) {
            try {
                return new FileStream(path, FileMode.Create, FileAccess.Write);
            } catch (IOException) {
                if (i == 20) throw;
                Thread.Sleep(250);
            }
        }
    }

    // Beside this file; where Windows does not allow writing, in the user's own application folder
    static string Home() {
        string beside = Path.Combine(Path.GetDirectoryName(Application.ExecutablePath), FOLDER);
        try {
            Directory.CreateDirectory(beside);
            string test = Path.Combine(beside, "write.tmp");
            File.WriteAllText(test, "");
            File.Delete(test);
            return beside;
        } catch (Exception) {
            string own = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), FOLDER);
            Directory.CreateDirectory(own);
            return own;
        }
    }

    static Exception Unpack(string home) {
        Exception error = null;
        bool done = false;
        using (Form f = new Form())
        using (Label text = new Label())
        using (ProgressBar bar = new ProgressBar()) {
            float s = f.CreateGraphics().DpiX / 96f;
            f.Text = "LoteDoc";
            f.FormBorderStyle = FormBorderStyle.FixedDialog;
            f.ControlBox = false;
            f.StartPosition = FormStartPosition.CenterScreen;
            f.ClientSize = new Size((int)(360 * s), (int)(92 * s));
            f.BackColor = Color.White;
            f.Font = new Font("Segoe UI", 10f);
            try { f.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch (Exception) { }
            text.Text = T("Preparing LoteDoc. This only happens once.", "A preparar o LoteDoc. Só acontece uma vez.");
            text.SetBounds((int)(20 * s), (int)(18 * s), (int)(320 * s), (int)(24 * s));
            bar.SetBounds((int)(20 * s), (int)(52 * s), (int)(320 * s), (int)(14 * s));
            f.Controls.Add(text);
            f.Controls.Add(bar);
            f.FormClosing += delegate(object o, FormClosingEventArgs e) { if (!done && e.CloseReason == CloseReason.UserClosing) e.Cancel = true; };
            f.Shown += delegate {
                Thread t = new Thread(delegate() {
                    try {
                        using (Stream app = Assembly.GetExecutingAssembly().GetManifestResourceStream("app.zip"))
                        using (ZipArchive zip = new ZipArchive(app, ZipArchiveMode.Read)) {
                            int n = 0, shown = 0;
                            foreach (ZipArchiveEntry entry in zip.Entries) {
                                string to = Path.Combine(home, entry.FullName.Replace('/', Path.DirectorySeparatorChar));
                                Directory.CreateDirectory(Path.GetDirectoryName(to));
                                using (Stream from = entry.Open())
                                using (FileStream file = Create(to))
                                    from.CopyTo(file, 81920);
                                int percent = ++n * 100 / zip.Entries.Count;
                                if (percent != shown) { shown = percent; f.BeginInvoke((MethodInvoker)delegate { bar.Value = percent; }); }
                            }
                        }
                    } catch (Exception e) { error = e; }
                    f.BeginInvoke((MethodInvoker)delegate { done = true; f.Close(); });
                });
                t.IsBackground = true;
                t.Start();
            };
            Application.Run(f);
        }
        return error;
    }
}
