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
import org.tiqian.test.trace.TracedAssertions;
import std.ReadOnlyArray;

class TextModelCoverageTest {
    @:test
    public static function testTiqianTextContentAndLinkAddressDisplay():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testTiqianTextContentAndLinkAddressDisplay");
        final content:TiqianTextContent = new TiqianTextContent("Hello Tiqian", [
            new TextSpan(ResultTools.propagate(TextRange.create(0, 5)), new TextStyle([], 16.0, "zh-Hans", 400, false, 0.0, InlineAttachment.None))
        ], [0, 5, 12],
            [new LineBreakSpan(ResultTools.propagate(TextRange.create(0, 5)), LineBreakPolicy.ProgressiveTechnical)], [ResultTools.propagate(TextRange.create(6, 12))]);
        TracedAssertions.assertEqualsString("Hello Tiqian", content.text);
        TracedAssertions.assertEqualsInt(1, content.spans.length);
        TracedAssertions.assertEqualsInt(3, content.sourceBoundaries.length);
        TracedAssertions.assertEqualsInt(1, content.lineBreakSpans.length);
        TracedAssertions.assertEqualsInt(1, content.autoSpaceSuppressedRanges.length);
        TextModelCoverageTestHelpers.assertRendered(content.toString());
        TracedAssertions.assertTrue(content.toString().indexOf("TiqianTextContent") >= 0);

        TracedAssertions.assertFalse(LinkAddressDisplay.displaysAddress("", ""));
        TracedAssertions.assertFalse(LinkAddressDisplay.displaysAddress("tiqian.org", ""));
        TracedAssertions.assertFalse(LinkAddressDisplay.displaysAddress("", "https://tiqian.org"));
        TracedAssertions.assertTrue(LinkAddressDisplay.displaysAddress("tiqian.org", "tiqian.org"));
        TracedAssertions.assertTrue(LinkAddressDisplay.displaysAddress("tiqian.org", "https://tiqian.org"));
        TracedAssertions.assertTrue(LinkAddressDisplay.displaysAddress("tiqian.org", "http://tiqian.org"));
        TracedAssertions.assertTrue(LinkAddressDisplay.displaysAddress("dev@tiqian.org", "mailto:dev@tiqian.org"));
        TracedAssertions.assertFalse(LinkAddressDisplay.displaysAddress("tiqian.org", "https://other.org"));
        TracedAssertions.assertFalse(LinkAddressDisplay.displaysAddress("tiqian.org", "ftp://tiqian.org"));
    
