# Windows MSI 安装包

构建器为 BuildInstaller.cs（.NET Framework 4.x控制台程序），调用WiX Toolset 3.14.1的candle/light生成原生Windows Installer包。最终MSI不执行.NET自定义动作，不要求玩家安装.NET。游戏继续使用Godot发布模板，无源工程/编辑器依赖。

Product.wxs使用WixUI_InstallDir中文向导，跳过许可证页，不替作者编写授权条款。玩家可以浏览选择安装目录；默认当前用户LocalAppData/Programs/oh my god，无需管理员安装。安装EXE、PCK及原图标，创建当前用户桌面/开始菜单快捷方式，提供标准程序卸载。固定UpgradeCode，允许未来更高版本升级，拒绝降级；卸载不删除Godot用户存档。

构建步骤（PowerShell，路径按本机修改）：

```powershell
& 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe' /nologo /out:BuildInstaller.exe .\BuildInstaller.cs
.\BuildInstaller.exe 'WiX314目录' '游戏发布目录' '.\Product.wxs' 'oh_my_god_Setup_1.0.1_x64.msi'
```

发布目录须有oh my god.exe、oh my god.pck、game_icon.ico。先用正式项目Windows Desktop预设重新export-release。本次基于main c36b8a5，包含五豆加载层级修复。构建工具只放工作区，不更改系统PATH，不随安装包发布。

参考：WiX官方WixUI_InstallDir目录选择与per-user安装文档：
https://docs.firegiant.com/wix3/wixui/dialog_reference/wixui_installdir/
https://docs.firegiant.com/wix3/xsd/wix/package/

本次验证：C#构建成功，Windows MSI数据库包含中文安装向导、INSTALLFOLDER可配置属性、ChangeFolder->BrowseDlg事件、当前用户安装范围及桌面/开始菜单两快捷方式。dark只读解包后EXE/PCK/ICO逐项SHA256与发布目录一致；独立游戏发布程序启动退出0，日志无资源错误。最终MSI SHA256：06ABCB6F596442E9C5A749EEE93FF44DBC407E63E9EB9AC909512A1AAC98CED7。

验证限制：本机Windows Installer策略返回1625，阻止试装/管理提取；WiX ICE验证同样因系统策略未运行。没有修改策略或提升权限，改用只读表检查和Cab解包校验，尚未在允许MSI安装的电脑完成实际安装、升级及卸载验证。Windows安装包未做数字签名。
