package org.tiqian.test;

import org.tiqian.core.Rect;
import org.tiqian.core.TiqianError;
import org.tiqian.test.ShapingEvidence.MetricsEvidenceEntry;
import org.tiqian.test.ShapingEvidence.MetricsEvidenceKey;
import org.tiqian.test.ShapingEvidence.RecordedFontMetrics;
import org.tiqian.test.ShapingEvidence.RecordedGlyph;
import org.tiqian.test.ShapingEvidence.RecordedShapingDecision;
import org.tiqian.test.ShapingEvidence.RecordedShapingResult;
import org.tiqian.test.ShapingEvidence.ShapingEvidenceEntry;
import org.tiqian.test.ShapingEvidence.ShapingEvidenceKey;
import std.Result;
import std.SortedMap;

/**
 * Typed JSON parser for ShapingEvidence (the Dynamic-returning haxe.Json is
 * outside the translatable subset). Mirrors the field order and nullability
 * of ShapingEvidenceJson.kt on the Kotlin side; the corpus is machine-generated
 * by kotlinx.serialization.
 */
enum JsonValue {
    JNull;
    JBool(v:Bool);
    JNum(v:Float);
    JStr(v:String);
    JArr(v:Array<JsonValue>);
    JObj(v:Array<JsonMember>);
}

@:dataClass
class JsonMember {
    public final name:String;
    public final value:JsonValue;

    public function new(name:String, value:JsonValue) {
        this.name = name;
        this.value = value;
    }
}

class JsonCursor {
    public var pos:Int;

    public function new(pos:Int) {
        this.pos = pos;
    }
}

class ShapingEvidenceJson {
    public static function parse(text:String):Result<ShapingEvidence, TiqianError> {
        final cur = new JsonCursor(0);
        skipWs(cur, text);
        final root = ResultTools.propagate(objRequired(ResultTools.propagate(parseValue(cur, text)), "<root>"));
        final metaObj = ResultTools.propagate(objRequired(ResultTools.propagate(field(root, "meta")), "meta"));
        final meta = SortedMap.builder();
        for (i in 0...metaObj.length) {
            meta.put(metaObj[i].name, ResultTools.propagate(strRequired(metaObj[i].value, "meta." + metaObj[i].name)));
        }
        final shapingArr = ResultTools.propagate(arrRequired(ResultTools.propagate(field(root, "shaping")), "shaping"));
        final shaping:Array<ShapingEvidenceEntry> = [];
        for (i in 0...shapingArr.length) {
            final entry = ResultTools.propagate(objRequired(shapingArr[i], "shaping[" + i + "]"));
            final key = ResultTools.propagate(parseShapingKey(ResultTools.propagate(objRequired(ResultTools.propagate(field(entry, "key")), "shaping[" + i + "].key"))));
            final result = ResultTools.propagate(parseShapingResult(ResultTools.propagate(objRequired(ResultTools.propagate(field(entry, "result")), "shaping[" + i + "].result"))));
            shaping.push(new ShapingEvidenceEntry(key, result));
        }
        final metricsArr = ResultTools.propagate(arrRequired(ResultTools.propagate(field(root, "metrics")), "metrics"));
        final metrics:Array<MetricsEvidenceEntry> = [];
        for (i in 0...metricsArr.length) {
            final entry = ResultTools.propagate(objRequired(metricsArr[i], "metrics[" + i + "]"));
            final key = ResultTools.propagate(parseMetricsKey(ResultTools.propagate(objRequired(ResultTools.propagate(field(entry, "key")), "metrics[" + i + "].key"))));
            final result = ResultTools.propagate(parseFontMetrics(ResultTools.propagate(objRequired(ResultTools.propagate(field(entry, "result")), "metrics[" + i + "].result"))));
            metrics.push(new MetricsEvidenceEntry(key, result));
        }
        return Ok(new ShapingEvidence(meta.build(), shaping, metrics));
    }

    // --- decoders (field order mirrors ShapingEvidenceJson.kt) ---

