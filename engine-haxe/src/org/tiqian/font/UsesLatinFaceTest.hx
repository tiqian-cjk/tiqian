package org.tiqian.font;

import org.tiqian.font.FontRole.*;
import org.tiqian.font.FontPolicy.FontRoleFns;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class UsesLatinFaceTest {
    @:test public static function onlyWesternTextUsesLatinFace():Void {
        new TestTraceRecorder("UsesLatinFaceTest").section("onlyWesternTextUsesLatinFace");
        Test.ok(FontRoleFns.usesLatinFace(WesternText));
        var a = [CjkText, CjkPunctuation, Symbol, Emoji, Unknown];
        var i = 0;
        while (i < a.length) {
            Test.ok(!(FontRoleFns.usesLatinFace(a[i])), a[i] + " must fall back to the CJK face");
            i++;
        }
    }

    @:test public static function nameOverloadAgreesWithEnum():Void {
        new TestTraceRecorder("UsesLatinFaceTest").section("nameOverloadAgreesWithEnum");
        var names = ["CjkText", "CjkPunctuation", "WesternText", "Symbol", "Emoji", "Unknown"];
        var i = 0;
        while (i < names.length) {
            var x = names[i];
            Test.equals(x == "WesternText" ? "true" : "false", FontRoleFns.fontRoleNameUsesLatinFace(x) ? "true" : "false", "name overload must match the enum for " + x);
            i++;
        }
        Test.ok(!(FontRoleFns.fontRoleNameUsesLatinFace(null)));
        Test.ok(!(FontRoleFns.fontRoleNameUsesLatinFace("NotARole")));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("UsesLatinFaceTest");
    }
}
