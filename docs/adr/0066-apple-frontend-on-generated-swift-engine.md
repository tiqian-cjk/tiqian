# ADR 0066: Apple 前端改用 boring 生成的 Swift 引擎

- Status: Accepted
- Date: 2026-11-26
- Amends: [ADR 0045](0045-apple-kotlin-native-target.md)（Apple 前端不再经 Kotlin/Native 消费引擎）、
  [ADR 0046](0046-core-text-shaping-adapter.md)（适配器改用 Swift 实现，接口约定不变）、
  [ADR 0047](0047-core-text-rendering-frontend.md)（renderer 与 facade 改用 Swift 实现，取消 XCFramework）

## Context

引擎源码在 `engine-haxe/src/`，boring 从它生成 Kotlin、Swift、Dart、TypeScript、Rust 代码。
`boring.json` 的 `swift-f32` 与 `swift-f64` 两个 bundle 生成 Swift 引擎，boring 的 driver 在
`packages/driver/src/driver/Plan.hx` 用 `swiftc -module-name TiqianEngine` 编译并运行生成的测试。

2026-11-26 之前，Apple 前端仍按 ADR 0045 与 ADR 0047 的方式构建：三个 Gradle 模块
`:platforms:apple:shaping`、`:platforms:apple:frontend:coretext-render`、`:platforms:apple:frontend`
依赖 `:boring-kotlin-f32`，经 Kotlin/Native 打成静态 `Tiqian.xcframework`，再由同目录 Swift
Package 以 `binaryTarget` 引用。这条路径有三项已核实的事实：

1. `module-tests.yml` 在 Linux runner 上只编译 Apple 目标的 klib，不链接 XCFramework，不构建 Swift
   Package，也不执行 appleTest（`tools/module-test-tasks.sh` 把这些任务列为只编译、不运行）。2026-11-11 引擎改为
   生成之后，Apple 的 Kotlin 测试与 Swift 包都没有在任何 CI 中运行过。
2. 构建 XCFramework 需要 Gradle、JDK 25 与 Android SDK 配置（所有 Gradle 模块在配置期都声明
   Android 目标），以及 boring 发布工程的暂存副本。
3. Swift 调用 Kotlin 时，`CGContext` 只能以不透明指针跨越边界，整数参数以 `Int32` 出现。

boring 发布到 tiqian Swift registry 的 `tiqian-engine-f32` 0.1.0-alpha.15 可以在 macOS 上编译并完成
排版，但它的 `Package.swift` 由 `packages/compiler/reflaxe/swift/swiftcompiler/Compiler.hx` 的
`packageManifest()` 生成，没有 `products:`，还无条件声明了归档中不存在的 `Resources` 目录。依赖它的
Swift 包构建失败，报错为 `product 'tiqian-engine' required by package 'consumer' target 'Probe' not found`。

## Decision

1. `AppleGeneratedSwiftEngine`：Apple 前端使用 `swift-f32` bundle 生成的 Swift 引擎。精度与原先
   Apple 端使用的 `kotlin-f32` 相同。
2. Apple 端由 `platforms/apple` 下三个本地 SwiftPM 包组成，目录边界与 AGENTS.md 的模块边界一致：
   - `platforms/apple/engine`：产品 `TiqianEngine`。`Sources/TiqianEngine` 是入库的符号链接，指向
     不入库的 `engine-haxe/out/swift-f32/gen`。该 bundle 设置 `package-shell=none`，boring 只写源码，
     清单由本包维护，`sources` 显式列出 `Runtime.swift`、`org`、`std`。
   - `platforms/apple/shaping`：产品 `TiqianCoreText`，包含 `CoreTextShaper`、
     `CoreTextFontMetricsResolver`、共享字体与 `CTLine` 缓存 `CoreTextSupport`，以及
     `CachingTextShaper`、`CachingFontMetricsResolver`。它实现生成引擎的 `TextShaper` 与
     `FontMetricsResolver` 协议，接口约定沿用 ADR 0046。
   - `platforms/apple/frontend`：模块 `Tiqian`（Core Text renderer、paragraph backend、document
     facade）与模块 `TiqianUI`（视图），唯一产品是 `TiqianUI`。`demo/apple` 与下游应用继续以
     `../../platforms/apple/frontend` 引用该包。
