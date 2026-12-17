# engine-haxe/data 数据表的来源与重造

`engine-haxe/data/` 保存 20 个构建输入文件，其中包括 17 个 `*-ranges.txt` 区间表、2 个
`*-test.txt` 一致性测试数据与 1 个 `hyph-en-us.tex` 西文断词模式。Haxe 编译期宏读取区间表、字素测试数据与断词模式。
断行测试程序单独读取断行用例。维护者通过生成器更新这些文件。

## 上游文件与固定版本

十六个上游文件都按 URL 与 SHA-256 固定。SHA-256 与输出文件头记录的值相同。

- `emoji-data.txt`：`https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-data.txt`，SHA-256 `80d00f8e616a0ef27fd6b8de3b758c06383b5d917e2977709578e68baf733bf1`
- `emoji-variation-sequences.txt`：`https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-variation-sequences.txt`，SHA-256 `ff1707564aa1f1b2fcf4ec92d609d4cb26940bc0d4dcf07f5328ad6879e84da3`
- `DerivedGeneralCategory.txt`：`https://www.unicode.org/Public/18.0.0/ucd/extracted/DerivedGeneralCategory.txt`，SHA-256 `d6b151d2d40ee9b1876d26f417980f45ffae47b6055ccf7203cb31f07a030f94`
- `LineBreak.txt`：`https://www.unicode.org/Public/18.0.0/ucd/LineBreak.txt`，SHA-256 `ae8cf1970c73f3f1a12d77852df96c4b2b1723ca8b388e36bb5739250c6849de`
- `Scripts.txt`：`https://www.unicode.org/Public/18.0.0/ucd/Scripts.txt`，SHA-256 `0071fd81b6aeae25f6e8bce8efec3066a6476a91b49bdb2f52dc76e817862a6a`
- `ScriptExtensions.txt`：`https://www.unicode.org/Public/18.0.0/ucd/ScriptExtensions.txt`，SHA-256 `5c9d34a922f687726f2a8bcf57d49f905987e51f1b21b58c95a00fbe255cec23`
- `EastAsianWidth.txt`：`https://www.unicode.org/Public/18.0.0/ucd/EastAsianWidth.txt`，SHA-256 `a0cf29eacd00cfcaec4381c6b7c281685f18dbb4e7ff82b4076ccb342ca839aa`
- `PropList.txt`：`https://www.unicode.org/Public/18.0.0/ucd/PropList.txt`，SHA-256 `f438f532e8737bb8a2702126cdf9c4af5e357c58c7acf9d9eb2fc7c1a1d955d6`
- `PropertyValueAliases.txt`：`https://www.unicode.org/Public/18.0.0/ucd/PropertyValueAliases.txt`，SHA-256 `06c4c8eaf7b0bf34abe73b113da1215bd784ac254d4c223600b90267caa4bbbd`
- `DerivedBidiClass.txt`：`https://www.unicode.org/Public/18.0.0/ucd/extracted/DerivedBidiClass.txt`，SHA-256 `d9e23222522551348ea1ccfbb4f62efbf98982afb95840f8959c08ed992c5607`
- `GraphemeBreakProperty.txt`：`https://www.unicode.org/Public/18.0.0/ucd/auxiliary/GraphemeBreakProperty.txt`，SHA-256 `0839dcb79e4ac639ecd538b1abf7c9d22e3f9dd265b7e182d33627aa4d75b45a`
- `DerivedCoreProperties.txt`：`https://www.unicode.org/Public/18.0.0/ucd/DerivedCoreProperties.txt`，SHA-256 `09c928886a178fcafd93c29e4bd59073a058e5a100b716d425cb563ab50f68c9`
- `GraphemeBreakTest.txt`：`https://www.unicode.org/Public/18.0.0/ucd/auxiliary/GraphemeBreakTest.txt`，SHA-256 `b0cf047ee94485bbdc846de2b902f5f8a815f6b674f9d04223cddadd91c9df31`
- `LineBreakTest.txt`：`https://www.unicode.org/Public/18.0.0/ucd/auxiliary/LineBreakTest.txt`，SHA-256 `fd9ff9eca411080085b41471bba79ae19d9db2e16924f9770b8509f1affd3f95`
- `east-asian-spacing.txt`：`https://www.unicode.org/reports/tr59/east-asian-spacing.txt`，SHA-256 `49fe340a964a6e8e0ebc30099709c665cc6138d444b5c36dc336604047f1010f`
- `hyph-en-us.tex`：`https://raw.githubusercontent.com/hyphenation/tex-hyphen/dce23b4eb2df218ec6893b851562316d7cf37355/hyph-utf8/tex/generic/hyph-utf8/patterns/tex/hyph-en-us.tex`，SHA-256 `f4ffcd96c5cbc886bdad23f95dcae8edc3cd3620eae62f7946eceda97c4e68f8`