    private static function parseShapingKey(obj:Array<JsonMember>):Result<ShapingEvidenceKey, TiqianError> {
        return Ok(new ShapingEvidenceKey(ResultTools.propagate(strRequired(ResultTools.propagate(field(obj, "displayText")), "displayText")),
            ResultTools.propagate(strRequired(ResultTools.propagate(field(obj, "fontKey")), "fontKey")),
            ResultTools.propagate(strRequired(ResultTools.propagate(field(obj, "fontFamily")), "fontFamily")),
            ResultTools.propagate(strRequired(ResultTools.propagate(field(obj, "role")), "role")),
            ResultTools.propagate(strArrayRequired(ResultTools.propagate(field(obj, "styleFontFamilies")), "styleFontFamilies")),
            ResultTools.propagate(numRequired(ResultTools.propagate(field(obj, "fontSize")), "fontSize")),
            ResultTools.propagate(intRequired(ResultTools.propagate(field(obj, "fontWeight")), "fontWeight")),
            ResultTools.propagate(boolRequired(ResultTools.propagate(field(obj, "italic")), "italic")),
            ResultTools.propagate(strRequired(ResultTools.propagate(field(obj, "locale")), "locale")),
            ResultTools.propagate(strArrayRequired(ResultTools.propagate(field(obj, "openTypeFeatures")), "openTypeFeatures"))));
    }

    private static function parseShapingResult(obj:Array<JsonMember>):Result<RecordedShapingResult, TiqianError> {
        final glyphValues = ResultTools.propagate(arrRequired(ResultTools.propagate(field(obj, "glyphs")), "glyphs"));
        final glyphs:Array<RecordedGlyph> = [];
        for (i in 0...glyphValues.length) {
            final g = ResultTools.propagate(objRequired(glyphValues[i], "glyphs[" + i + "]"));
            glyphs.push(new RecordedGlyph(ResultTools.propagate(intRequired(ResultTools.propagate(field(g, "id")), "id")),
                ResultTools.propagate(numRequired(ResultTools.propagate(field(g, "advance")), "advance")),
                ResultTools.propagate(numRequired(ResultTools.propagate(field(g, "x")), "x")),
                ResultTools.propagate(numRequired(ResultTools.propagate(field(g, "y")), "y")),
                ResultTools.propagate(rectOrNull(ResultTools.propagate(field(g, "bounds")), "bounds")),
                ResultTools.propagate(floatOrNull(ResultTools.propagate(field(g, "haltAdvance")), "haltAdvance")),
                ResultTools.propagate(floatOrNull(ResultTools.propagate(field(g, "haltPlacementX")), "haltPlacementX"))));
        }
        final decisionValues = ResultTools.propagate(arrRequired(ResultTools.propagate(field(obj, "decisions")), "decisions"));
        final decisions:Array<RecordedShapingDecision> = [];
        for (i in 0...decisionValues.length) {
            final d = ResultTools.propagate(objRequired(decisionValues[i], "decisions[" + i + "]"));
            decisions.push(new RecordedShapingDecision(ResultTools.propagate(intRequired(ResultTools.propagate(field(d, "glyphCount")), "glyphCount")),
                ResultTools.propagate(numRequired(ResultTools.propagate(field(d, "advance")), "advance")),
                ResultTools.propagate(strRequired(ResultTools.propagate(field(d, "source")), "source")),
                ResultTools.propagate(strRequired(ResultTools.propagate(field(d, "reason")), "reason")),
                ResultTools.propagate(intRequired(ResultTools.propagate(field(d, "glyphsWithoutInkBounds")), "glyphsWithoutInkBounds")),
                ResultTools.propagate(intRequired(ResultTools.propagate(field(d, "missingGlyphs")), "missingGlyphs")),
                ResultTools.propagate(strOrNull(ResultTools.propagate(field(d, "resolvedFace")), "resolvedFace")),
                ResultTools.propagate(strOrNull(ResultTools.propagate(field(d, "script")), "script")),
                ResultTools.propagate(strOrNull(ResultTools.propagate(field(d, "language")), "language")),
                ResultTools.propagate(strOrNull(ResultTools.propagate(field(d, "strategy")), "strategy")),
                ResultTools.propagate(strOrNull(ResultTools.propagate(field(d, "featureEvidence")), "featureEvidence")),
                ResultTools.propagate(strOrNull(ResultTools.propagate(field(d, "capabilityIssue")), "capabilityIssue"))));
        }
        return Ok(new RecordedShapingResult(ResultTools.propagate(numRequired(ResultTools.propagate(field(obj, "clusterAdvance")), "clusterAdvance")),
            ResultTools.propagate(numRequired(ResultTools.propagate(field(obj, "runAdvance")), "runAdvance")),
            ResultTools.propagate(strArrayRequired(ResultTools.propagate(field(obj, "runFeatures")), "runFeatures")), glyphs, decisions));
    }

