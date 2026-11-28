# 单文件 EXE 安装向导

本安装器为 C#/.NET Framework WinForms，无 MSI 服务依赖。运行打开中文向导，提供路径输入、文件夹浏览、安装进度、完成启动。使用已发布 Godot EXE/PCK 和原图标，不改变游戏。Windows 10/11自带的.NET Framework 4.x即可运行，不下载额外运行库。

安装内容为EXE、PCK、ICO及小型卸载器；当前用户桌面/开始菜单快捷方式和卸载注册项。默认安装到LocalAppData/Programs/oh my god，玩家可改为其他有写权限的文件夹。不会自动提权；权限不足会报错并允许换位置。不允许覆盖未经标记的同名文件。不会修改安全策略。

卸载只处理标记目录中的四个已知文件、安装标记、指向该游戏的快捷方式及自身卸载项；不递归删除目录，不删除玩家存档。卸载器复制到临时目录运行以释放自身文件，临时副本由系统临时目录清理维护。

构建：

```powershell
.\Build.ps1 -PayloadDir 'Godot发布目录' -OutputExe 'oh_my_god_Setup_1.0.1.exe'
```

发布目录必须有oh my god.exe、oh my god.pck、game_icon.ico。代码只读内嵌ZIP，不联网。`--verify`读取全部内嵌文件检查能否解压；`--test-extract PATH`仅解压到测试目录，不建快捷方式、不注册安装项。

本轮验证：编译成功，--verify/--test-extract退出0，四个文件SHA256与构建输入逐一一致；通过原生窗口观察中文向导和安装目录/浏览/安装按钮。用户接管后停止UI操作，未替用户完成实际安装/卸载验证。产物约80MiB，未签名；其他电脑的安全策略仍可能阻止运行，格式变化不保证解除限制。