3. 删除三个 Gradle 模块、`Tiqian.xcframework` 与 `build-xcframework.sh`。Kotlin 引擎仍由
   `:boring-kotlin-f32` 发布 Apple Kotlin/Native 坐标，供 Kotlin 使用方消费；`module-tests.yml` 继续
   编译这些坐标的测试 klib。
4. `AppleEngineInvariant`：facade 在调用引擎前已限定所有偏移与宽度，因此引擎对 facade 输入抛出的
   `BoringException` 表示不变量被破坏。facade 以 `preconditionFailure` 停止，并给出失败的调用名与引擎
   错误，不推测替代布局或几何。
5. 文本边界：引擎以 UTF-16 码元数组 `[UInt16]` 表示字符串。`CTLine` 由码元直接构造，`Document`
   以码元保存源文本，所有偏移都是 UTF-16 偏移。`String` 与码元数组的转换集中在
   `TiqianCoreText/EngineInterop.swift`。
6. 发布路径暂不依赖 registry 上的 `tiqian-engine-f32`。boring 的 `packageManifest()` 写出 `products:`
   并只在存在资源时声明 `resources` 之后，再决定发布版本如何引用 registry 包。

## Consequences

- 构建 Apple 前端的步骤变为：先执行 `nix develop -c boring gen swift-f32 --project boring.json`，
  再在 `platforms/apple/frontend` 执行 `swift build` 或在 Xcode 打开 `demo/apple`。不再需要 Gradle、
  JDK 与 Android SDK。
- `TiqianUI` 的公共接口不变：`CJKText`、`CJKTextView`、`CJKBlock`、`Indent`、`ListMarker` 与
  `AttributedString` 属性键保持原名。`Tiqian` 模块的 facade 接口改为 Swift 原生类型：偏移为 `Int`，
  绘制方法为 `draw(in: CGContext, canvasHeight:)`，`DocBuilder` 与 `ParagraphContent` 的首个参数不带
  标签，装饰以 facade 枚举 `Decoration` 表示。
- boring 的 Swift 后端生成无标签参数。替换 `ExplainableStubParagraphLayoutEngine` 第 11 个参数
  `textShaper` 时必须写出前 10 个参数；`appleParagraphEngine()` 对其余参数使用
  `ParagraphLayoutEngine.hx` 在参数为 null 时所用的默认构造。`DocBuilder` 从 `ParagraphStyle()` 读取
  默认值，不重复写数值。
- Kotlin appleTest 的 50 个用例移植为 XCTest，放在 `TiqianCoreTextTests` 与 `TiqianTests`。只检查
  `cfRange` 辅助函数的 1 个用例随该函数删除；新增 OpenType feature 语法解析、缓存淘汰顺序与汉字数字
  格式化 3 个用例，移植后共 52 个。连同 `TiqianUITests` 原有的 5 个 macOS 视图用例，macOS 共 57 个。
  斜体用例的度量改为字形上半与下半墨迹重心的水平差：原用例比较最右墨迹列，
  「永」的最右墨迹是靠近基线的捺笔，斜切位移很小，macOS 27 上只有 2 px，低于原阈值 4 px。
- Swift 包尚未进入 CI。tiqian flake 的 devShell 已在 `aarch64-darwin` 上求值并完成生成（见 Verification）；
  在 macOS runner 上运行还需要 Xcode 与 iOS 模拟器运行时，`swift test` 与 `xcodebuild` 在 Nix shell 之外执行。

## Alternatives

- 保留 Kotlin/Native XCFramework：Apple 构建继续依赖 Gradle、JDK 与 Android SDK 配置，Swift 与引擎之间
  多一层 Objective-C 导出，XCFramework 链接也仍不在 CI 覆盖范围内。
- 立即依赖 registry 上的 `tiqian-engine-f32`：生成的清单没有 `products:`，Swift 包无法依赖，见 Context
  中的报错。
- 把生成源码复制进 `platforms/apple/engine`：每次 `boring gen` 之后副本都会与生成结果不一致，并会把
  生成物带入版本库。

## Verification

