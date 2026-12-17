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
            "eae0bed8e97bf2b15befca9f8031221c67466f0e02f57549e99b22bffa55d6d9",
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
            "917457c795cf6752934d57c76da51d7e62ac577cefa046404c8ca42fecd3dde6",
            ContextFingerprintTestSupport.hexBytes(digest));
    }

    @:test
    public static function fontSizeChangeAltersTheFingerprint():Void {
        final recorder = new org.tiqian.test.trace.TestTraceRecorder("ContextFingerprintTest");
        recorder.section("fontSizeChangeAltersTheFingerprint");
        final digest = ContextFingerprint.contextFingerprint(
            ContextFingerprintTestSupport.typographyAt(19.0), [], ContextFingerprintTestSupport.harfbuzzVersion());
        org.tiqian.test.trace.TracedAssertions.assertEqualsString(
            "a6e0775d92f8b973922b8895dd0489b6d1f169257d80d2bf4bde2ab45292ac95",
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
