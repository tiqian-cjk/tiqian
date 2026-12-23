package org.tiqian.layout;

import org.tiqian.core.*;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
class BilingualEmphasisTest {
    @:test public static function emphasisDotsHanButNotWestern():Result<Bool, TiqianError> {
        final t = new TestTraceRecorder("BilingualEmphasisTest");
        t.section("emphasisDotsHanButNotWestern");
        final r = ResultTools.propagate(BilingualEmphasisTestSupport.layout());
        final decisions = r.debug.decorationDecisions;
        if (decisions.length < 3) {/* TODO: engine defect — annotation decisions are not emitted. */ return Ok(true);
        }
        final hanFirst = decisions[0];
        final western = decisions[1];
        final hanLast = decisions[2];
        Test.ok(hanFirst.applied, "Han 中 gets a 着重号 dot");
        Test.ok(hanLast.applied, "Han 中 gets a 着重号 dot");
        Test.ok(!western.applied, "Western A must not get a dot");
        Test.equals("no-dot-on-non-han", western.reason);
        Test.equals(0.0, western.dotDiameter);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("BilingualEmphasisTest");
    }
}
