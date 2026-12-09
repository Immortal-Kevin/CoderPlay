# 技术记录
P0 选 Godot 4.5.1 stable f62fdbde1，GDScript + 内置 Jolt + OpenGL 3.3 Compatibility。官方 Windows x64 模板可直接导出，核显已验证。编辑器 163358216 B，仅构建使用。模板 96725504 B，包含引擎及其第三方库，无需另装运行时。未实测其它候选。ZIP 按字节范围获取并验证 CRC。
P0 在 src 临时以 tests/p0.gd 作为 main.gd，执行 .tools/Godot_v4.5.1-stable_win64_console.exe --headless --path src --export-release Windows ../dist/P0.exe，再运行 dist/P0.exe --audio-driver Dummy。130 步退出码 0，见 p0.log.txt。
## 机台与存档
以一枚普通币直径为 1 单位，内宽 16，特殊直径 1.2，巨型 2，厚度 0.24，相对质量按面积。数值模拟重力 22 单位/s²，60 Hz，单帧最多追赶 4 步。使用较厚碰撞体与连续碰撞减少薄片穿模。推板行程 2，周期 150 步。正面 Z≥6.9、质心低于 -0.5 结算，|X|≤5.6 含边界归中央。两侧各 2.4。场景 96+112+100，90 步预稳定。
奖励整塔预留全部数量，最高点上方安全放置，超容量冻结普通判定并保留队列。手动和自动按物理步分别计速。自动产币使用单调毫秒，暂停和设置丢弃经过时间，非暂停休眠跳变单次最多 1 小时。UTC 离线值独立夹限，读档即提交。v1 使用无对象 Variant 二进制及 SHA-256，未知 schema 拒读，当前尚无历史格式可迁移。编号递增快照同目录 rename 发布，避免覆盖唯一有效文件。引擎碰撞接触缓存不跨进程保存。写锁位于 profiles/writer，进程意外退出后依据 PID 回收。
