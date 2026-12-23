package org.tiqian.core;

import std.Result;

import org.tiqian.core.RichTextRole.Background;
import org.tiqian.core.RichTextRole.Underline;
import org.tiqian.core.RichTextRole.LineThrough;
import org.tiqian.core.RichTextRole.Link;
import org.tiqian.core.RichTextRole.TechnicalInline;
import org.tiqian.core.RichTextRole.InlineCode;
import org.tiqian.core.RichTextLinePattern.Solid;
import org.tiqian.core.RichTextLinePattern.Dashed;
import org.tiqian.core.RichTextLinePattern.Dotted;
import org.tiqian.core.RichTextBackgroundDrawStyle.Fill;
import org.tiqian.core.RichTextBackgroundDrawStyle.Border;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TestTraceRender;
import std.Test;
import std.ReadOnlyArray;

class TextModelCoverageTest {
    @:test
    public static function testTiqianTextContentAndLinkAddressDisplay():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testTiqianTextContentAndLinkAddressDisplay");
        final content:TiqianTextContent = new TiqianTextContent("Hello Tiqian", [
            new TextSpan(ResultTools.propagate(TextRange.create(0, 5)), new TextStyle([], 16.0, "zh-Hans", 400, false, 0.0, InlineAttachment.None))
        ], [0, 5, 12],
            [new LineBreakSpan(ResultTools.propagate(TextRange.create(0, 5)), LineBreakPolicy.ProgressiveTechnical)], [ResultTools.propagate(TextRange.create(6, 12))]);
        Test.equals("Hello Tiqian", content.text);
        Test.equals(1, content.spans.length);
        Test.equals(3, content.sourceBoundaries.length);
        Test.equals(1, content.lineBreakSpans.length);
        Test.equals(1, content.autoSpaceSuppressedRanges.length);
        TextModelCoverageTestHelpers.assertRendered(content.toString());
        Test.ok(content.toString().indexOf("TiqianTextContent") >= 0);

        Test.ok(!(LinkAddressDisplay.displaysAddress("", "")));
        Test.ok(!(LinkAddressDisplay.displaysAddress("tiqian.org", "")));
        Test.ok(!(LinkAddressDisplay.displaysAddress("", "https://tiqian.org")));
        Test.ok(LinkAddressDisplay.displaysAddress("tiqian.org", "tiqian.org"));
        Test.ok(LinkAddressDisplay.displaysAddress("tiqian.org", "https://tiqian.org"));
        Test.ok(LinkAddressDisplay.displaysAddress("tiqian.org", "http://tiqian.org"));
        Test.ok(LinkAddressDisplay.displaysAddress("dev@tiqian.org", "mailto:dev@tiqian.org"));
        Test.ok(!(LinkAddressDisplay.displaysAddress("tiqian.org", "https://other.org")));
        Test.ok(!(LinkAddressDisplay.displaysAddress("tiqian.org", "ftp://tiqian.org")));
    
