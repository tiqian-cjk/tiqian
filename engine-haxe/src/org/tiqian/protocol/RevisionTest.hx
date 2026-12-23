package org.tiqian.protocol;

import std.Test;

/**
 * The single-sourced revision constants pinned against the literals the
 * hand-written declarations carried before the cutover (Stage1-P4). The
 * same literals are pinned by the TypeScript lane (test/revision.test.ts
 * of @tiqian/precompute), the Rust lane (schema.rs unit tests of the
 * precompute engine crate, plus the tiqian ffi drift assertion) and the
 * Kotlin lane (LayoutAbiTest.kt for the C ABI constant), so the family
 * stays item-equal on every side: the criterion is the same set of
 * constants equal, item by item.
 */
class RevisionTest {
    @:test
    public static function revisionConstantsPinTheHandWrittenValues():Void {
        Test.equals(1, Revision.SNAPSHOT_SCHEMA, "SNAPSHOT_SCHEMA");
        Test.equals(2, Revision.SNAPSHOT_TABLES_SCHEMA, "SNAPSHOT_TABLES_SCHEMA");
        Test.equals("tiqian-layout-v2", Revision.LAYOUT_REVISION, "LAYOUT_REVISION");
        Test.equals("prebroken-dom-v18", Revision.RENDER_REVISION, "RENDER_REVISION");
        Test.equals("host-compatible-stylesheet-v1", Revision.FONT_SOURCE_POLICY, "FONT_SOURCE_POLICY");
        Test.equals("tiqian-shared-harfbuzz-v5", Revision.FONT_BACKEND_REVISION, "FONT_BACKEND_REVISION");
        Test.equals("tiqian-server-shaping-replay-v2", Revision.FONT_REPLAY_REVISION, "FONT_REPLAY_REVISION");
        Test.equals("shared-strings-v1", Revision.FONT_REPLAY_TRANSPORT, "FONT_REPLAY_TRANSPORT");
        Test.equals(2, Revision.FONT_BACKEND_PROTOCOL_REVISION, "FONT_BACKEND_PROTOCOL_REVISION");
    }
}
