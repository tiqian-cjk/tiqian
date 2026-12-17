package org.tiqian.linebreak;

import org.tiqian.core.SourceInteractionBoundaries;
import org.tiqian.linebreak.BreakOpportunity.BreakConstraint;
import org.tiqian.linebreak.UnicodeLineBreakData as LB;

/** One result after each Unicode scalar. Offsets always refer to the source UTF-16 string. */
class Uax14LineBreakAnalyzer implements LineBreakAnalyzer {
    final chinese:Bool;
    final strict:Bool;

    public function new(chinese:Bool, strict:Bool) {
        this.chinese = chinese;
        this.strict = strict;
    }

    public function analyze(text:String):std.ReadOnlyArray<BreakOpportunity> {
        final out = new Array<BreakOpportunity>();
        final units = new Array<LineBreakUnit>();
        final length = text.length;
        var offset = 0;
        while (offset < length) {
            final cp = SourceInteractionBoundaries.codePointAtCompat(text, offset, length);
            final flags = LB.lookup(cp);
            var kind = flags & LB.CLASS_MASK;
            if (kind == LB.AI)
                kind = chinese ? LB.ID : LB.AL;
            else if (kind == LB.CJ)
                kind = strict ? LB.NS : LB.ID;
            else if (kind == LB.SA)
                kind = (flags & LB.COMPLEX_MARK) != 0 ? LB.CM : LB.AL;
            else if (kind == LB.SG || kind == LB.XX)
                kind = LB.AL;
            var attached = false;
            if (kind == LB.CM || kind == LB.ZWJ) {
                if (units.length > 0) {
                    final base = units[units.length - 1];
                    if (!hard(base.kind) && base.kind != LB.SP && base.kind != LB.ZW) {
                        base.endsInJoiner = kind == LB.ZWJ;
                        attached = true;
                    }
                }
                kind = LB.AL; // LB10
            }
            if (!attached)
                units.push(new LineBreakUnit(offset, cp, kind, flags));
            offset += cp > 0xFFFF ? 2 : 1;
        }
        var lastNonSpace = -1;
        var regionalCount = 0;
        var numeric = false;
        var afterNumeric = false;
        var i = 0;
        offset = 0;
        while (offset < length) {
            final cp = SourceInteractionBoundaries.codePointAtCompat(text, offset, length);
            offset += cp > 0xFFFF ? 2 : 1;
            if (i + 1 == units.length ? offset < length : offset < units[i + 1].offset) {
                out.push(new BreakOpportunity(offset, Forbidden, "LB9"));
                continue;
            }
            final k = units[i].kind;
            if (k != LB.SP)
                lastNonSpace = i;
            regionalCount = k == LB.RI ? regionalCount + 1 : 0;
            afterNumeric = numeric && (k == LB.CL || k == LB.CP);
            numeric = k == LB.NU || (numeric && (k == LB.SY || k == LB.IS));
            out.push(boundary(units, i, offset, lastNonSpace, regionalCount, numeric, afterNumeric));
            i++;
        }
        return out;
    }

    static function hard(k:Int):Bool {
        return k == LB.BK || k == LB.CR || k == LB.LF || k == LB.NL;
    }

    static function letter(k:Int):Bool {
        return k == LB.AL || k == LB.HL;
    }

    static function hangul(k:Int):Bool {
        return k == LB.JL || k == LB.JV || k == LB.JT || k == LB.H2 || k == LB.H3;
    }

    static function prefixOrPostfix(k:Int):Bool {
        return k == LB.PR || k == LB.PO;
    }

    static function ideographOrEmoji(k:Int):Bool {
        return k == LB.ID || k == LB.EB || k == LB.EM;
    }

    static function aksara(unit:LineBreakUnit):Bool {
        return unit.kind == LB.AK || unit.kind == LB.AS || unit.cp == 0x25CC;
    }

    static function quoteConstraint(left:Int, right:Int):BreakConstraint {
        if (left == LB.QU && right == LB.QU)
            return BetweenQuotes;
        return left == LB.QU ? AfterQuote : BeforeQuote;
    }

