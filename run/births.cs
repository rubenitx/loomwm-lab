// A window of an ordinary program that is born in an odd way. births.exe WAY TITLE
using System; using System.Runtime.InteropServices; using System.Threading;
static class Births {
  delegate IntPtr Proc(IntPtr h, uint m, IntPtr w, IntPtr l);
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Class { public uint size, style; public Proc proc; public int a, b; public IntPtr inst, icon, cursor, back; public string menu, name; public IntPtr small; }
  [StructLayout(LayoutKind.Sequential)] struct Msg { public IntPtr h; public uint m; public IntPtr w, l; public uint t; public int x, y; }
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern ushort RegisterClassExW(ref Class c);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr CreateWindowExW(uint ex, string cls, string title, uint style, int x, int y, int w, int h, IntPtr parent, IntPtr menu, IntPtr inst, IntPtr p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr DefWindowProcW(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] static extern int GetMessageW(out Msg m, IntPtr h, uint a, uint b);
  [DllImport("user32.dll")] static extern IntPtr DispatchMessageW(ref Msg m);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool SetWindowTextW(IntPtr h, string s);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int c, uint f);
  [DllImport("user32.dll")] static extern IntPtr SetWindowLongPtrW(IntPtr h, int i, IntPtr v);
  [DllImport("user32.dll")] static extern IntPtr GetWindowLongPtrW(IntPtr h, int i);
  [DllImport("user32.dll")] static extern bool EnableWindow(IntPtr h, bool on);
  [DllImport("user32.dll")] static extern bool SetLayeredWindowAttributes(IntPtr h, uint k, byte a, uint f);
  [DllImport("user32.dll")] static extern IntPtr SetTimer(IntPtr h, IntPtr id, uint ms, IntPtr p);
  [DllImport("user32.dll")] static extern bool KillTimer(IntPtr h, IntPtr id);
  [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr v);
  [DllImport("user32.dll")] static extern void PostQuitMessage(int c);
  [DllImport("user32.dll")] static extern int GetSystemMetrics(int i);
  [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int n);
  const uint Framed = 0x00CF0000, Popup = 0x80000000, App = 0x40000, Tool = 0x80, Top = 8, Layered = 0x80000;
  static string way, title; static IntPtr win; static Proc proc;
  static void Cloak(bool on) { int v = on ? 1 : 0; DwmSetWindowAttribute(win, 13, ref v, 4); }
  static void Later(uint ms) { SetTimer(win, (IntPtr)1, ms, IntPtr.Zero); }
  static void Ex(long add, long less) { SetWindowLongPtrW(win, -20, (IntPtr)((GetWindowLongPtrW(win, -20).ToInt64() | add) & ~less)); }
  static IntPtr On(IntPtr h, uint m, IntPtr w, IntPtr l) {
    if (m == 2 && h == win) PostQuitMessage(0);
    if (m == 0x113) { KillTimer(h, w); Grown(); return IntPtr.Zero; }
    return DefWindowProcW(h, m, w, l);
  }
  // What it does once it is ready, as its program would.
  static void Grown() {
    if (way.StartsWith("cloaked")) Cloak(false);
    else if (way == "on-top-first") SetWindowPos(win, (IntPtr)(-2), 0, 0, 0, 0, 0x13);
    else if (way == "untitled-first") SetWindowTextW(win, title);
    else if (way == "tool-first") { ShowWindow(win, 0); Ex(App, Tool); ShowWindow(win, 5); }
    else if (way == "tool-first-quiet") Ex(App, Tool);
    else if (way == "hidden-first") { ShowWindow(win, 5); SetForegroundWindow(win); }
    else if (way == "splash-same-window") { SetWindowLongPtrW(win, -16, (IntPtr)(long)(Framed | 0x10000000)); SetWindowPos(win, IntPtr.Zero, 200, 160, 900, 600, 0x24); }
    else if (way == "disabled-first") EnableWindow(win, true);
    // As Notepad++ goes to full screen: it hides, takes its frame off and comes back as big as the monitor.
    else if (way == "hides-to-full") { ShowWindow(win, 0); SetWindowLongPtrW(win, -16, (IntPtr)(long)Popup); SetWindowPos(win, IntPtr.Zero, 0, 0, GetSystemMetrics(0), GetSystemMetrics(1), 0x24); ShowWindow(win, 5); SetForegroundWindow(win); }
    else if (way == "faded-in") SetLayeredWindowAttributes(win, 0, 255, 2);
  }
  static void Main(string[] a) {
    way = a[0]; title = a[1]; SetProcessDpiAwarenessContext((IntPtr)(-4)); proc = On;
    var c = new Class { proc = proc, name = "Born", back = (IntPtr)16 }; c.size = (uint)Marshal.SizeOf(c); RegisterClassExW(ref c);
    if (way == "slow-start") Thread.Sleep(1800);
    uint style = Framed, ex = App; string first = title; IntPtr owner = IntPtr.Zero; int w = 900, h = 600;
    switch (way) {
      case "on-top-first": ex |= Top; break;
      case "on-top": ex = Top | Tool; break;
      case "untitled-first": first = ""; break;
      case "tool-first": case "tool-first-quiet": ex = Tool; break;
      case "splash-same-window": style = Popup; w = 420; h = 260; break;
      case "frameless": style = Popup | 0x000A0000; break;            // its own title bar, minimise button and system menu
      case "frameless-bare": style = Popup; ex = 0; break;            // nothing at all, and yet in the taskbar
      case "frameless-see-through": style = Popup; ex = App | Layered; break;
      case "frameless-resizable": style = Popup | 0x00040000; ex = 0; break;
      case "owned-by-hidden": owner = CreateWindowExW(0, "Born", "", Popup, 0, 0, 0, 0, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero); break;
      case "owned-by-hidden-plain": ex = 0; owner = CreateWindowExW(0, "Born", "", Popup, 0, 0, 0, 0, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero); break;
      case "fixed-size": style = 0x00CA0000; break;
      case "full-at-birth": style = Popup; break;
      case "faded-in": ex |= Layered; break;
    }
    bool full = way == "full-at-birth"; if (full) { w = GetSystemMetrics(0); h = GetSystemMetrics(1); }
    win = CreateWindowExW(ex, "Born", first, style, full ? 0 : 220, full ? 0 : 180, w, h, owner, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
    if (way == "faded-in") SetLayeredWindowAttributes(win, 0, 1, 2);
    if (way.StartsWith("cloaked-before")) Cloak(true);
    if (way == "disabled-first") EnableWindow(win, false);
    if (way != "hidden-first") { ShowWindow(win, 5); SetForegroundWindow(win); }
    if (way == "cloaked-short" || way == "cloaked-long") Cloak(true);
    Later(way == "cloaked-short" ? 400u : way.StartsWith("cloaked") ? 4000u : 3000u);
    Msg m; while (GetMessageW(out m, IntPtr.Zero, 0, 0) > 0) DispatchMessageW(ref m);
  }
}
