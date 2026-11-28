using System;
using System.IO;
using System.Diagnostics;
// Build-time .NET Framework program; players do not need .NET to run the MSI or game.
static class BuildInstaller {
 static string Q(string value) {
  if(value.Contains("\"")) throw new ArgumentException("Quote in path");
  return "\""+value+"\"";
 }
 static void Run(string exe,string args) {
  var process=Process.Start(new ProcessStartInfo(exe,args){UseShellExecute=false,CreateNoWindow=true,RedirectStandardOutput=true,RedirectStandardError=true});
  process.OutputDataReceived+=(sender,line)=>{if(line.Data!=null)Console.WriteLine(line.Data);};
  process.ErrorDataReceived+=(sender,line)=>{if(line.Data!=null)Console.Error.WriteLine(line.Data);};
  process.BeginOutputReadLine(); process.BeginErrorReadLine();
  process.WaitForExit();
  if(process.ExitCode!=0) throw new Exception(Path.GetFileName(exe)+" failed: "+process.ExitCode);
 }
 static int Main(string[] args) {
  try {
   if(args.Length!=4) throw new ArgumentException("BuildInstaller <WiX-dir> <payload-dir> <Product.wxs> <output.msi>");
   var wix=Path.GetFullPath(args[0]); var payload=Path.GetFullPath(args[1]);
   var source=Path.GetFullPath(args[2]); var output=Path.GetFullPath(args[3]);
   foreach(var file in new[]{"oh my god.exe","oh my god.pck","game_icon.ico"})
    if(!File.Exists(Path.Combine(payload,file))) throw new FileNotFoundException(file);
   Directory.CreateDirectory(Path.GetDirectoryName(output));
   var obj=Path.ChangeExtension(output,"wixobj");
   Run(Path.Combine(wix,"candle.exe"),"-nologo -arch x64 -dPayloadDir="+Q(payload)+" -out "+Q(obj)+" "+Q(source));
   Run(Path.Combine(wix,"light.exe"),"-nologo -ext "+Q(Path.Combine(wix,"WixUIExtension.dll"))+" -cultures:zh-cn -out "+Q(output)+" "+Q(obj));
   Console.WriteLine("MSI_READY "+output); return 0;
  } catch(Exception error) { Console.Error.WriteLine(error.Message); return 1; }
 }
}
