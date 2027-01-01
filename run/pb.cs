// A program like those of PowerBuilder: MDI, response windows, popups, and nothing declared about the scale.
using System; using System.IO; using System.Drawing; using System.Collections.Generic; using System.Windows.Forms;
static class Pb {
  static Form frame, popup, other, second, splash; static string cmd; static List<Form> modal = new List<Form>();
  static Timer nag; static ComboBox combo; static DateTimePicker date; static ToolTip tips = new ToolTip();
  [STAThread] static void Main(string[] args) {
    Application.EnableVisualStyles();
    cmd = args.Length > 0 ? args[0] : "pb.cmd";
    string mode = args.Length > 1 ? args[1] : "max";
    splash = new Form { FormBorderStyle = FormBorderStyle.None, StartPosition = FormStartPosition.CenterScreen, Size = new Size(420, 260), BackColor = Color.Navy, Text = "Splash", ShowInTaskbar = false };
    splash.Show(); Application.DoEvents(); System.Threading.Thread.Sleep(1200);
    frame = MakeFrame("Gestion - Frame");
    if (mode == "max") frame.WindowState = FormWindowState.Maximized;
    if (mode == "min") frame.MinimumSize = new Size(1200, 700);
    if (mode == "center") { frame.StartPosition = FormStartPosition.Manual; frame.Location = new Point(10, 10); frame.Size = new Size(800, 600); var t = new Timer { Interval = 300 }; t.Tick += (s, e) => { t.Stop(); var wa = Screen.PrimaryScreen.WorkingArea; frame.Location = new Point((wa.Width - frame.Width) / 2, (wa.Height - frame.Height) / 2); }; frame.Shown += (s, e) => t.Start(); }
    frame.Shown += (s, e) => { splash.Close(); };
    var tick = new Timer { Interval = 100 }; tick.Tick += (s, e) => { if (!File.Exists(cmd)) return; string c; try { c = File.ReadAllText(cmd).Trim(); File.Delete(cmd); } catch { return; } var ctx = Form.ActiveForm ?? frame; frame.BeginInvoke((Action)(() => Do(c))); }; tick.Start();
    frame.Show(); Application.Run(frame);
  }
  static Form MakeFrame(string title) {
    var f = new Form { Text = title, IsMdiContainer = true, Size = new Size(900, 650) };
    var menu = new MenuStrip(); var file = new ToolStripMenuItem("&Fichero"); for (int i = 1; i <= 8; i++) file.DropDownItems.Add("Opcion " + i); menu.Items.Add(file); menu.Items.Add(new ToolStripMenuItem("&Ventana"));
    var bar = new ToolStrip(); bar.Items.Add(new ToolStripButton("Nuevo")); bar.Items.Add(new ToolStripButton("Guardar"));
    var status = new StatusStrip(); status.Items.Add(new ToolStripStatusLabel("Listo"));
    f.Controls.Add(bar); f.Controls.Add(menu); f.Controls.Add(status); f.MainMenuStrip = menu;
    for (int i = 1; i <= 2; i++) { var sh = new Form { Text = "Hoja " + i, MdiParent = f, Size = new Size(420, 300) }; sh.Controls.Add(new TextBox { Location = new Point(20, 20), Width = 250 }); sh.Show(); }
    return f;
  }
  static Form Response() {
    var d = new Form { Text = "Respuesta", FormBorderStyle = FormBorderStyle.FixedDialog, MaximizeBox = false, MinimizeBox = false, ShowInTaskbar = false, StartPosition = FormStartPosition.CenterParent, Size = new Size(460, 300) };
    combo = new ComboBox { Location = new Point(20, 20), Width = 200, DropDownStyle = ComboBoxStyle.DropDownList }; for (int i = 0; i < 20; i++) combo.Items.Add("Elemento " + i);
    date = new DateTimePicker { Location = new Point(20, 70), Width = 200 };
    var box = new TextBox { Location = new Point(20, 120), Width = 300 };
    d.Controls.Add(box); d.Controls.Add(combo); d.Controls.Add(date); return d;
  }
  static void Do(string c) {
    var top = modal.Count > 0 ? modal[modal.Count - 1] : frame;
    if (c == "dialog") { var d = Response(); modal.Add(d); d.ShowDialog(top); modal.Remove(d); }
    else if (c == "msgbox") MessageBox.Show(top, "Desea guardar los cambios?", "Aviso", MessageBoxButtons.YesNo);
    else if (c == "popup") { popup = new Form { Text = "Popup", Size = new Size(320, 220), ShowInTaskbar = false, StartPosition = FormStartPosition.Manual }; popup.Location = new Point(frame.Left + 120, frame.Top + 140); popup.Controls.Add(new TextBox { Location = new Point(20, 20) }); popup.Show(frame); }
    else if (c == "popupclose") popup.Close();
    else if (c == "close") { if (modal.Count > 0) modal[modal.Count - 1].Close(); }
    else if (c == "combo") { combo.Focus(); combo.DroppedDown = true; }
    else if (c == "combooff") combo.DroppedDown = false;
    else if (c == "calendar") { date.Focus(); SendKeys.Send("{F4}"); }
    else if (c == "menu") ((ToolStripMenuItem)frame.MainMenuStrip.Items[0]).ShowDropDown();
    else if (c == "menuoff") ((ToolStripMenuItem)frame.MainMenuStrip.Items[0]).HideDropDown();
    else if (c == "tip") tips.Show("Un aviso que ayuda", frame, 200, 120, 6000);
    else if (c == "hide") { other = new Form { Text = "Gestion - Otra", Size = new Size(700, 500) }; other.Show(); frame.Hide(); }
    else if (c == "back") { frame.Show(); other.Close(); }
    else if (c == "second") { second = MakeFrame("Gestion - Segunda"); second.Show(); }
    else if (c == "center") { var wa = Screen.PrimaryScreen.WorkingArea; frame.Location = new Point((wa.Width - frame.Width) / 2, (wa.Height - frame.Height) / 2); }
    else if (c == "move") frame.SetBounds(60, 60, 640, 480);
    else if (c == "max") frame.WindowState = FormWindowState.Maximized;
    else if (c == "normal") frame.WindowState = FormWindowState.Normal;
    else if (c == "full") { frame.FormBorderStyle = FormBorderStyle.None; frame.WindowState = FormWindowState.Normal; frame.WindowState = FormWindowState.Maximized; }
    else if (c == "unfull") { frame.FormBorderStyle = FormBorderStyle.Sizable; frame.WindowState = FormWindowState.Normal; }
    else if (c == "recreate") typeof(Control).GetMethod("RecreateHandle", System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.NonPublic).Invoke(frame, null);
    else if (c == "nag") { frame.WindowState = FormWindowState.Normal; nag = new Timer { Interval = 300 }; nag.Tick += (s, e) => { if (frame.Left != 60 || frame.Top != 60) frame.SetBounds(60, 60, 640, 480); }; nag.Start(); }
    else if (c == "nagoff") nag.Stop();
  }
}
