# CoinPusher V1.0
P0 进行中。已读取冻结规格及指令。Windows x64 / Intel Arc B390，使用 scripts/tools.py 分段获取 Godot 4.5.1 和官方 Windows release 模板，ZIP CRC 校验。P1–P8 尚未验收。
P0 PASS。刚体由 Z=0 推至 1.538565，核显 60 FPS 瞬时读数，PCK 3656 B。开始 P1。
P1 PASS。tests/p1.gd，种子421，见 p1.txt。上层96+下层112+随机100，稳定90步，推板三周期，边界归中央。
P2 PASS。tests/core.gd 247 项检查，0 失败，三线合计 42000，另 5000 在 P4 验证。
P3 基础验收通过。tests/reward.gd 已复测，10万抽样34938/35054/15089/14919，塔大小10至550，独立刚体。容量与坍塌压力留 P7。
P4 核心通过。tests/input.gd 独立1–20速率、双倍失败、余额保护、扫描与解锁。UI隔离在P5。
P5 双语 HUD 与设置已运行，截图 game.png/menu.png。保存回调待 P6。多屏物理 DPI 尚未测试。
P6 tests/save.gd 与 lifecycle.gd 完成。44208字节测试快照，隔离目录，故障注入、备份、离线、输入与暂停组合均完成断言。
P7 PARTIAL。11 档 GPU 测量完成，已修复 5000 档接触缓存不足，最高生产 1600。8 小时运行中。实测发现全屏切换回退，调整顺序后 240 DPI 三种尺寸及窗口模式复测完成。
