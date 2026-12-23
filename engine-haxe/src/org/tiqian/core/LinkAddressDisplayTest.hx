package org.tiqian.core;

import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class LinkAddressDisplayTest {
    @:test
    public static function identicalDisplayAndTargetIsAnAddress():Void {
        new TestTraceRecorder("LinkAddressDisplayTest").section("identicalDisplayAndTargetIsAnAddress");
        Test.ok(LinkAddressDisplay.displaysAddress("https://example.com/a", "https://example.com/a"));
        Test.ok(LinkAddressDisplay.displaysAddress("footnote-1", "footnote-1"));
    }

    @:test
    public static function schemeLessDisplayOfTheTargetIsAnAddress():Void {
        new TestTraceRecorder("LinkAddressDisplayTest").section("schemeLessDisplayOfTheTargetIsAnAddress");
        Test.ok(LinkAddressDisplay.displaysAddress("example.com/b", "https://example.com/b"));
        Test.ok(LinkAddressDisplay.displaysAddress("example.com", "http://example.com"));
        Test.ok(LinkAddressDisplay.displaysAddress("a@example.com", "mailto:a@example.com"));
    }

    @:test
    public static function proseDisplayTextIsNotAnAddress():Void {
        new TestTraceRecorder("LinkAddressDisplayTest").section("proseDisplayTextIsNotAnAddress");
        Test.ok(!(LinkAddressDisplay.displaysAddress("Example", "https://example.com")));
        Test.ok(!(LinkAddressDisplay.displaysAddress("示例站", "https://example.com")));
        Test.ok(!(LinkAddressDisplay.displaysAddress("action", "generic")));
        Test.ok(!(LinkAddressDisplay.displaysAddress("", "https://example.com")));
        Test.ok(!(LinkAddressDisplay.displaysAddress("Example", "")));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("LinkAddressDisplayTest");
    }
}
