package org.tiqian.font;

import org.tiqian.font.FontRole.*;
import org.tiqian.font.FontPolicy.FontRoleFns;
import org.tiqian.test.trace.TestTraceRecorder;
import org.tiqian.test.trace.TracedAssertions;

class UsesLatinFaceTest {
    @:test public static function onlyWesternTextUsesLatinFace():Void {
        new TestTraceRecorder("UsesLatinFaceTest").section("onlyWesternTextUsesLatinFace");
        TracedAssertions.assertTrue(FontRoleFns.usesLatinFace(WesternText));
        var a = [CjkText, CjkPunctuation, Symbol, Emoji, Unknown];
        var i = 0;
        while (i < a.length) {
            TracedAssertions.assertFalse(FontRoleFns.usesLatinFace(a[i]), a[i] + " must fall back to the CJK face");
            i++;
        }
    }

    @:test public static function nameOverloadAgreesWithEnum():Void {
        new TestTraceRecorder("UsesLatinFaceTest").section("nameOverloadAgreesWithEnum");
        var names = ["CjkText", "CjkPunctuation", "WesternText", "Symbol", "Emoji", "Unknown"];
        var i = 0;
        while (i < names.length) {
            var x = names[i];
            TracedAssertions.assertEqualsRendered(x == "WesternText" ? "true" : "false", FontRoleFns.fontRoleNameUsesLatinFace(x) ? "true" : "false",
                "name overload must match the enum for " + x);
            i++;
        }
        TracedAssertions.assertFalse(FontRoleFns.fontRoleNameUsesLatinFace(null));
        TracedAssertions.assertFalse(FontRoleFns.fontRoleNameUsesLatinFace("NotARole"));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("UsesLatinFaceTest");
    }
}