    private static function parseMetricsKey(obj:Array<JsonMember>):Result<MetricsEvidenceKey, TiqianError> {
        return Ok(new MetricsEvidenceKey(ResultTools.propagate(strRequired(ResultTools.propagate(field(obj, "fontKey")), "fontKey")),
            ResultTools.propagate(numRequired(ResultTools.propagate(field(obj, "fontSize")), "fontSize")),
            ResultTools.propagate(strRequired(ResultTools.propagate(field(obj, "role")), "role")),
            ResultTools.propagate(strRequired(ResultTools.propagate(field(obj, "locale")), "locale")),
            ResultTools.propagate(strArrayRequired(ResultTools.propagate(field(obj, "fontFamilies")), "fontFamilies")),
            ResultTools.propagate(intRequired(ResultTools.propagate(field(obj, "fontWeight")), "fontWeight")),
            ResultTools.propagate(boolRequired(ResultTools.propagate(field(obj, "italic")), "italic")),
            ResultTools.propagate(strRequired(ResultTools.propagate(field(obj, "faceSelectionText")), "faceSelectionText"))));
    }

    private static function parseFontMetrics(obj:Array<JsonMember>):Result<RecordedFontMetrics, TiqianError> {
        return Ok(new RecordedFontMetrics(ResultTools.propagate(numRequired(ResultTools.propagate(field(obj, "ascent")), "ascent")),
            ResultTools.propagate(numRequired(ResultTools.propagate(field(obj, "descent")), "descent")),
            ResultTools.propagate(numRequired(ResultTools.propagate(field(obj, "leading")), "leading")),
            ResultTools.propagate(strRequired(ResultTools.propagate(field(obj, "source")), "source")),
            ResultTools.propagate(floatOrNull(ResultTools.propagate(field(obj, "typoAscent")), "typoAscent")),
            ResultTools.propagate(floatOrNull(ResultTools.propagate(field(obj, "typoDescent")), "typoDescent"))));
    }

    // --- typed accessors (loud failures mirror Kotlin getValue semantics) ---

    private static function field(obj:Array<JsonMember>, name:String):Result<JsonValue, TiqianError> {
        var found:Null<JsonValue> = null;
        for (i in 0...obj.length) {
            if (obj[i].name == name) {
                found = obj[i].value;
                break;
            }
        }
        if (found == null) {
            return Err(InvalidArgument("Missing JSON field: " + name));
        }
        return Ok(found);
    }

    private static function strRequired(v:JsonValue, name:String):Result<String, TiqianError> {
        var value:Null<String> = null;
        switch (v) {
            case JStr(s):
                value = s;
            case JNull:
                value = null;
            case JBool(_):
                value = null;
            case JNum(_):
                value = null;
            case JArr(_):
                value = null;
            case JObj(_):
                value = null;
        }
        if (value == null) {
            return Err(InvalidArgument("Field " + name + ": expected string"));
        }
        return Ok(value);
    }

    private static function numRequired(v:JsonValue, name:String):Result<Float, TiqianError> {
        var matched = false;
        var value = 0.0;
        switch (v) {
            case JNum(n):
                value = n;
                matched = true;
            case JNull:
                matched = false;
            case JBool(_):
                matched = false;
            case JStr(_):
                matched = false;
            case JArr(_):
                matched = false;
            case JObj(_):
                matched = false;
        }
        if (!matched) {
            return Err(InvalidArgument("Field " + name + ": expected number"));
        }
        return Ok(value);
    }

