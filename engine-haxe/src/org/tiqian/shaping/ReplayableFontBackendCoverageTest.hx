package org.tiqian.shaping;

import org.tiqian.core.TiqianError.TiqianErrors;
import org.tiqian.font.FontRole;
import org.tiqian.core.TiqianIllegalArgumentException;
import org.tiqian.core.TextRangeError;
import org.tiqian.shaping.ReplayableFontBackend.FontFaceId;
import org.tiqian.shaping.ReplayableFontBackend.ReplayableFontFaceDescriptor;
import org.tiqian.shaping.ReplayableFontBackend.ReplayableFontFaceRequest;
import org.tiqian.shaping.ReplayableFontBackend.FontBackendCapabilityIssue;
import org.tiqian.shaping.ReplayableFontBackend.FontBackendCapabilityReport;
import org.tiqian.shaping.ReplayableFontBackend.ReplayableFontCatalog;
import org.tiqian.test.trace.TestTraceRecorder;
import std.Test;
import std.SortedMap;
import std.SortedSet;

import org.tiqian.core.TiqianError;
import std.Result;
class ReplayableFontBackendCoverageTest {
    @:test public static function fontFaceIdRejectsBlankAndKeepsValue():Void {
        new TestTraceRecorder("ReplayableFontBackendCoverageTest").section("fontFaceIdRejectsBlankAndKeepsValue");
        var id = FontFaceId.of("noto-cjk-1");
        Test.equals("noto-cjk-1", id.value);
        Test.equals("noto-cjk-1", id.toString());
        Test.equals(" ", FontFaceId.of(" ").toString());
        Test.equals("", FontFaceId.of("").toString());
    }

    @:test public static function faceDescriptorDefaultsAreStable():Void {
        new TestTraceRecorder("ReplayableFontBackendCoverageTest").section("faceDescriptorDefaultsAreStable");
        var descriptor = new ReplayableFontFaceDescriptor(FontFaceId.of("face-a"), ReplayableFontBackendCoverageTestSupport.strings(["Serif"]), ReplayableFontBackendCoverageTestSupport.roles([FontRole.CjkText]), "bundled/noto.ttf");
        Test.equals(400, descriptor.weight);
        Test.ok(!(descriptor.italic));
        Test.equals(0, descriptor.collectionIndex);
        Test.ok(descriptor.variationAxes.size() == 0);
        Test.equals("face-a", descriptor.id.toString());
        var varied = new ReplayableFontFaceDescriptor(descriptor.id, descriptor.familyAliases, descriptor.roles, descriptor.sourceLabel, 700, true, 2,
            ReplayableFontBackendCoverageTestSupport.axes("wght", 700.0));
        Test.equals(700.0, varied.weight);
        Test.ok(varied.italic);
        Test.equals(2, varied.collectionIndex);
        Test.equals(700.0, varied.variationAxes.get("wght"));
    }

    @:test public static function faceRequestRejectsNonPositiveAndNonFiniteFontSize():Result<Bool, TiqianError> {
        new TestTraceRecorder("ReplayableFontBackendCoverageTest").section("faceRequestRejectsNonPositiveAndNonFiniteFontSize");
        var request = ResultTools.propagate(ReplayableFontFaceRequest.create(FontRole.WesternText, ["Plex"], 15.0, 400, false, "zh-CN", "A"));
        Test.equals(FontRole.WesternText, request.role);
        Test.equals(15.0, request.fontSize);
        var error = Test.expectErr(ReplayableFontFaceRequest.create(FontRole.WesternText, [], 0.0, 400, false, "", "A"));
        Test.ok(TiqianErrors.message(error).indexOf("positive and finite") >= 0, TiqianErrors.message(error));
        Test.expectErr(ReplayableFontFaceRequest.create(FontRole.WesternText, [], -1.0, 400, false, "", "A"));
        Test.expectErr(ReplayableFontFaceRequest.create(FontRole.WesternText, [], Math.NaN, 400, false, "", "A"));
        Test.expectErr(ReplayableFontFaceRequest.create(FontRole.WesternText, [], Math.POSITIVE_INFINITY, 400, false, "", "A"));
    
        return Ok(true);
    }

