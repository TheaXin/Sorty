# Sorty 项目收件箱 · 0.1.0 源码预览

2026-12-17，基于 [Sorty](https://github.com/sorty-organizer/Sorty) 的 377e5bd0，保留上游版权及历史。项目收件箱改动 © 2026 TheaXin。全项目按 [GPL-3.0](../LICENSE) 分发，保留第三方许可。此版本尚未发布。

## 安装与使用

在 macOS 15 或以上、装有匹配的完整 Xcode 和 Swift 6 工具链的 Mac 上，从源码根目录执行 `make dev`。成功后打开 `releases/Sorty.app`。上游 README 的下载和更新渠道指向原版。此分支沿用原版应用标识、设置和更新渠道，建议在独立 macOS 测试账户中使用，避免覆盖现有安装。

1. 配置 Sorty 支持的 AI 服务。先选一个仅含样本的目录，使用 Organize（整理）或 Organize and Rename（整理并重命名）。
2. 在 Instructions（指令）中展开「项目收件箱」，填写项目名和规则。例如「只将 MKTG6036 的 PDF 讲义放进 MKTG6036/讲义，其他文件留在原处」。设定本地到期时间并启用。开关绑定当前目录，切换目录后可手动改绑。一次只保存一个项目。
3. 手动开始分析，逐项核对预览的源文件、目标和重命名，再确认应用。规则作为 AI 建议提交给所配置的服务，不能保证模型只选中相关文件。请勿输入敏感信息。
4. 关闭开关或到期后，新分析使用普通设置。已经生成的预览仍可手动确认。到期不会撤销移动或擦除历史。若要重新使用，延长时间并检查开关。自动监控、仅重命名和重新生成不主动加载这组规则。

## 实现与验证

SortyModels 的 ProjectInbox 用独立的 projectInbox.v1 存储 JSON，找不到数据或解码失败时默认关闭。编辑器使用 AppStorage。手动入口通过 TaskLocal 限定作用域，在扫描后再次比较目录和绝对时间。仅向本次分析传入追加指令，避免改写普通指令或长期偏好。项目运行不保留分批续跑点，中断后请重新分析。已有计划通过可选 inboxProject 字段兼容。FolderOrganizer.apply 在真实操作前校验预览提交的计划 UUID，原有目录和操作验证继续生效。UUID 只用于关联计划，不验证同一编号下内容的变化。

在正常工具链上可用以下命令复现独立检查。

```sh
set -e
d=$(mktemp -d)
swiftc -swift-version 6 Sources/SortyModels/ProjectInbox.swift scripts/CheckProjectInbox.swift -o "$d/check"
"$d/check" "$d" save
"$d/check" "$d" verify
```

本机使用临时 VFS 映射避开 CommandLineTools 重复的 SwiftBridging 声明。两个进程测试通过，覆盖关闭、启用、重启读取、目录隔离、到期瞬间和之后、错误编号与无确认阻断、源文件字节不变、正确编号和普通计划放行。测试使用真实策略和合成移动调用，未运行完整文件执行器。变更 Swift 文件语法解析、编辑器独立类型检查及 git diff --check 通过。

本机若同时存在两份 SwiftBridging 声明和过旧的 PackageDescription 私有接口，可在上述 swiftc 前加 `scripts/inbox-clt.sh`，或执行 `scripts/inbox-clt.sh swift package dump-package` 核对包清单。该脚本仅针对 Apple Silicon CommandLineTools，临时优先使用已安装的公开接口，不修改 SDK 或部署目标。

## 发布记录与验收边界

0.1.0 源码预览新增单项目编辑、到期筛选、预览确认校验、两项合成测试和本机兼容脚本。另将撤销操作的回调显式隔离在 MainActor，兼容 Swift 6.1 并发检查。

2026-12-17 执行 `scripts/inbox-clt.sh swift build --target SortyOrganizer` 成功。以下命令在项目根目录的 zsh 中链接实际引擎。实测输出 PASS FolderOrganizer.apply。旧计划解码正常，带项目标记的计划经过编码、解码后，无确认和错误编号均被真实 apply 入口拒绝，源文件内容不变且未创建目标目录。

```zsh
b=.build/arm64-apple-macosx/debug
scripts/inbox-clt.sh swiftc -target arm64-apple-macosx15.0 -parse-as-library -swift-version 6 -I $b/Modules scripts/CheckInboxApply.swift $b/Sorty{FileSystem,Models,AI,FS,Learnings,Organizer}.build/*.swift.o -o "$TMPDIR/checkInboxApply" && "$TMPDIR/checkInboxApply"
```

整包 swift build --product SortyApp 在上游 Permiso 的 OverlayWindowController.swift:496 和 PermisoAssistant.swift:103 失败。本机 Swift 6.1.2 和 macOS 15.5 SDK 缺少 NSGlassEffectView，UNNotificationSettings 也触发跨隔离域报错。建议使用带 macOS 26 SDK 的 Xcode 26 重新构建。尚未验证整包启动、界面交互、真实 AI 分类、确认后的移动或签名。未生成安装包，未发布 GitHub Release。
