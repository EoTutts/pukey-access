using System;
using System.Diagnostics;
using System.IO;
using System.IO.Pipes;
using System.Runtime.InteropServices;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

internal static class Program
{
    private const string PipeName = "PukeyGoddessAccess-v1";
    private const string GameProcess = "PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping";
    private const int MaxPacket = 4096;
    private static readonly UTF8Encoding Utf8 = new UTF8Encoding(false, true);
    private static Stopwatch lastSpeech;
    private static AudioCues audio;

    private static int Main(string[] args)
    {
        try
        {
#if !WINDOWLESS
            Console.OutputEncoding = new UTF8Encoding(false);
#endif
            if (args.Length == 1 && (args[0] == "--check" || args[0] == "--test"))
            {
                uint status = Nvda.TestIfRunning();
                Console.WriteLine("NVDA Controller Client: " + status);
                if (status == 0 && args[0] == "--test")
                {
                    status = Speak("Pukey Access. Teste de fala e braille.", false);
                }
                return status == 0 ? 0 : 1;
            }

            bool trace = Array.IndexOf(args, "--trace") >= 0;
            bool followGame = Array.IndexOf(args, "--follow-game") >= 0;
#if WINDOWLESS
            // The game launches the windowless executable directly, without a console.
            followGame = true;
#endif
            foreach (string arg in args)
            {
                if (arg != "--trace" && arg != "--follow-game")
                {
                    Console.Error.WriteLine("Opções / Options: --check, --test, --trace, --follow-game");
                    return 2;
                }
            }
            return Serve(trace, followGame);
        }
        catch (Exception error)
        {
            Console.Error.WriteLine(error.Message);
            return 1;
        }
    }

    private static int Serve(bool trace, bool followGame)
    {
        bool ownsMutex;
        using (var singleton = new Mutex(true, "Local\\" + PipeName, out ownsMutex))
        {
            if (!ownsMutex) return 0;

            var security = new PipeSecurity();
            using (WindowsIdentity identity = WindowsIdentity.GetCurrent())
            {
                security.SetAccessRuleProtection(true, false);
                security.AddAccessRule(new PipeAccessRule(identity.User, PipeAccessRights.FullControl, AccessControlType.Allow));
            }

            Stopwatch startup = Stopwatch.StartNew();
            bool gameSeen = false;
            using (var pipe = new NamedPipeServerStream(PipeName, PipeDirection.InOut, 1,
                PipeTransmissionMode.Byte, PipeOptions.Asynchronous, MaxPacket * 2, MaxPacket * 2, security))
            {
                Console.WriteLine("Pukey Access. Aguardando o jogo.");
                while (true)
                {
                    var connection = pipe.BeginWaitForConnection(null, null);
                    using (WaitHandle connected = connection.AsyncWaitHandle)
                    {
                        while (!connected.WaitOne(1000))
                        {
                            if (!followGame) continue;
                            if (GameIsRunning()) gameSeen = true;
                            else if (gameSeen || startup.Elapsed.TotalMinutes >= 2) return 0;
                        }
                        pipe.EndWaitForConnection(connection);
                    }

                    if (followGame) gameSeen = true;
                    try
                    {
                        string packet = ReadPacket(pipe);
                        if (packet != null) Handle(packet, trace);
                    }
                    catch (IOException)
                    {
                        // The game may exit or reload Lua while a packet is in flight.
                    }
                    catch (DecoderFallbackException)
                    {
                        // A malformed UTF-8 packet must not interrupt subsequent announcements.
                    }
                    finally
                    {
                        if (pipe.IsConnected) pipe.Disconnect();
                    }
                }
            }
        }
    }

    private static string ReadPacket(Stream stream)
    {
        var buffer = new byte[MaxPacket];
        int count = 0;
        Stopwatch deadline = Stopwatch.StartNew();
        while (count < buffer.Length)
        {
            int remaining = 300 - (int)deadline.ElapsedMilliseconds;
            if (remaining <= 0) return null;
            var read = stream.BeginRead(buffer, count, buffer.Length - count, null, null);
            using (WaitHandle ready = read.AsyncWaitHandle)
            {
                if (!ready.WaitOne(remaining)) return null;
                int length = stream.EndRead(read);
                if (length == 0) return null;
                int newline = Array.IndexOf(buffer, (byte)'\n', count, length);
                if (newline >= 0) return Utf8.GetString(buffer, 0, newline);
                count += length;
            }
        }
        return null;
    }

    private static void Handle(string packet, bool trace)
    {
        int separator = packet.IndexOf('\t');
        if (separator < 0) return;
        string kind = packet.Substring(0, separator);
        string message = packet.Substring(separator + 1);
        if (kind == "update-check" || kind == "update-install")
        {
            if (GameIsRunning()) LaunchUpdater(kind, message, trace);
            return;
        }
        if (!GameHasFocus()) return;
        if (kind == "earcon")
        {
            PlayCue(message, trace);
            return;
        }
        if (kind == "tracked-target")
        {
            int label = message.IndexOf('\t');
            if (label < 0) return;
            PlayCue(message.Substring(0, label), trace);
            message = message.Substring(label + 1);
            kind = "review";
        }
        if (kind == "earcon-stop")
        {
            if (audio != null) audio.Clear();
            return;
        }
        if (kind == "stop")
        {
            Nvda.CancelSpeech();
            lastSpeech = null;
            return;
        }
        if (kind != "focus" && kind != "dialogue" && kind != "review" || String.IsNullOrWhiteSpace(message)) return;
        if (trace) Console.WriteLine(kind + "\t" + message);
        bool cancel = kind != "dialogue" && lastSpeech != null && lastSpeech.ElapsedMilliseconds < 3500;
        uint status = Speak(message, cancel);
        if (status == 0) lastSpeech = Stopwatch.StartNew();
        else if (trace) Console.WriteLine("NVDA: " + status);
    }

