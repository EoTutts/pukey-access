using System;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;

internal sealed class AudioCues
{
    private const int SampleRate = 48000;
    private const uint Async = 0x0001;
    private const uint NoDefault = 0x0002;
    private const uint Memory = 0x0004;
    private GCHandle playing;

    private readonly byte[] target = ReadClip("Target.pcm");
    private readonly byte[] proximity = ReadClip("Proximity.pcm");

    public bool Submit(string payload)
    {
        string[] fields = payload.Split(' ');
        if (fields.Length != 3) return false;
        byte[] clip = fields[0] == "target" ? target : fields[0] == "proximity" ? proximity : null;
        double pan, gain;
        if (clip == null || !ReadNumber(fields[1], -1, 1, out pan) || !ReadNumber(fields[2], 0, 1, out gain))
            return false;
        using (var wave = StereoWave(clip, pan, gain))
        {
            // WinMM reads the pinned WAVE after returning. A successful replacement releases the old clip.
            var next = GCHandle.Alloc(wave.GetBuffer(), GCHandleType.Pinned);
            if (!PlaySound(next.AddrOfPinnedObject(), IntPtr.Zero, Async | NoDefault | Memory))
            {
                next.Free();
                return false;
            }
            if (playing.IsAllocated) playing.Free();
            playing = next;
        }
        return true;
    }

    public void Clear()
    {
        if (playing.IsAllocated && PlaySound(IntPtr.Zero, IntPtr.Zero, 0))
            playing.Free();
    }

    private static bool ReadNumber(string input, double min, double max, out double value)
    {
        return Double.TryParse(input, NumberStyles.Float, CultureInfo.InvariantCulture, out value)
            && value >= min && value <= max;
    }

    private static byte[] ReadClip(string resource)
    {
        using (Stream source = Assembly.GetExecutingAssembly().GetManifestResourceStream(resource))
        using (var output = new MemoryStream())
        {
            if (source == null) return null;
            source.CopyTo(output);
            return output.ToArray();
        }
    }

    [DllImport("winmm.dll", EntryPoint = "PlaySoundW", ExactSpelling = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool PlaySound(IntPtr sound, IntPtr module, uint flags);

    internal static MemoryStream StereoWave(byte[] pcm, double pan, double gain)
    {
        double left = gain * Math.Sqrt((1 - pan) / 2);
        double right = gain * Math.Sqrt((1 + pan) / 2);
        int length = pcm.Length * 2;
        var stream = new MemoryStream(length + 44);
        using (var writer = new BinaryWriter(stream, System.Text.Encoding.ASCII, true))
        {
            writer.Write(new byte[] { 82, 73, 70, 70 }); // RIFF
            writer.Write(length + 36);
            writer.Write(new byte[] { 87, 65, 86, 69, 102, 109, 116, 32 }); // WAVEfmt
            writer.Write(16);
            writer.Write((short)1);
            writer.Write((short)2);
            writer.Write(SampleRate);
            writer.Write(SampleRate * 4);
            writer.Write((short)4);
            writer.Write((short)16);
            writer.Write(new byte[] { 100, 97, 116, 97 }); // data
            writer.Write(length);
            for (int i = 0; i < pcm.Length; i += 2)
            {
                short sample = (short)(pcm[i] | pcm[i + 1] << 8);
                writer.Write((short)(sample * left));
                writer.Write((short)(sample * right));
            }
        }
        stream.Position = 0;
        return stream;
    }
}