    private static function intRequired(v:JsonValue, name:String):Result<Int, TiqianError> {
        return switch (numRequired(v, name)) {
            case Ok(n): Ok(Std.int(n));
            case Err(e): Err(e);
        };
    }

    private static function boolRequired(v:JsonValue, name:String):Result<Bool, TiqianError> {
        var matched = false;
        var value = false;
        switch (v) {
            case JBool(b):
                value = b;
                matched = true;
            case JNull:
                matched = false;
            case JNum(_):
                matched = false;
            case JStr(_):
                matched = false;
            case JArr(_):
                matched = false;
            case JObj(_):
                matched = false;
        }
        if (!matched) {
            return Err(InvalidArgument("Field " + name + ": expected bool"));
        }
        return Ok(value);
    }

    private static function strArrayRequired(v:JsonValue, name:String):Result<Array<String>, TiqianError> {
        final values = switch (arrRequired(v, name)) {
            case Ok(a): a;
            case Err(e): return Err(e);
        };
        final out:Array<String> = [];
        for (i in 0...values.length) {
            switch (strRequired(values[i], name + "[" + i + "]")) {
                case Ok(s): out.push(s);
                case Err(e): return Err(e);
            }
        }
        return Ok(out);
    }

    private static function strOrNull(v:JsonValue, name:String):Result<Null<String>, TiqianError> {
        var nullKind = false;
        var value:Null<String> = null;
        switch (v) {
            case JNull:
                nullKind = true;
            case JStr(s):
                value = s;
            case JBool(_):
                value = null;
            case JNum(_):
                value = null;
            case JArr(_):
                value = null;
            case JObj(_):
                value = null;
        }
        if (!nullKind && value == null) {
            return Err(InvalidArgument("Field " + name + ": expected string or null"));
        }
        return Ok(value);
    }

    private static function floatOrNull(v:JsonValue, name:String):Result<Null<Float>, TiqianError> {
        var nullKind = false;
        var value:Null<Float> = null;
        switch (v) {
            case JNull:
                nullKind = true;
            case JNum(n):
                value = n;
            case JBool(_):
                value = null;
            case JStr(_):
                value = null;
            case JArr(_):
                value = null;
            case JObj(_):
                value = null;
        }
        if (!nullKind && value == null) {
            return Err(InvalidArgument("Field " + name + ": expected number or null"));
        }
        return Ok(value);
    }

    private static function rectOrNull(v:JsonValue, name:String):Result<Null<Rect>, TiqianError> {
        final values = switch (arrOrNull(v, name)) {
            case Ok(a): a;
            case Err(e): return Err(e);
        };
        if (values == null) {
            return Ok(null);
        }
        if (values.length != 4) {
            return Err(InvalidArgument("Field " + name + ": expected 4 bounds values, got " + values.length));
        }
        final a0 = switch (numRequired(values[0], name + "[0]")) {
            case Ok(n): n;
            case Err(e): return Err(e);
        };
        final a1 = switch (numRequired(values[1], name + "[1]")) {
            case Ok(n): n;
            case Err(e): return Err(e);
        };
        final a2 = switch (numRequired(values[2], name + "[2]")) {
            case Ok(n): n;
            case Err(e): return Err(e);
        };
        final a3 = switch (numRequired(values[3], name + "[3]")) {
            case Ok(n): n;
            case Err(e): return Err(e);
        };
        return Ok(new Rect(a0, a1, a2, a3));
    }

    private static function arrOrNull(v:JsonValue, name:String):Result<Null<Array<JsonValue>>, TiqianError> {
        var nullKind = false;
        var value:Null<Array<JsonValue>> = null;
        switch (v) {
            case JNull:
                nullKind = true;
            case JArr(a):
                value = a;
            case JBool(_):
                value = null;
            case JNum(_):
                value = null;
            case JStr(_):
                value = null;
            case JObj(_):
                value = null;
        }
        if (!nullKind && value == null) {
            return Err(InvalidArgument("Field " + name + ": expected array or null"));
        }
        return Ok(value);
    }

