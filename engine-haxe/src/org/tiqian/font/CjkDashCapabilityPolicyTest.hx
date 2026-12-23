package org.tiqian.font;

import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class CjkDashCapabilityPolicyTest {
    @:test public static function nullStatusNamesMissingConformingGlyphAndUnpreparedDetail():Void {
        new TestTraceRecorder("CjkDashCapabilityPolicyTest").section("nullStatusNamesMissingConformingGlyphAndUnpreparedDetail");
        Test.equals("NoConformingCjkDashGlyph", CjkDashCapabilityPolicy.issueNameFor(null));
        Test.equals("CjkDashFontShapingNotPrepared", CjkDashCapabilityPolicy.issueDetailFor(null, null));
    }

    @:test public static function conformingStatusWithBlankDetailNamesTheMissingSession():Void {
        new TestTraceRecorder("CjkDashCapabilityPolicyTest").section("conformingStatusWithBlankDetailNamesTheMissingSession");
        Test.equals("ConformingCjkDashRequiresExactFontSession", CjkDashCapabilityPolicy.issueNameFor("conforming"));
        Test.equals("status=conforming", CjkDashCapabilityPolicy.issueDetailFor("conforming", "  "));
    }

    @:test public static function conformingStatusWithDetailAppendsHostEvidence():Void {
        new TestTraceRecorder("CjkDashCapabilityPolicyTest").section("conformingStatusWithDetailAppendsHostEvidence");
        Test.equals("ConformingCjkDashRequiresExactFontSession", CjkDashCapabilityPolicy.issueNameFor("conforming"));
        Test.equals("status=conforming; FixtureDashFace", CjkDashCapabilityPolicy.issueDetailFor("conforming", "FixtureDashFace"));
    }

    @:test public static function nonConformingStatusWithDetailNamesMissingGlyphAndAppendsEvidence():Void {
        new TestTraceRecorder("CjkDashCapabilityPolicyTest").section("nonConformingStatusWithDetailNamesMissingGlyphAndAppendsEvidence");
        Test.equals("NoConformingCjkDashGlyph", CjkDashCapabilityPolicy.issueNameFor("unavailable"));
        Test.equals("status=unavailable; BrowserHarfBuzzDisabled", CjkDashCapabilityPolicy.issueDetailFor("unavailable", "BrowserHarfBuzzDisabled"));
    }

    @:test public static function nonConformingStatusWithBlankDetailKeepsOnlyStatusPrefix():Void {
        new TestTraceRecorder("CjkDashCapabilityPolicyTest").section("nonConformingStatusWithBlankDetailKeepsOnlyStatusPrefix");
        Test.equals("NoConformingCjkDashGlyph", CjkDashCapabilityPolicy.issueNameFor("unavailable"));
        Test.equals("status=unavailable", CjkDashCapabilityPolicy.issueDetailFor("unavailable", null));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("CjkDashCapabilityPolicyTest");
    }
}