## 下载上游文件

下载目录使用 `tools/unicode-data/`。该目录写在 `.gitignore` 中，不进入版本库。

```shell
mkdir -p tools/unicode-data
curl -fsS -o tools/unicode-data/emoji-data.txt https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-data.txt
curl -fsS -o tools/unicode-data/emoji-variation-sequences.txt https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-variation-sequences.txt
curl -fsS -o tools/unicode-data/DerivedGeneralCategory.txt https://www.unicode.org/Public/18.0.0/ucd/extracted/DerivedGeneralCategory.txt
curl -fsS -o tools/unicode-data/LineBreak.txt https://www.unicode.org/Public/18.0.0/ucd/LineBreak.txt
curl -fsS -o tools/unicode-data/Scripts.txt https://www.unicode.org/Public/18.0.0/ucd/Scripts.txt
curl -fsS -o tools/unicode-data/ScriptExtensions.txt https://www.unicode.org/Public/18.0.0/ucd/ScriptExtensions.txt
curl -fsS -o tools/unicode-data/EastAsianWidth.txt https://www.unicode.org/Public/18.0.0/ucd/EastAsianWidth.txt
curl -fsS -o tools/unicode-data/PropList.txt https://www.unicode.org/Public/18.0.0/ucd/PropList.txt
curl -fsS -o tools/unicode-data/PropertyValueAliases.txt https://www.unicode.org/Public/18.0.0/ucd/PropertyValueAliases.txt
curl -fsS -o tools/unicode-data/DerivedBidiClass.txt https://www.unicode.org/Public/18.0.0/ucd/extracted/DerivedBidiClass.txt
curl -fsS -o tools/unicode-data/GraphemeBreakProperty.txt https://www.unicode.org/Public/18.0.0/ucd/auxiliary/GraphemeBreakProperty.txt
curl -fsS -o tools/unicode-data/DerivedCoreProperties.txt https://www.unicode.org/Public/18.0.0/ucd/DerivedCoreProperties.txt
curl -fsS -o tools/unicode-data/GraphemeBreakTest.txt https://www.unicode.org/Public/18.0.0/ucd/auxiliary/GraphemeBreakTest.txt
curl -fsS -o tools/unicode-data/LineBreakTest.txt https://www.unicode.org/Public/18.0.0/ucd/auxiliary/LineBreakTest.txt
curl -fsS -o tools/unicode-data/east-asian-spacing.txt https://www.unicode.org/reports/tr59/east-asian-spacing.txt
curl -fsS -o tools/unicode-data/hyph-en-us.tex https://raw.githubusercontent.com/hyphenation/tex-hyphen/dce23b4eb2df218ec6893b851562316d7cf37355/hyph-utf8/tex/generic/hyph-utf8/patterns/tex/hyph-en-us.tex
```

## 校验与重造

校验命令只比较，不写文件：

```shell
python3 tools/unicode-ranges/generate_unicode_ranges.py --source-dir tools/unicode-data --check
```

20 个文件逐字节相同时，命令输出 `20/20 files match` 并以退出码 0 结束；任一文件
缺失或内容不同时，命令列出文件名并以退出码 1 结束。

确认差异符合预期后，去掉 `--check` 写回 `engine-haxe/data/`：

```shell
python3 tools/unicode-ranges/generate_unicode_ranges.py --source-dir tools/unicode-data
```

生成器在解析前校验每个上游文件的 SHA-256，校验失败时以非零退出码结束，不写输出。
`hyph-en-us.tex` 按固定 SHA-256 原样复制，生成器不解析它的内容。

## 输出文件与选择规则