- 环境：macOS 27.0，Xcode 27.2（Swift 6.4.2），Determinate Nix 3.24.3，iOS 27.2 模拟器运行时。
- 生成：`nix develop -c bash -c 'bash tools/setup-haxe-env.sh && boring gen swift-f32 --project boring.json'`
  输出 `bundle driver: ok`，生成器修订为 boring `4a87c173`（`.haxelib/boring/git/.boring-flake-revision`），
  `engine-haxe/out/swift-f32/gen` 含 239 个 `.swift` 文件与 `_GeneratedFiles.txt`，根目录的 `Test.swift`
  由 `sources:` 排除。tiqian 修订为 `dd504925`（tag `v0.1.0-alpha.15`）。
- macOS：在 Nix shell 之外执行 `swift test`，`platforms/apple/shaping` 18/18 通过，
  `platforms/apple/frontend` 39/39 通过（`TiqianTests` 34，`TiqianUITests` 5）。
- iOS：`xcodebuild test`，目标 `platform=iOS Simulator,name=iPhone 18 Pro`，scheme `TiqianCoreText`
  18/18 通过，scheme `TiqianUI` 41/41 通过（`TiqianTests` 34，`CJKIOSViewTests` 7）。
- demo：`demo/apple` 的 `TiqianDemo` 与 `TiqianDemo-iOS` 均 `BUILD SUCCEEDED`。macOS 应用窗口截图与
  iOS 模拟器截图中，拼音、注音、着重号、专名号、书名号、示亡号、链接下划线、行尾连字符与列表凸排
  均按 `LayoutResult` 绘制。

## Amendment (2026-11-29): ViewportFirstDocumentLayout 与 ViewportFirstStableScrollExtent

### Context

修订前，`DocBuilder.layout(width:)` 在每次跨格（可用宽度跨过字号整数倍）和每次内容变化时排完整篇
文档，`CJKTextView` 在主线程同步等待结果；`Document.draw` 第一次绘制时为全部块生成 Core Text
绘制列表，即使块不在可视区域内。测量程序用 `docs/adr/*.md` 中互不相同的中文段落构造文档，
字号 18 pt，视图宽 596 pt、高 800 pt，冷启动进程，7 次取中位数。300 段文档从设置视图尺寸到
首屏绘制完成需要 169.9 ms 排版加 121.8 ms 绘制，跨一格需要 8.6 ms 排版加 110.8 ms 绘制；30 段
文档分别为 33.3 ms 加 16.5 ms 与 0.9 ms 加 10.3 ms。

### Decision

`ViewportFirstDocumentLayout`：`DocBuilder.layoutSession(width:)` 返回 `DocumentLayoutSession`，
session 按文档顺序逐批排版创作块。一个块的位置只依赖它前面各块的高度，所以已排出的前缀不再移动，
完成的 session 与一次排完整篇的结果逐块相同；`DocBuilder.layout(width:)` 改为排完一个 session。
`ViewportFirstBatchSize` 规定每批的创作块数等于并行引擎数，每批让
`AppleParagraphEngines.layout` 的每个引擎排一段。

`CJKTextView` 的画布（`Sources/TiqianUI/CJKText.swift`）在跨格或内容变化时同步排到可视区域底边，
然后由 `ViewportFirstLayout`（`Sources/TiqianUI/ViewportFirstLayout.swift`）在主线程分片排其余块，
每片约 8 ms，与 ADR 0039 `ParagraphAtomicRelayoutCommit` 的分片预算相同；每片排版之后为新块生成
绘制列表。新的跨格或内容变化使未执行的分片失效。点选与链接命中遇到尚未排版的区域时，先同步排到该
区域底边。macOS 的绘制只收到可视区域内的脏矩形，同样先排到脏矩形底边再绘制。

`ViewportFirstDrawExtent`：iOS 画布跨格后沿用上一格的完整高度，`contentMode = .redraw` 让 UIKit 的
显示阶段把整张画布交给 `draw(_:)`。显示阶段（画布覆写的 `draw(_:in:)` 标记这一阶段）只排到滚动视图
的可视区域底边，画布其余部分留空。`ViewportFirstLayout.onExtend` 在分片、点选、滚动或
`completeNow()` 每次延长已排前缀时报告新增的纵向区间，画布对该区间调用 `setNeedsDisplay(_:)`，
所以分片排出的区域在下一次显示时画出，不必等整篇排完。宿主把画布画进自己的图形上下文时（例如截取
整张画布），`draw(_:)` 先排到所给矩形的底边再绘制。