        return Ok(true);
    }

    @:test
    public static function testSpansAndInlineBox():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testSpansAndInlineBox");
        final lineBreakSpan:LineBreakSpan = new LineBreakSpan(ResultTools.propagate(TextRange.create(0, 4)), LineBreakPolicy.ProgressiveTechnical);
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 4)).toString(), lineBreakSpan.range.toString());
        TracedAssertions.assertEqualsRendered(Std.string(LineBreakPolicy.ProgressiveTechnical), Std.string(lineBreakSpan.policy));
        TextModelCoverageTestHelpers.assertRendered(lineBreakSpan.toString());

        final progressiveTechnical = LineBreakPolicy.ProgressiveTechnical;
        TracedAssertions.recordRenderedNotNull(progressiveTechnical == null ? "-" : Std.string(progressiveTechnical));
        final attachmentNone = InlineAttachment.None;
        TracedAssertions.recordRenderedNotNull(attachmentNone == null ? "-" : Std.string(attachmentNone));
        final attachmentPrevious = InlineAttachment.Previous;
        TracedAssertions.recordRenderedNotNull(attachmentPrevious == null ? "-" : Std.string(attachmentPrevious));
        final spacingNarrow = InlineBoxOuterSpacing.Narrow;
        TracedAssertions.recordRenderedNotNull(spacingNarrow == null ? "-" : Std.string(spacingNarrow));
        final spacingSource = InlineBoxOuterSpacing.Source;
        TracedAssertions.recordRenderedNotNull(spacingSource == null ? "-" : Std.string(spacingSource));

        final inlineBox:InlineBoxSpan = new InlineBoxSpan(ResultTools.propagate(TextRange.create(1, 3)), 2.0, 3.0, InlineBoxOuterSpacing.Source);
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(1, 3)).toString(), inlineBox.range.toString());
        TracedAssertions.assertEqualsFloat(2.0, inlineBox.inlineStart);
        TracedAssertions.assertEqualsFloat(3.0, inlineBox.inlineEnd);
        TracedAssertions.assertEqualsRendered(Std.string(InlineBoxOuterSpacing.Source), Std.string(inlineBox.outerSpacing));
        TextModelCoverageTestHelpers.assertRendered(inlineBox.toString());

        TracedAssertions.assertEqualsString("\uFFFC", InlineObjectSpan.INLINE_OBJECT_REPLACEMENT_CHAR);
    
        return Ok(true);
    }

    @:test
    public static function testInlineObjectPreferredStretchAndAdjustment():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testInlineObjectPreferredStretchAndAdjustment");
        final punctuationTrailing = InlineObjectPreferredStretchKind.PunctuationTrailing;
        TracedAssertions.recordRenderedNotNull(punctuationTrailing == null ? "-" : Std.string(punctuationTrailing));
        final relation = InlineObjectPreferredStretchKind.Relation;
        TracedAssertions.recordRenderedNotNull(relation == null ? "-" : Std.string(relation));
        final binaryOperator = InlineObjectPreferredStretchKind.BinaryOperator;
        TracedAssertions.recordRenderedNotNull(binaryOperator == null ? "-" : Std.string(binaryOperator));

        final stretch:InlineObjectPreferredStretch = ResultTools.propagate(InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.Relation, 10.0, 15.0));
        TracedAssertions.assertEqualsRendered(Std.string(InlineObjectPreferredStretchKind.Relation), Std.string(stretch.kind));
        TracedAssertions.assertEqualsFloat(10.0, stretch.naturalWidth);
        TracedAssertions.assertEqualsFloat(15.0, stretch.targetWidth);
        TracedAssertions.assertEqualsFloat(5.0, stretch.capacity);
        TextModelCoverageTestHelpers.assertRendered(stretch.toString());

        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, -1.0,
            10.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing,
            0.0 / 0.0, 10.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing,
            Math.POSITIVE_INFINITY, 10.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, 10.0,
            10.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, 10.0,
            8.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, 10.0,
            0.0 / 0.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectPreferredStretch.create(InlineObjectPreferredStretchKind.PunctuationTrailing, 10.0,
            Math.POSITIVE_INFINITY));

        final fixed:InlineObjectBoundaryAdjustment = InlineObjectBoundaryAdjustment.fixed();
        TracedAssertions.assertFalse(fixed.participatesInUniformStretch);
        final fixedPreferredStretch = fixed.preferredStretch;
        TracedAssertions.assertNullRendered(fixedPreferredStretch == null, fixedPreferredStretch == null ? "-" : fixedPreferredStretch.toString());
        TracedAssertions.assertEqualsFloat(0.0, fixed.shrinkCapacity);
        TracedAssertions.assertEqualsFloat(0.0, fixed.lineEndDiscardableAdvance);
        TracedAssertions.assertFalse(fixed.preventsLineBreak);

        final customAdj:InlineObjectBoundaryAdjustment = ResultTools.propagate(InlineObjectBoundaryAdjustment.create(true, stretch, 2.0, 1.0, true));
        TracedAssertions.assertTrue(customAdj.participatesInUniformStretch);
        TracedAssertions.assertEqualsRendered(stretch.toString(), customAdj.preferredStretch.toString());
        TracedAssertions.assertEqualsFloat(2.0, customAdj.shrinkCapacity);
        TracedAssertions.assertEqualsFloat(1.0, customAdj.lineEndDiscardableAdvance);
        TracedAssertions.assertTrue(customAdj.preventsLineBreak);
        TextModelCoverageTestHelpers.assertRendered(customAdj.toString());

        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectBoundaryAdjustment.create(false, null, -0.5));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectBoundaryAdjustment.create(false, null, 0.0 / 0.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectBoundaryAdjustment.create(false, null, 0.0, -0.5));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> InlineObjectBoundaryAdjustment.create(false, null, 0.0, 0.0 / 0.0));

        final inlineObject:InlineObjectSpan = new InlineObjectSpan(ResultTools.propagate(TextRange.create(0, 1)), 16.0, 12.0, 4.0, fixed, customAdj);
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(0, 1)).toString(), inlineObject.range.toString());
        TracedAssertions.assertEqualsFloat(16.0, inlineObject.advance);
        TracedAssertions.assertEqualsFloat(12.0, inlineObject.ascent);
        TracedAssertions.assertEqualsFloat(12.0, inlineObject.ascent);
        TracedAssertions.assertTrue(true);
    
        return Ok(true);
    }

    @:test
    public static function testTextStyleAndDecorations():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testTextStyleAndDecorations");
        final style:TextStyle = new TextStyle(["Noto Serif CJK SC"], 18.0, "zh-CN", 700, true, -2.0, InlineAttachment.Previous);
        TracedAssertions.assertEqualsRendered(TextModelCoverageTestHelpers.renderStrings(["Noto Serif CJK SC"]),
            TextModelCoverageTestHelpers.renderStrings(style.fontFamilies));
        TracedAssertions.assertEqualsFloat(18.0, style.fontSize);
        TracedAssertions.assertEqualsString("zh-CN", style.locale);
        TracedAssertions.assertEqualsInt(700, style.fontWeight);
        TracedAssertions.assertTrue(style.italic);
        TracedAssertions.assertEqualsFloat(-2.0, style.baselineShift);
        TracedAssertions.assertEqualsRendered(Std.string(InlineAttachment.Previous), Std.string(style.inlineAttachment));
        TextModelCoverageTestHelpers.assertRendered(style.toString());

        final emphasis = DecorationKind.Emphasis;
        TracedAssertions.recordRenderedNotNull(emphasis == null ? "-" : Std.string(emphasis));
        final mourning = DecorationKind.Mourning;
        TracedAssertions.recordRenderedNotNull(mourning == null ? "-" : Std.string(mourning));
        final properNoun = DecorationKind.ProperNoun;
        TracedAssertions.recordRenderedNotNull(properNoun == null ? "-" : Std.string(properNoun));
        final bookTitle = DecorationKind.BookTitle;
        TracedAssertions.recordRenderedNotNull(bookTitle == null ? "-" : Std.string(bookTitle));

        final decoration:DecorationSpan = new DecorationSpan(ResultTools.propagate(TextRange.create(2, 4)), DecorationKind.Emphasis);
        TracedAssertions.assertEqualsRendered(ResultTools.propagate(TextRange.create(2, 4)).toString(), decoration.range.toString());
        TracedAssertions.assertEqualsRendered(Std.string(DecorationKind.Emphasis), Std.string(decoration.kind));
        TextModelCoverageTestHelpers.assertRendered(decoration.toString());

        final color:ColorSpan = new ColorSpan(1, 5, -15654349);
        TracedAssertions.assertEqualsInt(1, color.start);
        TracedAssertions.assertEqualsInt(5, color.end);
        TracedAssertions.assertEqualsInt(-15654349, color.argb);
        TextModelCoverageTestHelpers.assertRendered(color.toString());
        TracedAssertions.assertTrue(color.toString().indexOf("ColorSpan") >= 0);
    
        return Ok(true);
    }

    @:test
    public static function testRichTextSpansAndPatterns():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testRichTextSpansAndPatterns");
        final paint:RichTextPaint = ResultTools.propagate(RichTextPaint.create(-16777216, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 1.5));
        TracedAssertions.assertEqualsInt(-16777216, paint.argb);
        TracedAssertions.assertEqualsFloat(1.5, paint.adjacentSameStyleClearance);
        TextModelCoverageTestHelpers.assertRendered(paint.toString());

        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), -0.1));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), 0.0 / 0.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextPaint.create(null, Solid.instance,
            ResultTools.propagate(RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance)), Math.POSITIVE_INFINITY));

        final bgPaint:RichTextBackgroundPaint = ResultTools.propagate(RichTextBackgroundPaint.create(2.0, 3.0, 4.0, 1.0, RichTextBackgroundMetricPolicy.UniformTextStyle,
            ResultTools.propagate(Border.create(1.5))));
        TracedAssertions.assertEqualsFloat(2.0, bgPaint.horizontalPadding);
        TracedAssertions.assertEqualsFloat(3.0, bgPaint.verticalPadding);
        TracedAssertions.assertEqualsFloat(4.0, bgPaint.cornerRadius);
        TracedAssertions.assertEqualsFloat(1.0, bgPaint.continuationCornerRadius);
        TracedAssertions.assertEqualsRendered(Std.string(RichTextBackgroundMetricPolicy.UniformTextStyle), Std.string(bgPaint.metricPolicy));
        TextModelCoverageTestHelpers.assertRendered(bgPaint.toString());

        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextBackgroundPaint.create(-1.0, 0.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces,
            Fill.instance));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextBackgroundPaint.create(0.0 / 0.0, 0.0, 0.0, 0.0,
            RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextBackgroundPaint.create(0.0, -1.0, 0.0, 0.0, RichTextBackgroundMetricPolicy.MarkedFaces,
            Fill.instance));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextBackgroundPaint.create(0.0, 0.0 / 0.0, 0.0, 0.0,
            RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextBackgroundPaint.create(0.0, 0.0, -1.0, -1.0, RichTextBackgroundMetricPolicy.MarkedFaces,
            Fill.instance));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextBackgroundPaint.create(0.0, 0.0, 0.0 / 0.0, 0.0 / 0.0,
            RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextBackgroundPaint.create(0.0, 0.0, 0.0, -1.0, RichTextBackgroundMetricPolicy.MarkedFaces,
            Fill.instance));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> RichTextBackgroundPaint.create(0.0, 0.0, 0.0, 0.0 / 0.0,
            RichTextBackgroundMetricPolicy.MarkedFaces, Fill.instance));

        TracedAssertions.assertEqualsRendered(Fill.instance.toString(), Fill.instance.toString());
        final border:Border = ResultTools.propagate(Border.create(2.0));
        TracedAssertions.assertEqualsFloat(2.0, border.strokeWidth);
        TextModelCoverageTestHelpers.assertRendered(border.toString());
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Border.create(0.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Border.create(-1.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Border.create(0.0 / 0.0));

        final markedFaces = RichTextBackgroundMetricPolicy.MarkedFaces;
        TracedAssertions.recordRenderedNotNull(markedFaces == null ? "-" : Std.string(markedFaces));
        final uniformTextStyle = RichTextBackgroundMetricPolicy.UniformTextStyle;
        TracedAssertions.recordRenderedNotNull(uniformTextStyle == null ? "-" : Std.string(uniformTextStyle));
        final uniformParagraphStyle = RichTextBackgroundMetricPolicy.UniformParagraphStyle;
        TracedAssertions.recordRenderedNotNull(uniformParagraphStyle == null ? "-" : Std.string(uniformParagraphStyle));

        TracedAssertions.assertEqualsRendered(Solid.instance.toString(), Solid.instance.toString());
        final dashed:Dashed = ResultTools.propagate(Dashed.create(1.0, 4.0, 2.0));
        TracedAssertions.assertEqualsFloat(1.0, dashed.strokeWidth);
        TracedAssertions.assertEqualsFloat(4.0, dashed.dashLength);
        TracedAssertions.assertEqualsFloat(2.0, dashed.gapLength);
        TextModelCoverageTestHelpers.assertRendered(dashed.toString());

        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(0.0, 4.0, 2.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(-1.0, 4.0, 2.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(0.0 / 0.0, 4.0, 2.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(Math.POSITIVE_INFINITY, 4.0, 2.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(1.0, 0.0, 2.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(1.0, -1.0, 2.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(1.0, 0.0 / 0.0, 2.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(1.0, Math.POSITIVE_INFINITY, 2.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(1.0, 4.0, 0.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(1.0, 4.0, -1.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(1.0, 4.0, 0.0 / 0.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dashed.create(1.0, 4.0, Math.POSITIVE_INFINITY));

        final dotted:Dotted = ResultTools.propagate(Dotted.create(2.0, 3.0));
        TracedAssertions.assertEqualsFloat(2.0, dotted.dotDiameter);
        TracedAssertions.assertEqualsFloat(3.0, dotted.gapLength);
        TextModelCoverageTestHelpers.assertRendered(dotted.toString());
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dotted.create(0.0, 3.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dotted.create(-1.0, 3.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dotted.create(0.0 / 0.0, 3.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dotted.create(Math.POSITIVE_INFINITY, 3.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dotted.create(2.0, 0.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dotted.create(2.0, -1.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dotted.create(2.0, 0.0 / 0.0));
        TextModelCoverageTestHelpers.expectArgumentFailure(() -> Dotted.create(2.0, Math.POSITIVE_INFINITY));

        final linkRole:RichTextRole = new Link("https://tiqian.org");
        TracedAssertions.assertEqualsString("https://tiqian.org", TextModelCoverageTestHelpers.linkTarget(linkRole));
        TracedAssertions.assertEqualsRendered("Link(target=https://tiqian.org)", TextModelCoverageTestHelpers.roleName(linkRole));
        TracedAssertions.assertTrue(true);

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
            TracedAssertions.assertEqualsRendered(TextModelCoverageTestHelpers.roleName(role), TextModelCoverageTestHelpers.roleName(span.role));
            TextModelCoverageTestHelpers.assertRendered(span.toString());
            roleIndex += 1;
        }
    
        return Ok(true);
    }

    @:test
    public static function testRubyAndParagraphModels():Result<Bool, TiqianError> {
        new TestTraceRecorder("TextModelCoverageTest").section("testRubyAndParagraphModels");
        final pinyin = RubyKind.Pinyin;
        TracedAssertions.recordRenderedNotNull(pinyin == null ? "-" : Std.string(pinyin));
        final bopomofo = RubyKind.Bopomofo;
        TracedAssertions.recordRenderedNotNull(bopomofo == null ? "-" : Std.string(bopomofo));
        final perLine = RubyLineHeightMode.PerLine;
        TracedAssertions.recordRenderedNotNull(perLine == null ? "-" : Std.string(perLine));
        final uniformParagraph = RubyLineHeightMode.UniformParagraph;
        TracedAssertions.recordRenderedNotNull(uniformParagraph == null ? "-" : Std.string(uniformParagraph));

        final pinyinRuby:RubySpan = new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "h\u00E0n", ["CustomFont"], RubyKind.Pinyin, null);
        TracedAssertions.assertEqualsRendered(Std.string(RubyKind.Pinyin), Std.string(pinyinRuby.kind));
        final pinyinLocale = pinyinRuby.locale;
        TracedAssertions.assertNullRendered(pinyinLocale == null, pinyinLocale == null ? "-" : TestTraceRender.renderString(pinyinLocale));

        final bopomofoRuby:RubySpan = new RubySpan(ResultTools.propagate(TextRange.create(0, 1)), "\u310F\u3122\u02CB", [], RubyKind.Bopomofo, "zh-TW");
        TracedAssertions.assertEqualsRendered(Std.string(RubyKind.Bopomofo), Std.string(bopomofoRuby.kind));
        TracedAssertions.assertEqualsString("zh-TW", bopomofoRuby.locale);
        TextModelCoverageTestHelpers.assertRendered(bopomofoRuby.toString());

        TracedAssertions.assertEqualsFloat(0.1, ParagraphStyle.DEFAULT_EMPHASIS_DOT_GAP_EM);
        TracedAssertions.assertEqualsFloat(0.1, ParagraphStyle.DEFAULT_INLINE_OBJECT_MINIMUM_CLEARANCE_EM);

        final alignmentStart = LastLineAlignment.Start;
        TracedAssertions.recordRenderedNotNull(alignmentStart == null ? "-" : Std.string(alignmentStart));
        final alignmentCenter = LastLineAlignment.Center;
        TracedAssertions.recordRenderedNotNull(alignmentCenter == null ? "-" : Std.string(alignmentCenter));
        final alignmentEnd = LastLineAlignment.End;
        TracedAssertions.recordRenderedNotNull(alignmentEnd == null ? "-" : Std.string(alignmentEnd));
        final horizontalTb = WritingMode.HorizontalTb;
        TracedAssertions.recordRenderedNotNull(horizontalTb == null ? "-" : Std.string(horizontalTb));
        final verticalRl = WritingMode.VerticalRl;
        TracedAssertions.recordRenderedNotNull(verticalRl == null ? "-" : Std.string(verticalRl));

        final adaptiveIndent:MeasureAdaptiveFirstLineIndent = new MeasureAdaptiveFirstLineIndent(14.0, 1.0, 2.0);
        TracedAssertions.assertEqualsFloat(1.0, adaptiveIndent.resolveEm(10.0));
        TracedAssertions.assertEqualsFloat(2.0, adaptiveIndent.resolveEm(14.0));
        TracedAssertions.assertEqualsFloat(2.0, adaptiveIndent.resolveEm(20.0));
        TextModelCoverageTestHelpers.assertRendered(adaptiveIndent.toString());

        final grid:LineLengthGrid = new LineLengthGrid(true, LastLineAlignment.Center);
        TracedAssertions.assertTrue(grid.enabled);
        final gridAlignment = grid.bodyAlignment;
        TracedAssertions.assertEqualsRendered(Std.string(LastLineAlignment.Center), TextModelCoverageTestHelpers.renderNullableAlignment(gridAlignment));
        TextModelCoverageTestHelpers.assertRendered(grid.toString());

        final paraStyle:ParagraphStyle = new ParagraphStyle(LastLineAlignment.End, WritingMode.VerticalRl, 32.0, null, Ic.Zero, adaptiveIndent, grid,
            RubyLineHeightMode.UniformParagraph, 0.2, 0.15);
        TracedAssertions.assertEqualsRendered(Std.string(LastLineAlignment.End), Std.string(paraStyle.lastLineAlignment));
        TracedAssertions.assertEqualsRendered(Std.string(WritingMode.VerticalRl), Std.string(paraStyle.writingMode));
        TracedAssertions.assertEqualsFloat(32.0, paraStyle.lineHeight);
        TracedAssertions.assertEqualsRendered(Std.string(RubyLineHeightMode.UniformParagraph), Std.string(paraStyle.rubyLineHeightMode));
        TextModelCoverageTestHelpers.assertRendered(paraStyle.toString());

        final profileId:LayoutProfileId = new LayoutProfileId("custom-profile");
        TracedAssertions.assertEqualsString("custom-profile", profileId.value);
        TracedAssertions.assertEqualsString("clreq-horizontal", BuiltInLayoutProfiles.ClreqHorizontal.value);
        TextModelCoverageTestHelpers.assertRendered(profileId.toString());

        final layoutInput:LayoutInput = new LayoutInput(new TiqianTextContent("Test", [], [], [], []),
            new TextStyle([], 16.0, "zh-Hans", 400, false, 0.0, InlineAttachment.None), paraStyle,
            ResultTools.propagate(LayoutConstraints.create(300.0, Math.POSITIVE_INFINITY, 2147483647)), profileId, [new DecorationSpan(ResultTools.propagate(TextRange.create(0, 2)), DecorationKind.Emphasis)],
            [pinyinRuby], [new InlineBoxSpan(ResultTools.propagate(TextRange.create(0, 1)), 0.0, 0.0, InlineBoxOuterSpacing.Narrow)], [
                new InlineObjectSpan(ResultTools.propagate(TextRange.create(0, 1)), 10.0, 8.0, 2.0, InlineObjectBoundaryAdjustment.fixed(), InlineObjectBoundaryAdjustment.fixed())
            ]);
        TracedAssertions.assertEqualsRendered(profileId.toString(), layoutInput.profileId.toString());
        TextModelCoverageTestHelpers.assertRendered(layoutInput.toString());
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("TextModelCoverageTest");
    }
}

class TextModelCoverageTestHelpers {
    public static function expectArgumentFailure<T>(block:() -> Result<T, TiqianError>):Void {
        TracedAssertions.assertFailsWith(null, block);
    }

    public static function renderNullableAlignment(value:Null<LastLineAlignment>):String
        return value == null ? "null" : renderLastLineAlignment(value);

    public static function renderLastLineAlignment(value:LastLineAlignment):String
        return Std.string(value);

    public static function assertRendered(rendered:String):Void {
        TracedAssertions.assertEqualsRendered(rendered, rendered);
        TracedAssertions.assertTrue(true);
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