| 输出文件 | 上游文件 | 选择与合并规则 |
|---|---|---|
| `emoji-ranges.txt` | `emoji-data.txt` | 属性 `Emoji`，相邻或重叠的区间合并 |
| `emoji-presentation-ranges.txt` | `emoji-data.txt` | 属性 `Emoji_Presentation`，相邻或重叠的区间合并 |
| `emoji-modifier-base-ranges.txt` | `emoji-data.txt` | 属性 `Emoji_Modifier_Base`，相邻或重叠的区间合并 |
| `extended-pictographic-ranges.txt` | `emoji-data.txt` | 属性 `Extended_Pictographic`，相邻或重叠的区间合并 |
| `emoji-style-variation-ranges.txt` | `emoji-variation-sequences.txt` | 描述以 `emoji style` 开头的序列，取基础码点，相邻区间合并 |
| `unicode-word-character-ranges.txt` | `DerivedGeneralCategory.txt` | 类别以 `L`、`M`、`N` 开头，相邻或重叠的区间合并 |
| `unicode-combining-mark-ranges.txt` | `DerivedGeneralCategory.txt` | 类别以 `M` 开头，相邻或重叠的区间合并 |
| `unicode-number-ranges.txt` | `DerivedGeneralCategory.txt` | 类别以 `N` 开头，相邻或重叠的区间合并 |
| `unicode-symbol-ranges.txt` | `DerivedGeneralCategory.txt` | 类别以 `S` 开头，相邻或重叠的区间合并 |
| `unicode-script-evidence-ranges.txt` | `Scripts.txt` | 东亚文字记 1，其余文字记 2，`Common`、`Inherited`、`Unknown` 省略；同组且相邻的区间合并 |
| `east-asian-spacing-ranges.txt` | `east-asian-spacing.txt` | `W` 记 0，`N` 记 1，`C` 记 3，`O` 作为默认值省略；同值且相邻的区间合并 |
| `script-ranges.txt` | `Scripts.txt`、`PropertyValueAliases.txt` | 值为 Script 的 ISO 15924 代码，四个 ASCII 字节按大端顺序组成一个整数（`Latn` 记 `4C61746E`），与 HarfBuzz `hb_script_t` 的编码相同；`Unknown` 省略；同值且相邻的区间合并 |
| `latin-uppercase-ranges.txt` | `Scripts.txt`、`DerivedGeneralCategory.txt` | 生成器对 Script 为 Latin 且 General_Category 为 Lu 的码点记 1，省略其余码点 |
| `font-script-class-ranges.txt` | `Scripts.txt`、`ScriptExtensions.txt`、`EastAsianWidth.txt`、`DerivedGeneralCategory.txt`、`LineBreak.txt`、`DerivedBidiClass.txt`、`PropertyValueAliases.txt` | 按 ADR 0067 第二阶段第三步的规则取值：1 为东亚文字，2 为拉丁文字，3 为其他从左到右书写的文字，4 为从右到左书写的文字；不命中任何规则的码点省略；同值且相邻的区间合并 |
| `ideographic-ranges.txt` | `PropList.txt` | 属性 `Ideographic`，相邻区间合并 |
| `grapheme-break-ranges.txt` | `GraphemeBreakProperty.txt`、`DerivedCoreProperties.txt` | 高四位记 `InCB`（1 为 Linker，2 为 Consonant，3 为 Extend），低四位记 `Grapheme_Cluster_Break`（编号写在文件头）；`Other` 且 `None` 的码点省略；同值且相邻的区间合并 |
| `grapheme-break-test.txt` | `GraphemeBreakTest.txt` | 去掉注释，每行保留断开标记与码点序列 |
| `line-break-class-ranges.txt` | `LineBreak.txt`、`PropertyValueAliases.txt`、`EastAsianWidth.txt`、`DerivedGeneralCategory.txt`、`emoji-data.txt` | 第三列低六位保存 49 个断行类别的序号。高位依次标记东亚宽度 F/W/H、起引号、止引号、SA 组合符号与未分配的扩展图形码点。默认值为不含标记的 XX。 |
| `line-break-test.txt` | `LineBreakTest.txt` | 去掉注释，每行保留断开标记与码点序列 |
| `hyph-en-us.tex` | `hyph-en-us.tex` | 原样复制，不解析 |

区间表每行为两列或三列十六进制整数，这是 `DataTables.rangesField` 接受的格式，所以
`script-ranges.txt` 把四字母代码写成整数。生成器先按文件顺序应用上游文件中的
`@missing` 行，再应用记录行，得到每个码点的属性值。