    private static function arrRequired(v:JsonValue, name:String):Result<Array<JsonValue>, TiqianError> {
        var value:Null<Array<JsonValue>> = null;
        switch (v) {
            case JArr(a):
                value = a;
            case JNull:
                value = null;
            case JBool(_):
                value = null;
            case JNum(_):
                value = null;
            case JStr(_):
                value = null;
            case JObj(_):
                value = null;
        }
        if (value == null) {
            return Err(InvalidArgument("Field " + name + ": expected array"));
        }
        return Ok(value);
    }

    private static function objRequired(v:JsonValue, name:String):Result<Array<JsonMember>, TiqianError> {
        var value:Null<Array<JsonMember>> = null;
        switch (v) {
            case JObj(o):
                value = o;
            case JNull:
                value = null;
            case JBool(_):
                value = null;
            case JNum(_):
                value = null;
            case JStr(_):
                value = null;
            case JArr(_):
                value = null;
        }
        if (value == null) {
            return Err(InvalidArgument("Field " + name + ": expected object"));
        }
        return Ok(value);
    }

    // --- recursive-descent parser (no Dynamic; corpus is kotlinx output) ---

    private static function skipWs(cur:JsonCursor, text:String):Void {
        var scanning = true;
        while (scanning) {
            if (cur.pos >= text.length) {
                scanning = false;
                break;
            }
            final c = text.charCodeAt(cur.pos);
            if (c == 32 || c == 9 || c == 10 || c == 13) {
                cur.pos++;
            } else {
                scanning = false;
            }
        }
    }

    private static function parseValue(cur:JsonCursor, text:String):Result<JsonValue, TiqianError> {
        skipWs(cur, text);
        final c = text.charCodeAt(cur.pos);
        if (c == "{".code) {
            return switch (parseObject(cur, text)) {
                case Ok(o): Ok(JObj(o));
                case Err(e): Err(e);
            };
        }
        if (c == "[".code) {
            return switch (parseArray(cur, text)) {
                case Ok(a): Ok(JArr(a));
                case Err(e): Err(e);
            };
        }
        if (c == '"'.code) {
            return switch (parseString(cur, text)) {
                case Ok(s): Ok(JStr(s));
                case Err(e): Err(e);
            };
        }
        if (text.substr(cur.pos, 4) == "true") {
            cur.pos += 4;
            return Ok(JBool(true));
        }
        if (text.substr(cur.pos, 5) == "false") {
            cur.pos += 5;
            return Ok(JBool(false));
        }
        if (text.substr(cur.pos, 4) == "null") {
            cur.pos += 4;
            return Ok(JNull);
        }
        return switch (parseNumber(cur, text)) {
            case Ok(n): Ok(JNum(n));
            case Err(e): Err(e);
        };
    }

    private static function parseObject(cur:JsonCursor, text:String):Result<Array<JsonMember>, TiqianError> {
        final members:Array<JsonMember> = [];
        cur.pos++; // consume '{'
        skipWs(cur, text);
        var closed = false;
        if (text.charCodeAt(cur.pos) == "}".code) {
            cur.pos++;
            closed = true;
        }
        while (!closed) {
            skipWs(cur, text);
            if (text.charCodeAt(cur.pos) != '"'.code) {
                return Err(InvalidArgument("Malformed JSON: expected member name at offset " + cur.pos));
            }
            final name = switch (parseString(cur, text)) {
                case Ok(s): s;
                case Err(e): return Err(e);
            };
            skipWs(cur, text);
            if (text.charCodeAt(cur.pos) != ":".code) {
                return Err(InvalidArgument("Malformed JSON: expected ':' at offset " + cur.pos));
            }
            cur.pos++;
            skipWs(cur, text);
            final val = switch (parseValue(cur, text)) {
                case Ok(v): v;
                case Err(e): return Err(e);
            };
            members.push(new JsonMember(name, val));
            skipWs(cur, text);
            final c = text.charCodeAt(cur.pos);
            if (c == ",".code) {
                cur.pos++;
            } else if (c == "}".code) {
                cur.pos++;
                closed = true;
            } else {
                return Err(InvalidArgument("Malformed JSON: expected ',' or '}' at offset " + cur.pos));
            }
        }
        return Ok(members);
    }

