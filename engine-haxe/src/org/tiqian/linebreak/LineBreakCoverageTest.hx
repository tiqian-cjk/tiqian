package org.tiqian.linebreak;
import org.tiqian.core.TextRange;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.linebreak.Uax14LineBreakAnalyzer;
import org.tiqian.linebreak.UnicodePunctuationLineBreak.UnicodePunctuationLineBreakClass;
import org.tiqian.linebreak.BreakOpportunity.ForbiddenBreak;
import org.tiqian.linebreak.Hyphenator.NoHyphenator;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class LineBreakCoverageTest {
    @:test public static function testBundledHyphenationResource():Void {
        new TestTraceRecorder("LineBreakCoverageTest").section("testBundledHyphenationResource");
        final table = EnglishHyphenationPatterns.table();
        Test.ok(table.patternCount() > 0);
        Test.ok(table.exceptionCount() > 0);
    }

    @:test public static function testLineBreakModelsAndEnums():Result<Bool, TiqianError> {
        new TestTraceRecorder("LineBreakCoverageTest").section("testLineBreakModelsAndEnums");
        final o = new BreakOpportunity(5, BreakKind.Allowed, "TestReason", 10);
        Test.equals(5, o.index);
        Test.equals(Std.string(o.kind), Std.string(BreakKind.Allowed));
        Test.equals(10, o.penalty);
        Test.equals("TestReason", o.reason);
        final c = new BreakOpportunity(5, BreakKind.Problematic, "TestReason", 10);
        Test.equals(Std.string(c.kind), Std.string(BreakKind.Problematic));
        final oc = new BreakOpportunity(5, BreakKind.Allowed, "TestReason", 10);
        Test.equals(o.toString(), oc.toString());
        Test.ok(o.toString() == oc.toString());
        Test.ok(o.toString().indexOf("BreakOpportunity") >= 0);
        var i = 0;
        final kinds:Array<BreakKind> = [Allowed, Forbidden, Required, Problematic];
        while (i < kinds.length) {
            i++;
        }
        final f = new ForbiddenBreak(ResultTools.propagate(TextRange.create(2, 6)), "ForbiddenReason");
        Test.equals(f.range.toString(), ResultTools.propagate(TextRange.create(2, 6)).toString());
        Test.equals("ForbiddenReason", f.reason);
        final fc = new ForbiddenBreak(ResultTools.propagate(TextRange.create(2, 6)), "ForbiddenReason");
        Test.equals(f.toString(), fc.toString());
        Test.ok(f.toString() == fc.toString());
        Test.ok(f.toString().indexOf("ForbiddenBreak") >= 0);
    
        return Ok(true);
    }

    @:test public static function testMandatoryBreakAndZeroWidthSpaceCodePoints():Void {
        new TestTraceRecorder("LineBreakCoverageTest").section("testMandatoryBreakAndZeroWidthSpaceCodePoints");
        final yes:Array<Int> = [10, 11, 12, 13, 133, 8232, 8233];
        var i = 0;
        while (i < yes.length) {
            Test.ok(LineBreakFns.isMandatoryBreakCodePoint(yes[i]), "Code point " + yes[i] + " should be mandatory break");
            i++;
        }
        final no:Array<Int> = [32, 65, 0, 8203, 8234];
        i = 0;
        while (i < no.length) {
            Test.ok(!(LineBreakFns.isMandatoryBreakCodePoint(no[i])), "Code point " + no[i] + " should not be mandatory break");
            i++;
        }
        Test.ok(LineBreakFns.isZeroWidthSpaceCodePoint(8203));
        Test.ok(!(LineBreakFns.isZeroWidthSpaceCodePoint(8204)));
        Test.ok(!(LineBreakFns.isZeroWidthSpaceCodePoint(8288)));
        Test.ok(!(LineBreakFns.isZeroWidthSpaceCodePoint(65279)));
        Test.ok(!(LineBreakFns.isZeroWidthSpaceCodePoint(32)));
    }

    @:test public static function testUax14LineBreakAnalyzer():Void {
        new TestTraceRecorder("LineBreakCoverageTest").section("testUax14LineBreakAnalyzer");
        final a = new Uax14LineBreakAnalyzer(false, true);
        final e = a.analyze("");
        Test.equals("[]", LineBreakCoverageTestHelpers.renderBreaks(e));
        final s = a.analyze("A");
        Test.equals(1, s.length);
        Test.equals(1, s[0].index);
        Test.equals("Required", Std.string(s[0].kind));
        Test.equals("LB3", s[0].reason);
        final m = a.analyze("abc");
        Test.equals(3, m.length);
        Test.equals("Forbidden", Std.string(m[0].kind));
        Test.equals("Forbidden", Std.string(m[1].kind));
        Test.equals("Required", Std.string(m[2].kind));
        final l = a.analyze("a\nb");
        Test.equals(3, l.length);
        Test.equals("Forbidden", Std.string(l[0].kind));
        Test.equals("Required", Std.string(l[1].kind));
        Test.equals("LB5", l[1].reason);
        Test.equals("Required", Std.string(l[2].kind));
        final cr = a.analyze("a\r\nb");
        Test.equals(4, cr.length);
        Test.equals("Forbidden", Std.string(cr[0].kind));
        Test.equals("Forbidden", Std.string(cr[1].kind));
        Test.equals("LB5", cr[1].reason);
        Test.equals("Required", Std.string(cr[2].kind));
        Test.equals("LB5", cr[2].reason);
        Test.equals("Required", Std.string(cr[3].kind));
        final co = a.analyze("a\rb");
        Test.equals(3, co.length);
        Test.equals("Forbidden", Std.string(co[0].kind));
        Test.equals("Required", Std.string(co[1].kind));
        Test.equals("LB5", co[1].reason);
        Test.equals("Required", Std.string(co[2].kind));
        final ce = a.analyze("a\r");
        Test.equals(2, ce.length);
        Test.equals("Forbidden", Std.string(ce[0].kind));
        Test.equals("Required", Std.string(ce[1].kind));
        Test.equals("LB3", ce[1].reason);
    }

    @:test public static function testHyphenationComponents():Result<Bool, TiqianError> {
        new TestTraceRecorder("LineBreakCoverageTest").section("testHyphenationComponents");
        final h = new LiangHyphenator(LiangHyphenatorTest.LiangHyphenatorTestHelpers.table(["hyp", "phen"], [[0, 0, 1, 0], [0, 0, 2, 0, 0]]),
            LiangHyphenatorTest.LiangHyphenatorTestHelpers.table(["specialword"], [[1, 4, 10]]), 2, 3);
        Test.equals(([] : std.ReadOnlyArray<Int>), new NoHyphenator().hyphenate("word"));
        Test.equals(([] : std.ReadOnlyArray<Int>), h.hyphenate("test"));
        Test.equals(([4] : std.ReadOnlyArray<Int>), h.hyphenate("SpecialWord"));
        Test.equals(([] : std.ReadOnlyArray<Int>), h.hyphenate("zzzzzz"));
        final e = ParseTexHyphenationPatterns.parse("% only comments\n   ");
        Test.equals(0, e.patterns.size());
        Test.equals(0, e.exceptions.size());
        final m = ParseTexHyphenationPatterns.parse("\\patterns no braces \\hyphenation no braces");
        Test.equals(0, m.patterns.size());
        Test.equals(0, m.exceptions.size());
        final u = ParseTexHyphenationPatterns.parse("\\patterns { abc \n\\hyphenation { def");
        Test.equals(0, u.patterns.size());
        Test.equals(0, u.exceptions.size());
        final v = ParseTexHyphenationPatterns.parse("\\patterns{ .ab3cd. e1f }\\hyphenation{ as-so-ciate dis-allow- }");
        Test.ok(v.patterns.get(".abcd.") != null);
        Test.ok(v.exceptions.get("associate") != null);
        Test.equals([2, 4], v.exceptions.get("associate"));
        return Ok(true);
    }

    @:test public static function testUnicodePunctuationLineBreak():Result<Bool, TiqianError> {
        new TestTraceRecorder("LineBreakCoverageTest").section("testUnicodePunctuationLineBreak");
        Test.equals("18.0.0", UnicodePunctuationLineBreak.DATA_REVISION);
        Test.ok(UnicodePunctuationLineBreak.DATA_SOURCE.length > 0);
        Test.ok(UnicodePunctuationLineBreak.DATA_SHA256.length > 0);
        var i = 0;
        final kinds:Array<UnicodePunctuationLineBreakClass> = [
            BreakAfter,
            BreakBoth,
            ClosePunctuation,
            CloseParenthesis,
            Exclamation,
            HyphenHH,
            Hyphen,
            Inseparable,
            InfixNumericSeparator,
            Nonstarter,
            OpenPunctuation,
            Quotation,
            SymbolsAllowingBreakAfter,
            Other
        ];
        while (i < kinds.length) {
            i++;
        }
        Test.expectErr(UnicodePunctuationLineBreak.classOf(-1));
        Test.expectErr(UnicodePunctuationLineBreak.classOf(0x110000));
        Test.expectErr(UnicodePunctuationLineBreak.classOf(0xD800));
        Test.expectErr(UnicodePunctuationLineBreak.classOf(0xDFFF));
        var cps:Array<Int> = [
            9, 0x2014, 0x7D, 0x29, 0x21, 0x58A, 0x2D, 0x2025, 0x2C, 0x3005, 0x28, 0x22, 0x2F, 0x41
        ];
        i = 0;
        while (i < cps.length) {
            final actualPropagated1 = ResultTools.propagate(UnicodePunctuationLineBreak.classOf(cps[i]));
            Test.equals(Std.string(kinds[i]), Std.string(actualPropagated1));
            i++;
        }
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LineBreakCoverageTest");
    }
}

class LineBreakCoverageTestHelpers {
    public static function renderBreaks(values:std.ReadOnlyArray<BreakOpportunity>):String {
        final b = new StringBuf();
        b.add("[");
        var i = 0;
        while (i < values.length) {
            if (i > 0)
                b.add(", ");
            b.add(values[i].toString());
            i++;
        }
        b.add("]");
        return b.toString();
    }
}
