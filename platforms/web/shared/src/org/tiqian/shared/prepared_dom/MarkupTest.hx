package org.tiqian.shared.prepared_dom;

import std.Test;

/**
 * Pins Markup string primitives to the exact TS oracle outputs, so the
 * generated test lane proves byte-for-byte equivalence with
 * prepared-dom-markup.ts before the corpus gate runs.
 */
class MarkupTest {

    @:test
    public static function escapeTextMatchesTs():Void {
        Test.equals("a&amp;b&lt;c&gt;d", Markup.escapeText("a&b<c>d"), "escapeText mixed");
        Test.equals("&amp;&lt;&gt;", Markup.escapeText("&<>"), "escapeText all");
        Test.equals("plain", Markup.escapeText("plain"), "escapeText plain");
        Test.equals("", Markup.escapeText(""), "escapeText empty");
        Test.equals("&amp;&amp;&lt;&lt;&gt;&gt;", Markup.escapeText("&&<<>>"), "escapeText repeated");
        Test.equals("a" + String.fromCharCode(233) + "&amp;z", Markup.escapeText("a" + String.fromCharCode(233) + "&z"), "escapeText non-ascii");
    }

    @:test
    public static function escapeAttributeMatchesTs():Void {
        Test.equals("a&quot;b&amp;c&lt;d&gt;e", Markup.escapeAttribute("a\"b&c<d>e"), "escapeAttribute mixed");
        Test.equals("&quot;&amp;&lt;&gt;", Markup.escapeAttribute("\"&<>"), "escapeAttribute all");
        Test.equals("plain", Markup.escapeAttribute("plain"), "escapeAttribute plain");
    }

    @:test
    public static function cssStringMatchesTs():Void {
        Test.equals("\"a\\\"b\\\\c\"", Markup.cssString("a\"b\\c"), "cssString mixed");
        Test.equals("\"plain\"", Markup.cssString("plain"), "cssString plain");
        Test.equals("\"\"", Markup.cssString(""), "cssString empty");
        Test.equals("\"x\\\"y\"", Markup.cssString("x\"y"), "cssString quote");
    }

    @:test
    public static function pxMatchesTs():Void {
        Test.equals("0px", Markup.px(0), "px zero");
        Test.equals("0.5px", Markup.px(0.5), "px half");
        Test.equals("1.5px", Markup.px(1.5), "px one-half");
        Test.equals("-1.5px", Markup.px(-1.5), "px neg");
        Test.equals("12.34px", Markup.px(12.34), "px two-dec");
        Test.equals("12.3457px", Markup.px(12.34567), "px four-dec");
        Test.equals("12.3457px", Markup.px(12.345678), "px round-up");
        Test.equals("-12.3457px", Markup.px(-12.345678), "px neg-round-up");
        Test.equals("0px", Markup.px(0.0000005), "px under-epsilon");
        Test.equals("0px", Markup.px(0.000001), "px at-epsilon");
        Test.equals("0px", Markup.px(0.0000011), "px just-over-epsilon");
        Test.equals("100000px", Markup.px(100000), "px integer");
        Test.equals("3.1416px", Markup.px(3.14159265), "px pi");
        Test.equals("0px", Markup.px(0.00001), "px small");
        Test.equals("2.675px", Markup.px(2.675), "px repr");
        Test.equals("1.005px", Markup.px(1.005), "px repr-2");
        Test.equals("10.5556px", Markup.px(10.555555), "px half-up");
        Test.equals("12345.6789px", Markup.px(12345.67891), "px large");
        Test.equals("0.3px", Markup.px(0.30000000000000004), "px fp-sum");
        Test.equals("1.0001px", Markup.px(1.00005), "px boundary-up");
        Test.equals("1px", Markup.px(1.000049), "px boundary-down");
        Test.equals("0.1235px", Markup.px(0.123456), "px sub-one-round");
        Test.equals("10px", Markup.px(9.99995), "px carry");
        Test.equals("1px", Markup.px(0.999999), "px carry-sub-one");
        Test.equals("42px", Markup.px(42), "px answer");
    }

    @:test
    public static function applyDynamicStylesMatchesTs():Void {
        // Empty styles -> no-op, no entry appended.
        final a1:Array<AttributeEntry> = [];
        Markup.applyDynamicStyles(a1, [], null);
        Test.equals(0, a1.length, "empty styles no-op");

        // No resolver -> single style entry carrying the joined declaration.
        final a2:Array<AttributeEntry> = [];
        Markup.applyDynamicStyles(a2, ["color:red", "top:1px"], null);
        Test.equals(1, a2.length, "style entry count");
        Test.equals("style", a2[0].name, "style entry name");
        Test.equals("color:red;top:1px", a2[0].value, "style entry value");

        // Single style -> declaration with no separator.
        final a6:Array<AttributeEntry> = [];
        Markup.applyDynamicStyles(a6, ["color:red"], null);
        Test.equals("color:red", a6[0].value, "single style declaration");

        // Resolver, no existing class -> append class entry.
        final a3:Array<AttributeEntry> = [];
        Markup.applyDynamicStyles(a3, ["a:b"], new PrefixedStyleClassResolver("gen-"));
        Test.equals(1, a3.length, "class entry count");
        Test.equals("class", a3[0].name, "class entry name");
        Test.equals("gen-a:b", a3[0].value, "class entry value");

        // Resolver + existing non-empty class -> merge with space separator.
        final a4:Array<AttributeEntry> = [{ name: "class", value: "base" }];
        Markup.applyDynamicStyles(a4, ["x:y"], new FixedStyleClassResolver("gen"));
        Test.equals(1, a4.length, "merge class count");
        Test.equals("class", a4[0].name, "merge class name");
        Test.equals("base gen", a4[0].value, "merge class value");

        // Resolver + existing empty class -> overwrite (empty is falsy in TS).
        final a5:Array<AttributeEntry> = [{ name: "class", value: "" }];
        Markup.applyDynamicStyles(a5, ["x:y"], new FixedStyleClassResolver("gen"));
        Test.equals(1, a5.length, "overwrite class count");
        Test.equals("class", a5[0].name, "overwrite class name");
        Test.equals("gen", a5[0].value, "overwrite class value");
    }
}