    private static function parseArray(cur:JsonCursor, text:String):Result<Array<JsonValue>, TiqianError> {
        final values:Array<JsonValue> = [];
        cur.pos++; // consume '['
        skipWs(cur, text);
        var closed = false;
        if (text.charCodeAt(cur.pos) == "]".code) {
            cur.pos++;
            closed = true;
        }
        while (!closed) {
            skipWs(cur, text);
            switch (parseValue(cur, text)) {
                case Ok(v): values.push(v);
                case Err(e): return Err(e);
            }
            skipWs(cur, text);
            final c = text.charCodeAt(cur.pos);
            if (c == ",".code) {
                cur.pos++;
            } else if (c == "]".code) {
                cur.pos++;
                closed = true;
            } else {
                return Err(InvalidArgument("Malformed JSON: expected ',' or ']' at offset " + cur.pos));
            }
        }
        return Ok(values);
    }

    private static function parseString(cur:JsonCursor, text:String):Result<String, TiqianError> {
        cur.pos++; // consume '"'
        final buf = new StringBuf();
        var done = false;
        while (!done) {
            final c = text.charCodeAt(cur.pos);
            if (c == '"'.code) {
                cur.pos++;
                done = true;
            } else if (c == "\\".code) {
                cur.pos++;
                final e = text.charCodeAt(cur.pos);
                if (e == '"'.code) {
                    buf.addChar(34);
                    cur.pos++;
                } else if (e == "\\".code) {
                    buf.addChar(92);
                    cur.pos++;
                } else if (e == "/".code) {
                    buf.addChar(47);
                    cur.pos++;
                } else if (e == "b".code) {
                    buf.addChar(8);
                    cur.pos++;
                } else if (e == "f".code) {
                    buf.addChar(12);
                    cur.pos++;
                } else if (e == "n".code) {
                    buf.addChar(10);
                    cur.pos++;
                } else if (e == "r".code) {
                    buf.addChar(13);
                    cur.pos++;
                } else if (e == "t".code) {
                    buf.addChar(9);
                    cur.pos++;
                } else if (e == "u".code) {
                    switch (parseHex4(text, cur.pos + 1)) {
                        case Ok(h): buf.addChar(h);
                        case Err(err): return Err(err);
                    }
                    cur.pos += 5;
                } else {
                    return Err(InvalidArgument("Malformed JSON: unsupported escape at offset " + cur.pos));
                }
            } else {
                buf.addChar(c);
                cur.pos++;
            }
        }
        return Ok(buf.toString());
    }

    private static function parseHex4(text:String, start:Int):Result<Int, TiqianError> {
        var value = 0;
        for (i in 0...4) {
            final c = text.charCodeAt(start + i);
            var digit = 0;
            if (c >= "0".code && c <= "9".code) {
                digit = c - "0".code;
            } else if (c >= "a".code && c <= "f".code) {
                digit = c - "a".code + 10;
            } else if (c >= "A".code && c <= "F".code) {
                digit = c - "A".code + 10;
            } else {
                return Err(InvalidArgument("Malformed JSON: bad \\u escape at offset " + start));
            }
            value = value * 16 + digit;
        }
        return Ok(value);
    }

    private static function parseNumber(cur:JsonCursor, text:String):Result<Float, TiqianError> {
        final start = cur.pos;
        var scanning = true;
        while (scanning) {
            if (cur.pos >= text.length) {
                scanning = false;
                break;
            }
            final c = text.charCodeAt(cur.pos);
            if ((c >= "0".code && c <= "9".code) || c == "-".code || c == "+".code || c == ".".code || c == "e".code || c == "E".code) {
                cur.pos++;
            } else {
                scanning = false;
            }
        }
        if (cur.pos == start) {
            return Err(InvalidArgument("Malformed JSON: expected value at offset " + start));
        }
        return Ok(Std.parseFloat(text.substring(start, cur.pos)));
    }
}
