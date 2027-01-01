import javax.swing.*; import java.awt.*; import java.io.*; import java.nio.file.*;
// A Swing program that does on command what Java programs do with their windows.
public class Sw {
  static JFrame frame, second, other, undec; static JDialog modal, modeless; static JPopupMenu popup; static JPanel body; static JButton button; static Timer nag;
  public static void main(String[] args) throws Exception {
    final File cmd = new File(args[0]);
    JWindow splash = new JWindow(); splash.getContentPane().setBackground(Color.BLUE); splash.setSize(420, 260); splash.setLocationRelativeTo(null); splash.setVisible(true); Thread.sleep(1200);
    SwingUtilities.invokeLater(() -> { frame = make("Swing - Main"); if (args.length > 1 && args[1].equals("min")) { frame.setMinimumSize(new Dimension(1200, 700)); } frame.setVisible(true); splash.dispose(); });
    while (true) { Thread.sleep(100); if (!cmd.exists()) continue; try { String c = new String(Files.readAllBytes(cmd.toPath())).trim(); cmd.delete(); SwingUtilities.invokeLater(() -> run(c)); } catch (IOException e) {} }
  }
  static JFrame make(String title) {
    JFrame f = new JFrame(title); f.setDefaultCloseOperation(JFrame.DISPOSE_ON_CLOSE);
    JMenuBar bar = new JMenuBar(); JMenu m = new JMenu("File"); for (int i = 1; i <= 8; i++) m.add("Item " + i); bar.add(m); f.setJMenuBar(bar);
    body = new JPanel(); body.setPreferredSize(new Dimension(700, 450)); button = new JButton("Point at me"); button.setToolTipText("A tooltip that helps"); body.add(button); body.add(new JTextField(20)); body.add(new JComboBox<>(new String[]{"one","two","three","four","five","six"}));
    f.add(body); f.pack(); f.setLocationByPlatform(true); return f;
  }
  static JDialog dialog(String title, boolean isModal, Window owner) {
    JDialog d = new JDialog(owner, title, isModal ? Dialog.ModalityType.APPLICATION_MODAL : Dialog.ModalityType.MODELESS); JPanel p = new JPanel(); p.add(new JTextField(20)); p.add(new JComboBox<>(new String[]{"a","b","c","d","e","f","g","h"})); d.add(p); d.setSize(420, 240); d.setLocationRelativeTo(owner); return d;
  }
  static void run(String c) {
    if (c.equals("dialog")) { modal = dialog("Modal dialog", true, frame); modal.setVisible(true); }
    else if (c.equals("modeless")) { modeless = dialog("Modeless dialog", false, frame); modeless.setVisible(true); }
    else if (c.equals("ownerless")) { modeless = dialog("Ownerless dialog", false, null); modeless.setVisible(true); }
    else if (c.equals("close")) { if (modal != null) modal.dispose(); if (modeless != null) modeless.dispose(); }
    else if (c.equals("option")) JOptionPane.showConfirmDialog(frame, "Save the changes?", "Option pane", JOptionPane.YES_NO_OPTION);
    else if (c.equals("chooser")) new JFileChooser().showOpenDialog(frame);
    else if (c.equals("menu")) { popup = new JPopupMenu(); popup.setLightWeightPopupEnabled(false); for (int i = 1; i <= 25; i++) popup.add("Popup item " + i); popup.show(button, 5, 20); }
    else if (c.equals("menuoff")) popup.setVisible(false);
    else if (c.equals("tooltip")) { ToolTipManager.sharedInstance().setLightWeightPopupEnabled(false); ToolTipManager.sharedInstance().setInitialDelay(0); Point p = button.getLocationOnScreen(); try { Robot r = new Robot(); r.mouseMove(p.x + 10, p.y + 8); r.mouseMove(p.x + 14, p.y + 10); } catch (AWTException e) {} try { Files.write(Paths.get("sw.pos"), (p.x + " " + p.y).getBytes()); } catch (IOException e) {} }
    else if (c.equals("undecorated")) { undec = new JFrame("Undecorated"); undec.setUndecorated(true); undec.setSize(600, 400); undec.setLocationRelativeTo(null); undec.getContentPane().setBackground(Color.ORANGE); undec.setVisible(true); }
    else if (c.equals("undecoratedoff")) undec.dispose();
    else if (c.equals("pack")) { body.setPreferredSize(new Dimension(560, 380)); body.add(new JLabel("more")); frame.pack(); }
    else if (c.equals("second")) { second = make("Swing - Second"); second.setVisible(true); }
    else if (c.equals("hide")) { other = make("Swing - Other"); other.setVisible(true); frame.setVisible(false); }
    else if (c.equals("back")) { frame.setVisible(true); other.dispose(); }
    else if (c.equals("center")) frame.setLocationRelativeTo(null);
    else if (c.equals("move")) frame.setBounds(60, 60, 640, 480);
    else if (c.equals("max")) frame.setExtendedState(JFrame.MAXIMIZED_BOTH);
    else if (c.equals("normal")) frame.setExtendedState(JFrame.NORMAL);
    else if (c.equals("full")) GraphicsEnvironment.getLocalGraphicsEnvironment().getDefaultScreenDevice().setFullScreenWindow(frame);
    else if (c.equals("unfull")) GraphicsEnvironment.getLocalGraphicsEnvironment().getDefaultScreenDevice().setFullScreenWindow(null);
    else if (c.equals("recreate")) { frame.dispose(); frame.setVisible(true); }
    else if (c.equals("nag")) { nag = new Timer(300, e -> { if (frame.getX() != 60 || frame.getY() != 60) frame.setBounds(60, 60, 640, 480); }); nag.start(); }
    else if (c.equals("nagoff")) nag.stop();
  }
}
