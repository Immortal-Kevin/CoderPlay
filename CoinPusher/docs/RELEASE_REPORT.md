# CoinPusher 1.0 Windows x64 RC

本地构建、未签名，未发布。解压运行 dist/CoinPusher-1.0-win64.zip 或双击 dist/CoinPusher-1.0-Setup.exe。直接运行 dist/CoinPusher/CoinPusher.exe。构建脚本 scripts/build.ps1，安装器由 scripts/Setup.cs 编译，首次因 csc 路径分隔符解析失败，已使用 Windows 路径修复。两包最终启动证据见 smoke.txt。长测已按用户确认的 30 分钟标准通过。用户于 2026-12-09 确认断网测试已完成，保留候选版标记。

## 许可证
自主代码及程序生成资产使用 Apache-2.0。两个包内都有 LICENSE、NOTICE、THIRD_PARTY_NOTICES.md、DEPENDENCIES.md、ASSET_LICENSES.md 和 licenses/。依据 [Godot 官方许可说明](https://docs.godotengine.org/en/4.5/about/complying_with_licenses.html) 附完整引擎 COPYRIGHT、LICENSE 和 AUTHORS。MPL 证书数据的独立处理见依赖文档。使用官方标签的整树许可及组件版本说明，未独立审计二进制所有链接符号，不作法律保证。

## 平台
已核对 Valve 的[开源分发说明](https://partner.steamgames.com/doc/sdk/uploading/distributing_opensource)、[接入流程](https://partner.steamgames.com/doc/gettingstarted/onboarding)、[内容问卷](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)与[审核流程](https://partner.steamgames.com/doc/store/review_process)。未来接入 SDK 前需重新核对具体许可兼容性和分发权。上架前应按实际随机奖励、虚拟币无兑现及其他实际内容填写问卷，商店页和构建都需审核。本版未加入 SDK，未操作平台账户、提交审核或付费。
安装器验证模式已在隔离目录实际创建快捷方式并核对目标，未写入用户开始菜单。两个二进制的 SHA-256 见发行目录 SHA256SUMS.txt。