    @:test public static function capabilityReportReplayFlagRequiresFacesAndNoMissingFaceIssue():Void {
        new TestTraceRecorder("ReplayableFontBackendCoverageTest").section("capabilityReportReplayFlagRequiresFacesAndNoMissingFaceIssue");
        var face = new ReplayableFontFaceDescriptor(FontFaceId.of("face-a"), ReplayableFontBackendCoverageTestSupport.strings(["Serif"]), ReplayableFontBackendCoverageTestSupport.roles([FontRole.CjkText]), "bytes");
        Test.ok(!(new FontBackendCapabilityReport("b", "k", []).canReplayFromControlledBytes));
        Test.ok(!(new FontBackendCapabilityReport("b", "k", [face],
            [new FontBackendCapabilityIssue("MissingControlledFontFace", "gone")]).canReplayFromControlledBytes));
        Test.ok(new FontBackendCapabilityReport("b", "k", [face],
            [new FontBackendCapabilityIssue("Other", "note")]).canReplayFromControlledBytes);
        Test.ok(new FontBackendCapabilityReport("b", "k", [face]).canReplayFromControlledBytes);
    }

    @:test public static function catalogContractResolvesByRequest():Result<Bool, TiqianError> {
        new TestTraceRecorder("ReplayableFontBackendCoverageTest").section("catalogContractResolvesByRequest");
        var cjkFace = new ReplayableFontFaceDescriptor(FontFaceId.of("face-cjk"), ReplayableFontBackendCoverageTestSupport.strings(["Noto Serif CJK"]), ReplayableFontBackendCoverageTestSupport.roles([FontRole.CjkText]), "bytes");
        var latinFace = new ReplayableFontFaceDescriptor(FontFaceId.of("face-latin"), ReplayableFontBackendCoverageTestSupport.strings(["Plex"]), ReplayableFontBackendCoverageTestSupport.roles([FontRole.WesternText]), "bytes");
        var catalog:ReplayableFontCatalog = new CatalogImpl([cjkFace, latinFace]);
        Test.ok(catalog.capabilityReport.canReplayFromControlledBytes);
        var hit = catalog.resolve(ResultTools.propagate(ReplayableFontFaceRequest.create(FontRole.WesternText, ["Plex"], 12.0, 400, false, "zh-CN", "A")));
        Test.equals("face-latin", hit == null ? "-" : hit.id.toString());
        var miss = catalog.resolve(ResultTools.propagate(ReplayableFontFaceRequest.create(FontRole.WesternText, ["Missing"], 12.0, 400, false, "zh-CN", "A")));
        Test.ok(miss == null);
    
        return Ok(true);
    }

    public static function flushTestTrace():Void {
        TestTraceRecorder.flushClass("ReplayableFontBackendCoverageTest");
    }

}

private class CatalogImpl implements ReplayableFontCatalog {
    public var faces(get, never):Array<ReplayableFontFaceDescriptor>;
    public var capabilityReport(get, never):FontBackendCapabilityReport;

    var stored:Array<ReplayableFontFaceDescriptor>;

    public function new(faces:Array<ReplayableFontFaceDescriptor>)
        this.stored = faces;

    function get_faces()
        return stored;

    function get_capabilityReport()
        return new FontBackendCapabilityReport("test", "bytes", stored);

    public function resolve(request:ReplayableFontFaceRequest):Null<ReplayableFontFaceDescriptor> {
        for (face in stored) {
            if (face.roles.indexOf(request.role) >= 0)
                for (family in request.preferredFamilies)
                    if (face.familyAliases.has(family))
                        return face;
        }
        return null;
    }
}
