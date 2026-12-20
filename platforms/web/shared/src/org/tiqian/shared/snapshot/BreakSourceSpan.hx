package org.tiqian.shared.snapshot;

/** Projected link or code element, in document order with parents first. */
typedef BreakSourceSpan = {
    var start:Int;
    var end:Int;
    var code:Bool;
    var policy:String;
}
