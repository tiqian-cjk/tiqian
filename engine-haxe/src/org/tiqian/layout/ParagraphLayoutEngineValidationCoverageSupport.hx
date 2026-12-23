package org.tiqian.layout;

import org.tiqian.core.TiqianError;
import org.tiqian.core.*;
import org.tiqian.test.trace.*;
import org.tiqian.layout.ParagraphLayoutEngine.ExplainableStubParagraphLayoutEngine;

import org.tiqian.core.InlineObjectBoundaryAdjustment;
import org.tiqian.core.LayoutConstraints;
import org.tiqian.core.TextRange;
import std.Result;
import std.Test;
class ParagraphLayoutEngineValidationCoverageSupport {
    public static function code(n:Int):String {
        final b = new StringBuf();
        b.addChar(n);
        return b.toString();
    }

    public static function input(?style:ParagraphStyle, ?boxes:Array<InlineBoxSpan>, ?objects:Array<InlineObjectSpan>, ?content:TiqianTextContent):Result<LayoutInput, TiqianError>
        return Ok(new LayoutInput(content == null ? new TiqianTextContent("甲乙") : content, null, style == null ? new ParagraphStyle() : style,
            ResultTools.propagate(LayoutConstraints.create(100)), null, null, null, boxes, objects));

    public static function obj(?range:TextRange, ?advance:Float, ?ascent:Float, ?descent:Float, ?leading:InlineObjectBoundaryAdjustment,
            ?trailing:InlineObjectBoundaryAdjustment):Result<InlineObjectSpan, TiqianError>
        return Ok(new InlineObjectSpan(range == null ? ResultTools.propagate(TextRange.create(0, 1)) : range, advance == null ? 10 : advance, ascent == null ? 8 : ascent,
            descent == null ? 2 : descent, leading == null ? ResultTools.propagate(InlineObjectBoundaryAdjustment.create()) : leading,
            trailing == null ? ResultTools.propagate(InlineObjectBoundaryAdjustment.create()) : trailing));

    public static function reject(bad:LayoutInput, fragment:String):Void {
        final e = Test.expectErr(new ExplainableStubParagraphLayoutEngine().layout(bad));
        if (e == null) {
            Test.ok(false, "null");
            return;
        }
        final msg = TiqianErrors.message(e);
        Test.ok(msg.indexOf(fragment) >= 0, msg);
    }
}
