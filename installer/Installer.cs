using System;
using System.Diagnostics;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;

internal sealed class Installer : Form
{
    private const string AppName = "Pukey Access";
    private readonly ComboBox language;
    private readonly Button primary;
    private readonly Button back;
    private readonly Label status;
    private readonly AccessibleProgressBar progress;
    private bool english = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName != "pt";
    private bool choosingLanguage = true;
    private bool installing;
    private bool finished;

    [STAThread]
    private static void Main()
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new Installer());
    }

    private Installer()
    {
        StartPosition = FormStartPosition.CenterScreen;
        AutoScaleMode = AutoScaleMode.Font;
        ClientSize = new Size(470, 185);
        MinimumSize = Size;
        MaximizeBox = false;

        var layout = new TableLayoutPanel
        {
            Dock = DockStyle.Fill,
            Padding = new Padding(16),
            ColumnCount = 1,
            RowCount = 4
        };
        layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        status = new Label
        {
            Dock = DockStyle.Fill
        };
        language = new ComboBox
        {
            Dock = DockStyle.Top,
            DropDownStyle = ComboBoxStyle.DropDownList,
            TabIndex = 0
        };
        language.Items.AddRange(new object[] { "Português (Brasil)", "English" });
        language.SelectedIndex = english ? 1 : 0;
        progress = new AccessibleProgressBar
        {
            Dock = DockStyle.Fill,
            Height = 16,
            Style = ProgressBarStyle.Continuous,
            Minimum = 0,
            Maximum = 100,
            Visible = false
        };
        var buttons = new FlowLayoutPanel
        {
            AutoSize = true,
            Dock = DockStyle.Fill,
            FlowDirection = FlowDirection.RightToLeft,
            WrapContents = false,
            TabIndex = 1
        };
        primary = new Button
        {
            AutoSize = true,
            Padding = new Padding(8, 3, 8, 3),
            TabIndex = 1
        };
        back = new Button
        {
            AutoSize = true,
            Padding = new Padding(8, 3, 8, 3),
            TabIndex = 0
        };
        primary.Click += PrimaryClick;
        back.Click += delegate { ShowLanguagePage(); };
        language.SelectedIndexChanged += delegate
        {
            english = language.SelectedIndex == 1;
            UpdateLanguagePage();
        };
        buttons.Controls.Add(primary);
        buttons.Controls.Add(back);
        layout.Controls.Add(status, 0, 0);
        layout.Controls.Add(language, 0, 1);
        layout.Controls.Add(progress, 0, 2);
        layout.Controls.Add(buttons, 0, 3);
        Controls.Add(layout);
        AcceptButton = primary;
        ShowLanguagePage();
        Shown += delegate { language.Focus(); };
    }

    private string L(string en, string pt)
    {
        return english ? en : pt;
    }

    private void UpdateLanguagePage()
    {
        Text = AppName + L(" Installer — Language", " — Instalador — Idioma");
        status.Text = L("Choose the installer language with the arrow keys. Select Next to continue.",
            "Escolha o idioma do instalador com as setas. Selecione Avançar para continuar.");
        language.AccessibleName = L("Installer language", "Idioma do instalador");
        primary.Text = L("&Next", "&Avançar");
    }

    private void ShowLanguagePage()
    {
        choosingLanguage = true;
        language.Visible = true;
        back.Visible = false;
        UpdateLanguagePage();
        language.Focus();
    }

    private void ShowInstallPage()
    {
        choosingLanguage = false;
        language.Visible = false;
        Text = AppName + L(" Installer — Ready to install", " — Instalador — Pronto para instalar");
        status.Text = L("Close the game before continuing. The installer will find the game in Steam and download the latest version of Pukey Access.",
            "Feche o jogo antes de continuar. O instalador localizará o jogo na Steam e baixará a versão mais recente do Pukey Access.");
        progress.AccessibleName = L("Installation progress", "Progresso da instalação");
        primary.Text = L("&Download and install", "&Baixar e instalar");
        back.Text = L("&Back", "&Voltar");
        back.Visible = true;
        primary.Focus();
    }

    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        e.Cancel = installing && e.CloseReason == CloseReason.UserClosing;
        base.OnFormClosing(e);
    }

    private async void PrimaryClick(object sender, EventArgs e)
    {
        if (choosingLanguage)
        {
            ShowInstallPage();
            return;
        }
        if (finished)
        {
            Close();
            return;
        }

        installing = true;
        primary.Enabled = false;
        back.Enabled = false;
        progress.Visible = true;
        progress.SetProgress(0);
        status.Text = L("Checking GitHub and installing the latest version…",
            "Consultando o GitHub e instalando a versão mais recente…");

        string message;
        bool succeeded = false;
        try
        {
            var updates = new Progress<Tuple<int, string>>(update =>
            {
                if (!installing) return;
                status.Text = update.Item2;
                progress.SetProgress(update.Item1);
            });
            var result = await Task.Run(() => RunInstallation(english, null, updates));
            succeeded = result.Item1 == 0;
            message = result.Item2.Trim();
            if (message.Length == 0)
            {
                message = succeeded
                    ? L("Pukey Access is ready. Open the game in Steam with NVDA running.",
                        "O Pukey Access está pronto. Abra o jogo pela Steam com o NVDA ativo.")
                    : L("The installer stopped with exit code " + result.Item1 + ".",
                        "O instalador terminou com o código " + result.Item1 + ".");
            }
        }
        catch (Exception error)
        {
            message = error.Message;
        }

        installing = false;
        finished = succeeded;
        if (succeeded) progress.SetProgress(100);
        progress.Visible = succeeded;
        status.Text = message;
        primary.Text = succeeded ? L("&Close", "&Fechar") : L("&Try again", "&Tentar novamente");
        primary.Enabled = true;
        back.Enabled = true;
        back.Visible = !succeeded;
        MessageBox.Show(this, message, Text, MessageBoxButtons.OK,
            succeeded ? MessageBoxIcon.Information : MessageBoxIcon.Error);
        primary.Focus();
    }

    private sealed class AccessibleProgressBar : ProgressBar
    {
        public void SetProgress(int value)
        {
            if (Value == value) return;
            Value = value;
            AccessibilityNotifyClients(AccessibleEvents.ValueChange, -1);
        }
    }

    internal static Tuple<int, string> RunInstallation(bool english, string gameRoot,
        IProgress<Tuple<int, string>> updates = null)
    {
        string work = Path.Combine(Path.GetTempPath(), "PukeyAccessInstaller-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(work);
        try
        {
            foreach (string name in new[] { "Update.ps1", "Install.ps1" })
            {
                using (var source = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream(name)))
                    File.WriteAllText(Path.Combine(work, name), source.ReadToEnd(), new UTF8Encoding(true));
            }

            const string command = "[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false); " +
                "& $env:PUKEY_ACCESS_UPDATE_SCRIPT -GameRoot $env:PUKEY_ACCESS_GAME_ROOT " +
                "-English:($env:PUKEY_ACCESS_LANGUAGE -eq 'en') -ForInstaller; exit $LASTEXITCODE";
            string encoded = Convert.ToBase64String(Encoding.Unicode.GetBytes(command));
            string powershell = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
            var start = new ProcessStartInfo(powershell, "-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand " + encoded)
            {
                CreateNoWindow = true,
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                StandardOutputEncoding = Encoding.UTF8,
                StandardErrorEncoding = Encoding.UTF8
            };
            start.EnvironmentVariables["PUKEY_ACCESS_UPDATE_SCRIPT"] = Path.Combine(work, "Update.ps1");
            start.EnvironmentVariables["PUKEY_ACCESS_GAME_ROOT"] = gameRoot ?? "";
            start.EnvironmentVariables["PUKEY_ACCESS_LANGUAGE"] = english ? "en" : "pt";
            using (Process process = Process.Start(start))
            {
                Task<string> errors = process.StandardError.ReadToEndAsync();
                var output = new StringBuilder();
                string line;
                while ((line = process.StandardOutput.ReadLine()) != null)
                {
                    string[] parts = line.Split(new[] { '\t' }, 3);
                    int percent;
                    if (parts.Length == 3 && parts[0] == "PUKEY_PROGRESS" &&
                        int.TryParse(parts[1], out percent) && percent >= 0 && percent <= 100)
                    {
                        if (updates != null) updates.Report(Tuple.Create(percent, parts[2]));
                    }
                    else output.AppendLine(line);
                }
                process.WaitForExit();
                string message = output.ToString().Trim();
                if (message.Length == 0 && process.ExitCode != 0) message = errors.Result.Trim();
                return Tuple.Create(process.ExitCode, message);
            }
        }
        finally
        {
            Directory.Delete(work, true);
        }
    }
}
