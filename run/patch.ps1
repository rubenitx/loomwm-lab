# The bench writes "Test Mode" and its build on the wallpaper, where nothing can turn it off. This lays that
# corner of the wallpaper back over the writing, in a window under every other one: what covers the corner still
# covers it, and what darkens the desk darkens it too. A tool window, which loomwm leaves alone.
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Windows.Forms; using System.Runtime.InteropServices;
public class Patch : Form {
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr v);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int ht, uint f);
  Bitmap wall; static readonly Rectangle Corner = new Rectangle(1655, 1008, 265, 72);
  public Patch(string path) { wall = new Bitmap(path); FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual; AutoScaleMode = AutoScaleMode.None; }
  protected override CreateParams CreateParams { get { var p = base.CreateParams; p.ExStyle |= 0x08000000 | 0x80 | 0x20; return p; } }
  protected override bool ShowWithoutActivation { get { return true; } }
  protected override void OnShown(EventArgs e) { SetWindowPos(Handle, (IntPtr)1, Corner.X, Corner.Y, Corner.Width, Corner.Height, 0x10); }
  protected override void OnPaint(PaintEventArgs e) { e.Graphics.DrawImage(wall, new Rectangle(0, 0, Corner.Width, Corner.Height), Corner, GraphicsUnit.Pixel); }
  protected override void WndProc(ref Message m) { if (m.Msg == 0x02E0) return; base.WndProc(ref m); }
}
"@
[void][Patch]::SetProcessDpiAwarenessContext([IntPtr]-4)
[System.Windows.Forms.Application]::Run((New-Object Patch (Resolve-Path wall.png).Path))
