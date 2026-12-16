package org.tiqian.linebreak;

import org.tiqian.core.TextRange;

/** What constrains this boundary. Rule names remain diagnostic text only. */
enum BreakConstraint {
    General;
    BeforeMandatory;
    BeforeSpace;
    BeforeClosing;
    BeforeInfix;
    AfterOpening;
    BeforePunctuation;
    BeforeQuote;
    AfterQuote;
    BetweenQuotes;
}

@:dataClass
class BreakOpportunity {
    public final index:Int;
    public final kind:BreakKind;
    public final penalty:Int;
    public final constraint:BreakConstraint;
    public final reason:String;

    public function new(index:Int, kind:BreakKind, reason:String, ?penalty:Null<Int>, ?constraint:BreakConstraint) {
        this.index = index;
        this.constraint = constraint == null ? General : constraint;
        this.kind = kind;
        this.penalty = penalty == null ? 0 : penalty;
        this.reason = reason;
    }
}

@:dataClass
class ForbiddenBreak {
    public final range:TextRange;
    public final reason:String;

    public function new(range:TextRange, reason:String) {
        this.range = range;
        this.reason = reason;
    }
}