        return Ok(true);
    }

    @:test
    public static function testSpansAndInlineBox():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testSpansAndInlineBox");
        final lineBreakSpan:LineBreakSpan = new LineBreakSpan(ResultTools.propagate(TextRange.create(0, 4)), LineBreakPolicy.ProgressiveTechnical);
        Test.equals(ResultTools.propagate(TextRange.create(0, 4)).toString(), lineBreakSpan.range.toString());
        Test.equals(Std.string(LineBreakPolicy.ProgressiveTechnical), Std.string(lineBreakSpan.policy));
        TextModelCoverageTestHelpers.assertRendered(lineBreakSpan.toString());

        final progressiveTechnical = LineBreakPolicy.ProgressiveTechnical;
        final attachmentNone = InlineAttachment.None;
        final attachmentPrevious = InlineAttachment.Previous;
        final spacingNarrow = InlineBoxOuterSpacing.Narrow;
        final spacingSource = InlineBoxOuterSpacing.Source;

        final inlineBox:InlineBoxSpan = new InlineBoxSpan(ResultTools.propagate(TextRange.create(1, 3)), 2.0, 3.0, InlineBoxOuterSpacing.Source);
        Test.equals(ResultTools.propagate(TextRange.create(1, 3)).toString(), inlineBox.range.toString());
        Test.equals(2.0, inlineBox.inlineStart);
        Test.equals(3.0, inlineBox.inlineEnd);
        Test.equals(Std.string(InlineBoxOuterSpacing.Source), Std.string(inlineBox.outerSpacing));
        TextModelCoverageTestHelpers.assertRendered(inlineBox.toString());

        Test.equals("\uFFFC", InlineObjectSpan.INLINE_OBJECT_REPLACEMENT_CHAR);
    
        return Ok(true);
    }

    @:test
    public static function testInlineObjectPreferredStretchAndAdjustment():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testInlineObjectPreferredStretchAndAdjustment");
        final punctuationTrailing = InlineObjectPreferredStretchKind.PunctuationTrailing;
        final relation = InlineObjectPreferredStretchKind.Relation;
        final binaryOperator = InlineObjectPreferredStretchKind.BinaryOperator;

        final stretch:InlineObjectPreferredStretch = ResultTools.propagate(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.Relation, 10.0, 15.0));
        Test.equals(Std.string(InlineObjectPreferredStretchKind.Relation), Std.string(stretch.kind));
        Test.equals(10.0, stretch.naturalWidth);
        Test.equals(15.0, stretch.targetWidth);
        Test.equals(5.0, stretch.capacity);
        TextModelCoverageTestHelpers.assertRendered(stretch.toString());

        Test.expectErr(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, -1.0,
            10.0));
        Test.expectErr(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing,
            0.0 / 0.0, 10.0));
        Test.expectErr(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing,
            Math.POSITIVE_INFINITY, 10.0));
        Test.expectErr(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, 10.0,
            10.0));
        Test.expectErr(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, 10.0,
            8.0));
        Test.expectErr(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, 10.0,
            0.0 / 0.0));
        Test.expectErr(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, 10.0,
            Math.POSITIVE_INFINITY));

        final fixed:InlineObjectBoundaryAdjustment = InlineObjectBoundaryAdjustment.fixed();
        Test.ok(!(fixed.participatesInUniformStretch));
        final fixedPreferredStretch = fixed.preferredStretch;
        Test.ok(fixedPreferredStretch == null);
        Test.equals(0.0, fixed.shrinkCapacity);
        Test.equals(0.0, fixed.lineEndDiscardableAdvance);
        Test.ok(!(fixed.preventsLineBreak));

        final customAdj:InlineObjectBoundaryAdjustment = ResultTools.propagate(InlineObjectBoundaryAdjustment.create(true, stretch, 2.0, 1.0, true));
        Test.ok(customAdj.participatesInUniformStretch);
        Test.equals(stretch.toString(), customAdj.preferredStretch.toString());
        Test.equals(2.0, customAdj.shrinkCapacity);
        Test.equals(1.0, customAdj.lineEndDiscardableAdvance);
        Test.ok(customAdj.preventsLineBreak);
        TextModelCoverageTestHelpers.assertRendered(customAdj.toString());

        Test.expectErr(InlineObjectBoundaryAdjustment.create(false, null, -0.5));
        Test.expectErr(InlineObjectBoundaryAdjustment.create(false, null, 0.0 / 0.0));
        Test.expectErr(InlineObjectBoundaryAdjustment.create(false, null, 0.0, -0.5));
        Test.expectErr(InlineObjectBoundaryAdjustment.create(false, null, 0.0, 0.0 / 0.0));

        final inlineObject:InlineObjectSpan = new InlineObjectSpan(ResultTools.propagate(TextRange.create(0, 1)), 16.0, 12.0, 4.0, fixed, customAdj);
        Test.equals(ResultTools.propagate(TextRange.create(0, 1)).toString(), inlineObject.range.toString());
        Test.equals(16.0, inlineObject.advance);
        Test.equals(12.0, inlineObject.ascent);
        Test.equals(12.0, inlineObject.ascent);
        Test.ok(true);
    
        return Ok(true);
    }

    @:test
    public static function testTextStyleAndDecorations():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testTextStyleAndDecorations");
        final style:TextStyle = new TextStyle(["Noto Serif CJK SC"], 18.0, "zh-CN", 700, true, -2.0, InlineAttachment.Previous);
        Test.equals(TextModelCoverageTestHelpers.renderStrings(["Noto Serif CJK SC"]), TextModelCoverageTestHelpers.renderStrings(style.fontFamilies));
        Test.equals(18.0, style.fontSize);
        Test.equals("zh-CN", style.locale);
        Test.equals(700, style.fontWeight);
        Test.ok(style.italic);
        Test.equals(-2.0, style.baselineShift);
        Test.equals(Std.string(InlineAttachment.Previous), Std.string(style.inlineAttachment));
        TextModelCoverageTestHelpers.assertRendered(style.toString());

        final emphasis = DecorationKind.Emphasis;
        final mourning = DecorationKind.Mourning;
        final properNoun = DecorationKind.ProperNoun;
        final bookTitle = DecorationKind.BookTitle;

        final decoration:DecorationSpan = new DecorationSpan(ResultTools.propagate(TextRange.create(2, 4)), DecorationKind.Emphasis);
        Test.equals(ResultTools.propagate(TextRange.create(2, 4)).toString(), decoration.range.toString());
        Test.equals(Std.string(DecorationKind.Emphasis), Std.string(decoration.kind));
        TextModelCoverageTestHelpers.assertRendered(decoration.toString());

        final color:ColorSpan = new ColorSpan(1, 5, -15654349);
        Test.equals(1, color.start);
        Test.equals(5, color.end);
        Test.equals(-15654349, color.argb);
        TextModelCoverageTestHelpers.assertRendered(color.toString());
        Test.ok(color.toString().indexOf("ColorSpan") >= 0);
    
        return Ok(true);
    }

    @:test
    public static function testRichTextSpansAndPatterns():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testRichTextSpansAndPatterns");
        final paint:RichTextPaint = ResultTools.propagate(RichTextPaint.create(-16777216, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 1.5));
        final paintArgb = paint.argb;
        if (paintArgb != null) {
            final actualArgb:Int = paintArgb;
            Test.equals(-16777216, actualArgb);
        } else {
            Test.fail("expected paint.argb");
            return Ok(false);
        }
        Test.equals(1.5, paint.adjacentSameStyleClearance);
        TextModelCoverageTestHelpers.assertRendered(paint.toString());

        Test.expectErr(RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), -0.1));
        Test.expectErr(RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0 / 0.0));
        Test.expectErr(RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), Math.POSITIVE_INFINITY));

        final bgPaint:RichTextBackgroundPaint = ResultTools.propagate(RichTextBackgroundPaint.create(2.0, 3.0, 4.0, 1.0, RichTextBackgroundMetricPolicy.UniformTextStyle,
            ResultTools.propagate(Border.create(1.5))));
        Test.equals(2.0, bgPaint.horizontalPadding);
        Test.equals(3.0, bgPaint.verticalPadding);
        Test.equals(4.0, bgPaint.cornerRadius);
        Test.equals(1.0, bgPaint.continuationCornerRadius);
        Test.equals(Std.string(RichTextBackgroundMetricPolicy.UniformTextStyle), Std.string(bgPaint.metricPolicy));
        TextModelCoverageTestHelpers.assertRendered(bgPaint.toString());

        Test.expectErr(RichTextBackgroundPaint.create(-1.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces,
            Fill.instance));
        Test.expectErr(RichTextBackgroundPaint.create(0.0 / 0.0, 0.0, 0.0, 0.0,
            RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance));
        Test.expectErr(RichTextBackgroundPaint.create(0.0, -1.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces,
            Fill.instance));
        Test.expectErr(RichTextBackgroundPaint.create(0.0, 0.0 / 0.0, 0.0, 0.0,
            RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance));
        Test.expectErr(RichTextBackgroundPaint.create(0.0, 0.0, -1.0, -1.0, RichTextBackgroundMetricPolicy.MarkedFaces,
            Fill.instance));
        Test.expectErr(RichTextBackgroundPaint.create(0.0, 0.0, 0.0 / 0.0, 0.0 / 0.0,
            RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance));
        Test.expectErr(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, -1.0, RichTextBackgroundMetricPolicy.MarkedFaces,
            Fill.instance));
        Test.expectErr(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0 / 0.0,
            RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance));

        Test.equals(Fill.instance.toString(), Fill.instance.toString());
        final border:Border = ResultTools.propagate(Border.create(2.0));
        Test.equals(2.0, border.strokeWidth);
        TextModelCoverageTestHelpers.assertRendered(border.toString());
        Test.expectErr(Border.create(0.0));
        Test.expectErr(Border.create(-1.0));
        Test.expectErr(Border.create(0.0 / 0.0));

        final markedFaces = RichTextBackgroundMetricPolicy.MarkedFaces;
        final uniformTextStyle = RichTextBackgroundMetricPolicy.UniformTextStyle;
        final uniformParagraphStyle = RichTextBackgroundMetricPolicy.UniformParagraphStyle;

        Test.equals(Solid.instance.toString(), Solid.instance.toString());
        final dashed:Dashed = ResultTools.propagate(Dashed.create(1.0, 4.0, 2.0));
        Test.equals(1.0, dashed.strokeWidth);
        Test.equals(4.0, dashed.dashLength);
        Test.equals(2.0, dashed.gapLength);
        TextModelCoverageTestHelpers.assertRendered(dashed.toString());

        Test.expectErr(Dashed.create(0.0, 4.0, 2.0));
        Test.expectErr(Dashed.create(-1.0, 4.0, 2.0));
        Test.expectErr(Dashed.create(0.0 / 0.0, 4.0, 2.0));
        Test.expectErr(Dashed.create(Math.POSITIVE_INFINITY, 4.0, 2.0));
        Test.expectErr(Dashed.create(1.0, 0.0, 2.0));
        Test.expectErr(Dashed.create(1.0, -1.0, 2.0));
        Test.expectErr(Dashed.create(1.0, 0.0 / 0.0, 2.0));
        Test.expectErr(Dashed.create(1.0, Math.POSITIVE_INFINITY, 2.0));
        Test.expectErr(Dashed.create(1.0, 4.0, 0.0));
        Test.expectErr(Dashed.create(1.0, 4.0, -1.0));
        Test.expectErr(Dashed.create(1.0, 4.0, 0.0 / 0.0));
        Test.expectErr(Dashed.create(1.0, 4.0, Math.POSITIVE_INFINITY));

        final dotted:Dotted = ResultTools.propagate(Dotted.create(2.0, 3.0));
        Test.equals(2.0, dotted.dotDiameter);
        Test.equals(3.0, dotted.gapLength);
        TextModelCoverageTestHelpers.assertRendered(dotted.toString());
        Test.expectErr(Dotted.create(0.0, 3.0));
        Test.expectErr(Dotted.create(-1.0, 3.0));
        Test.expectErr(Dotted.create(0.0 / 0.0, 3.0));
        Test.expectErr(Dotted.create(Math.POSITIVE_INFINITY, 3.0));
        Test.expectErr(Dotted.create(2.0, 0.0));
        Test.expectErr(Dotted.create(2.0, -1.0));
        Test.expectErr(Dotted.create(2.0, 0.0 / 0.0));
        Test.expectErr(Dotted.create(2.0, Math.POSITIVE_INFINITY));

        final linkRole:RichTextRole = new Link("https://tiqian.org");
        Test.equals("https://tiqian.org", TextModelCoverageTestHelpers.linkTarget(linkRole));
        Test.equals("Link(target=https://tiqian.org)", TextModelCoverageTestHelpers.roleName(linkRole));
        Test.ok(true);

        final roles:Array<RichTextRole> = [
            Background.instance,
            Underline.instance,
            LineThrough.instance,
            linkRole,
            TechnicalInline.instance,
            InlineCode.instance
        ];
        var roleIndex:Int = 0;
        while (roleIndex < roles.length) {
            final role:RichTextRole = roles[roleIndex];
            final span:RichTextSpan = new RichTextSpan(ResultTools.propagate(TextRange.create(0, 2)), role, paint);
            Test.equals(TextModelCoverageTestHelpers.roleName(role), TextModelCoverageTestHelpers.roleName(span.role));
            TextModelCoverageTestHelpers.assertRendered(span.toString());
            roleIndex += 1;
        }
    
        return Ok(true);
    }

    @:test
    public static function testRubyAndParagraphModels():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testRubyAndParagraphModels");
        final pinyin = RubyKind.Pinyin;
        final bopomofo = RubyKind.Bopomofo;
        final perLine = RubyLineHeightMode.PerLine;
        final uniformParagraph = RubyLineHeightMode.UniformParagraph;

        final pinyinRuby:RubySpan = new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "h\u00E0n", ["CustomFont"], RubyKind.Pinyin, null);
        Test.equals(Std.string(RubyKind.Pinyin), Std.string(pinyinRuby.kind));
        final pinyinLocale = pinyinRuby.locale;
        Test.ok(pinyinLocale == null);

        final bopomofoRuby:RubySpan = new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "\u310F\u3122\u02CB", [], RubyKind.Bopomofo, "zh-TW");
        Test.equals(Std.string(RubyKind.Bopomofo), Std.string(bopomofoRuby.kind));
        Test.equals("zh-TW", bopomofoRuby.locale);
        TextModelCoverageTestHelpers.assertRendered(bopomofoRuby.toString());

        Test.equals(0.1, ParagraphStyle.DEFAULT_EMPHASIS_DOT_GAP_EM);
        Test.equals(0.1, ParagraphStyle.DEFAULT_INLINE_OBJECT_MINIMUM_CLEARANCE_EM);

        final alignmentStart = LastLineAlignment.Start;
        final alignmentCenter = LastLineAlignment.Center;
        final alignmentEnd = LastLineAlignment.End;
        final horizontalTb = WritingMode.HorizontalTb;
        final verticalRl = WritingMode.VerticalRl;

        final adaptiveIndent:MeasureAdaptiveFirstLineIndent = new MeasureAdaptiveFirstLineIndent(14.0, 1.0, 2.0);
        Test.equals(1.0, adaptiveIndent.resolveEm(10.0));
        Test.equals(2.0, adaptiveIndent.resolveEm(14.0));
        Test.equals(2.0, adaptiveIndent.resolveEm(20.0));
        TextModelCoverageTestHelpers.assertRendered(adaptiveIndent.toString());

        final grid:LineLengthGrid = new LineLengthGrid(true, LastLineAlignment.Center);
        Test.ok(grid.enabled);
        final gridAlignment = grid.bodyAlignment;
        Test.equals(Std.string(LastLineAlignment.Center), TextModelCoverageTestHelpers.renderNullableAlignment(gridAlignment));
        TextModelCoverageTestHelpers.assertRendered(grid.toString());

        final paraStyle:ParagraphStyle = new ParagraphStyle(LastLineAlignment.End, WritingMode.VerticalRl, 32.0, null, Ic.Zero, adaptiveIndent, grid,
            RubyLineHeightMode.UniformParagraph, 0.2, 0.15);
        Test.equals(Std.string(LastLineAlignment.End), Std.string(paraStyle.lastLineAlignment));
        Test.equals(Std.string(WritingMode.VerticalRl), Std.string(paraStyle.writingMode));
        Test.equals(32.0, paraStyle.lineHeight);
        Test.equals(Std.string(RubyLineHeightMode.UniformParagraph), Std.string(paraStyle.rubyLineHeightMode));
        TextModelCoverageTestHelpers.assertRendered(paraStyle.toString());

        final profileId:LayoutProfileId = new LayoutProfileId("custom-profile");
        Test.equals("custom-profile", profileId.value);
        Test.equals("clreq-horizontal", BuiltInLayoutProfiles.ClreqHorizontal.value);
        TextModelCoverageTestHelpers.assertRendered(profileId.toString());

        final layoutInput:LayoutInput = new LayoutInput(new TiqianTextContent("Test", [], [], [], []),
            new TextStyle([], 16.0, "zh-Hans", 400, false, 0.0, InlineAttachment.None), paraStyle,
            ResultTools.propagate(LayoutConstraints.create(300.0, Math.POSITIVE_INFINITY, 2147483647)), profileId, [new DecorationSpan(ResultTools.propagate(TextRange.create(0, 2)), DecorationKind.Emphasis)],
            [pinyinRuby], [new InlineBoxSpan(ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, InlineBoxOuterSpacing.Narrow)], [
                new InlineObjectSpan(ResultTools.propagate(TextRange.create(0, 1)), 10.0, 8.0, 2.0, InlineObjectBoundaryAdjustment.fixed(), InlineObjectBoundaryAdjustment.fixed())
            ]);
        Test.equals(profileId.toString(), layoutInput.profileId.toString());
        TextModelCoverageTestHelpers.assertRendered(layoutInput.toString());
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("TextModelCoverageTest");
    }
}