`ViewportFirstStableScrollExtent`：画布交给滚动视图的内容高度只取自已完成的 session。session
完成之前，同一内容跨格时沿用上一格的精确高度，新内容取可视区域高度，因此滚动条长度只变化一次，
变化后即为精确值。

需要整篇文档的操作先同步排完 session：macOS 的全选、无障碍值与无障碍选区设置，iOS 的无障碍值与
`UITextInput` 查询。session 与分片只在主线程运行，不加锁。

`SelectionDocumentExtent`：macOS 的复制（`selectedClipboardText`）与无障碍选中文本
（`selectedSourceText`）在选区整体位于已排前缀之内时读取前缀，否则先排完 session。前缀中的块不再
移动，前缀范围内的源文本与剪贴板文本因此与完整文档相同。全选之后跨格会开始新的 session，这时选区
超出前缀，读取会先排完整篇。

### Consequences

- 新内容显示首屏之后、session 完成之前，滚动范围等于可视区域，不能滚出首屏；300 段文档的这段
  时间为 280 ms。
- macOS 菜单校验在 session 未完成时把「全选」视为可用，校验本身不触发排版。
- 总工作量不变：300 段文档冷启动排完全部块并生成全部绘制列表共 279.7 ms，修订前为
  169.9 ms 加 121.8 ms。

### Verification

- 首屏（同步排版加首次绘制）：300 段文档 15.5 ms 加 10.8 ms，30 段文档 15.0 ms 加 10.5 ms；跨一格
  分别为 1.7 ms 加 5.5 ms 与 0.6 ms 加 4.8 ms。测量条件同 Context。
- `DocumentLayoutSessionTests` 检查分批排版与一次排完整篇的块位置、行范围和文档高度逐块相等。
  `CJKMacViewTests` 与 `CJKIOSViewTests` 检查 60 段文档的内容高度先等于可视区域高度、再一次变为
  精确高度，并检查 session 完成前的全选与无障碍值返回整篇原文。
- macOS 在 Nix shell 之外执行 `swift test`：`platforms/apple/frontend` 48/48 通过（`TiqianTests` 40，
  `TiqianUITests` 8），`swift test --sanitize=thread` 同样 48/48 通过且无 ThreadSanitizer 告警。iOS
  `xcodebuild test`（scheme `TiqianUI`，`iPhone 18 Pro` 模拟器）49/49 通过（`TiqianTests` 40，
  `CJKIOSViewTests` 9）。`demo/apple` 的 `TiqianDemo` 与 `TiqianDemo-iOS` 均 `BUILD SUCCEEDED`。

## Amendment (2026-12-08): 塑造缓存按字符簇范围取键（ShapingCacheKey）

`CachingTextShaper` 原以整个 `ShapingInput` 为键。生成的 `ShapingInput.hash(into:)` 与 `==` 都读取整段
`text`，而引擎每个汉字调用一次塑造器，所以一段 n 字的段落每次排版要哈希并比较约 n² 个 UTF-16 单元。
修订后键改为 `ShapingCacheKey`，只含 `CoreTextShaper` 读取的字段：`range`、`range` 内的源文字、
`displayText`、`style`、`fontDecision` 与 `openTypeFeatures`。`CachingTextShaper` 的初始化文档写明委托方只能读取
`range` 内的 `text`。

2026-12-08 用 `docs/adr` 段落每 5 段拼成 1 段（约 380 字）的 300 段语料，在 20 至 40 字宽之间测量：首次排版的进程
退休指令数从 19054 M 条降到 16985 M 条（-10.9%），重排不变（重排不调用塑造器），6300 次重排的行范围、簇范围、
宽度与基线逐项相等。普通长度段落的首次排版减少 1.5%。测试 `ShapingCachesTests.testKeyReadsTheRangeNotTheWholeParagraph`
检查：两段在同一范围内文字相同的段落共用一条缓存，范围内文字或范围不同时各自塑造。
