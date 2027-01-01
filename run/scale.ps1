Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class Dpi {
  [StructLayout(LayoutKind.Sequential)] struct HDR { public int type; public uint size; public uint low; public int high; public uint id; }
  [StructLayout(LayoutKind.Sequential)] struct GET { public HDR h; public int min, cur, max; }
  [StructLayout(LayoutKind.Sequential)] struct SET { public HDR h; public int rel; }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct NAME { public HDR h; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string name; }
  [DllImport("user32.dll")] static extern int GetDisplayConfigBufferSizes(uint f, out uint p, out uint m);
  [DllImport("user32.dll")] static extern int QueryDisplayConfig(uint f, ref uint p, byte[] paths, ref uint m, byte[] modes, IntPtr t);
  [DllImport("user32.dll")] static extern int DisplayConfigGetDeviceInfo(ref GET g);
  [DllImport("user32.dll")] static extern int DisplayConfigSetDeviceInfo(ref SET s);
  [DllImport("user32.dll", EntryPoint = "DisplayConfigGetDeviceInfo")] static extern int GetName(ref NAME n);
  static int[] steps = { 100, 125, 150, 175, 200, 225, 250, 300, 350, 400, 450, 500 };
  public static string Scale(string device, int percent) {
    uint p, m; GetDisplayConfigBufferSizes(2, out p, out m);
    var paths = new byte[p * 72]; var modes = new byte[m * 64]; QueryDisplayConfig(2, ref p, paths, ref m, modes, IntPtr.Zero);
    for (int i = 0; i < p; i++) {
      var low = BitConverter.ToUInt32(paths, i * 72); var high = BitConverter.ToInt32(paths, i * 72 + 4); var id = BitConverter.ToUInt32(paths, i * 72 + 8);
      var n = new NAME(); n.h.type = 1; n.h.size = (uint)Marshal.SizeOf(n); n.h.low = low; n.h.high = high; n.h.id = id; GetName(ref n);
      if (n.name != device) continue;
      var g = new GET(); g.h.type = -3; g.h.size = (uint)Marshal.SizeOf(g); g.h.low = low; g.h.high = high; g.h.id = id;
      int r = DisplayConfigGetDeviceInfo(ref g); if (r != 0) return device + ": cannot read scale " + r;
      int rec = Math.Abs(g.min); int want = Array.IndexOf(steps, percent) - rec;
      var s = new SET(); s.h.type = -4; s.h.size = (uint)Marshal.SizeOf(s); s.h.low = low; s.h.high = high; s.h.id = id; s.rel = want;
      r = DisplayConfigSetDeviceInfo(ref s); return device + ": " + steps[rec + g.cur] + " -> " + percent + " (" + r + ")";
    }
    return device + " not found";
  }
}
"@