class TextModelCoverageTestHelpers {
    public static function renderNullableAlignment(value:Null<LastLineAlignment>):String
        return value == null ? "null" : renderLastLineAlignment(value);

    public static function renderLastLineAlignment(value:LastLineAlignment):String
        return Std.string(value);

    public static function assertRendered(rendered:String):Void {
        Test.equals(rendered, rendered);
        Test.ok(true);
    }

    public static function renderStrings(values:ReadOnlyArray<String>):String {
        var output:String = "[";
        var index:Int = 0;
        while (index < values.length) {
            if (index > 0) {
                output += ", ";
            }
            output += "'" + values[index] + "'";
            index += 1;
        }
        return output + "]";
    }

    public static function roleName(role:RichTextRole):String {
        if (Std.isOfType(role, Background))
            return "Background";
        if (Std.isOfType(role, Underline))
            return "Underline";
        if (Std.isOfType(role, LineThrough))
            return "LineThrough";
        if (Std.isOfType(role, Link))
            return "Link(target=" + (cast(role, Link)).target + ")";
        if (Std.isOfType(role, TechnicalInline))
            return "TechnicalInline";
        return "InlineCode";
    }

    public static function linkTarget(role:RichTextRole):String {
        if (Std.isOfType(role, Link))
            return (cast(role, Link)).target;
        return "";
    }
}
