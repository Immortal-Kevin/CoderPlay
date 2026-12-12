# PowerWatch

[下载 Windows x64 版 v1.0.0](https://github.com/Immortal-Kevin/CoderPlay/releases/tag/powerwatch-v1.0.0)

需要 Windows x64 和 [.NET 10 桌面运行时](https://dotnet.microsoft.com/download/dotnet/10.0)。请完整解压 ZIP 后双击 PowerWatch.exe。界面为简体中文，采样在本地完成，不写历史日志。

## 使用

- 拖动窗口边框调整大小。最小化后，置顶浮窗显示整机实时功耗和本次最高功耗。背景不透明度为 40%，文字和按钮保持不透明。
- 拖动读数移动浮窗。还原按钮返回主窗口，关闭按钮退出程序。
- 每轮读取后等待一秒。最高值取启动或重置以来的有效样本，可能漏掉短暂尖峰。重置以当前样本为起点，重启会清空记录。

## 读数说明

整机优先采用系统功率传感器，其次采用电池供电时的放电功率。接电后若无系统读数，实时值显示横线，历史最高值保留。

CPU 采用封装功耗和封装温度。GPU 优先采用显卡功耗，其次采用图形核心功耗。核显功耗可能已计入 CPU 封装。主板只显示明确标为主板功耗的传感器。

横线代表没有有效数据。可在“传感器详情”中核对原始名称。部分读数需要管理员权限和兼容的硬件驱动。即使以管理员身份重启，硬件仍可能无法提供某些项目。

## 构建与测试

使用 .NET 10 SDK 在项目目录执行以下命令。

~~~powershell
dotnet publish -c Release -o app
dotnet app/PowerWatch.dll --test
dotnet app/PowerWatch.dll --resize-test
~~~

传感器库使用 [LibreHardwareMonitorLib 0.9.7-pre794](https://www.nuget.org/packages/LibreHardwareMonitorLib/0.9.7-pre794) 预发布版。
