package org.tiqian.clreq;

import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;

class ClreqPunctuationGlyphSubstitutorTest {
    @:test
    public static function preferPolicyUsesClreqRecommendedDisplayCodepoints():Void {
        new TestTraceRecorder("ClreqPunctuationGlyphSubstitutorTest").section("preferPolicyUsesClreqRecommendedDisplayCodepoints");
        final substitutor = new ClreqPunctuationGlyphSubstitutor(CjkPunctuationGlyphPolicy.PreferClreqRecommendedCodepoints);

        Test.equals("⋯⋯", substitutor.substitute("……").displayText);
        Test.equals("⸺", substitutor.substitute("——").displayText);
        Test.equals("·", substitutor.substitute("・").displayText);
        Test.equals("·", substitutor.substitute("‧").displayText);
        Test.equals("·", substitutor.substitute("•").displayText);
    }

    @:test
    public static function preservePolicyKeepsInputDisplayCodepoints():Void {
        new TestTraceRecorder("ClreqPunctuationGlyphSubstitutorTest").section("preservePolicyKeepsInputDisplayCodepoints");
        final substitutor = new ClreqPunctuationGlyphSubstitutor(CjkPunctuationGlyphPolicy.PreserveInput);

        Test.equals("……", substitutor.substitute("……").displayText);
        Test.equals("——", substitutor.substitute("——").displayText);
        Test.equals("・", substitutor.substitute("・").displayText);
    }

    @:test
    public static function preferPolicyDoesNotRewriteAmbiguousConnectorOrSolidusForms():Void {
        new TestTraceRecorder("ClreqPunctuationGlyphSubstitutorTest").section("preferPolicyDoesNotRewriteAmbiguousConnectorOrSolidusForms");
        final substitutor = new ClreqPunctuationGlyphSubstitutor(CjkPunctuationGlyphPolicy.PreferClreqRecommendedCodepoints);

        Test.equals("～", substitutor.substitute("～").displayText);
        Test.equals("-", substitutor.substitute("-").displayText);
        Test.equals("/", substitutor.substitute("/").displayText);
        Test.equals("／", substitutor.substitute("／").displayText);
        Test.equals("．", substitutor.substitute("．").displayText);
    }

    @:test
    public static function recommendedDashCodepointOccupiesTwoEm():Void {
        new TestTraceRecorder("ClreqPunctuationGlyphSubstitutorTest").section("recommendedDashCodepointOccupiesTwoEm");
        Test.equals(2.0, ClreqPunctuationPolicies.policyFor("⸺").defaultBodyEm);
        Test.equals(2.0, ClreqPunctuationPolicies.policyFor("⸺").defaultAdvanceEm);
        Test.equals(2.0, ClreqPunctuationAdvancePolicy.advanceEm("⸺", "⸺"));
        Test.equals(2.0, ClreqPunctuationAdvancePolicy.advanceEm("——", "⸺"));
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ClreqPunctuationGlyphSubstitutorTest");
    }
}
