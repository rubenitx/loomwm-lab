# A window that writes down what reaches it. Run under powershell.exe: input-probe.ps1 <title> <log> <x> <y>
param($Title, $Log, [int]$X, [int]$Y)
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @"
using System; using System.IO; using System.Windows.Forms; using System.Drawing;
public class Probe : Form {
  [System.Runtime.InteropServices.DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
  string log;
  void Say(string s) { File.AppendAllText(log, s + "\r\n"); }
  public Probe(string title, string log, int x, int y) {
    this.log = log; Text = title; KeyPreview = true; StartPosition = FormStartPosition.Manual; Bounds = new Rectangle(x, y, 600, 500);
    // A menu of the system's own, so that Alt alone would open it.
    var menu = new MainMenu(); menu.MenuItems.Add("&File").MenuItems.Add("x"); Menu = menu;
    // Started hidden for the sake of its console, which makes Windows ignore the first show.
    Shown += (s, e) => { ShowWindow(Handle, 0); ShowWindow(Handle, 5); };
    MouseWheel += (s, e) => Say("wheel " + e.Delta);
    MouseDown += (s, e) => Say("down " + e.Button);
    MouseUp += (s, e) => Say("up " + e.Button);
    KeyDown += (s, e) => Say("key " + (int)e.KeyCode + " caps=" + Control.IsKeyLocked(Keys.CapsLock) + " mods=" + e.Modifiers);
  }
  protected override void WndProc(ref Message m) {
    if (m.Msg == 0x0211) Say("menu");
    base.WndProc(ref m);
  }
}
"@
[System.Windows.Forms.Application]::Run((New-Object Probe $Title, $Log, $X, $Y))
