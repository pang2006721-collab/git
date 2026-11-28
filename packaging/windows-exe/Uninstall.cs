using System;
using System.IO;
using System.Reflection;
using System.Diagnostics;
using System.Windows.Forms;
using Microsoft.Win32;
static class Uninstall {
 const string Key=@"Software\Microsoft\Windows\CurrentVersion\Uninstall\OhMyGodGame";
 [STAThread] static int Main(string[] args) {
  Application.EnableVisualStyles();
  try {
   if(args.Length==3 && args[0]=="--cleanup") {
    int pid=int.Parse(args[2]); try {if(!Process.GetProcessById(pid).WaitForExit(15000))throw new Exception("请关闭原卸载窗口后重试。");}catch(ArgumentException){}
    string dir=Path.GetFullPath(args[1]),marker=Path.Combine(dir,".ohmygod-install");
    if(!File.Exists(marker) || !String.Equals(File.ReadAllText(marker),dir,StringComparison.OrdinalIgnoreCase))throw new Exception("安装记录不匹配。");
    foreach(var name in new[]{"oh my god.exe","oh my god.pck","game_icon.ico","Uninstall.exe"})File.Delete(Path.Combine(dir,name));
    File.Delete(marker);
    if(Directory.GetFileSystemEntries(dir).Length==0)Directory.Delete(dir);
    RemoveShortcut(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory),"oh my god.lnk"),dir);
    string menu=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs),"oh my god");
    RemoveShortcut(Path.Combine(menu,"oh my god.lnk"),dir);
    if(Directory.Exists(menu) && Directory.GetFileSystemEntries(menu).Length==0)Directory.Delete(menu);
    using(var key=Registry.CurrentUser.OpenSubKey(Key)) {
     if(key!=null && String.Equals((string)key.GetValue("InstallLocation"),dir,StringComparison.OrdinalIgnoreCase))Registry.CurrentUser.DeleteSubKeyTree(Key,false);
    }
    MessageBox.Show("游戏已卸载。存档和设置已保留。","oh my god");return 0;
   }
   string installed=Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
   if(MessageBox.Show("卸载 oh my god？存档和设置会保留。","oh my god",MessageBoxButtons.YesNo,MessageBoxIcon.Question)!=DialogResult.Yes)return 0;
   string helper=Path.Combine(Path.GetTempPath(),"ohmygod-uninstall-"+Guid.NewGuid().ToString("N")+".exe");
   File.Copy(Assembly.GetExecutingAssembly().Location,helper);
   Process.Start(new ProcessStartInfo(helper,"--cleanup \""+installed+"\" "+Process.GetCurrentProcess().Id){UseShellExecute=false});return 0;
  } catch(Exception error) {MessageBox.Show(error.Message,"卸载未完成");return 1;}
 }
 static void RemoveShortcut(string path,string dir) {
  if(!File.Exists(path))return;
  var shell=Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
  var link=shell.GetType().InvokeMember("CreateShortcut",BindingFlags.InvokeMethod,null,shell,new object[]{path});
  string target=(string)link.GetType().InvokeMember("TargetPath",BindingFlags.GetProperty,null,link,null);
  if(String.Equals(target,Path.Combine(dir,"oh my god.exe"),StringComparison.OrdinalIgnoreCase))File.Delete(path);
 }
}
