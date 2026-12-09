# 技术记录
P0 选 Godot 4.5.1 stable f62fdbde1，GDScript + 内置 Jolt + OpenGL 3.3 Compatibility。官方 Windows x64 模板可直接导出，核显已验证。编辑器 163358216 B，仅构建使用。模板 96725504 B，包含引擎及其第三方库，无需另装运行时。未实测其它候选。ZIP 按字节范围获取并验证 CRC。
P0 在 src 临时以 tests/p0.gd 作为 main.gd，执行 .tools/Godot_v4.5.1-stable_win64_console.exe --headless --path src --export-release Windows ../dist/P0.exe，再运行 dist/P0.exe --audio-driver Dummy。130 步退出码 0，见 p0.log.txt。