东亚文字集合为 Bopomofo、Han、Hangul、Hiragana、Jurchen、Katakana、
Khitan_Small_Script、Nushu、Seal 与 Tangut，`unicode-script-evidence-ranges.txt` 与
`font-script-class-ranges.txt` 读取同一个集合。从右到左文字集合由生成器计算：Script
不是 Common、Inherited、Unknown，并且含有 General_Category 为 L、Bidi_Class 为 R 或 AL
的码点。U+0640 ARABIC TATWEEL 满足后两个条件，但它的 Script 为 Common，所以 Common
不进入这个集合。

`engine-haxe/macros/UnicodePropertyTables.hx` 在编译期合并 `line-break-class-ranges.txt`、
`grapheme-break-ranges.txt`、`font-script-class-ranges.txt`、
`latin-uppercase-ranges.txt` 和 `script-ranges.txt`。
`UnicodeProperties` 按码点查询[共用索引](adr/0067-unicode-property-text-classification.md)。
每个组合的低 11 位保存断行属性，随后 6 位保存字素属性，接下来的 3 位保存字体分类。
再下一位表示该码点是否为拉丁大写字母。
文字代码另存为索引，指向四字母代码表。`UnicodeGraphemeBreakConformanceTest` 逐行检查
`grapheme-break-test.txt`。
`UnicodeIdeographicData` 从 `ideographic-ranges.txt` 读取逐字选取的范围。

`check-properties.ts` 独立展开五个区间文件，逐项检查并要求引擎返回值等于原表对应值。
检查范围包括 U+0000 至 U+10FFFF，以及范围两端各一个越界输入。
`UnicodeLineBreakData` 向基础断行与标点处理提供相同的断行属性。
在仓库根目录执行下列命令，检查 TypeScript 引擎的默认断点，并要求每条结果等于
`line-break-test.txt` 给出的 UTF-16 偏移序列。19,346 条用例使用默认的 AI 与 CJ 解释，不应用中文段落规则。
程序另用 `a§` 和 `中ぁ` 检查 4 种结果，分别切换中文语境与严格避头尾规则。

```shell
nix develop -c boring gen ts --project boring.json
bun tools/unicode-ranges/check-properties.ts
bun tools/unicode-ranges/check-line-break.ts
```

## 选择生成器的理由

十五个 Unicode 上游文件都能从固定 URL 重新下载，下载结果的 SHA-256 与输出文件头
记录的值相同。生成器按上述规则重建 17 个区间表与 2 个一致性测试数据文件，重建结果
与版本库中的文件逐字节相同，`hyph-en-us.tex` 也能按固定提交原样取得。

选择生成器路径的原因有三条。第一，Unicode 版本变化时只需要替换上游文件与
SHA-256 常量，不需要手工编辑区间，区间表与上游数据不会各自变化。第二，审查
更新时 `--check` 给出固定的比较结果，差异范围可以直接读出。第三，文件头中的
记录数与 SHA-256 由同一段代码写出，不再依赖一次性脚本。

## 已知的文件头差异

`unicode-symbol-ranges.txt` 的 `# Records` 行记录 8616 个元素，该数字是区间覆盖
的码点总数；其余区间表在同一位置记录数组元素个数。生成器保留版本库中的写法，
以便重建结果逐字节一致。修改该字段会改动数据文件，需要单独的任务处理。

## Unicode 版本更新流程

1. 修改 `tools/unicode-ranges/generate_unicode_ranges.py` 中的 `UNICODE_VERSION`、
   每个 `PinnedSource` 的 URL 与 SHA-256。`east-asian-spacing.txt` 的发布日期与
   `hyph-en-us.tex` 的固定提交也在此处更新。
2. 按新版本重新下载十六个上游文件。
3. 运行 `--check` 查看差异，再运行不带 `--check` 的命令写回数据。
4. 检查 `git diff -- engine-haxe/data`，确认差异只来自 Unicode 数据变化。
5. 同步 `engine-haxe/src` 中记录来源常量的类，例如
   `UnicodePunctuationLineBreak.DATA_REVISION` 与 `UnicodeEastAsianSpacing.DATA_SHA256`。
6. 运行 `nix develop -c boring verify --project boring.json`，再按上文的命令检查五种属性和断行用例。
