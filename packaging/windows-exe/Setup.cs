using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Diagnostics;
using System.Drawing;
using System.Security.Cryptography;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;

static class Setup {
 internal const string RegistryPath=@"Software\Microsoft\Windows\CurrentVersion\Uninstall\OhMyGodGame";
 internal static readonly string[] Files={"oh my god.exe","oh my god.pck","game_icon.ico","Uninstall.exe"};
 [STAThread] static int Main(string[] args) {
  Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
  if(args.Length==1 && args[0]=="--verify") {
   try { ReadPayload(null); return 0; } catch(Exception e) { Console.Error.WriteLine(e); return 1; }
  }
  if(args.Length==2 && args[0]=="--test-extract") {
   try { ReadPayload(Path.GetFullPath(args[1])); return 0; } catch { return 1; }
  }
  Application.Run(new Wizard()); return 0;
 }
 internal static void ReadPayload(string destination) {
  using(var source=Assembly.GetExecutingAssembly().GetManifestResourceStream("GamePayload"))
  using(var archive=new ZipArchive(source,ZipArchiveMode.Read)) {
   foreach(var name in Files) {
    var entry=archive.GetEntry(name); if(entry==null) throw new InvalidDataException("Missing "+name);
    using(var input=entry.Open()) {
     if(destination==null) { input.CopyTo(Stream.Null); }
     else {
      Directory.CreateDirectory(destination);
      using(var output=File.Create(Path.Combine(destination,name))) input.CopyTo(output);
     }
    }
   }
  }
 }
 internal static void Shortcut(string path,string target,string working,string icon) {
  var shell=Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
  var link=shell.GetType().InvokeMember("CreateShortcut",BindingFlags.InvokeMethod,null,shell,new object[]{path});
  foreach(var pair in new[]{new[]{"TargetPath",target},new[]{"WorkingDirectory",working},new[]{"IconLocation",icon}})
   link.GetType().InvokeMember(pair[0],BindingFlags.SetProperty,null,link,new object[]{pair[1]});
  link.GetType().InvokeMember("Save",BindingFlags.InvokeMethod,null,link,null);
 }
}

sealed class Wizard:Form {
 readonly TextBox folder=new TextBox(); readonly Button browse=new Button();
 readonly Button install=new Button(); readonly Button cancel=new Button();
 readonly ProgressBar progress=new ProgressBar(); readonly Label status=new Label();
 bool running=false,done=false;
 public Wizard() {
  Text="oh my god 安装向导"; ClientSize=new Size(590,320);
  FormBorderStyle=FormBorderStyle.FixedDialog; MaximizeBox=false; StartPosition=FormStartPosition.CenterScreen;
  Font=new Font("Microsoft YaHei UI",10); BackColor=Color.White;
  using(var icon=Assembly.GetExecutingAssembly().GetManifestResourceStream("GameIcon")) Icon=new Icon(icon);
  var title=new Label{Text="安装 oh my god",Location=new Point(28,25),Size=new Size(480,36),Font=new Font(Font.FontFamily,18,FontStyle.Bold)};
  var explanation=new Label{Text="选择游戏的安装位置，然后点击“安装”。",Location=new Point(28,80),Size=new Size(530,25)};
  folder.SetBounds(28,121,425,30);
  folder.Text=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Programs","oh my god");
  browse.Text="浏览…"; browse.SetBounds(465,120,96,31);
  browse.Click+=(s,e)=>{using(var picker=new FolderBrowserDialog{Description="选择游戏安装文件夹",SelectedPath=folder.Text,ShowNewFolderButton=true}) if(picker.ShowDialog(this)==DialogResult.OK)folder.Text=picker.SelectedPath;};
  var details=new Label{Text="包含桌面和开始菜单快捷方式。无需另装 Godot 或 .NET。",Location=new Point(28,166),Size=new Size(535,26)};
  status.SetBounds(28,207,530,24); progress.SetBounds(28,237,530,12);
  install.Text="安装"; install.SetBounds(345,271,102,32); install.Click+=Install;
  cancel.Text="取消"; cancel.SetBounds(459,271,102,32); cancel.Click+=(s,e)=>Close();
  Controls.AddRange(new Control[]{title,explanation,folder,browse,details,status,progress,install,cancel});
  FormClosing+=(s,e)=>{if(running)e.Cancel=true;};
 }
 async void Install(object sender,EventArgs e) {
  if(done) { Process.Start(new ProcessStartInfo(Path.Combine(folder.Text,"oh my god.exe")){WorkingDirectory=folder.Text}); Close(); return; }
  string destination;
  try {
   destination=Path.GetFullPath(folder.Text.Trim());
   if(destination==Path.GetPathRoot(destination).TrimEnd(Path.DirectorySeparatorChar) || new DirectoryInfo(destination).Parent==null)throw new Exception("请选择一个游戏文件夹，不要直接选择磁盘根目录。");
   foreach(var name in Setup.Files) if(File.Exists(Path.Combine(destination,name)) && !File.Exists(Path.Combine(destination,".ohmygod-install")))throw new Exception("该文件夹已有同名文件，请选择新的文件夹。");
  } catch(Exception error) { MessageBox.Show(this,error.Message,"安装位置",MessageBoxButtons.OK,MessageBoxIcon.Information); return; }
  folder.Text=destination; running=true; folder.Enabled=browse.Enabled=install.Enabled=cancel.Enabled=false;
  status.Text="正在安装游戏，请稍候…"; progress.Style=ProgressBarStyle.Marquee;
  try {
   await Task.Run(()=>{
    Setup.ReadPayload(destination);
    File.WriteAllText(Path.Combine(destination,".ohmygod-install"),destination);
    string exe=Path.Combine(destination,"oh my god.exe"),icon=Path.Combine(destination,"game_icon.ico");
    Setup.Shortcut(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory),"oh my god.lnk"),exe,destination,icon);
    string menu=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs),"oh my god"); Directory.CreateDirectory(menu);
    Setup.Shortcut(Path.Combine(menu,"oh my god.lnk"),exe,destination,icon);
    using(var key=Registry.CurrentUser.CreateSubKey(Setup.RegistryPath)) {
     key.SetValue("DisplayName","oh my god"); key.SetValue("DisplayVersion","1.0.1");
     key.SetValue("Publisher","oh my god Team");key.SetValue("DisplayIcon",icon);
     key.SetValue("InstallLocation",destination);key.SetValue("UninstallString","\""+Path.Combine(destination,"Uninstall.exe")+"\"");
     key.SetValue("NoModify",1,RegistryValueKind.DWord);key.SetValue("NoRepair",1,RegistryValueKind.DWord);
    }
   });
   done=true;status.Text="安装完成！可以从桌面快捷方式启动游戏。";install.Text="启动游戏";cancel.Text="完成";
  } catch(Exception error) { status.Text="安装未完成，可更换位置后重试。"; MessageBox.Show(this,error.Message,"安装失败",MessageBoxButtons.OK,MessageBoxIcon.Error);folder.Enabled=browse.Enabled=true; }
  finally { running=false;install.Enabled=cancel.Enabled=true;progress.Style=ProgressBarStyle.Blocks;progress.Value=done?100:0; }
 }
}
