package org.tiqian.protocol;

/**
 * Golden byte-exact vectors for the context fingerprint (Stage2 protocol,
 * ADR 0052 parity oracle). Each vector is pinned identically to the Rust
 * lane's context.rs output: one bit of divergence would split every font-
 * session cache namespace, so the vectors assert byte-for-byte (not
 * "semantically equal"). The three goldens together also prove the two
 * reference properties -- a changed fontSizePx yields a different digest,
 * and an equal configuration yields an equal digest.
 */
class ContextFingerprintTest {
    @:test
    public static function emptyFaceSetGolden():Void {
        final recorder = new org.tiqian.test.trace.TestTraceRecorder("ContextFingerprintTest");
        recorder.section("emptyFaceSetGolden");
        final digest = ContextFingerprint.contextFingerprint(
            ContextFingerprintTestSupport.typography(), [], ContextFingerprintTestSupport.harfbuzzVersion());
        org.tiqian.test.trace.TracedAssertions.assertEqualsString(
            "9df0ef5f88572757570b5fed74612307a47ceb6969e7c627d7ab52b64e7e847d",
            ContextFingerprintTestSupport.hexBytes(digest));
    }

    @:test
    public static function oneFaceGolden():Void {
        final recorder = new org.tiqian.test.trace.TestTraceRecorder("ContextFingerprintTest");
        recorder.section("oneFaceGolden");
        final digest = ContextFingerprint.contextFingerprint(
            ContextFingerprintTestSupport.typography(), [ContextFingerprintTestSupport.face()],
            ContextFingerprintTestSupport.harfbuzzVersion());
        org.tiqian.test.trace.TracedAssertions.assertEqualsString(
            "9af56d528d8d514ac181dd7990aeb83457dbbdc78072e76327dfea89b7fc157e",
            ContextFingerprintTestSupport.hexBytes(digest));
    }

    @:test
    public static function fontSizeChangeAltersTheFingerprint():Void {
        final recorder = new org.tiqian.test.trace.TestTraceRecorder("ContextFingerprintTest");
        recorder.section("fontSizeChangeAltersTheFingerprint");
        final digest = ContextFingerprint.contextFingerprint(
            ContextFingerprintTestSupport.typographyAt(19.0), [], ContextFingerprintTestSupport.harfbuzzVersion());
        org.tiqian.test.trace.TracedAssertions.assertEqualsString(
            "5429003e438ca1946d004951d282139a3882d8057f0fd7d1278ef9513d4b5179",
            ContextFingerprintTestSupport.hexBytes(digest));
    }

    @:test
    public static function equalConfigurationIsStable():Void {
        final recorder = new org.tiqian.test.trace.TestTraceRecorder("ContextFingerprintTest");
        recorder.section("equalConfigurationIsStable");
        final a = ContextFingerprint.contextFingerprint(
            ContextFingerprintTestSupport.typography(), [], ContextFingerprintTestSupport.harfbuzzVersion());
        final b = ContextFingerprint.contextFingerprint(
            ContextFingerprintTestSupport.typography(), [], ContextFingerprintTestSupport.harfbuzzVersion());
        org.tiqian.test.trace.TracedAssertions.assertEqualsString(
            ContextFingerprintTestSupport.hexBytes(a), ContextFingerprintTestSupport.hexBytes(b));
    }
}
