# CoinPusher V1.0 开发状态

2026-12-09，工作树仅限 D:\CoderPlay\CoinPusher。冻结原件均保留。未推送、未发布。先看 git status -- . 与本表，避免重做已完成阶段。

|阶段|状态|结果与证据|
|---|---|---|
|P0|PASS|33e9c29 Godot 4.5.1 / Jolt 5.3.0，真实 x64 导出，Intel Arc B390。p0.log.txt。|
|P1|PASS|e8e1f1a 308 枚，稳定后中央 18、损失 6、剩余 284，零侧漏。tests/physics.gd。|
|P2|PASS|655b887 全等级整数累积器 247 检查零失败。|
|P3|PASS|56bb0c7 10 万特殊抽样，10–550 枚塔、升级溢出、240 例外、持续上限、真实坍塌与缩小。|
|P4|PASS|e5a2014 1–20 双路、扫描、额外 5000 解锁、保留额和生成失败事务。|
|P5|PASS|29a49fc 与 406540c 双语三尺寸、240 DPI、三窗口模式；已修复全屏回退。game.png、menu.png。|
|P6|PASS|3304f68 原子发布、三备份、损坏/失败/写锁、焦点暂停与退出测试。实际断电及系统睡眠未测。|
|P7|PARTIAL|406540c 11 档 GPU 测试完成，5000 档接触溢出已修正。8 小时 headless 长测于北京时间 13:28:57 启动，独立进程和档案。完整时长尚未验收。|
|P8|PARTIAL|Windows ZIP 和安装 EXE 已构建，14 个文件逐一比对，两版启动与关闭成功。断网和默认交互安装未实测，标为 RC。|

## 继续验证
先查看 docs/soak.txt、.tools/soak.log 与 .tools/soak.pid。长测每分钟写入一次，需有 completed UTC 结束行及完整时间跨度才能通过。测试实例运行期间无需再次启动。长测使用 406540c 所含物理经济逻辑，启动之后修复了全屏和余额提示，未改变其物理、经济、存档路径。详细测试及命令见 TEST_REPORT.md、PERFORMANCE_REPORT.md、DISK_REPORT.md、RELEASE_REPORT.md。下一步在具备隔离网络的 Windows 环境完成 E10 并检查交互安装。
