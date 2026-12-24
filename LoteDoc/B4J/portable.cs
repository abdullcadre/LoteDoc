// Objects\LoteDoc.exe: the whole program in one file, for the GitHub release.
// The first time, it puts the program in a folder called "LoteDoc Portable" beside itself, and opens it. After that it only opens it.
// The batches and templates stay in that folder (bin\Data), also when a newer version is opened in the same place.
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
    static int Main() {
        SetProcessDPIAware();
        Application.EnableVisualStyles();
        // A second click while the files are being written waits for the first one
        using (Mutex one = new Mutex(false, "LoteDocPortable")) {
            try { one.WaitOne(); } catch (AbandonedMutexException) { }
            try {
                string home = Home();
                string mark = Path.Combine(home, "portable.txt");
                // Different in every build, so a new file always replaces the program of an older one
                string build = typeof(Portable).Module.ModuleVersionId.ToString();
                if (!File.Exists(mark) || File.ReadAllText(mark).Trim() != build) {
                    Exception error = Unpack(home);
                    if (error != null) throw error;
                    File.WriteAllText(mark, build);
                }
                ProcessStartInfo start = new ProcessStartInfo(Path.Combine(home, "LoteDoc.exe"));
                start.WorkingDirectory = home;
                start.UseShellExecute = false;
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
                                using (FileStream file = new FileStream(to, FileMode.Create, FileAccess.Write))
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
