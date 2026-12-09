# 依赖锁定
- Godot 4.5.1-stable，f62fdbde1，MIT。编辑器仅用于构建，官方 windows_release_x86_64.exe 作为运行时原样随包。来源 https://godot-releases.nbg1.your-objectstorage.com/4.5.1-stable/ ，文件 Godot_v4.5.1-stable_win64.exe.zip 和 Godot_v4.5.1-stable_export_templates.tpz。scripts/build.ps1 校验 SHA-256。
- 内置 Jolt Physics 5.3.0 (0373ec0dd762e4bc2f6acdb08371ee84fa23c6db)，MIT，https://github.com/jrouwe/JoltPhysics 。不另装 DLL。
- 传递依赖逐项版本、许可与上游见 licenses/Godot-thirdparty.md，直接取自 https://github.com/godotengine/godot/blob/4.5.1-stable/thirdparty/README.md 。版权和授权采用同一标签 COPYRIGHT.txt。覆盖完整源码树，未逐符号反查预编译模板的链接清单。MPL-2.0 例外仅限引擎原封装的 Mozilla 证书数据，文件级许可，附同标签 thirdparty/certs/ca-certificates.crt 源数据和完整条款。项目未修改该文件。未主动链接 GPL、AGPL 或 LGPL 库。
- Windows x64 自带 .NET Framework 4.x 的 csc.exe、System.IO.Compression、Windows Forms 与 WScript.Shell，按 Windows 系统条款，仅在构建或安装时调用，不再分发系统组件。自编安装器 Apache-2.0。PowerShell 7、Python 3 标准库与系统 curl 仅获取、构建及测试使用，不随游戏分发。
- 本项目不包含 Steamworks SDK、外挂插件、外部字体包或下载器。
