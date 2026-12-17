# ADR 0067: 文字分类改用 Unicode 属性

- Status: Proposed
- Date: 2026-12-06
- Relates: [tiqian-cjk/tiqian#22](https://github.com/tiqian-cjk/tiqian/issues/22)（重新核定 CJK 与 Latin
  字符的范围）、[ADR 0002](0002-script-aware-font-metrics.md)（字体度量）、
  [ADR 0009](0009-autospace-policy.md)（中西间距）、[ADR 0019](0019-latin-word-segmentation.md)（西文分词）、
  [ADR 0026](0026-line-end-kinsoku.md)（UAX #14 标点子集）

## 当前分支按以下规则实施提案。

2026 年 12 月 15 日，`feat/unicode-property-classification` 分支采用下文三个待定事项的默认值。
从右到左的文字保留 `Unknown`，字体决定记录 `RightToLeftScriptPendingBidi`。
谚文采用 `CjkText` 字体角色和 `Hang` 文字代码。CJ 仅在 `KinsokuLevel.Strict` 下按 NS 处理，其他档位按 ID 处理。
下文 Context 与探针数据描述改动前的引擎。

`UnicodeShapingScript.input` 在创建 `ShapingInput` 时查找文字代码，Android、Skia 与 Rust 预计算
读取同一个字段。`UnicodeLineBreakData` 为断行与标点处理提供同一张表。
`Uax14BaseBoundary` 在簇边界保留项目指定的断词点，中文标点的避头尾由既有档位决定。
`UnicodePunctuationBoundaryResolver` 仍为行首行尾修复计算引号方向与跨空格的标点约束。
`UnbreakableRanges.emergencyBoundary` 在整词超宽时优先保留这些约束。
默认规则的一致性检查见[数据说明](../unicode-data.md)，测试单独读取断行用例。

### 五种 Unicode 属性共用一份码点索引。

`UnicodePropertyTables` 在编译期读取断行、字素、字体分类、拉丁大写字母与文字代码的区间文件。任一属性发生
改变时，宏记录新的属性组合。相同的组合共用一个编号。宏把每 256 个码点分为一页，每 16 页分为
一组。内容相同的页共用一份区间记录，内容相同的组共用一份页索引。

`UnicodeProperties` 直接按 ASCII 码点读取组合编号。对于其他码点，引擎只在对应页内查找
第一个覆盖该码点的区间终点，再按组合编号读取所需的属性。页内终点与组合编号分别连续存放，
便于传输时压缩重复值。宏将所有列写入一个整数数组，并在编译期计算每列的起点。
Kotlin 生成器可以据此把大数组的赋值分到多个方法中，避免单个类的初始赋值方法超出 JVM 的长度限制。
各平台直接读取静态数据，运行时无需展开全部码点。

### 完整段落在塑造与行首修复时保留词内约束。

`ParagraphShapingStage.planningSegments` 先按空格划分断词范围，`LatinSegmentBreakPlanner` 对每个范围规划一次断点。
`ParagraphShapingStage.shapingSegments` 在字素边界检查文字代码。相邻字素具有不同的明确文字代码时，
引擎分别请求字形。通用字符与继承文字代码的字符沿用所在段的处理方式。塑造分段本身不增加断点。
例如，测试输入 `abcनमस्ते` 分为 `Latn` 和 `Deva` 两次请求，两个片段仍可以作为一个词换行。

`LatinSegmentBreakPlanner` 分别判断单词是否只含字母和组合符号、是否符合英语断词条件以及是否符合
技术字符串规则。只含西里尔字母的单词即使达到技术字符串的长度阈值，只要能放入一整行，仍按词换行。
在整行都容纳不下时，引擎允许在字素边界断开，不插入连字符。

`BreakOpportunity.constraint` 记录断行限制作用于边界的哪一侧。引擎按该字段和字体角色判断中文禁则的适用范围。
规则编号供调试报告显示。
邻接标点时，U+2060、U+00A0、U+202F 和严格模式下小假名的禁断规则仍有效。
`LineRepair.applyKinsokuRepairs` 尝试把行首标点移到上一行时，将后方受保护的字素一同移动。
当行宽不足时，引擎仍可按既有规则悬挂连续点号和附着于行内对象的标点。
`GraphemeClusterLayoutTest` 按完整段落检查以上行为。

### 引擎在改变行宽时复用原文断点。

`WidthIndependentParagraphAnnotation` 的缓存键包含原文和文字样式，文字样式包含语言。
`UnicodeSourceBreaks` 在该段落内分别保存严格档和其他档的原文断点。严格档将小假名所属的 CJ 类解析为 NS，
其他档将 CJ 解析为 ID。每组结果在首次使用时计算。段落因超宽词或技术文本重新请求字形时仍可读取原文断点。

`WidthIndependentLayoutMemo` 在字形簇不变时复用 `Uax14BaseBoundary`。这份结果包含对应到字形簇的
禁断区间、标点约束和调试记录。字形簇改变时，排版引擎按新簇的位置重新计算这些结果。
各档中文避头尾规则仍分别存放在 `planningKinsokuPart` 中。数字与符号能否同行、附着标点能否悬挂，
均按当前可用行宽判断。

`BoundaryGroups` 合并共享字形簇的保护区间。`UnbreakableRanges` 分别保存 Unicode 基础约束和项目约束。
初次断行与行首修复都检查两组区间。如果整组内容超过行宽，紧急断行先放宽 Unicode 基础约束。
当项目保护区间也超过整行时，引擎沿用强制断行规则，保证每行至少排入一个簇。
`WidthIndependentAnnotationCacheTest` 检查档位切换、重新请求字形和两组区间重叠的情况。

## Context

### #22 讨论的对象是手工维护的码点范围

#22 原帖列出 Kotlin 引擎 `isCjkCodePoint` 与 `isLatinCodePoint` 的手工范围，指出范围漏掉扩展 F、
扩展 H、CJK 兼容表意文字补充、部首、IPA 与越南语扩展字母，并询问全角拉丁字母和西夏文等文字应当
如何归类。

[#22](https://github.com/tiqian-cjk/tiqian/issues/22) 的讨论还指出，这些范围主要用于决定按字断行还是按词断行。
讨论中提出了以下四条建议，让引擎按 Unicode 属性处理不同文字。

1. 字体分类使用 `Script` 与 `Script_Extensions`；
2. 断行使用 UAX #14，需要时做局部调整（tailoring）；
3. 中西间距沿用现有的 UTR #59 方案；
4. 西夏文、女书、契丹文等文字按各自的 Unicode 属性处理。

本 ADR 提出这四条建议的实现方案。本节引用的代码都位于 `engine-haxe/src`，Kotlin 引擎已经冻结，
引擎改动只写 Haxe 源码，各目标产物经 boring driver 生成。

### 当前引擎在五处使用手工规则

1. **字体角色。** `CjkFontRoleClassifier.classify`（`font/CjkFontRoleClassifier.hx` 第 15–18 行）
   用 #22 原帖中的同一组范围判定 `CjkText`；第 24–25 行只把 U+0020–U+007E 与 U+00C0–U+024F 判为
   `LatinText`。不在这些范围内的文字（标点、emoji 与符号另有规则）得到 `Unknown`，默认 fallback
   解析器把 `Unknown` 映射到 `symbol-fallback` 字体请求。
2. **簇与断点。** `ClusterRoleResolution.clusterRoleRanges`（`layout/ClusterRoleResolution.hx`
   第 93–118 行）只把连续的 `LatinText` 码点合并为一个 run，其他角色每个码点（连同后随组合符号）
   各成一簇。`ParagraphShapingStage.shapingSegments`（`layout/ParagraphShapingStage.hx` 第 431 行）
   只对 `LatinText` 按 U+0020 切出词与空格。断行器在相邻簇之间枚举断点，再由
   `LineBreakPlanningStage`（第 929–942 行）汇总的 `UnbreakableRanges` 关闭其中一部分。因此一个码点
   是否成簇，直接决定词内能否断行。
3. **UAX #14 只实现了标点子集。** ADR 0026 的 2026-08-11 修订只接入 LineBreak.txt 中 13 个标点类
   （`engine-haxe/data/punctuation-line-break-ranges.txt`），由 `Uax14WesternPunctuationBoundary`
   使用；`linebreak/LineBreakAnalyzer.hx` 中的 `SimpleCharacterLineBreakAnalyzer` 把每个 UTF-16
   位置都报告为可断。
4. **字素分段。** `SourceInteractionBoundaries`（`core/SourceInteractionBoundaries.hx`）用手写条件
   划分字素：`isCombiningMark`（第 161–165 行）只认 U+FFFF 以内的组合符号，文件中没有 Prepend
   （GB9b）与印度系文字连写（GB9c）规则，`engine-haxe/src` 中也没有 `GraphemeBreakTest` 一致性测试。
   这个函数同时服务 `LayoutQueries`（选取与点击定位）、`UnicodeEastAsianSpacing`、
   `ClusterRoleResolution` 与 `ParagraphShapingStage`。
5. **选取粒度。** `LayoutQueries.isHanIdeograph`（`core/LayoutQueries.hx` 第 845 行）另有一份汉字
   范围，上限为 U+323AF，用于决定双击选取按字还是按词。这份范围与第 1 项的上限 U+3134F 不同。

中西间距已经按 UTR #59 查表（ADR 0009 的 2026-07-28 修订），不读取以上任何范围。

### 探针复现了手工规则造成的结果

探针于 2026-12-06 运行：用 `nix develop -c boring gen ts --project boring.json`（boring 修订
`bb39d055f39c28aa02ccee730134f9afe67475bc`）生成 TypeScript 引擎，再用 bun 脚本调用
`ExplainableStubParagraphLayoutEngine`，字号 16px，语言 `zh-Hans`。桩塑造器给每个字符 16px 前进量。
探针脚本没有入库，下表输入可以直接写成 Haxe 测试用例。

| 输入 | 行宽 | 结果 | 原因 |
|---|---|---|---|
| 𬺰（扩展 F）、𱍐（扩展 H）、U+2F800（兼容表意文字补充） | 320px | 字体请求为 `symbol-fallback` | 不在第 1 项的范围内 |
| 𗀀（西夏文）、𛅰（女书）、𘬀（契丹小字）、あ | 320px | 字体请求为 `symbol-fallback` | 同上 |
| `Việt` | 320px | 拆成 `Vi`、`ệ`、`t` 三簇，字体请求依次为 `latin-primary`、`symbol-fallback`、`latin-primary` | U+1EC7 不在第 24–25 行的范围内 |
| `中文мир дома中文` | 112px | 两行为「中文мир д」与「ома中文」 | 西里尔字母逐码点成簇，簇边界成为断点 |
| `中文mir doma中文`（对照） | 112px | 两行为「中文mir」与「doma中文」 | 拉丁字母合并成词 |
| `中` + U+1D167 + `文` | 320px | 插入 2 个中西间距 | U+1D167 被拆成单独字素；按 UAX #29 它属于 Extend，应与「中」同属一个字素，UTR #59 的结果为 0 个间距 |
| `中𗀀A`、`中𛅰A`、`中あA` | 320px | 𗀀、𛅰、あ 与 A 之间各插入 1 个间距 | 间距查 UTR #59，与字体角色无关 |

## Decision（提案）

方案分四个阶段。第零阶段升级并补充数据，第一阶段到第三阶段各自独立提交、独立审查测试差异。

### 第零阶段第一步：现有数据从 Unicode 17.0.0 升级到 18.0.0

Unicode 18.0.0 的版本说明页（`https://www.unicode.org/versions/Unicode18.0.0/`）给出的发布日期为
2026-09-16，`https://www.unicode.org/Public/18.0.0/ucd/ReadMe.txt` 称该目录为 18.0.0 的 final data
files；版本说明页正文仍保留 beta 审阅期的措辞。UAX #14 第 57 版与 UAX #29 第 49 版都已按 18.0.0
重新发布。

第一步按 `docs/unicode-data.md`「Unicode 版本更新流程」把现有五个按 Unicode 版本发布的上游文件从
17.0.0 升到 18.0.0，单独提交，只包含数据表与来源常量。18.0 中影响现有数据表的改动：

- `LineBreak.txt`：U+2012 与 U+2013 由 HH 改为 BA，U+00AD 由 BA 改为 HH（UAX #14 第 57 版）。当前
  `punctuation-line-break-ranges.txt` 中 U+2012、U+2013 为 `HyphenHH`，U+00AD 为 `BreakAfter`；升级后
  U+2012、U+2013 变为 `BreakAfter`，U+00AD 变为 `HyphenHH`，提交前需检查含这三个码点的断行测试。同一版把 LB12a 改为 BA 与 GL 之间不断开；当前标点
  子集没有实现 LB12a，第三阶段实现。
- `Scripts.txt`：新增 Jurchen（女真文，U+18E00–U+19191，部首 U+191A0–U+191D2）与 Seal（小篆，
  U+3D000–U+3FC3F）两种文字，两者的 East_Asian_Width 都是 W；扩展 D 新增 U+2B81E。
- `emoji-data.txt`、`emoji-variation-sequences.txt` 与 `DerivedGeneralCategory.txt` 随新增字符改变区间。

UTR #59 仍是 2024-12-16 的第 1 版，18.0.0 的 UCD 中没有 East_Asian_Spacing 数据文件。现有数据表中
女真文、小篆与 U+2B81E 都按 `@missing` 取 O（本地数据表核对），与拉丁字母相邻时不插入中西间距。
ADR 0009 固定的数据修订保持不变，UTR #59 发布新数据后按 ADR 0009 的流程替换。

### 第零阶段第二步：新增数据沿用现有生成器

先例是 `tools/unicode-ranges/generate_unicode_ranges.py`：每个上游文件以 `PinnedSource` 固定 URL 与
SHA-256，输出写入 `engine-haxe/data/`，Haxe 宏 `DataTables.rangesField` 在编译期读取。UTR #59 数据
就是按这条路径接入的。

新增上游文件（Unicode 18.0.0）：`ScriptExtensions.txt`、`EastAsianWidth.txt`、`PropList.txt`、
`PropertyValueAliases.txt`、`extracted/DerivedBidiClass.txt`、`GraphemeBreakProperty.txt`、
`DerivedCoreProperties.txt`（取 `InCB`）、`GraphemeBreakTest.txt`、`LineBreakTest.txt`。`LineBreak.txt`、
`Scripts.txt`、`DerivedGeneralCategory.txt` 与 `emoji-data.txt` 在第一步升级后继续使用。

| 输出文件 | 上游文件 | 规则 | 使用阶段 |
|---|---|---|---|
| `grapheme-break-ranges.txt` | `GraphemeBreakProperty.txt`、`DerivedCoreProperties.txt` | 每个区间记录 `Grapheme_Cluster_Break` 值与 `InCB` 值 | 一 |
| `grapheme-break-test.txt` | `GraphemeBreakTest.txt` | 去掉注释，保留码点序列与断开位置 | 一 |
| `script-ranges.txt` | `Scripts.txt`、`PropertyValueAliases.txt` | 每个区间记录 Script 的 ISO 15924 四字母代码，例如 `Latn`、`Cyrl`、`Deva` | 二 |
| `font-script-class-ranges.txt` | `Scripts.txt`、`ScriptExtensions.txt`、`EastAsianWidth.txt`、`DerivedGeneralCategory.txt`、`LineBreak.txt`、`extracted/DerivedBidiClass.txt` | 规则见第二阶段第三步，值 1 为东亚文字，2 为拉丁文字，3 为其他从左到右书写的文字，4 为从右到左书写的文字 | 二 |
| `ideographic-ranges.txt` | `PropList.txt` | `Ideographic=Yes` 的区间 | 二 |
| `line-break-class-ranges.txt` | `LineBreak.txt` | 全部断行类别；第三阶段完成后取代 `punctuation-line-break-ranges.txt` | 三 |
| `line-break-test.txt` | `LineBreakTest.txt` | 去掉注释，保留码点序列与断开位置 | 三 |

东亚文字集合 `EAST_ASIAN_SCRIPTS`（生成器第 149 行，原为 Bopomofo、Han、Hangul、Hiragana、
Katakana）加入 Tangut、Nushu、Khitan_Small_Script，以及 18.0.0 新增的 Jurchen 与 Seal。
`unicode-script-evidence-ranges.txt` 读取同一个集合，所以弯引号与破折号的强文本证据也会把这五种文字
计为东亚文字。

`docs/unicode-data.md` 同步更新上游文件清单、下载命令、输出文件表与文件总数。

### 第一阶段：字素分段按 UAX #29 实现

- `core/SourceInteractionBoundaries.hx`：`interactionBoundariesByOffsets`（第 71 行起）、
  `isInteractionExtender`（第 153–159 行）、`isCombiningMark`（第 161–165 行）与谚文辅助函数改为按
  `grapheme-break-ranges.txt` 执行 GB1–GB13 与 GB9c。GB9c 采用 UAX #29 第 49 版的形式，即
  `\p{InCB=Linker} \p{InCB=Extend}* × \p{InCB=Consonant}`；18.0.0 的 `InCB` 值改由 Script_Extensions
  推导，生成器直接读取 `DerivedCoreProperties.txt` 中的结果。公开函数 `interactionBoundaries`、
  `sourceGraphemeBoundaries`、`codePointAtCompat` 的签名保持不变。
- `layout/ClusterRoleResolution.hx`：簇末尾吸收组合符号的循环（第 123–128 行，`isCombining` 在第
  190 行）改为读取同一份字素边界，不再单独判断组合符号。
- 新增数据类读取 `grapheme-break-ranges.txt`，新增一致性测试逐行运行 `grapheme-break-test.txt`。
- 新增测试：`中` + U+1D167 + `文` 不插入中西间距；选取与点击定位不能落在基本字符与星际平面组合
  符号之间。

### 第二阶段：字体角色按 Script、Script_Extensions 与 East_Asian_Width 判定

第二阶段分三步，每步单独提交：第一步只改名，第二步让塑造请求携带文字本身的 Script，第三步修改
分类规则。前两步不改变排版几何：第一步改变协议与调试输出中的角色字符串，第二步改变 Skia-JVM 上
拉丁文的塑造脚本（见下文）；第三步改变字体请求与簇划分。本 ADR 描述
现有代码时沿用 `LatinText`，描述第一步之后的代码时使用 `WesternText`。

#### 第一步：`FontRole.LatinText` 改名为 `WesternText`

第三步之后，这个角色覆盖拉丁、西里尔、希腊、天城等所有从左到右书写的非东亚字母，以及 ASCII 数字
与标点，`LatinText` 的字面范围窄于实际范围。仓库已有同一范围的 Western 用法：
`ContextualQuoteRoleResolver.hasWestern`（`layout/ContextualQuoteRoleResolver.hx` 第 282 行）与
`AdjustmentStylePolicy.allowSinoWesternGapAdjustment`（`clreq/AdjustmentStylePolicy.hx`）都用 Western
指全部非东亚文字。`CjkText` 与 `CjkPunctuation` 的名称与范围相符，不改名。

改动范围：

- `font/FontRole.hx`：改名，并在定义处注释 `WesternText` 的范围：所有从左到右书写的非东亚字母、
  ASCII 数字与 ASCII 标点；不含从右到左书写的文字与 Line_Break=SA 的文字；与
  `ParagraphShapingStage.isLetter` 的字母判定（不含数字与标点）范围不同。
- `engine-haxe/src` 中的引用：`FontRole.LatinText` 写法 268 处（含测试），全部 `LatinText` 单词 347 处。
- 平台代码中的 105 处引用（不含 `platforms/web/server`），包括
  `platforms/web/client/core/src/engine/canvas-fonts.ts` 第 144、151、153 行的字符串比较 `role === "LatinText"`。
- 协议与语料：角色名以字符串写入 `protocol/PlanJson.hx` 第 343 行的 `"role"` 字段与
  `protocol/ReplayKey.hx` 第 43、53 行的塑造与度量回放键，调试原因字符串也带角色名，例如
  `ScriptAwareFontMetricsNormalizer:LatinText:roman-raw`。改名后重新生成预计算段落语料与 Rust 预计算
  产物摘要，先例为提交 `e21e1541f` 与 `b79b6fd88`。
- 宿主字体配置键 `latin`、`latinSerif`、`latinMonospace` 与默认回退请求 `latin-primary` 不改名。

#### 第二步：塑造请求携带 Script

HarfBuzz 按缓冲区的 Script 选择塑造规则与字体中启用的 OpenType 特性（HarfBuzz 手册
`hb_buffer_set_script` 一节）。平台适配器目前从字体角色推出 Script，或使用固定值：

- Android native-font：`platforms/android/native-font/src/main/kotlin/org/tiqian/shaping/android/nativefont/AndroidNativeTextBackend.kt`
  第 277–284 行把 `CjkText`、`CjkPunctuation` 设为 Hani，`LatinText` 设为 Latin，其余角色交给
  `hb_buffer_guess_segment_properties` 推断（`platforms/android/native-font/src/main/cpp/tiqian_native_font.cpp`
  第 602–611 行）；第 198 行把同一个值写入回放证据。
- Skia-JVM：`platforms/compose/skia-jvm/src/jvmMain/kotlin/org/tiqian/shaping/skia/SkiaTextShaper.kt`
  第 150 行对所有段传 `TrivialScriptRunIterator(text, "Hani")`。
- Apple Core Text 与 Web canvas 由平台自行切分脚本，不需要改动。

第三步把天城文等文字并入 `WesternText`。本机用 `hb-shape` 14.2.1 与
`/System/Library/Fonts/Kohinoor.ttc` 塑造 नमस्ते：`--script=deva` 把 स्त 合成一个字形
`uni0938094D0924`；`--script=latn` 与 `--script=hani` 都输出 स、半音符、त 三个字形。没有这一步，
第三步之后天城文在 Android 上会按拉丁脚本塑造。

改动：

- `shaping/TextShaper.hx` 中的 `ShapingInput`（第 17 行）新增 `script` 字段，取 ISO 15924 四字母代码。
- `UnicodeShapingScript.forRange` 为 `CjkText` 中的谚文选择 `Hang`，为其他东亚正文和中文标点选择 `Hani`。
  对于 `WesternText`，引擎采用段内首个排除 Common 和 Inherited 后的文字代码。整段都缺少明确文字代码时，
  引擎采用 `Latn`，例如 `50%`。其他字体角色由平台推断。
- Android 原生接口接收 ISO 15924 代码，C++ 端调用 `hb_script_from_string` 设置缓冲区。
  Android 23 至 30 的 `DeclaredSystemFontConfigCatalog` 为 `WesternText` 先选用系统声明的 `sans-serif` 字体，
  再按声明顺序查找未指定名称和语言的后备字体。
- Skia 测量时读取 `ShapingInput.script`。绘制字形和计算下划线避让区间时，`SkiaTextBlobs.kt` 依据原文范围与
  字体角色调用同一函数取得文字代码。Rust 独立字体会话也按原文选择文字代码，调用方省略原文时采用显示文字。
- 塑造方向保持从左到右（`tiqian_native_font.cpp` 第 601 行、`SkiaTextShaper.kt` 第 149 行），原因见
  「从右到左书写的文字在实现双向重排之前保持现状」一节。

#### 第三步：分类规则改用 Unicode 属性

`font-script-class-ranges.txt` 按以下顺序给码点赋值，第一条命中的规则生效：

1. General_Category 为 L、M、N，且 East_Asian_Width 为 F 或 W：值 1。全角拉丁字母（U+FF21 在
   Scripts.txt 中为 Latin）、全角数字（U+FF10 为 Common）与谚文音节按此条归为东亚文字。
2. Script 属于东亚文字集合：值 1。
3. Script 为 Common 或 Inherited，General_Category 为 L、M、N，且 Script_Extensions 与东亚文字集合有
   交集：值 1。U+FF70（半角长音符）在 Scripts.txt 中为 Common，East_Asian_Width 为 H，Script_Extensions
   为 Hira、Kana，按此条取值 1。按 18.0.0 数据，此条命中 U+02C7、U+02C9–U+02CB、U+0305、U+0323、U+FF70、
   U+FF9E、U+FF9F 共 9 个码点。U+30FC 的 East_Asian_Width 为 W，由规则 1 命中；U+309B 的
   General_Category 为 Sk，不写入表。
4. Script 为 Latin，General_Category 为 L、M、N：值 2。
5. Script 属于从右到左文字集合，General_Category 为 L、M、N：值 4。
6. Script 不属于东亚文字集合与从右到左文字集合，也不是 Common、Inherited、Unknown，General_Category
   为 L、M、N，且 Line_Break 不是 SA：值 3。
7. 其余码点不写入表，沿用现有规则。

从右到左文字集合在生成时计算：Script 不是 Common、Inherited、Unknown，并且含有 General_Category 为 L、
Bidi_Class 为 R 或 AL 的码点，这样的 Script 属于这个集合，例如阿拉伯文、希伯来文、叙利亚文、它拿文与
N'Ko 文，生成器不手写清单。U+0640 ARABIC TATWEEL 的 Script 为 Common，General_Category 为 Lm，
Bidi_Class 为 AL；不排除 Common 时，规则 5 会把 ASCII 数字等 Common 码点判为值 4。规则 5 按
Script 划分，阿拉伯-印度数字（U+0660–U+0669，Bidi_Class 为 AN）与阿拉伯文附加符号随所属文字取值 4，
这些文字的处理与现在完全一致。规则 5 的依据见「从右到左书写的文字在实现双向重排之前保持现状」一节。

规则 6 排除 Line_Break=SA 的文字（泰文、老挝文、高棉文、缅甸文）。这些文字不用空格分词；第二阶段
如果把它们合并为一个 run，按 U+0020 切词后整段都无法断开。它们在第三阶段接入 UAX #14 之前保持
现状。

`CjkFontRoleClassifier.classify` 改为以下顺序：

1. 弯引号上下文规则（第 19–23 行）保留。辅助函数 `isLatin`（第 41–44 行）改为「ASCII 或分类值
   2、3」。
2. U+0020–U+007E 判为 `WesternText`（保留第 24–25 行中的 ASCII 条件，删除 U+00C0–U+024F）。
3. `CjkPunctuation` 明列码点（第 26–29 行）保留。这份清单属于 CLREQ 标点字面策略，U+3005、U+3006、
   U+3007 目前在其中，判定结果保持不变。
4. Emoji（第 30–31 行）保留。
5. 新增：分类值 1 判为 `CjkText`，分类值 2、3 判为 `WesternText`，分类值 4 判为 `Unknown`。删除
   第 15–18 行的手工范围。分类值 4 命中时，分类器同时返回规则名 `RightToLeftScriptPendingBidi`
   （暂定名），字体解析器把它写入 `FontDecision.reason`（`font/FontPolicy.hx` 第 33 行）。写法先例是
   `PreferCjkForAmbiguousPunctuationResolver.hx` 第 22 行写入的
   `"PreferCjkForAmbiguousPunctuationResolver:" + role`。
6. Symbol 与 Unknown 规则保留。

ASCII 数字与 ASCII 标点继续与字母同属 `WesternText`，不单独设角色。字体角色决定字体、度量与成簇
方式，数字与西文标点在这三方面与西文字母相同；需要区分它们的规则已经按码点判定：中西间距的
`modeForNarrow`（`layout/PunctuationGeometryStage.hx` 第 552 行）在数字处选 `cjkDigit` 模式，其余选
`cjkLatin` 模式；标点按 `clreq/PunctuationClass.hx` 分类；数字与符号的成组由
`clreq/NumberSymbolCohesion.hx` 处理。宿主不需要给数字或西文标点单独指定字体。

随之修改的位置：

- `ClusterRoleResolution` 第 93–118 行的合并逻辑不改代码。分类值 2、3 都得到 `WesternText` 后，西里尔、
  希腊、越南语、IPA 与天城文词共用字体角色。`planningSegments` 按空格划分断词范围，
  `shapingSegments` 按文字代码划分塑造请求。从右到左书写的文字与 SA 文字仍逐码点成簇。
- `LatinSegmentBreakPlanner.plan` 用 `isWestern` 判断片段是否使用 `WesternText` 字体角色。
  引擎允许单词两端附带括号、引号和点号。单词连同标点能放入一行时，长度规则不会在词内增设断点。
  英语断词要求词内每个码点的字体分类等于 2。缩写规则还要求每个字母都属于拉丁大写字母。
  引擎在测量断词片段之前检查字素边界，紧急断行也按完整字素计算左右保留长度。
- `LayoutQueries.isHanIdeograph`（第 845 行）改为查 `ideographic-ranges.txt`。汉字、西夏文、女书、
  契丹小字按字选取；假名与谚文的判定（第 811 行按 `Word` 处理）保持不变。

新增测试：探针表中的字体请求与断行结果改为断言；全角字母 `Ａ` 判为 `CjkText`；西里尔词不产生断词点；
天城文词整段塑造，`ShapingInput.script` 为 `Deva`；阿拉伯文、希伯来文的字体请求、簇划分与
`FontDecision.reason` 中的规则名。

### 第三阶段：断行机会以 UAX #14 为基础，再叠加 CLREQ 与项目规则

- 新增 `linebreak/Uax14LineBreakAnalyzer.hx`，实现 `LineBreakAnalyzer` 接口，按
  `line-break-class-ranges.txt` 执行 LB1–LB31，每个断点记录规则编号（例如 `LB28`），写入
  `LayoutDebugInfo.breakOpportunityDecisions`。`SimpleCharacterLineBreakAnalyzer` 删除。
- LB1 的类别解析：AI 在中文语境下解析为 ID；SA、SG、XX 解析为 AL；CJ 在 `KinsokuLevel.Strict` 下
  解析为 NS，其他档位解析为 ID。项目不实现词典分词，SA 文字只在空格处断开，项目文档不声明支持
  泰文等文字的断行。
- `LineBreakPlanningStage` 先读取基础断点，再应用中文禁则和项目约束。字形簇之间有边界时，引擎仍须检查断行规则。
- `UnicodePunctuationBoundaryResolver` 读取分析器给出的开闭标点和小数点断行结果。
  `QuotePairAnalyzer` 保留成对引号绑定，作为 LB15a、LB15b、LB19 的具名调整。
- 断点按以下顺序确定，每一层保留自己的 reason：
  1. 作者指定的断点：强制换行（LB4、LB5）与 U+200B（LB8）；
  2. UAX #14 基础规则；
  3. CLREQ `KinsokuLevel` 对 `CjkPunctuation` 的调整（现有）；
  4. 已命名的项目规则：`NumberSymbolCohesion`、`AttachedAsciiPointMarkKinsoku`、`InlineObjectKinsoku`、
     `ProgressiveTechnical` 网址断点与西文断词断点；
  5. 没有可用断点时，沿用 `ProgressiveBreakDecisions` 现有的 `Emergency` 档在词内断开。
- 新增一致性测试：关闭第 3、4 层后逐行运行 `line-break-test.txt`。LineBreakTest 按 LB1 的默认解析
  编写（AI 解析为 AL，CJ 解析为 NS），测试使用默认解析。
- 实现完成后更新 ADR 0026 修订末尾的说明与 `docs/architecture.md` 中「不宣称完整实现 UAX #14」一段。

### 西夏文、女书、契丹小字、女真文与小篆按各自属性处理

| 方面 | 处理 | 依据 |
|---|---|---|
| 字体角色 | 加入东亚文字集合后判为 `CjkText`，字体请求为 `cjk-primary`，缺字由平台回退链处理 | 第二阶段 |
| 断行 | 按 LineBreak.txt 中的类别执行 UAX #14；类别值在第三阶段生成数据时核对 | 第三阶段 |
| 中西间距 | 西夏文、女书、契丹小字在 UTR #59 中为 W，已能与拉丁字母插入间距；女真文与小篆在现有 UTR #59 数据中为 O，等待 UTR #59 更新 | 探针表、第零阶段第一步 |

### 从右到左书写的文字在实现双向重排之前保持现状

双向重排指按 Unicode 双向算法（UAX #9）把逻辑顺序中从右到左与从左到右混排的文字排成显示顺序。
HarfBuzz 不做双向重排：手册「What HarfBuzz doesn't do」一节要求调用方在塑造前自行执行双向算法，
并在方向改变处切分缓冲区。HarfBuzz 的阿拉伯文连写需要同时满足三个条件：Script 为 Arabic、方向为
从右到左、整个词在同一个缓冲区。本机用 `hb-shape` 14.2.1 与 `/System/Library/Fonts/SFArabic.ttf`
塑造 عربي（U+0639 U+0631 U+0628 U+064A）：

| 参数 | 对应的提椠路径 | 输出 |
|---|---|---|
| `--script=arab --direction=rtl` | 正确参照 | ع 词首形、ر 词尾形、ب 词首形、ي 词尾形 |
| `--direction=ltr`，Script 由推断得出 | 从右到左的文字并入 `WesternText`，且塑造请求携带 Script | ع 独立形、ب 词中形、ي 词首形，等于把词倒过来连写 |
| 每个码点单独塑造 | 现状：`Unknown` 逐码点成簇 | 四个独立形 |

提椠引擎没有实现双向重排（在 `engine-haxe/src` 中检索 `bidi` 为 0 处），`ShapingInput` 没有方向
字段，以下位置把方向固定为从左到右：`tiqian_native_font.cpp` 第 601 行、`SkiaTextShaper.kt` 第 149 行、
`platforms/android/rendering/src/main/kotlin/org/tiqian/android/rendering/AndroidTextRunReplay.kt`
第 91–97 行的 `drawTextRun`（`isRtl` 为 `false`）、`platforms/web/client/core/styles.css` 第 220–221 行的
`direction: ltr` 与 `unicode-bidi: isolate`。在这些条件下，把从右到左的文字并入 `WesternText` 只会把现在的独立字形换成方向
颠倒的连写字形，所以第二阶段第三步的规则 5 让这些文字保持现状：判为 `Unknown`、逐码点成簇、方向
从左到右。项目文档不声明支持从右到左书写的文字，符合 CLAUDE.md 实现约束第 6 条。

双向重排另立 ADR，范围至少包括：

1. UAX #9 解析器，以及 `extracted/DerivedBidiClass.txt`、`BidiBrackets.txt`、`BidiTest.txt`、
   `BidiCharacterTest.txt` 数据；
2. 按嵌入层级切段，`ShapingInput` 增加方向字段，平台适配器处理按显示顺序输出、簇编号递减的
   从右到左塑造结果；
3. `core/LayoutQueries.hx` 第 512–537 行按逻辑顺序累加的坐标，以及光标与点击定位，改为按每行的显示
   顺序计算；
4. 中西间距与行首行尾规则改为在显示边缘判定：间距目前记在西文簇的 leading 或 trailing 一侧，
   `layout/LineAdjustmentStage.hx` 第 486、488 行用逻辑首尾簇作为行边；CSS Text 4 第 8.4.2 节规定
   中西间距在双向重排之后插入；
5. 调试转储、协议、预计算语料与各平台实测。

那份 ADR 实施后，第二阶段第三步的规则 5 取消，从右到左书写的字母改取值 3。

### 中西间距规则保持现状

UTR #59 的数据与算法不变，结果只因第一阶段的字素分段修正而改变。ADR 0009 记录的两项覆盖，即紧贴
前字的 ASCII 点号按 Other 处理、W 与 N 之间的键入空格缩为一个间距，不属于 #22 的范围，保留不动。

### 三个事项需要项目维护者决定

1. **从右到左书写的文字是否新增字体角色。** 本方案让分类值 4 判为 `Unknown`，在 `FontDecision.reason`
   中写明规则名，平台代码不改。另一种做法是新增一个表示暂不支持的角色：显示结果与 `Unknown` 相同，
   但 `SkiaFontMetricsResolver.kt` 第 46–50 行的穷举 `when` 需要增加分支（Apple 前端的
   `CoreTextFontMetricsResolver.swift` 第 32 行调用 `FontRole.usesLatinFace`，新角色在那里取 `cjkFamily`，
   不需要改动），Android 的三个字体目录需要为它指定字体池，双向重排实施后再删除。文字方向由
   双向算法的嵌入层级决定，RLO、LRO 控制符可以改变同一批字符的方向（UAX #9 规则 X4、X5），所以这个
   角色不按方向命名。
2. **谚文是否判为 `CjkText`。** 谚文音节的 East_Asian_Width 为 W，Script 为 Hangul，按本方案的
   规则 1 与规则 2 都得到分类值 1，判为 `CjkText`，按音节断行。若改为让规则 1、2 跳过 Script=Hangul，
   谚文得到分类值 3，按空格分词，与韩文常见的按词断行一致；两种做法下中西间距都按 UTR #59 的 W
   处理。
3. **CJ 类的解析档位。** 本方案把 `KinsokuLevel.Strict` 对应到 NS，其他档位对应到 ID；也可以只在
   None 档对应到 ID。

## 每个阶段按同一组命令验证

每个阶段按以下顺序运行：

```shell
python3 tools/unicode-ranges/generate_unicode_ranges.py --source-dir tools/unicode-data --check
python3 tools/unicode-ranges/generate_unicode_ranges.py --source-dir tools/unicode-data
nix develop -c boring verify --project boring.json
```

第一条只比较不写文件，确认差异来自预期的数据后再执行第二条。第三条完成全部目标的生成、测试与
跨目标比较。第二阶段改变实际字体请求与塑造脚本，需要在 Web、Android 与 Compose Desktop 上检查
扩展汉字、西夏文和全角字母的字形来源，以及天城文词的合字结果。

## Consequences

- 字体角色 `LatinText` 改名为 `WesternText`：协议中的角色字符串、回放键、调试转储与预计算语料随之
  改变。回放版本升到 `tiqian-server-shaping-replay-v2`。客户端在创建字体会话时拒绝旧版本，
  站点需要重新生成预计算数据。宿主字体配置键不变。
- 字体请求改变：扩展 F、扩展 H、兼容表意文字补充、西夏文、女书、契丹小字、女真文、小篆、假名、
  全角字母数字与谚文（取决于决定事项 2）改为 `cjk-primary`；西里尔、希腊、越南语扩展字母、IPA 与
  天城文等从左到右书写的文字改为 `latin-primary`，同一个词只发出一种字体请求。
- 塑造脚本改变：`WesternText` 段按文字本身的 Script 塑造；Skia-JVM 上拉丁文的塑造脚本由 Hani 改为
  Latn。
- 从右到左书写的文字与 SA 文字的字体请求、簇划分与塑造参数不变。
- 断行改变：中文段落中的西里尔词、希腊词按词断行，词距参与 CLREQ 第一档拉伸；第三阶段之后，
  断点由 UAX #14 与具名调整共同决定，不再由簇的划分方式决定。
- 字素分段改变：选取、点击定位、中西间距与簇划分都按 UAX #29 处理星际平面组合符号、Prepend 与
  印度系文字连写。
- 测试轨迹与跨目标期望输出随每个阶段改变，按阶段分别提交与审查。
- `engine-haxe/data/` 增加 7 个文件，第三阶段完成后删除 `punctuation-line-break-ranges.txt`。

## Alternatives considered

- **继续扩充手工范围（#22 原帖的方向）。** 引擎中已有两份手工汉字范围上限不一致
  （`CjkFontRoleClassifier.hx` 第 18 行到 U+3134F，`LayoutQueries.hx` 第 849 行到 U+323AF），
  扩充会增加需要同步的位置，每次 Unicode 新增区块都要人工跟进。
- **沿用 Rust 版的 `Script::Bopomofo | Script::Han`。** 只读 Script 值时，Script 为 Common 而
  Script_Extensions 属于东亚文字的字符（U+30FC）与 Script 为 Latin 的全角字母（U+FF21）都会判错。
- **使用平台自带的 Unicode 库（ICU、`BreakIterator`、`Intl.Segmenter`）。** `docs/architecture.md`
  规定强文本证据不依赖 Android、JVM 或 JS 自带的 Unicode 表；各平台的 Unicode 版本不同，会让同一
  输入在不同目标上得到不同结果。
- **用 Line_Break=ID 判定字体角色。** 断行属性描述断开行为，字体角色描述字形来源。全角逗号与全角
  括号的断行类别是 CL、OP，假名小写字母是 CJ，只按 ID 判定会把这些码点排除在 CJK 字体请求之外。
- **新增 `OtherScriptText`，把西里尔、天城等文字与拉丁文分开。** 字体角色在以下位置不区分这两类文字：
  度量标准化（`font/FontMetrics.hx` 第 69–72 行，`LatinText` 与 `Unknown` 调用同一个 `normalizeRaw`）、
  Web 与 Apple 的逐字缺字回退、Android 的 `NoCoveringFacePlatformDegrade`。需要区分的连字符断词改由
  分类值判定（第二阶段第三步），塑造脚本由第二阶段第二步按文字本身确定。
- **数字与西文标点单独设角色。** 一个簇只带一个字体决定，单独设角色后 `C++`、`50%`、`$100` 会切成
  多段塑造。本机 `hb-shape` 测得 Times New Roman 与 Helvetica（每 em 2048 单位）的 `T.`、`P,` 分段塑造
  后丢失 0.074–0.129 em 的字偶距。宿主不需要给数字或西文标点单独指定字体。
- **`LatinText` 的其他新名称。** `NonCjkText` 与 `NonIdeographicText` 的字面范围包括 `Symbol`、`Emoji`、
  `Unknown` 三个角色的内容；`LetterText` 的字面范围不含数字与标点，且与 `ParagraphShapingStage.isLetter`
  的窄义并存；`IdeographicText` 系列与 Unicode Ideographic 属性（不含假名、谚文）和 CSS Text 4 的
  ideographs（不含谚文）范围不同。