    static function boundary(u:Array<LineBreakUnit>, i:Int, offset:Int, nonSpace:Int, regionalCount:Int,
            numeric:Bool, afterNumeric:Bool):BreakOpportunity {
        final left = u[i];
        final a = left.kind;
        if (i + 1 >= u.length)
            return new BreakOpportunity(offset, Required, "LB3");
        final right = u[i + 1];
        final b = right.kind;
        if (a == LB.BK)
            return new BreakOpportunity(offset, Required, "LB4");
        if (a == LB.CR && b == LB.LF)
            return new BreakOpportunity(offset, Forbidden, "LB5");
        if (hard(a))
            return new BreakOpportunity(offset, Required, "LB5");
        if (hard(b))
            return new BreakOpportunity(offset, Forbidden, "LB6", null, BeforeMandatory);
        if (b == LB.SP || b == LB.ZW)
            return new BreakOpportunity(offset, Forbidden, "LB7", null, b == LB.SP ? BeforeSpace : General);
        final prior = nonSpace >= 0 ? u[nonSpace].kind : -1;
        if (prior == LB.ZW)
            return new BreakOpportunity(offset, Allowed, "LB8");
        if (left.endsInJoiner)
            return new BreakOpportunity(offset, Forbidden, "LB8a");
        if (a == LB.WJ || b == LB.WJ)
            return new BreakOpportunity(offset, Forbidden, "LB11");
        if (a == LB.GL)
            return new BreakOpportunity(offset, Forbidden, "LB12");
        if (b == LB.GL && a != LB.SP && a != LB.HY && a != LB.HH)
            return new BreakOpportunity(offset, Forbidden, "LB12a");
        if (b == LB.CL || b == LB.CP || b == LB.EX || b == LB.SY)
            return new BreakOpportunity(offset, Forbidden, "LB13", null, b == LB.SY ? BeforePunctuation : BeforeClosing);
        if (prior == LB.OP)
            return new BreakOpportunity(offset, Forbidden, "LB14", null, AfterOpening);
        final prev = i > 0 ? u[i - 1].kind : -1;
        final next = i + 2 < u.length ? u[i + 2].kind : -1;
        if (prior == LB.QU && (u[nonSpace].flags & LB.INITIAL_QUOTE) != 0) {
            final before = nonSpace > 0 ? u[nonSpace - 1].kind : -1;
            if (before == -1 || hard(before) || before == LB.OP || before == LB.QU || before == LB.GL || before == LB.SP || before == LB.ZW)
                return new BreakOpportunity(offset, Forbidden, "LB15a", null, AfterQuote);
        }
        if ((right.flags & LB.FINAL_QUOTE) != 0 && (next == -1 || hard(next) || next == LB.SP || next == LB.GL || next == LB.WJ
            || next == LB.CL || next == LB.QU || next == LB.CP || next == LB.EX || next == LB.IS || next == LB.SY || next == LB.ZW))
            return new BreakOpportunity(offset, Forbidden, "LB15b", null, BeforeQuote);
        if (a == LB.SP && b == LB.IS && next == LB.NU)
            return new BreakOpportunity(offset, Allowed, "LB15c");
        if (b == LB.IS)
            return new BreakOpportunity(offset, Forbidden, "LB15d", null, BeforeInfix);
        if ((prior == LB.CL || prior == LB.CP) && b == LB.NS)
            return new BreakOpportunity(offset, Forbidden, "LB16");
        if (prior == LB.B2 && b == LB.B2)
            return new BreakOpportunity(offset, Forbidden, "LB17");
        if (a == LB.SP)
            return new BreakOpportunity(offset, Allowed, "LB18");
        if ((b == LB.QU && (right.flags & LB.INITIAL_QUOTE) == 0) || (a == LB.QU && (left.flags & LB.FINAL_QUOTE) == 0))
            return new BreakOpportunity(offset, Forbidden, "LB19", null, quoteConstraint(a, b));
        if ((b == LB.QU && ((left.flags & LB.EAST_ASIAN) == 0 || next == -1 || (u[i + 2].flags & LB.EAST_ASIAN) == 0))
            || (a == LB.QU && ((right.flags & LB.EAST_ASIAN) == 0 || i == 0 || (u[i - 1].flags & LB.EAST_ASIAN) == 0)))
            return new BreakOpportunity(offset, Forbidden, "LB19a", null, quoteConstraint(a, b));
        if (a == LB.CB || b == LB.CB)
            return new BreakOpportunity(offset, Allowed, "LB20");
        if ((a == LB.HY || a == LB.HH) && letter(b) && (prev == -1 || hard(prev) || prev == LB.SP || prev == LB.ZW || prev == LB.CB || prev == LB.GL))
            return new BreakOpportunity(offset, Forbidden, "LB20a");
        if (b == LB.BA || b == LB.HH || b == LB.HY || b == LB.NS || a == LB.BB)
            return new BreakOpportunity(offset, Forbidden, "LB21", null, a == LB.BB ? General : BeforePunctuation);
        if (prev == LB.HL && (a == LB.HY || a == LB.HH) && b != LB.HL)
            return new BreakOpportunity(offset, Forbidden, "LB21a");
        if (a == LB.SY && b == LB.HL)
            return new BreakOpportunity(offset, Forbidden, "LB21b");
        if (b == LB.IN)
            return new BreakOpportunity(offset, Forbidden, "LB22", null, BeforePunctuation);
        if ((letter(a) && b == LB.NU) || (a == LB.NU && letter(b)))
            return new BreakOpportunity(offset, Forbidden, "LB23");
        if ((a == LB.PR && ideographOrEmoji(b)) || (ideographOrEmoji(a) && b == LB.PO))
            return new BreakOpportunity(offset, Forbidden, "LB23a");
        if ((prefixOrPostfix(a) && letter(b)) || (letter(a) && prefixOrPostfix(b)))
            return new BreakOpportunity(offset, Forbidden, "LB24");
        if (((numeric || afterNumeric) && prefixOrPostfix(b))
            || (prefixOrPostfix(a) && b == LB.OP && (next == LB.NU || (next == LB.IS && i + 3 < u.length && u[i + 3].kind == LB.NU)))
            || (b == LB.NU && (prefixOrPostfix(a) || a == LB.HY || a == LB.IS || numeric)))
            return new BreakOpportunity(offset, Forbidden, "LB25");
        if ((a == LB.JL && (b == LB.JL || b == LB.JV || b == LB.H2 || b == LB.H3))
            || ((a == LB.JV || a == LB.H2) && (b == LB.JV || b == LB.JT)) || ((a == LB.JT || a == LB.H3) && b == LB.JT))
            return new BreakOpportunity(offset, Forbidden, "LB26");
        if ((hangul(a) && b == LB.PO) || (a == LB.PR && hangul(b)))
            return new BreakOpportunity(offset, Forbidden, "LB27");
        if (letter(a) && letter(b))
            return new BreakOpportunity(offset, Forbidden, "LB28");
        if ((a == LB.AP && aksara(right)) || (aksara(left) && (b == LB.VF || b == LB.VI))
            || (a == LB.VI && (b == LB.AK || right.cp == 0x25CC) && i > 0 && aksara(u[i - 1]))
            || (aksara(left) && aksara(right) && next == LB.VF))
            return new BreakOpportunity(offset, Forbidden, "LB28a");
        if (a == LB.IS && letter(b))
            return new BreakOpportunity(offset, Forbidden, "LB29");
        if (((letter(a) || a == LB.NU) && b == LB.OP && (right.flags & LB.EAST_ASIAN) == 0)
            || (a == LB.CP && (left.flags & LB.EAST_ASIAN) == 0 && (letter(b) || b == LB.NU)))
            return new BreakOpportunity(offset, Forbidden, "LB30");
        if (a == LB.RI && b == LB.RI && regionalCount % 2 == 1)
            return new BreakOpportunity(offset, Forbidden, "LB30a");
        if ((a == LB.EB || (left.flags & LB.UNASSIGNED_PICTOGRAPH) != 0) && b == LB.EM)
            return new BreakOpportunity(offset, Forbidden, "LB30b");
        return new BreakOpportunity(offset, Allowed, "LB31");
    }
}

class LineBreakUnit {
    public final offset:Int;
    public final cp:Int;
    public final kind:Int;
    public final flags:Int;
    public var endsInJoiner:Bool;

    public function new(offset:Int, cp:Int, kind:Int, flags:Int) {
        this.offset = offset;
        this.cp = cp;
        this.kind = kind;
        this.flags = flags;
        this.endsInJoiner = cp == 0x200D;
    }
}
