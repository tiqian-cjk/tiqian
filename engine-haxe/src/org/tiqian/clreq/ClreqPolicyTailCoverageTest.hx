package org.tiqian.clreq;
import org.tiqian.core.Cluster;
import org.tiqian.core.TextRange;
import org.tiqian.layout.KinsokuRule.ClreqKinsokuRule;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

import org.tiqian.core.TiqianError;
import std.Result;
/**
 * Coverage for the ClreqProfile kinsoku policy arms, the ClreqKinsokuRule
 * empty-display guard, and every BopomofoParser tone arm.
 */
class ClreqPolicyTailCoverageTest {
    @:test
    public static function forbiddenAtLineStartCoversEveryPunctuationClass():Void {
        new TestTraceRecorder("ClreqPolicyTailCoverageTest").section("forbiddenAtLineStartCoversEveryPunctuationClass");
        // PauseOrStop / Closing / MiddleDot / Interpunct / Connector / Solidus
        // are forbidden at line start at every processed level.
        final levels:Array<KinsokuLevel> = [KinsokuLevel.Basic, KinsokuLevel.GbStyle, KinsokuLevel.Strict];
        var index:Int = 0;
        while (index < levels.length) {
            final level = levels[index];
            Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("，", level), "comma at " + level);
            Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("”", level), "closing quote at " + level);
            Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("·", level), "middle dot at " + level);
            Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("・", level), "interpunct at " + level);
            Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("～", level), "connector at " + level);
            Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("/", level), "solidus at " + level);
            index += 1;
        }
        // Dash and ellipsis are only forbidden under strict processing.
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineStart("—", KinsokuLevel.Basic)));
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineStart("—", KinsokuLevel.GbStyle)));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("—", KinsokuLevel.Strict));
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineStart("…", KinsokuLevel.Basic)));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineStart("…", KinsokuLevel.Strict));
        // Other (plain CJK ideograph) is never forbidden at line start.
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineStart("文", KinsokuLevel.Strict)));
        // None short-circuits before classification.
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineStart("，", KinsokuLevel.None)));
    }

    @:test
    public static function forbiddenAtLineEndCoversOpeningSolidusAndOther():Void {
        new TestTraceRecorder("ClreqPolicyTailCoverageTest").section("forbiddenAtLineEndCoversOpeningSolidusAndOther");
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineEnd("“", KinsokuLevel.Basic));
        // Solidus is only forbidden at line end beyond the basic level.
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineEnd("/", KinsokuLevel.Basic)));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineEnd("/", KinsokuLevel.GbStyle));
        Test.ok(ClreqPunctuationPolicies.forbiddenAtLineEnd("/", KinsokuLevel.Strict));
        // PauseOrStop falls through to the else arm at line end.
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineEnd("，", KinsokuLevel.Strict)));
        Test.ok(!(ClreqPunctuationPolicies.forbiddenAtLineEnd("“", KinsokuLevel.None)));
    }

    @:test
    public static function kinsokuRuleAllowsClustersWithoutDisplayText():Result<Bool, TiqianError> {
        new TestTraceRecorder("ClreqPolicyTailCoverageTest").section("kinsokuRuleAllowsClustersWithoutDisplayText");
        final empty = new Cluster(ResultTools.propagate(TextRange.create(0, 0)), "", "stub", 0.0, "");
        final rule = new ClreqKinsokuRule();
        Test.ok(!(rule.forbiddenAtLineStart(empty)));
        Test.ok(!(rule.forbiddenAtLineEnd(empty)));
    
        return Ok(true);
    }

    @:test
    public static function bopomofoParserCoversEveryToneArm():Void {
        new TestTraceRecorder("ClreqPolicyTailCoverageTest").section("bopomofoParserCoversEveryToneArm");
        Test.equals(BopomofoTone.Yinping, BopomofoParser.parse("ㄅㄚ").tone);
        Test.equals((["ㄅ", "ㄚ"] : std.ReadOnlyArray<String>), BopomofoParser.parse("ㄅㄚ").symbols);
        Test.equals(BopomofoTone.Yangping, BopomofoParser.parse("ㄅㄚˊ").tone);
        Test.equals(BopomofoTone.Shang, BopomofoParser.parse("ㄅㄚˇ").tone);
        Test.equals(BopomofoTone.Qu, BopomofoParser.parse("ㄅㄚˋ").tone);
        Test.equals((["ㄅ", "ㄚ"] : std.ReadOnlyArray<String>), BopomofoParser.parse("ㄅㄚˋ").symbols);
        // Explicit macron keeps plain Yinping.
        Test.equals(BopomofoTone.Yinping, BopomofoParser.parse("ㄅㄚˉ").tone);
        // Prefixed neutral dot strips into the tone.
        final neutral = BopomofoParser.parse("˙ㄅㄚ");
        Test.equals(BopomofoTone.Neutral, neutral.tone);
        Test.equals((["ㄅ", "ㄚ"] : std.ReadOnlyArray<String>), neutral.symbols);
        // Empty reading keeps the default tone with no symbols.
        Test.equals(BopomofoTone.Yinping, BopomofoParser.parse("").tone);
        // U+02C8 sits between the Shang and Yangping cases of the Kotlin
        // tone-mark tableswitch without being a tone mark: it lands on the
        // plain Yinping arm through the in-range default entry.
        Test.equals(BopomofoTone.Yinping, BopomofoParser.parse("ㄅㄚˈ").tone);
        // The vertical line is not a tone mark, so it stays inside the body
        // and appears as a third symbol.
        Test.equals((["ㄅ", "ㄚ", "ˈ"] : std.ReadOnlyArray<String>), BopomofoParser.parse("ㄅㄚˈ").symbols);
        // U+02CC is outside the switch range entirely: range-miss default.
        Test.equals(BopomofoTone.Yinping, BopomofoParser.parse("ㄅㄚˌ").tone);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ClreqPolicyTailCoverageTest");
    }
}