    private static void LaunchUpdater(string kind, string payload, bool trace)
    {
        string[] parts = payload.Split('\t');
        if (parts.Length != 2 || !Regex.IsMatch(parts[0], @"\A(?:pt|en|es|es-419|fr|tr|de|it|pl|ru|ja|ko|th|zh-CN|zh-TW)\z")) return;
        bool check = kind == "update-check";
        string result = null;
        string argument;
        if (check)
        {
            if (!Regex.IsMatch(parts[1], @"\APukeyAccess-check-[0-9]+-[0-9]+-[0-9]+\.txt\z")) return;
            result = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), parts[1]);
            argument = "-CheckResultPath \"" + result + "\"";
        }
        else
        {
            if (!Regex.IsMatch(parts[1], @"\A[0-9]+\.[0-9]+\.[0-9]+\z")) return;
            argument = "-ApprovedVersion " + parts[1];
        }

        string directory = AppDomain.CurrentDomain.BaseDirectory;
        string script = Path.Combine(directory, "Update.ps1");
        try
        {
            if (!File.Exists(script)) throw new FileNotFoundException("Update.ps1 not found.", script);
            var start = new ProcessStartInfo
            {
                FileName = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe"),
                Arguments = "-NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File \"" + script
                    + "\" -InGame -Language " + parts[0] + " " + argument,
                WorkingDirectory = directory,
                UseShellExecute = false,
                CreateNoWindow = true,
                WindowStyle = ProcessWindowStyle.Hidden
            };
            using (Process process = Process.Start(start))
            {
                if (process == null) throw new InvalidOperationException("Updater did not start.");
                if (trace) Console.WriteLine(kind + " started: " + process.Id);
            }
        }
        catch (Exception error)
        {
            if (trace) Console.Error.WriteLine(error.Message);
            if (result != null)
            {
                try { File.WriteAllText(result, "error\t", Utf8); }
                catch (IOException) { }
                catch (UnauthorizedAccessException) { }
            }
            else if (GameHasFocus())
            {
                Speak(parts[0] == "pt" ? "Não foi possível iniciar o atualizador." : "Could not start the updater.", false);
            }
        }
    }

    private static void PlayCue(string payload, bool trace)
    {
        if (audio == null) audio = new AudioCues();
        if (audio.Submit(payload) && trace) Console.WriteLine("earcon\t" + payload);
    }

    private static uint Speak(string message, bool cancel)
    {
        uint running = Nvda.TestIfRunning();
        if (running != 0) return running;
        if (cancel) Nvda.CancelSpeech();
        uint speechStatus = Nvda.SpeakText(message);
        uint brailleStatus = Nvda.BrailleMessage(message);
        return speechStatus == 0 ? brailleStatus : speechStatus;
    }

    private static bool GameIsRunning()
    {
        Process[] games = Process.GetProcessesByName(GameProcess);
        foreach (Process game in games) game.Dispose();
        return games.Length != 0;
    }

    private static bool GameHasFocus()
    {
        uint processId;
        GetWindowThreadProcessId(GetForegroundWindow(), out processId);
        if (processId == 0) return false;
        try
        {
            using (Process process = Process.GetProcessById((int)processId))
            {
                return String.Equals(process.ProcessName, GameProcess, StringComparison.OrdinalIgnoreCase);
            }
        }
        catch (ArgumentException)
        {
            return false;
        }
        catch (InvalidOperationException)
        {
            return false;
        }
    }

    [DllImport("user32.dll", ExactSpelling = true)]
    private static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll", ExactSpelling = true)]
    private static extern uint GetWindowThreadProcessId(IntPtr window, out uint processId);

    private static class Nvda
    {
        private const string Dll = "nvdaControllerClient.dll";

        [DllImport(Dll, EntryPoint = "nvdaController_testIfRunning", ExactSpelling = true)]
        [DefaultDllImportSearchPaths(DllImportSearchPath.AssemblyDirectory | DllImportSearchPath.System32)]
        internal static extern uint TestIfRunning();

        [DllImport(Dll, EntryPoint = "nvdaController_speakText", ExactSpelling = true, CharSet = CharSet.Unicode)]
        [DefaultDllImportSearchPaths(DllImportSearchPath.AssemblyDirectory | DllImportSearchPath.System32)]
        internal static extern uint SpeakText(string message);

        [DllImport(Dll, EntryPoint = "nvdaController_brailleMessage", ExactSpelling = true, CharSet = CharSet.Unicode)]
        [DefaultDllImportSearchPaths(DllImportSearchPath.AssemblyDirectory | DllImportSearchPath.System32)]
        internal static extern uint BrailleMessage(string message);

        [DllImport(Dll, EntryPoint = "nvdaController_cancelSpeech", ExactSpelling = true)]
        [DefaultDllImportSearchPaths(DllImportSearchPath.AssemblyDirectory | DllImportSearchPath.System32)]
        internal static extern uint CancelSpeech();
    }
}
