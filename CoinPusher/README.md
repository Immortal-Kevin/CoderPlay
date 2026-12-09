# Coin Pusher Simulator 1.0.1
离线、静音的单人 3D 推币游戏。金币只在游戏中有效。Offline single-player 3D coin pusher. No real money.

## 新手教程 / Quick start
打开游戏目录下的 CoinPusher-Guide-ZH-EN.pdf，中文第 1–2 页，英文第 3–4 页。源码版见 [双语教程](docs/CoinPusher-Guide-ZH-EN.pdf)。
Open CoinPusher-Guide-ZH-EN.pdf beside the executable. English starts on page 3. Click 设置 on the left, then the first row under 游戏 to switch to English.

## 运行 / Run
Windows 10/11 x64，建议 OpenGL 3.3、中文系统字体、至少 1280×800。实测 Windows 11 10.0.26300、Core Ultra X7 358H、Intel Arc B390。未验证 Windows 10。便携 ZIP 解压全部内容后双击 CoinPusher.exe，保留同目录 PCK。安装程序使用系统 .NET Framework 4.x，安装到 %LOCALAPPDATA%\Programs\CoinPusher 并创建开始菜单快捷方式，无需管理员权限。未签名。卸载时关闭游戏，仅移除安装目录和开始菜单 CoinPusher 快捷方式，存档独立保留。
Extract the entire portable ZIP and run CoinPusher.exe, or run Setup and launch from Start. Keep the PCK beside the executable. Remove the install folder and shortcut to uninstall. Saves are separate.

## 操作 / Controls
鼠标横移，点击或长按场景、按空格投币。中央绿色出口回收，红色损失。两侧按钮升级、暂停与切换自动投币，悬停查看升级效果。ESC 暂停或关闭设置。设置首行切换语言。最低余额点击后用退格和数字修改。短按保存，长按一秒保存退出。窗口关闭自动存档。
Move horizontally and click, hold or use Space to drop. Green returns coins. Red loses them. Hover upgrades for details. ESC pauses or closes settings. Switch language in Settings > Game. Edit reserve with digits and Backspace. Tap Save or hold for one second to save and exit. Auto stays off after hitting the reserve.

## 存档 / Saves
两个版本共用 %APPDATA%\CoinPusher\profiles。最高编号 .cps 为主档，另留三份有效备份。自动回退损坏主档，重开前二次确认，旧档隔离至 archive 子目录。复制存档前关闭游戏。崩溃后若无法启动且确定没有游戏进程，请检查 profiles\writer 内 pid 是否过期。离线产币最多一小时。
Both builds share numbered snapshots. The latest valid snapshot loads automatically. Close the game before copying saves. Offline income is capped at one hour.

## 构建 / Build
在源码根目录用 PowerShell 7 执行以下命令，首次准备工具需要联网。取得工具后可离线重建。
~~~powershell
python scripts/tools.py
./scripts/test.ps1
./scripts/build.ps1
./scripts/bench.ps1
./scripts/soak.ps1
~~~
最后两条分别是核显压力测试和独立后台 30 分钟测试。报告见源码 docs。生产上限 1600，拥挤时暂缓生成，不保证极限投币吞吐。未验证所有硬件或显示缩放。无 Steam SDK。
Original code uses Apache-2.0. See LICENSE, NOTICE, DEPENDENCIES.md and licenses/ for third-party terms.

## 1.0.1 机台
落币线已后移至投币端中央梯形斜坡上方，侧墙向前收窄，推板中央平直、两肩后退。出口实际宽度 1.2 / 11.2 / 1.2，界面显示宽度占比，物理回收率取决于币的实际位置。新局铺设 155 枚后随机增加 100 枚。旧版首次读档会把与新机台相交的币移到安全位置，保留 ID、钱包和等级。请退出旧版后使用新版，避免交替读写不同格式的存档。建议升级前备份 profiles 文件夹。
