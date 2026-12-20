package org.tiqian.shaping;

import std.Result;
import org.tiqian.core.TiqianError;
import org.tiqian.core.TextRangeError;
import org.tiqian.font.FontRole;
import std.SortedMap;
import std.SortedSet;

/** Stable identity of one physical SFNT face, collection index and variation instance. */
@:mainOnly
@:valueType
abstract FontFaceId(String) {
    public static function create(value:String):Result<FontFaceId, TiqianError> {
        if (value == null || StringTools.trim(value).length == 0)
            return Err(InvalidArgument("FontFaceId must not be blank"));
        return Ok(new FontFaceId(value));
    }

    private function new(value:String) {
        this = value;
    }

    public static function of(value:String):FontFaceId
        return new FontFaceId(value);

    // Both factories construct directly: a return of another static on this
    // value-type abstract reaches the Rust target without the callee's Result
    // propagation, so the generated crate stops with E0308.
    @:from public static function fromString(value:String):FontFaceId
        return new FontFaceId(value);

    public var value(get, never):String;

    inline function get_value():String
        return this;

    public function toString():String
        return this;
}

@:mainOnly
class ReplayableFontFaceDescriptor {
    public final id:FontFaceId;
    public final familyAliases:SortedSet<String>;
    public final roles:Array<FontRole>;
    public final weight:Int;
    public final italic:Bool;
    public final collectionIndex:Int;
    public final sourceLabel:String;
    public final variationAxes:SortedMap<String, Float>;

    public function new(id:FontFaceId, familyAliases:SortedSet<String>, roles:Array<FontRole>, sourceLabel:String, ?weight:Int = 400, ?italic:Bool = false,
            ?collectionIndex:Int = 0, ?variationAxes:SortedMap<String, Float>) {
        this.id = id;
        this.familyAliases = familyAliases;
        this.roles = roles;
        this.weight = weight;
        this.italic = italic;
        this.collectionIndex = collectionIndex;
        this.sourceLabel = sourceLabel;
        this.variationAxes = variationAxes == null ? SortedMap.builder().build() : variationAxes;
    }
}

@:mainOnly
class ReplayableFontFaceRequest {
    public final role:FontRole;
    public final preferredFamilies:Array<String>;
    public final fontSize:Float;
    public final weight:Int;
    public final italic:Bool;
    public final locale:String;
    public final selectionText:String;

    public static function create(role:FontRole, preferredFamilies:Array<String>, fontSize:Float, weight:Int, italic:Bool, locale:String,
            selectionText:String):Result<ReplayableFontFaceRequest, TiqianError> {
        if (!(fontSize > 0 && Math.isFinite(fontSize)))
            return Err(InvalidArgument("fontSize must be positive and finite"));
        return Ok(new ReplayableFontFaceRequest(role, preferredFamilies, fontSize, weight, italic, locale, selectionText));
    }

    private function new(role:FontRole, preferredFamilies:Array<String>, fontSize:Float, weight:Int, italic:Bool, locale:String, selectionText:String) {
        this.role = role;
        this.preferredFamilies = preferredFamilies;
        this.fontSize = fontSize;
        this.weight = weight;
        this.italic = italic;
        this.locale = locale;
        this.selectionText = selectionText;
    }
}

@:mainOnly
class FontBackendCapabilityIssue {
    public final code:String;
    public final detail:String;

    public function new(code:String, detail:String) {
        this.code = code;
        this.detail = detail;
    }
}

@:mainOnly
class FontBackendCapabilityReport {
    public final backend:String;
    public final sourceKind:String;
    public final faces:Array<ReplayableFontFaceDescriptor>;
    public final issues:Array<FontBackendCapabilityIssue>;

    public function new(backend:String, sourceKind:String, faces:Array<ReplayableFontFaceDescriptor>, ?issues:Array<FontBackendCapabilityIssue>) {
        this.backend = backend;
        this.sourceKind = sourceKind;
        this.faces = faces;
        this.issues = issues == null ? [] : issues;
    }

    public var canReplayFromControlledBytes(get, never):Bool;

    function get_canReplayFromControlledBytes():Bool {
        if (faces.length == 0)
            return false;
        for (issue in issues)
            if (issue.code == "MissingControlledFontFace")
                return false;
        return true;
    }
}

/** Platform-neutral catalog contract shared by shaping, metrics and replay. */
@:mainOnly
interface ReplayableFontCatalog {
    public var faces(get, never):Array<ReplayableFontFaceDescriptor>;
    public var capabilityReport(get, never):FontBackendCapabilityReport;
    public function resolve(request:ReplayableFontFaceRequest):Null<ReplayableFontFaceDescriptor>;
}
